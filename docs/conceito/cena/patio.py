import sys;sys.path.append('/tmp/claude-0/s/199993119519/scratchpad/cena')
from colegio import *
pis=mat('piso',(.42,.37,.30),.95,ruido=.25,rep=5);jun=mat('jun',(.22,.19,.16),1);gr=mat('grama',(.12,.19,.05),1,ruido=.4,rep=3)
malha('c',[(-80,-30,0),(80,-30,0),(80,90,0),(-80,90,0)],[(0,1,2,3)],pis)
for i in range(-14,15):caixa((.04,60,.004),(i*1.8,10,.003),jun)
for i in range(-6,24):caixa((52,.04,.004),(0,i*1.8,.003),jun)
principal((3,27,0));bloco((-22,17,0),1.2,26,10,2);bloco((31,14,0),-1.25,22,10,2,nome='REFEITÓRIO')
for x,y in((-10.5,13),(14.5,16)):
    caixa((4.4,4.4,.45),(x,y,.22),pe());caixa((3.9,3.9,.1),(x,y,.44),gr);arvore((x,y,.4),8.5,x)
B=mat('banco',(.28,.14,.06),.8,ruido=.25)
for x,y,r in((-6.3,9.5,.5),(9.4,11.5,-.4)):
    g=Grupo((x,y,0),r)
    for k in range(3):g.cx((2.2,.15,.06),(0,k*.18,.48),B);g.cx((2.2,.05,.13),(0,.55,.65+k*.17),B)
    for s in(-1,1):g.cx((.1,.6,.48),(s*.9,.2,.24),fer_())
tk=mat('estil',(.33,.17,.07),.7)
# Davi mira de estilingue
def poses(n,P):
    for k,v in P.items():n[k].rotation_mode='XYZ';n[k].rotation_euler=v
d=boneco('davi',(-3.5,3.0,0),2.2,'parado');poses(d,{'braco_L':(-1.5,.05,0),'antebraco_L':(-.05,0,0),'braco_R':(-1.35,-.35,-.2),'antebraco_R':(-1.7,0,.9),'perna_L':(-.3,0,0),'perna_R':(.3,0,0),'cabeca':(0,0,0)})
bpy.context.view_layer.update();mao=d['antebraco_L'].matrix_world@Vector((0,0,-.38));m2=d['antebraco_R'].matrix_world@Vector((0,0,-.38));f=Vector((mao.x,mao.y,mao.z));ld=Vector((math.cos(2.2),math.sin(2.2),0))
tubo(f-Vector((0,0,.16)),f+Vector((0,0,.10)),.035,tk,8)
for s in(-1,1):t=f+Vector((0,0,.10));e=t+ld*s*.15+Vector((0,0,.22));tubo(t,e,.03,tk,8);tubo(e,m2,.012,mat('elast',(.6,.45,.25),.7),5)
# Enzo joga ovo, Souza e Kevin correm, Danilo ri, inspetor levando ovo
e=boneco('enzo',(1.5,2.2,0),2.9,'anda');poses(e,{'braco_R':(-2.5,-.2,0),'antebraco_R':(-.5,0,0),'braco_L':(-.8,.2,0)})
ovo=mat('ovo',(.88,.80,.66),.5)
def ov(p,r=.085):
    o=cil(r,.01,(0,0,0),ovo);bpy.data.objects.remove(o);bpy.ops.mesh.primitive_uv_sphere_add(radius=r,segments=14,ring_count=10,location=p);o=bpy.context.object;o.scale=(1,1,1.3);o.data.materials.append(ovo);o.data.shade_smooth()
