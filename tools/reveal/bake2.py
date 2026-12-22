src=open('bake.py').read();exec(src[:src.index('# ---- shields')])
import sys
from PIL import ImageDraw
R=np.random.default_rng(23)
which=sys.argv[1]
if which=='stone':
    S=2;h_,w_=1900,960;SS=2
    im=Image.new('L',(w_*SS,h_*SS));d=ImageDraw.Draw(im)
    P=lambda x,y:((x+39)*S*SS,(y+38)*S*SS)
    def smooth(pts,n=24):
        p=np.array([pts[0]]+pts+[pts[-1]],float);o=[]
        for i in range(1,len(p)-2):
            for t in np.linspace(0,1,n,endpoint=False):o.append(.5*((2*p[i])+(-p[i-1]+p[i+1])*t+(2*p[i-1]-5*p[i]+4*p[i+1]-p[i+2])*t*t+(-p[i-1]+3*p[i]-3*p[i+1]+p[i+2])*t**3))
        o=np.array(o);k=np.zeros((2,len(o)));
        for a,s in ((1.6,5),(.7,2)):k+=np.stack([gf(R.standard_normal(len(o)),s)*np.sqrt(s)*a for _ in range(2)])
        return o+k.T
    def line(p,w):d.line([P(*q) for q in p],fill=255,width=max(1,int(w*S*SS)),joint='curve')
    # the border between the two lands: a heavy dash-dot line
    b=smooth([(190,-40),(206,40),(192,110),(208,180),(196,250),(207,330),(193,420),(210,500),(198,590),(212,680),(194,770),(204,850),(198,920)],60)
    sd=np.r_[0,np.cumsum(np.hypot(*np.diff(b,axis=0).T))];i=0
    while i<sd[-1]:
        m=(sd>=i)&(sd<i+13)
        if m.sum()>1:line(b[m],1.5)
        c=np.interp(i+19,sd,b[:,0]),np.interp(i+19,sd,b[:,1]);x,y=P(*c);r=1.15*S*SS;d.ellipse((x-r,y-r,x+r,y+r),fill=255);i+=25
    # coasts at both edges, each with two echo lines
    for pts,sg in (([(22,-40),(34,60),(14,140),(30,215),(8,300),(24,400),(10,500),(34,590),(16,690),(30,790),(12,920)],-1),([(384,-40),(370,50),(390,150),(372,240),(394,320),(376,430),(392,520),(368,610),(388,720),(372,820),(390,920)],1)):
        c=smooth(pts,50);line(c,1.1);line(c+[sg*6,0],.55);line(c+[sg*12,0],.4)
    # rivers, forking down from the ranges
    for pts,w in (([(100,300),(112,335),(92,380),(104,440),(78,500),(60,560),(34,592)],.9),([(140,420),(122,436),(104,440)],.6),([(304,300),(292,345),(312,395),(300,450),(326,500),(344,560),(370,606)],.9),([(262,404),(284,428),(303,436)],.6),([(120,690),(96,720),(84,760),(30,790)],.7),([(286,690),(310,726),(330,770),(373,816)],.7),([(120,108),(90,122),(66,118),(17,138)],.7),([(284,104),(318,128),(350,124),(389,146)],.7)):line(smooth(pts,30),w)
    def peak(x,y,s):  # engraved like an old campaign map: ridge line, then hatching on the shadow side
        l=[(x-s*.95,y),(x-s*.45,y-s*.62),(x-s*.30,y-s*.55),(x,y-s*1.12)];r=[(x,y-s*1.12),(x+s*.28,y-s*.62),(x+s*.42,y-s*.66),(x+s*.95,y)];line(l,.8);line(r,1.0)
        for k in range(1,6):
            u=k/6;ax=x+s*.95*u*.96;ay=y-s*1.12*(1-u);line([(ax,ay+s*.04),(ax-s*.20*(1-u*.4),ay+s*.40*(1-u*.35))],.45)
        line([(x-s*.02,y-s*1.0),(x-s*.1,y-s*.62),(x+s*.03,y-s*.38)],.45)
    for x,y,s in ((66,284,17),(94,292,21),(122,286,15),(50,298,12),(108,304,13),(284,288,16),(310,292,21),(338,284,17),(356,298,12),(296,304,13),(92,668,18),(120,676,14),(70,680,13),(284,676,15),(312,668,19),(336,680,13),(58,112,12),(40,117,9),(340,110,12),(358,116,9)):peak(x,y,s)
    def keep(x,y,s):
        line([(x-s,y),(x-s,y-s*1.3)],.8);line([(x+s,y),(x+s,y-s*1.3)],.8);line([(x-s*1.1,y),(x+s*1.1,y)],.8);t=[(x-s,y-s*1.3)]
        for k in range(3):a=x-s+k*s*.8;t+=[(a,y-s*1.65),(a+s*.4,y-s*1.65),(a+s*.4,y-s*1.3),(a+s*.8,y-s*1.3)]
        line(t[:-1],.8);line([(x-s*.25,y),(x-s*.25,y-s*.5),(x,y-s*.72),(x+s*.25,y-s*.5),(x+s*.25,y)],.7)
    keep(62,186,7);keep(342,190,7)
    m=np.array(im.resize((w_,h_),Image.LANCZOS))/255.
    Image.fromarray((m*255).astype('u1')).save('tex/maplines.png')
    wear=np.clip(.80+.55*fbm(h_,w_,170,4),.18,1);wear2=np.clip(1.15+.8*fbm(h_,w_,14,3),.25,1);g=np.clip(m*1.25,0,1)*wear*wear2
    Y=(np.arange(h_)/2-38)[:,None];Xp=(np.arange(w_)/2-39)[None,:];mid=np.exp(-((Xp-201)/130)**8);calm=1-mid*(np.exp(-((Y-84)/22)**4)+np.exp(-((Y-184)/24)**4)*np.exp(-((Xp-201)/26)**4));calm*=1-.72*ss(590,640,Y)*mid;calm*=1-.25*ss(330,560,Y);g*=calm;m=m*np.clip(calm,.0,1)
    cleft=fbm(h_,w_,240,6,.52,sy=.7);led=np.abs(((cleft*2.6)%1)-.5)*2;led=ss(.80,1,led);fine=fbm(h_,w_,6,3);H_=gf(cleft,16)*13+gf(led,1.5)*1.1+fine*.22+fbm(h_,w_,2.2,1)*.10-gf(m,.8)*4.4
    veins=np.exp(-np.abs(fbm(h_,w_,300,4,.6))/.012)*.25
    base=np.array([.024,.026,.031])*(1+.30*fbm(h_,w_,160,5)+.10*fine+.16*fbm(h_,w_,2.4,1)+veins)[...,None]*(1-.35*gf(m,3))[...,None];base=np.clip(base,0,1)**(1/2.2)
    gold=np.array([.80,.58,.27]);c=base*(1-g[...,None])+gold*g[...,None]*(.92+.16*wear2[...,None])
    nx,ny=nrm(gf(H_,.9),.50);save('stone',c,np.ones((h_,w_)),nx,ny,H_*0+.5,g*.96,np.where(g>.3,.40,.56+.05*fbm(h_,w_,160,3)),1-.5*gf(m,1.6)*(1-g))
