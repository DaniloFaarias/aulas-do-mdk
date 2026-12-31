from base import *
def tijolo(n,cor,junta=(.45,.42,.38),e=1.0):
    if n in bpy.data.materials:return bpy.data.materials[n]
    m=mat(n,cor,.9);t=m.node_tree;b=next(x for x in t.nodes if x.type=='BSDF_PRINCIPLED');g=t.nodes.new('ShaderNodeNewGeometry');s=t.nodes.new('ShaderNodeSeparateXYZ');a=t.nodes.new('ShaderNodeMath');c=t.nodes.new('ShaderNodeCombineXYZ')
    t.links.new(g.outputs['Position'],s.inputs[0]);t.links.new(s.outputs[0],a.inputs[0]);t.links.new(s.outputs[1],a.inputs[1]);t.links.new(a.outputs[0],c.inputs[0]);t.links.new(s.outputs[2],c.inputs[1])
    r=t.nodes.new('ShaderNodeTexBrick');r.inputs['Color1'].default_value=(*cor,1);r.inputs['Color2'].default_value=(*[x*.68 for x in cor],1);r.inputs['Mortar'].default_value=(*junta,1);r.inputs['Scale'].default_value=1;r.inputs['Brick Width'].default_value=.42*e;r.inputs['Row Height'].default_value=.19*e;r.inputs['Mortar Size'].default_value=.014*e
    n1=t.nodes.new('ShaderNodeTexNoise');n1.inputs['Scale'].default_value=.6;n1.inputs['Detail'].default_value=7;t.links.new(g.outputs['Position'],n1.inputs[0]);k=t.nodes.new('ShaderNodeMapRange');k.inputs[1].default_value=.3;k.inputs[2].default_value=.7;k.inputs[3].default_value=.62;k.inputs[4].default_value=1.2;t.links.new(n1.outputs[0],k.inputs[0])
    v=t.nodes.new('ShaderNodeVectorMath');v.operation='SCALE';t.links.new(c.outputs[0],r.inputs[0]);t.links.new(r.outputs[0],v.inputs[0]);t.links.new(k.outputs[0],v.inputs['Scale']);t.links.new(v.outputs[0],b.inputs['Base Color']);return m
class Grupo:
    """Põe as peças no lugar com um giro só."""
    def __init__(s,p,rz=0):s.A=M(p,rz)
    def cx(s,t,p,m,rx=0,rz=0,ry=0):
        o=caixa(t,(0,0,0),m);o.matrix_world=s.A@Matrix.Translation(p)@Matrix.Rotation(rz,4,'Z')@Matrix.Rotation(ry,4,'Y')@Matrix.Rotation(rx,4,'X');return o
    def cl(s,r,h,p,m,eixo='Z',n=14):
        o=cil(r,h,(0,0,0),m,n=n);o.matrix_world=s.A@Matrix.Translation(p)@(Matrix() if eixo=='Z' else Matrix.Rotation(math.pi/2,4,'Y' if eixo=='X' else 'X'));return o
    def tx(s,t,p,tam,m,ry=0,inc=0):
        o=texto(t,(0,0,0),tam,m);o.matrix_world=s.A@Matrix.Translation(p)@Matrix.Rotation(math.pi/2,4,'X')@Matrix.Rotation(ry,4,'Z');o.data.shear=inc;return o
vid_=lambda:mat('vidro_e',(.03,.05,.07),.12);fer_=lambda:mat('ferro_e',(.09,.09,.10),.55,.4)
def janela(g,x,y,z,w=1.3,h=1.2,cor=(.75,.73,.68),grade=False):
    g.cx((w+.22,.14,h+.22),(x,y-.02,z),mat('esq%s'%(cor,),cor,.7));g.cx((w,.14,h),(x,y-.06,z),vid_());g.cx((.06,.16,h),(x,y-.07,z),mat('esq%s'%(cor,),cor,.7));g.cx((w+.35,.3,.08),(x,y-.1,z-h/2-.14),mat('peit',(.5,.48,.44),.9))
    if grade:
        for i in range(6):g.cx((.03,.03,h),(x-w/2+(i+.5)*w/6,y-.2,z),fer_())
        for k in(-.3,.3):g.cx((w,.03,.03),(x,y-.2,z+k*h),fer_())
