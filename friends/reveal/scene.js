// The 8 AM reveal (Designer handoffs 155 to 158, Matthew 2026-12-21): a wax seal, a letter that burns away and shields that
// clash, drawn with WebGL2. index.html decides what to show and falls back to its older screens when this can't run.
//   await PR.build(root, data)   makes the scene inside root (a box of 402 x 874 points; the picture may be wider)
//   await PR.next(data)          the next screen on the same table (week, month, 30-Day Champion, watch again)
//   PR.draw(t)                   one frame, t in seconds. A day: sealed before PR.TAP, which is the tap. A period: 0 is the tap on Done.
//   PR.lite()                    the lighter picture for a slow phone;  PR.free() lets go of the graphics memory
// Positions are in points, z toward you. The pictures come from tools/reveal (the Designer's own scripts).
window.PR=(()=>{
const H=874,TAP=2.2,CAM=1100,SX=201,SY=452,IP=[22,-14];let W=402,Q2=2,D,gl,cv,P={},T={},M={},E={},FB={},shardData,quadVAO;
const cl=(x,a=0,b=1)=>Math.min(b,Math.max(a,x)),p=(t,a,b)=>cl((t-a)/(b-a)),out=x=>1-Math.pow(1-x,3),inn=x=>x*x*x,io=x=>x*x*(3-2*x),L=(a,b,x)=>a+(b-a)*x;
const VS=`#version 300 es
layout(location=0) in vec3 a;layout(location=1) in vec2 u;layout(location=2) in vec3 n;uniform vec3 c;uniform mat3 R;uniform vec2 sh;uniform float hx;out vec2 v;out vec3 wp;out vec3 gn;
void main(){vec3 q=c+R*a;wp=q;v=u;gn=n;float w=(${CAM}.-q.z)/${CAM}.;gl_Position=vec4((q.x+sh.x-201.)/hx,-(q.y+sh.y-437.)/437.,-q.z/2000.*w,w);}`;
const FS=`#version 300 es
precision highp float;in vec2 v;in vec3 wp;in vec3 gn;layout(location=0) out vec4 o;
uniform sampler2D A,N,Mt,A2,K;uniform mat3 R;uniform vec3 lp[5];uniform vec3 lc[5];uniform float lr[5];uniform float room,mixA,sweep,alpha,wax,reach,hot,dim,emis,side,flip,nf,br,gv;uniform vec2 ip;uniform vec4 wv;uniform vec3 ws;
float hs(vec2 p){return fract(sin(dot(p,vec2(12.99,78.23)))*43758.5);}float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hs(i),hs(i+vec2(1,0)),f.x),mix(hs(i+vec2(0,1)),hs(i+vec2(1,1)),f.x),f.y);}
vec3 lin(vec3 c){return pow(c,vec3(2.2));}
vec3 env(vec3 r,float ro){float k=mix(90.,7.,ro),b=mix(1.,.34,ro);vec3 e=mix(vec3(.075,.046,.028),vec3(.34,.21,.12),.5-.5*r.y)*room;
 e+=vec3(1.,.62,.30)*lc[0].r*.14*b*pow(max(dot(r,normalize(vec3(-.62,-.45,.64))),0.),k)*5.;e+=vec3(1.,.62,.30)*lc[1].r*.16*b*pow(max(dot(r,normalize(vec3(.66,-.36,.66))),0.),k)*4.;
 e+=vec3(1.,.80,.54)*room*b*.95*exp(-pow((r.y+.42)/(.16+.4*ro),2.));float s=(r.x*.82+r.y*.57-sweep)/(.05+.14*ro);e+=vec3(1.,.88,.66)*1.5*b*exp(-s*s)*step(-5.,sweep);return e;}
void main(){vec4 al=texture(A,v);if(mixA>0.)al=mix(al,texture(A2,v),mixA);float a=al.a*alpha;if(a<.004)discard;float bd=999.;if(br>-900.){bd=length((wp.xy-vec2(201.,336.))*vec2(1.,.82))+(vn(wp.xy/34.)-.5)*70.+(vn(wp.xy/11.)-.5)*22.+(vn(wp.xy/3.5)-.5)*6.-br;if(bd<0.)discard;}vec3 c=lin(al.rgb),m=texture(Mt,v).rgb,n=(texture(N,v).rgb*2.-1.)*nf;float cd=9.,open=0.;
 if(wax>.5){vec2 q=(v-.5)*203.8;cd=texture(K,v).r*20.;float d=length(q-ip);open=smoothstep(0.,14.,reach-d);n.xy+=0.;c*=1.-.9*open*smoothstep(2.1,.5,cd);}
 vec3 nn=vec3(n.xy,sqrt(max(.02,1.-dot(n.xy,n.xy))));if(side>.5){nn=gn;c*=.55;m=vec3(0.,.38,.8);}nn.z*=flip;vec3 Nw=normalize(R*nn);vec3 V=normalize(vec3(201.,437.,${CAM}.)-wp);if(dot(Nw,V)<0.&&side<.5)Nw=-Nw;
 float me=m.r*gv;if(gv<1.)c=mix(vec3(.004,.0045,.0055),c,mix(1.,gv,step(.3,m.r)));float ro=clamp(m.g,.08,1.),ao=m.b;vec3 F0=mix(vec3(wax<-.5?.007:me<.5&&ro<.3&&wax<.5?.022:.045),c,me),dif=c*(1.-me),s=vec3(0.);
 for(int i=0;i<5;i++){vec3 l=lp[i]-wp;float d2=dot(l,l);l/=sqrt(d2);float at=1./(1.+d2/(lr[i]*lr[i]));float nl=dot(Nw,l),wr=max(wax,0.)*.28;float df=max((nl+wr)/(1.+wr),0.);vec3 h=normalize(l+V);float nh=max(dot(Nw,h),0.),a2=ro*ro*ro*ro+.0004,q=nh*nh*(a2-1.)+1.;float sp=a2/(3.1416*q*q)*.25/max(.25,max(nl,0.)+.2);
  vec3 F=F0+(1.-F0)*pow(1.-max(dot(h,V),0.),5.);s+=lc[i]*at*(dif*df*ao+F*min(sp,14.)*max(nl,0.)*mix(1.,ao,.6));}
 vec3 r=reflect(-V,Nw);s+=env(r,ro)*F0*ao*(me>.01?1.35:1.);if(wax>.5)s+=env(r,.22)*.032*ao;s+=dif*vec3(.05,.034,.026)*room*ao;
 if(me<.5&&me>=0.&&wax<.5&&ro<.3){s+=env(r,.10)*.012;}
 if(wax>.5&&hot>0.){s+=open*hot*(vec3(3.6,1.55,.34)*exp(-pow(cd/(.30+.62*hot),2.))*1.25+vec3(.75,.085,.012)*exp(-cd/3.4)*.8);}
 s+=lin(al.rgb)*vec3(1.,.60,.27)*emis;if(wax<-.5){float d=length(wp.xy-wv.xy),d2=length(wp.xy-vec2(201.,246.));vec3 g=me*vec3(1.,.50,.14)*(1.-.86*smoothstep(372.,415.,wp.y)*ws.y/(ws.y+.02)*exp(-pow((wp.x-201.)/168.,8.)));s+=g*wv.w*exp(-pow((d-wv.z)/(d<wv.z?120.:26.),2.));s+=g*ws.y*smoothstep(-10.,26.,(abs(ws.x)<.5?99.:(wp.x-201.)*ws.x))*smoothstep(0.,70.,ws.z-d2)*(1.+1.6*exp(-pow((d2-ws.z+40.)/46.,2.)));}if(wax<-.5)s*=mix(vec3(.80,.94,1.16)*.9,vec3(1.25),me);s*=dim;if(br>-900.){float lu=dot(al.rgb,vec3(.3,.59,.11));s*=mix(.05,1.,smoothstep(1.,34.,bd));s+=vec3(3.4,1.25,.22)*exp(-bd/2.1)*1.5+vec3(1.,.30,.04)*exp(-bd/9.)*.5+vec3(1.,.52,.14)*smoothstep(.36,.14,lu)*exp(-bd/60.)*1.1;}o=vec4(s*a,a);}`;
const FSh=`#version 300 es
precision highp float;in vec2 v;in vec3 wp;layout(location=0) out vec4 o;uniform sampler2D A;uniform float alpha;uniform int mode;uniform vec3 col;
void main(){if(mode==0){float a=texture(A,v).a*alpha;o=vec4(0.,0.,0.,a);}else if(mode==1){float d=length(v-.5)*2.;float a=pow(max(1.-d,0.),2.2);o=vec4(col*a*alpha,0.);}
 else{vec2 q=(v-.5)*2.;q.y+=.1;float w=.46*(1.-.62*smoothstep(.1,-.95,q.y));float d=length(vec2(q.x/w,q.y>0.?q.y/.52:q.y/.92));float a=smoothstep(1.,.28,d);vec3 c=mix(vec3(1.,.36,.07),vec3(1.,.80,.42),smoothstep(.95,.1,d));o=vec4(c*a*alpha,0.);}}`;
const VP=`#version 300 es
layout(location=0) in vec3 a;out vec2 v;void main(){v=a.xy+.5;gl_Position=vec4(a.xy*2.,0.,1.);}`;
const FB_=`#version 300 es
precision highp float;in vec2 v;out vec4 o;uniform sampler2D A;uniform vec2 d;uniform float th;void main(){vec3 s=vec3(0.);float w=0.;for(int i=-7;i<=7;i++){float g=exp(-float(i*i)/18.);vec3 c=min(texture(A,v+d*float(i)).rgb,vec3(24.));if(th>0.){float l=max(c.r,max(c.g,c.b));c*=smoothstep(th,th*2.4,l);}s+=c*g;w+=g;}o=vec4(s/w,1.);}`;
const FC=`#version 300 es
precision highp float;in vec2 v;out vec4 o;uniform sampler2D A,B1,B2;uniform float t,bl,low;float h(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
void main(){vec3 c=texture(A,v).rgb+texture(B1,v).rgb*.35*bl+texture(B2,v).rgb*.55*bl;vec2 q=v-.5;c*=1.-.62*smoothstep(.28,.80,length(q*vec2(.86,1.)));c*=1.-low*smoothstep(.56,.40,v.y);c*=1.18;c=(c*(2.51*c+.03))/(c*(2.43*c+.59)+.14);c=pow(clamp(c,0.,1.),vec3(1./2.2));c+=(h(v*vec2(804.,1748.)+t)-.5)*.018;o=vec4(c,1.);}`;
const prog=(v,f)=>{const g=gl.createProgram();for(const [k,s] of [[gl.VERTEX_SHADER,v],[gl.FRAGMENT_SHADER,f]]){const x=gl.createShader(k);gl.shaderSource(x,s);gl.compileShader(x);if(!gl.getShaderParameter(x,gl.COMPILE_STATUS))throw Error(gl.getShaderInfoLog(x));gl.attachShader(g,x);}gl.linkProgram(g);const u={};for(let i=0,n=gl.getProgramParameter(g,gl.ACTIVE_UNIFORMS);i<n;i++){const a=gl.getActiveUniform(g,i).name.replace('[0]','');u[a]=gl.getUniformLocation(g,a);}return {g,u};};
const bitmap=async n=>{const i=new Image();i.src=D.base+n+'.webp';await i.decode();return i;};
// from a picture file, or from something drawn on the phone (canvas or ImageData)
async function tex(n,src){const b=src||await bitmap(n),t=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,t);gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL,false);gl.pixelStorei(gl.UNPACK_COLORSPACE_CONVERSION_WEBGL,gl.NONE);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA8,gl.RGBA,gl.UNSIGNED_BYTE,b);gl.generateMipmap(gl.TEXTURE_2D);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR_MIPMAP_LINEAR);for(const k of [gl.TEXTURE_WRAP_S,gl.TEXTURE_WRAP_T])gl.texParameteri(gl.TEXTURE_2D,k,gl.CLAMP_TO_EDGE);const x=gl.getExtension('EXT_texture_filter_anisotropic');if(x)gl.texParameterf(gl.TEXTURE_2D,x.TEXTURE_MAX_ANISOTROPY_EXT,4);T[n]=t;}
const mesh=(v,idx)=>{const a=gl.createVertexArray();gl.bindVertexArray(a);const b=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,b);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(v),gl.STATIC_DRAW);[[0,3,0],[1,2,12],[2,3,20]].forEach(([i,n,o])=>{gl.enableVertexAttribArray(i);gl.vertexAttribPointer(i,n,gl.FLOAT,false,32,o);});return {a,n:v.length/8};};
const quadv=(w,y0,y1,v0,v1)=>mesh([[-w/2,y0,0,v0],[w/2,y0,1,v0],[w/2,y1,1,v1],[-w/2,y0,0,v0],[w/2,y1,1,v1],[-w/2,y1,0,v1]].flatMap(([x,y,u,v])=>[x,y,0,u,v,0,0,1]));
const quad=(w,h,ox=0,oy=0)=>{const x0=-w/2+ox,x1=w/2+ox,y0=-h/2+oy,y1=h/2+oy,q=[[x0,y0,0,0],[x1,y0,1,0],[x1,y1,1,1],[x0,y0,0,0],[x1,y1,1,1],[x0,y1,0,1]];return mesh(q.flatMap(([x,y,u,v])=>[x,y,0,u,v,0,0,1]));};
function target(w,h,ms){const f=gl.createFramebuffer(),t=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,t);gl.texStorage2D(gl.TEXTURE_2D,1,gl.RGBA16F,w,h);for(const k of [gl.TEXTURE_MIN_FILTER,gl.TEXTURE_MAG_FILTER])gl.texParameteri(gl.TEXTURE_2D,k,gl.LINEAR);for(const k of [gl.TEXTURE_WRAP_S,gl.TEXTURE_WRAP_T])gl.texParameteri(gl.TEXTURE_2D,k,gl.CLAMP_TO_EDGE);gl.bindFramebuffer(gl.FRAMEBUFFER,f);gl.framebufferTexture2D(gl.FRAMEBUFFER,gl.COLOR_ATTACHMENT0,gl.TEXTURE_2D,t,0);const o={f,t,w,h};
 if(ms!==undefined){o.r=[];o.m=gl.createFramebuffer();gl.bindFramebuffer(gl.FRAMEBUFFER,o.m);for(const [at,fm] of [[gl.COLOR_ATTACHMENT0,gl.RGBA16F],[gl.DEPTH_ATTACHMENT,gl.DEPTH_COMPONENT24]]){const r=gl.createRenderbuffer();gl.bindRenderbuffer(gl.RENDERBUFFER,r);gl.renderbufferStorageMultisample(gl.RENDERBUFFER,ms,fm,w,h);gl.framebufferRenderbuffer(gl.FRAMEBUFFER,at,gl.RENDERBUFFER,r);o.r.push(r);}}return o;}
