import bpy,math,random,os,sys
from mathutils import Vector,Matrix
from PIL import Image
S='/tmp/claude-0/s/199993119519/scratchpad/';D=S+'dl/'
R=random.Random(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
_lib={}
def traz(b):
    if b not in _lib:
        with bpy.data.libraries.load(D+b,link=False) as (a,c): c.objects=list(a.objects)
        _lib[b]={o.name.split('.0')[0] if False else o.name:o for o in c.objects if o and o.type=='MESH'}
    return _lib[b]
def poe(o,m=None):
    sc.collection.objects.link(o)
    if m is not None:o.matrix_world=m
    return o
def M(p=(0,0,0),rz=0,e=1):
    e=(e,e,e) if not hasattr(e,'__len__') else e
    return Matrix.Translation(p)@Matrix.Rotation(rz,4,'Z')@Matrix.Diagonal((*e,1))
# ---- materiais
def mat(nome,cor=(.5,.5,.5),rug=.8,metal=0,img=None,esc=None,ruido=0,brilho=0,alfa=False,rep=8,tinta=None):
    if nome in bpy.data.materials:return bpy.data.materials[nome]
    m=bpy.data.materials.new(nome);m.use_nodes=True;t=m.node_tree;b=next(n for n in t.nodes if n.type=='BSDF_PRINCIPLED')
    b.inputs['Roughness'].default_value=rug;b.inputs['Metallic'].default_value=metal;b.inputs['Base Color'].default_value=(*cor,1)
    if brilho:b.inputs['Emission Color'].default_value=(*cor,1);b.inputs['Emission Strength'].default_value=brilho
    if img:
        i=t.nodes.new('ShaderNodeTexImage');i.image=bpy.data.images.load(img,check_existing=True);sai=i.outputs[0]
        if esc:
            g=t.nodes.new('ShaderNodeNewGeometry');mp=t.nodes.new('ShaderNodeMapping');mp.inputs['Scale'].default_value=(esc,esc,esc);t.links.new(g.outputs['Position'],mp.inputs[0]);t.links.new(mp.outputs[0],i.inputs[0]);i.projection='BOX';i.projection_blend=.1
        if tinta:
            x=t.nodes.new('ShaderNodeMix');x.data_type='RGBA';x.blend_type='MULTIPLY';x.inputs[0].default_value=1;t.links.new(sai,x.inputs[6]);x.inputs[7].default_value=(*tinta,1);sai=x.outputs[2]
        t.links.new(sai,b.inputs['Base Color'])
        if alfa:t.links.new(i.outputs[1],b.inputs['Alpha'])
    elif ruido:
        g=t.nodes.new('ShaderNodeNewGeometry');n=t.nodes.new('ShaderNodeTexNoise');n.inputs['Scale'].default_value=rep;n.inputs['Detail'].default_value=8;n.inputs['Roughness'].default_value=.75
        n2=t.nodes.new('ShaderNodeTexNoise');n2.inputs['Scale'].default_value=.25;n2.inputs['Detail'].default_value=5
        t.links.new(g.outputs['Position'],n.inputs[0]);t.links.new(g.outputs['Position'],n2.inputs[0])
        a=t.nodes.new('ShaderNodeMath');a.operation='ADD';t.links.new(n.outputs[0],a.inputs[0]);t.links.new(n2.outputs[0],a.inputs[1])
        r=t.nodes.new('ShaderNodeMapRange');r.inputs[1].default_value=.7;r.inputs[2].default_value=1.3;r.inputs[3].default_value=1-ruido;r.inputs[4].default_value=1+ruido;t.links.new(a.outputs[0],r.inputs[0])
        x=t.nodes.new('ShaderNodeVectorMath');x.operation='SCALE';x.inputs[0].default_value=cor;t.links.new(r.outputs[0],x.inputs['Scale']);t.links.new(x.outputs[0],b.inputs['Base Color'])
    return m
def malha(nome,v,f,m,uv=None,liso=False):
    me=bpy.data.meshes.new(nome);me.from_pydata(v,[],f)
    for a in (m if isinstance(m,list) else [m]):me.materials.append(a)
    if uv:
        u=me.uv_layers.new()
        for l in me.loops:u.data[l.index].uv=uv[l.vertex_index]
    if liso:me.shade_smooth()
    o=bpy.data.objects.new(nome,me);return poe(o)
def caixa(t,p,m,rz=0,rx=0):
    x,y,z=t[0]/2,t[1]/2,t[2]/2
    v=[(a,b,c) for a in(-x,x) for b in(-y,y) for c in(-z,z)]
    o=malha('cx',v,[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)],m);o.matrix_world=Matrix.Translation(p)@Matrix.Rotation(rz,4,'Z')@Matrix.Rotation(rx,4,'X');return o