CORES=[(.62,.34,.17),(.35,.50,.50),(.68,.58,.34),(.55,.25,.22),(.42,.52,.33),(.66,.62,.55),(.36,.40,.55)]
def laje(p,rz,w=8,d=9,and_=2,cor=None,cru=False,boteco=None,muro=True):
    """Casa de quebrada: laje batida, puxadinho, caixa d'água, grade e portão."""
    g=Grupo(p,rz);tj=tijolo('baiano',(.50,.20,.09),(.40,.36,.31),1.15);c0=cor or CORES[R.randrange(7)];rb=mat('rb%s'%(c0,),c0,.95,ruido=.22,rep=3);con=mat('concr',(.40,.38,.35),.95,ruido=.2,rep=5)
    for a in range(and_):
        z=a*3;m=tj if cru or (a==and_-1 and a>0 and R.random()<.6) else rb;rec=0 if a==0 else R.choice((0,-.6))
        g.cx((w,d-rec,2.85),(0,d/2+rec/2,z+1.42),m);g.cx((w+.5,d+.9-rec,.18),(0,d/2-.1+rec/2,z+2.94),con)
        y=rec
        if a==0 and boteco:
            g.cx((w*.62,.3,2.3),(-w*.12,-.02,1.2),mat('escuro',(.025,.02,.02),1));g.cx((w*.62,.5,.95),(-w*.12,-.15,.5),mat('balc',(.35,.22,.12),.7,ruido=.2));g.cx((w,.16,.75),(0,-.35,2.75),mat('plb%s'%boteco,(.72,.55,.05),.6));g.tx(boteco,(0,-.45,2.74),.5,mat('plt',(.45,.03,.03),.6));janela(g,w*.35,-.02,1.6,1.0,1.1,grade=True)
        elif a==0:g.cx((1.0,.16,2.1),(-w*.05,-.02,1.05),mat('porta%d'%R.randrange(3),[(.28,.13,.07),(.12,.22,.30),(.42,.42,.40)][R.randrange(3)],.6));janela(g,-w*.31,-.02,1.55,1.3,1.1,grade=True);janela(g,w*.27,-.02,1.55,1.5,1.1,grade=True)
        else:
            janela(g,-w*.24,y,z+1.6,1.3,1.2);janela(g,w*.22,y,z+1.6,1.3,1.2)
            for yy in(d*.35,d*.7):
                for s in(-1,1):o=Grupo((0,0,0));o.A=g.A@M((s*w/2,yy,0),s*math.pi/2);janela(o,0,0,z+1.6,1.2,1.1)
    H=and_*3+.03
    for i in range(3):
        for s in(-1,1):
            g.cx((.22,.22,1.0),(s*(w/2-.3),.5+i*(d-1)/2,H+.5),con)
            for k in(-.05,.05):g.cx((.025,.025,.6),(s*(w/2-.3)+k,.5+i*(d-1)/2,H+1.25),mat('verg',(.25,.09,.04),.9))
    if R.random()<.7:g.cx((w-.4,.14,.8),(0,.45,H+.4),tj if R.random()<.5 else rb)
    g.cl(.65,1.1,(R.uniform(-w*.25,w*.25),d*.65,H+.9),mat('agua',(.05,.20,.42),.5));g.cx((1.6,1.6,.35),(0,d*.65,H+.17),con)
    if R.random()<.7:
        xx=R.uniform(-w*.4,w*.4);o=g.cl(.45,.06,(xx,1.6,H+1.1),mat('parab',(.6,.6,.58),.6));o.matrix_world=o.matrix_world@Matrix.Rotation(.9,4,'X');g.cl(.03,1,(xx,1.7,H+.5),fer_())
    for i in range(3):  # varal
        g.cx((.6,.03,.75),(-w*.3+i*.8,d*.4,H+1.0),mat('roupa%d'%i,[(.7,.7,.66),(.55,.08,.07),(.08,.2,.45)][i],1))
    if muro and not boteco:
        m2=R.choice([tj,rb,con]);f=-3.4
        g.cx((w*.42,.16,1.5),(-w*.29,f,.75),m2);g.cx((w*.2,.16,1.5),(w*.40,f,.75),m2)
        for i in range(15):g.cx((.035,.035,1.7),(-w*.07+i*w*.026,f,.85),fer_())
        for z in(.2,1.6):g.cx((w*.38,.04,.05),(w*.115,f,z),fer_())
def pichacao(g,x,y,z,t,tam,c1,c2):
    for k,(d,c) in enumerate([(.055,(.01,.01,.01)),(.0,c1)]):
        o=g.tx(t,(x+d,y-.02*k-.01,z-d),tam,mat('pich%s'%(c,),c,.8),R.uniform(-.06,.06),.25);o.data.offset=.05 if k==0 else .012
    o=g.tx(t,(x-.02*tam,y-.05,z+.03*tam),tam*.98,mat('pich%s'%(c2,),c2,.8),0,.25);o.data.offset=-.03*tam;bpy.data.objects.remove(o)