const rot=(ax,ay,az)=>{const [a,b,c,d,e,f]=[Math.cos(ax),Math.sin(ax),Math.cos(ay),Math.sin(ay),Math.cos(az),Math.sin(az)];// Rz*Ry*Rx, column major
 return [e*c,f*c,-d, e*d*b-f*a,f*d*b+e*a,c*b, e*d*a+f*b,f*d*a-e*b,c*a];};
// ---- art made on the phone from the app's own crests (JS port of the Designer's bake.py), so every crest and letter works
const CW=384,CH=432,FIELD={oxblood:[[104,10,28],[30,2,8]],copper:[[158,78,26],[56,24,6]],sapphire:[[34,78,168],[8,22,60]],emerald:[[20,104,62],[4,34,20]],amethyst:[[92,44,132],[30,10,48]],slate:[[72,82,98],[20,24,32]],pink:[[170,54,100],[58,12,34]]},GOLD=[255,205,112],IRON=[176,172,168];
const canvas=(w,h)=>{const c=document.createElement('canvas');c.width=w;c.height=h;return c;},ctx2=c=>c.getContext('2d',{willReadFrequently:true});
const loadImg=src=>new Promise((ok,no)=>{const i=new Image();i.onload=()=>ok(i);i.onerror=()=>no(Error('image'));i.src=src;});
const pixels=async(src,w,h)=>{const i=await loadImg(src),c=canvas(w,h),x=ctx2(c);x.drawImage(i,0,0,w,h);return x.getImageData(0,0,w,h).data;};
function blur(a,w,h,sg){const r=Math.max(1,Math.ceil(sg*2.6)),k=[];let t=0;for(let i=-r;i<=r;i++){const g=Math.exp(-i*i/(2*sg*sg));k.push(g);t+=g;}for(let i=0;i<k.length;i++)k[i]/=t;const b=new Float32Array(w*h),o=new Float32Array(w*h);
 for(let y=0;y<h;y++)for(let x=0;x<w;x++){let s=0;for(let i=-r;i<=r;i++){const q=x+i<0?0:x+i>=w?w-1:x+i;s+=a[y*w+q]*k[i+r];}b[y*w+x]=s;}
 for(let y=0;y<h;y++)for(let i=-r;i<=r;i++){const q=(y+i<0?0:y+i>=h?h-1:y+i)*w,g=k[i+r],p0=y*w;for(let x=0;x<w;x++)o[p0+x]+=b[q+x]*g;}return o;}
function inside(a,w,h){const d=new Float32Array(w*h);for(let i=0;i<d.length;i++)d[i]=a[i]>.5?999:0;const f=(i,j,c)=>{if(d[j]+c<d[i])d[i]=d[j]+c;};
 for(let y=1;y<h-1;y++)for(let x=1;x<w-1;x++){const i=y*w+x;f(i,i-1,1);f(i,i-w,1);f(i,i-w-1,1.41);f(i,i-w+1,1.41);}for(let y=h-2;y>0;y--)for(let x=w-2;x>0;x--){const i=y*w+x;f(i,i+1,1);f(i,i+w,1);f(i,i+w+1,1.41);f(i,i+w-1,1.41);}return d;}
