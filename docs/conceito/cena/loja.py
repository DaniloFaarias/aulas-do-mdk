import sys,glob;sys.path.append('/tmp/claude-0/s/199993119519/scratchpad/cena')
from base import *
A='armas/Ultimate Gun Pack - July 2019/Blends/'
par=mat('parede',(.33,.36,.30),.9,ruido=.14,rep=10);mad=mat('madeira',(.20,.105,.05),.6,ruido=.4,rep=9);mad2=mat('madeira2',(.30,.17,.085),.55,ruido=.35,rep=7);pis=mat('piso',(.30,.27,.23),.35,ruido=.2,rep=12);pis2=mat('piso2',(.12,.11,.10),.35,ruido=.2,rep=12);teto=mat('teto',(.42,.41,.38),.95,ruido=.1);fer=mat('ferro',(.10,.10,.11),.4,.7)
for i in range(12):
    for j in range(10):malha('p',[(i-6,j-5,0),(i-5,j-5,0),(i-5,j-4,0),(i-6,j-4,0)],[(0,1,2,3)],pis if (i+j)%2 else pis2)
caixa((12,.2,3.4),(0,5.1,1.7),par);caixa((.2,10,3.4),(-6.1,0,1.7),par);caixa((.2,10,3.4),(6.1,0,1.7),par);caixa((12,10,.1),(0,0,3.45),teto)
caixa((12,.12,.9),(0,4.96,.45),mad);caixa((.12,10,.9),(-5.96,0,.45),mad);caixa((.12,10,.9),(5.96,0,.45),mad)
# painel de armas
caixa((9.4,.08,1.75),(0,4.94,1.98),mat('painel',(.24,.16,.09),.8,ruido=.25,rep=20))
def arma(n,p,larg,rz=0,deita=False):
    L=list(traz(A+n+'.blend').values());bpy.context.view_layer.update()
    ps=[o.matrix_basis@v.co for o in L for v in o.data.vertices];mn=[min(q[i] for q in ps) for i in range(3)];mx=[max(q[i] for q in ps) for i in range(3)];d=[mx[i]-mn[i] for i in range(3)];c=[(mx[i]+mn[i])/2 for i in range(3)]
    g=Matrix() if d[0]>=d[1] else Matrix.Rotation(math.pi/2,4,'Z')
    for o in L:poe(bpy.data.objects.new('arma',o.data),Matrix.Translation(p)@Matrix.Rotation(rz,4,'Z')@(Matrix.Rotation(math.pi/2,4,'X') if deita else Matrix())@Matrix.Scale(larg/max(d[:2]),4)@g@Matrix.Translation([-q for q in c])@o.matrix_basis)
def taco(p,rx,ry):
    if '_taco' not in bpy.data.meshes:
        a=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=D+'taco/baseball_bat_psx.glb');bpy.context.view_layer.update();o=[x for x in bpy.data.objects if x not in a and x.type=='MESH'][0];me=o.data.copy();me.name='_taco';me.transform(o.matrix_world)
        d=[max(v.co[i] for v in me.vertices)-min(v.co[i] for v in me.vertices) for i in range(3)];c=[(max(v.co[i] for v in me.vertices)+min(v.co[i] for v in me.vertices))/2 for i in range(3)];k=d.index(max(d));g=[Matrix.Rotation(-math.pi/2,4,'Y'),Matrix.Rotation(math.pi/2,4,'X'),Matrix()][k];me.transform(g@Matrix.Scale(.9/max(d),4)@Matrix.Translation([-q for q in c]))
        for x in [x for x in bpy.data.objects if x not in a]:bpy.data.objects.remove(x)
    poe(bpy.data.objects.new('taco',bpy.data.meshes['_taco']),Matrix.Translation(p)@Matrix.Rotation(ry,4,'Y')@Matrix.Rotation(rx,4,'X'))
gan=mat('gancho',(.4,.4,.42),.3,.9)
linhas=[(2.62,['Shotgun_1','AssaultRifle_2','SniperRifle_1','Shotgun_3','AssaultRifle2_1']),(2.2,['Shotgun_2','Bullpup_1','AssaultRifle_4','Shotgun_4','SniperRifle_2']),(1.78,['SubmachineGun_1','Shotgun_SawedOff','SubmachineGun_2','AssaultRifle2_3','Shotgun_ShortStock'])]
tem=[os.path.basename(x)[:-6] for x in glob.glob(D+A+'*.blend')]
for z,l in linhas:
    for i,n in enumerate(l):
        if n not in tem:n=[t for t in tem if t.startswith(n.split('_')[0])][0] if any(t.startswith(n.split('_')[0]) for t in tem) else 'Shotgun_1'
        x=-3.7+i*1.85;arma(n,(x,4.84,z),1.35 if 'Sub' not in n and 'Sawed' not in n else .85);caixa((.02,.1,.03),(x-.3,4.86,z-.03),gan);caixa((.02,.1,.03),(x+.3,4.86,z-.03),gan);caixa((.3,.01,.11),(x,4.89,z-.2),mat('preco',(.85,.8,.6),.8))
