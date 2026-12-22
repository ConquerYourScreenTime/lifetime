import numpy as np, json
from PIL import Image
from scipy.ndimage import distance_transform_edt as edt, gaussian_filter as gf, zoom, map_coordinates
R=np.random.default_rng(11)
def fbm(h,w,base,oct=5,gain=.55,sx=1,sy=1):
    a=np.zeros((h,w));k=1;t=0
    for o in range(oct):
        s=base/2**o
        if s<1:break
        gh,gw=int(h/(s*sy))+4,int(w/(s*sx))+4;g=R.standard_normal((gh,gw))
        yy=(np.arange(h)/(s*sy))[:,None]+1;xx=(np.arange(w)/(s*sx))[None,:]+1
        a+=k*map_coordinates(g,[np.broadcast_to(yy,(h,w)),np.broadcast_to(xx,(h,w))],order=3,mode='reflect');t+=k;k*=gain
    return a/t
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def nrm(h,s=1.):
    gy,gx=np.gradient(h);nx,ny=-gx*s,-gy*s;q=np.sqrt(nx*nx+ny*ny+1);return nx/q,ny/q
def save(n,rgb,a,nx,ny,h,metal,rough,ao):
    f=lambda *c:Image.fromarray((np.clip(np.stack(np.broadcast_arrays(*c),-1),0,1)*255+.5).astype('u1'))
    f(rgb[...,0],rgb[...,1],rgb[...,2],a).save(f'tex/{n}_a.png');f(nx*.5+.5,ny*.5+.5,h).save(f'tex/{n}_n.png');f(metal,rough,ao).save(f'tex/{n}_m.png')
