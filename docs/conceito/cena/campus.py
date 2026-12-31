import sys;sys.path.append('/tmp/claude-0/s/199993119519/scratchpad/cena')
from colegio import *
gr=mat('grama',(.15,.145,.05),1,ruido=.45,rep=1.2);ca=mat('caminho',(.46,.38,.28),.95,ruido=.2,rep=5);asf=mat('asfalto',(.10,.095,.09),.9,ruido=.3,rep=8)
v=[];nx=90
def H(x,y):
    r=max(0,math.hypot(x/1.25,y-10)-78);return -.05+(26*(1-math.exp(-r/75)) if y>-40 else 0)*(.8+.3*math.sin(x*.03)+.2*math.sin(y*.045)) if y>-46 else -.05
for j in range(nx):
    for i in range(nx):x=-330+i*7.4;y=-130+j*6.4;v.append((x,y,H(x,y)))
malha('chao',v,[(j*nx+i,j*nx+i+1,(j+1)*nx+i+1,(j+1)*nx+i) for j in range(nx-1) for i in range(nx-1)],gr,liso=True)
def via(ps,w,m,z=.03):
    for a,b in zip(ps,ps[1:]):
        a,b=Vector((*a,z)),Vector((*b,z));d=(b-a).normalized();n=Vector((-d.y,d.x,0))*w/2;e=d*w*.3;malha('via',[a-n-e,b-n+e,b+n+e,a+n-e],[(0,1,2,3)],m)
via([(-330,-62),(330,-62)],13,asf,.02)
via([(0,-56),(0,-24)],6.5,ca);via([(0,-2),(0,16)],6.5,ca)
v=[(0,-13,.05)]+[(15*math.cos(a*math.tau/36),-13+13*math.sin(a*math.tau/36),.05) for a in range(36)];malha('praca',v,[(0,a+1,(a+1)%36+1) for a in range(36)],ca)
v=[(0,-13,.08)]+[(9*math.cos(a*math.tau/36),-13+7.5*math.sin(a*math.tau/36),.08) for a in range(36)];malha('ilha',v,[(0,a+1,(a+1)%36+1) for a in range(36)],gr)
via([(-13,-13),(-44,-13),(-44,8)],3.4,ca,.035);via([(13,-13),(44,-13),(44,2)],3.4,ca,.035);via([(-44,-13),(-60,-34)],3.2,ca,.036);via([(44,-13),(66,-30)],3.2,ca,.036);via([(-30,-13),(-30,40),(30,40),(30,-13)],3,ca,.037)
principal((0,18,0))
bloco((-50,2,0),math.pi/2+math.pi,26,11,2,nome='BIBLIOTECA') if 0 else bloco((-52,10,0),.35,25,11,2,nome='DORMITÓRIO')
bloco((52,8,0),-.35,24,11,2,nome='BIBLIOTECA')
# ginásio de teto curvo
g=Grupo((-62,-41,0),.95);g.cx((30,20,6),(0,10,3),tj());g.cx((30.3,20.3,.8),(0,10,.4),pe());vv=[]
for s in(-15.4,15.4):vv+=[(s,10-10.8*math.cos(a*math.pi/12),6+4.6*math.sin(a*math.pi/12)) for a in range(13)]
o=malha('arco',vv,[(a,a+1,a+14,a+13) for a in range(12)]+[tuple(range(13)),tuple(range(25,12,-1))],mat('zinco',(.36,.40,.42),.5,.3));o.matrix_world=g.A
for i in range(8):g.cx((2.4,.1,1.3),(-12.4+i*3.55,-.04,4.4),vid_())
g.cx((4,.2,3),(0,-.05,1.5),mat('ptc',(.16,.07,.03),.6));g.cx((8,.14,1),(0,-.1,3.55),mat('plc',(.03,.10,.06),.6));g.tx('GINÁSIO',(0,-.2,3.53),.7,mat('our',(.85,.62,.18),.5,brilho=.25))
# quadra e campo
q=mat('quadra',(.45,.13,.07),.9,ruido=.15);q2=mat('quadra2',(.07,.22,.26),.9,ruido=.15);l=mat('linha',(.8,.78,.72),.8)
cx,cy=66,-39;malha('q',[(cx-15,cy-9,.05),(cx+15,cy-9,.05),(cx+15,cy+9,.05),(cx-15,cy+9,.05)],[(0,1,2,3)],q);malha('q',[(cx-12.5,cy-7,.06),(cx+12.5,cy-7,.06),(cx+12.5,cy+7,.06),(cx-12.5,cy+7,.06)],[(0,1,2,3)],q2)
for x in(-12.5,0,12.5):caixa((.14,14,.02),(cx+x,cy,.07),l)
for y in(-7,7):caixa((25,.14,.02),(cx,cy+y,.07),l)
for s in(-1,1):cil(.12,3.6,(cx+s*13.6,cy,1.8),fer_(),n=8);caixa((.1,1.9,1.2),(cx+s*13,cy,3.5),l);cil(.32,.05,(cx+s*12.6,cy,3.05),mat('aro',(.7,.2,.03)),n=14)
al=mat('alamb',(.35,.36,.36),.5,.5)
for s in(-1,1):
    for k in range(11):cil(.05,4,(cx-16+k*3.2,cy+s*10,2),al,n=5)
    for z in(1.3,2.6,4):caixa((32,.04,.04),(cx,cy+s*10,z),al)
# muro e portão
for a,b in((-150,-5.5),(5.5,150)):
    caixa((b-a,.45,1.5),((a+b)/2,-54,.75),tj());caixa((b-a,.6,.18),((a+b)/2,-54,1.55),pe())
    n=int((b-a)/3)
    for i in range(n+1):caixa((.6,.7,2.6),(a+i*(b-a)/n,-54,1.3),tj());caixa((.8,.9,.2),(a+i*(b-a)/n,-54,2.65),pe())
    for i in range(int((b-a)/.75)):caixa((.05,.05,.9),(a+i*.75,-54,2.0),fer_())
