from pecas import *
tj=lambda:tijolo('tj_col',(.34,.115,.065),(.42,.38,.33));pe=lambda:mat('pedra_c',(.58,.53,.43),.9,ruido=.2,rep=4);telha=lambda:mat('telha',(.12,.13,.15),.85,ruido=.35,rep=6)
def telhado(g,x,y,z,w,d,h,m,empena=None):
    v=[(x-w/2,y-d/2,z),(x+w/2,y-d/2,z),(x+w/2,y+d/2,z),(x-w/2,y+d/2,z),(x-w/2,y,z+h),(x+w/2,y,z+h)]
    o=malha('tel',v,[(0,1,5,4),(2,3,4,5)],m);o.matrix_world=g.A
    o=malha('emp',[(a[0]*1.0,a[1],a[2]) for a in v],[(0,4,3),(1,2,5)],empena or tj());o.matrix_world=g.A
def bloco(p,rz,w,d,and_,passo=3.2,alto=3.7,tel=4,porta=False,jan=(1.5,2.2),nome=None):
    g=Grupo(p,rz);H=and_*alto;g.cx((w,d,H),(0,d/2,H/2),tj());g.cx((w+.3,d+.3,.8),(0,d/2,.4),pe());g.cx((w+.5,d+.5,.4),(0,d/2,H),pe())
    for a in range(1,and_):g.cx((w+.16,d+.16,.22),(0,d/2,a*alto+.1),pe())
    n=int((w-1)/passo)
    for a in range(and_):
        for i in range(n):
            x=(i-(n-1)/2)*passo
            if porta and a==0 and abs(x)<2.6:continue
            janela(g,x,0,a*alto+2.2,*jan,cor=(.80,.77,.68))
        for s in(-1,1):
            m=int((d-1)/passo);o=Grupo((0,0,0));o.A=g.A@M((s*w/2,d/2,0),s*math.pi/2)
            for i in range(m):janela(o,(i-(m-1)/2)*passo,0,a*alto+2.2,*jan,cor=(.80,.77,.68))
    telhado(g,0,d/2,H+.15,w+1,d+1.4,tel,telha())
    if nome:g.cx((len(nome)*.5+.8,.14,.9),(0,-.12,alto+.15),mat('plc',(.03,.10,.06),.6));g.tx(nome,(0,-.22,alto+.13),.55,mat('our',(.85,.62,.18),.5,brilho=.25))
    return g
def principal(p,rz=0):
    g=bloco(p,rz,46,13,3,porta=True,tel=4.8)
    g.cx((10,5,13.5),(0,.5,6.75),tj());g.cx((10.4,5.4,.45),(0,.5,13.4),pe());telhado_=malha('frontao',[(-5.3,-2.2,13.6),(5.3,-2.2,13.6),(0,-2.2,17.0),(-5.3,3.5,13.6),(5.3,3.5,13.6),(0,3.5,17.0)],[(0,1,2),(0,2,5,3),(1,4,5,2)],pe());telhado_.matrix_world=g.A
    for a in(1,2):
        for x in(-3,0,3):janela(g,x,-2.0,a*3.9+2,1.4,2.3,cor=(.80,.77,.68))
    g.cx((3.4,.3,3.6),(0,-2.05,1.8),pe());g.cx((2.6,.35,3.1),(0,-2.1,1.55),mat('ptc',(.16,.07,.03),.6));g.cx((.06,.4,3.1),(0,-2.1,1.55),mat('escuro',(.02,.02,.02)))
    for x in(-4.4,-2.6,2.6,4.4):g.cl(.32,4.6,(x,-4.6,2.7),pe(),n=16)
    g.cx((11,4.2,.6),(0,-3.6,5.2),pe());g.cx((10.6,.1,.5),(0,-5.75,5.2),mat('plc',(.03,.10,.06),.6));g.tx('COLÉGIO MDK',(0,-5.85,5.18),.52,mat('our',(.85,.62,.18),.5,brilho=.25))
    for i in range(4):g.cx((9+i*.8,1.2+i*.9,.18),(0,-5.0-i*.35,.55-i*.16),pe())
    # torre do relógio
    g.cx((5.2,5.2,12),(0,5,19),tj());g.cx((5.8,5.8,.5),(0,5,25),pe());g.cx((4.6,4.6,3),(0,5,26.6),pe())
    for s in(0,1,2,3):
        o=Grupo((0,0,0));o.A=g.A@M((0,5,0),s*math.pi/2);o.cl(1.65,.12,(0,-2.65,22.3),mat('mostr',(.85,.80,.66),.6,brilho=.3),'Y',28);o.cx((.12,.05,1.2),(0,-2.75,22.7),fer_());o.cx((.8,.05,.12),(.35,-2.75,22.3),fer_());o.cx((1.6,.2,2.1),(0,-2.3,26.6),mat('escuro',(.02,.02,.02)))
    t=malha('ponta',[(-2.9,2.1,28.1),(2.9,2.1,28.1),(2.9,7.9,28.1),(-2.9,7.9,28.1),(0,5,34)],[(0,1,4),(1,2,4),(2,3,4),(3,0,4)],mat('cobre',(.12,.30,.24),.7,ruido=.25));t.matrix_world=g.A;return g
