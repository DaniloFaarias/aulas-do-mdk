import sys;sys.path.append('/tmp/claude-0/s/199993119519/scratchpad/cena')
from base import *
chao=mat('patio',(.20,.19,.185),.75,ruido=.3,rep=20);malha('c',[(-60,-40,0),(60,-40,0),(60,60,0),(-60,60,0)],[(0,1,2,3)],chao)
b=mat('risca',(.6,.6,.57),.7,ruido=.25)
fr=[('perua','red'),('hatch','yellow'),('seda','black'),('van','lightorange'),('barca','green')];tr=[('hatch',None),('perua','blue'),('taxi',None),('baú',None),('seda','red')]
for k,(q,c) in enumerate(fr):carro(q,(-8.4+k*4.2,0,0),-.55,c)
for k,(q,c) in enumerate(tr):carro(q,(-6.6+k*4.4,7.4,0),-.55,c)
for k in range(8):
    o=caixa((.1,5.2,.01),(-12.6+k*4.2,.2,.006),b,-.55)
# oficina ao fundo
for x,w,pl,cp in((-22,18,'OFICINA',(.55,.28,.03)),(-3.5,20,'AUTO PEÇAS',(.08,.16,.4)),(17,16,'BORRACHARIA',(.5,.07,.06))):predio((x,17,0),0,w,12,'building_garage','building_front4',1,alto_t=4.6,placa=pl,cor_p=cp)
for x in(-15,17.5):palmeira((x,13.5,0),9,x)
boneco('danilo',(-2.35,-3.6,0),-.15,'bracos');boneco('enzo',(1.95,-3.5,0),.2,'parado')
sol(.75,-.55,5.2,(1,.88,.70),1.5);ceu((.20,.40,.75),(.85,.80,.72),1.15,.6,(1,.97,.93));neblina((.85,.80,.72),30,160,.6)
foto('carros',(0,-15.2,3.1),(0,1.6,1.45),29,expo=.15)
