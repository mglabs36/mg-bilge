"""Üç boyutlu dünyanın kelime verisi, harf çizgileri ve yazı tipleri: Dunya klasöründe çalıştırılır."""
import json, random, itertools, base64, subprocess, collections
from fontTools.ttLib import TTFont
from fontTools.pens.recordingPen import DecomposingRecordingPen
random.seed(12)
d=json.load(open("../Bilge/Resources/temel.json"))
lvl={}
cat={}
for g in d["words"]:
    for w in g["words"].split(): lvl[w]=min(lvl.get(w,9),g["level"]); cat[w]=g["category"]
allw=set(lvl)|set(d["accepted"].split())
mean={m["word"]:m for m in d["meanings"]}
def form(L):
    c=collections.Counter(L)
    return [w for w in allw if 3<=len(w)<=len(L) and not collections.Counter(w)-c]
cand=[w for w in lvl if len(w)==7 and lvl[w]<=2]; random.shuffle(cand)
scored=[]
for w in cand:
    if len(set(w))<6: continue
    f=form(w); easy=[x for x in f if lvl.get(x,9)<=2]; four=[x for x in easy if len(x)>=4]
    if len(easy)>=14 and len(four)>=7: scored.append((len(easy)+2*len(four)+3*sum(x in mean for x in easy),w,f,easy))
scored.sort(reverse=True); print(len(scored),[(s[1],len(s[3]),len(s[2])) for s in scored[:40]])
sets=[];used=[]
for s,w,f,e in scored:
    if any(len(set(w)&set(u))>=6 for u in used): continue
    used.append(w); sets.append({"h":w,"k":sorted(f,key=lambda x:(len(x),x)),"b":sorted([x for x in e],key=lambda x:(len(x),x))})
    if len(sets)==40: break
print(len(sets),used)
need={x for s in sets for x in s["b"] if x in mean}
sor=[m for m in d["meanings"] if m["level"]<=2 and 3<=len(m["word"])<=9 and len(m["text"])<=70]; random.shuffle(sor)
by=collections.defaultdict(list)
for m in sor: by[m["category"]].append(m["word"])
Q=[]
for m in sor[:160]:
    o=random.sample([x for x in by[m["category"]] if x!=m["word"]],2); Q.append([m["text"],m["word"],*o])
F="/usr/share/fonts/truetype/google-fonts/ofl/archivoblack/ArchivoBlack-Regular.ttf"
f=TTFont(F); gs=f.getGlyphSet(); cm=f.getBestCmap(); A="ABCÇDEFGĞHIİJKLMNOÖPRSŞTUÜVYZÂÎÛ0123456789"; print("eksik",[c for c in A if ord(c) not in cm]); U=f["OS/2"].sCapHeight or 1400
glyph={}
for ch in A:
    p=DecomposingRecordingPen(gs); gs[cm[ord(ch)]].draw(p); cs=[];cur=[]
    def q(a,b,c,n=5): return [((1-t)**2*a[0]+2*t*(1-t)*b[0]+t*t*c[0],(1-t)**2*a[1]+2*t*(1-t)*b[1]+t*t*c[1]) for t in [i/n for i in range(1,n+1)]]
    for op,a in p.value:
        if op=="moveTo": cur=[a[0]]
        elif op=="lineTo": cur.append(a[0])
        elif op=="qCurveTo":
            pts=list(a)
            for i in range(len(pts)-1):
                b=pts[i]; c=pts[i+1] if i==len(pts)-2 else ((pts[i][0]+pts[i+1][0])/2,(pts[i][1]+pts[i+1][1])/2)
                cur+=q(cur[-1],b,c)
        elif op=="curveTo":
            a0=cur[-1]; 
            for i in range(1,6):
                t=i/5; cur.append(tuple((1-t)**3*a0[k]+3*t*(1-t)**2*a[0][k]+3*t*t*(1-t)*a[1][k]+t**3*a[2][k] for k in(0,1)))
        elif op in("closePath","endPath"):
            c=[]
            for x,y in cur:
                r=(round(x/U,3),round(y/U,3))
                if not c or r!=c[-1]: c.append(r)
            if c[0]==c[-1]: c.pop()
            cs.append([v for xy in c for v in xy])
    glyph[ch]=[round(gs[cm[ord(ch)]].width/U,3),cs]
