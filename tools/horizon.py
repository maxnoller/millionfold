#!/usr/bin/env python3
"""horizon.py   Is the sky even down to the hills? Runs the programs of air, clouds and sky from the sources of this folder in software,
without a window, a build or a graphics card, and reads how bright each row above the horizon is, at some hours, weathers and heights.
Ten seconds. Exit code 1: a row is darker than its neighbours above and below, or two rows differ too much. The light of the hours is
made up here, so the figures compare rows, not pictures. What the game binds to which unit before it draws is not looked at."""
import ctypes as C, math, random, sys
sys.argv = sys.argv[:1]
exec(open('tools/shaders.py').read().split('bad=0\n')[0])  # a context, `fn`, `const`, `full` and the calls for programs

DIP, STEP = 0.05, 0.05  # of the brightness: a row against those six above and below, and against the one two below
W, H = 32, 900
F, U, P = C.c_float, C.c_uint, C.c_void_p


def of_sky(name):
    """A constant of src/scatter.blood, as the shaders get it."""
    said = re.search(r'const ' + name + r': [^=]*= ([^\n/]*)', open('src/scatter.blood').read())[1].strip()
    return '#define %s %s\n' % (name, 'vec3' + said.replace('[', '(').replace(']', ')') if said[0] == '[' else said)


HEAD = ''.join(of_sky(n) for n in ('AIR', 'DUST', 'OZONE', 'AIR_HIGH', 'DUST_HIGH', 'DUST_KEEPS', 'DUST_G'))
use = fn('glUseProgram', None, I); where = fn('glGetUniformLocation', I, I, C.c_char_p); set4 = fn('glUniform4f', None, I, F, F, F, F)
bind = fn('glBindTexture', None, I, U); active = fn('glActiveTexture', None, I); trait = fn('glTexParameteri', None, I, I, I)
flat = fn('glTexImage2D', None, I, I, I, I, I, I, I, I, P); deep = fn('glTexImage3D', None, I, I, I, I, I, I, I, I, I, P)
frame = fn('glBindFramebuffer', None, I, U); hang = fn('glFramebufferTexture2D', None, I, I, I, U, I); into = fn('glDrawBuffers', None, I, C.POINTER(U))
port = fn('glViewport', None, I, I, I, I); triangle = fn('glDrawArrays', None, I, I, I); image = fn('glBindImageTexture', None, U, U, I, C.c_ubyte, I, U, U)
grab = fn('glReadPixels', None, I, I, I, I, I, I, P); wait = fn('glMemoryBarrier', None, I); error = fn('glGetError', I)
block = fn('glBindBufferBase', None, I, U, U); fill = fn('glBufferData', None, I, C.c_ssize_t, P, I)


def new(name):
    x = U(); fn(name, None, I, C.POINTER(U))(1, C.byref(x)); return x.value


def program(f):
    p = cp(); r = I(); b = C.create_string_buffer(6000)
    for kind, text in ((0x8B31, full('', 0, sh('FULL_V'))), (0x8B30, f)):
        o = cs(kind); ss(o, 1, (C.c_char_p * 1)(text.encode()), None); cc(o); gi(o, 0x8B81, C.byref(r))
        if not r.value: gl(o, 6000, None, b); sys.exit(b.value.decode())
        at(p, o)
    lk(p); return p


def texture(w, h, inner, wrap=0x812F, data=None, d=0):
    t = new('glGenTextures'); kind = 0x806F if d else 0x0DE1; active(0x84C0 + 31); bind(kind, t)
    for what, v in ((0x2801, 0x2601), (0x2800, 0x2601), (0x2802, wrap), (0x2803, wrap if d else 0x812F), (0x8072, wrap)): trait(kind, what, v)
    if d: deep(kind, 0, inner, w, h, d, 0, 0x1908, 0x1406, None)
    else: flat(kind, 0, inner, w, h, 0, 0x1908, 0x1406, (F * len(data))(*data) if data else None)
    error() if d == 0 else None; return t