def cil(r,h,p,m,eixo='Z',n=16):
    v=[(r*math.cos(a*math.tau/n),r*math.sin(a*math.tau/n),z) for z in(-h/2,h/2) for a in range(n)]
    f=[(a,(a+1)%n,(a+1)%n+n,a+n) for a in range(n)]+[tuple(range(n-1,-1,-1)),tuple(range(n,2*n))]
    o=malha('cil',v,f,m);o.matrix_world=Matrix.Translation(p)@(Matrix() if eixo=='Z' else Matrix.Rotation(math.pi/2,4,'Y' if eixo=='X' else 'X'));return o
def tubo(a,b,r,m,n=6):
    a,b=Vector(a),Vector(b);d=b-a;o=cil(r,d.length,(0,0,0),m,n=n);o.matrix_world=Matrix.Translation((a+b)/2)@d.to_track_quat('Z','Y').to_matrix().to_4x4();return o
def texto(t,p,tam,m,rz=0,rx=math.pi/2,fonte='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',fundo=.02):
    c=bpy.data.curves.new('t','FONT');c.body=t;c.size=tam;c.align_x='CENTER';c.align_y='CENTER';c.extrude=fundo
    if os.path.exists(fonte):c.font=bpy.data.fonts.load(fonte,check_existing=True)
    c.materials.append(m);o=bpy.data.objects.new('t',c);poe(o,Matrix.Translation(p)@Matrix.Rotation(rz,4,'Z')@Matrix.Rotation(rx,4,'X'));return o
# ---- carros: textura ampliada, sem emblema
def _tex(f):
    s=S+'tex/'+f.replace('/','_').replace(' ','');
    if not os.path.exists(s):
        os.makedirs(S+'tex',exist_ok=True);im=Image.open(D+'psx/'+f).convert('RGB');px=im.load()
        def tapa(x0,y0,x1,y1,de):
            c=px[de]
            for x in range(x0,x1+1):
                for y in range(y0,y1+1):px[x,y]=c
        if 'Car 01' in f:tapa(38,9,42,14,(45,10))
        if 'Car 03' in f:tapa(25,37,29,41,(33,39))
        if 'Car 04' in f:tapa(62,30,67,35,(72,33))
        im.resize((1024,1024),Image.LANCZOS).save(s)
    return s