subprocess.run(["pyftsubset",F,"--text="+A+A.lower()+"abcçdefgğhıijklmnoöprsştuüvyz0123456789 .,:;!?'\"-+×%/()’","--flavor=woff","--output-file=f.woff"],check=True)
b=base64.b64encode(open("f.woff","rb").read()).decode()
five={w for w in allw if len(w)==5}|set(x for x in (d["guesses"].split() if isinstance(d["guesses"],str) else d["guesses"]) if len(x)==5)
kapi=[m["word"] for m in d["meanings"] if len(m["word"])==5 and m["level"]<=2 and not set(m["word"])-set("abcçdefgğhıijklmnoöprsştuüvyz")]; random.shuffle(kapi)
for w in kapi: need.add(w)
def cift(L): 
    o=[]
    for p in L:
        a,b=(p["a"],p["b"]) if isinstance(p,dict) else p[:2]
        if len(a)<=8 and len(b)<=7 and " " not in a+b and lvl.get(a,9)<=2 and lvl.get(b,9)<=2: o.append([a,b])
    return o
es,zit=cift(d["synonyms"]),cift(d["antonyms"]); print("çift",len(es),len(zit),"kapı",len(kapi),"tahmin",len(five))
ALF=set("abcçdefgğhıijklmnoöprsştuüvyz"); import glob
son={}
for p in sorted(glob.glob("../content/packs/*.json")): q=json.load(open(p)); son[q["id"]]=q
ZK=[];gor=set()
def zk(L,ad):
    for m in L:
        w=m["word"]
        if 3<=len(w)<=8 and not set(w)-ALF and len(m["text"])<=58 and w not in gor: gor.add(w); ZK.append([m["text"],w,ad])
for q in son.values(): zk([m for m in q["meanings"]],q["title"])
zk([m for m in d["meanings"] if m["level"]>=2],"genel"); print("zor tanım",len(ZK),collections.Counter(x[2] for x in ZK).most_common(5))
for q in son.values():
    d["synonyms"]+=q.get("synonyms",[]); d["antonyms"]+=q.get("antonyms",[])
es,zit=cift(d["synonyms"]),cift(d["antonyms"])
def tek(L):
    o=[];g=set()
    for a,b in L:
        if a not in g and b not in g: g|={a,b}; o.append([a,b])
    return o
es,zit=tek(es),tek(zit); print("çift2",len(es),len(zit))
tum=sorted(w for w in allw|gor if 3<=len(w)<=9 and not set(w)-ALF); botw=sorted(w for w in lvl if lvl[w]<=2 and 3<=len(w)<=8 and cat[w]!="zarf" and not set(w)-ALF); print("zincir",len(tum),len(botw))
EK={"zorKisa":ZK,"tum":" ".join(tum),"dev":" ".join(botw),"es":es,"zit":zit,"kapi":kapi,"bes":"".join(sorted(five)),"kisa":[[m["text"],m["word"]] for m in sor if len(m["word"])<=7 and len(m["text"])<=52]}
open("veri.js","w").write("// Bilge kelime verisi ve harf çizgileri (Archivo Black, SIL OFL 1.1)\nconst VERI="+json.dumps({"setler":sets,"anlam":{w:mean[w]["text"] for w in sorted(need)},"soru":Q,"harf":glyph,**EK},ensure_ascii=False,separators=(",",":"))+";\n")
open("font.css","w").write("@font-face{font-family:Tas;font-display:block;src:url(data:font/woff;base64,"+b+") format('woff')}\n")
FS="/usr/share/fonts/truetype/google-fonts/ofl/firasans/FiraSans-SemiBold.ttf"
subprocess.run(["pyftsubset",FS,"--text="+A+A.lower()+"abcçdefgğhıijklmnoöprsştuüvyzqwxQWX0123456789 .,:;!?'\"-+×%/()’…‹›","--layout-features=kern,liga,tnum,lnum","--flavor=woff","--output-file=f2.woff"],check=True)
open("font.css","a").write("@font-face{font-family:Yazi;font-display:block;src:url(data:font/woff;base64,"+base64.b64encode(open("f2.woff","rb").read()).decode()+") format('woff')}\n")
