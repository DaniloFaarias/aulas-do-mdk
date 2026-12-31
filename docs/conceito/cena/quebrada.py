import sys;sys.path.append('/tmp/claude-0/s/199993119519/scratchpad/cena')
from pecas import *
asf=mat('asfalto',(.105,.098,.092),.9,ruido=.45,rep=16);cal=mat('calcada',(.40,.36,.31),.95,ruido=.3,rep=10);am=mat('am',(.60,.40,.06),.8,ruido=.35);br=mat('br',(.58,.56,.50),.8,ruido=.35);seco=mat('seco',(.34,.27,.13),1,ruido=.45,rep=4);con=mat('concreto',(.42,.385,.34),.95,ruido=.28,rep=3)
pl=lambda x0,x1,y0,y1,z,m:malha('pl',[(x0,y0,z),(x1,y0,z),(x1,y1,z),(x0,y1,z)],[(0,1,2,3)],m)
pl(-400,400,-60,900,-.02,seco);pl(-9,9,-30,420,0,asf)
for s in(-1,1):caixa((3.2,450,.16),(s*10.6,195,.08),cal)
for x in(-.12,.12):pl(x-.06,x+.06,-30,420,.012,am)
for y in range(-20,380,7):
    for x in(-4.4,4.4):pl(x-.07,x+.07,y,y+3,.012,br)
esc=mat('remendo',(.045,.043,.042),.95,ruido=.2)
for _ in range(16):x=R.uniform(-8,7);y=R.uniform(-2,80);pl(x,x+R.uniform(.5,1.8),y,y+R.uniform(.8,4),.006,esc)
# viaduto
yv=50;zv=8.2;caixa((420,13,1.1),(0,yv,zv-.55),con);caixa((420,.35,1.1),(0,yv-6.4,zv+.5),con);caixa((420,.35,1.1),(0,yv+6.4,zv+.5),con)
for x in(-46,-28,-13.4,13.4,28,46,64):
    caixa((1.7,9,1.0),(x,yv,zv-1.55),con)
    for d in(-3,3):cil(.75,zv-2,(x,yv+d,(zv-2)/2),con,n=14)
g=Grupo((0,yv-6.62,0));g.cx((7.4,.12,1.9),(-3.4,-.1,zv+1.9),mat('verde',(.02,.20,.09),.5));g.tx('CENTRO ↑\nPRAIA  →',(-3.4,-.18,zv+1.9),.62,mat('lb',(.9,.9,.86),.5,brilho=.2))
for x in(-6.5,-.3):g.cx((.12,.12,3),(x,.05,zv+1),fer_())
pichacao(g,9.5,-.02,zv-.5,'MDK MANDRAKE',.95,(.65,.62,.56),(.6,.1,.1))
carro('baú',(6,yv-2.6,zv),math.pi/2,'grey');carro('hatch',(-17,yv-2.6,zv),math.pi/2,'red');carro('van',(24,yv+2.6,zv),-math.pi/2,'grey')
# casas dos dois lados
y=4
k=0
for lado in(-1,1):
    y=21.5 if lado<0 else 25;k=0
    while y<230:
        w=R.uniform(7.2,9.6)
        if not(yv-9-w/2<y+w/2<yv+9+w/2):
            fr=lado*(13 if (lado<0 and k==0) or (lado>0 and k==0) else 16.2)
            laje((fr,y+w/2,0),math.pi/2 if lado<0 else -math.pi/2,w-.3,R.uniform(8,10),R.choice((1,2,2,2,3)) if k>0 else 2,cru=R.random()<.3,boteco=('BOTECO DO JOJO' if lado<0 and k==0 else ('MERCEARIA' if lado>0 and k==0 else None)));k+=1
        y+=w+R.choice((.2,.2,1.5,4))
# muro pichado no primeiro plano à esquerda e terreno baldio
g=Grupo((-12.6,12,0),math.pi/2);mr=mat('muro',(.50,.45,.38),.95,ruido=.3,rep=2);g.cx((17,.22,2.7),(0,.1,1.35),mr);g.cx((17.1,.4,.14),(0,.1,2.75),con)
pichacao(g,-4.6,-.03,1.3,'MDK',2.5,(.80,.48,.03),(.7,.1,.1));pichacao(g,1.6,-.03,1.3,'CEBOLA',1.5,(.06,.42,.52),(.7,.1,.1));pichacao(g,6.9,-.03,1.4,'67',1.8,(.66,.06,.10),(.7,.1,.1))
# posto de gasolina à direita
px,py=21,10;caixa((18,20,.12),(px,py,.05),cal);caixa((13,12,.7),(px-1,py,5.3),mat('cob',(.72,.70,.64),.6));caixa((13.1,12.1,.35),(px-1,py,5.25),mat('cobv',(.65,.13,.04),.5))
for d in(-3.8,3.8):cil(.22,5,(px-1,py+d,2.5),mat('cob',(0,0,0)),n=10)
for d in(-2.2,2.2):
    caixa((1.2,.7,.2),(px-1,py+d,.2),con);caixa((.75,.5,1.55),(px-1,py+d,1.05),mat('bomba',(.62,.10,.04),.45));caixa((.79,.4,.4),(px-1,py+d,1.45),mat('visor',(.06,.08,.07),.3))