CARROS={'perua':('Car 01/Car','Car 01/car_%s.png',['red','blue','gray']),'seda':('Car 02/Car2','Car 02/car2_%s.png',['black','red']),'hatch':('Car 03/Car3','Car 03/car3_%s.png',['red','yellow']),'van':('Car 04/Car4','Car 04/car4_%s.png',['grey','lightorange']),'barca':('Car 05/Car5','Car 05/car5_%s.png',['green','grey']),'taxi':('Car 05/Car5_Taxi',None,[]),'baú':('Car 08/Car8','Car 08/Car8_%s.png',['grey','purple']),'sucata':('Car 06/Car6',None,[])}
BASE={'perua':'Car 01/car.png','seda':'Car 02/car2.png','hatch':'Car 03/car3.png','van':'Car 04/car4.png','barca':'Car 05/car5.png','taxi':'Car 05/car5_taxi.png','baú':'Car 08/Car8.png','sucata':'Car 06/car6.png'}
ESC={'baú':.80,'van':.72}
def carro(q,p,rz=0,cor=None):
    b,pad,_=CARROS[q];o0=list(traz('psx/'+b+'.blend').values())[0]
    f=pad%cor if cor else BASE[q];n='carro_'+f
    if n not in bpy.data.materials:
        m=mat(n,img=_tex(f),rug=.32);bs=next(x for x in m.node_tree.nodes if x.type=='BSDF_PRINCIPLED');bs.inputs['Coat Weight'].default_value=.0 if q=='sucata' else .5;bs.inputs['Coat Roughness'].default_value=.12
    o=bpy.data.objects.new(q,o0.data.copy());o.data.transform(o0.matrix_basis);o.data.materials.clear();o.data.materials.append(bpy.data.materials[n])
    return poe(o,M((p[0],p[1],p[2]+.03),rz,ESC.get(q,.72)))
# ---- fachadas com textura de foto
def modulo(n,p,e,rz):
    b='predios2/pacote.blend' if n.startswith('building') else 'predios4/pacote.blend'
    o0=traz(b)[n];xs=[v.co.x for v in o0.data.vertices];mw=o0.matrix_basis
    ps=[mw@v.co for v in o0.data.vertices];x0=min(q.x for q in ps);z0=min(q.z for q in ps);y0=max(q.y for q in ps)
    o=bpy.data.objects.new(n,o0.data);return poe(o,M(p,rz,e)@Matrix.Translation((-x0,-y0,-z0))@mw)
TAM={'building_front3':(5,5),'building_front4':(3.21,5),'building_front8':(5,3.75),'building_garage':(5,1.83),'building_h_windows':(5,5),'building_l2':(5,3.23),'building_office5':(5,3.22),'shop_front11':(5,2.55),'shop_front5':(4.97,2.73),'shop_front7':(5,3.58),'shop_front9':(5,2.22),'shop_front8':(5,4.81),'shop_front6':(5.97,2.01),'shop_front10':(5,1.96)}
def predio(p,rz,w,d,terreo,cima,andares,alto_t=4,alto_c=3.4,placa=None,cor_p=(.7,.12,.1),corpo=(.55,.52,.48),letra=(1,1,.9),topo=True):
    """p = canto esquerdo da frente; a frente olha para -Y local. Módulos se repetem na largura; os lados recebem os de cima."""
    A=M(p,rz)
    def fila(n,larg,alto,z,ang,orig):
        tw,th=TAM[n];k=max(1,round(larg/(tw*alto/th)));lw=larg/k
        for i in range(k):
            q=A@Matrix.Translation(orig)@Matrix.Rotation(ang,4,'Z')@Matrix.Translation((i*lw,0,z))
            o=modulo(n,(0,0,0),1,0);o.matrix_world=q@Matrix.Diagonal((lw/tw,1,alto/th,1))@o.matrix_world
    if terreo:fila(terreo,w,alto_t,0,0,(0,0,0))
    H=alto_t+andares*alto_c
    for a in range(andares):
        fila(cima,w,alto_c,alto_t+a*alto_c,0,(0,0,0))
        fila(cima,d,alto_c,alto_t+a*alto_c,math.pi/2,(w,0,0));fila(cima,d,alto_c,alto_t+a*alto_c,-math.pi/2,(0,d,0))
    c=caixa((w-.1,d-.1,H-.05),(0,0,0),mat('corpo%s'%(corpo,),corpo,ruido=.18));c.matrix_world=A@Matrix.Translation((w/2,d/2+.05,H/2))
    if topo:
        c=caixa((w+.5,d+.5,.35),(0,0,0),mat('cornija',(.42,.40,.37),ruido=.15));c.matrix_world=A@Matrix.Translation((w/2,d/2,H+.1))
        for _ in range(2):
            c=cil(.8,1.3,(0,0,0),mat('caixadagua',(.12,.28,.5),.5));c.matrix_world=A@Matrix.Translation((R.uniform(2,max(2.1,w-2)),R.uniform(2,max(2.1,d-2)),H+.9))
    if placa:
        c=caixa((w*.92,.25,1.05),(0,0,0),mat('placa%s'%(cor_p,),cor_p,.5));c.matrix_world=A@Matrix.Translation((w/2,-.35,alto_t-.45))
        tm=min(.85,w*.92/len(placa)*1.25);t=texto(placa,(0,0,0),tm,mat('letra%s'%(letra,),letra,.5,brilho=.25));t.matrix_world=A@Matrix.Translation((w/2,-.5,alto_t-.47))@Matrix.Rotation(math.pi/2,4,'X')
        n=max(2,int(w/1.1))  # toldo listrado
        for i in range(n):
            c=caixa((w*.92/n,1.5,.06),(0,0,0),mat('toldo%d%s'%(i%2,cor_p),cor_p if i%2 else (.85,.82,.75),.8));c.matrix_world=A@Matrix.Translation((w*.04+(i+.5)*w*.92/n,-1.15,alto_t-1.2))@Matrix.Rotation(.35,4,'X')
