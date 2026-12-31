import sys;sys.path.append('/tmp/claude-0/s/199993119519/scratchpad/cena')
from base import *
# avenida que sobe de leve e faz curva: x(y), z(y)
cx=lambda y:0 if y<25 else -((y-25)**2)/330
cz=lambda y:0 if y<30 else ((y-30)**2)/900
def ang(y):return math.atan2(cx(y+.5)-cx(y-.5),1)
def P(y,l,z=0):a=ang(y);return (cx(y)+l*math.cos(a),y-l*math.sin(a),cz(y)+z)
def faixa(l0,l1,z,m,y0=-20,y1=150,dz=0):
    v=[];f=[];n=0
    ys=[y0+i*2 for i in range(int((y1-y0)/2)+1)]
    for y in ys:v+=[P(y,l0,z),P(y,l1,z)]
    for i in range(len(ys)-1):f.append((2*i,2*i+1,2*i+3,2*i+2))
    return malha('faixa',v,f,m)
asf=mat('asfalto',(.085,.083,.085),.85,ruido=.35,rep=30);cal=mat('calcada',(.36,.34,.31),.9,ruido=.22,rep=14);guia=mat('guia',(.46,.45,.42),.9,ruido=.2)
faixa(-7,7,0,asf);faixa(-7.3,-7,.16,guia);faixa(7,7.3,.16,guia);faixa(-12,-7.3,.15,cal);faixa(7.3,12,.15,cal)
for s in(-1,1):
    ys=range(-20,150,2);malha('meio',[q for y in ys for q in(P(y,s*7),P(y,s*7,.16))],[(2*i,2*i+1,2*i+3,2*i+2) for i in range(len(ys)-1)],guia)
ama=mat('amarela',(.62,.42,.05),.7,ruido=.25);bra=mat('branca',(.6,.6,.57),.7,ruido=.25)
faixa(-.22,-.08,.012,ama);faixa(.08,.22,.012,ama)
for y in range(-18,140,6):
    for l in(-3.5,3.5):
        v=[P(y,l-.07,.012),P(y,l+.07,.012),P(y+2.6,l+.07,.012),P(y+2.6,l-.07,.012)];malha('t',v,[(0,1,2,3)],bra)
for i in range(11):
    x=-6.3+i*1.26;malha('fx',[(x,12,.013),(x+.65,12,.013),(x+.65,15.5,.013),(x,15.5,.013)],[(0,1,2,3)],bra)
# juntas da calçada
esc=mat('junta',(.2,.19,.17))
for y in range(-10,120,3):
    for s in(-1,1):malha('j',[P(y,s*7.35,.155),P(y,s*12,.155),P(y+.05,s*12,.155),P(y+.05,s*7.35,.155)],[(0,1,2,3)],esc)
# prédios: direita (olham para -X) e esquerda
D1=[(13,14,'shop_front7','building_front3',2,'ADEGA DO KEVIN',(.45,.08,.1)),(12,14,'shop_front7','building_office5',3,'FLIPERAMA',(.12,.18,.45)),(16,15,'shop_front7','building_l2',2,'PADARIA',(.65,.35,.05)),(13,14,'shop_front7','building_front4',4,'BAZAR',(.1,.4,.25)),(14,15,'building_garage','building_h_windows',5,None,None),(14,14,'shop_front7','building_office5',4,'LANCHES',(.6,.1,.08)),(14,14,'building_garage','building_front3',3,None,None)]
y=-6
for w,d,t,c,a,pl,cp in D1:
    ym=y+w/2;A=ang(ym);p=P(ym,12);dx,dy=math.sin(A),math.cos(A)
    predio((p[0]+dx*w/2,p[1]+dy*w/2,p[2]),-math.pi/2-A,w,d,t,c,a,placa=pl,cor_p=cp or (.3,.3,.3));y+=w+.3
E1=[(14,14,'building_garage','building_front4',2,'OFICINA',(.55,.3,.04)),(15,14,'shop_front7','building_h_windows',2,'MERCADO',(.62,.09,.07)),(12,14,'shop_front7','building_front3',4,'SEBO E DISCOS',(.2,.1,.35)),(16,14,'shop_front7','building_office5',5,'FARMÁCIA',(.06,.35,.3)),(14,14,'building_garage','building_l2',3,None,None),(13,14,'shop_front7','building_front4',4,'HOTEL',(.1,.15,.35)),(15,14,'building_garage','building_front3',3,None,None)]
y=-8
for w,d,t,c,a,pl,cp in E1:
    ym=y+w/2;A=ang(ym);p=P(ym,-12);dx,dy=math.sin(A),math.cos(A)
    predio((p[0]-dx*w/2,p[1]-dy*w/2,p[2]),math.pi/2-A,w,d,t,c,a,placa=pl,cor_p=cp or (.3,.3,.3));y+=w+.3
