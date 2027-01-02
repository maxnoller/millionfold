# Blood: what everybody got wrong at first

One list for all agents: about 1,900 refusals by the compiler in the first days of the game came down to these. Everything here has been
compiled with the version in `package.blood`, except where it says "noted". Found another one? Try it in five lines, then add it here.
`blood guide traps`, `blood guide ownership` and `blood guide std` explain the rest.

## Refused

| You write | Write |
|---|---|
| `let f = { x => x + n }` with `n` from outside | hand the closure straight to the call; one that captures cannot be stored |
| `if v.any { x => x > 1 } { … }`, the same after `for` | `if (v.any { x => x > 1 }) { … }` |
| `if q == Q { a: 1 } { … }` | `if q == (Q { a: 1 }) { … }` |
| `a + b` for texts, `s.push_str(b)` | `"${a}${b}"`, `s.push(b)` |
| `v.pop()`, `v.get(i)`, `m.get(k)` as if they always had a value | `let .Ok(x) = (try v.pop()) else { … }`, `m.get(k) ?? 0` |
| `println(…)` | `eprintln(…)` or `write_out` |
| `let v = [a, b]`, then `v.push(c)` | `let v: Vec<u64> = [a, b]`; without the type it is an array of fixed length |
| `"${array}"` | only `Vec` can be shown, not an array |
| `let (w, h) = (3, 4)`, `let n = 3` | `let (w, h): (i32, i32) = (3, 4)`, `let n: u64 = 3` or `3u64` |
| `[1.0, 2]` for `f32` | `[1.0, 2.0]` |
| `for x in v { x += 1 }` | `for x in mut v { x += 1 }` |
| `v.push(x)` while `let part = v.view_of()[0..1]` is still used | finish with `part` first, or `.to_vec()` it |
| `std.math.min(a, b)`, `std.num.abs(x)` | `std.num.min(a, b)`, `x.abs()` |
| `kind == .Road` for your own enum | `@derive(Copy, Eq)` above it |
| `std.mem.take(mut p.q)` for your own struct | `@derive(std.Default)` above it |
| a parameter that goes into the result | `fn f(move v: Vec<u64>)` |
| `region`, and other keywords, as a name | another name |
| `let dir = args[3]` for a text or another value on the heap that you keep | `let dir = args[3].clone()`, since Blood 0.0.28 |
| a line that begins with `-x` to go on with the sum above | the operator at the end of the line above, or `- x` |
| `std.tasks.…` in a function | `needs { std.tasks.Tasks }` after its result, and so for everybody who calls it. A test takes no `needs`: `provide { std.tasks.PoolTasks } { … }` in its body |
| `q.hid()` from another file, for a `priv fn Q.hid` | leave out `priv`. A free `priv fn` and a `priv` field can be used in all files of the namespace |

## Accepted, and wrong

- Unsigned `3 - 5` compiles and stops the program. Compare first, or count in `i64`.
- Names are shared by all files of a namespace, tests included: a helper `town()` in two test files collides, often only after a merge.
  Give helpers a name with their module in it.
- `let Town { name, people } = t` without `..` is refused when `Town` has one more field, but not when that field has a default value. Only
  `blood lint` tells (`omitted_default_field`), and here it stops a change, because the tests of saved games rely on it.
- Noted: `dbg` prints nothing in a release build.

- C code that fills a buffer does not know its length. Compare the size with an `assert` in the wrapper, before the call. For pictures use
  `millionfold.gl.read_picture`: OpenGL fills up each row to a multiple of four bytes, and a width of 1001 once wrote past the end.
- `x catch { _ => … }` hides why something failed. Name the failure (`e => …`) and pass it on, or say in a comment why it does not matter.
- `v.remove(0)` in a loop moves the whole rest each time. A queue is a `std.VecDeque` with `push_back` and `pop_front`.
- `.clone()` on a struct with `@derive(Copy)`, or on a parameter that is only read, does nothing but slow the program down.
- A measurement of what players get runs without `BLOOD_THREADS`: when it is set, tasks that wait get no extra threads beside long
  ones. With a fixed number you compare two programs of your own, not what a player sees.

## Allowed, though many wrote around it

- A closure may read other fields while one is written: `p.items.retain { x => x != p.total }`. Only a call on the whole struct inside
  the closure is refused (`call_aliases`): take what you need into a `let` first, or lift the field out with `std.mem.take`.
- A helper with `assert` in a test file works without `needs`.
- One `provide { std.Unsafe, X } { … }` is enough since Blood 0.0.28, instead of two blocks one inside the other.

## Short ways

- One test: `tools/check.sh -k "part of its title" land`. A small release test takes 3 to 6 s once the folder has been built.
- The first check in a new folder takes over a minute, later ones a few seconds. Stay in one folder. A store named with `--db` belongs
  to one folder.
- After a change in one function a check takes 3 to 16 s and a release build 8 to 41 s, from nothing 131 s (January 2027, beside the
  others). No file is worth splitting for that: what the first one costs is what it uses, and then each takes a few seconds.
- `--list` cannot be combined with `--release`.