for i in range(4):taco((-4.9+i*.17,4.82,1.95),0,0)
texto('ARMAS E PESCA DO MANDRAKE',(0,4.86,3.08),.34,mat('letr',(1,.72,.2),.5,brilho=2.2))
# balcão de vidro
vid=mat('vidro',(.9,.97,.95),.03);b=next(n for n in vid.node_tree.nodes if n.type=='BSDF_PRINCIPLED');b.inputs['Alpha'].default_value=.13
caixa((6.6,.8,.5),(.4,2.6,.25),mad2);caixa((6.6,.8,.04),(.4,2.6,.52),mat('feltro',(.12,.02,.03),1));caixa((6.6,.02,.5),(.4,2.2,.79),vid);caixa((6.6,.8,.02),(.4,2.6,1.05),vid)
for x in(-2.9,-.7,1.5,3.7):caixa((.04,.8,.52),(x,2.6,.79),fer)
for y in(2.2,3.0):caixa((6.6,.04,.04),(.4,y,1.05),fer)
for i,n in enumerate(['Pistol_1','Revolver_1','Pistol_3','Revolver_3','Pistol_5','Revolver_5','Pistol_2','Pistol_4','Revolver_2']):arma(n,(-2.5+i*.72,2.5,.57),.42,.35,True)
caixa((.42,.36,.24),(2.9,2.65,1.19),mat('caixa',(.12,.13,.15),.5));caixa((.36,.04,.2),(2.9,2.72,1.4),mat('tela',(.15,.9,.45),.4,brilho=1.2))
# prateleira lateral e caixotes
for z in(.5,1.05,1.6,2.15):caixa((.5,4.4,.05),(5.7,1.3,z),mad2)
for y in(-.9,1.3,3.5):caixa((.5,.06,2.3),(5.7,y,1.15),mad2)
for z in(.52,1.07,1.62,2.17):
    y=-.7
    while y<3.3:
        w=R.uniform(.18,.4);h=R.uniform(.15,.36);caixa((.3,w,h),(5.64,y+w/2,z+h/2),mat('cx%d'%R.randrange(6),[(.45,.08,.06),(.08,.2,.38),(.5,.4,.08),(.1,.3,.14),(.35,.24,.14),(.5,.48,.42)][R.randrange(6)],.75));y+=w+R.uniform(.02,.12)
bpy.ops.wm.obj_import(filepath=D+'caixa/weapon_box.obj');o=bpy.context.selected_objects[0]
i=S+'tex/cxv.png';Image.open(D+'caixa/diffus_green.tga').convert('RGB').save(i);o.data.materials.clear();o.data.materials.append(mat('cxv',img=i,rug=.5));me=o.data;me.transform(o.matrix_world);xs=[v.co for v in me.vertices];mn=[min(v[i] for v in xs) for i in range(3)];mx=[max(v[i] for v in xs) for i in range(3)];k=1.3/max(mx[i]-mn[i] for i in range(3));me.transform(Matrix.Scale(k,4)@Matrix.Translation((-(mn[0]+mx[0])/2,-(mn[1]+mx[1])/2,-mn[2])));o.matrix_world=M((-4.9,.6,0),1.45);h=(mx[2]-mn[2])*k
poe(bpy.data.objects.new('c2',me),M((-4.95,.55,h),1.62));poe(bpy.data.objects.new('c3',me),M((-4.9,2.5,0),1.5))
# alvo e cartaz
for r,c in((.42,(.8,.76,.66)),(.32,(.03,.03,.03)),(.22,(.8,.76,.66)),(.12,(.6,.05,.04))):o=cil(r,.02,(-5.92+(.45-r)*.05,2.6,2.2),mat('alvo%.2f'%r,c,.9),'X',32)
texto('FIADO SÓ\nAMANHÃ',(-5.93,.7,2.2),.27,mat('fiado',(.75,.1,.06),.8),math.pi/2)
boneco('mauro',(.75,3.55,0),0,'balcao');boneco('danilo',(-.75,1.0,0),math.pi-.45,'aponta');boneco('negueba',(-2.4,.7,0),math.pi-.9,'bracos')
for x in(-3,0,3):caixa((1.3,.16,.06),(x,1.6,3.36),mat('tubo',(1,.93,.78),brilho=7));lampada((x,1.6,3.25),(1,.88,.68),70,.9,'AREA',(x,1.6,0))
for x in(-3,0,3):lampada((x,3.6,3.2),(1,.8,.5),55,.08,'SPOT',(x,4.95,2.1),1.5)
lampada((-3.5,-4.5,2.4),(.55,.7,1),90,2.2,'AREA',(0,2,1))
ceu((.1,.1,.12),(.1,.1,.1),.3)
foto('loja',(-3.0,-4.2,1.95),(.35,3.2,1.42),25,expo=.25)
