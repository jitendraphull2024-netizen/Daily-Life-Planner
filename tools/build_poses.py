"""Builds App/Resources/poses.json and a preview sheet.
Frame: hipX,hipY,torsoDeg, handL(x,y), handR(x,y), footL(x,y), footR(x,y). Units 0-100, y down, floor 90.
torsoDeg: direction hip->shoulder, 180=up, 90=right. Limbs are solved with 2-bone IK at runtime."""
import json, math, sys
G=88
P={}
def pose(k,view,frames,arm=-1,leg=1,dur=1.1,db=0,prop=None):
    P[k]=dict(view=view,frames=frames,arm=arm,leg=leg,dur=dur,db=db,prop=prop or "")
S=[50,52,180, 53,51,49,51, 50,G,50,G]
F=[50,52,180, 38,50,62,50, 44,G,56,G]
# side view (faces right); arm bend -1 = elbow behind, leg bend 1 = knee forward
pose("squat","side",[S,[40,70,150, 74,48,74,50, 50,G,50,G]])
pose("goblet","side",[[50,52,180,60,36,60,38,50,G,50,G],[40,70,155,60,50,60,52,50,G,50,G]],db=1)
pose("jumpsquat","side",[[40,68,150,72,52,72,54,50,G,50,G],[50,38,180,46,40,46,42,50,75,50,75],[50,52,180,53,51,49,51,50,G,50,G]],dur=.55)
pose("lunge","side",[[50,52,180,56,47,48,47,50,G,50,G],[46,68,176,52,60,44,60,24,G,58,G]],dur=1.2)
pose("dblunge","side",[[50,52,180,52,52,49,52,50,G,50,G],[46,68,176,48,68,45,68,24,G,58,G]],dur=1.2,db=2)
pose("splitsquat","side",[[46,58,176,48,58,45,58,22,76,58,G],[44,70,170,48,70,45,70,20,76,58,G]],dur=1.3,db=2,prop="bench")
pu=[[46,73,113,70,G,70,G,12,G,12,G],[48,81,99,70,G,70,G,12,G,12,G]]
pose("pushup","side",pu,dur=1.1)
pose("kneepushup","side",[[42,76,120,64,G,64,G,9,79,9,79],[43,81,104,64,G,64,G,10,78,10,78]],leg=1)
pose("pike","side",[[44,57,62,70,G,70,G,24,G,24,G],[44,57,40,68,G,68,G,24,G,24,G]],dur=1.3)
pose("plank","side",[[46,77,103,74,G,74,G,10,G,10,G],[46,76,103,74,G,74,G,10,G,10,G]],dur=1.6,arm=-1)
pose("climber","side",[[46,71,112,69,G,69,G,56,84,12,G],[46,71,112,69,G,69,G,12,G,56,84]],dur=.35)
pose("bear","side",[[42,66,96,66,G,66,G,32,G,36,G],[42,63,98,66,G,66,G,34,G,34,G]],dur=.8)
pose("burpee","side",[S,[38,72,120,62,G,62,G,48,G,48,G],pu[0],[38,72,120,62,G,62,G,48,G,48,G],[50,40,180,55,8,53,8,50,76,50,76]],dur=.5)
pose("inchworm","side",[S,[42,55,40,60,G,58,G,40,G,40,G],pu[0]],dur=1.0)
pose("hinge","side",[[50,52,180,54,51,54,52,50,G,50,G],[40,56,105,62,72,62,74,50,G,50,G]],db=1,dur=1.3)
pose("swing","side",[[40,57,115,50,62,50,64,50,G,50,G],[50,52,182,74,30,74,32,50,G,50,G]],db=1,dur=.65)
pose("row","side",[[42,56,112,64,71,64,73,50,G,50,G],[42,56,112,52,56,52,58,50,G,50,G]],db=1,dur=.9)
pose("onearmrow","side",[[42,58,103,68,70,64,78,26,G,50,G],[42,58,103,68,70,48,60,26,G,50,G]],db=1,dur=.9,prop="benchR")
pose("rearfly","side",[[42,56,108,64,72,64,74,50,G,50,G],[42,56,108,58,38,58,40,50,G,50,G]],db=2,dur=1)
pose("superman","side",[[46,85,92,94,84,94,86,10,86,10,87],[46,85,105,90,62,90,64,12,74,12,76]],dur=1.2,arm=1)
pose("wsuper","side",[[46,85,95,92,82,92,84,10,87,10,87],[46,85,106,74,64,74,66,10,83,10,84]],dur=1.2,arm=1)
pose("bridge","side",[[46,84,-90,45,86,45,87,70,G,70,G],[48,70,-62,49,84,49,85,70,G,70,G]],dur=1.1,leg=1)
pose("deadbug","side",[[50,84,-90,26,60,26,62,66,62,66,64],[50,84,-90,6,76,26,62,66,62,85,80]],dur=1.2)
pose("hollow","side",[[50,83,-103,2,68,2,70,86,74,86,75],[50,84,-100,2,70,2,72,86,78,86,79]],dur=1.4)
pose("crunch","side",[[50,84,-92,30,78,30,79,68,G,68,G],[50,84,-125,42,64,42,66,68,G,68,G]],dur=1.0)
pose("legraise","side",[[46,84,-90,45,86,45,87,82,80,82,81],[46,84,-90,45,86,45,87,52,48,53,48]],dur=1.3)
pose("floorpress","side",[[52,84,-90,28,62,28,62,72,G,72,G],[52,84,-90,28,72,28,72,72,G,72,G]],db=1,arm=-1,dur=1.1)
pose("pullover","side",[[52,84,-90,26,60,26,60,72,G,72,G],[52,84,-90,6,76,6,76,72,G,72,G]],db=1,arm=1,dur=1.4)
pose("triext","side",[[50,52,180,52,3,52,3,50,G,50,G],[50,52,180,42,20,42,20,50,G,50,G]],db=1,arm=1,dur=1)
pose("highknees","side",[[50,52,178,60,34,42,46,62,70,50,G],[50,52,178,42,46,60,34,50,G,62,70]],dur=.3)
pose("shadowbox","side",[[48,54,172,60,32,60,34,38,G,58,G],[50,54,166,78,30,60,34,38,G,58,G],[48,54,172,60,32,60,34,38,G,58,G],[50,54,164,60,32,80,29,38,G,58,G]],dur=.28)
pose("renegade","side",[pu[0],[46,73,113,70,G,60,72,12,G,12,G]],db=2,dur=.9)
pose("calf","side",[S,[51,47,180,54,46,50,46,50,83,50,83]],dur=.8)
pose("vacuum","side",[S,[50,51.5,181,53,50.5,49,50.5,50,G,50,G]],dur=2.5)
pose("childpose","side",[[36,78,72,82,G,82,G,39,86,39,86],[36,79,76,84,G,84,G,39,86,39,86]],dur=2.5)
# front view: L is screen-left; elbows and knees bend outward
pose("jack","front",[F,[50,50,180,30,7,70,7,34,86,66,86]],dur=.4,arm=1)
pose("skater","front",[[36,60,168,50,58,26,48,30,G,14,78],[64,60,192,74,48,50,58,86,78,70,G]],dur=.55)
pose("press","front",[[50,52,180,35,24,65,24,44,G,56,G],[50,52,180,42,3,58,3,44,G,56,G]],db=2,dur=1.1)
pose("lateral","front",[[50,52,180,39,50,61,50,44,G,56,G],[50,52,180,19,28,81,28,44,G,56,G]],db=2,dur=1.2)
pose("curl","front",[[50,52,180,38,51,62,51,44,G,56,G],[50,52,180,38,30,62,30,44,G,56,G]],db=2,dur=1.1)
pose("thruster","front",[[50,68,180,37,40,63,40,38,G,62,G],[50,52,180,42,3,58,3,44,G,56,G]],db=2,dur=.8)
pose("carry","front",[[49,52,179,37,51,61,51,44,G,56,82],[51,52,181,39,51,63,51,44,82,56,G]],db=2,dur=.45)
pose("snowangel","front",[[50,52,180,38,50,62,50,46,G,54,G],[50,52,180,24,24,76,24,46,G,54,G],[50,52,180,40,3,60,3,46,G,54,G]],dur=.9)
pose("towelrow","front",[[50,52,180,40,3,60,3,44,G,56,G],[50,52,180,34,26,66,26,44,G,56,G]],dur=1.1)
pose("pullup","front",[[50,57,180,36,8,64,8,46,85,54,85],[50,40,180,36,8,64,8,46,69,54,69]],dur=1.4,prop="bar")
pose("upright","front",[[50,52,180,45,50,55,50,44,G,56,G],[50,52,180,45,30,55,30,44,G,56,G]],db=2,dur=1.1)
pose("march","side",[[50,52,180,58,42,44,50,60,74,50,G],[50,52,180,44,50,58,42,50,G,60,74]],dur=.5)
json.dump(P,open("App/Resources/poses.json","w"),separators=(",",":"))