if which=='disp':  # battlefield dispatch: heavy sheet folded in thirds
    src2=src[src.index('# ---- parchment'):src.index("sc=3;w_,h_")];sc=3
    exec(src2);wob=lambda n_,s,a_:gf(R.standard_normal(n_),s)*np.sqrt(s)*a_
    def sheet(name,hh,top,bot,tone,crease,flapd):
        h_,w_=hh*sc,326*sc;yy,xx=np.mgrid[0:h_,0:w_].astype(float)
        z=np.full((h_,w_),1e3)
        for dd,t in ((yy,top),(h_-1-yy,bot)):
            e=(5+wob(w_,60,.8)+(wob(w_,14,4)+wob(w_,3,1.8)+4 if t=='torn' else 0));z=np.minimum(z,dd-e[None,:])
        for dd in (xx,w_-1-xx):z=np.minimum(z,dd-(6+wob(h_,50,1.2)+wob(h_,5,1.2))[:,None])
        m=np.clip(z,0,1);ex=np.zeros((h_,w_));ao=np.ones((h_,w_))
        for dd,t in ((yy,top),(h_-1-yy,bot)):
            if t=='fold':ex+=26*np.sqrt(np.clip(1-(1-np.clip((dd-4)/34,0,1))**2,0,1))
            else:ex+=np.minimum(dd,12)*.8
        for cx in (.335,.668):  # hard vertical creases from being carried
            q=(xx-w_*cx-wob(h_,30,1.0)[:,None]);ex-=9*np.exp(-np.abs(q)/7);ao*=1-.42*np.exp(-(q/3.2)**2)
        for cy in crease:q=(yy-h_*cy-wob(w_,40,1.0)[None,:]);ex-=9*np.exp(-np.abs(q)/7);ao*=1-.42*np.exp(-(q/3.2)**2)
        ex+=np.abs(fbm(h_,w_,130,3))*-9+fbm(h_,w_,60,2)*3.2
        if flapd:ao*=1-.6*np.exp(-np.clip(yy-flapd*sc,0,None)/15)*(yy>flapd*sc)
        parch(h_,w_,name,m,ex,ao,tone);shadow(name,m)
    sheet('disp',236,'fold','fold',(.62,.55,.445),(),0)
    sheet('dispf',140,'fold','torn',(.69,.62,.505),(),0)