def unit(n, t, kind=0x0DE1): active(0x84C0 + n); bind(kind, t)


def canvas(*ts):
    f = new('glGenFramebuffers'); frame(0x8D40, f)
    for k, t in enumerate(ts): hang(0x8D40, 0x8CE0 + k, 0x0DE1, t, 0)
    into(len(ts), (U * len(ts))(*[0x8CE0 + k for k in range(len(ts))])); return f


def draw(f, w, h): frame(0x8D40, f); port(0, 0, w, h); triangle(4, 0, 3)


def smooth(a, b, x): x = min(max((x - a) / (b - a), 0), 1); return x * x * (3 - 2 * x)


def noise():
    """As `grain` in src/scene.blood: octaves of smooth noise that repeats, stretched to 0..1."""
    r = random.Random(5); field = [0.0] * 65536; share = 1.0; n = 4
    while n <= 256:
        q = [[r.random() for _ in range(n)] for _ in range(n)]; c = 256 // n; ease = [smooth(0, 1, i % c / c) for i in range(256)]
        for y in range(256):
            a, b, v = q[y // c], q[(y // c + 1) % n], ease[y]
            for x in range(256):
                k = x // c; l = (k + 1) % n; u = ease[x]
                field[y * 256 + x] += share * ((a[k] * (1 - u) + a[l] * u) * (1 - v) + (b[k] * (1 - u) + b[l] * u) * v)
        share *= 0.5; n *= 2
    low, high = min(field), max(field)
    return [x for f in field for x in [(f - low) / (high - low)] * 3 + [1.0]]


HALF = math.tan(0.785375 / 2)


def scene(night=True, rain=0.0, cover=1.0, high=0.0, eye=9.0, tilt=0.35, beam=(1.5, 1.4, 1.2)):
    """Fills the block of `Frame` and answers what the programs of the air want besides."""
    wide = HALF * W / H; level = math.cos(math.asin(high))
    on, up, right, at_ = (0, -math.sin(tilt), math.cos(tilt)), (0, math.cos(tilt), math.sin(tilt)), (1, 0, 0), (500, eye, 500)
    dot = lambda a, b: sum(x * y for x, y in zip(a, b))
    rows = [[x / wide for x in right] + [-dot(right, at_) / wide], [x / HALF for x in up] + [-dot(up, at_) / HALF], [*on, -dot(on, at_) - 0.2], [*on, -dot(on, at_)]]
    view = [rows[r][c] for c in range(4) for r in range(4)]
    sun, moon = (0.3 * level, high, 0.954 * level), (0.5, 0.7, 0.51); none = [0.0] * 4
    glow = (0.078, 0.048, 0.028) if night else (0, 0, 0); grey = (0.02, 0.02, 0.025) if night else (0.3, 0.31, 0.33)
    dome = [0.45 * g + d for g, d in zip(glow, (0.01, 0.01, 0.012) if night else (0.4, 0.45, 0.55))]
    lamp = (*moon, 0) if night else (*sun, 1); shine = (0.01, 0.01, 0.015, 1) if night else (*beam, 0)
    words = [*view, *none * 12, *at_, 20, *(wide * x for x in right), 0.001, *(HALF * x for x in up), 0, *on, 0, *lamp, *shine, 0.02, 0.02, 0.03, 1,
             0.05, 0.05, 0.05, 0.001, 0.05, 0.036, 0.026, 1, *sun, cover, *moon, float(night), 0.5, rain, 0, 0, *none, W, H, 0, 1, *none * 5, *dome, 0, *view, *none]
    block(0x8A11, 0, new('glGenBuffers')); fill(0x8A11, len(words) * 4, (F * len(words))(*words), 0x88E4)
    s = (0.5, 0.5, 0.5) if night else (1.0, 0.95, 0.9)
    return {'sun_': (*s, smooth(0.72, 1.0, cover)), 'moon_': (0.01, 0.012, 0.018, 0.17 * rain), 'grey_': (*grey, 0.7), 'glow_': (*glow, 0.0),
            'sort_': (cover, smooth(0.35, 0.95, rain), 0, 0)}


def begin(p, light, **more):
    use(p)
    for name, v in {**light, **more}.items():
        n = where(p, name.encode())
        if n >= 0: set4(n, *v)


M, R = const('sky', 'MARCH'), const('sky', 'READ'); cl = lambda n: const('clouds', n)
fn('glBindVertexArray', None, U)(new('glGenVertexArrays'))
billow, around, between, march, mend, sky = (program(f) for f in ('#version 430 core\n' + cl('NOISE_F'), full(HEAD, 0, M + const('sky', 'AROUND_F')),
    full(HEAD, 0, M + const('sky', 'BETWEEN_F')), full(HEAD, 0, M + R + cl('FIELD') + cl('CLOUD_F')), full(HEAD, 0, M + cl('MEND_F')), full('', 1, sh('SKY_F'))))
S = 48; w, h = W // 2, H // 2
puffs = texture(S, S, 0x822B, 0x2901, d=S); use(billow); image(0, puffs, 0, 1, 0, 0x88B9, 0x822B); draw(canvas(texture(S, S, 0x8814)), S, S); wait(-1)
way, echo = (texture(4, 4, 0x8814, data=[x] * 64) for x in (0.8, 0.03)); shade = texture(1, 1, 0x8814, data=[1.0] * 4); grain = texture(256, 256, 0x8814, 0x2901, noise())
ring, air = texture(256, 128, 0x881A, 0x2901), texture(64, 36, 0x881A, d=32); fresh, far, whole, seen = texture(w, h, 0x881A), texture(w, h, 0x822D), texture(w, h, 0x881A), texture(W, H, 0x8814)
on_ring, on_nothing, on_fresh, on_whole, on_seen = canvas(ring), canvas(texture(64, 36, 0x8814)), canvas(fresh, far), canvas(whole), canvas(seen)


def rows(light):
    unit(22, shade); unit(4, grain); unit(0, way); unit(1, echo)
    begin(around, light); draw(on_ring, 256, 128)
    begin(between, light); image(0, air, 0, 1, 0, 0x88B9, 0x881A); draw(on_nothing, 64, 36); wait(-1)
    unit(17, ring); unit(19, air, 0x806F); unit(2, puffs, 0x806F)
    begin(march, light, spot_=(0, 0, 0, 96)); draw(on_fresh, w, h)
    unit(0, fresh); unit(1, far); begin(mend, light, spot_=(0, 0, 0, 1)); draw(on_whole, w, h)
    unit(27, whole); use(sky); draw(on_seen, W, H)
    b = (F * (W * H * 4))(); grab(0, 0, W, H, 0x1908, 0x1406, b)
    return [sum(b[((H - 1 - y) * W + x) * 4 + 1] for x in range(W)) / W for y in range(H)]


bad = 0
day = {'night': False, 'high': 0.6}
for name, kind in (('dry night', {}), ('rainy night', {'rain': 0.8}), ('closed day', day), ('rainy day', {**day, 'rain': 0.8}),
                   ('sunset', {'night': False, 'high': 0.05, 'cover': 0.95, 'beam': (1.0, 0.5, 0.2)}),
                   ('rainy night from 600 m', {'rain': 0.8, 'eye': 36, 'tilt': 0.3}), ('night from 1100 m', {'eye': 70, 'tilt': 0.3})):
    a = rows(scene(**kind)); level = int(H / 2 * (1 - math.tan(kind.get('tilt', 0.35)) / HALF)); near = range(level - 40, level - 2)
    dip = max((min(a[y - 6], a[y + 6]) - a[y]) / a[y] for y in near); step = max(abs(a[y + 2] - a[y]) / a[y] for y in near)
    ok = min(a) > 0 and dip <= DIP and step <= STEP; bad += not ok
    print('%-5s %-24s darkest row %4.1f %% under its neighbours, largest step %4.1f %%' % ('ok' if ok else 'WRONG', name, 100 * max(dip, 0), 100 * step))
sys.exit(bad > 0)
