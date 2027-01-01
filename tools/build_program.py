"""Builds App/Resources/program.json (exercises + phases)."""
import json
X=[]
def ex(id,name,pose,unit,muscle,cues,vibe,db=0,low=None,side=False):
    X.append(dict(id=id,name=name,pose=pose,unit=unit,muscle=muscle,cues=cues,vibe=vibe,db=db,low=low,perSide=side))
r,t="reps","time"
ex("march","March It Out","march",t,"Warm-up",["Knees to hip height","Swing the opposite arm"],"Loading screen, but for your legs.")
ex("inchworm","Inchworm Walkout","inchworm",r,"Shoulders, hamstrings",["Soft knees on the way down","Brace before your hips drop"],"Walk like the floor owes you money.")
ex("squat","Bodyweight Squat","squat",r,"Quads, glutes",["Sit back and down, heels planted","Knees track over toes"],"Sit on the chair that isn't there. Classic betrayal.")
ex("jumpsquat","Jump Squat","jumpsquat",r,"Quads, power",["Land softly, toes then heels","Reset before the next one"],"Your downstairs neighbour is also doing cardio now.",low="squat")
ex("lunge","Reverse Lunge","lunge",r,"Glutes, quads",["Step back, drop straight down","Push through the front heel"],"Propose to your future self.",side=True)
ex("pushup","Push-up","pushup",r,"Chest, triceps",["Body in one straight line","Elbows about 45 degrees out"],"Push the planet away. It's clingy.",low=None)
ex("kneepushup","Knee Push-up","kneepushup",r,"Chest, triceps",["Hips in line with shoulders and knees","Chest reaches the floor"],"Everyone's origin story starts here.")
ex("pike","Pike Push-up","pike",r,"Shoulders",["Hips high, like an upside-down V","Head goes forward of your hands"],"Upside-down V now, right-way-up V later.",low="kneepushup")
ex("plank","Plank","plank",t,"Deep core",["Squeeze glutes, ribs down","Breathe, don't hold it"],"30 seconds here is one business week.")
ex("climber","Mountain Climber","climber",t,"Core, cardio",["Hips low, hands under shoulders","Drive knees, stay quiet on your feet"],"Climbing a mountain that goes nowhere. Relatable.",low="deadbug")
ex("bear","Bear Hover","bear",t,"Core, shoulders",["Knees an inch off the floor","Back flat like a table"],"Look calm. Suffer privately.")
ex("burpee","Burpee","burpee",r,"Everything",["Step back if jumping is too much","Exhale on the way up"],"Invented by a man named Burpee. We have questions.",low="inchworm")
ex("jack","Jumping Jack","jack",t,"Cardio",["Light feet","Arms all the way up"],"PE class flashback, minus the whistle.",low="march")
ex("highknees","High Knees","highknees",t,"Cardio, hip flexors",["Stay tall","Quick, light steps"],"Run like the last metro is leaving.",low="march")
ex("skater","Skater Bound","skater",t,"Glutes, balance",["Push sideways off one leg","Stick each landing"],"Ice optional. Drama mandatory.",low="lunge30")
ex("lunge30","Flow Lunges","lunge",t,"Glutes, quads",["Alternate legs","Keep it smooth"],"Low impact, high sass.")
ex("shadowbox","Shadow Boxing","shadowbox",t,"Cardio, shoulders",["Rotate from the hips","Hands snap back to your face"],"Fight your procrastination. It fights dirty.")
ex("bridge","Glute Bridge","bridge",r,"Glutes",["Squeeze at the top for one second","Don't arch your lower back"],"The antidote to eight hours of chair.")
ex("deadbug","Dead Bug","deadbug",t,"Deep core",["Press lower back into the floor","Opposite arm and leg, slowly"],"Looks silly. Builds abs. Fair trade.")
ex("hollow","Hollow Hold","hollow",t,"Abs",["Lower back glued down","Bend knees if your back lifts"],"Become the banana.")
ex("crunch","Slow Crunch","crunch",r,"Abs",["Curl ribs to hips","Three seconds down"],"Fold like your laundry should be.")
ex("legraise","Leg Raise","legraise",r,"Lower abs",["Lower only as far as your back stays flat","No swinging"],"Gravity versus you. Round one.")
ex("superman","Superman Lift","superman",r,"Lower back, glutes",["Lift chest and legs together","Look at the floor"],"Cape sold separately.")
ex("wsuper","Prone W Raise","wsuper",r,"Upper back, rear delts",["Elbows to back pockets","Pinch shoulder blades"],"Deleting laptop posture, one W at a time.")
ex("wallangel","Wall Angels","snowangel",r,"Upper back, posture",["Lower back and wrists stay on the wall","Move slowly"],"Harder than it looks. So are you.")
ex("towelpull","Towel Pulldown","towelrow",r,"Lats, upper back",["Pull the towel apart the whole time","Drag elbows down to your ribs"],"Your towel finally has a career.")
ex("backpackrow","Backpack Row","row",r,"Lats, mid back",["Load a bag with books or water bottles","Pull to your hip, not your chest"],"Engineering textbooks: useful at last.",db=1)
ex("calf","Calf Raise","calf",r,"Calves",["Pause at the top","Full stretch at the bottom"],"So shorts season isn't a jump scare.")
ex("vacuum","Stomach Vacuum","vacuum",t,"Deep core (waist control)",["Exhale fully, draw navel in","Short holds, breathe between them. Skip if pregnant or you have high blood pressure"],"The old-school bodybuilder waist drill.")
ex("childpose","Child's Pose","childpose",t,"Stretch",["Sink hips to heels","Long slow exhales"],"You've earned the floor.")
ex("goblet","Goblet Squat","goblet",r,"Quads, glutes, core",["Hold the weight at your chest","Elbows inside knees at the bottom"],"Hold it like the last samosa.",db=1)
ex("rdl","Romanian Deadlift","hinge",r,"Hamstrings, glutes",["Push hips back, shins still","Weight brushes your thighs"],"Close the car door with your butt.",db=1)
ex("swing","Dumbbell Swing","swing",r,"Glutes, cardio",["Snap hips, arms just follow","Grip the head of the dumbbell tight, clear the space ahead"],"It's a hip thing. You wouldn't get it. Yet.",db=1,low="rdl")
ex("row1","One-Arm Row","onearmrow",r,"Lats",["Elbow drives to your hip","No twisting"],"Start the lawnmower of destiny.",db=1,side=True)
ex("row2","Bent-Over Row","row",r,"Lats, mid back",["Flat back, hinge at the hips","Squeeze for one second"],"This is where width gets built.",db=1)
ex("floorpress","Floor Press","floorpress",r,"Chest, triceps",["Pause when elbows touch the floor","Wrists stacked over elbows"],"Bench press, but the gym is your bedroom.",db=2)
ex("pullover","Dumbbell Pullover","pullover",r,"Lats, chest",["Slight elbow bend, ribs down","Two hands, slow stretch, check your grip"],"Lats: unlocked.",db=1)
ex("press","Overhead Press","press",r,"Shoulders",["Squeeze glutes, no leaning back","Finish with biceps by your ears"],"Put it on the top shelf. Repeatedly.",db=2)
ex("lateral","Lateral Raise","lateral",r,"Side delts (width)",["Lead with elbows, stop at shoulder height","Light weight, zero swing"],"The V-taper cheat code. Go lighter than your ego.",db=2)
ex("rearfly","Rear Delt Fly","rearfly",r,"Rear delts",["Hinge over, thumbs slightly down","Think wide, not back"],"For people who walk away dramatically.",db=2)
ex("upright","High Pull","upright",r,"Side delts, traps",["Elbows lead, stop at chest height","Stop if shoulders pinch"],"Zip up the invisible jacket.",db=2,low="lateral")
ex("curl","Biceps Curl","curl",r,"Biceps",["Elbows pinned to your sides","Three seconds down"],"Sleeves are about to file a complaint.",db=2)
ex("triext","Overhead Triceps Extension","triext",r,"Triceps",["Elbows point forward","Full stretch behind your head"],"Two-thirds of your arm lives here.",db=1)
ex("split","Rear-Foot Split Squat","splitsquat",r,"Quads, glutes",["Back foot on a sofa or chair against a wall","Drop straight down"],"The exercise that makes people text their ex. Don't.",db=2,side=True)
ex("dblunge","Dumbbell Lunge","dblunge",r,"Glutes, quads",["Long step, tall chest","Front heel stays down"],"Carry your groceries. Kneel. Repeat.",db=2,side=True)
ex("thruster","Thruster","thruster",r,"Full body",["Squat, then use the drive to press","One smooth move"],"A squat and a press had a very angry baby.",db=2)
ex("renegade","Renegade Row","renegade",r,"Back, core",["Feet wide, hips dead still","Use hex dumbbells or fists on the floor"],"Plank, but make it complicated.",db=2)
ex("carry","Farmer Carry","carry",t,"Grip, traps, core",["Walk tall, shoulders down","Small quick steps"],"All the shopping bags in one trip. Your training arc.",db=2)
ex("pullup","Pull-up (or slow lower)","pullup",r,"Lats, upper back",["Drive elbows down to your ribs","Can't pull yet? Step up, then lower for five seconds"],"The V-taper's final form.")
ex("bbrow","Barbell Row","row",r,"Lats, mid back",["Flat back, bar to your belly button","Lower it slowly"],"Big bar, big back, big entrance.",db=1)
ex("bbrdl","Barbell Romanian Deadlift","hinge",r,"Hamstrings, glutes",["Bar stays close to your legs","Stop when your back wants to round"],"Hinge like a door that lifts.",db=1)
ex("bbfloor","Barbell Floor Press","floorpress",r,"Chest, triceps",["Collars on, elbows pause on the floor","Alone? Always stop two reps early"],"The floor is your spotter. A strict one.",db=1)
ex("bbcurl","Short-Bar Curl","curl",r,"Biceps",["Elbows stay pinned","Three seconds down"],"Sleeves: final warning.",db=1)
UP=[dict(ex="pullover",to="pullup",needs="pullup",amount=5),dict(ex="row2",to="bbrow",needs="barbell",amount=8),dict(ex="rdl",to="bbrdl",needs="barbell",amount=8),
    dict(ex="floorpress",to="bbfloor",needs="barbell",amount=8),dict(ex="curl",to="bbcurl",needs="barbell",amount=10)]