if which=='folio':
    sc=3
    def leather(name,h_,w_,mask,inset,flapline=None):
        yy,xx=np.mgrid[0:h_,0:w_].astype(float);q=R.random((int(h_*w_/62),2))*[h_,w_]
        from scipy.spatial import cKDTree
        dd,_=cKDTree(q).query(np.stack([yy.ravel(),xx.ravel()],1),k=2);cell=(dd[:,1]-dd[:,0]).reshape(h_,w_);peb=np.clip(cell/4.2,0,1)**.6
        ed=edt(np.pad(mask>.5,1))[1:-1,1:-1];H_=peb*2.0+fbm(h_,w_,160,3)*9+12*np.sqrt(np.clip(1-(1-np.clip(ed/26,0,1))**2,0,1))
        tool=np.exp(-((ed-inset)/2.1)**2)+.8*np.exp(-((ed-inset-9)/1.2)**2);H_-=tool*4;wear=np.clip(.75+.5*fbm(h_,w_,60,4),.12,1)
        per=np.arctan2(yy-h_/2,xx-w_/2);sv=np.where(np.abs(xx-w_/2)/w_>np.abs(yy-h_/2)/h_,yy,xx);st=np.exp(-((ed-14)/2.6)**2)*(np.sin(sv*.42)>-.25);H_+=st*3.2-np.exp(-((ed-14)/6)**2)*2.2
        c=np.array([.052,.038,.031])*(1+.25*fbm(h_,w_,220,4)+.30*np.exp(-ed/9)-.35*(1-peb))[...,None];c=c**(1/2.2) if 0 else np.clip(c,0,1)**(1/2.2)
        c=c*(1-st[...,None]*.8)+np.array([.46,.37,.26])*st[...,None]*.8;g=np.clip(tool,0,1)*wear;c=c*(1-g[...,None])+np.array([.83,.62,.30])*g[...,None]
        nx,ny=nrm(gf(H_,.9),.55);return c,nx,ny,g,np.where(g>.3,.36,.40-.0*peb),1-.35*(1-peb),mask
    def rr(h_,w_,r,cut=0):
        i=Image.new('L',(w_*2,h_*2));d=ImageDraw.Draw(i);d.rounded_rectangle((8,8,w_*2-9,h_*2-9),r*2,fill=255);return np.array(i.resize((w_,h_),Image.LANCZOS))/255.
    h_,w_=224*sc,322*sc;m=rr(h_,w_,20);c,nx,ny,g,ro,ao,_=leather('folio',h_,w_,m,34);
    yy,xx=np.mgrid[0:h_,0:w_].astype(float);cx=np.minimum(xx,w_-1-xx);cy=np.minimum(yy,h_-1-yy);k=ss(118,115,cx+cy)*m;ed=edt(np.pad(m>.5,1))[1:-1,1:-1];q=np.minimum(ed,(116-cx-cy)/1.414);hb=np.sqrt(np.clip(1-(1-np.clip(q/12,0,1))**2,0,1))*9
    for ax in (30,):hb+=np.sqrt(np.clip(1-(np.hypot(cx-ax,cy-ax)/9)**2,0,1))*9
    bx,by=nrm(gf(hb+fbm(h_,w_,30,3)*.7,1.2),.8);nx=nx*(1-k)+bx*k;ny=ny*(1-k)+by*k;c=c*(1-k[...,None])+np.array([.70,.55,.33])*k[...,None]*(1+.10*fbm(h_,w_,40,4))[...,None];g=np.maximum(g*(1-k),k);ro=np.where(k>.5,.33,ro);ao=ao*(1-.6*np.exp(-np.clip(cx+cy-116,0,None)/9)*(k<.5)*(m>.5))
    save('folio',np.clip(c,0,1),m,nx,ny,m*0+.5,g,ro,ao);shadow('folio',m)
    fh=140*sc;i=Image.new('L',(w_*2,fh*2));d=ImageDraw.Draw(i);W2,H2=w_*2,fh*2;d.polygon([(10,0),(W2-10,0),(W2-10,H2*.34),(W2*.66,H2*.93),(W2*.61,H2-10),(W2*.39,H2-10),(W2*.34,H2*.93),(10,H2*.34)],fill=255);from PIL import ImageFilter
    m=np.array(i.resize((w_,fh),Image.LANCZOS))/255.;m=np.clip((gf(m,7)-.5)*7+.5,0,1);m[:26]=np.maximum(m[:26],np.array(i.resize((w_,fh)))[:26]/255.);c,nx,ny,g,ro,ao,_=leather('foliof',fh,w_,m,30)
    save('foliof',np.clip(c,0,1),m,nx,ny,m*0+.5,g,ro,ao);shadow('foliof',m)