# ---- casas
_casas=None
def casa(k,p,rz,e=5.2):
    """k de 0 a 11: as doze casas do pacote."""
    global _casas
    if _casas is None:
        L=traz('casas/houses.blend');bpy.context.view_layer.update();its=[]
        for o in L.values():
            ps=[o.matrix_basis@Vector(c) for c in o.bound_box];mn=[min(q[i] for q in ps) for i in range(3)];mx=[max(q[i] for q in ps) for i in range(3)]
            if mx[0]-mn[0]>9:continue
            its.append((o,(mn[0]+mx[0])/2,(mn[1]+mx[1])/2,mn,mx))
        g=[]  # junta as peças que se tocam
        for it in its:
            junta=[c for c in g if any(it[3][0]<j[4][0]+.12 and it[4][0]>j[3][0]-.12 and it[3][1]<j[4][1]+.12 and it[4][1]>j[3][1]-.12 for j in c)]
            n=[it]
            for c in junta:n+=c;g.remove(c)
            g.append(n)
        g=[c for c in g if max(j[4][2] for j in c)>.8 and len(c)>2]
        g.sort(key=lambda c:(round(min(j[3][1] for j in c)/6),min(j[3][0] for j in c)));_casas=g
    c=_casas[k%len(_casas)];cx=(min(j[3][0] for j in c)+max(j[4][0] for j in c))/2;cy=(min(j[3][1] for j in c)+max(j[4][1] for j in c))/2
    for j in c:poe(bpy.data.objects.new('casa',j[0].data),M(p,rz,e)@Matrix.Translation((-cx,-cy,0))@j[0].matrix_basis)
# ---- plantas
def palmeira(p,h=9,rz=0,tipo='palm_straight'):
    n='_pl_'+tipo
    if n not in bpy.data.meshes:
        bpy.ops.wm.obj_import(filepath=D+'palm/'+tipo+'.obj');o=bpy.context.selected_objects[0];me=o.data;me.transform(o.matrix_world);me.name=n
        zs=[v.co.z for v in me.vertices];me.transform(Matrix.Diagonal((1/(max(zs)-min(zs)),)*3+(1,))@Matrix.Translation((0,0,-min(zs))))
        i=S+'tex/palm.png'
        if not os.path.exists(i):os.makedirs(S+'tex',exist_ok=True);Image.open(D+'palm/diffuse.tga').resize((1024,1024)).save(i)
        m=mat('palma',img=i,alfa=True,rug=.7,tinta=(1.25,1.3,1.0));me.materials.clear();me.materials.append(m);bpy.data.objects.remove(o)
    return poe(bpy.data.objects.new('palma',bpy.data.meshes[n]),M(p,rz,h))
