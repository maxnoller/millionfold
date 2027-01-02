#!/usr/bin/env python3
"""shaders.py [card]   Translates the shaders of the city from the sources of this folder, without a window and without a build, and
prints what the driver complains about. Seconds instead of minutes, as a computer without a graphics card does it. With `card` the
graphics card does it, when it is its turn: tools/card.sh picture python3 tools/shaders.py card. Do both, because the two forgive
different mistakes. New programs: add a line at the end."""
import ctypes as C, os, re, sys
card='card' in sys.argv
if card and os.path.exists('/tmp/millionfold-gpu.lock') and not os.environ.get('MILLIONFOLD_TURN'):
    print('The graphics card is shared here. Call it as: tools/card.sh picture python3 tools/shaders.py card',file=sys.stderr); sys.exit(77)
def const(f,n):
    s=open(f'src/{f}.blood').read(); m=re.search(r'const '+n+r'\b[^=]*= r#"(.*?)"#',s,re.S)
    if not m: sys.exit(f'no {n} in {f}')
    return m[1]
sh=lambda n:const('shaders',n)
E=C.CDLL('libEGL.so.1'); E.eglGetProcAddress.restype=C.c_void_p; E.eglGetProcAddress.argtypes=[C.c_char_p]
def fn(n,r,*a): return C.CFUNCTYPE(r,*a)(E.eglGetProcAddress(n.encode()))
V=C.c_void_p; I=C.c_int
devs=(V*8)(); k=I(); fn('eglQueryDevicesEXT',I,I,C.POINTER(V),C.POINTER(I))(8,devs,C.byref(k))
gpd=fn('eglGetPlatformDisplayEXT',V,I,V,V)
traits=fn('eglQueryDeviceStringEXT',C.c_char_p,V,I)
E.eglInitialize.argtypes=[V,V,V]; E.eglCreateContext.restype=V; E.eglCreateContext.argtypes=[V,V,V,C.POINTER(I)]; E.eglMakeCurrent.argtypes=[V]*4; E.eglBindAPI.argtypes=[I]; E.eglTerminate.argtypes=[V]
ok=False
for i in range(k.value):
    if card==(b'software' in (traits(devs[i],0x3055) or b'')): continue
    d=gpd(0x313F,devs[i],None)
    if not d or not E.eglInitialize(d,None,None): continue
    E.eglBindAPI(0x30A2); x=E.eglCreateContext(d,None,None,(I*7)(0x3098,4,0x30FB,3,0x30FD,1,0x3038))
    if x and E.eglMakeCurrent(d,None,None,x):
        s=fn('glGetString',C.c_char_p,I)(0x1F01).decode(); ok=True; print(s); break
if not ok: sys.exit('no context')
cs=fn('glCreateShader',I,I); ss=fn('glShaderSource',None,I,I,C.POINTER(C.c_char_p),V); cc=fn('glCompileShader',None,I); gi=fn('glGetShaderiv',None,I,I,C.POINTER(I)); gl=fn('glGetShaderInfoLog',None,I,I,V,C.c_char_p)
cp=fn('glCreateProgram',I); at=fn('glAttachShader',None,I,I); lk=fn('glLinkProgram',None,I); pi=fn('glGetProgramiv',None,I,I,C.POINTER(I)); pl=fn('glGetProgramInfoLog',None,I,I,V,C.c_char_p)
N=re.search(r'const N: u64 = (\d+)',open('src/world.blood').read())[1]
AIR='#define AIR_FAR 5200.0\n#define CLOUDS_REACH 800.0\n'
def full(define,light,body): return '#version 430 core\n#define MAP %s.0\n'%N+AIR+define+sh('FRAME')+(const('sky','READ')+sh('LIGHT')+const('scans','GLSL')+const('surfaces','SURFACES') if light else '')+body
bad=0
def prog(name,v,f):
    global bad; p=cp(); r=I(); b=C.create_string_buffer(6000)
    for t,x in ((0x8B31,v),(0x8B30,f)):
        o=cs(t); ss(o,1,(C.c_char_p*1)(x.encode()),None); cc(o); gi(o,0x8B81,C.byref(r))
        if not r.value: gl(o,6000,None,b); bad+=1; print(name,'vertex' if t==0x8B31 else 'fragment',b.value.decode()[:1500])
        at(p,o)
    lk(p); pi(p,0x8B82,C.byref(r))
    if not r.value: pl(p,6000,None,b); bad+=1; print(name,'link',b.value.decode()[:600])
    else: print('ok',name)
