import sys;sys.path.append('/tmp/claude-0/s/199993119519/scratchpad/cena')
from geo import *
from PIL import Image,ImageDraw,ImageFont
from scipy.ndimage import zoom,gaussian_filter
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra
S='/tmp/claude-0/s/199993119519/scratchpad/'
AM,VM,AZ,RX,BR,ESC=(244,190,72),(226,74,58),(84,156,226),(186,92,232),(246,243,232),(20,23,27)
def F(t,n='Bold'):return ImageFont.truetype('/usr/share/fonts/opentype/inter/Inter-%s.otf'%n,int(t))
campus=(590,905);canal=spl([(500,1060),(560,1120),(575,1200),(545,1290),(560,1380),(530,1480),(545,1580)])
ligacao=spl([(700,890),(650,900),(600,945)])
def mapa(x0,y0,larg,alt_,e):
    """Recorte do mundo desenhado como vetor, em e pixels por metro: nítido em qualquer zoom."""
    w,h=int(larg*e),int(alt_*e);gx,gy=np.meshgrid((np.arange(w)/e+x0)/q,(np.arange(h)/e+y0)/q);am=lambda a,o=1:map_coordinates(a.astype('f4'),[gy,gx],order=o,mode='nearest')
    c=gaussian_filter(np.where(terra,np.minimum(dc,40),-np.minimum(dm,200)).astype(float),2.2);c=am(c,3);z=am(gaussian_filter(alt,2.5),3);rp=am(gaussian_filter(rep.astype(float),1.5))
    im=np.empty((h,w,3),'u1');im[:]=(74,124,150);im[c<-22]=(64,111,138);im[c<-60]=(56,100,127)
    t=c>0;im[t]=(226,208,160);v=c>13;im[v]=(150,172,112)
    for a,k in((16,(138,160,102)),(32,(126,147,93)),(52,(136,138,96)),(76,(146,132,102)),(104,(160,146,120)),(135,(178,166,144))):im[v&(z>a)]=k
    im[rp>.5]=(74,124,150);im=Image.fromarray(im);d=ImageDraw.Draw(im);T=lambda p:[((a[0]-x0)*e,(a[1]-y0)*e) for a in p]
    def L(p,wd,cor):
        p=T(p);wd=max(1,round(wd*e));d.line(p,fill=cor,width=wd,joint='curve')
        for a in(p[0],p[-1]):d.ellipse([a[0]-wd/2,a[1]-wd/2,a[0]+wd/2,a[1]+wd/2],fill=cor)
    return im,d,T,L
def desenha(x0,y0,larg,alt_,e):
    im,d,T,L=mapa(x0,y0,larg,alt_,e)
    for x,y,w,p,a,h,t in casas:  # chão de cidade debaixo dos quarteirões
        if t!='Morro':
            r=30;X_,Y_=T([(x,y)])[0];d.ellipse([X_-r*e,Y_-r*e,X_+r*e,Y_+r*e],fill=(196,190,174))
    L(rio,15,(74,124,150));L(canal,17,(120,118,110));L(canal,12,(168,164,152));L(canal,3,(110,146,150))
    for x,y,w,h,a in((600,640,80,54,.2),(690,600,70,50,-.1),(650,700,60,44,.3)):
        ca,sa=math.cos(a),math.sin(a);d.polygon(T([(x+u*w/2*ca-k*h/2*sa,y+u*w/2*sa+k*h/2*ca) for u,k in((-1,-1),(1,-1),(1,1),(-1,1))]),fill=(206,182,104))
    # campus
    cx,cy=campus;d.ellipse([*T([(cx-80,cy-62)])[0],*T([(cx+80,cy+56)])[0]],fill=(132,170,98),outline=(140,84,60),width=max(2,int(2.5*e)))
    d.ellipse([*T([(cx-14,cy+2)])[0],*T([(cx+14,cy+26)])[0]],outline=(222,210,180),width=int(4*e));L([(cx,cy+26),(cx+4,cy+52)],5,(222,210,180))
    for bx,by,bw,bh in((0,-22,52,17),(-48,-8,15,30),(48,-8,15,28),(-46,28,28,18)):d.rectangle([*T([(cx+bx-bw/2,cy+by-bh/2)])[0],*T([(cx+bx+bw/2,cy+by+bh/2)])[0]],fill=(172,92,66),outline=(112,58,44),width=max(1,int(e)))
    d.rectangle([*T([(cx+32,cy+20)])[0],*T([(cx+58,cy+36)])[0]],fill=(196,104,66),outline=BR,width=max(1,int(e)))
    CAS=(92,90,86);R2=[r for r in ruas]
    for r in R2:L(r,10,CAS)
    for r in secund+[ligacao]:L(r,11,CAS)
    for r in principais:L(r,18,(74,62,44))
    for r in R2:L(r,7.5,(244,241,232))
    for r in secund+[ligacao]:L(r,8,(244,241,232))
    for r in principais:L(r,13.5,AM)
    L(trem,5,(70,66,62))
    for i in range(0,len(trem)-2,5):L(trem[i:i+3],2.4,(236,232,222))
    for x,y,w,p,a,h,t in casas:
        ca,sa=math.cos(a),math.sin(a);v=lambda k:T([(x+(u*w/2*ca-m*p/2*sa)*k,y+(u*w/2*sa+m*p/2*ca)*k) for u,m in((-1,-1),(1,-1),(1,1),(-1,1))])
        cor={'Centro':(158,150,150),'Nova':(150,158,176),'Porto':(142,142,142),'Morro':(204,124,88),'Interior':(200,142,108),'Baixada':(206,136,98)}.get(t,(196,170,138))
        if t=='Morro' and math.hypot(x-cx,y-cy)<90:continue
        s=v(1);d.polygon([(a_+1.6*e,b_+1.8*e) for a_,b_ in s],fill=(116,112,100));d.polygon(s,fill=cor)
    return im