let blank=null;
async function emblem(c,letter){const cv=canvas(CW,CH),x=ctx2(cv);x.scale(6,6);
 if(c.emblem){const g=c.emblem==='crown'?`<g transform="translate(32 34.5) scale(.42) translate(-50 -46.45)">${crownPolys(CROWN_GOLD)}</g>`:`<g transform="${CREST_XF[c.emblem]||''}"><g fill="#d8cdb2">${CREST_EMBLEMS[c.emblem]}</g><g fill="none" stroke="#3a352c" stroke-opacity=".55" stroke-width=".8" stroke-linecap="round">${CREST_DETAIL[c.emblem]||''}</g></g>`;
  x.drawImage(await loadImg('data:image/svg+xml;charset=utf-8,'+encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" width="${CW}" height="${CH}" viewBox="0 0 64 72">${g}</svg>`)),0,0,64,72);}
 else{x.font="700 26px 'Playfair Display',serif";x.textAlign='center';const g=x.createLinearGradient(0,0,64,0);g.addColorStop(0,'#fffaf0');g.addColorStop(.499,'#e3d9c0');g.addColorStop(.5,'#b3a98f');g.addColorStop(1,'#867d68');x.fillStyle=g;x.fillText(letter,32,43.6);}
 return x.getImageData(0,0,CW,CH).data;}
// c = the crest, rim 'gold' | 'iron'; returns albedo per rim plus the shared normal and metal maps
async function shieldArt(c,letter,rims){const B=blank||(blank=await Promise.all(['sb_c','sb_n','sb_k'].map(n=>pixels(D.base+n+'.webp',CW,CH)))),E=await emblem(c,letter),N=CW*CH,[bc,bn,bk]=B,al=new Float32Array(N),lum=new Float32Array(N),gold=c.emblem==='crown',ls=[];
 for(let i=0;i<N;i++){const j=i*4;al[i]=E[j+3]/255;lum[i]=(E[j]*.3+E[j+1]*.59+E[j+2]*.11)/255;if(al[i]>.9&&i%7===0)ls.push(lum[i]);}
 ls.sort((a,b)=>a-b);const lo=ls[Math.floor(ls.length*.04)]||0,hi=Math.max(lo+.05,ls[Math.floor(ls.length*.97)]||1);
 const d=inside(al,CW,CH),soft=blur(al,CW,CH,1.5),fx=new Float32Array(N),fy=new Float32Array(N),occ=blur(al,CW,CH,6.5);
 for(let i=0;i<N;i++)if(al[i]>0){const j=i*4,l=cl((lum[i]-lo)/(hi-lo)),q=Math.round(E[j]*24/255)*73+Math.round(E[j+1]*24/255)*151+Math.round(E[j+2]*24/255)*283,hs=(q%97)/97*6.283,t=(l-.55)*1.1;fx[i]=-.72*t+.13*Math.cos(hs);fy[i]=-.62*t+.13*Math.sin(hs);}
 const bx=blur(fx,CW,CH,.6),by=blur(fy,CW,CH,.6),f=FIELD[c.color]||FIELD.oxblood,out={},n=new ImageData(CW,CH),m=new ImageData(CW,CH);for(const r of rims)out[r]=new ImageData(CW,CH);
 for(let y=0;y<CH;y++)for(let x=0;x<CW;x++){const i=y*CW+x,j=i*4,a=al[i],mi=bk[j+1]>127,mo=bk[j];let nx=bn[j]/127.5-1,ny=bn[j+1]/127.5-1;
  if(a>.5){const gx=soft[i+1]-soft[i-1],gy=soft[i+CW]-soft[i-CW],g=Math.hypot(gx,gy)+1e-6,b=cl(1-d[i]/4.5)*.75;nx=bx[i]-gx/g*b;ny=by[i]-gy/g*b;}
  n.data[j]=(cl(nx,-.95,.95)*.5+.5)*255;n.data[j+1]=(cl(ny,-.95,.95)*.5+.5)*255;n.data[j+2]=128;n.data[j+3]=255;
  const k=(y>4&&x>2)?occ[i-4*CW-2]:0,oc=1-.62*cl(k*1.5)*(1-a),rn=(bn[j+2]/255-.5)/2;m.data[j]=(mi?a*(gold?.55:.12):1)*255;m.data[j+1]=(mi?(a>.5?.30:.24):0)*255+(mi?0:255*(.31+rn));m.data[j+2]=oc*bk[j+2];m.data[j+3]=255;
  const l=cl((lum[i]-lo)/(hi-lo)),v=bc[j]/255,fn=bc[j+1]/510+.75,gr=bc[j+2]/510+.75;for(const r of rims){const o=out[r].data,R=r==='gold'?GOLD:IRON;for(let q=0;q<3;q++){let z=mi?(f[1][q]+(f[0][q]-f[1][q])*v)*fn:R[q]*gr;if(a>0){let e=gold?E[j+q]:(E[j+q]*.35+lum[i]*255*.65)*[.96,.98,1][q];e=Math.min(255,e*(.86+.3*l));z=z*(1-a)+e*a;}o[j+q]=z;}o[j+3]=mo;}}
 return {a:out,n,m};}
// The letter: a blank map, then the day, the names and pen-and-ink crests, exactly where the metal ones will be
const INK=[26,11,5];
async function letterArt(){const w=978,h=1728,sc=3,c=canvas(w,h),x=ctx2(c);x.drawImage(await loadImg(D.base+(D.multi?'letterb':'lettera')+'_a.webp'),0,0,w,h);const q=(X,Y)=>[((X-201)/1.04+163)*sc,(Y-99.7)/1.04*sc],ink=a=>`rgba(${INK},${a})`,few=D.multi&&D.multi.length<=3;
 const T=(t,X,Y,s,tr,max)=>{let z=s*sc;x.font=`700 ${z}px 'Playfair Display',serif`;const wd=[...t].reduce((a,ch)=>a+x.measureText(ch).width,0)+(tr||0)*sc*([...t].length-1);if(max&&wd>max*sc){z*=max*sc/wd;x.font=`700 ${z}px 'Playfair Display',serif`;tr=(tr||0)*max*sc/wd;}x.textAlign='left';x.textBaseline='middle';x.fillStyle=ink(.93);let [px,py]=q(X,Y);const ws=[...t].map(ch=>x.measureText(ch).width);px-=(ws.reduce((a,b)=>a+b,0)+(tr||0)*sc*(ws.length-1))/2;if(!tr){x.fillText(t,px,py);return;}[...t].forEach((ch,i)=>{x.fillText(ch,px,py);px+=ws[i]+tr*sc;});};
 const ly=D.multi?(few?606:626):143,dy=D.multi?(few?584:604):163;T(D.label.replace(/<[^>]*>/g,''),201,ly,14.5,2.4,250);x.strokeStyle=ink(.7);x.lineWidth=.7*sc;for(const sg of [-1,1]){x.beginPath();x.moveTo(...q(201+sg*8,dy));x.lineTo(...q(201+sg*92,dy));x.stroke();}{const [a,b]=q(201,dy);x.fillStyle=ink(.85);x.beginPath();x.moveTo(a,b-9.6);x.lineTo(a+9.6,b);x.lineTo(a,b+9.6);x.lineTo(a-9.6,b);x.fill();}
 const pen=(im,X,Y,k)=>{const W1=Math.round(128*k*1.02/1.04*sc),H1=Math.round(144*k*1.02/1.04*sc),s=canvas(W1,H1),sx=ctx2(s),t=canvas(CW,CH);ctx2(t).putImageData(im,0,0);sx.imageSmoothingQuality='high';sx.drawImage(t,0,0,W1,H1);const A=sx.getImageData(0,0,W1,H1),p0=A.data,N=W1*H1;let l=new Float32Array(N),al=new Float32Array(N);for(let i=0;i<N;i++){al[i]=p0[i*4+3]/255;l[i]=al[i]*(p0[i*4]*.3+p0[i*4+1]*.59+p0[i*4+2]*.11)/255;}
  const lb=blur(l,W1,H1,.7),ab=blur(al,W1,H1,.8);let [cx,cy]=q(X,Y);cx=Math.round(cx-W1/2);cy=Math.round(cy-H1/2);const g=x.getImageData(cx,cy,W1,H1),d=g.data,md=[0,1,2].map(ch=>{const v=[];for(let i=0;i<N;i+=37)v.push(d[i*4+ch]);v.sort((a,b)=>a-b);return v[v.length>>1];});
  for(let yy=1;yy<H1-1;yy++)for(let xx=1;xx<W1-1;xx++){const i=yy*W1+xx,j=i*4,ed=cl(Math.hypot(lb[i+1]-lb[i-1],lb[i+W1]-lb[i-W1])*4.5),hat=l[i]<.5&&Math.sin((xx+yy)*1.35)*.5+.5>.45+l[i]?.8:0,edge=cl(Math.hypot(ab[i+1]-ab[i-1],ab[i+W1]-ab[i-W1])*2),z=cl(Math.max(ed,hat,edge))*cl(al[i]+edge);for(let ch=0;ch<3;ch++){let v=d[j+ch]*(1-al[i]*.85)+md[ch]*al[i]*.85;d[j+ch]=v*(1-z*.92)+INK[ch]*z*.92;}}x.putImageData(g,cx,cy);};
 if(D.multi){const [my,mk]=few?[186,.90]:[168,.74];pen(D.art.me.a.gold,201,my,mk);D.multi.forEach((r,i)=>{const [X,Y,k]=laym(i);pen(D.art['r'+i].a.iron,X,Y,k);T(r.t,X,Y+72*k+(few?13:8),few?15:10.5,0,few?110:78);});}
 else{pen(D.art.me.a.gold,109,334,.90);pen(D.art.opi.a.iron,293,334,.90);T('You',109,424,17);T(D.nameT,293,424,17,0,130);}
 return c;}
// every shield in this battle: yours in gold, each rival's in iron and (for when they win) gold. Made once per crest.
const made={};
async function shields(run_){D.art={};const put=async(n,g,c,l,rims)=>{const key=c.color+'|'+(c.emblem||l)+'|'+rims;let m=made[key];if(!m){const A=await shieldArt(c,l,rims);still(run_);const id='k'+(++made_);await tex(id+'_n',A.n);await tex(id+'_m',A.m);for(const q of rims)await tex(id+q,A.a[q]);m=made[key]={id,A,rims};await new Promise(ok=>setTimeout(ok));still(run_);}
  T[n+'_n']=T[m.id+'_n'];T[n+'_m']=T[m.id+'_m'];T[n+'_a']=T[m.id+rims[0]];if(g)T[g]=T[m.id+'gold'];D.art[n]=m.A;};
 if(D.me)await put('me','',D.me.c,D.me.l,['gold']);if(D.multi)for(let i=0;i<D.multi.length;i++)await put('r'+i,'g'+i+'_a',D.multi[i].c,D.multi[i].l,['iron','gold']);if(D.op)await put('opi','opg_a',D.op.c,D.op.l,['iron','gold']);}
let rs=9;const rnd=()=>(rs=(rs*16807)%2147483647)/2147483647;
const three=n=>['_a','_n','_m'].map(k=>n+k);
let run=0,made_=0;const still=r=>{if(r!==run)throw Error('replaced');};
let PW=804,PH=1748,box;
function targets(samples){for(const k in FB){const o=FB[k];gl.deleteFramebuffer(o.f);gl.deleteTexture(o.t);if(o.m)gl.deleteFramebuffer(o.m);if(o.r)o.r.forEach(q=>gl.deleteRenderbuffer(q));}
 PW=Math.round(W*Q2/2)*2;PH=Math.round(H*Q2/2)*2;cv.width=PW;cv.height=PH;FB={main:target(PW,PH,samples),a:target(PW>>2,PH>>2),b:target(PW>>2,PH>>2),c:target(PW>>3,PH>>3),d:target(PW>>3,PH>>3)};if(gl.checkFramebufferStatus(gl.FRAMEBUFFER)!==gl.FRAMEBUFFER_COMPLETE)throw Error('framebuffer');}
function lite(){Q2=1.5;targets(0);}
async function build(root,data,wide){free();run++;D=data;W=Math.min(500,Math.max(402,wide||402));Q2=2;box=root;cv=document.createElement('canvas');cv.style.cssText=`position:absolute;left:${(402-W)/2}px;top:0;width:${W}px;height:${H}px`;cv.setAttribute('aria-hidden','true');root.appendChild(cv);
 gl=cv.getContext('webgl2',{alpha:false,antialias:false,preserveDrawingBuffer:!!D.keep,powerPreference:'high-performance'});if(!gl||!(gl.getExtension('EXT_color_buffer_float')||gl.getExtension('EXT_color_buffer_half_float')))throw Error('webgl');
 P.s=prog(VS,FS);P.h=prog(VS,FSh);P.b=prog(VP,FB_);P.c=prog(VP,FC);targets(4);
 M.unit=quad(1,1);M.crown=quad(222,182);M.leaf=quad(44,17,22,0);M.sword=quad(52,312);M.table=quad(Math.max(480,W),950);M.shield=quad(128,144);M.coin=quad(72,72);M.wax=quad(203.8,203.8);M.letter=quad(326,236);M.flap=quad(326,140,0,140/2);M.mid=quadv(326,-118,118,140/576,376/576);M.topIn=quadv(326,0,140,140/576,0);M.botIn=quadv(326,0,200,376/576,1);M.botOut=quadv(326,0,200,1,36/236);
 shardData=(await (await fetch(D.base+'shards.json')).json()).map(q=>{const cx=q.reduce((s,v)=>s+v[0],0)/q.length,cy=q.reduce((s,v)=>s+v[1],0)/q.length,v=[],th=11,uv=(x,y)=>[x/203.8+.5,y/203.8+.5];q.forEach((a,i)=>{const b=q[(i+1)%q.length];for(const [x,y] of [[cx,cy],a,b])v.push(x-cx,y-cy,th/2,...uv(x,y),0,0,1);let nx=(b[1]-a[1]),ny=-(b[0]-a[0]),l=Math.hypot(nx,ny)||1;nx/=l;ny/=l;if(nx*(a[0]-cx)+ny*(a[1]-cy)<0){nx=-nx;ny=-ny;}
   for(const [k,z] of [[a,1],[b,1],[b,-1],[a,1],[b,-1],[a,-1]])v.push(k[0]-cx,k[1]-cy,z*th/2,...uv(k[0]*.96,k[1]*.96),nx,ny,0);});
  const dx=cx-IP[0],dy=cy-IP[1],d=Math.hypot(dx,dy)||1,a=Math.atan2(dy,dx)+(rnd()-.5)*.5,far=95+rnd()*120+d*.5;let tx=Math.cos(a)*far*.92,ty=Math.sin(a)*far*1.25+16;{// keep the page clear: every piece lands beside, above or below the open letter
   const fx=()=>SX+cx*1.04+tx*1.08,fy=()=>SY+4+cy*1.04+ty*1.10;if(Math.abs(fx()-SX)<192&&fy()>62&&fy()<730){if(ty<-40&&Math.abs(tx)<110){ty=(28-SY-cy)/1.10-rnd()*24;tx*=1.2;}else if(ty>30){ty=(752-SY-cy)/1.10+rnd()*80;tx*=1.25;}else tx=Math.sign(tx||1)*(205+rnd()*22)/1.08-cx;}}
  return {m:mesh(v),cx,cy,tx,ty,vz:560+rnd()*520,rx:(rnd()<.5?-1:1)*(1+(rnd()*2|0)),ry:(rnd()<.5?-1:1)*(rnd()*2|0),rz:(rnd()-.5)*3,r:Math.sqrt(q.length)*5+14,k:rnd()};});
 await next(data);}
const need=async(l,r)=>{const got=await Promise.all(l.filter(n=>!T[n]).map(async n=>[n,await bitmap(n)]));still(r);for(const [n,b] of got)await tex(n,b);still(r);};
async function next(data){const r=++run;D=data;
 await need(['crack',...['stone','coin','crownb','leaf','sword'].flatMap(three),'shield_s','coin_s','crownb_s','leaf_s','sword_s',...(D.per?[]:[...['disp','dispf','wax'].flatMap(three),'disp_s','dispf_s','wax_s','sheetm_n','sheetm_m','sheetm_s'])],r);
 await shields(r);if(!D.per&&!T.sheetm_a){const l=await letterArt();still(r);await tex('sheetm_a',l);}still(r);if(gl.isContextLost())throw Error('context');
 for(const k in E)[E[k]].flat(3).forEach(e=>e&&e.remove());E={};words();}
function words(){
 const el=(h,z)=>{const d=document.createElement('div');d.style.cssText='position:absolute;left:0;top:0;transform-origin:50% 50%;will-change:transform,opacity;z-index:'+(z||2);d.innerHTML=h;box.appendChild(d);return d;};
 const num='font-family:var(--display);font-weight:700;font-variant-numeric:lining-nums tabular-nums;white-space:nowrap;text-shadow:0 2px 12px rgba(0,0,0,.9)',nm='font-size:12px;font-weight:600;letter-spacing:2.4px;text-transform:uppercase;white-space:nowrap;text-shadow:0 1px 8px #000';
 const gold='background:linear-gradient(100deg,#c9a154 0%,#f3dda0 34%,#d9b566 52%,#f6e6b4 72%,#bd9446 100%);-webkit-background-clip:text;background-clip:text;color:transparent;filter:drop-shadow(0 2px 10px rgba(0,0,0,.85))';
 E.lab=el(`<p style="margin:0;font-size:11px;font-weight:600;letter-spacing:3.4px;white-space:nowrap;color:#c8ab6c;text-shadow:0 1px 8px #000">${D.label}</p>`);E.nm=el(`<div style="${nm}">You</div>`);E.no=el(`<div style="${nm};max-width:164px;overflow:hidden;text-overflow:ellipsis">${D.name||''}</div>`);{const who=(n,t)=>`<div style="min-width:0">${n}${t?`<div style="font:600 12px/1.3 var(--sans,inherit);letter-spacing:.3px;color:#c8ab6c;margin-top:3px">${t}</div>`:''}</div>`;E.vs=el(`<div class="d" style="display:flex;align-items:flex-start;gap:12px;font-size:38px;line-height:1.15;white-space:nowrap;color:#f1e6c8;text-shadow:0 3px 16px #000">${who('You',D.t1)}<span style="color:#c9a54a;font-size:25px;padding-top:9px">vs</span>${who(D.vsName||D.name||'',D.t2)}</div>`);narrow(E.vs.firstChild,366);}
 E.sm=el(`<div style="${num};font-size:48px"></div>`);E.so=el(`<div style="${num};font-size:48px"></div>`);E.h=el(`<div style="width:360px"><h2 style="margin:0 0 8px;font-size:26px;text-shadow:0 2px 14px #000">Tap to break the seal</h2><p style="margin:0;font-size:15px;color:#bdb092">${D.inLine||'Both scores are in.'}</p></div>`);
 E.title=el(`<div class="d" style="width:372px;padding:4px 0 8px;font-size:${D.per&&D.title.length>20&&D.win?31:D.title.length>18?38:D.per&&D.title.length>13?39:44}px;line-height:1.08;${D.win?gold:'color:#f1ead9;text-shadow:0 3px 18px #000'}">${D.title}</div>`);
 E.line=el('<div style="width:1px;height:58px;background:linear-gradient(transparent,rgba(201,165,74,.75),transparent)"></div>');E.sub=el(`<div style="width:354px;font-size:15px;line-height:1.55">${D.sub}</div>`);
 E.btn=el(`<div style="width:354px" class="rfoot">${D.foot}</div>`);{let f=parseFloat(E.title.firstChild.style.fontSize);const e=E.title.firstChild,most=()=>Math.round(f*1.08*2)+16;while(f>22&&(e.offsetHeight>most()||e.scrollWidth>e.clientWidth+1))e.style.fontSize=(f-=2)+'px';}
}
const narrow=(e,max)=>{const w=e.offsetWidth;if(w>max)e.style.fontSize=parseFloat(e.style.fontSize)*max/w+'px';};
const put=(e,x,y,s,o)=>{e.style.transform=`translate(${x}px,${y}px) translate(-50%,-50%) scale(${s})`;e.style.opacity=o;e.style.visibility=o>0?'visible':'hidden';};
let sh=[0,0],light;
function use(pr){gl.useProgram(pr.g);gl.uniform2f(pr.u.sh,sh[0],sh[1]);gl.uniform1f(pr.u.hx,W/2);}
function bindT(u,i,t){gl.activeTexture(gl.TEXTURE0+i);gl.bindTexture(gl.TEXTURE_2D,t);gl.uniform1i(u,i);}
function spr(m,n,c,R,o={}){const U=P.s.u;use(P.s);bindT(U.A,0,T[n+'_a']);bindT(U.N,1,T[(o.nt||n)+'_n']);bindT(U.Mt,2,T[(o.nt||n)+'_m']);bindT(U.A2,3,T[o.a2||n+'_a']);bindT(U.K,4,T.crack);gl.uniform3fv(U.c,c);gl.uniformMatrix3fv(U.R,false,R);gl.uniform3fv(U.lp,light.p);gl.uniform3fv(U.lc,light.c);gl.uniform1fv(U.lr,light.r);gl.uniform2fv(U.ip,IP);gl.uniform4fv(U.wv,o.wv||[0,0,0,0]);gl.uniform3fv(U.ws,o.ws||[1,0,0]);
 const d={room:light.room,mixA:0,sweep:-9,alpha:1,wax:0,reach:-99,hot:0,dim:1,emis:0,side:0,flip:1,nf:1,br:-999,gv:1};for(const k in d)if(U[k])gl.uniform1f(U[k],o[k]==null?d[k]:o[k]);gl.bindVertexArray(m.a);gl.drawArrays(gl.TRIANGLES,0,m.n);}
function flat(mode,t,c,w,h,az,al,col){const U=P.h.u;use(P.h);if(t)bindT(U.A,0,T[t]);gl.uniform3fv(U.c,c);const R=rot(0,0,az||0).map((x,i)=>i<3?x*w:i<6?x*h:x);gl.uniformMatrix3fv(U.R,false,R);gl.uniform1f(U.alpha,al);gl.uniform1i(U.mode,mode);gl.uniform3fv(U.col,col||[0,0,0]);gl.bindVertexArray(M.unit.a);gl.drawArrays(gl.TRIANGLES,0,6);}
const I=rot(0,0,0);
function draw(t){const s=t-TAP,win=D.win,HUSH=.85,BURST=1.38,BN=2.72,CLASH=3.86,C0=4.02,STOP=4.86,GO=5.32,TOP=5.98,RISE=D.per?S0+LW-.62:6.14,LAND=D.per?S0+LW:6.95;
 const fl=1+.06*Math.sin(t*7.3)+.045*Math.sin(t*12.7+1)+.04*Math.sin(t*3.1),f2=1+.06*Math.sin(t*6.1+2)+.05*Math.sin(t*11.3)+.04*Math.sin(t*2.7+1);
 const dark=io(p(s,.55,HUSH+.12))*(1-out(p(s,BURST,BURST+.35))),end=D.multi&&!D.per?0:io(p(s,RISE,RISE+.68)),after=s-BURST;
 const room=(1-.93*dark)*L(1,win?.62:.40,end)*(1-.22*p(s,CLASH-.5,CLASH)*(1-end)),burst=after>0?Math.exp(-after*2.6):0,hot=p(s,.18,BURST)*.55+.65*dark,imp=s>CLASH?Math.exp(-(s-CLASH)*8):0,stamp=s>LAND&&(!D.multi||D.per)?Math.exp(-(s-LAND)*4.5):0;
 const hold=D.multi?0:p(s,STOP-.1,STOP+.1)*(1-p(s,GO,GO+.2));
 light={room:room*(1-.35*hold),p:[-22+5*Math.sin(t*2.3),118,150, 424,176+5*Math.sin(t*1.9),150, 201,-120,420, SX,SY-8,after>0?46:20, 201,L(330,232,end),after>0&&end>0?-6:120].map(Number),r:[215,205,420,after>0?150:95,150],
  c:[[1,.64,.35,3.0*fl*room*(1-.35*hold)],[1,.64,.35,2.4*f2*room*(1-.35*hold)],[.9,.74,.6,.50*room],[1,.66,.32,after>0?6*burst+1.0*(1-p(s,1.9,2.6)):1.5*hot*p(s,.1,.4)],[1,win||imp>.02&&end<=0?.70:.62,win||end<=0?.34:.42,end>0?(win?2.6*end*fl+5*stamp:.9*end+1.2*stamp):8*imp]].flatMap(([a,b,c,k])=>[a*k,b*k,c*k])};
 let sx=0,sy=0;const kick=(at,a)=>{const u=s-at;if(u>0&&u<.5){const k=a*Math.exp(-u*10);sx+=Math.sin(u*74)*k;sy+=Math.cos(u*61)*k;}};if(s>.45&&s<BURST)sx+=Math.sin(s*118)*.9*p(s,.45,BURST);kick(0,2.4);kick(BURST,7);kick(CLASH,9);(D.multi&&!D.per)||kick(LAND,D.per&&win?9:6.5);sh=[sx,sy];
 gl.bindFramebuffer(gl.FRAMEBUFFER,FB.main.m);gl.viewport(0,0,PW,PH);gl.clearColor(.002,.0015,.001,1);gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT);gl.enable(gl.BLEND);gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);gl.disable(gl.DEPTH_TEST);
 spr(M.table,'stone',[201,437,0],I,{dim:1,wax:-1,gv:.16+.84*p(s,BN,BN+.4),wv:[SX,SY,s>BN?L(-20,900,p(s,BN,BN+1.35)):0,s>BN?2.8*Math.exp(-(s-BN)*1.1):0],ws:[(D.per&&win)||D.kind==='shared'||D.kind==='unb'?0:win?-1:1,(D.multi&&!D.per)||D.kind==='tie'?0:s>LAND-.02?(win?.95:.42)*(.9+.1*Math.sin(t*1.7)):0,(s-LAND)*620]});
 // the sealed parchment and its ribbon
 // the letter: flap up, lower fold down, and it is the battle report. It stays: everything after happens on it.
 const o1=io(p(s,BURST+.05,BURST+.50)),o2=io(p(s,BURST+.30,BURST+.86)),gr=io(p(s,BURST+.05,BURST+.95)),k=L(1,1.04,gr),ly=L(SY-2,368,gr),glowIn=after>0?p(s,BURST,BURST+.1)*(1-p(s,1.8,2.5)):0,PI=Math.PI,Q=(a)=>rot(a,0,0).map(v=>v*k);
 const br=s>BN?L(-40,560,Math.pow(p(s,BN,BN+.95),1.35)):-999;if(br<550){const pap={emis:.15*glowIn+.03*p(s,1.8,2.6),dim:1,br};if(o2<.98)flat(0,'disp_s',[SX+6,ly+11,0],326*1.5*k,(236+326*.5)*k,0,.92*(1-gr));if(gr>.02)flat(0,'sheetm_s',[SX+6,ly+k*(32)+12,0],326*k*(576*1.5/326)*.86,576*1.5*k,0,.92*gr*(1-p(s,BN,BN+.35)));
  spr(M.mid,'sheetm',[SX,ly,2],Q(0),pap);if(after>0)flat(1,null,[SX,ly,3],300,210,0,.62*glowIn,[1,.66,.26]);
  const th2=PI*(1-o2),by=ly+118*k;if(th2>PI/2)spr(M.botOut,'disp',[SX,by,3],Q(th2),{...pap,nf:th2>3.13?1:L(.22,1,p(th2,2.6,3.14)),dim:pap.dim*L(.7,1,p(th2,2,3.1))});else spr(M.botIn,'sheetm',[SX,by,3],Q(th2),pap);
  const th=PI*o1,hy=ly-118*k;if(o1<.6)flat(0,'dispf_s',[SX+4,hy+140/2+7+8*Math.sin(th),3],326*1.5,140+326*.5,0,.62*(1-o1));if(th<PI/2)spr(M.flap,'dispf',[SX,hy,5],Q(th),pap);else spr(M.topIn,'sheetm',[SX,hy,5],Q(th),pap);}
 // wax: whole, cracking, then twenty solid pieces that fly, land and rest on the table
 const wy=SY+4,reach=s>0?out(p(s,0,.75))*190:-99;
 if(s<BURST){const k=s>0?1-.045*Math.exp(-s*14)*Math.cos(s*42):1+.006*Math.sin(t*1.6);flat(0,'wax_s',[SX+5,wy+11,9],203.8*1.5*k*1.04,203.8*1.5*k*1.04,0,.95);spr(M.wax,'wax',[SX,wy,14],rot(0,0,0).map(v=>v*k*1.04),{wax:1,reach,hot:s>0?hot:0});if(s>0)flat(1,null,[SX,wy,16],460,460,0,.05*hot*(1+dark),[1,.42,.10]);}
 else{const sw=s>CLASH?out(p(s,CLASH,CLASH+.75)):0,list=shardData.map(q=>{const tl=2*q.vz/2600,u=after,a=p(u,0,tl),hz=u<tl?q.vz*u-1300*u*u:0;let z=hz,x=SX+q.cx*1.04+q.tx*out(a)*.98,y=wy+q.cy*1.04+q.ty*out(a);const b=u-tl,tb=tl*.36;if(b>0&&b<tb)z=q.vz*.36*b-1300*b*b*1;if(b>0){const f=out(p(b,0,.45));x+=q.tx*.10*f;y+=q.ty*.10*f;}
   const ang=Math.atan2(y-345,x-SX),dd=Math.hypot(x-SX,y-345);const push=sw*(300+130*q.k-dd*.25);x+=Math.cos(ang)*Math.max(0,push);y+=Math.sin(ang)*Math.max(0,push)*1.25;const e=out(a),wob=b>0?.16*Math.exp(-b*9)*Math.cos(b*30):0;return {q,x,y,z:Math.max(0,z)+7,R:rot(q.rx*6.283*e*(a<1?1:1)+wob,q.ry*6.283*e+wob,q.rz*(out(p(u,0,tl+.4))+sw*.5)).map(v=>v*1.04)};});
  gl.enable(gl.DEPTH_TEST);gl.depthFunc(gl.LEQUAL);gl.depthMask(false);for(const g of list)if(g.x>-60&&g.x<462)flat(0,'coin_s',[g.x+3+g.z*.10,g.y+4+g.z*.20,1],(g.q.r*2.0+g.z*.25),(g.q.r*2.0+g.z*.25),0,.6/(1+g.z*.012));gl.depthMask(true);
  for(const g of list)if(g.x>-60&&g.x<462){const c=[g.x,g.y,g.z];spr(g.q.m,'wax',c,g.R,{wax:1,side:0});}
  gl.clear(gl.DEPTH_BUFFER_BIT);gl.disable(gl.DEPTH_TEST);
  if(burst>.01)flat(1,null,[SX,wy-10,30],1100,1100,0,.13*burst,[1,.62,.30]);if(after<.4)flat(1,null,[SX,wy,34],420,420,0,.8*Math.exp(-after*13),[1,.80,.48]);}
 // light pool behind the winner
 if(end>0)flat(1,null,[SX,240,2],win?640:480,win?640:480,0,(win?.17*fl:.045)*end+.22*stamp*(win?1:.3),win?[1,.60,.22]:[.9,.62,.42]);
 if(D.per&&pair())special(s-S0+6.95-LW,t,fl);else if(D.per)period(s,t,win,fl);else if(D.multi)multi(s,t,win,fl);else if(D.kind==='tie'||D.kind==='shared')special(s,t,fl);else{if(D.kind==='unb'||D.kind==='unbR'){const g=p(s,LAND-.30,LAND+.75);wreath(SX,240,116,g,1.05,t,s-LAND);}
 // the shields
 const back=1,wind=io(p(s,3.12,3.44)),chg=inn(p(s,3.46,CLASH)),born=p(s,BN+.10,BN+.42),st=out(p(s,CLASH,CLASH+.5)),rec=s>CLASH?Math.exp(-(s-CLASH)*6.5)*Math.cos((s-CLASH)*15):0,settle=s>LAND?s-LAND:0,ord=win?[1,-1]:[-1,1];
 for(const sd of ord){const mine=sd<0,isW=mine===win;let x=SX+sd*76,y=184,z=6,k=.58,rz=0,ry=.05*Math.sin(t*1.1+sd),rx=0,o=1;
  o=born;x=SX+sd*L(92,142,wind);y=336;k=.90;z=L(12,34,born);rz=sd*.16*wind;ry+=sd*-.34*wind;x=L(x,SX+sd*55,chg);rz=L(rz,-sd*.15,chg);ry=L(ry,sd*.62,chg);
  if(s>CLASH){x=L(SX+sd*55,SX+sd*92,st)-sd*rec*6;rz=L(-sd*.15,sd*.05,st)+sd*rec*.09;ry=L(sd*.62,-sd*.10,st)+sd*rec*.30;z=34+Math.abs(rec)*16*(1-st);}
  const lost=isW?0:p(s,STOP,STOP+.3),lift=isW?p(s,GO,TOP):0;ry+=lift*(1-end)*sd*-.12;y-=isW?10*io(lift)*(1-end):0;
  if(end>0){if(isW){x=L(x,SX,end);y=L(y,D.kind?236:246,end);k=L(k,D.kind?1.10:1.36,end);z=L(z,52,end);rz=L(rz,0,end);ry=L(ry,0,end)+Math.sin(end*3.14)*.42*sd;if(settle){ry+=.10*Math.sin(settle*1.15);rx=.05*Math.sin(settle*.9+1)*p(settle,0,1);k*=1-.045*Math.exp(-settle*9)*Math.cos(settle*28);}}else{o*=1-p(s,RISE,RISE+.42);y+=46*end;k*=1-.3*end;}}
  if(o<=0)continue;const n=mine?'me':'opi',w=128*k,g=(z-6);flat(0,'shield_s',[x+4+g*.14,y+9+g*.34,1],w*1.5*1.06,144*k*1.5,rz,.85*o);const R=rot(rx,ry,rz),S=R.map(v=>v*k),b=[R[6],R[7],R[8]],o1={dim:(1-(mine?.42:.60)*lost),alpha:o,mixA:!mine&&isW?p(s,STOP+.05,STOP+.5)*0+p(s,GO,GO+.5):0,a2:mine?null:'opg_a',sweep:isW&&settle>.9?L(-1.5,1.5,p(settle,.95,1.9)):s<3.4?L(-1.5,1.5,p(s,BN+.12,BN+.6)):-9,emis:.9*born*Math.exp(-Math.max(0,s-BN-.1)*4.5)};
  for(const d of [9,6,3])spr(M.shield,n,[x-b[0]*d*k,y-b[1]*d*k,z-b[2]*d*k],S,{alpha:o,dim:.16});spr(M.shield,n,[x,y,z],S,o1);
  const c=mine?'':'';}
 if(imp>.02)flat(1,null,[SX,330,60],620,620,0,.42*imp,[1,.72,.40]);
 // struck gold crown seal
 const cd=p(s,LAND-.40,LAND),ci=inn(cd);if(cd>0){const z=L(420,66,ci),k=L(1.12,.98,ci)*(settle?1+.05*Math.exp(-settle*9)*Math.cos(settle*30):1),x=SX+L(96,D.kind?64:78,ci),y=L(96,D.kind?168:163,ci);flat(0,'coin_s',[x+3+(z-66)*.10,y+5+(z-66)*.26,54],72*1.5*k*(1+(z-66)*.002),72*1.5*k*(1+(z-66)*.002),0,.9*p(cd,.35,1));const R=rot(L(-.9,0,ci)+(settle?.05*Math.sin(settle*.9+1)*p(settle,0,1):0),L(.8,0,ci)+(settle?.13*Math.sin(settle*1.15):0),L(-.5,0,ci)),S=R.map(v=>v*k),a=p(cd,0,.25);for(const d of [5,2.5])spr(M.coin,'coin',[x-R[6]*d,y-R[7]*d,z-R[8]*d],S,{alpha:a,dim:.35});spr(M.coin,'coin',[x,y,z],S,{alpha:a,dim:win?1.1:.9,sweep:settle>.9?L(-1.5,1.5,p(settle,1.12,2.0)):-9});}
 }
 // candle flames, far out of focus at the edges
 const fa=room*(1-.45*end);flat(1,null,[8,66,80],330,380,0,.20*fl*fa,[1,.42,.12]);flat(2,null,[15,58,80],78,140*(1+.05*Math.sin(t*9)),.05*Math.sin(t*3),1.7*fl*fa);flat(1,null,[398,120,80],280,330,0,.17*f2*fa,[1,.42,.12]);flat(2,null,[391,112,80],62,112*(1+.05*Math.sin(t*8+2)),.05*Math.sin(t*2.6+1),1.4*f2*fa);
 // resolve, bloom, grade
 gl.bindFramebuffer(gl.READ_FRAMEBUFFER,FB.main.m);gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER,FB.main.f);gl.blitFramebuffer(0,0,PW,PH,0,0,PW,PH,gl.COLOR_BUFFER_BIT,gl.NEAREST);gl.disable(gl.BLEND);gl.bindVertexArray(M.unit.a);
 const bl=(src,dst,dx,dy,th)=>{gl.useProgram(P.b.g);gl.bindFramebuffer(gl.FRAMEBUFFER,dst.f);gl.viewport(0,0,dst.w,dst.h);bindT(P.b.u.A,0,src.t);gl.uniform2f(P.b.u.d,dx/dst.w,dy/dst.h);gl.uniform1f(P.b.u.th,th);gl.drawArrays(gl.TRIANGLES,0,6);};
 bl(FB.main,FB.a,1,0,.9);bl(FB.a,FB.b,0,1,0);bl(FB.b,FB.c,1.6,0,0);bl(FB.c,FB.d,0,1.6,0);
 gl.useProgram(P.c.g);gl.bindFramebuffer(gl.FRAMEBUFFER,null);gl.viewport(0,0,PW,PH);bindT(P.c.u.A,0,FB.main.t);bindT(P.c.u.B1,1,FB.b.t);bindT(P.c.u.B2,2,FB.d.t);gl.uniform1f(P.c.u.t,t%7);gl.uniform1f(P.c.u.bl,1);gl.uniform1f(P.c.u.low,(D.per&&D.multi?.35:.72)*end);gl.drawArrays(gl.TRIANGLES,0,6);
 if(D.per){if(pair())wordsS(s-S0+6.95-LW,0);else wordsP(s);return;}
 if(D.multi){wordsM(s,dark);return;}
 // words
 if(D.kind==='tie'||D.kind==='shared'){wordsS(s,dark);return;}
 const low=Math.min(D.a,D.b),hi=Math.max(D.a,D.b),hush=1-.85*dark;
 for(const [sd,n,nt,val] of [[-1,E.nm,E.sm,D.a],[1,E.no,E.so,D.b]]){const isW=(sd<0)===win,lost=!isW&&s>STOP+.12,c0=p(s,C0-.12,C0+.1);put(n,L(SX+sd*92,SX+sd*80,end),L(430,514,end),1,p(s,CLASH-.05,CLASH+.15));n.style.color=lost?'#9c917a':'#d9ccae';
  const v=s<STOP?low*Math.pow(p(s,C0,STOP),.8):val===low?low:L(low,hi,out(p(s,GO,TOP)));nt.firstChild.textContent=Math.round(v).toLocaleString('en-US');nt.firstChild.style.color=isW&&s>GO?(win?'#f0d78f':'#f5f1e6'):lost?'#978c76':'#f5f1e6';put(nt,SX+sd*L(92,80,end),L(470,550,end),L(1,.80,end)*(1+(isW&&s>TOP?.10*Math.exp(-(s-TOP)*8):0)),c0);}
 put(E.vs,SX,212,1,(1-p(s,.05,.35)));put(E.lab,SX,L(168,84,s>2?1:0),1,s<2?hush*(1-p(s,.3,.7)):p(s,BN+.7,BN+1.1));put(E.h,SX,650,1,1-p(s,0,.22));
 const up=(e,y,at)=>{const u=out(p(s,at,at+.6));put(e,SX,y+12*(1-u),1,u);};up(E.title,418,LAND+.18);up(E.line,534,LAND+.42);up(E.sub,634,LAND+.58);up(E.btn,756,LAND+.80);}
