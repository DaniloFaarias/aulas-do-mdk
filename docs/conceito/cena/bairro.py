import sys;sys.path.append('/tmp/claude-0/s/199993119519/scratchpad/cena')
from base import *
# beira-mar em curva: mar à esquerda, casas subindo o morro à direita
cx=lambda y:.0042*(y-8)**2 if y>8 else 0
def ang(y):return math.atan2(cx(y+.5)-cx(y-.5),1)
def P(y,l,z=0):a=ang(y);return (cx(y)+l*math.cos(a),y-l*math.sin(a),z)
def faixa(l0,l1,z0,m,y0=-24,y1=190,z1=None,liso=False):
    z1=z0 if z1 is None else z1;v=[];f=[];ys=[y0+i*2.5 for i in range(int((y1-y0)/2.5)+1)]
    for y in ys:v+=[P(y,l0,z0),P(y,l1,z1)]
    return malha('f',v,[(2*i,2*i+1,2*i+3,2*i+2) for i in range(len(ys)-1)],m,liso=liso)
asf=mat('asfalto',(.10,.097,.095),.85,ruido=.35,rep=30);cal=mat('calcada',(.45,.42,.37),.9,ruido=.2,rep=14);areia=mat('areia',(.62,.50,.32),1,ruido=.2,rep=6);br=mat('branca',(.62,.62,.58),.7,ruido=.2);am=mat('am',(.62,.42,.05),.7,ruido=.2);gr=mat('grama',(.13,.19,.06),1,ruido=.45,rep=5)
faixa(-5,5,0,asf);faixa(5,8.6,.15,cal);faixa(-9.5,-5,.15,cal);faixa(-5.02,-5,.15,cal,z1=0);faixa(-10,-9.5,.65,cal);faixa(-9.5,-9.49,.65,cal,z1=.15);faixa(-10.05,-10,-.9,cal,z1=.65);faixa(-32,-10,-1.9,areia,z1=-.7);faixa(8.6,60,.15,gr,z1=.25)
faixa(-.2,-.08,.012,am);faixa(.08,.2,.012,am)
for y in range(-20,170,5):malha('t',[P(y,-4.7,.012),P(y,-4.58,.012),P(y+5.1,-4.58,.012),P(y+5.1,-4.7,.012)],[(0,1,2,3)],br)
mar=mat('mar',(.015,.13,.17),.12);t=mar.node_tree;bs=next(n for n in t.nodes if n.type=='BSDF_PRINCIPLED');n=t.nodes.new('ShaderNodeTexNoise');n.inputs['Scale'].default_value=.55;n.inputs['Detail'].default_value=6;g=t.nodes.new('ShaderNodeNewGeometry');bp=t.nodes.new('ShaderNodeBump');bp.inputs['Strength'].default_value=.35;t.links.new(g.outputs['Position'],n.inputs[0]);t.links.new(n.outputs[0],bp.inputs['Height']);t.links.new(bp.outputs[0],bs.inputs['Normal'])
malha('mar',[(-900,-60,-1.65),(300,-60,-1.65),(300,1500,-1.65),(-900,1500,-1.65)],[(0,1,2,3)],mar)
esp=mat('espuma',(.85,.88,.86),.6,ruido=.1);faixa(-28.6,-27.7,-1.62,esp);faixa(-31.5,-31.0,-1.62,esp)
# morros: um do lado das casas e uma ponta entrando no mar
def morro(x0,x1,y0,y1,h,cxx,cyy,sx,sy,m,k=0):
    v=[];n=46;H=lambda x,y:h*math.exp(-((x-cxx)/sx)**2-((y-cyy)/sy)**2)*(1+.18*math.sin(x*.05+k)+.13*math.sin(y*.07+k*2))-2.2
    for j in range(n):
        for i in range(n):x=x0+(x1-x0)*i/(n-1);y=y0+(y1-y0)*j/(n-1);v.append((x,y,H(x,y)))
    malha('morro',v,[(j*n+i,j*n+i+1,(j+1)*n+i+1,(j+1)*n+i) for j in range(n-1) for i in range(n-1)],m,liso=True);return H
