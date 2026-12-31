import sys;sys.path.append('/tmp/claude-0/s/199993119519/scratchpad/cena')
from base import *
import geo,numpy as np
from geo import casas,zalt,alt,terra,W,H,dc,incl,rep
# y do mapa aponta para o sul; aqui o norte é +Y
k=3;Z=alt[::k,::k];ny,nx=Z.shape;xs=np.arange(nx)*2*k;ys=np.arange(ny)*2*k
v=[(float(xs[i]),float(-ys[j]),float(Z[j,i])*1.15) for j in range(ny) for i in range(nx)]
f=[(j*nx+i,(j+1)*nx+i,(j+1)*nx+i+1,j*nx+i+1) for j in range(ny-1) for i in range(nx-1)]
malha('terra',v,f,mat('terra',img=S+'tex/regiao.png',rug=.95),uv=[(p[0]/W,1+p[1]/H) for p in v],liso=True)
mar=mat('mar',(.02,.16,.21),.16);t=mar.node_tree;bs=next(n for n in t.nodes if n.type=='BSDF_PRINCIPLED');n=t.nodes.new('ShaderNodeTexNoise');n.inputs['Scale'].default_value=.05;n.inputs['Detail'].default_value=8;g=t.nodes.new('ShaderNodeNewGeometry');bp=t.nodes.new('ShaderNodeBump');bp.inputs['Strength'].default_value=.5;bp.inputs['Distance'].default_value=3;t.links.new(g.outputs['Position'],n.inputs[0]);t.links.new(n.outputs[0],bp.inputs['Height']);t.links.new(bp.outputs[0],bs.inputs['Normal'])
malha('mar',[(-9000,-9000,0),(12000,-9000,0),(12000,9000,0),(-9000,9000,0)],[(0,1,2,3)],mar)
def janela(n,cor):
    m=mat(n,cor,.7);t=m.node_tree;b=next(x for x in t.nodes if x.type=='BSDF_PRINCIPLED');u=t.nodes.new('ShaderNodeUVMap');br=t.nodes.new('ShaderNodeTexBrick');br.offset=0;br.inputs['Color1'].default_value=(.05,.08,.12,1);br.inputs['Color2'].default_value=(.10,.14,.18,1);br.inputs['Mortar'].default_value=(*cor,1);br.inputs['Scale'].default_value=1;br.inputs['Mortar Size'].default_value=.75;br.inputs['Brick Width'].default_value=3;br.inputs['Row Height'].default_value=3.2;t.links.new(u.outputs[0],br.inputs[0]);t.links.new(br.outputs[0],b.inputs['Base Color']);return m
paleta=[(.62,.52,.40),(.52,.50,.47),(.60,.36,.24),(.42,.45,.50),(.66,.60,.48),(.45,.30,.24),(.50,.56,.54)]
par=[janela('pj%d'%i,c) for i,c in enumerate(paleta)];tel=[mat('tel%d'%i,c,.9) for i,c in enumerate([(.42,.17,.09),(.36,.34,.32),(.50,.24,.13)])]
G=[([],[],[]) for _ in par+tel]
def add(m,vs,fs,uv):
    a,b,c=G[m];o=len(a);a+=vs;b+=[tuple(o+i for i in f) for f in fs];c+=uv
for x,y,w,p,a,h,tp in casas:
    z=float(zalt(x,y)[0])*1.15-1.5;h=h*1.2+1.5;ca,sa=math.cos(-a),math.sin(-a);c=[(x+u*w/2*ca-q*p/2*sa,-y+u*w/2*sa+q*p/2*ca) for u,q in((-1,-1),(1,-1),(1,1),(-1,1))];m=R.randrange(len(par))
    L=[w,p,w,p]
    for i in range(4):
        q,r=c[i],c[(i+1)%4];add(m,[(*q,z),(*r,z),(*r,z+h),(*q,z+h)],[(0,1,2,3)],[(0,0),(L[i],0),(L[i],h),(0,h)])
    T=len(par)+(1 if h>14 or R.random()<.3 else R.choice((0,2)))
    if h>13:add(T,[(*q,z+h) for q in c],[(0,1,2,3)],[(0,0)]*4)
    else:
        e=1.08;c2=[(x+(q[0]-x)*e,-y+(q[1]+y)*e) for q in c];m1=((c2[0][0]+c2[3][0])/2,(c2[0][1]+c2[3][1])/2,z+h+2.4);m2=((c2[1][0]+c2[2][0])/2,(c2[1][1]+c2[2][1])/2,z+h+2.4)
        add(T,[(*q,z+h) for q in c2]+[m1,m2],[(0,1,5,4),(2,3,4,5),(0,4,3),(1,2,5)],[(0,0)]*6)