// ---- several rivals: one count, every army at once
const BNm=2.72,CLm=3.86,C0m=4.05,DUR=1.8,n3=()=>D.multi.length<=3;
const grid=(i,[dx,y0,dy,k])=>{const N=D.multi.length,c=N<=6?3:4,row=Math.floor(i/c),n=Math.min(c,N-row*c);return [SX+dx*(i%c-(n-1)/2),y0+dy*row,k];};
const laym=i=>n3()?[SX+120*(i-(D.multi.length-1)/2),470,.74]:grid(i,D.multi.length<=6?[126,372,114,.52]:[84,358,92,.40]),top=()=>n3()?[186,.90]:[168,.74];
const maxv=()=>Math.max(D.a,...D.multi.map(q=>q.v)),val=s=>maxv()*(1-Math.pow(1-p(s,C0m,C0m+DUR),1.55)),when=v=>C0m+DUR*(1-Math.pow(1-v/maxv(),1/1.55)),ENDm=()=>C0m+DUR+.15;
function shieldM(n,x,y,z,k,rx,ry,rz,o,opt,shA){const g=z-6;flat(0,'shield_s',[x+3+g*.14,y+(9+g*.34)*Math.max(.5,k),1],128*k*1.59,144*k*1.5,rz,(shA||.85)*o);const S=rot(rx,ry,rz).map(v=>v*k),b=rot(rx,ry,rz).slice(6);for(const d of [9,6,3])spr(M.shield,n,[x-b[0]*d*k,y-b[1]*d*k,z-b[2]*d*k],S,{alpha:o,dim:.16});spr(M.shield,n,[x,y,z],S,{...opt,alpha:o});}
// a small pair of crossed swords where the crown seal would go: a level battle
function crossed(x,y,k,at,s){const u=out(p(s,at-.12,at+.25));if(u<=0)return;for(const sd of [1,-1]){const S=rot(0,0,sd*.75).map((v,i)=>v*k*u*(i<3?.55:.26));flat(0,'sword_s',[x+2,y+4,28],52*k*1.5,312*.26*k*1.3,sd*.75,.7*u);spr(M.sword,'sword',[x,y,32],S,{alpha:u});}}
function coinM(x,y,k,at,s,o={}){const u=p(s,at-.30,at);if(u<=0)return;const c=inn(u),st=s>at?s-at:0,z=L(260,30,c),kk=L(k*1.5,k,c)*(1+.10*Math.exp(-st*10)*Math.cos(st*32)*(st>0?1:0));flat(0,'coin_s',[x+2+(z-30)*.08,y+3+(z-30)*.20,20],72*1.5*kk,72*1.5*kk,0,.8*u);const S=rot(L(-.8,0,c),L(.7,0,c),0).map(v=>v*kk);spr(M.coin,'coin',[x,y,z],S,{alpha:p(u,0,.3),dim:o.dim||1.1,sweep:st>.05&&st<.8?L(-1.4,1.4,st/.75):-9});}
const order=()=>D.multi.map((q,i)=>[q.v,i]).filter(q=>['won','shared'].includes(D.multi[q[1]].s)).sort((a,b)=>a[0]-b[0]).map(q=>q[1]);
const tally=j=>{const N=D.multi.length,g=n3()?40:25;return [SX+(j-(N-1)/2)*g,n3()?322:289,n3()?.44:.30];};
function multi(s,t,win,fl){let [my,mk]=top();if(D.kind==='unb'){const g=io(p(s,ENDm()-.3,ENDm()+.3));my=L(my,n3()?176:164,g);mk=L(mk,n3()?.70:.62,g);wreath(SX,my,n3()?75:67,p(s,ENDm()-.2,ENDm()+.8),.72,t,s-ENDm());}const born=p(s,BNm+.10,BNm+.42),wind=io(p(s,3.12,3.44)),chg=inn(p(s,3.46,CLm)),st=out(p(s,CLm,CLm+.5)),rec=s>CLm?Math.exp(-(s-CLm)*6.5)*Math.cos((s-CLm)*15):0,end=p(s,ENDm(),ENDm()+.6),em=.9*born*Math.exp(-Math.max(0,s-BNm-.1)*4.5),v=val(s);
 if(end>0&&win)flat(1,null,[SX,my,2],460,460,0,.15*end*fl,[1,.60,.22]);
 const lunge=(1-st)*chg;D.multi.forEach((q,i)=>{const [x0,y0,k]=laym(i),lost=q.v<D.a,ts=when(q.v),dm=lost?p(s,ts,ts+.25):0,up=q.s==='lost'?p(s,when(D.a),when(D.a)+.35):q.s==='shared'?p(s,ENDm()-.3,ENDm()+.1):0,dx=SX-x0,dy=my-y0,d=Math.hypot(dx,dy),r=n3()?26:12;
  const x=x0-dx/d*r*.6*wind*(1-chg)+dx/d*r*lunge-dx/d*r*.35*rec*(s>CLm?1:0),y=y0-dy/d*r*.6*wind*(1-chg)+dy/d*r*lunge-dy/d*r*.35*rec*(s>CLm?1:0);
  shieldM('r'+i,x,y,L(10,26,born),k,-.25*lunge+.12*rec,.05*Math.sin(t*1.1+i),0,born,{dim:1-.58*dm,emis:em,mixA:up,a2:'g'+i+'_a',sweep:!lost?L(-1.5,1.5,p(s,when(D.a),when(D.a)+.7)):-9});});
 const jolt=order().reduce((a,i)=>{const u=s-when(D.multi[i].v);return a+(u>0?.03*Math.exp(-u*9):0);},0);
 shieldM('me',SX,my-14*wind*(1-chg)+22*lunge-8*rec*(s>CLm?1:0),L(12,38,born),mk*(1+jolt+.05*end),.25*lunge-.10*rec,.06*Math.sin(t*1.15),0,born,{emis:em,sweep:end>0?L(-1.5,1.5,p(s,ENDm()+.5,ENDm()+1.4)):-9});
 const O=order();if(n3()&&O.length)for(let j=0;j<D.multi.length;j++){const [x,y,k]=tally(j);const a=p(s,CLm+.1,CLm+.4);if(a>0&&!(j<O.length&&s>when(D.multi[O[j]].v)))spr(M.coin,'coin',[x,y,6],rot(0,0,0).map(v=>v*k),{alpha:.55*a,dim:.13});}
 if(n3())O.forEach((i,j)=>{const [x,y,k]=tally(j);coinM(x,y,k,when(D.multi[i].v)+.08,s);});
 D.multi.forEach((q,i)=>{const [x,y,k]=laym(i);if(q.s==='tie')crossed(x+54*k,y-54*k,n3()?.50:.33,ENDm()+.1+i*.03,s);if(q.s==='lost'||q.s==='shared'){coinM(x+54*k,y-54*k,n3()?.50:.33,ENDm()+.1+i*.03,s,{dim:.95});}});}