def rota(de,para):
    P=[];
    for r in ruas+principais+secund+[ligacao]:
        for a,b_ in zip(r,r[1:]):P+=[tuple(a),tuple((a+b_)/2)]
    P=np.array(P);k=cKDTree(P);pr=k.query_pairs(7.5,output_type='ndarray');w=np.hypot(*(P[pr[:,0]]-P[pr[:,1]]).T)**1.05
    m=coo_matrix((w,(pr[:,0],pr[:,1])),shape=(len(P),)*2).tocsr();a,b_=k.query(de)[1],k.query(para)[1];D_,pv=dijkstra(m,False,a,return_predecessors=True);r=[b_]
    while r[-1]!=a and pv[r[-1]]>=0:r.append(pv[r[-1]])
    print('rota',len(r),D_[b_]);r=P[r[::-1]];return np.array([r[max(0,i-3):i+4].mean(0) for i in range(len(r))])
def seta(d,x,y,g,t,cor=BR):
    f=lambda k:[(x+(a*math.cos(g)-b_*math.sin(g))*t*k,y+(a*math.sin(g)+b_*math.cos(g))*t*k) for a,b_ in((0,-1.15),(.8,.9),(0,.5),(-.8,.9))];d.polygon(f(1.4),fill=ESC);d.polygon(f(1),fill=cor)
def icone(d,x,y,t,cor,s,forma='o',claro=False):
    b_=[x-s,y-s,x+s,y+s];k=[x-s-4,y-s-4,x+s+4,y+s+4]
    if forma=='o':d.ellipse(k,fill=ESC);d.ellipse(b_,fill=cor)
    else:d.rounded_rectangle(k,s*.45,fill=ESC);d.rounded_rectangle(b_,s*.35,fill=cor)
    d.text((x,y),t,font=F(s*1.25,'ExtraBold'),fill=BR if claro else ESC,anchor='mm')
