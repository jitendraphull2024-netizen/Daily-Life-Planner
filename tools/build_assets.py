"""App icon and three original alarm sounds."""
import os,json,math,wave,struct,subprocess
from PIL import Image,ImageDraw
A="App/Assets.xcassets"; os.makedirs(A+"/AppIcon.appiconset",exist_ok=True); os.makedirs(A+"/AccentColor.colorset",exist_ok=True)
n=1024;im=Image.new("RGB",(n,n));p=im.load()
for y in range(n):
    f=y/n
    for x in range(n): p[x,y]=(int(62-28*f),int(24-6*f),int(66-26*f))
d=ImageDraw.Draw(im)
for i,(c,o) in enumerate([((255,92,58),190),((255,176,0),0)]):
    t=190+o; s=1-i*0
    d.polygon([(150+o*.38,t),(350+o*.2,t),(512,t+330-o*.35),(674-o*.2,t),(874-o*.38,t),(512,t+620-o*.9)],fill=c)
im.save(A+"/AppIcon.appiconset/icon.png")
info={"author":"xcode","version":1}
json.dump({"images":[{"filename":"icon.png","idiom":"universal","platform":"ios","size":"1024x1024"}],"info":info},open(A+"/AppIcon.appiconset/Contents.json","w"))
json.dump({"colors":[{"idiom":"universal","color":{"color-space":"srgb","components":{"red":"1.0","green":"0.69","blue":"0.0","alpha":"1.0"}}}],"info":info},open(A+"/AccentColor.colorset/Contents.json","w"))
json.dump({"info":info},open(A+"/Contents.json","w"))
R=22050
def render(name,notes,step,wavef,secs=24):
    N=R*secs;b=[0.0]*N;k=0;i=0
    while i<N:
        f=notes[k%len(notes)]; L=int(R*step)
        if f:
            for j in range(min(L,N-i)):
                t=j/R; e=min(1,j/200)*math.exp(-t*(3/step)); b[i+j]+=wavef(f,t)*e
        i+=L;k+=1
    m=max(map(abs,b)); w=wave.open(f"/tmp/{name}.wav","wb"); w.setnchannels(1);w.setsampwidth(2);w.setframerate(R)
    w.writeframes(b"".join(struct.pack("<h",int(x/m*30000*min(1,.35+i/(R*8)))) for i,x in enumerate(b))); w.close()
    subprocess.run(["ffmpeg","-y","-loglevel","error","-i",f"/tmp/{name}.wav","-c:a","adpcm_ima_qt",f"App/Resources/{name}.caf"],check=True)
s=math.sin;T=2*math.pi
bell=lambda f,t:s(T*f*t)+.5*s(T*f*2.76*t)*math.exp(-6*t)
sq=lambda f,t:(1 if s(T*f*t)>0 else -1)*.6+.4*s(T*f*t)
dhol=lambda f,t:s(T*(f+f*1.5*math.exp(-30*t))*t)+(.35*s(T*1900*t)*math.exp(-60*t))
render("bossfight",[220,0,220,262,0,262,330,294,220,0,220,349,0,330,294,262],.17,sq)
render("dhol",[90,0,180,180,90,0,180,0,90,90,180,0,90,180,180,180],.16,dhol)
render("sunrise",[523,659,784,1047,784,659,587,784,988,1175,988,784],.34,bell)