ov((1.9,3.6,2.35));ov((2.1,5.4,2.3));ov((1.3,4.6,2.6))
i=boneco('inspetor',(1.9,9.0,0),-.15,'anda');poses({k:v for k,v in i.items()},{k:v for k,v in {'braco_L':(-2.0,.4,0),'braco_R':(-1.8,-.4,0),'antebraco_L':(-.7,0,0),'antebraco_R':(-.8,0,0)}.items() if k in i})
gema=mat('gema',(.90,.50,.04),.3)
for x,z,r in((1.75,1.45,.16),(2.1,1.1,.12)):cil(r,.02,(x,8.72,z),ovo,'Y',14);cil(r*.45,.05,(x,8.70,z),gema,'Y',12)
k=boneco('kevin',(5.4,5.0,0),.35,'anda');poses(k,{'perna_L':(-.9,0,0),'perna_R':(.7,0,0),'canela_R':(1.0,0,0),'braco_L':(.9,.1,0),'braco_R':(-.9,-.1,0),'antebraco_L':(-1.2,0,0),'antebraco_R':(-1.2,0,0),'corpo':(.18,0,0)})
n=boneco('negueba',(4.0,2.3,0),2.6,'parado');poses(n,{'braco_L':(-2.6,.3,0),'braco_R':(-2.6,-.3,0),'antebraco_L':(-.2,0,0),'antebraco_R':(-.2,0,0)})
boneco('danilo',(-1.55,.75,0),math.pi-.45,'bracos')
for q,(x,y,r,po) in enumerate([(-8.2,11.5,-.7,'bracos'),(-7.0,12.3,-.3,'parado'),(7.4,13.8,.2,'bracos'),(11.2,9.4,.9,'parado'),(-1.8,17,0,'parado'),(5.8,19,-.2,'bracos')]):boneco('gente_%d'%(q+2),(x,y,0),r,po)
# bombinhas: clarão e fumaça
fu=bpy.data.materials.new('fumaca')
def fumaca(p,r,cor,a):
    m=bpy.data.materials.new('fum');m.use_nodes=True;t=m.node_tree;t.nodes.clear();o=t.nodes.new('ShaderNodeOutputMaterial');v=t.nodes.new('ShaderNodeVolumePrincipled');v.inputs['Color'].default_value=(*cor,1);g=t.nodes.new('ShaderNodeTexCoord');n_=t.nodes.new('ShaderNodeTexNoise');n_.inputs['Scale'].default_value=1.7;n_.inputs['Detail'].default_value=5;gr_=t.nodes.new('ShaderNodeTexGradient');gr_.gradient_type='SPHERICAL';t.links.new(g.outputs['Object'],gr_.inputs[0]);t.links.new(g.outputs['Object'],n_.inputs[0]);x=t.nodes.new('ShaderNodeMath');x.operation='MULTIPLY_ADD';x.use_clamp=True;x.inputs[1].default_value=2.2;x.inputs[2].default_value=-1.0;t.links.new(n_.outputs[0],x.inputs[0]);y=t.nodes.new('ShaderNodeMath');y.operation='MULTIPLY';t.links.new(x.outputs[0],y.inputs[0]);t.links.new(gr_.outputs[0],y.inputs[1]);z=t.nodes.new('ShaderNodeMath');z.operation='MULTIPLY';z.inputs[1].default_value=a;t.links.new(y.outputs[0],z.inputs[0]);t.links.new(z.outputs[0],v.inputs['Density']);t.links.new(v.outputs[0],o.inputs['Volume'])
    bpy.ops.mesh.primitive_uv_sphere_add(radius=1,location=p);o=bpy.context.object;o.scale=r;o.data.materials.append(m)
fumaca((-4.2,8.6,.9),(1.7,1.5,1.3),(.75,.72,.68),24);fumaca((5.2,8.6,.8),(1.5,1.4,1.2),(.45,.62,.12),26)
ver=mat('bomb',(.6,.05,.03),.6);fa=mat('faisca',(1,.72,.25),.5,brilho=14)
for _ in range(26):a=R.uniform(0,6.28);u=R.uniform(.1,1);p=Vector((-4.2,7.8,.35));dd=Vector((math.cos(a),math.sin(a)*.5,R.uniform(.1,1.2)));tubo(p+dd*u*.8,p+dd*(u*.8+.12),.014,fa,4)
for _ in range(7):cil(.035,.18,(-4.2+R.uniform(-.6,.6),7.4+R.uniform(-.4,.4),.05),ver,'X',8)
lampada((-4.2,7.7,.5),(1,.6,.2),90,.15)
for x,y in((2.8,5.0),(1.2,6.4),(3.2,7.1)):  # bolinhas de gude
    for _ in range(9):bpy.ops.mesh.primitive_uv_sphere_add(radius=.045,segments=10,ring_count=6,location=(x+R.uniform(-.5,.5),y+R.uniform(-.5,.5),.045));bpy.context.object.data.materials.append(mat('gude%d'%R.randrange(3),[(.05,.25,.6),(.6,.1,.08),(.1,.5,.2)][R.randrange(3)],.08))
sk=Grupo((-.9,3.8,.0),.7);sk.cx((.95,.26,.03),(0,0,.12),mat('skate',(.55,.10,.08),.7))
for x in(-.32,.32):
    for y in(-.1,.1):sk.cl(.045,.05,(x,y,.05),mat('roda',(.8,.75,.6),.6),'Y',10)
sol(.68,-.6,5.4,(1,.86,.66),1);ceu((.18,.36,.68),(.95,.80,.62),1.15,.7,(1,.95,.88));neblina((.92,.78,.62),35,200,.5)
foto('patio',(-1.2,-5.0,2.55),(.3,8,1.75),25,expo=.2,w=1440,h=810)