def outono(p,h=8,rz=0):
    o=arvore(p,h,rz);c=R.choice([(2.6,1.0,.35),(2.9,1.35,.30),(2.0,.62,.30),(2.3,1.5,.45)]);n='folha%s'%(c,)
    k='_arv%s'%(c,)
    if k not in bpy.data.meshes:
        me=o.data.copy();me.name=k;me.materials.clear();me.materials.append(mat(n,img=D+'tree5/tree_01/texture_laubbaum.png',alfa=True,rug=.8,tinta=c))
    o.data=bpy.data.meshes[k];return o
def arvore(p,h=8,rz=0):
    L=traz('tree5/tree_01/laubbaum.blend');n='_arv'
    if n not in bpy.data.meshes:
        o=max(L.values(),key=lambda o:len(o.data.polygons));me=o.data.copy();me.name=n;me.transform(o.matrix_basis)
        xs=[v.co for v in me.vertices];mn=min(v.z for v in xs);H=max(v.z for v in xs)-mn;me.transform(Matrix.Diagonal((1/H,)*3+(1,))@Matrix.Translation((-sum(v.x for v in xs)/len(xs),-sum(v.y for v in xs)/len(xs),-mn)))
        m=mat('folha',img=D+'tree5/tree_01/texture_laubbaum.png',alfa=True,rug=.8,tinta=(1.2,1.35,.9));me.materials.clear();me.materials.append(m)
    return poe(bpy.data.objects.new('arv',bpy.data.meshes[n]),M(p,rz,h))
# ---- turma (modelos aprovados)
def casca(o):
    # o contorno de desenho é uma casca virada para dentro: só a câmera enxerga, sem barrar a luz
    me=o.data;a=me.color_attributes[0].data;m=bpy.data.materials.get('contorno')
    if not m:
        m=bpy.data.materials.new('contorno');m.use_nodes=True;t=m.node_tree;t.nodes.clear();sa=t.nodes.new('ShaderNodeOutputMaterial');e=t.nodes.new('ShaderNodeEmission');e.inputs[0].default_value=(.012,.014,.018,1);tr=t.nodes.new('ShaderNodeBsdfTransparent');x=t.nodes.new('ShaderNodeMixShader')
        g=t.nodes.new('ShaderNodeNewGeometry');lp=t.nodes.new('ShaderNodeLightPath');s1=t.nodes.new('ShaderNodeMath');s1.operation='SUBTRACT';s1.use_clamp=True;t.links.new(lp.outputs['Is Camera Ray'],s1.inputs[0]);t.links.new(g.outputs['Backfacing'],s1.inputs[1])
        t.links.new(s1.outputs[0],x.inputs[0]);t.links.new(tr.outputs[0],x.inputs[1]);t.links.new(e.outputs[0],x.inputs[2]);t.links.new(x.outputs[0],sa.inputs[0])
    import collections
    q=lambda p:tuple(round(c,3) for c in a[p.loop_indices[0]].color[:3])
    ce=sum((v.co for v in me.vertices),Vector())/len(me.vertices);dentro=lambda p:(p.center-ce).dot(p.normal)<0
    n=collections.Counter(q(p) for p in me.polygons if max(q(p))<.25 and q(p)[2]>q(p)[0]+.02 and dentro(p)).most_common(1)
    me.materials.append(m)
    if n:
        for p in me.polygons:
            if q(p)==n[0][0]:p.material_index=1