if __name__=='__main__':
    K=2;W1,H1=1920,1080;e=1.27*K;x0,y0=130,610;im=desenha(x0,y0,W1*K/e+1,H1*K/e+1,e).crop((0,0,W1*K,H1*K));d=ImageDraw.Draw(im,'RGBA');T=lambda x,y:((x-x0)*e,(y-y0)*e)
    eu=(742,1330);alvo=(590,950);rt=rota(eu,alvo);eu=tuple(rt[0]);p=[T(*a) for a in rt]
    for w,c in((26,(70,20,96)),(17,RX)):d.line(p,fill=c,width=w,joint='curve')
    def nome(t,x,y,s,c=BR):d.text(T(x,y),t,font=F(s*K,'ExtraBold'),fill=c,anchor='mm',stroke_width=int(3*K),stroke_fill=(30,34,34))
    nome('CIDADE MANDRAKE',640,1165,34);nome('Centro',690,1235,19);nome('Quebrada',905,1285,19);nome('Morro',300,800,19);nome('COLÉGIO MDK',590,838,22);nome('Ponte da Baía',1270,1140,19);nome('Praia do Mandrake',690,1408+30,17,(220,238,246));pass
    I=[('N',500,1215,AM),('K',820,1390,AM),('D',520,1130,AM),('J',905,1165,AM),('M',645,1290,AM)]
    for t,x,y,c in I:icone(d,*T(x,y),t,c,15*K)
    for t,x,y,c in(('A',850,1255,VM),('$',760,1130,(96,176,108)),('P',870,1330,AZ),('R',610,1080,(96,176,108)),('C',470,1400,AZ)):icone(d,*T(x,y),t,c,13*K,'q',True)
    icone(d,*T(*alvo),'!',RX,18*K,'o',True)
    for (x,y),c in(((835,1100),VM),((905,1085),AZ)):
        X_,Y_=T(x,y);d.ellipse([X_-44,Y_-44,X_+44,Y_+44],fill=(*c,70));d.ellipse([X_-15*1.2,Y_-18,X_+18,Y_+18],fill=ESC);d.ellipse([X_-13,Y_-13,X_+13,Y_+13],fill=c)
    dx,dy=rt[6]-rt[0];g=math.atan2(dx,-dy);X_,Y_=T(*eu);d.pieslice([X_-150,Y_-150,X_+150,Y_+150],math.degrees(g)-90-32,math.degrees(g)-90+32,fill=(255,255,255,70));seta(d,X_,Y_,g,17*K)
    # molduras
    P=lambda b_,a=228,r=16:d.rounded_rectangle([v*K for v in b_],r*K,fill=(*ESC,a))
    tx=lambda x,y,t,s,n='Medium',c=BR,a='lm':d.text((x*K,y*K),t,font=F(s*K,n),fill=c,anchor=a)
    d.rectangle([0,0,W1*K,74*K],fill=(*ESC,236));tx(36,37,'MAPA',32,'ExtraBold',AM)
    for i,t in enumerate(['Missões','Turma','Poderes','Ajustes']):tx(190+i*150,37,t,22,'Medium',(150,152,150))
    d.rectangle([36*K,68*K,124*K,74*K],fill=AM);tx(1884,37,'17:42    R$ 2.350',24,'Bold',BR,'rm')
    P((1536,98,1896,600));tx(1562,130,'Missão atual',18,'Medium',(168,170,166));tx(1562,162,'Prova de recuperação',24,'Bold');tx(1562,196,'Volte ao colégio antes das 18 h',18,'Regular',(214,214,206));d.line([1562*K,226*K,1870*K,226*K],fill=(255,255,255,46),width=2)
    for i,(t,c,f,l,n) in enumerate([('!',RX,'o',True,'Objetivo e rota'),('N',AM,'o',False,'Missão de alguém da turma'),('A',VM,'q',True,'Loja de armas'),('$',(96,176,108),'q',True,'Lojas'),('P',AZ,'q',True,'Pintura de carro')]):
        y=258+i*46;icone(d,1580*K,y*K,t,c,13*K,f,l);tx(1612,y,n,19)
    y=258+5*46
    for a,c in((1572,VM),(1588,AZ)):d.ellipse([(a-8)*K,(y-8)*K,(a+8)*K,(y+8)*K],fill=c)
    tx(1612,y,'Polícia atrás de você',19);seta(d,1580*K,(y+46)*K,0,12*K);tx(1612,y+46,'Você',19)
    P((0,1026,1920,1080),236,0);tx(960,1053,'Roda do mouse  zoom      Arrastar  mover      Clique  marcar rota      M  voltar ao jogo',19,'Medium',BR,'mm')
    # radar girando com o jogador
    r=172;er=2.6*K;lado=int(r*2*K*1.5/er)+2;c=desenha(eu[0]-lado/2,eu[1]-lado/2,lado,lado,er);dc_=ImageDraw.Draw(c);q2=[((a[0]-eu[0]+lado/2)*er,(a[1]-eu[1]+lado/2)*er) for a in rt];dc_.line(q2,fill=(70,20,96),width=34,joint='curve');dc_.line(q2,fill=RX,width=23,joint='curve')
    c=c.rotate(math.degrees(g),Image.BICUBIC);m=c.width//2;c=c.crop((m-r*K,m-r*K,m+r*K,m+r*K));ms=Image.new('L',c.size,0);ImageDraw.Draw(ms).ellipse([0,0,c.width-1,c.height-1],fill=255)
    ox,oy=36,650;P((20,602,2*r+52,oy+2*r+14),228);tx(ox+r,625,'Radar ao dirigir: gira com você',17,'Medium',BR,'mm');d.ellipse([(ox-6)*K,(oy-6)*K,(ox+2*r+6)*K,(oy+2*r+6)*K],fill=(8,9,10));im.paste(c,(ox*K,oy*K),ms);d=ImageDraw.Draw(im,'RGBA')
    seta(d,(ox+r)*K,(oy+r)*K,0,15*K);a=-math.pi/2-g;nx,ny=(ox+r+math.cos(a)*(r-4))*K,(oy+r+math.sin(a)*(r-4))*K;d.ellipse([nx-28,ny-28,nx+28,ny+28],fill=ESC);d.text((nx,ny),'N',font=F(34,'ExtraBold'),fill=BR,anchor='mm')
    im.resize((W1,H1),Image.LANCZOS).save(S+'conceito/tela_mapa.png')
