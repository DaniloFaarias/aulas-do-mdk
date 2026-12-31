import sys;sys.path.append('/tmp/claude-0/s/199993119519/scratchpad/cena')
from base import *
import numpy as np
# estrada de serra: barranco à direita, vale e cidade embaixo à esquerda
cx=lambda y:16*math.sin(y/48)+.0034*max(0,y-45)**2
cz=lambda y:60-.055*y
def ang(y):return math.atan2(cx(y+.5)-cx(y-.5),1)
def P(y,l,z=0):a=ang(y);return (cx(y)+l*math.cos(a),y-l*math.sin(a),cz(y)+z)
def faixa(l0,l1,z0,m,y0=-20,y1=420,z1=None):
    z1=z0 if z1 is None else z1;v=[];ys=[y0+i*3 for i in range(int((y1-y0)/3)+1)]
    for y in ys:v+=[P(y,l0,z0),P(y,l1,z1)]
    return malha('f',v,[(2*i,2*i+1,2*i+3,2*i+2) for i in range(len(ys)-1)],m)
from mathutils import noise
def H(x,y):
    yy=max(-20,min(420,y));d=x-cx(yy);b=cz(yy);n=noise.noise(Vector((x*.03,y*.03,0)))*5+noise.noise(Vector((x*.11,y*.11,3)))*1.6
    if -7<d<7:return b-.25
    if d>=7:t=d-7;return b-.25+min(t*1.05,34+t*.28)+n*min(1,t/6)
    t=-d-7;return max(1.5,b-.3-t*.95+n*min(1,t/9)*1.3)
xs=np.concatenate([np.arange(-420,-60,10),np.arange(-60,70,2.2),np.arange(70,300,10)]);ys=np.concatenate([np.arange(-24,140,2.5),np.arange(140,520,7)])
v=[(float(x),float(y),H(float(x),float(y))) for y in ys for x in xs];nx=len(xs)
mt=mat('mato',(.075,.11,.032),1,ruido=.55,rep=1.6);malha('chao',v,[(j*nx+i,j*nx+i+1,(j+1)*nx+i+1,(j+1)*nx+i) for j in range(len(ys)-1) for i in range(nx-1)],mt,liso=True)
asf=mat('asfalto',(.085,.083,.085),.85,ruido=.35,rep=20);am=mat('am',(.65,.43,.05),.7,ruido=.2);br=mat('br',(.62,.62,.58),.7,ruido=.2);ter=mat('terra',(.30,.19,.10),1,ruido=.35,rep=4)
faixa(-6.6,6.6,-.06,ter);faixa(-5,5,0,asf);faixa(-.22,-.08,.012,am);faixa(.08,.22,.012,am);faixa(-4.75,-4.6,.012,br);faixa(4.6,4.75,.012,br);faixa(6.6,8.0,-.05,ter,z1=1.6)
gr=mat('guarda',(.55,.56,.57),.35,.7);faixa(-5.62,-5.60,.45,gr,z1=.82)
for y in range(-18,410,4):p=P(y,-5.7,.35);cil(.06,.9,p,gr,n=6)
# vale: planície, mar e a cidade lá embaixo
malha('plan',[(-2600,-100,1.4),(-60,-100,1.4),(700,1500,1.4),(-2600,1500,1.4)],[(0,1,2,3)],mat('plan',(.10,.14,.045),1,ruido=.5,rep=.12))
malha('mar',[(-9000,1150,2),(9000,1500,2),(9000,9000,2),(-9000,9000,2)],[(0,1,2,3)],mat('mar',(.03,.16,.22),.18));malha('areia',[(-2600,1120,1.9),(700,1430,1.9),(700,1500,1.9),(-2600,1190,1.9)],[(0,1,2,3)],mat('areia',(.7,.58,.38),1))
pal=[(.62,.52,.40),(.52,.50,.47),(.60,.36,.24),(.42,.45,.50),(.66,.60,.48)]
for _ in range(620):
    x=R.gauss(-230,170);y=R.gauss(760,120);dd=math.hypot((x+230)/170,(y-760)/120)
    if y>1090 or dd>2.4:continue
    a=.25+.15*math.sin(x/90);u=round((x*math.cos(a)+y*math.sin(a))/27)*27;w=round((-x*math.sin(a)+y*math.cos(a))/24)*24;x,y=u*math.cos(a)-w*math.sin(a),u*math.sin(a)+w*math.cos(a);h=max(5,R.uniform(18,75)*(1-dd/1.7)) if dd<1.5 else R.uniform(5,9)
    caixa((R.uniform(13,19),R.uniform(12,17),h),(x,y,1.4+h/2),mat('p%d'%R.randrange(5),pal[R.randrange(5)],.8),a)