function wordsM(s,dark){const hush=1-.85*dark,v=val(s),[my,mk]=top(),a=p(s,CLm-.05,CLm+.15),w=order().length,N=D.multi.length;
 if(!E.mm){const bk=document.createElement('div');bk.style.cssText='position:absolute;left:0;top:'+(n3()?325:248)+'px;width:402px;height:86px;background:radial-gradient(closest-side,rgba(13,12,12,.92) 35%,rgba(13,12,12,0));z-index:2;opacity:0';box.appendChild(bk);E.bk=bk;E.title.style.zIndex=4;const mk_=(h)=>{const d=document.createElement('div');d.style.cssText='position:absolute;left:0;top:0;white-space:nowrap;z-index:3;transform-origin:50% 50%';d.innerHTML=h;box.appendChild(d);return d;},nf='font-family:var(--display);font-weight:700;font-variant-numeric:lining-nums tabular-nums;text-shadow:0 2px 10px #000';
  E.mm=mk_(`<span style="${nf};font-size:${n3()?42:36}px"></span>`);E.rn=D.multi.map(q=>[mk_(`<span style="font-size:${n3()?14:11.5}px;font-weight:600;color:#d9ccae;text-shadow:0 1px 6px #000;display:block;overflow:hidden;text-overflow:ellipsis;max-width:${n3()?112:80}px">${q.n}</span>`),mk_(`<span style="${nf};font-size:${n3()?27:17}px"></span>`)]);E.sub.firstChild.style.width='360px';}
 put(E.mm,SX,n3()?280:242,1,a);E.mm.firstChild.textContent=Math.round(Math.min(v,D.a)).toLocaleString('en-US');E.mm.firstChild.style.color=v>=D.a&&w?'#f0d78f':'#f5f1e6';
 D.multi.forEach((q,i)=>{const [x,y,k]=laym(i),lost=q.v<D.a&&v>=q.v,[e,m]=E.rn[i];put(e,x,y+72*k+(n3()?14:8),1,a);put(m,x,y+72*k+(n3()?40:D.multi.length<=6?27:24),1,a);m.firstChild.textContent=Math.round(Math.min(v,q.v)).toLocaleString('en-US');m.firstChild.style.color=lost?'#8f8570':'#f5f1e6';e.firstChild.style.color=lost?'#a0957d':'#e4d8bb';});
 for(const e of [E.nm,E.no,E.sm,E.so,E.line])e.style.opacity=0;put(E.vs,SX,212,1,1-p(s,.05,.35));put(E.lab,SX,L(168,84,s>2?1:0),1,s<2?hush*(1-p(s,.3,.7)):p(s,BNm+.7,BNm+1.1));put(E.h,SX,650,1,1-p(s,0,.22));
 const up=(e,y,at)=>{const u=out(p(s,at,at+.6));put(e,SX,y+12*(1-u),1,u);},Z=ENDm();E.bk.style.opacity=p(s,Z+.02,Z+.3);up(E.title,n3()?372:290,Z+.10);up(E.sub,n3()?640:656,Z+.28);up(E.btn,756,Z+.40);}