for s in(-1,1):
    caixa((1.7,1.7,5.4),(s*5.2,-54,2.7),tj());caixa((2.1,2.1,.4),(s*5.2,-54,5.5),pe());cil(.35,.6,(s*5.2,-54,6.0),mat('globo',(1,.85,.55),.4,brilho=3))
    for i in range(12):x=s*(4.3-i*.05);caixa((.07,.07,3.6),(s*4.25,-54+i*.36,1.9),fer_())
    for z in(.5,2,3.6):caixa((.07,4.2,.09),(s*4.25,-52,z),fer_())
v=[];n=14
for i in range(n+1):a=math.pi*i/n;v+=[(-4.6*math.cos(a),-54,5.4+1.9*math.sin(a)),(-4.6*math.cos(a),-54,6.5+1.9*math.sin(a))]
malha('arco',v,[(2*i,2*i+2,2*i+3,2*i+1) for i in range(n)],fer_());g=Grupo((0,-54.2,0));g.tx('COLÉGIO MDK',(0,0,6.1),.85,mat('our',(0,0,0)))
# fonte / estátua: cebola de bronze
cil(2.6,.6,(0,-13,.35),pe(),n=24);cil(1.0,1.8,(0,-13,1.4),pe(),n=8);bz=mat('bronze',(.30,.19,.07),.4,.7)
import bmesh
bm=bmesh.new();bmesh.ops.create_uvsphere(bm,u_segments=18,v_segments=12,radius=1.25)
for q_ in bm.verts:
    if q_.co.z>.5:q_.co.z=.5+(q_.co.z-.5)*2.3;q_.co.x*=.72;q_.co.y*=.72
me=bpy.data.meshes.new('ceb');bm.to_mesh(me);me.materials.append(bz);me.shade_smooth();poe(bpy.data.objects.new('ceb',me),M((0,-13,3.4)))
# árvores: alameda e mata em volta
for y in range(-50,-26,7):
    for s in(-1,1):outono((s*7,y,0),R.uniform(7,8.5),y*s)
for x,y in((-20,-32),(-24,2),(23,3),(21,-33),(-34,-33),(33,-24),(-37,-2),(38,-5),(-19,-46),(20,-47),(-72,-8),(74,-12)):outono((x,y,0),R.uniform(8,11),x)
n=0
while n<1100:
    x,y=R.uniform(-260,260),R.uniform(-30,330);r=math.hypot(x/1.25,y-10)
    if r<80:continue
    outono((x,y,H(x,y)-.5),R.uniform(9,16),R.uniform(0,6));n+=1
for x in range(-140,150,24):
    if abs(x)>8:outono((x,-50,0),R.uniform(8,10),x)
B=mat('banco',(.25,.13,.06),.8)
for a in range(6):t=a*math.tau/6+.5;p=(12*math.cos(t),-13+10.2*math.sin(t),.45);caixa((2,.5,.12),p,B,t+math.pi/2);caixa((1.8,.35,.4),(p[0],p[1],.2),pe(),t+math.pi/2)
carro('perua',(-26,-65,0),-math.pi/2,'red');carro('barca',(19,-59,0),math.pi/2,'green');carro('van',(12,-47.5,.0),.4,'lightorange') if 0 else None;carro('hatch',(48,-65,0),-math.pi/2,'yellow')
for k,(x,y,r) in enumerate([(-2,-36,.2),(-.6,-36.4,.1),(3,-30,3),(-9,-14,1),(9,-9,2),(2,8,0),(-26,-13,1.5),(27,-12.5,-1.5),(cx-4,cy,1),(cx+3,cy+3,2),(cx+1,cy-4,4),(-1.5,-47,3)]):boneco('gente_%d'%(k+1),(x,y,.1),r,'anda' if k%2 else 'parado')
# chaminés, água-furtada e folhas no chão
for x in(-17,-9,9,17):caixa((1.3,1.3,4),(x,26,15.5),tj());caixa((1.6,1.6,.3),(x,26,17.5),pe())
for x in(-18.5,-13,13,18.5):
    g=Grupo((x,19.2,11.4));g.cx((2,3,1.9),(0,1.5,.9),tj());janela(g,0,0,1.0,1.1,1.2,cor=(.80,.77,.68));telhado(g,0,1.5,1.8,0,0,0,telha()) if 0 else None
    o=malha('gb',[(-1.3,-.3,1.85),(1.3,-.3,1.85),(0,-.3,3.5),(-1.3,3.6,1.85),(1.3,3.6,1.85),(0,3.6,3.5)],[(0,1,2),(0,2,5,3),(1,4,5,2)],telha());o.matrix_world=g.A
fo=[mat('fol%d'%i,c,1) for i,c in enumerate([(.50,.17,.03),(.55,.30,.04),(.32,.10,.03)])]
for m in fo:
    v=[];f=[]
    for _ in range(2600):
        x,y=R.uniform(-85,85),R.uniform(-52,14);a=R.uniform(0,6);r=.17;k=len(v);v+=[(x+r*math.cos(a+b*math.pi/2),y+r*math.sin(a+b*math.pi/2),.07) for b in range(4)];f.append((k,k+1,k+2,k+3))
    malha('folhas',v,f,m)
sol(.42,-.95,3.6,(1,.80,.60),3);ceu((.42,.46,.52),(.80,.74,.66),1.15,.85,(.62,.60,.60));neblina((.70,.64,.57),110,620,.82)
foto('campus',(-26,-112,34),(-1,-10,5.5),25,expo=.2,w=1440,h=810)