if which=='sheet':  # the open battle report: 326 x 576, creases where it was folded, ink frame like the invite card
    src2=src[src.index('# ---- parchment'):src.index("sc=3;w_,h_")];sc=3;exec(src2.replace("-.45,0,1)*.45","-.45,0,1)*.13"));wob=lambda n_,s,a_:gf(R.standard_normal(n_),s)*np.sqrt(s)*a_
    h_,w_=576*sc,326*sc;yy,xx=np.mgrid[0:h_,0:w_].astype(float)
    z=np.minimum(yy-(12+wob(w_,14,4)+wob(w_,3,1.8))[None,:],h_-1-yy-(12+wob(w_,14,4)+wob(w_,3,1.8))[None,:])
    for dd in (xx,w_-1-xx):z=np.minimum(z,dd-(6+wob(h_,50,1.2)+wob(h_,5,1.2))[:,None])
    m=np.clip(z,0,1);ex=np.zeros((h_,w_));ao=np.ones((h_,w_))
    for q in [xx-w_*c-wob(h_,30,1.)[:,None] for c in (.335,.668)]+[yy-c*sc-wob(w_,30,1.)[None,:] for c in (140,376)]:ex-=7*np.exp(-np.abs(q)/6);ao*=1-.30*np.exp(-(q/3.)**2)
    ex+=fbm(h_,w_,130,3)*4;parch(h_,w_,'sheet',m,ex,ao,(.735,.67,.555));shadow('sheet',m)
    a=np.array(Image.open('tex/sheet_a.png')).astype(float)/255;im=Image.new('L',(w_*2,h_*2));d=ImageDraw.Draw(im)
    for i,w in ((15,2.2),(19.5,.8)):
        k=i*sc*2;d.rectangle((k,k+8,w_*2-k,h_*2-k-8),outline=255,width=int(w*sc))
    from PIL import ImageFont
    Z=sc*2;PF=lambda s:ImageFont.truetype('/tmp/rel/friends/fonts/PlayfairDisplay-Bold.ttf',int(s*Z));Q=lambda X,Y:(((X-201)/1.04+163)*Z,((Y-99.7)/1.04)*Z)
    ik=Image.new('L',(w_*2,h_*2));e=ImageDraw.Draw(ik)
    def T(t,X,Y,s,tr=0,v=255):
        f=PF(s);ws=[e.textlength(c,font=f) for c in t];tot=sum(ws)+tr*Z*(len(t)-1);x,y=Q(X,Y);x-=tot/2
        for c,w in zip(t,ws):e.text((x,y),c,font=f,fill=v,anchor='lm');x+=w+tr*Z
    def ln(p,w,v=255):e.line([Q(*q) for q in p],fill=v,width=max(1,int(w*Z)),joint='curve')
    T("WEDNESDAY'S BATTLE",201,143,14.5,2.4)
    for sg in (-1,1):ln([(201+sg*8,163),(201+sg*92,163)],.7,200)
    x,y=Q(201,163);e.polygon([(x,y-3.2*Z),(x+3.2*Z,y),(x,y+3.2*Z),(x-3.2*Z,y)],fill=230)
    T('You',123,426,17.5);T('Katie',279,426,17.5);ln([(201,416),(201,484)],.7,190)
    def sword(an,cx,cy,Lb):  # engraved crossed swords: outline, fuller, hatching on the shadow side
        c,s_=np.cos(an),np.sin(an);U=lambda a,b_:(lambda a:(cx+a*c-b_*s_,cy+a*s_+b_*c))(a-20 if a<=-34 else a)
        ln([U(-34,-4.6),U(Lb-15,-4.2),U(Lb,0),U(Lb-15,4.2),U(-34,4.6)],.95);ln([U(-34,0),U(Lb-15,0)],.5)
        for k in np.arange(-32,Lb-14,3.1):ln([U(k,.5),U(k+2.6,4.2)],.42)
        g=[U(-34,-19),U(-38,-21),U(-41,-17),U(-39,0),U(-41,17),U(-38,21),U(-34,19),U(-34,-19)];e.polygon([Q(*q) for q in g],fill=0);ln(g,.95)
        ln([U(-40,-3.4),U(-64,-3)],.9);ln([U(-40,3.4),U(-64,3)],.9)
        for k in range(-62,-40,4):ln([U(k,-3),U(k+3,3)],.6)
        x,y=Q(*U(-69,0));r=5.2*Z;e.ellipse((x-r,y-r,x+r,y+r),outline=255,width=int(.95*Z))
    sword(-np.pi/2-.80,201,268,128);sword(-np.pi/2+.80,201,268,128)
    def pk(x,y,s,v):
        ln([(x-s*.95,y),(x-s*.45,y-s*.62),(x-s*.30,y-s*.55),(x,y-s*1.12),(x+s*.28,y-s*.62),(x+s*.42,y-s*.66),(x+s*.95,y)],.8,v)
        for k in range(1,7):u=k/7;ax=x+s*.92*u;ay=y-s*1.12*(1-u);ln([(ax,ay+s*.04),(ax-s*.22*(1-u*.4),ay+s*.42*(1-u*.35))],.45,v)
    for x,y,s in ((64,664,17),(90,667,25),(120,666,19),(146,668,12),(256,668,12),(282,666,19),(312,667,25),(338,664,17)):pk(x,y,s,185)
    def kp(x,y,s,v):
        ln([(x-s,y),(x-s,y-s*1.7),(x-s*.6,y-s*1.7),(x-s*.6,y-s*1.35),(x-s*.2,y-s*1.35),(x-s*.2,y-s*1.7),(x+s*.2,y-s*1.7),(x+s*.2,y-s*1.35),(x+s*.6,y-s*1.35),(x+s*.6,y-s*1.7),(x+s,y-s*1.7),(x+s,y)],.8,v);ln([(x-s*.3,y),(x-s*.3,y-s*.5),(x,y-s*.75),(x+s*.3,y-s*.5),(x+s*.3,y)],.7,v)
    kp(201,668,13,200);ln([(56,668),(346,668)],.6,170)
    tk=(np.array(ik.resize((w_,h_),Image.LANCZOS))/255.)**.62*np.clip(1.0+.20*fbm(h_,w_,26,4),.55,1)
    a[...,:3]=a[...,:3]*(1-tk[...,None]*.96)+np.array([.10,.045,.02])*tk[...,None]*.96
    ink=np.array(im.resize((w_,h_),Image.LANCZOS))/255.*np.clip(.62+.5*fbm(h_,w_,40,4),.1,.9);a[...,:3]=a[...,:3]*(1-ink[...,None]*.85)+np.array([.36,.20,.09])*ink[...,None]*.85
    Image.fromarray((np.clip(a,0,1)*255).astype('u1')).save('tex/sheet_a.png')