from PIL import Image,ImageDraw
T,UA,FA,TH,SH=25,13,12,19,18
def ik(a,t,l1,l2,b):
    dx,dy=t[0]-a[0],t[1]-a[1]; d=math.hypot(dx,dy) or .01; m=min(d,l1+l2-.01); m=max(m,abs(l1-l2)+.01)
    base=math.atan2(dy,dx); c=(l1*l1+m*m-l2*l2)/(2*l1*m); A=math.acos(max(-1,min(1,c)))
    ang=base-b*A
    j=(a[0]+l1*math.cos(ang),a[1]+l1*math.sin(ang)); e=(a[0]+m*math.cos(base),a[1]+m*math.sin(base))
    return j,e,d-(l1+l2)
def draw(d,ox,oy,s,p,f,name,i):
    f=list(f); r=math.radians(f[2]); hip=(f[0],f[1]); sh=(hip[0]+T*math.sin(r),hip[1]+T*math.cos(r)); hd=(hip[0]+(T+8)*math.sin(r),hip[1]+(T+8)*math.cos(r))
    fr=p["view"]=="front"; sw,hw=(8,4) if fr else (0,0)
    def ln(a,b,c,w): d.line([(ox+a[0]*s,oy+a[1]*s),(ox+b[0]*s,oy+b[1]*s)],fill=c,width=w)
    for side,(hx,hy,fx,fy) in enumerate([(f[3],f[4],f[7],f[8]),(f[5],f[6],f[9],f[10])]):
        sg=-1 if side==0 else 1; col=(150,90,90) if side==0 else (255,170,0)
        ab=p["arm"] if not fr else -sg*-1; lb=p["leg"] if not fr else sg
        a=(sh[0]+sg*sw,sh[1]); h=(hip[0]+sg*hw,hip[1])
        j,e,o=ik(a,(hx,hy),UA,FA,ab); ln(a,j,col,4); ln(j,e,col,4)
        if o>3: print("arm short",name,i,side,round(o,1))
        j,e,o=ik(h,(fx,fy),TH,SH,lb); ln(h,j,col,5); ln(j,e,col,5)
        if o>3: print("leg short",name,i,side,round(o,1))
    ln(hip,sh,(255,220,150),6)
    if fr: ln((sh[0]-sw,sh[1]),(sh[0]+sw,sh[1]),(255,220,150),6)
    q=5.5*s; c=(ox+hd[0]*s,oy+hd[1]*s); d.ellipse([c[0]-q,c[1]-q,c[0]+q,c[1]+q],fill=(255,220,150))
    d.line([(ox,oy+90*s),(ox+100*s,oy+90*s)],fill=(90,70,100))
cells=[(k,i,f) for k,p in P.items() for i,f in enumerate(p["frames"])]
s=1.25;W=10;im=Image.new("RGB",(W*130,(len(cells)//W+1)*132),(34,19,38));d=ImageDraw.Draw(im)
for n,(k,i,f) in enumerate(cells):
    ox,oy=n%W*130,n//W*132; draw(d,ox,oy+10,s,P[k],f,k,i); d.text((ox+3,oy+1),f"{k} {i}",fill="white")
im.save("/tmp/poses.png"); print(len(P))