def perto(x,y,l=11):return abs(x-cx(max(-20,min(420,y))))<l
n=0
while n<1000:
    x,y=R.uniform(-150,120),R.uniform(4,470)
    if perto(x,y,13 if x>cx(y) else 15) or (x<cx(y) and x>cx(y)-30 and y<110):continue
    arvore((x,y,H(x,y)-.4),R.uniform(7,14),R.uniform(0,6));n+=1
for y,l in((16,9.5),(40,10)):p=P(y,l);arvore((p[0],p[1],H(p[0],p[1])-.3),9,y)
ped=mat('pedra',(.27,.24,.21),1,ruido=.35,rep=3)
for _ in range(42):
    y=R.uniform(2,170);l=R.uniform(8.2,18);p=P(y,l);r=R.uniform(.5,1.9);vv=[];m=8
    for a in range(5):
        for b in range(m):q=r*math.sin(math.pi*(a+.35)/4.7)*R.uniform(.8,1.15);vv.append((q*math.cos(b*math.tau/m),q*math.sin(b*math.tau/m),r*.8*math.cos(math.pi*a/4)))
    o=malha('pe',vv,[(a*m+b,a*m+(b+1)%m,(a+1)*m+(b+1)%m,(a+1)*m+b) for a in range(4) for b in range(m)]+[tuple(range(m-1,-1,-1))],ped);o.location=(p[0],p[1],H(p[0],p[1])+.1)
# placa de estrada
p=Vector(P(27,6.3));a=-ang(27)
for s in(-1.3,1.3):cil(.07,4.2,p+Vector((s,0,2.1)),gr,n=8)
caixa((5.0,.08,1.7),p+Vector((0,0,3.6)),mat('verde',(.02,.22,.10),.5),a*.4);texto('CIDADE MANDRAKE  2 km\nVILA DA CEBOLA  1 km',p+Vector((0,-.09,3.6)),.34,mat('lbr',(.95,.95,.92),.5,brilho=.2),a*.4)
cil(.05,2.6,P(13.5,-6.2,1.2),gr,n=6);q=Vector(P(13.5,-6.2,2.5));caixa((.85,.05,.85),q,mat('amp',(.85,.55,.03),.5),0).rotation_euler=(0,math.pi/4,0)
carro('barca',P(14.5,2.4),math.pi-ang(14.5),'green');carro('baú',P(41,-2.4),-ang(41),'grey');carro('perua',P(62,2.4),math.pi-ang(62),'blue');carro('hatch',P(88,-2.4),-ang(88),'red')
for y in range(6,400,30):
    p=Vector(P(y,8.6));z=H(p.x,p.y);cil(.13,8.5,(p.x,p.y,z+4),mat('poste',(.22,.15,.09),.95,ruido=.3),n=8);caixa((1.9,.12,.13),(p.x,p.y,z+7.7),mat('poste',(0,0,0)),-ang(y))
sol(.55,-1.15,5.6,(1,.80,.55),1);ceu((.17,.35,.68),(1.0,.78,.56),1.1,.75,(1,.93,.85));neblina((.92,.74,.58),150,2600,.74)
a=P(-3,-2.2,3.7);foto('serra',a,(cx(30)-10,34,cz(30)+.6),25,expo=.25)