// ---- special results
const pair=()=>D.kind==='tie'||D.kind==='shared';
// a forged laurel: every leaf is its own piece of gold and grows from the foot up
function wreath(cx,cy,r,g,k,t,st){if(g<=0)return;const n=11,A0=.10,A1=2.26,at=i=>{const f=A0+(A1-A0)*i/(n-1);return f;};
 const leaf=(sd,f,off,tilt,u,z,q)=>{const x=cx+sd*r*Math.sin(f),y=cy+r*Math.cos(f),az=Math.atan2(-Math.sin(f),sd*Math.cos(f))+sd*off,S=rot(tilt,-.18*(1-u)-.10,az),m=S.map((v,i)=>v*k*u*(i<3?q:i<6?q:1));flat(0,'leaf_s',[x+Math.cos(az)*22*k*u*q+3,y+Math.sin(az)*22*k*u*q+6,z-3],44*k*u*q*1.5,(17+22)*k*u*q,az,.55*u);spr(M.leaf,'leaf',[x,y,z],m,{alpha:Math.min(1,u*3),sweep:st>.9?L(-1.5,1.5,p(st,.95+f*.12,1.7+f*.12)):-9});};
 for(const sd of [-1,1]){for(let i=0;i<n;i++){const u=out(p(g*(n+3),i,i+3));if(u<=0)continue;const f=at(i),q=1-.028*i;
   if(i<n-1){const x=cx+sd*r*Math.sin(f),y=cy+r*Math.cos(f),az=Math.atan2(-Math.sin(f),sd*Math.cos(f)),S=rot(0,0,az-sd*.09),w=(A1-A0)/(n-1)*r*1.25/44;spr(M.leaf,'leaf',[x,y,20],S.map((v,j)=>v*(j<3?w*u:j<6?.26*k:1)),{alpha:1,dim:.6});}
   leaf(sd,f,.62,.25*sd,u,22,q*.92);leaf(sd,f,-.62,-.25*sd,u,24,q);if(i===n-1)leaf(sd,f,0,0,u,25,q*.95);}}}
