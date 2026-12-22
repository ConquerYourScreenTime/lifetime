# Blank letter (map, frame; with and without the crossed swords) and blank shield. The app adds names, day and crests on the phone.
import sys
src=open('bake.py').read();exec(src[:src.index("def shield(")])
what=sys.argv[1]
if what=='shield':
    dome=-((xx-384)**2/9000+(yy-400)**2/14000);h=np.where(mi>.5,dome+fbm(H,W,90,2)*.9,prof+dent);nx,ny=nrm(gf(h,1.6),.62)
    grain=1+.05*fbm(H,W,5,2,sx=5);v=ss(560,60,np.hypot(xx-300,yy-260));fn=1+.05*fbm(H,W,90,3);rn=.05*fbm(H,W,30,3)
    ao=np.where(mi>.5,1-.62*np.exp(-din/20),1-.5*np.exp(-((u-.66)/.05)**2)*rim)
    im=lambda *c:Image.fromarray((np.clip(np.stack(np.broadcast_arrays(*c),-1),0,1)*255+.5).astype('u1')).resize((384,432),Image.LANCZOS)
    im(v,(fn-.75)*2,(grain-.75)*2).save('tex/sb_c.png');im(np.clip(nx,-.95,.95)*.5+.5,np.clip(ny,-.95,.95)*.5+.5,.5+rn*2).save('tex/sb_n.png');im(mo,mi,ao).save('tex/sb_k.png')
else:
    b2=open('bake2.py').read();s2=b2[b2.rindex("if which=='sheetm'"):]
    i=s2.index("    T(\"WEDNESDAY'S BATTLE\"");j=s2.index("    def sword(");k=s2.index("    sword(-np.pi/2-.80");m=s2.index("    ml=Image.open");z=s2.index("    # both crests as pen-and-ink");y=s2.index("    Image.fromarray((np.clip(a,0,1)")
    sw=what=='lettera'
    s2=s2[:i]+s2[j:k]+(s2[k:m] if sw else '')+s2[m:z]+s2[y:]
    s2=s2.replace('sheetm',what).replace('/tmp/rel/friends/fonts','/home/user/lifetime/friends/fonts')
    if not sw:s2=s2.replace("(yy2-150)/24","(yy2-606)/24")
    which=what;exec(b2.split("which=sys.argv[1]")[0].split("exec(src[:src.index('# ---- shields')])")[1]);exec(s2)
