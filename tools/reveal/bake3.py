import sys,re
src=open('bake.py').read();exec(src[:src.index("shield('me'")])
from PIL import ImageDraw,ImageFont
COL={'oxblood':[(104,10,28),(30,2,8)],'copper':[(158,78,26),(56,24,6)],'sapphire':[(34,78,168),(8,22,60)],'emerald':[(20,104,62),(4,34,20)],'amethyst':[(92,44,132),(30,10,48)],'slate':[(72,82,98),(20,24,32)],'pink':[(170,54,100),(58,12,34)]}
RIV=[('Katie','lion','sapphire'),('Sam','wolf','emerald'),('Jess','bear','copper'),('Alex','stag','amethyst'),('Ben','moon','slate'),('Priya','serpent','pink'),('Marcus','flame','oxblood'),('Nina','eagle','sapphire'),('Theo','tower','copper'),('Luis','compass','emerald'),('Ivy','swords','amethyst'),('Omar','bear','slate')]
if __name__=='__main__' and sys.argv[1]=='crest':
    a,b=map(int,sys.argv[2].split('/'))
    for i,(n,e,c) in enumerate(RIV):
        if i%b!=a:continue
        shield(f'r{i}','em_'+e,COL[c],(176,172,168),.34);R=np.random.default_rng(11);shield(f'g{i}','em_'+e,COL[c],(255,205,112),.27)
        for p in 'rg':
            for k in 'anm':
                f=f'tex/{p}{i}_{k}.png';im=Image.open(f);im.resize((384,432),Image.LANCZOS).save(f)
if __name__=='__main__' and sys.argv[1]=='sheet':
    n=int(sys.argv[2]);s2=open('bake2.py').read();s2=s2[s2.rindex("if which=='sheetm'"):]
    s2=s2.replace("sheetm",f"sheet{n}").replace("WEDNESDAY'S BATTLE","WEDNESDAY'S BATTLES")
    i=s2.index("    T('You'");j=s2.index("    ml=Image.open");NM="".join
    lay=[(201,186 if n<=3 else 168,.90 if n<=3 else .74,'me','You')]+([(81+120*k,470,.74,f'r{k}',RIV[k][0]) for k in range(3)] if n<=3 else [(75+84*(k%4),358+92*(k//4),.40,f'r{k}',RIV[k][0]) for k in range(12)])
    s2=s2[:i]+f"    LAY={lay!r}\n    for X_,Y_,k_,_,nm_ in LAY[1:]:T(nm_,X_,Y_+72*k_+(13 if {n}<=3 else 8),15 if {n}<=3 else 10.5)\n"+s2[j:]
    s2=s2.replace("T(\"WEDNESDAY'S BATTLES\",201,143,14.5,2.4)","T(\"WEDNESDAY'S BATTLES\",201,%d,14.5,2.4)"%(606 if n<=3 else 626)).replace(",163),(201+sg*92,163)",",%d),(201+sg*92,%d)"%((584,584) if n<=3 else (604,604))).replace("Q(201,163)","Q(201,%d)"%(584 if n<=3 else 604)).replace("(yy2-150)/24","(yy2-%d)/24"%(598 if n<=3 else 618))
    s2=re.sub(r"for nm,X in \(\('me',109\),\('opi',293\)\):","for X,Y,kk,nm,_ in LAY:",s2).replace("128*.90*1.032/1.04","128*kk*1.02/1.04").replace("144*.90*1.032/1.04","144*kk*1.02/1.04").replace("int((336*1.0-99.7)/1.04*sc)-6","int((Y-99.7)/1.04*sc)")
    which=f'sheet{n}';exec(open('bake2.py').read().split("which=sys.argv[1]")[0].split("exec(src[:src.index('# ---- shields')])")[1]);exec(s2)
