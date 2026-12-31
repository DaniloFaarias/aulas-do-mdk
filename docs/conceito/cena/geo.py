"""Desenho da região nova: x leste, y sul, em metros. 2400 x 1800."""
import numpy as np,math,random
from scipy.ndimage import gaussian_filter,distance_transform_edt,map_coordinates
W,H=2400,1800;rng=np.random.default_rng(11);R=random.Random(5);q=2  # malha de 2 m
Y,X=np.mgrid[0:H:q,0:W:q].astype(float)
def ruido(s):n=gaussian_filter(rng.standard_normal(X.shape),s/q,mode='wrap');return n/n.std()
n1,n2,n3=ruido(90),ruido(38),ruido(14)
b=lambda cx,cy,rx,ry,a=0:np.exp(-((((X-cx)*math.cos(a)+(Y-cy)*math.sin(a))/rx)**2+((-(X-cx)*math.sin(a)+(Y-cy)*math.cos(a))/ry)**2)**1.6)
campo=np.maximum.reduce([b(640,1130,520,430,.15),b(1130,520,860,370,-.06),b(1900,1010,360,520,.1),b(1500,620,450,300)])-.95*np.exp(-(((X-1290-.25*(Y-1200))/250)**2+((Y-1430)/430)**2))-.5*np.exp(-((X-1560)/90)**2-((Y-130)/110)**2)-.45*np.exp(-((X-560)/110)**2-((Y-330)/90)**2)-.5*np.exp(-((X-2230)/110)**2-((Y-700)/80)**2)+.085*n1+.045*n2+.010*n3
borda=np.minimum.reduce([X,W-X,Y,H-Y]);campo-=np.clip(1-borda/90,0,1)*1.2
terra=campo>.36
dc=distance_transform_edt(terra)*q;dm=distance_transform_edt(~terra)*q
g=lambda cx,cy,sx,sy,a=0:np.exp(-(((X-cx)*math.cos(a)+(Y-cy)*math.sin(a))/sx)**2-((-(X-cx)*math.sin(a)+(Y-cy)*math.cos(a))/sy)**2)
alt=np.where(terra,2+np.clip(dc/55,0,1)*5,-np.clip(dm/12,0,1)*8)
serra=165*g(1330,360,330,150,.1)+120*g(860,300,240,120,-.2)+85*g(1720,430,210,130)+92*g(330,860,125,150,.4)+45*g(1210,700,190,110)+48*g(2075,850,95,190)
alt+=np.where(terra,np.clip(dc/140,0,1),0)*serra*(1+.16*n2+.07*n3)
# vale plano da cidade do interior e da represa
def plana(cx,cy,rx,ry,h):
    global alt
    m=np.clip(1.5-np.hypot((X-cx)/rx,(Y-cy)/ry)*1.0,0,1);m=m*m*(3-2*m);alt=np.where(terra,alt*(1-m)+h*m,alt)
plana(1040,545,190,115,34);plana(1500,560,120,70,44)
rep=(np.hypot((X-1500)/105,(Y-560)/52)+.12*n2)<1
alt=np.where(rep,41,alt)
def spl(ps,passo=6,fecha=False):
    ps=np.array(ps,float)
    if fecha:ps=np.vstack([ps[-1],ps,ps[0],ps[1]])
    else:ps=np.vstack([2*ps[0]-ps[1],ps,2*ps[-1]-ps[-2]])
    r=[]
    for i in range(1,len(ps)-2):
        a,b_,c,d=ps[i-1:i+3];n=max(2,int(np.hypot(*(c-b_))/passo))
        for t in np.arange(n)/n:r.append(.5*(2*b_+(c-a)*t+(2*a-5*b_+4*c-d)*t*t+(3*b_-a-3*c+d)*t**3))
    r.append(ps[-2]);return np.array(r)