function special(s,t,fl){const tie=D.kind==='tie',CL=3.86,C0=4.02,TOP=5.98,RISE=6.14,LAND=6.95,wind=io(p(s,3.12,3.44)),chg=inn(p(s,3.46,CL)),born=D.per?p(s,4.85,5.25):p(s,2.82,3.14),st=out(p(s,CL,CL+.5)),rec=s>CL?Math.exp(-(s-CL)*6.5)*Math.cos((s-CL)*15):0,end=io(p(s,RISE,RISE+.68)),set=s>LAND?s-LAND:0,imp=s>CL?Math.exp(-(s-CL)*8):0;
 if(!tie){if(end>0)flat(1,null,[SX,262,2],520,520,0,.10*end*fl,[1,.60,.22]);wreath(SX,258,139,p(s,LAND-.45,LAND+.75),1.16,t,set);}
 if(tie){for(const sd of [1,-1]){const a=p(s,RISE+.10+(sd<0?.10:0),LAND+(sd<0?.02:-.08)),c=inn(a);if(a<=0)continue;const jr=set>0?.05*Math.exp(-set*9)*Math.cos(set*34)*sd:0,az=sd*.70+jr,x=SX+sd*L(150,0,c),y=L(-90,246,c),z=L(180,sd<0?14:9,c),S=rot(0,L(.5,0,c)*sd,az);flat(0,'sword_s',[x+3,y+7,z-5],52*1.2*2.2,312*1.2,az,.7*c);spr(M.sword,'sword',[x,y,z],S,{alpha:p(a,0,.2),sweep:set>.5?L(-1.5,1.5,p(set,.6,1.4)):-9});}
  if(set>0&&set<.5)flat(1,null,[SX,232,16],260,260,0,.8*Math.exp(-set*11),[1,.82,.55]);}
 for(const sd of [1,-1]){const mine=sd<0;let x=SX+sd*L(92,142,wind),y=336,k=.90,z=L(12,34,born),rz=sd*.16*wind,ry=.05*Math.sin(t*1.1+sd)-sd*.34*wind;x=L(x,SX+sd*55,chg);rz=L(rz,-sd*.15,chg);ry=L(ry,sd*.62,chg);
  if(s>CL){x=L(SX+sd*55,SX+sd*92,st)-sd*rec*6;rz=L(-sd*.15,sd*.05,st)+sd*rec*.09;ry=L(sd*.62,-sd*.10,st)+sd*rec*.30;z=34+Math.abs(rec)*16*(1-st);}
  if(end>0){x=L(x,SX+sd*(tie?90:55),end);y=L(y,tie?246:256,end);k=L(k,tie?.98:.80,end);rz=L(rz,tie?0:sd*.05,end);ry+=Math.sin(end*3.14)*.35*sd;z=L(z,40,end);if(set)k*=1-.03*Math.exp(-set*9)*Math.cos(set*28);}
  const up=tie?0:p(s,TOP-.1,TOP+.35),w=128*k,n=mine?'me':'opi';flat(0,'shield_s',[x+7,y+18,1],w*1.59,144*k*1.5,rz,.85*born);const S=rot(0,ry,rz).map(v=>v*k),b=S.slice(6);for(const d of [9,6,3])spr(M.shield,n,[x-b[0]*d,y-b[1]*d,z-b[2]*d],S,{alpha:born,dim:.16});
  spr(M.shield,n,[x,y,z],S,{alpha:born,mixA:mine?0:up,a2:mine?null:'opg_a',emis:.9*born*Math.exp(-Math.max(0,s-2.82)*4.5),sweep:!tie&&set>.9?L(-1.5,1.5,p(set,.95,1.9)):!tie&&s>TOP-.1&&s<RISE+.6?L(-1.5,1.5,p(s,TOP-.1,RISE+.5)):-9});}
 if(imp>.02)flat(1,null,[SX,330,60],620,620,0,.42*imp,[1,.72,.40]);
 if(!tie)coinM(SX,150,.92,LAND,s);}
function wordsS(s,dark){const tie=D.kind==='tie',C0=D.per?4.95:4.02,CL=D.per?4.98:3.86,STOP=D.per?6.4:tie?5.32:5.98,RISE=6.14,LAND=6.95,end=io(p(s,RISE,RISE+.68)),hush=1-.85*dark,v=Math.round(D.a*Math.pow(p(s,C0,STOP),.8)),pop=s>STOP?.10*Math.exp(-(s-STOP)*8):0;
 for(const [sd,n,nt] of [[-1,E.nm,E.sm],[1,E.no,E.so]]){put(n,SX+sd*L(92,80,end),L(430,514,end),1,p(s,CL-.05,CL+.15));nt.firstChild.textContent=v.toLocaleString('en-US');nt.firstChild.style.color=!tie&&s>STOP?'#f0d78f':'#f5f1e6';put(nt,SX+sd*L(92,80,end),L(470,550,end),L(1,.80,end)*(1+pop),p(s,C0-.12,C0+.1));}
 put(E.vs,SX,212,1,1-p(s,.05,.35));put(E.lab,SX,L(168,84,s>2?1:0),1,s<2?hush*(1-p(s,.3,.7)):p(s,3.42,3.82));put(E.h,SX,650,1,1-p(s,0,.22));
 const up=(e,y,at)=>{const u=out(p(s,at,at+.6));put(e,SX,y+12*(1-u),1,u);};up(E.title,tie?424:446,LAND+.18);up(E.line,534,LAND+.42);up(E.sub,634,LAND+.58);up(E.btn,756,LAND+.80);}
// ---- the week and the month: they open from Done on the day's result, on the same table. t = 0 is that tap.
const S0=20,LW=2.15,days=()=>D.days.length,mth=()=>D.per==='month',
 coinAt=i=>D.multi?S0+LW+.12+i*(days()<=3?.16:.06):mth()?S0+.40+i*.043:S0+.42+i*.18,
 slot=i=>{if(D.multi){const N=days(),g=N<=3?50:N<=6?42:29,q=i-(N-1)/2;return [SX+q*g,(N<=3?319:269)-Math.pow(q*g/165,2)*(N<=3?0:12),N<=3?.56:N<=6?.44:.33];}if(!mth())return [SX+(i-3)*47,376,.56];const n=days();if(D.look==='ring'){const a=-Math.PI/2+(i+.5)/n*Math.PI*2;return [SX+134*Math.cos(a),253+134*Math.sin(a),.335];}const r0=n>30?11:10,r=i<r0?0:1+Math.floor((i-r0)/10),c=r?(i-r0)%10:i,w=r?Math.min(10,n-r0-(r-1)*10):r0;return [SX+(c-(w-1)/2)*31,354+r*32,.36];};
function crownBig(x,y,k,s,t){const u=p(s,LAND_()-.62,LAND_());if(u<=0)return;const c=inn(u),st=s>LAND_()?s-LAND_():0,n='crownb',z=L(430,46,c),kk=k*(1-.05*Math.exp(-st*8)*Math.cos(st*26)*(st>0?1:0)),yy=L(y-190,y,c)+(st>0?-5*Math.exp(-st*7)*Math.abs(Math.sin(st*13)):0),ry=L(-1.5,0,out(u))+(st?.16*Math.sin(st*1.1):0),rx=L(-.5,-.05,c)+(st?.04*Math.sin(st*.9):0),R=rot(rx,ry,0),S=R.map(v=>v*kk);
 flat(0,'crownb_s',[x+5+(z-46)*.10,y+(16+(z-46)*.3)*k,3],222*1.5*kk,182*1.55*kk,0,.9*p(u,.3,1));for(let d=16;d>0;d-=2)spr(M.crown,n,[x-R[6]*d*kk,yy-R[7]*d*kk,z-R[8]*d*kk],S,{alpha:p(u,0,.2),dim:.20+.10*(16-d)/16});
 spr(M.crown,n,[x,yy,z],S,{alpha:p(u,0,.2),dim:1.08,sweep:st>.7?L(-1.5,1.5,p(st,.8,1.8)):-9});}
