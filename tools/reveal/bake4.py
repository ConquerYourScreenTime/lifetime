src=open('bake.py').read();exec(src[:src.index('# ---- shields')])
# leaf
H,W=136,352;yy,xx=np.mgrid[0:H,0:W].astype(float);u=xx/(W-1);hw=(2*u*(1-u))**.8*96*(1-.18*u)+.01;v=(yy-67.5)/hw
a=np.clip(hw-np.abs(yy-67.5),0,1);e=np.clip((1-np.abs(v))*hw/9,0,1);sg=np.tanh((yy-67.5)/2.2)
ny=sg*.42*(1-.35*np.abs(v))+ (1-e)*np.sign(v)*.45;nx=.16*np.cos(u*34-np.abs(v)*5)*.55-.12;rib=np.exp(-((yy-67.5)/2.6)**2)
c=np.array([1,.80,.42])*(1+.05*fbm(H,W,30,3)-.12*(sg>0))[...,None];o=np.ones((H,W))
save('leaf',c,a,nx,ny,o*.5,o,.25+.05*fbm(H,W,20,2),1-.45*rib);shadow('leaf',a)
# sword, point up
H,W=960,160;yy,xx=np.mgrid[0:H,0:W].astype(float);x=xx-79.5;ax=np.abs(x);sx=np.tanh(x/1.6)
bw=np.where(yy<110,yy/110*27,27+(yy-110)/590*6);bl=np.clip(bw-ax,0,1)*(yy<704)
gd=np.clip(24-7*(ax/74)**2-np.abs(yy-716)-0,0,1)*np.clip(75-ax,0,1);gr=np.clip(13-ax,0,1)*(yy>730)*(yy<872);pr=np.hypot(x,yy-898);pm=np.clip(33-pr,0,1)
al=np.maximum.reduce([bl,gd,gr,pm]);nx=np.zeros((H,W));ny=np.zeros((H,W));c=np.ones((H,W,3))*[.74,.76,.80]
f=ax<7;nx=np.where(f&(yy<600)&(yy>120),-x/7*.35,sx*.46);ny=np.where(yy<110,-.12,0)
g=gd>0;c=np.where(g[...,None],[1,.79,.40],c);ny=np.where(g,np.clip((yy-716)/20,-1,1)*.7,ny);nx=np.where(g,.0+(ax>62)*np.sign(x)*.5,nx)
q=(gr>0)&~g;c=np.where(q[...,None],[.24,.035,.05],c);nx=np.where(q,x/13*.8,nx);ny=np.where(q,.45*np.sin((yy+x*.5)/3.6),ny)
m=pm>0;c=np.where(m[...,None],[1,.79,.40],c);nx=np.where(m,x/33*.8,nx);ny=np.where(m,(yy-898)/33*.8,ny)
c=c*(1+.05*fbm(H,W,40,3,sy=4))[...,None];o=np.ones((H,W))
save('sword',c,al,nx,ny,o*.5,np.where(q,0,1.),np.where(q,.6,.24),1-.4*np.exp(-((yy-742)/8)**2));shadow('sword',al,pad=.1,sig=.012)