_rio=spl([(1450,600),(1395,690),(1330,760),(1345,850),(1290,930),(1275,1010),(1290,1100)])
rodovia=spl([(760,1010),(905,1085),(1050,1130),(1250,1175),(1450,1165),(1640,1105),(1770,1030),(1830,900),(1800,760),(1720,650),(1610,650),(1500,655),(1390,610),(1280,560),(1150,590),(1040,600),(900,590),(790,650),(735,760),(700,890),(760,1010)])
serrana=spl([(1040,540),(1080,460),(1010,420),(1100,370),(1190,400),(1250,330),(1340,360),(1370,290),(1450,330),(1540,400),(1610,470),(1640,560),(1610,650)])
orla=spl([(330,1130),(285,1240),(330,1370),(440,1440),(560,1490),(700,1470),(820,1490),(905,1400),(960,1260),(905,1085)])
orla2=spl([(1770,1030),(1705,1130),(1735,1260),(1770,1390),(1890,1470),(2010,1440),(2060,1310),(2135,1180),(2095,1040),(1990,960),(1830,900)])
oeste=spl([(330,1130),(365,1040),(450,985),(560,985),(660,975),(760,1010)])
morrov=spl([(450,985),(400,930),(430,880),(350,850),(300,900),(270,840),(340,790),(420,760),(540,790),(640,840),(700,890)])
fazenda=spl([(900,590),(800,540),(690,520),(590,560),(540,650),(560,740),(540,790)])
trem=spl([(300,1200),(420,1170),(560,1150),(700,1120),(800,1060),(840,950),(850,820),(900,700),(990,650),(1100,655)])
rio=np.array([p for p in _rio if terra[int(p[1]/q),int(p[0]/q)] or p[1]<800])
def zalt(x,y):return map_coordinates(alt,[np.atleast_1d(y)/q,np.atleast_1d(x)/q],order=1,mode='nearest')
incl=np.hypot(*np.gradient(gaussian_filter(alt,3),q))
def pode(x,y,i=.42):
    a,b_=int(y/q),int(x/q)
    return 0<=a<alt.shape[0] and 0<=b_<alt.shape[1] and terra[a,b_] and dc[a,b_]>26 and incl[a,b_]<i and not rep[a,b_]
# malhas de ruas: cada bairro com seu ângulo, seu espaço e a sua ondulação
bairros=[dict(n='Centro',c=(670,1270),r=(200,165),a=.22,e=62,o=9,h=(16,46)),dict(n='Conjunto',c=(420,1255),r=(105,150),a=-.35,e=70,o=12,h=(9,20)),dict(n='Vila',c=(600,1060),r=(190,95),a=.05,e=54,o=14,h=(5,9)),dict(n='Baixada',c=(885,1235),r=(60,150),a=.1,e=58,o=12,h=(5,9)),
 dict(n='Interior',c=(1040,545),r=(185,105),a=.12,e=56,o=13,h=(4,8)),dict(n='Nova',c=(1905,1230),r=(150,190),a=-.18,e=74,o=8,h=(18,64)),dict(n='Porto',c=(1960,1040),r=(110,70),a=.1,e=84,o=3,h=(8,14))]
ruas=[];casas=[]  # casas: x,y,larg,prof,ang,alt,tipo
for B in bairros:
    ca,sa=math.cos(B['a']),math.sin(B['a']);f=R.random()*6;o=B['o']
    def mundo(u,v):
        u2=u+o*math.sin(v/71+f)+o*.6*math.sin(v/29+f*2);v2=v+o*math.sin(u/83+f*3);return B['c'][0]+u2*ca-v2*sa,B['c'][1]+u2*sa+v2*ca
    dentro=lambda u,v:(u/B['r'][0])**2+(v/B['r'][1])**2<1+.12*math.sin(math.atan2(v,u)*3+f)
    n=6;e=B['e']
    for k in range(-n,n+1):
        for eixo in(0,1):
            passo=e*(1 if eixo==0 else 1.35);l=[]
            for s in range(-300,301,6):
                u,v=(k*passo,s) if eixo==0 else (s,k*passo);x,y=mundo(u,v)
                if dentro(u,v) and pode(x,y):l.append((x,y))
                else:
                    if len(l)>8:ruas.append(np.array(l))
                    l=[]
            if len(l)>8:ruas.append(np.array(l))
    for i in range(-n,n):
        for j in range(-n,n):
            u0,v0=i*e+7,j*e*1.35+7;lu,lv=e-14,e*1.35-14;m=max(2,int(lv/(24 if B['h'][1]>30 else 15)))
            for a in range(2):
                for b_ in range(m):
                    u,v=u0+lu*(.25+.5*a),v0+lv*(b_+.5)/m;x,y=mundo(u,v)
                    if dentro(u,v) and pode(x,y) and R.random()<.93:
                        dd=math.hypot(u/B['r'][0],v/B['r'][1]);h=B['h'][0]+(B['h'][1]-B['h'][0])*max(0,1-dd)*R.uniform(.3,1.15);casas.append((x,y,lu*.42*R.uniform(.8,1),lv/m*.84*R.uniform(.8,1),B['a'],max(B['h'][0]*.7,h),B['n']))
principais=[rodovia,orla,orla2,oeste];secund=[serrana,morrov,fazenda]
todas=np.vstack(principais+secund+[trem])
def longe(x,y,d):return np.min(np.hypot(todas[:,0]-x,todas[:,1]-y))>d
casas=[c for c in casas if longe(c[0],c[1],15)]
for _ in range(900):  # morro: casinhas soltas na encosta
    x,y=R.gauss(345,75),R.gauss(880,75)
    if pode(x,y,1.2) and longe(x,y,9) and all(abs(x-c[0])+abs(y-c[1])>13 for c in casas[-260:]):casas.append((x,y,9,8,R.uniform(-.7,.7),R.uniform(4,7),'Morro'))