g=Grupo((px-7.6,py,0),-math.pi/2);g.tx('POSTO COMETA',(0,-.1,5.33),.62,mat('lb',(0,0,0)));caixa((7,8,3.4),(px+8,py+1,1.7),mat('lojap',(.62,.58,.50),.9,ruido=.15));g=Grupo((px+4.45,py+1,0),-math.pi/2);g.cx((5.4,.1,1.9),(0,-.02,1.35),vid_());g.cx((7.6,.2,.6),(0,-.1,3.1),mat('cobv',(0,0,0)));g.tx('CONVENIÊNCIA',(0,-.25,3.1),.42,mat('lb',(0,0,0)))
for x in(12.7,):
    cil(.16,8,(x,1.2,4),con,n=8);caixa((2.6,.35,2.6),(x,1.2,8.6),mat('cobv',(0,0,0)));g=Grupo((x,1.0,0));g.tx('COMETA\n5,89',(0,-.05,8.6),.62,mat('lb',(0,0,0)))
carro('perua',(px-3.4,py+1.6,.1),.02,'blue')
# palmeiras altas, postes e fios
for y in(3,21,38,66,84,104,126,150):
    palmeira((-14.2 if y<20 else -11.2,y+4,.1),R.uniform(12,15),y);palmeira((11.4,y+8,.1),R.uniform(12,15),y*2)
pau=mat('poste',(.22,.15,.10),.95,ruido=.3);fio=mat('fio',(.015,.015,.015));ant=None
for y in(-6,17,40,62,86,112,140):
    p=Vector((-9.9,y,0));cil(.15,9.5,p+Vector((0,0,4.75)),pau,n=8);caixa((2.3,.12,.14),p+Vector((0,0,8.9)),pau);caixa((1.8,.12,.14),p+Vector((0,0,8.0)),pau);cil(.28,.8,p+Vector((.4,0,7.2)),mat('trafo',(.35,.36,.36),.6),n=10)
    a=[p+Vector((o,0,z)) for o,z in((-1,9),(-.4,9),(.4,9),(1,9),(-.8,8.1),(.8,8.1),(.1,6.6),(.15,6.4))]
    if ant:
        for q,r in zip(ant,a):
            u=q
            for i in range(1,8):t=i/7;n=q.lerp(r,t)-Vector((0,0,3.0*t*(1-t)));tubo(u,n,.018,fio,4);u=n
    ant=a
# prédios do centro lá longe, no meio da fumaça
for _ in range(42):x=R.gauss(20,70);h=R.uniform(30,105)*math.exp(-((x-20)/75)**2)+12;caixa((R.uniform(13,20),14,h),(x,R.uniform(480,620),h/2),mat('longe%d'%R.randrange(3),[(.42,.38,.36),(.5,.42,.36),(.33,.33,.38)][R.randrange(3)],.8))
carro('barca',(2.6,9.5,0),math.pi,'green');carro('seda',(-2.4,20,0),0,'red');carro('taxi',(6.6,33,0),math.pi);carro('van',(-6.6,42,0),0,'lightorange');carro('hatch',(2.4,60,0),math.pi,'yellow');carro('perua',(-2.4,76,0),0,'red');carro('sucata',(-7.6,14.5,0),.04)
boneco('negueba',(-2.6,1.8,0),math.pi-.1,'anda');boneco('dias',(-11.2,20.2,.16),1.2,'bracos');boneco('gente_5',(-10.4,27.5,.16),.9,'parado');boneco('gente_8',(10.4,17,.16),-.6,'anda');boneco('gente_1',(-10.6,29.3,.16),2.2,'bracos')
sol(.36,-.62,6.2,(1,.66,.34),1.2);ceu((.30,.36,.50),(1.0,.56,.24),1.15,.5,(1,.72,.45));neblina((1.0,.58,.28),35,560,.86)
foto('quebrada',(-3.4,-6.4,2.5),(-.9,20,3.9),23,expo=.15,w=1440,h=810)