def boneco(id,p,rz=0,pose='parado'):
    antes=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath='/home/user/repo/assets/bonecos/%s.glb'%id)
    n={o.name.split('.')[0]:o for o in bpy.data.objects if o not in antes};raiz=[o for o in n.values() if o.parent is None or o.parent in antes][0]
    for o in n.values():
        if o.type=='MESH':
            for m in o.data.materials:
                for x in m.node_tree.nodes:
                    if x.type=='BSDF_PRINCIPLED':x.inputs['Roughness'].default_value=.75
            if not o.name.startswith('rosto') and len(o.data.color_attributes):
                t=o.data.materials[0].node_tree;at=next((x for x in t.nodes if x.type=='ATTRIBUTE'),None);bs=next(x for x in t.nodes if x.type=='BSDF_PRINCIPLED')
                if at and not any(x.type=='GAMMA' for x in t.nodes):  # o jogo usa a cor dos vértices sem converter
                    ga=t.nodes.new('ShaderNodeGamma');ga.inputs[1].default_value=2.2;t.links.new(at.outputs[0],ga.inputs[0]);t.links.new(ga.outputs[0],bs.inputs['Base Color'])
                casca(o)
    P={'parado':{'braco_L':(.12,.12,0),'braco_R':(-.08,-.12,0),'antebraco_L':(-.35,0,0),'antebraco_R':(-.3,0,0)},
       'anda':{'perna_L':(-.5,0,0),'perna_R':(.42,0,0),'canela_L':(.15,0,0),'canela_R':(.5,0,0),'braco_L':(.55,.1,0),'braco_R':(-.5,-.1,0),'antebraco_L':(-.4,0,0),'antebraco_R':(-.7,0,0),'corpo':(.06,0,.05)},
       'aponta':{'braco_R':(-1.45,-.1,0),'antebraco_R':(-.1,0,0),'braco_L':(.1,.15,0),'antebraco_L':(-.4,0,0),'cabeca':(0,0,-.2)},
       'bracos':{'braco_L':(-.55,.05,-.25),'antebraco_L':(-1.35,0,-.75),'braco_R':(-.55,-.05,.25),'antebraco_R':(-1.35,0,.75)},
       'balcao':{'braco_L':(-.7,.3,0),'antebraco_L':(-.5,0,0),'braco_R':(-.7,-.3,0),'antebraco_R':(-.5,0,0),'corpo':(.12,0,0),'cabeca':(-.1,0,.0)}}[pose]
    for k,(x,y,z) in P.items():
        if k in n:
            o=n[k];o.rotation_mode='XYZ';o.rotation_euler=(x,y,z)
    raiz.rotation_mode='XYZ';raiz.location=p;raiz.rotation_euler=(raiz.rotation_euler.x if False else 0,0,rz);return n
# ---- luz, neblina e foto
def sol(alt,az,forca,cor,ang=.6):
    l=bpy.data.lights.new('sol','SUN');l.energy=forca;l.color=cor;l.angle=math.radians(ang);o=poe(bpy.data.objects.new('sol',l));o.rotation_euler=(math.pi/2-alt,0,az);return o
def ceu(alto,baixo,forca=1,nuvem=.0,cor_n=(1,.85,.7)):
    w=bpy.data.worlds.new('w');sc.world=w;w.use_nodes=True;t=w.node_tree;b=t.nodes['Background'];b.inputs[1].default_value=forca
    g=t.nodes.new('ShaderNodeTexCoord');s=t.nodes.new('ShaderNodeSeparateXYZ');t.links.new(g.outputs['Generated'],s.inputs[0])
    r=t.nodes.new('ShaderNodeValToRGB');e=r.color_ramp.elements;e[0].position=0;e[0].color=(*baixo,1);e[1].position=.55;e[1].color=(*alto,1);t.links.new(s.outputs[2],r.inputs[0]);sai=r.outputs[0]
    if nuvem:
        mp=t.nodes.new('ShaderNodeMapping');mp.inputs['Scale'].default_value=(1.6,1.6,7);t.links.new(g.outputs['Generated'],mp.inputs[0]);n=t.nodes.new('ShaderNodeTexNoise');n.inputs['Scale'].default_value=2.2;n.inputs['Detail'].default_value=9;n.inputs['Roughness'].default_value=.58;t.links.new(mp.outputs[0],n.inputs[0])
        q=t.nodes.new('ShaderNodeMapRange');q.inputs[1].default_value=.50;q.inputs[2].default_value=.72;q.inputs[4].default_value=nuvem;t.links.new(n.outputs[0],q.inputs[0])
        x=t.nodes.new('ShaderNodeMix');x.data_type='RGBA';t.links.new(q.outputs[0],x.inputs[0]);t.links.new(sai,x.inputs[6]);x.inputs[7].default_value=(*cor_n,1);sai=x.outputs[2]
    t.links.new(sai,b.inputs[0])
