#!/usr/bin/env python3
"""tools/card_others.py NOTE PID   For tools/card.sh alone: how much of the card other programs use while PID has it.
Runs until it is ended, and prints then the largest share in percent and, if that disturbs a measurement, whose it was. NOTE is the file in which card.sh writes "has" when it gets the card. The driver says
six times a second how busy the card was with each program; `nvidia-smi` passes on one of these a second, too few for a view that takes two."""
import ctypes
import os
import signal
import sys
import time
from functools import cache
from pathlib import Path

LEAST = 10  # percent; up to there `million` stayed within 1 %, with 26 and 42 it took 5 and 16 % longer


class Sample(ctypes.Structure):
    _fields_ = [("pid", ctypes.c_uint), ("at", ctypes.c_ulonglong), ("busy", ctypes.c_uint), ("rest", ctypes.c_uint * 3)]


def ours(pid, owner):
    """Whether a program was started by `owner`. One that has just ended counts as ours, for nobody can tell any more."""
    while pid > 1:
        if pid == owner:
            return True
        try:
            pid = int(Path(f"/proc/{pid}/stat").read_text().rsplit(")", 1)[1].split()[1])
        except OSError:
            return True
    return False


@cache
def name(pid):
    """Whose work the card did. A program is of this project if its file holds the name of the game, and then its folder says whom to
    write to. What else runs on this computer is nobody's business, for this line ends up in pull requests: no names, no paths."""
    place = Path(f"/proc/{pid}")
    try:
        if b"Millionfold" not in (place / "exe").read_bytes():
            return "the desktop"
        words = (place / "cmdline").read_text().split("\0")[:-1]
        told = any(w.startswith((b"MILLIONFOLD_TURN=", b"CARD_TURN_VIEWS=")) for w in (place / "environ").read_bytes().split(b"\0"))
        program, folder = Path(words[0]).name, (place / "cwd").resolve()
    except OSError:
        return "the desktop"
    if len(words) == 1 or "--window" in words:
        return "the game in a window"
    if told:
        return program
    # The folder of the worktree or the one in /var/tmp, not one of its folders.
    folder = next((f for f in (folder, *folder.parents) if (f / ".git").exists() or f.parent == Path("/var/tmp")), folder)
    return f"another program of this project draws without a turn, {program} in the folder {folder.name},"


def main():
    note, owner = Path(sys.argv[1]), int(sys.argv[2])
    most, whole = {}, 0

    def end(*_):
        print(whole, ", ".join(f"{who} up to {share} %" for who, share in sorted(most.items(), key=lambda m: -m[1]) if whole >= LEAST), flush=True)
        os._exit(0)

    signal.signal(signal.SIGTERM, end)
    driver, card = ctypes.CDLL("libnvidia-ml.so.1"), ctypes.c_void_p()
    if driver.nvmlInit_v2() or driver.nvmlDeviceGetHandleByIndex_v2(0, ctypes.byref(card)):
        return
    room, last = (Sample * 200)(), {}
    while os.path.exists(f"/proc/{owner}"):
        time.sleep(0.15)
        try:
            # The readings look back a little, so the first half second still counts whoever had the card before.
            since = note.stat().st_mtime + 0.5 if note.read_text().startswith("has ") else None
        except OSError:
            since = None
        if since is None:
            continue
        many = ctypes.c_uint(len(room))
        if driver.nvmlDeviceGetProcessUtilization(card, room, ctypes.byref(many), ctypes.c_ulonglong(int(since * 1e6))):
            continue
        busy = {}
        for s in room[: many.value]:
            if s.busy and s.at > max(last.get(s.pid, 0), since * 1e6) and not ours(s.pid, owner):
                last[s.pid] = s.at
                busy[name(s.pid)] = busy.get(name(s.pid), 0) + s.busy
        whole = max(whole, sum(busy.values()))
        for who, share in busy.items():
            most[who] = max(most.get(who, 0), share)


main()