def it(e,sets,amt,rest=45): return dict(ex=e,sets=sets,amount=amt,rest=rest)
def w(id,name,fmt,blurb,items,boss=None,rounds=3): return dict(id=id,name=name,format=fmt,blurb=blurb,items=items,boss=boss or "",rounds=rounds)
B=lambda *a:[it(e,1,n,rr) for e,n,rr in a]
ph=[
dict(id="spawn",name="Spawn Point",tag="Home cardio, zero equipment",weeks=4,db=False,goal="Build the engine: move three or more times a week and own the basics.",workouts=[
 w("s1","The Couch","boss","A sofa with 9 lives and your exact body shape saved in it. Every rep takes HP off.",B(("jack",30,15),("squat",12,15),("kneepushup",8,20),("march",30,15),("plank",20,30)),"The Couch"),
 w("s2","Deck of Doom","deck","Flip a card. The suit picks the move, the number picks the reps. No bargaining with the dealer.",B(("squat",1,15),("kneepushup",1,15),("bridge",1,15),("crunch",1,15)),rounds=12),
 w("s3","Elevator Music","ladder","Ride up: 2, 4, 6, 8 reps. Ride back down. The music is your breathing.",B(("lunge",1,10),("wsuper",1,10),("inchworm",1,20)),rounds=4),
 w("s4","Five More Minutes","boss","The voice at 6 am that says five more minutes. It lies. Hit it.",B(("shadowbox",40,15),("skater",30,15),("towelpull",12,20),("deadbug",30,15),("highknees",25,30)),"Five More Minutes"),
 w("s5","The V Blueprint","sets","Back, shoulders and waist control with only a towel and a wall.",[it("towelpull",3,12,40),it("wallangel",3,10,30),it("pike",3,6,50),it("wsuper",3,12,30),it("vacuum",3,12,30)]),
]),
dict(id="dumbbell",name="Dumbbell Arc",tag="First weights, clean form",weeks=4,db=True,goal="Learn the lifts. Add weight only when every rep looks good.",workouts=[
 w("d1","Pull Up, Bestie","sets","Back and biceps. The side of you everyone sees when you leave.",[it("row2",3,10,60),it("row1",3,10,45),it("rearfly",3,12,45),it("curl",3,10,45),it("vacuum",3,15,30)]),
 w("d2","Leg Day Allegations","sets","Beat the allegations. All of them.",[it("goblet",3,10,60),it("rdl",3,10,60),it("dblunge",2,8,60),it("calf",3,15,30),it("plank",3,30,30)]),
 w("d3","Shoulder Boulders","sets","Width comes from side delts. This is the width store.",[it("press",3,8,60),it("lateral",4,12,40),it("floorpress",3,10,60),it("triext",3,10,45),it("deadbug",3,30,30)]),
 w("d4","The Algorithm","boss","It knows you'll open one reel and lose two hours. Unsubscribe with violence.",B(("swing",12,20),("pushup",8,20),("row2",10,20),("shadowbox",40,20),("thruster",8,40)),"The Algorithm"),
 w("d5","Deck of Doom: Iron Edition","deck","Same deck, now it's heavy.",B(("goblet",1,20),("row2",1,20),("press",1,20),("crunch",1,20)),rounds=12),
]),
dict(id="vtaper",name="V-Taper Season",tag="Strength and width",weeks=6,db=True,goal="Wide back, capped shoulders, strong legs. Extra side delts and lats on purpose.",workouts=[
 w("v1","Wingspan","sets","Lats first, always. You're building the top of the V.",[it("row1",4,8,75),it("pullover",3,10,60),it("row2",3,10,60),it("rearfly",3,15,40),it("curl",3,10,45)]),
 w("v2","Doorframe Problems","sets","Goal: turn slightly sideways to enter rooms.",[it("press",4,8,75),it("lateral",4,15,40),it("floorpress",3,10,60),it("lateral",2,20,30),it("triext",3,12,45)]),
 w("v3","Foundation Arc","sets","A V needs a base. Skipping this makes you a triangle on toothpicks.",[it("split",3,8,75),it("rdl",4,10,75),it("goblet",3,12,60),it("calf",4,15,30),it("hollow",3,25,40)]),
 w("v4","Monday Itself","boss","Not a person. Not a place. Pure evil in calendar form.",B(("thruster",10,20),("renegade",8,20),("swing",15,20),("lateral",12,20),("climber",35,45)),"Monday Itself",4),
 w("v5","Elevator to the Top","ladder","Up the reps, down the reps. Shoulders and back share the lift.",B(("row2",1,15),("press",1,15),("legraise",1,20)),rounds=5),
]),
dict(id="final",name="Final Boss",tag="Strength plus endurance",weeks=6,db=True,goal="Heavy sets, long engine. Look good and still climb five floors.",workouts=[
 w("f1","Heavy Is The Dumbbell","sets","Low reps, long rests, main-character lifting.",[it("row1",5,6,90),it("floorpress",5,6,90),it("split",4,6,90),it("press",4,6,90)]),
 w("f2","The Long Game","circuit","Endurance night. Steady pace, no heroics in round one.",B(("swing",20,15),("shadowbox",60,15),("dblunge",10,15),("carry",45,15),("highknees",40,60)),rounds=5),
 w("f3","Delt Tax Season","sets","Shoulders are due. Pay in full.",[it("lateral",5,15,40),it("press",4,8,75),it("rearfly",4,15,40),it("upright",3,12,45),it("vacuum",3,20,30)]),
 w("f4","Your Old Self","boss","He knows every excuse you've got. He wrote them.",B(("burpee",8,25),("renegade",10,20),("goblet",15,20),("pushup",15,20),("pullover",12,20),("plank",45,60)),"Your Old Self",4),
 w("f5","Deck of Doom: No Refunds","deck","Sixteen cards. The house always sweats.",B(("thruster",1,20),("row2",1,20),("split",1,20),("legraise",1,20)),rounds=16),
])]
# Short extras. They earn aura but never move the main plan.
extras=[
 w("x1","Desk Escape","circuit","Five minutes, office clothes, no sweat. Your chair won't even notice.",B(("wallangel",10,10),("calf",15,10),("march",30,10),("squat",10,15)),rounds=2),
 w("x2","Hotel Room Heist","circuit","In and out quietly. Leave no fingerprints, take all the gains.",B(("split",8,15),("pike",8,15),("towelpull",12,15),("plank",30,20)),rounds=3),
 w("x3","Abs of Mild Steel","circuit","Not steel. Not yet. Getting there.",B(("deadbug",30,10),("legraise",8,10),("hollow",20,15),("vacuum",12,15)),rounds=3),
 w("x4","The Snooze Button","boss","It has beaten you hundreds of mornings. This one is different.",B(("inchworm",4,10),("squat",10,10),("shadowbox",30,10),("kneepushup",6,15)),"The Snooze Button",2),
 w("x5","Pump Before Photo","sets","Fifteen minutes before the camera. Shoulders and back, light and quick.",[it("lateral",3,15,25),it("towelpull",2,15,25),it("pushup",2,10,30)]),
 w("x6","Rain Check","deck","Monsoon cancelled your run. The cards didn't get the message.",B(("lunge",1,10),("pushup",1,10),("wsuper",1,10),("crunch",1,10)),rounds=8),
]
ids={x["id"] for x in X}; poses=json.load(open("App/Resources/poses.json"))
for x in X:
    assert x["pose"] in poses,x; assert not x["low"] or x["low"] in ids,x
for u in UP: assert u["ex"] in ids and u["to"] in ids
for p in ph+[dict(workouts=extras)]:
    for wk in p["workouts"]:
        for i in wk["items"]: assert i["ex"] in ids,i
json.dump(dict(exercises=X,phases=ph,upgrades=UP,extras=extras),open("App/Resources/program.json","w"),ensure_ascii=False,separators=(",",":")); print(len(X),"exercises")