if which=='sheetm':  # the open battle report: 326 x 576, creases where it was folded, ink frame like the invite card
    src2=src[src.index('# ---- parchment'):src.index("sc=3;w_,h_")];sc=3;exec(src2.replace("-.45,0,1)*.45","-.45,0,1)*.13"));wob=lambda n_,s,a_:gf(R.standard_normal(n_),s)*np.sqrt(s)*a_
    h_,w_=576*sc,326*sc;yy,xx=np.mgrid[0:h_,0:w_].astype(float)
    z=np.minimum(yy-(12+wob(w_,14,4)+wob(w_,3,1.8))[None,:],h_-1-yy-(12+wob(w_,14,4)+wob(w_,3,1.8))[None,:])
    for dd in (xx,w_-1-xx):z=np.minimum(z,dd-(6+wob(h_,50,1.2)+wob(h_,5,1.2))[:,None])
    m=np.clip(z,0,1);ex=np.zeros((h_,w_));ao=np.ones((h_,w_))
    for q in [xx-w_*c-wob(h_,30,1.)[:,None] for c in (.335,.668)]+[yy-c*sc-wob(w_,30,1.)[None,:] for c in (140,376)]:ex-=7*np.exp(-np.abs(q)/6);ao*=1-.30*np.exp(-(q/3.)**2)
    ex+=fbm(h_,w_,130,3)*4;parch(h_,w_,'sheetm',m,ex,ao,(.735,.67,.555));shadow('sheetm',m)
    a=np.array(Image.open('tex/sheetm_a.png')).astype(float)/255;im=Image.new('L',(w_*2,h_*2));d=ImageDraw.Draw(im)
    for i,w in ((15,2.2),(19.5,.8)):
        k=i*sc*2;d.rectangle((k,k+8,w_*2-k,h_*2-k-8),outline=255,width=int(w*sc))
    from PIL import ImageFont
    Z=sc*2;PF=lambda s:ImageFont.truetype('/tmp/rel/friends/fonts/PlayfairDisplay-Bold.ttf',int(s*Z));Q=lambda X,Y:(((X-201)/1.04+163)*Z,((Y-99.7)/1.04)*Z)
    ik=Image.new('L',(w_*2,h_*2));e=ImageDraw.Draw(ik)
    def T(t,X,Y,s,tr=0,v=255):
        f=PF(s);ws=[e.textlength(c,font=f) for c in t];tot=sum(ws)+tr*Z*(len(t)-1);x,y=Q(X,Y);x-=tot/2
        for c,w in zip(t,ws):e.text((x,y),c,font=f,fill=v,anchor='lm');x+=w+tr*Z
    def ln(p,w,v=255):e.line([Q(*q) for q in p],fill=v,width=max(1,int(w*Z)),joint='curve')
    T("WEDNESDAY'S BATTLE",201,143,14.5,2.4)
    for sg in (-1,1):ln([(201+sg*8,163),(201+sg*92,163)],.7,200)
    x,y=Q(201,163);e.polygon([(x,y-3.2*Z),(x+3.2*Z,y),(x,y+3.2*Z),(x-3.2*Z,y)],fill=230)
    T('You',109,424,17);T('Katie',293,424,17)
    def sword(an,cx,cy,Lb):  # engraved crossed swords: outline, fuller, hatching on the shadow side
        c,s_=np.cos(an),np.sin(an);U=lambda a,b_:(lambda a:(cx+a*c-b_*s_,cy+a*s_+b_*c))(a-20 if a<=-34 else a)
        ln([U(-34,-4.6),U(Lb-15,-4.2),U(Lb,0),U(Lb-15,4.2),U(-34,4.6)],.95);ln([U(-34,0),U(Lb-15,0)],.5)
        for k in np.arange(-32,Lb-14,3.1):ln([U(k,.5),U(k+2.6,4.2)],.42)
        g=[U(-34,-19),U(-38,-21),U(-41,-17),U(-39,0),U(-41,17),U(-38,21),U(-34,19),U(-34,-19)];e.polygon([Q(*q) for q in g],fill=0);ln(g,.95)
        ln([U(-40,-3.4),U(-64,-3)],.9);ln([U(-40,3.4),U(-64,3)],.9)
        for k in range(-62,-40,4):ln([U(k,-3),U(k+3,3)],.6)
        x,y=Q(*U(-69,0));r=5.2*Z;e.ellipse((x-r,y-r,x+r,y+r),outline=255,width=int(.95*Z))
    sword(-np.pi/2-.80,201,330,118);sword(-np.pi/2+.80,201,330,118)
    ml=Image.open('tex/maplines.png');f=1.04;w1=int(326*f*2);h1=int(576*f*2);x0=(201-163*f+39)*2;y0=(99.7+38)*2
    ml=ml.crop((int(x0),int(y0),int(x0)+w1,int(y0)+h1)).resize((w_*2,h_*2),Image.LANCZOS);ma=np.array(ml).astype(float);yy2=np.linspace(99.7,99.7+576*f,h_*2)[:,None];ma*=1-np.exp(-((yy2-150)/24)**4)*.9
    e0=np.array(ik).astype(float);ik=Image.fromarray(np.clip(np.maximum(e0,ma*.95),0,255).astype('u1'))
    tk=(np.array(ik.resize((w_,h_),Image.LANCZOS))/255.)**.62*np.clip(1.0+.20*fbm(h_,w_,26,4),.55,1)
    a[...,:3]=a[...,:3]*(1-tk[...,None]*.96)+np.array([.10,.045,.02])*tk[...,None]*.96
    ink=np.array(im.resize((w_,h_),Image.LANCZOS))/255.*np.clip(.62+.5*fbm(h_,w_,40,4),.1,.9);a[...,:3]=a[...,:3]*(1-ink[...,None]*.85)+np.array([.36,.20,.09])*ink[...,None]*.85
    # both crests as pen-and-ink engravings, exactly where the metal shields will be
    for nm,X in (('me',109),('opi',293)):
        S=np.array(Image.open(f'tex/{nm}_a.png').resize((int(128*.90*1.032/1.04*sc),int(144*.90*1.032/1.04*sc)),Image.LANCZOS)).astype(float)/255;H1,W1=S.shape[:2];L_=S[...,:3]@[.3,.59,.11];A_=S[...,3]
        gy,gx=np.gradient(gf(L_,.7));ed=np.clip(np.hypot(gx,gy)*9,0,1);yy1,xx1=np.mgrid[0:H1,0:W1];hat=(np.sin((xx1+yy1)*1.35)*.5+.5>.45+L_*1.0)*.8;edge=np.clip(np.hypot(*np.gradient(gf(A_,.8)))*4,0,1)
        k_=np.clip(np.maximum(np.maximum(ed,hat*(L_<.5)),edge),0,1)*np.clip(A_+edge,0,1);cx=int(((X-201)/1.04+163)*sc);cy=int((336*1.0-99.7)/1.04*sc)-6;yy0,xx0=cy-H1//2,cx-W1//2;R0=a[yy0:yy0+H1,xx0:xx0+W1,:3]
        pap=np.median(a[yy0:yy0+H1,xx0:xx0+W1,:3].reshape(-1,3),0);R0[:]=R0*(1-A_[...,None]*.85)+pap*A_[...,None]*.85;R0[:]=R0*(1-k_[...,None]*.92)+np.array([.10,.045,.02])*k_[...,None]*.92
    Image.fromarray((np.clip(a,0,1)*255).astype('u1')).save('tex/sheetm_a.png')
