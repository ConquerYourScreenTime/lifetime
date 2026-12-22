src=open('bake.py').read();exec(src[:src.index('# ---- shields')])
im=Image.open('tex/r_crown.png');P=24;cv=Image.new('RGBA',(840+2*P,680+2*P));cv.paste(im,(P,P));ci=np.array(cv).astype(float)/255
rgb,al=ci[...,:3],ci[...,3];H,W=al.shape;yy,xx=np.mgrid[0:H,0:W]
fx,fy,l=facets(rgb,al,amp=.62);dA=edt(al>.5);bev=np.clip(1-dA/9,0,1)*(al>.5);gy,gx=np.gradient(gf(al,3));g=np.hypot(gx,gy)+1e-6
nx=np.clip(fx-gx/g*bev*.8,-.95,.95);ny=np.clip(fy-gy/g*bev*.8,-.95,.95)
gold=np.array([1,.79,.40]);c=np.clip(gold*(1.0+.16*(l-.5))[...,None]*(1+.04*fbm(H,W,40,3))[...,None],0,1)
o=np.ones((H,W));r=.20+.05*fbm(H,W,60,2)
save('crownb',c,al,nx,ny,o*.5,o,r,o);shadow('crownb',al)
# month: the three diamonds become rubies
x0,y0=xx-24,yy-24;gem=((y0<143)&(np.abs(x0-420)<50))|((y0<188)&((x0<90)|(x0>750)))
c2=np.where(gem[...,None],np.array([.36,.008,.03])*(.75+.6*l)[...,None],c)
save('crownr',np.clip(c2,0,1),al,nx,ny,o*.5,np.where(gem,.55,1.),np.where(gem,.10,r),o)