COV,SUR,PLA=(const('decor_draw',n) for n in('COVERS','SURFACE','PLACE'))
M='#define MELT 0.25\n'; F='#define FAR\n'
arch=''.join(re.findall(r'= r#"(.*?)"#',open('src/arch_glsl.blood').read(),re.S))
tables='const vec3 ARCH_PAL[256]=vec3[256]('+','.join(['vec3(0.5)']*256)+');\nconst vec4 ARCH_OPEN[64]=vec4[64]('+','.join(['vec4(0.5)']*64)+');\n'; arch=tables+arch
houses=arch+COV+SUR+const('roadglsl','STREET')+const('roadglsl','PAVING')+sh('MESH_F'); st=PLA+'#ifdef LIVE\n'+const('people','BONES')+'#endif\n'+sh('MESH_V')
prog('land',full('',0,sh('LAND_V')),full('',1,COV+const('ground_draw','PAINTED')+const('country','FIELDS')+sh('LAND_F')))
prog('land_bare',full('',0,sh('LAND_V')),full('#define BARE\n',1,COV+const('ground_draw','PAINTED')+const('country','FIELDS')+sh('LAND_F')))
prog('land_far',full('',0,sh('LAND_V')),full(F,1,COV+const('ground_draw','PAINTED')+const('country','FIELDS')+sh('LAND_F')))
prog('water',full('',0,const('waves','CORNERS')),full('',1,const('waves','SURFACE')+const('waves','FRAGMENT')))
prog('solid',full('',0,sh('SOLID_V')),full('',1,sh('SOLID_F')))
prog('mesh',full(M,0,st),full(M,1,houses))
P='#define PLAIN\n'
prog('live',full('#define LIVE\n',0,st),full('#define LIVE\n',1,sh('LIVE_F')))
prog('live_cast',full('#define LIVE\n#define CAST\n',0,st),full('',0,sh('DEPTH_F')))
prog('mesh_plain',full(P,0,st),full(P,1,houses))
H='#define HOUSE\n'; own=tables+const('arch_glsl','OWN')
for n,d in ('house',H+M),('house_plain',H+P),('house_away',H+P+'#define AWAY\n'),('house_away_melt',H+P+'#define AWAY\n'+M): prog(n,full(d,0,own+st),full(d,1,houses))
prog('mesh_far',full(F,0,st),full(F,1,houses))
FL=lambda *n:''.join(const('flora_glsl',k) for k in n); T=M+'#define THIN 260.0\n#define PICTURES 22\n#define VIEWS 99\n'; K='#define CAST\n'
prog('trees',full(T,0,FL('TREE','NEAR_V')),full(T,1,FL('YEAR','GREEN','NEAR_F')))
prog('trees_cast',full(T+K,0,FL('TREE','NEAR_V')),full(T+K,0,FL('YEAR','NEAR_CAST_F')))
prog('tree_pictures',full(T,0,'#define LENDS\n'+const('sky','READ')+sh('LIGHT')+FL('YEAR','GREEN','TREE','FAR_V')),full(T+'#define LENT\n',1,FL('YEAR','GREEN','FAR_F')))
prog('tree_pictures_cast',full(T+K,0,FL('TREE','FAR_V')),full(T+K,0,FL('YEAR','FAR_CAST_F')))
prog('tree_portrait',FL('TAKE_V'),FL('TAKE_F')); prog('tree_copy',FL('COPY_V'),FL('COPY_F')); prog('leaf_sheet',const('leafsheet','LEAF_V'),const('leafsheet','LEAF_F'))
A='#define ABOVE\n'+const('sward','ABOVE'); sw=lambda n:const('sward',n)
prog('land from above',full('',0,A+sh('LAND_V')),full('',1,A+COV+const('ground_draw','PAINTED')+const('country','FIELDS')+sh('LAND_F')))
prog('lawns from above',full('',0,A+PLA+sh('MESH_V')),full('',1,A+COV+const('roadglsl','STREET')+const('roadglsl','PAVING')+sw('ABOVE_F')))
prog('blades',full('',0,'#define LENDS\n'+const('sky','READ')+sh('LIGHT')+'#define BLOCK 0.1\n#define REACH 0.94\n#define BLADES 6000.0\n'+sw('ABOVE')+sw('BLADE_V')),full('#define LENT\n',1,sw('BLADE_F')))
prog('head',full('',0,sh('HEAD_V')),full('',1,sh('HEAD_F')))
prog('smoke',full('',0,'#define PUFFS 14.0\n'+sh('SMOKE_V')),full('',1,sh('SMOKE_F')))
prog('rain',full('',0,sh('FULL_V')),full('',1,const('raindrops','FALL_F')))
prog('sky',full('',0,sh('FULL_V')),full('',1,sh('SKY_F')))
HEAD='#define AIR vec3(1)\n#define DUST vec3(1)\n#define OZONE vec3(1)\n#define AIR_HIGH 8.0\n#define DUST_HIGH 1.2\n#define DUST_KEEPS 0.9\n#define DUST_G 0.7\n'
for n in ('AROUND_F','BETWEEN_F'): prog('sky '+n,full('',0,sh('FULL_V')),full(HEAD,0,const('sky','MARCH')+const('sky',n)))
cl=lambda n:const('clouds',n)
prog('clouds noise',full('',0,sh('FULL_V')),'#version 430 core\n'+cl('NOISE_F'))
for n,b in (('march',const('sky','READ')+cl('FIELD')+cl('CLOUD_F')),('mend',cl('MEND_F')),('shade',cl('FIELD')+cl('SHADE_F')),('flat',cl('FLAT_F'))): prog('clouds '+n,full('',0,sh('FULL_V')),full(HEAD,0,const('sky','MARCH')+b))
prog('post',full('',0,sh('FULL_V')),full('',0,sh('FILM')+sh('POST_F')))
prog('photo',const('post','FULL'),const('post','SHARED')+sh('FILM')+const('post','FINISH'))
prog('meter',full('',0,sh('FULL_V')),full('',0,sh('METER_F')))
prog('nearby',full('',0,sh('FULL_V')),full('',0,const('nearby','NEARBY_F')))
prog('smooth',full('',0,sh('FULL_V')),full('',0,const('nearby','SMOOTH_F')))
prog('widen',full('',0,sh('FULL_V')),full('',0,const('nearby','WIDEN_F')))
prog('wet',full('',0,sh('FULL_V')),full('',1,const('wet','WET_F')))
prog('steady',full('',0,sh('FULL_V')),full('',0,const('steady','STEADY_F')))
print('errors',bad); sys.exit(bad>0)
