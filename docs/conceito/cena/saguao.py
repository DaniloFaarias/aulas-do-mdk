import sys;sys.path.append('/tmp/claude-0/s/199993119519/scratchpad/cena')
from colegio import *
lam=mat('lambri',(.13,.055,.022),.5,ruido=.35,rep=7);lam2=mat('lambri2',(.20,.09,.035),.45,ruido=.3,rep=9);par=mat('parede_s',(.50,.45,.33),.95,ruido=.12,rep=3);tet=mat('teto_s',(.36,.33,.27),.95);p1=mat('p1',(.40,.36,.28),.18,ruido=.18,rep=6);p2=mat('p2',(.07,.09,.075),.18,ruido=.2,rep=6);our=lambda:mat('our2',(.60,.40,.10),.35,.8);tap=mat('tapete',(.30,.035,.035),1,ruido=.2,rep=25)
for i in range(-9,9):
    for j in range(-6,16):malha('p',[(i,j,0),(i+1,j,0),(i+1,j+1,0),(i,j+1,0)],[(0,1,2,3)],p1 if (i+j)%2 else p2)
H=8.2
caixa((18.4,.3,H),(0,16.1,H/2),par);[caixa((.3,24,H),(s*9.15,5,H/2),par) for s in(-1,1)];caixa((18.6,24,.2),(0,5,H+.1),tet)
for x in(-6,-2,2,6):caixa((.35,22,.4),(x,5,H-.2),lam)
for y in(-4,1,6,11):caixa((18,.35,.45),(0,y,H-.22),lam)
# lambri nas paredes
for s in(-1,1):caixa((.12,22,1.3),(s*8.95,5,.65),lam);caixa((.2,22,.12),(s*8.92,5,1.35),lam2)
# mezanino dos lados e no fundo
for s in(-1,1):
    caixa((2.6,20,.35),(s*7.7,6,3.95),lam)
    for y in(-1.5,3.5,8.5,13.5):caixa((.42,.42,3.8),(s*6.55,y,1.9),lam2);caixa((.6,.6,.25),(s*6.55,y,3.7),lam);caixa((.6,.6,.3),(s*6.55,y,.15),lam)
    caixa((.14,20,.12),(s*6.5,6,5.05),lam2)
    for k in range(66):cil(.03,.95,(s*6.5,-3.8+k*.3,4.55),lam2,n=6)
caixa((18,3,.35),(0,14.6,3.95),lam)
for s in(-1,1):
    caixa((4.6,.14,.12),(s*4.3,13.1,5.05),lam2)
    for k in range(15):cil(.03,.95,(s*(2.2+k*.3),13.1,4.55),lam2,n=6)
# escadaria larga
n=20
for i in range(n):
    z=(i+1)*4.12/n;y=6.6+i*.33;caixa((3.9,.34,z),(0,y+.16,z/2),lam2);caixa((2.2,.36,.02),(0,y+.14,z+.012),tap);caixa((2.2,.02,4.12/n),(0,y-.02,z-4.12/n/2),tap)
for s in(-1,1):
    tubo((s*2.02,6.5,1.25),(s*2.02,13.1,5.2),.07,lam,8);caixa((.32,.32,1.5),(s*2.02,6.45,.75),lam);cil(.2,.3,(s*2.02,6.45,1.62),our(),n=12)
    for i in range(n):z=(i+1)*4.12/n;cil(.03,.95,(s*2.02,6.75+i*.33,z+.47),lam2,n=6)
caixa((2.2,13,.015),(0,.1,.01),tap)
# armários de aço nas laterais
for s in(-1,1):
    for k in range(17):
        y=-2.8+k*.62
        if 3.0<y<5.2:continue
        m=mat('arm%d'%(k%3),[(.09,.20,.17),(.075,.17,.145),(.11,.23,.19)][k%3],.45,.3);caixa((.5,.58,2.0),(s*8.65,y,1.05),m);caixa((.02,.5,1.86),(s*8.39,y,1.05),mat('armf',(.13,.27,.22),.4,.3))
        for z in(1.6,1.68,1.76):caixa((.03,.3,.02),(s*8.375,y,z),fer_())
        caixa((.04,.04,.14),(s*8.365,y+.18,1.05),mat('trinco',(.6,.6,.58),.3,.9))
# portas: diretoria, salas
def porta(p,rz,t,no=True):
    g=Grupo(p,rz);g.cx((1.7,.16,2.6),(0,0,1.3),lam);g.cx((1.3,.2,2.3),(0,-.02,1.15),lam2);g.cx((.9,.22,.9),(0,-.03,1.65),mat('fosco',(.62,.60,.46),.6,brilho=.5));g.tx(t,(0,-.16,1.65),.15,mat('pretot',(.03,.03,.03)));g.cl(.05,.12,(.5,-.18,1.05),our(),'Y',10)