const LAND_=()=>S0+LW;
// several rivals: where each shield sits. Up to 3 in a row, 4 to 6 in rows of three, 7 to 12 in rows of four
const court=()=>D.look==='court';
const pm=i=>{const N=D.multi.length,m=mth();if(court()){if(N<=3)return N===3?[[78,318,.66],[201,392,.66],[324,318,.66]][i]:[SX+(i-(N-1)/2)*170,352,.70];const a=-Math.PI/2+i/N*Math.PI*2;return [SX+146*Math.cos(a),288+150*Math.sin(a),.37];}if(N<=3)return [SX+120*(i-(N-1)/2),466,.72];return grid(i,N<=6?[126,382,112,.50]:[84,372,90,.40]);};
function period(s,t,win,fl){const u=s-S0;const end=p(s,LAND_()-.4,LAND_()+.3);if(end>0&&win)flat(1,null,[SX,200,2],560,460,0,.13*end*fl,[1,.60,.22]);
 if(D.multi){const N=D.multi.length;D.multi.forEach((q,i)=>{const [x,y,k]=pm(i),a=out(p(u,.05+i*.24/N,.45+i*.24/N)),lost=q.v<D.a,dm=lost?p(u,LW-.55,LW-.25):0,up=q.s==='lost'||q.s==='shared'?p(u,LW-.55,LW-.1):0;shieldM('r'+i,x,y+14*(1-a),24,k,0,.05*Math.sin(t*1.1+i),0,a,{dim:1-.58*dm,mixA:up,a2:'g'+i+'_a'});if(q.s==='tie')crossed(x+54*k,y-54*k,N<=3?.50:.33,LAND_()+.15,s);else if(!lost)coinM(x+54*k,y-54*k,N<=3?.50:.30,LAND_()+.15,s,{dim:.95});});}
 if(!D.multi||(win&&D.multi.length<=3&&!court())){const n=days();for(let i=0;i<n;i++){const [x,y,k]=slot(i),a=p(u,.05+i*(mth()?.008:.03),.35+i*(mth()?.008:.03));if(D.days[i]&&s>coinAt(i))continue;if(a>0)spr(M.coin,'coin',[x,y,6],rot(0,0,0).map(v=>v*k),{alpha:.62*a,dim:.15});}
  for(let i=0;i<n;i++)if(D.days[i]){const [x,y,k]=slot(i);coinM(x,y,k,coinAt(i),s);}}
 if(!win&&D.multi){const e=io(p(u,.05,.5));shieldM('me',SX,(court()?192:D.multi.length>3?158:178)+14*(1-e),L(12,38,e),court()?.98:D.multi.length>3?.76:.86,0,.06*Math.sin(t*1.15),0,e,{});}
 if(win)crownBig(SX,D.multi?(court()?(D.multi.length>3?268:192):D.multi.length>3?168:180):(D.look==='ring'?247:mth()?202:206),D.multi?(court()?(D.multi.length>3?.62:.98):D.multi.length>3?.64:.80):D.look==='ring'?.84:1.02,s,t);
 else if(!D.multi){const e=io(p(s,LAND_()-.7,LAND_()-.1)),st=s>LAND_()?s-LAND_():0,k=1.12;const rg=D.look==='ring';shieldM('opi',SX,(rg?256:206)+16*(1-e),L(20,44,e),rg?.98:k,0,.10*Math.sin(st*1.1),0,e,{mixA:p(s,LAND_()-.3,LAND_()+.1),a2:'opg_a',sweep:st>.7?L(-1.5,1.5,p(st,.8,1.7)):-9});coinM(SX+(rg?58:66),rg?194:136,rg?.82:.92,LAND_(),s,{dim:.95});}}
function wordsP(s){const u=s-S0,N=days(),fm=v=>Math.round(v).toLocaleString('en-US');for(const e of [E.vs,E.h])e.style.opacity=0;
 if(!E.dl){if(D.multi&&D.multi.length>3&&!court()){const b=document.createElement('div');b.style.cssText='position:absolute;left:0;top:'+258+'px;width:402px;height:86px;background:radial-gradient(closest-side,rgba(62,48,28,.93) 40%,rgba(62,48,28,0));z-index:2;opacity:0';box.appendChild(b);E.bk=b;E.title.style.zIndex=4;}const mk=h=>{const d=document.createElement('div');d.style.cssText='position:absolute;left:0;top:0;white-space:nowrap;z-index:3;transform-origin:50% 50%';d.innerHTML=h;box.appendChild(d);return d;},nf='font-family:var(--display);font-weight:700;font-variant-numeric:lining-nums tabular-nums;text-shadow:0 2px 10px #000';
  E.dl=D.per==='week'&&!D.multi?[...'MTWTFSS'].map((c,i)=>mk(`<span style="font-size:12px;font-weight:600;color:${D.days[i]?'#d6b566':'#8f8570'};text-shadow:0 1px 6px #000">${c}</span>`)):[];
  E.mm=mk(`<span style="${nf};font-size:38px;color:#f0d78f"></span>`);E.rn=(D.multi||[]).map(q=>[mk(`<span style="font-size:14px;font-weight:600;text-shadow:0 1px 6px #000;display:block;overflow:hidden;text-overflow:ellipsis;max-width:${D.multi.length<=3?112:88}px">${q.n}</span>`),mk(`<span style="${nf};font-size:24px"></span>`)]);E.sub.firstChild.style.width='360px';}
 put(E.lab,SX,84,1,p(u,.05,.4));E.dl.forEach((e,i)=>put(e,slot(i)[0],412,1,p(u,.1+i*.03,.4+i*.03)));
 const run=k=>{let v=0;for(let i=0;i<N;i++)v+=k[i]*out(p(s,coinAt(i)-.12,coinAt(i)+.10));return v;},done=p(u,LW-.5,LW-.3);
 if(D.multi){const N3=D.multi.length<=3,f=out(p(u,.4,LW-.55));put(E.mm,SX,court()?(N3?302:338):N3?275:248,N3&&!court()?1:.9,p(u,.2,.5));E.mm.firstChild.textContent=fm(D.a*f);D.multi.forEach((q,i)=>{const [x,y,k]=pm(i),[e,m]=E.rn[i],lost=q.v<D.a&&done>.5,a=p(u,.2,.5);put(e,x,y+72*k+(N3?15:6),N3?1:.86,a);put(m,x,y+72*k+(N3?39:21),N3?1:.68,court()&&!N3?0:a);m.firstChild.textContent=fm(q.v*f);e.firstChild.style.color=lost?(court()?'#cdbf9d':'#a0957d'):'#e4d8bb';m.firstChild.style.color=lost?(court()?'#bdb092':'#8f8570'):'#f5f1e6';});for(const e of [E.nm,E.no,E.sm,E.so,E.line])e.style.opacity=0;}
 else if(D.nototals){for(const e of [E.nm,E.no,E.sm,E.so,E.line])e.style.opacity=0;}else{const A=run(D.sa),B=run(D.sb),win=D.win,yn=D.look==='ring'?446:mth()?478:468;for(const [sd,n,nt,v] of [[-1,E.nm,E.sm,A],[1,E.no,E.so,B]]){const w=(sd<0)===win,lost=!w&&done>.5,a=p(u,.15,.5);put(n,SX+sd*80,yn,1,a);put(nt,SX+sd*80,yn+36,.80,a);nt.firstChild.textContent=fm(v);nt.firstChild.style.color=w&&done>.5?(win?'#f0d78f':'#f5f1e6'):lost?'#978c76':'#f5f1e6';n.style.color=lost?'#9c917a':'#d9ccae';}put(E.line,SX,yn+20,1,p(u,.3,.6));}
 const up=(e,y,at)=>{const q=out(p(s,at,at+.6));put(e,SX,y+12*(1-q),1,q);},Z=LAND_();if(E.bk)E.bk.style.opacity=p(s,Z,Z+.3);up(E.title,court()?532:D.multi?(D.multi.length>3?300:368):(D.look==='ring'?(D.nototals?510:548):mth()?572:562),Z+.15);up(E.sub,court()?610:D.multi&&D.multi.length>3?668:D.multi?630:D.look==='ring'?(D.nototals?600:616):mth()?632:634,Z+.38);up(E.btn,756,Z+.55);}
// v5: same scene, tightened. NEW = seconds after the tap, OLD = the matching moment in v4. Quiet stretches shrink, the burst and the clash keep their speed.
const NEW=[0,.80,1.65,2.02,2.87,3.02,3.52,3.68,4.10,4.18,4.72,5.05,5.45],OLD=[0,1.38,2.33,2.72,3.86,4.02,4.86,5.32,5.98,6.14,6.95,7.62,8.35];
const DL=NEW.slice(1).map((x,i)=>(OLD[i+1]-OLD[i])/(x-NEW[i])),MS=NEW.map((_,i)=>i===0?DL[0]:i===NEW.length-1?1:2/(1/DL[i-1]+1/DL[i]));
const warp=s=>{if(s<=0)return s;const n=D.multi?5:NEW.length-1;if(s>=NEW[n])return OLD[n]+s-NEW[n];let i=0;while(s>NEW[i+1])i++;const h=NEW[i+1]-NEW[i],u=(s-NEW[i])/h,u2=u*u,u3=u2*u;return (2*u3-3*u2+1)*OLD[i]+(u3-2*u2+u)*h*MS[i]+(3*u2-2*u3)*OLD[i+1]+(u3-u2)*h*MS[i+1];};
// lets go of the graphics memory
function free(){run++;const x=gl&&gl.getExtension('WEBGL_lose_context');if(x)x.loseContext();if(cv){cv.width=cv.height=1;cv.remove();}gl=cv=null;T={};E={};M={};P={};FB={};for(const k in made)delete made[k];D=null;}
// When to buzz, in seconds from the tap, and how long until the buttons are in.
function beats(){const o=[],end=D.win||D.kind==='shared'?'win':'loss',taps=l=>{let q=-1;for(const t of l.sort((a,b)=>a-b))if(t-q>=.08){o.push([t,'tap']);q=t;}};let len;
 if(D.per){if(!pair())taps((D.multi&&(court()||D.multi.length>3)?[]:D.days).map((v,i)=>v?coinAt(i)-S0:-1).filter(t=>t>=0));if(pair())o.push([LW,D.kind==='tie'?'medium':'win']);else{if(D.win)o.push([LW,'sealHeavy']);o.push([LW+(D.win?.15:0),end]);}len=3.6;}
 else{o.push([0,'tap'],[.80,'sealHeavy'],[2.87,'medium']);if(D.multi){taps(order().map(i=>when(D.multi[i].v)-1));o.push([ENDm()-.9,end]);len=6;}else{o.push([D.kind==='tie'||D.kind==='shared'?3.68:3.52,'tap'],[4.72,D.kind==='tie'?'medium':end]);len=5.5;}}
 return {list:o.sort((a,b)=>a[0]-b[0]),len};}
return {build,next,lite,free,beats,lost:()=>!gl||gl.isContextLost(),draw:t=>D.per?draw(TAP+S0+t):draw(TAP+warp(t-TAP)),TAP};})();