def shadow(n,a,pad=.25,sig=.045):
    H,W=a.shape;P=int(max(H,W)*pad);b=np.pad(a,P);s=gf(b,max(H,W)*sig);im=Image.fromarray((s*255).astype('u1'));im=im.resize((im.width//4,im.height//4));z=np.zeros((im.height,im.width,4),'u1');z[...,3]=np.array(im);Image.fromarray(z).save(f'tex/{n}_s.png')
def ras(n):
    i=np.array(Image.open(f'tex/r_{n}.png')).astype(float)/255;return i[...,:3],i[...,3]
def facets(rgb,al,k=.95,amp=.55):  # each flat facet of the approved art becomes a real tilted plane
    lum=rgb@[.3,.59,.11];lo,hi=np.percentile(lum[al>.9],[4,97]);l=np.clip((lum-lo)/(hi-lo),0,1)
    key=np.round(rgb*24).astype(int);hsh=(key[...,0]*73+key[...,1]*151+key[...,2]*283)%97/97*6.283
    t=(l-.55)*amp*2;nx=-.72*t+.13*np.cos(hsh);ny=-.62*t+.13*np.sin(hsh);return gf(nx,1),gf(ny,1),l
# ---- shields
_,mo=ras('outer');_,mi=ras('inner');H,W=mo.shape
do=edt(mo>.5);di=edt(mi<.5);din=edt(mi>.5);w=do+di;u=np.where(w>0,do/np.maximum(w,1),0);rim=(mo>.5)&(mi<=.5)
prof=np.where(rim,ss(0,.26,u)*30+np.sin(np.pi*np.clip((u-.2)/.8,0,1))*16-26*ss(.8,1,u)-7*np.exp(-((u-.66)/.035)**2),0)
dent=fbm(H,W,60,2)*.8+fbm(H,W,9,2)*.05
yy,xx=np.mgrid[0:H,0:W]
def shield(name,em,field,rimc,rrough):
    rgb,al=ras(em);
    dome=-((xx-384)**2/9000+(yy-400)**2/14000);h=np.where(mi>.5,dome+6*np.exp(-din/10)*0+fbm(H,W,90,2)*.9,prof+dent)
    nx,ny=nrm(gf(h,1.6),.62)
    fx,fy,l=facets(rgb,al);dA=edt(al>.5);bev=np.clip(1-dA/9,0,1)*(al>.5);gy,gx=np.gradient(gf(al,3));g=np.hypot(gx,gy)+1e-6
    ex=np.where(al>.5,fx-gx/g*bev*.75,nx);ey=np.where(al>.5,fy-gy/g*bev*.75,ny);nx,ny=ex,ey
    grain=1+.05*fbm(H,W,5,2,sx=5)
    c=np.zeros((H,W,3));v=ss(560,60,np.hypot(xx-300,yy-260));f0,f1=np.array(field[0])/255,np.array(field[1])/255
    F=f1+(f0-f1)*v[...,None];F=F*(1+.05*fbm(H,W,90,3))[...,None]
    c[:]=np.array(rimc)/255*grain[...,None];c=np.where((mi>.5)[...,None],F,c)
    gold=em=='em_crown';E=rgb if gold else (rgb*.35+(rgb@[.3,.59,.11])[...,None]*.65)*np.array([.96,.98,1.0]);E=np.clip(E*(.86+.3*l)[...,None],0,1);c=c*(1-al[...,None])+E*al[...,None]
    metal=np.where(mi>.5,al*(.55 if gold else .12),1.);rough=np.where(mi>.5,np.where(al>.5,.30,.24),rrough+.05*fbm(H,W,30,3))
    oc=1-.62*np.clip(gf(np.roll(al,(9,5),(0,1)),13)*1.5,0,1)*(1-al);oc*=np.where(mi>.5,1-.62*np.exp(-din/20),1-.5*np.exp(-((u-.66)/.05)**2)*rim)
    save(name,c,mo,np.clip(nx,-.95,.95),np.clip(ny,-.95,.95),h*0+.5,metal,rough,oc)
shield('me','em_crown',[(104,10,28),(30,2,8)],(255,205,112),.27)
shield('opi','em_lion',[(34,78,168),(8,22,60)],(176,172,168),.34)
shield('opg','em_lion',[(34,78,168),(8,22,60)],(255,205,112),.27)
shadow('shield',mo)
# ---- struck gold crown seal
n=512;yy,xx=np.mgrid[0:n,0:n]-n/2+.5;r=np.hypot(xx,yy);a=np.arctan2(yy,xx);Ro=244
A=np.clip(Ro+1.6*np.cos(a*84)-r,0,1);cr=Image.open('tex/r_crown.png').resize((296,240),Image.LANCZOS);cv=Image.new('RGBA',(n,n));cv.paste(cr,(108,128));ci=np.array(cv)/255.;crgb,ca=ci[...,:3],ci[...,3]
h=ss(Ro,Ro-16,r)*18-14*ss(208,198,r)+7*np.exp(-((r-186)/4)**2)
bead=np.cos(a*52)*np.exp(-((r-203)/6)**2)*0;h+=bead+fbm(n,n,60,2)*.5
ba=np.round(a/(2*np.pi/60))*(2*np.pi/60);bd=np.hypot(xx-214*np.cos(ba),yy-214*np.sin(ba));h+=np.sqrt(np.clip(1-(bd/8.5)**2,0,1))*8
nx,ny=nrm(gf(h,1.1),.8);fx,fy,l=facets(crgb,ca,amp=.6);dA=edt(ca>.5);bev=np.clip(1-dA/8,0,1);gy,gx=np.gradient(gf(ca,2.5));g=np.hypot(gx,gy)+1e-6
nx=np.where(ca>.5,fx-gx/g*bev*.8,nx);ny=np.where(ca>.5,fy-gy/g*bev*.8,ny)
gold=np.array([1,.79,.40]);c=np.broadcast_to(gold,(n,n,3)).copy();c*=np.where(r<200,.34+.03*fbm(n,n,60,3),1)[...,None];c=c*(1-ca[...,None])+np.clip(gold*(1.02+.12*(l-.5))[...,None],0,1)*ca[...,None]
ao=1-.75*np.clip(gf(np.roll(ca,(6,4),(0,1)),9)*1.5,0,1)*(1-ca);ao*=1-.5*np.exp(-((r-200)/5)**2)
save('coin',c,A,nx,ny,h*0+.5,A*0+1,np.where(ca>.5,.2,np.where(r<200,.42,.24)),ao);shadow('coin',A)
# ---- wax + cracks
n=640;yy,xx=np.mgrid[0:n,0:n]-n/2+.5;r=np.hypot(xx,yy);a=np.arctan2(yy,xx);K=n/440
Rr=(188+10*np.sin(a*3+.6)+6*np.sin(a*5+2.1)+4*np.sin(a*8+.3)+2.5*np.sin(a*13))*K;e=np.clip((Rr-r)/(38*K),0,1)
h=np.sqrt(np.clip(1-(1-e)**2,0,1))*32;dish=ss(147*K,136*K,r);h-=dish*17;h+=5.5*np.exp(-((r-127*K)/(3*K))**2)+2.5*np.exp(-((r-119*K)/(1.6*K))**2)
cr=Image.open('tex/r_crown.png').resize((int(178*K),int(144*K)),Image.LANCZOS);cv=Image.new('RGBA',(n,n));cv.paste(cr,(n//2-cr.width//2,n//2-cr.height//2+2));ci=np.array(cv)/255.;ca=gf(ci[...,3],1.5);lum=ci[...,:3]@[.3,.59,.11]
h+=ca*13+gf(ci[...,3]*lum,2)*6;h+=fbm(n,n,70*K,5)*(3.2*(1-dish)+.9)*e;nx,ny=nrm(gf(h,1.5),.85/K*1.35)
wa=np.clip(Rr-r,0,1);c=np.array([.375,.016,.042])*(1+.10*fbm(n,n,90,4)-.22*gf(dish*(1-ca),3))[...,None]
ao=1-.35*np.exp(-((r-140*K)/(7*K))**2)-.25*np.clip(gf(ca,8)*1.4,0,1)*(1-ca);
WR=101.9;px=n/2/WR
ip=(22,-14);rs=np.random.default_rng(5);pts=[]
for rad,k in ((15,3),(46,7),(82,11)):
    for i in range(k):
        t=(i+rs.random()*.7)/k*6.283+rad;pts.append((ip[0]+np.cos(t)*rad*(.8+rs.random()*.4),ip[1]+np.sin(t)*rad*(.8+rs.random()*.4)))
def jag(p,q):
    f=p[0]+p[1]*1.37<q[0]+q[1]*1.37;s,e_=(p,q) if f else (q,p);L=np.hypot(e_[0]-s[0],e_[1]-s[1]);k=max(1,round(L/7));g=np.random.default_rng(abs(int(round(s[0]*31+s[1]*17+e_[0]*13+e_[1]*7)))+1);o=[]
    for i in range(k+1):
        t=i/k;j=(g.random()-.5)*5 if 0<i<k else 0;o.append((s[0]+(e_[0]-s[0])*t-(e_[1]-s[1])/L*j,s[1]+(e_[1]-s[1])*t+(e_[0]-s[0])/L*j))
    return o if f else o[::-1]
from PIL import ImageDraw
line=Image.new('L',(n*2,n*2));dr=ImageDraw.Draw(line);sh=[]
rad_at=lambda t:(188+10*np.sin(t*3+.6)+6*np.sin(t*5+2.1)+4*np.sin(t*8+.3)+2.5*np.sin(t*13))/440*2*WR*.995
circ=[(rad_at(t)*np.cos(t),rad_at(t)*np.sin(t)) for t in np.linspace(0,6.2832,97)[:-1]]
for q in pts:
    P=[(x,y,1) for x,y in circ]
    for o in pts:
        if o is q:continue
        m=((q[0]+o[0])/2,(q[1]+o[1])/2);d=(o[0]-q[0],o[1]-q[1]);s=lambda v:(v[0]-m[0])*d[0]+(v[1]-m[1])*d[1];N=[]
        for i in range(len(P)):  # third item: does the edge LEAVING this point lie on the rim
            p,b=P[i],P[(i+1)%len(P)];A_,B_=s(p),s(b)
            if A_<=0:N.append(p)
            if A_*B_<0:t=A_/(A_-B_);N.append((p[0]+(b[0]-p[0])*t,p[1]+(b[1]-p[1])*t,p[2] if A_>0 else 0))
        P=N
        if len(P)<3:break
    if len(P)<3:continue
    poly=[]
    for i,p in enumerate(P):
        b=P[(i+1)%len(P)];rp=lambda v:(round(v[0],2),round(v[1],2))
        if np.hypot(b[0]-p[0],b[1]-p[1])<.4:continue
        e_=[rp(p),rp(b)] if p[2] else jag(rp(p),rp(b))
        if not p[2]:dr.line([((x*px+n/2)*2,(y*px+n/2)*2) for x,y in e_],fill=255,width=3)
        poly+=e_[:-1]
    sh.append([[round(float(x),2),round(float(y),2)] for x,y in poly])
json.dump(sh,open('tex/shards.json','w'));print('shards',len(sh))
ln=np.array(line.resize((n,n),Image.LANCZOS))>70;cd=edt(~ln)/px   # world px from a crack
save('wax',c,wa,nx,ny,h*0+.5,wa*0,.30+.10*fbm(n,n,40,3),ao);shadow('wax',wa)
z=np.zeros((n,n,3));z[...,0]=np.clip(cd/20,0,1);Image.fromarray((z*255).astype('u1')).save('tex/crack.png')
# ---- parchment: body, flap
def parch(h_,w_,name,mask,extra,cre,tone=(.70,.60,.45)):
    b=fbm(h_,w_,260,6,.6);f=fbm(h_,w_,7,3);fib=fbm(h_,w_,3,2,sx=9)
    ed=edt(np.pad(mask>.5,1))[1:-1,1:-1];c=np.array(tone)*(1+.13*b+.05*f+.03*fib)[...,None];st=np.clip(fbm(h_,w_,150,4)-.45,0,1)*.45;c*=1-st[...,None]*np.array([.6,.8,1.1])
    burn=np.exp(-ed/26)*.42+np.exp(-ed/5)*.3;c*=1-burn[...,None]*np.array([.75,.9,1.05]);H_=b*7+f*1.5+fib*.6+extra+np.minimum(ed,7)*.8;nx,ny=nrm(gf(b*7,2)+gf(H_-b*7,1.3)*.55+extra*.6,.42);save(name,np.clip(c,0,1),mask,nx,ny,H_*0+.5,H_*0,H_*0+.78,cre)
sc=3;w_,h_=330*sc,226*sc;yy,xx=np.mgrid[0:h_,0:w_]
wob=lambda n_,s,a_:gf(R.standard_normal(n_),s)*np.sqrt(s)*a_
def deckle(h_,w_,m,a_=5,sides='tblr'):
    yy,xx=np.mgrid[0:h_,0:w_];z=np.full((h_,w_),1e3)
    for k,d in (('t',yy),('b',h_-1-yy),('l',xx),('r',w_-1-xx)):
        if k in sides:
            N=w_ if k in 'tb' else h_;e_=m+wob(N,14,a_)+wob(N,3,a_*.35);z=np.minimum(z,d-(e_[None,:] if k in 'tb' else e_[:,None]))
        else:z=np.minimum(z,d)
    return np.clip(z,0,1)
m=deckle(h_,w_,13);ledge=int(h_*.40)+wob(w_,20,5)+wob(w_,3,1.6);d=yy-ledge[None,:]  # the lower fold's top edge
ex=ss(-2,3,d)*16;ao=1-.55*np.exp(-np.clip(-d,0,None)/16)*(d<0);ao*=1-.25*np.exp(-((xx-w_*.5)/3)**2)
parch(h_,w_,'letter',m,ex-3*np.exp(-((xx-w_*.5)/5.)**2),ao);shadow('letter',m)
h2=132*sc;m=deckle(h2,w_,11,6,'blr');yy,xx=np.mgrid[0:h2,0:w_];parch(h2,w_,'flap',m,-3*np.exp(-((xx-w_*.5)/5.)**2)-10*np.exp(-yy/9.),1-.3*np.exp(-yy/7.),(.77,.665,.505));shadow('flap',m)
# ---- oxblood silk ribbon, and a swallowtail end
def rib(name,h_,w_,mask,fold):
    yy,xx=np.mgrid[0:h_,0:w_];v=yy/h_;weave=np.sin(xx*1.05)*.10+np.sin(yy*2.1)*.05;H_=np.sin(np.pi*np.clip(v,0,1))**.5*7+fold+weave;nx,ny=nrm(gf(H_,.8),.8)
    c=np.array([.34,.028,.05])*(1+.05*fbm(h_,w_,30,3))[...,None];hem=np.exp(-((v-.09)/.02)**2)+np.exp(-((v-.91)/.02)**2);c*=1-.45*hem[...,None]
    save(name,np.clip(c,0,1),mask,nx,ny,H_*0+.5,H_*0+.35,H_*0+.42,1-.3*hem)
h_,w_=96,560;rib('rib',h_,w_,np.ones((h_,w_)),fbm(h_,w_,130,2,sy=4)*9)
w2=330;yy,xx=np.mgrid[0:h_,0:w2];cut=w2-1-46*(1-np.abs(yy/h_*2-1))-xx;rib('tail',h_,w2,np.clip(cut,0,1),np.sin(xx/36.)*9*ss(0,120,xx)+fbm(h_,w2,90,2,sy=4)*6);shadow('tail',np.clip(cut,0,1),sig=.03)
# ---- walnut war table (2x)
h_,w_=1900,960;yy,xx=np.mgrid[0:h_,0:w_];c=np.zeros((h_,w_,3));H_=np.zeros((h_,w_));gap=np.zeros((h_,w_));x0=-60
while x0<w_:
    pw=int(R.integers(150,215));a_,b_=max(0,x0),min(w_,x0+pw)
    if b_>a_:
        ww=b_-a_;warp=fbm(h_,ww,320,3,sy=2.4)*46;X=np.arange(ww)[None,:]+warp+R.random()*900;ring=.5+.5*np.sin(X/8.5+3*fbm(h_,ww,120,3,sy=6));fine=fbm(h_,ww,3,2,sy=60);por=np.clip(fbm(h_,ww,2.4,1,sy=22)-1.0,0,1);t=np.clip(.42+.32*(ring-.5)+.14*fine+.16*fbm(h_,ww,200,3,sy=3),0,1)[...,None]
        base=np.array([.052,.026,.014])*(1-t)*.55+np.array([.120,.066,.040])*t;c[:,a_:b_]=base*(1-.55*por[...,None])*(.8+.4*R.random());H_[:,a_:b_]=fine*.9-por*3+ring*.8
        e_=np.minimum(np.arange(ww),ww-1-np.arange(ww))[None,:];H_[:,a_:b_]+=np.minimum(e_,9)*1.3;gap[:,a_:b_]=np.exp(-e_/2.2)
    x0+=pw
H_+=fbm(h_,w_,500,3)*6;nx,ny=nrm(gf(H_,.9),.42);c=np.clip(c,0,1)**(1/2.2)
save('table',c*(1-.85*gap[...,None]),np.ones((h_,w_)),nx,ny,H_*0+.5,H_*0,.40+.03*fbm(h_,w_,300,2)+.2*gap,1-.8*gap)
