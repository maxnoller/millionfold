# Plants one fault of a list into the sources of a checkout: python3 faults.py LIST N FOLDER. LIST alone says how many there are, LIST N what it is.
import random,re,subprocess,sys
U='48db07e4ee9f9d690c0793716146c587700030f4'; M='dee4c0cc6115dae8933e71df462eabe39aefcf91'; OLD='5964676a5fb5361e04c092efe62eb4b1a2a7f06c'
L='landoffer';K='service_kit';S='standstill';R='render';T='flora'
ui=[
 (L,'several parcels are offered at the price of each alone','        price += millionfold.estate.survey(a.city, piece).price\n        a.city.w.estate[piece] = true\n','        price += millionfold.estate.survey(a.city, piece).price\n'),
 (L,'land that a refused plan needs is the city\'s at once','    a.city.w.estate = move before\n    if pieces.len() == 0','    if pieces.len() == 0'),
 (L,'asking for the price takes the land','    a.city.w.estate = move before\n    a.lots =','    a.lots ='),
 (L,'a price that was not shown yet is paid','!poor) && !poor && !fresh {','!poor) && !poor {'),
 (L,'yesterday\'s price stands on the button','let fresh = o.day != a.city.w.day || o.held != held','let fresh = o.held != held'),
 (L,'after another parcel was bought the old price stands','let fresh = o.day != a.city.w.day || o.held != held','let fresh = o.day != a.city.w.day'),
 (L,'only the first of several parcels is bought','if !a.decree(.Buy { piece }) { break } }','let _ = a.decree(.Buy { piece }); break }'),
 (L,'the button can be pressed without the money','let poor = !a.city.w.unlimited && a.city.w.money < o.price','let poor = false'),
 (K,'Return held down builds again and again','if a.served == .Some((a.tool, p)) { return true }','if false { return true }'),
 (K,'after building the same pointer offers a second place','if a.plan.bare || a.served is .Some(_) { return }','if a.plan.bare { return }'),
 (K,'Return builds where no road is','if a.plan.bare || a.served is .Some(_) { return }','if a.served is .Some(_) { return }'),
 ('errand','an old town is told to unlock what it has','if s.scenario.len() == 0 { millionfold.progress.open_what_stands(mut r.city, r.rules) }','if false { millionfold.progress.open_what_stands(mut r.city, r.rules) }'),
 ('progress','what was pulled down long ago counts as standing','if !b.alive || b.zone != .None || r.design_of(c, i) is .Some(_) { continue }','if b.zone != .None || r.design_of(c, i) is .Some(_) { continue }'),
 (S,'power bought from a neighbour does not end the halt','(a.city.w.build_rev, a.city.w.road_rev, bought)','(a.city.w.build_rev, a.city.w.road_rev, 0u64)'),
 (S,'a lack of water is cured by power','.lack(water, bought.to_f32())','.lack(!water, bought.to_f32())'),
 (S,'power that is sold counts as bought','if d.alive && !d.selling && d.what','if d.alive && d.what'),
 ('errand','an old town halts at once for what it always had','a.alarmed = if new { 0 } else { alarms(a.city) }','a.alarmed = 0'),
]
copies=[
 (R,'a clump ends at its first copy','hi: [std.f32.max(c.hi[0], p.x), ','hi: [c.hi[0], '),
 (R,'the size of copies is not counted at the edge of the picture','look.at(c.lo, c.hi, wide * c.scale)','look.at(c.lo, c.hi, wide)'),
 (R,'the width of a model is not counted at the edge of the picture','let wide = s.reach[r.0] + 0.25','let wide: f32 = 0.0'),
 (R,'the second model of a chunk is chosen by the clumps of the first','.view_of()[first..next]','.view_of()[0..next - first]'),
 ('scene','what stands towards the sun throws no shadow','        around[4] = [0.0; 4]\n',''),
 ('scene','shadows are chosen by what the picture shows','        s.stock.look = .Some(millionfold.render.Look { planes: around, eye: seen })\n',''),
 (T,'trees beyond the edge of a chunk go missing','hi: [std.f32.max(0.0, 0.0)','') ,
 (T,'crowns at the edge of the picture go missing','l.at(lo, hi, tall + 0.1)','l.at(lo, hi, 0.0)'),
 (T,'trees after a square that is left out are the wrong ones','from += some + here','from += some'),
]
copies[6]=(T,copies[6][1],'[x + NOOK + if i == 3 { over } else { 0.0 }, high,','[x + NOOK, high,')
LISTS={'ui':ui,'copies':copies}
def text(c,f): return subprocess.run(['git','show',f'{c}:src/{f}.blood'],capture_output=True,text=True,check=True).stdout
# By chance: a line of the day that is the same in both states, and one thing in it that is changed.
def spots(l):
    out=[]
    for a,b in((' < ',' >= '),(' > ',' <= '),(' == ',' != '),(' != ',' == '),(' <= ',' > '),(' >= ',' < '),(' + ',' - '),(' - ',' + '),(' * ',' / '),(' && ',' || '),(' || ',' && ')):
        for m in re.finditer(re.escape(a),l): out.append(l[:m.start()]+b+l[m.end():])
    for m in re.finditer(r'(?<![\w.])\d[\d_]*(\.\d+)?(?!\w)',l):
        v=m[0].replace('_',''); n=('%r'%(float(v)*2 or 1.0)) if '.' in v else str(int(v)*2 or 1)
        out.append(l[:m.start()]+n+l[m.end():])
    for a,b in(('true','false'),('false','true')):
        for m in re.finditer(rf'\b{a}\b',l): out.append(l[:m.start()]+b+l[m.end():])
    if re.match(r'\s+[\w.\[\]]+ (\+=|-=|=) [^{]*$',l): out.append('')
    return out
def drawn(n=36,seed=20270102):
    g=random.Random(seed); pool=[]
    for f in('city_people','city_growth','city_works'):
        a,b=text(OLD,f).split('\n'),text(M,f).split('\n')
        pool+=[(f,l) for l in b if l.startswith('    ') and not l.strip().startswith('//') and '"' not in l and a.count(l)==1 and b.count(l)==1 and spots(l)]
    g.shuffle(pool); out=[]
    for f,l in pool[:n]:
        x=g.choice(spots(l)); out.append((f,l.strip()+'  =>  '+(x.strip() or 'gone'),'\n'+l+'\n','\n'+x+'\n' if x else '\n'))
    return out
def get(name): return drawn() if name=='day' else LISTS[name]
if __name__=='__main__':
    F=get(sys.argv[1])
    if len(sys.argv)==2: print(len(F)); sys.exit()
    f=F[int(sys.argv[2])]
    if len(sys.argv)==3: print(f'{f[0]}\t{f[1]}'); sys.exit()
    p=f'{sys.argv[3]}/src/{f[0]}.blood'; t=open(p).read(); assert t.count(f[2])==1,(f[1],t.count(f[2]))
    open(p,'w').write(t.replace(f[2],f[3])); print(f'src/{f[0]}.blood')