# morro ao fundo com casas
v=[];f=[];nx,ny=60,30
def hm(x,y):
    e=max(0,min(1,(y-105)/120));return 4+58*e*e*(3-2*e)*(.75+.25*math.sin(x*.021+1.3))+2.5*math.sin(x*.09)*e
for j in range(ny):
    for i in range(nx):x=-300+i*9;yy=100+j*7;v.append((x,yy,hm(x,yy)))
malha('morro',v,[(j*nx+i,j*nx+i+1,(j+1)*nx+i+1,(j+1)*nx+i) for j in range(ny-1) for i in range(nx-1)],mat('mato',(.10,.14,.05),1,ruido=.4,rep=1.2),liso=True)
for _ in range(120):
    x=R.uniform(-170,70);yy=R.uniform(135,235);casa(R.randrange(12),(x,yy,hm(x,yy)-.4),R.uniform(-.5,.5),5)
for _ in range(60):
    x=R.uniform(-200,100);yy=R.uniform(130,250);arvore((x,yy,hm(x,yy)-.3),R.uniform(7,12),R.uniform(0,6))
# postes com fio
pau=mat('poste',(.30,.28,.25),.9,ruido=.2);fio=mat('fio',(.02,.02,.02))
ps=[]
for y in range(-6,130,22):
    p=Vector(P(y,7.9,.15));A=ang(y);ca,sa=math.cos(A),math.sin(A);cil(.16,9,p+Vector((0,0,4.5)),pau,n=8);c=caixa((2.2,.12,.14),p+Vector((0,0,8.5)),pau,-A)
    tubo(p+Vector((0,0,7.6)),p+Vector((-2.4*ca,2.4*sa,8.1)),.05,pau);caixa((.7,.25,.12),p+Vector((-2.6*ca,2.6*sa,8.1)),mat('lum',(.9,.85,.7),brilho=1),-A)
    ps.append([p+Vector((o*ca,-o*sa,z)) for o,z in((-1,8.6),(-.35,8.6),(.35,8.6),(1,8.6),(0,7.2),(.1,6.9))])
for a,b in zip(ps,ps[1:]):
    for q,r in zip(a,b):
        ant=q
        for k in range(1,9):
            t=k/8;n=q.lerp(r,t)-Vector((0,0,1.0*4*t*(1-t)*.6));tubo(ant,n,.018,fio,4);ant=n
for y,h in((6,8),(37,9.5),(66,8.5),(92,9)):palmeira(P(y,-8.4,.1),h,y)
for y in(20,52,84):arvore(P(y,-9,.1),6.5,y)
# miudeza de calçada
for y in(11,30,48):cil(.26,.95,P(y,8.2,.62),mat('lixo',(.05,.16,.10),.6));cil(.29,.08,P(y,8.2,1.12),mat('lixo2',(.12,.12,.12),.6))
# trânsito e gente
carro('seda',P(6.5,-5.9),math.pi+.02);carro('van',P(15.8+3,5.9),0,'lightorange');carro('perua',P(23,-1.9),0.0,'red');carro('taxi',P(33,2.1),math.pi-ang(33));carro('hatch',P(46,-1.8),-ang(46),'yellow');carro('barca',P(27,5.9),math.pi,'green');carro('hatch',P(55,5.7),math.pi-ang(55));carro('baú',P(66,2),math.pi-ang(66));carro('seda',P(20,-5.9),math.pi,'red');carro('perua',P(74,-2),-ang(74),'blue')
boneco('danilo',(2.2,3.2,0),math.pi-.1,'anda')
for k,(y,l,r,po) in enumerate([(12.8,9.3,2.6,'anda'),(17,9.8,-.6,'parado'),(26,9.5,.2,'anda'),(16,-8.6,1,'bracos'),(17.2,-8.9,-1.9,'parado'),(31,-9,3.0,'anda'),(40,9.2,0,'anda')]):boneco('gente_%d'%(k*1+2),P(y,l,.15),r,po)
sol(.62,-.30,6.5,(1,.80,.55),1);ceu((.16,.33,.62),(1.0,.70,.45),1.25,.6)
neblina((.95,.62,.40),35,260,.72)
foto('rua',(3.9,-4.6,2.7),(0.0,18,3.0),27,expo=.35)