mt=mat('mato',(.09,.14,.045),1,ruido=.45,rep=.7)
H=morro(20,330,10,360,62,150,170,95,120,mt);H2=morro(-260,140,300,620,58,20,430,110,75,mt,2)
k=0
for y in range(-14,150,15):
    p=P(y,17.5,.15);casa([0,4,2,5,1,3,10,6,8,11][k%10],p,-math.pi/2-ang(y),5.6);k+=1
    q=P(y+7.2,9.6);caixa((.2,14.6,1.0),(q[0],q[1],.65),mat('muro%d'%(k%4),[(.72,.68,.6),(.62,.42,.3),(.5,.56,.55),(.75,.62,.36)][k%4],.9,ruido=.2),-ang(y+7)) if k%3 else None
for _ in range(70):
    x=R.uniform(40,170);y=R.uniform(25,220);h=H(x,y)
    if h>4 and x-cx(y)>32:casa(R.randrange(12),(x,y,h-.5),-math.pi/2+R.uniform(-.5,.5),5.2)
for _ in range(110):
    x=R.uniform(35,200);y=R.uniform(20,260);h=H(x,y)
    if h>1 and x-cx(y)>30:arvore((x,y,h-.3),R.uniform(6,10),R.uniform(0,6))
for i,y in enumerate(range(-1,165,11)):palmeira(P(y,-7.4,.1),8.5+1.8*math.sin(y),y,['palm_straight','palm_bend'][i%2])
for y in(4,33,60):palmeira(P(y,9.6,.1),7,y*2)
pau=mat('poste',(.25,.25,.25),.6)
for y in range(12,160,24):
    a=ang(y);p=Vector(P(y,-5.6,.15));cil(.09,7,p+Vector((0,0,3.5)),pau,n=8);tubo(p+Vector((0,0,6.9)),p+Vector((2*math.cos(a),-2*math.sin(a),7.3)),.05,pau);caixa((.6,.22,.1),p+Vector((2.1*math.cos(a),-2.1*math.sin(a),7.3)),pau,-a)
# quiosque e guarda-sóis
for i in range(12):
    q=P(8+i*9+R.uniform(-2,2),R.uniform(-22,-14));z=-1.1;cil(.04,2.2,(q[0],q[1],z+1.0),br,n=6);c=[(.7,.1,.08),(.85,.6,.08),(.08,.3,.55)][i%3]
    malha('gs',[(q[0]+1.5*math.cos(a*math.tau/10),q[1]+1.5*math.sin(a*math.tau/10),z+1.75) for a in range(10)]+[(q[0],q[1],z+2.25)],[(a,(a+1)%10,10) for a in range(10)],[mat('gs%d'%(i%3),c,.8)])
carro('perua',P(5.5,1.9),math.pi,'red');carro('hatch',P(19,-1.9),-ang(19),'yellow');carro('seda',P(36,1.9),math.pi-ang(36));carro('van',P(52,-1.9),-ang(52),'grey');carro('hatch',P(27,4.0),math.pi-ang(27));carro('barca',P(72,1.9),math.pi-ang(72),'green')
boneco('davi',P(2.5,-6.1,.15),math.pi+.2,'anda');boneco('kevin',P(2.0,-7.3,.15),math.pi-.35,'anda');boneco('gente_4',P(17,-7.8,.15),.2,'anda');boneco('gente_7',P(24,7.2,.15),0,'anda')
sol(.30,-1.95+3.4,5.5,(1,.62,.34),1.2);ceu((.18,.28,.55),(1.0,.52,.28),1.15,.75,(1,.62,.45));neblina((.98,.58,.38),60,520,.72)
foto('praia',(-3.2,-9.5,3.6),(-1.2,20,3.1),26,expo=.6)
