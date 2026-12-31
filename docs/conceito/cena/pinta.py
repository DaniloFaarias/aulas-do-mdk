import sys;sys.path.append('/tmp/claude-0/s/199993119519/scratchpad/cena')
from geo import *
from PIL import Image,ImageDraw,ImageFont,ImageFilter
S='/tmp/claude-0/s/199993119519/scratchpad/'
def linha(d,p,w,c):
    d.line([tuple(a) for a in p],fill=c,width=int(w),joint='curve')
    for a in(p[0],p[-1]):d.ellipse([a[0]-w/2,a[1]-w/2,a[0]+w/2,a[1]+w/2],fill=c)
def terreno(modo):
    m=lambda a,b_,t:a+(b_-a)*t[...,None]
    c=lambda *x:np.array(x,float)
    if modo=='mapa':ver,mt,ar,rb,ma,mf=c(150,168,104),c(104,130,78),c(222,204,152),c(160,146,120),c(88,142,164),c(58,104,134)
    else:ver,mt,ar,rb,ma,mf=c(92,108,52),c(50,72,30),c(214,190,140),c(118,104,82),c(40,120,130),c(20,70,95)
    t=np.clip((serra*0+alt-8)/45,0,1);im=m(np.broadcast_to(ver,alt.shape+(3,)),mt,t);im=m(im,rb,np.clip((incl-.62)/.35,0,1)*.8);im=m(im,ar,np.clip((24-dc)/7,0,1)*(incl<.6))
    im*=(1+.05*n2+.035*n3)[...,None];mar=m(np.broadcast_to(ma,alt.shape+(3,)),mf,np.clip(dm/150,0,1));im=np.where((terra&~rep)[...,None],im,mar)
    if modo=='mapa':
        gy,gx=np.gradient(gaussian_filter(alt,2),q);s=np.clip(1-(gx*.9+gy*.9)*.55,.6,1.35);im=np.where((terra&~rep)[...,None],im*s[...,None],im)
    return Image.fromarray(np.clip(im,0,255).astype('uint8')).resize((W,H),Image.BICUBIC)
def urbano(im,modo):
    d=ImageDraw.Draw(im);P=modo=='mapa'
    linha(d,rio,15,(88,142,164) if P else (44,112,122))
    if P:
        for c in casas:pass
    for r in ruas:linha(d,r,11 if P else 9,(92,88,80) if P else (150,144,132))
    for r in secund:linha(d,r,12,(92,88,80) if P else (120,112,98))
    for r in principais:linha(d,r,19,(70,62,50) if P else (150,146,138))
    linha(d,trem,7,(60,56,52))
    for a in trem[::3]:pass
    for r in ruas:linha(d,r,7 if P else 6,(238,234,222) if P else (62,62,66))
    for r in secund:linha(d,r,8,(238,234,222) if P else (64,64,68))
    for r in principais:linha(d,r,13,(240,190,84) if P else (58,58,63))
    if P:
        linha(d,trem,3,(236,232,220));
        for i in range(0,len(trem)-3,6):linha(d,trem[i:i+4],4,(60,56,52))
        for x,y,w,p,a,h,t in casas:
            ca,sa=math.cos(a),math.sin(a);v=[(x+u*w/2*ca-k*p/2*sa,y+u*w/2*sa+k*p/2*ca) for u,k in((-1,-1),(1,-1),(1,1),(-1,1))]
            cor={'Centro':(196,150,118),'Nova':(150,156,176),'Porto':(140,140,140),'Morro':(206,122,86),'Interior':(200,140,104)}.get(t,(204,176,140));d.polygon([(a_+2.5,b_+3) for a_,b_ in v],fill=(80,84,66));d.polygon(v,fill=cor)
    return im