porta((8.9,4.1,0),-math.pi/2,'DIRETORIA');porta((-8.9,4.1,0),math.pi/2,'QUÍMICA');porta((-4.6,15.9,0),0,'REFEITÓRIO');porta((4.6,15.9,0),0,'BIBLIOTECA')
for x in(-5.6,5.6):porta((x,15.92,4.12),0,'SALA %d'%(1 if x<0 else 2))
# vitral alto no fundo e brasão
g=Grupo((0,15.95,0));g.cx((3.6,.14,3.3),(0,0,6.1),lam)
for i in range(5):
    for j in range(5):g.cx((.62,.16,.56),(-1.32+i*.66,-.02,4.95+j*.6),mat('vit%d'%((i*2+j*3)%4),[(1,.72,.30),(.95,.35,.14),(.35,.62,.70),(1,.86,.55)][(i*2+j*3)%4],.4,brilho=2.6))
# faixa, quadro de avisos, vitrine de troféus
for s,t in((-1,'MDK'),(1,'67')):
    g=Grupo((s*4.3,12.98,0));g.cx((1.5,.05,2.3),(0,0,2.72),mat('faixa',(.32,.03,.035),1));g.cx((1.5,.06,.1),(0,-.005,1.72),our());g.tx(t,(0,-.06,2.85),.62 if t=='MDK' else .9,our())
g=Grupo((-6.0,5.9,0),.35);g.cx((2.3,.1,1.5),(0,0,1.75),lam);g.cx((2.1,.12,1.3),(0,-.01,1.75),mat('cort',(.45,.28,.13),1,ruido=.3,rep=25));g.cx((.1,.1,1.1),(-.95,0,.5),lam);g.cx((.1,.1,1.1),(.95,0,.5),lam)
for i in range(9):g.cx((R.uniform(.25,.42),.13,R.uniform(.28,.45)),(-.8+(i%5)*.4,-.02,1.45+(i//5)*.52),mat('pap%d'%(i%4),[(.8,.77,.66),(.75,.62,.22),(.30,.48,.56),(.72,.33,.25)][i%4],.95),ry=R.uniform(-.12,.12))
g=Grupo((5.6,6.4,0),-.45);g.cx((2.5,.6,.6),(0,0,.3),lam);g.cx((2.5,.6,.12),(0,0,2.35),lam);v=mat('vid_t',(.9,.97,.95),.03);next(q for q in v.node_tree.nodes if q.type=='BSDF_PRINCIPLED').inputs['Alpha'].default_value=.12;g.cx((2.44,.03,1.7),(0,-.28,1.45),v);g.cx((2.5,.04,1.75),(0,.28,1.45),lam2);g.cx((2.4,.5,.04),(0,0,1.45),lam2)
for x in(-1.22,1.22):g.cx((.06,.6,1.75),(x,0,1.45),lam)
for z in(.6,1.47):
    for i in range(5):x=-.95+i*.47;h=R.uniform(.2,.4);g.cl(.09,.08,(x,0,z+.04),lam,n=10);g.cl(.025,h,(x,0,z+h/2),our(),n=8);g.cl(.12,.2,(x,0,z+h+.08),our(),n=14)
# lustres
for y in(1.5,8.2):
    cil(.03,1.8,(0,y,H-1.0),fer_(),n=6);o=cil(.95,.07,(0,y,H-1.95),our(),n=24)
    for a in range(8):t=a*math.tau/8;p=(.92*math.cos(t),y+.92*math.sin(t),H-1.75);cil(.07,.2,p,mat('vela',(1,.82,.50),.5,brilho=12),n=8)
    lampada((0,y,H-2.3),(1,.76,.46),420,.7)
for s in(-1,1):
    for y in(1,6,11):lampada((s*7.6,y,3.5),(1,.78,.50),42,.2);cil(.16,.1,(s*7.6,y,3.72),mat('vela',(0,0,0)),n=12)
lampada((0,-5.2,6),(.70,.80,1),330,4,'AREA',(0,6,1));lampada((0,14.6,6.2),(1,.70,.38),120,2.2,'AREA',(0,4,1))
boneco('danilo',(-1.5,.9,0),math.pi-.25,'anda');boneco('souza',(-.35,.2,0),math.pi+.12,'anda');boneco('inspetor',(1.0,10.45,2.38+.1),-.1,'bracos')
boneco('mauro',(-7.6,2.0,0),1.2,'parado');boneco('jojo',(3.6,4.2,0),-.6,'bracos');boneco('gente_3',(4.7,3.7,0),-1.6,'parado');boneco('gente_6',(-5.0,4.2,0),2.6,'parado');boneco('gente_9',(-7.5,9.3,4.12),1.2,'bracos');boneco('gente_2',(7.6,2.4,0),2.0,'anda')
ceu((.1,.1,.12),(.12,.11,.10),.6)
foto('saguao',(-1.0,-5.6,2.35),(.25,8,2.9),21,expo=.25,w=1440,h=810)