for (a,b,c),m in zip(G,par+tel):
    if a:malha('casas',a,b,m,uv=c)
# mata: copas simples
import random
rr=random.Random(3);fo=[mat('f%d'%i,c,1) for i,c in enumerate([(.045,.085,.022),(.065,.11,.03),(.03,.065,.02)])];ico=[(0,0,1)]+[(.9*math.cos(a*math.tau/6),.9*math.sin(a*math.tau/6),.35) for a in range(6)]+[(.6*math.cos(a*math.tau/6+.5),.6*math.sin(a*math.tau/6+.5),-.5) for a in range(6)]
fi=[(0,1+i,1+(i+1)%6) for i in range(6)]+[(1+i,7+i,1+(i+1)%6) for i in range(6)]+[(1+(i+1)%6,7+i,7+(i+1)%6) for i in range(6)]
g3=[([],[]) for _ in fo];cs=np.array([(c[0],c[1]) for c in casas]);n=0
rs=np.vstack([geo.todas]+geo.ruas)
while n<9000:
    x,y=rr.uniform(0,W),rr.uniform(0,H);j,i=int(y/2),int(x/2)
    if not terra[j,i] or dc[j,i]<30 or rep[j,i]:continue
    al=alt[j,i];dens=.25+min(1,al/60)
    if geo.n2[j,i]*.3+dens<rr.random()*1.1:continue
    if np.min(np.abs(cs-(x,y)).sum(1))<16 or np.min(np.abs(rs-(x,y)).sum(1))<15:continue
    r=rr.uniform(4,8);z=al*1.15+r*.6;a,b=g3[rr.randrange(3)];o=len(a);a+=[(x+p[0]*r,-y+p[1]*r,z+p[2]*r*1.1) for p in ico];b+=[tuple(o+q for q in f) for f in fi];n+=1
for (a,b),m in zip(g3,fo):malha('mata',a,b,m,liso=True)
# ponte de verdade sobre a baía
con=mat('concreto',(.55,.53,.49),.8);asf=mat('asf',(.07,.07,.075),.85);cabo=mat('cabo',(.75,.22,.12),.6)
pt=[p for p in geo.rodovia if 960<p[0]<1720 and p[1]>1000];pt.sort(key=lambda p:p[0]);n=len(pt);vv=[];ff=[];zs=[]
for i,p in enumerate(pt):
    a=pt[max(0,i-1)];b=pt[min(n-1,i+1)];d=np.array(b)-np.array(a);d/=np.hypot(*d);nn=np.array((-d[1],d[0]))*9;t=i/(n-1);z=max(5.5,float(zalt(*p)[0])*1.15+.8,0)+20*math.sin(math.pi*t)**1.0;zs.append(z)
    vv+=[(p[0]+nn[0],-(p[1]+nn[1]),z),(p[0]-nn[0],-(p[1]-nn[1]),z),(p[0]+nn[0],-(p[1]+nn[1]),z-2.4),(p[0]-nn[0],-(p[1]-nn[1]),z-2.4)]
for i in range(n-1):ff.append((4*i,4*i+4,4*i+5,4*i+1))
malha('tab',vv,ff,asf);malha('tab2',vv,[t for i in range(n-1) for t in((4*i,4*i+2,4*i+6,4*i+4),(4*i+1,4*i+5,4*i+7,4*i+3),(4*i+2,4*i+3,4*i+7,4*i+6))],con)
for i in range(8,n-8,9):cil(3,zs[i]+8,(pt[i][0],-pt[i][1],(zs[i]-10)/2),con,n=10)
for c in(int(n*.36),int(n*.64)):
    for s in(-1,1):caixa((4,3.5,72),(pt[c][0],-pt[c][1]+s*10.5,zs[c]+18),cabo)
    for zz in(24,50):caixa((3.4,21,3.5),(pt[c][0],-pt[c][1],zs[c]+zz),cabo)
    for s in(-1,1):
        for k in range(1,8):
            for l in(-1,1):
                j=c+l*k*3
                if 0<=j<n:tubo((pt[c][0],-pt[c][1]+s*10.5,zs[c]+53-k*2),(pt[j][0],-pt[j][1]+s*9,zs[j]),.45,cabo,4)
sol(.50,-.75,5.2,(1,.80,.58),1);ceu((.16,.34,.66),(.98,.78,.60),1.0,.7,(1,.93,.86));neblina((.90,.74,.62),900,4200,.85)
foto('aerea',(330,-2130,330),(1130,-820,10),30,expo=.2)