if __name__=='__main__':
    Image.Image.save(urbano(terreno('foto'),'foto'),S+'tex/regiao.png')
    im=urbano(terreno('mapa'),'mapa');F=lambda n,t:ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf'%n,t);d=ImageDraw.Draw(im,'RGBA')
    def rot(t,x,y,tam,cor=(255,250,235),neg='-Bold',cont=4):d.text((x,y),t,font=F(neg,tam),fill=cor,anchor='mm',stroke_width=cont,stroke_fill=(34,36,34),align='center')
    def ponto(t,x,y,cor,lado=1):
        d.ellipse([x-13,y-13,x+13,y+13],fill=(28,30,30));d.ellipse([x-9,y-9,x+9,y+9],fill=cor);d.text((x+20*lado,y),t,font=F('-Bold',24),fill=(255,250,235),anchor='lm' if lado>0 else 'rm',stroke_width=4,stroke_fill=(34,36,34))
    # fazenda, cemitério, campo
    for x,y,w,h,a in((600,640,80,54,.2),(690,600,70,50,-.1),(650,700,60,44,.3)):
        ca,sa=math.cos(a),math.sin(a);d.polygon([(x+u*w/2*ca-k*h/2*sa,y+u*w/2*sa+k*h/2*ca) for u,k in((-1,-1),(1,-1),(1,1),(-1,1))],fill=(196,172,92,255),outline=(120,104,60,255))
    rot('CIDADE MANDRAKE',640,1655,50);rot('VILA DA CEBOLA',1000,700,40);rot('CIDADE NOVA',1890,1620,50);rot('SERRA',1640,330,38,(236,240,220))
    am,ve,az,ro,cz=(240,190,84),(214,84,62),(90,160,210),(170,110,200),(220,220,215)
    ponto('Colégio MDK',610,1020,am);ponto('Centro',670,1290,am);ponto('Conjunto MDK',420,1235,am,-1);ponto('Morro',345,880,am,-1);ponto('Praia',690,1555,az);ponto('Fliperama',835,1190,am);ponto('Praça do Palanque',700,1130,am)
    ponto('Estação velha',905,665,ro,-1);ponto('Hospital Velho',1190,400,ro);ponto('Cemitério',860,440,ro,-1);ponto('Represa',1500,560,az);ponto('Fazenda',650,655,cz,-1);ponto('Mirante',1370,290,cz)
    ponto('Porto',2000,1040,cz);ponto('Orla',1890,1490,az);ponto('Atacadão Cósmico',1880,1200,am);ponto('Ponte',1330,1176,cz);ponto('Mapa de hoje',0,0,cz) if 0 else None
    # tamanho do mapa de hoje, na mesma escala
    x0,y0=1130,1330;d.rectangle([x0,y0,x0+504,y0+420],outline=(255,250,235,255),width=5,fill=(255,250,235,38))
    for i in range(1,6):d.line([x0+84*i,y0,x0+84*i,y0+420],fill=(255,250,235,90),width=3)
    for i in range(1,5):d.line([x0,y0+84*i,x0+504,y0+84*i],fill=(255,250,235,90),width=3)
    rot('O mapa de hoje,\nna mesma escala',x0+252,y0+210,30)
    # legenda
    d.rounded_rectangle([40,40,600,330],18,fill=(28,30,32,225));d.text((66,62),'AULAS DO MDK: região nova',font=F('-Bold',29),fill=(240,190,84))
    for i,(c,t) in enumerate([(am,'lugar que já existe, refeito'),(ro,'lugar da história de terror'),(az,'água e lazer'),(cz,'lugar novo')]):d.ellipse([68,118+i*36,90,140+i*36],fill=c);d.text((106,129+i*36),t,font=F('',24),fill=(240,238,230),anchor='lm')
    d.line([68,275,118,275],fill=(240,190,84),width=11);d.text((134,275),'avenida e rodovia',font=F('',24),fill=(240,238,230),anchor='lm');d.line([395,275,445,275],fill=(236,232,220),width=5);d.text((460,275),'trem',font=F('',24),fill=(240,238,230),anchor='lm')
    d.line([68,310,268,310],fill=(255,250,235),width=4);d.text((282,308),'200 m',font=F('',21),fill=(240,238,230),anchor='lm')
    im.convert('RGB').save(S+'conceito/mapa.png');print(len(ruas),len(casas),terra.mean())
