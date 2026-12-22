src=open('bake.py').read();exec(src[:src.index('# ---- shields')])
H,W=920,300;yy,xx=np.mgrid[0:H,0:W].astype(float);x=(xx-149.5)/150;bot=900-120*(1-np.abs(x)/.93)
rod=np.clip(15-np.abs(yy-24),0,1);cap=np.clip(22-np.hypot(np.abs(xx-149.5)-128,yy-24),0,1)
cl=np.clip(.93*150-np.abs(xx-149.5),0,1)*(yy>24)*np.clip(bot-yy,0,1)
f=np.sin(x*9.5+.6+.5*np.sin(yy/210))*.5+np.sin(x*21+yy/300)*.18;amp=.35+.65*ss(20,500,yy);h=f*13*amp+fbm(H,W,120,3)*4
nx,ny=nrm(gf(h,2),1.0);wv=np.sin(xx*2.1)*np.sin(yy*2.1)*.05;nx=nx+wv
c=np.array([.262,.0,.035])*(1+.10*fbm(H,W,60,4)+.16*f*amp)[...,None]
ed=np.minimum(.93*150-np.abs(xx-149.5),(bot-yy)*.78);tr=(ed<17)&(ed>7);c=np.where(tr[...,None],[.86,.62,.26],c);nx=np.where(tr,nx+.25*np.sin((xx+yy)/2.6),nx)
cr=Image.open('tex/r_crown.png').resize((170,138),Image.LANCZOS);cv=Image.new('RGBA',(W,H));cv.paste(cr,(65,330));ci=np.array(cv)/255.;ca=ci[...,3];fx,fy,l=facets(ci[...,:3],ca,amp=.4)
c=c*(1-ca[...,None])+np.array([.95,.72,.34])*(.8+.4*l)[...,None]*ca[...,None];nx=np.where(ca>.5,nx*.7+fx*.6,nx);ny=np.where(ca>.5,ny*.7+fy*.6,ny)
g=(rod>0)|(cap>0);c=np.where(g[...,None],[1,.79,.40],c);ny=np.where(rod>0,(yy-24)/15*.8,ny);nx=np.where(rod>0,0,nx);q=cap>0;nx=np.where(q,(np.abs(xx-149.5)-128)*np.sign(xx-149.5)/22*.8,nx);ny=np.where(q,(yy-24)/22*.8,ny)
a=np.maximum.reduce([cl,rod*(np.abs(xx-149.5)<130),cap]);m=np.where(g,1.,np.where(tr|(ca>.5),.75,0));o=np.ones((H,W))
save('banner',np.clip(c,0,1),a,np.clip(nx,-.95,.95),np.clip(ny,-.95,.95),o*.5,m,np.where(g,.24,np.where(tr|(ca>.5),.42,.95)),1-.45*np.clip(-f*amp,0,1));shadow('banner',a,pad=.1,sig=.02)