def neblina(cor,ini,fim,maxi=.8):
    for m in bpy.data.materials:
        if not m.node_tree:continue
        t=m.node_tree;o=next((n for n in t.nodes if n.type=='OUTPUT_MATERIAL' and n.inputs[0].is_linked),None)
        if not o:continue
        de=o.inputs[0].links[0].from_socket;c=t.nodes.new('ShaderNodeCameraData');r=t.nodes.new('ShaderNodeMapRange');r.inputs[1].default_value=ini;r.inputs[2].default_value=fim;r.inputs[4].default_value=maxi;t.links.new(c.outputs['View Distance'],r.inputs[0])
        lp=t.nodes.new('ShaderNodeLightPath');k=t.nodes.new('ShaderNodeMath');k.operation='MULTIPLY';t.links.new(r.outputs[0],k.inputs[0]);t.links.new(lp.outputs['Is Camera Ray'],k.inputs[1])
        e=t.nodes.new('ShaderNodeEmission');e.inputs[0].default_value=(*cor,1);x=t.nodes.new('ShaderNodeMixShader');t.links.new(k.outputs[0],x.inputs[0]);t.links.new(de,x.inputs[1]);t.links.new(e.outputs[0],x.inputs[2]);t.links.new(x.outputs[0],o.inputs[0])
def lampada(p,cor,w,r=.2,tipo='POINT',alvo=None,ang=1.2):
    l=bpy.data.lights.new('l',tipo);l.energy=w;l.color=cor
    if tipo=='AREA':l.size=r
    else:l.shadow_soft_size=r
    if tipo=='SPOT':l.spot_size=ang
    o=poe(bpy.data.objects.new('l',l));o.location=p
    if alvo:o.rotation_euler=(Vector(alvo)-Vector(p)).to_track_quat('-Z','Y').to_euler()
    return o
def foto(nome,de,para,lente=32,expo=0,visual='AgX',look='AgX - Medium High Contrast',w=1440,h=810):
    rap='-r' in sys.argv;c=bpy.data.cameras.new('c');c.lens=lente;c.clip_end=6000;o=poe(bpy.data.objects.new('c',c));o.location=de;o.rotation_euler=(Vector(para)-Vector(de)).to_track_quat('-Z','Y').to_euler();sc.camera=o
    r=sc.render;r.engine='CYCLES';cy=sc.cycles;cy.samples=16 if rap else 32;cy.use_adaptive_sampling=True;cy.adaptive_threshold=.03;cy.use_denoising=True;cy.max_bounces=5;cy.transparent_max_bounces=16;cy.sample_clamp_indirect=4
    r.resolution_x=w;r.resolution_y=h;r.resolution_percentage=50 if rap else 100;r.threads_mode='FIXED';r.threads=int(os.environ.get('FIOS','4'))
    sc.view_settings.view_transform=visual;sc.view_settings.look=look;sc.view_settings.exposure=expo
    r.filepath=S+'conceito/'+nome+('_r' if rap else '')+'.png';r.image_settings.file_format='PNG';bpy.ops.render.render(write_still=True);print('PRONTO',nome)
