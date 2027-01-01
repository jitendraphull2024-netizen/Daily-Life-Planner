"""Builds App/Resources/content.json, the part that a monthly update can replace."""
import json
H,S,D,B="hype","savage","desi","brainrot"
def L(txt):
    o=[]
    for ln in txt.strip().split("\n"):
        k,m=ln.split("|",1); o.append(dict(tone={"h":H,"s":S,"d":D,"b":B}[k.strip()],text=m.strip()))
    return o
lines=dict(
wake=L("""b|Main character woke up. NPCs still buffering.
b|Rise and grind? Nah. Rise and shine-maxx.
b|Your aura is loading. Please stand up to continue.
s|The bed called. It wants a break from you.
s|Five more minutes? That's what you said in 2024.
s|Your alarm has more discipline than you. Fix that.
d|Uth ja bhai, sapne mein abs nahi bante.
d|Sharma ji ka beta is already doing push-ups.
d|Chai baad mein. Pehle paani, phir pushup.
h|New day, clean slate. One glass of water first.
h|You showed up. That's already rep number one.
h|Morning, legend. Sunlight on your face, then we move."""),
alarmWake=L("""b|WAKE UP. The plot needs you.
b|Sleep mode OFF. Beast mode installing.
b|Aura check in 3, 2, 1. Up.
s|Snooze is for side characters.
s|Get up. The Couch is winning.
s|Your blanket is a trap. Escape.
d|Uth ja, warna mummy aa jayegi.
d|Subah ho gayi mamu. Chalo utho.
d|Aaj nahi toh kab? Uth!
h|Good morning, champ. Feet on floor.
h|Today counts. Let's go.
h|Up you get. Future you says thanks."""),
water=L("""b|Hydrate or diedrate. Sip check.
b|Your skin is sending a friend request to water.
b|H2O your way to that glow.
s|You're 60% water and currently 80% excuses.
s|That's your third chai. Water has feelings too.
s|A cactus would be embarrassed for you. Drink.
d|Paani pi le yaar, free hai.
d|Glass uthao, paani gatkao, repeat.
d|Nimbu paani counts. Cold drink does not.
h|Quick sip break. Tiny habit, big glow.
h|One glass now, clearer head in a bit.
h|Water time. Stand up while you're at it."""),
lunch=L("""b|Protein first. Rizz second. That's the build.
b|Lunch lore: the plate had protein and all was well.
b|No protein? That plate is just a side quest.
s|Rice with a side of rice is not a balanced plate.
s|Fries are not a vegetable. We checked again.
s|If lunch is only biscuits, we need to talk.
d|Dal, paneer, anda ya chicken. Ek toh lo!
d|Biryani allowed. Bas raita aur protein bhi.
d|Thali mein protein dhoondo, treasure hunt chalu.
h|Fuel up. Half veg, a palm or two of protein, some carbs.
h|Eat slowly today. Food tastes better that way.
h|A ten-minute walk after lunch works wonders."""),
move=L("""b|Your spine is shaped like a question mark. Answer it.
b|Stand up. You've been AFK from your own body.
b|Posture check. Shrimp mode detected.
s|Your chair has your fingerprints. Not from hands.
s|Even your phone gets up more. It vibrates.
s|Shoulders back. You look like a loading cursor.
d|Kursi se utho, chipak gaye ho kya?
d|Kamar seedhi karo, aage zindagi padi hai.
d|Do minute chal lo, office kahin nahi jayega.
h|Two-minute stretch. Shoulders will thank you.
h|Walk and talk your next call.
h|Ten squats while the chai boils. Done."""),
workout=L("""b|Boss fight unlocked. Your HP is fine. Go.
b|Gym lore drops tonight. You're the author.
b|It's giving V-taper. Actually give it.
s|The workout is 25 minutes. You've scrolled longer today.
s|You said tomorrow yesterday. It's here.
s|Your dumbbells filed a missing person report.
d|Chal beta, pasina bahane ka time ho gaya.
d|Body banegi, bas shuru toh kar.
d|Aaj leg day hai? Haan. Bhaagna mana hai.
h|Just start the warm-up. Momentum does the rest.
h|Small session beats perfect plan. Let's move.
h|You've never regretted finishing one of these."""),
evening=L("""b|Daily recap: did you slay or did you lay?
b|Log your day. If it's not logged, was it even lore?
b|End-of-day aura audit. Open the app.
s|Zomato knows you by name. Cook something.
s|Check in. The streak won't lie for you.
s|You had time for reels. You have time for one tap.
d|Aaj ka hisaab do. Paani, protein, pasina?
d|Raat ka khana halka, neend bhaari.
d|Ghar ka khana supremacy. Bas roti gin lena.
h|What went well today? Even one thing counts.
h|Set out tomorrow's clothes. Easy win.
h|Close the day with a quick check-in."""),
sleep=L("""b|Sleepmaxxing hours. Phone down, glow up.
b|Muscles render overnight. Don't cancel the export.
b|Log off. Touch pillow.
s|One more episode is how villains are made.
s|Nobody interesting is posting at 1 am. Sleep.
s|Your eye bags have packed for a trip.
d|So ja bhai, kal phir se hero banna hai.
d|Phone rakh. Neend free ki protein shake hai.
d|Raat ko jaagna owl ka kaam hai.
h|Growth happens now. Dim the lights.
h|You did enough today. Rest well.
h|Same bedtime as yesterday? That's the real hack."""),
comeback=L("""b|The streak took a nap. You can wake it up.
b|Respawn available. No penalty.
s|The Couch is telling people it won. Rude.
s|We noticed. The dumbbells noticed. The mirror is staying quiet.
d|Kahan gayab ho? Sab theek? Chalo, 10 minute.
d|Der aaye, durust aaye. Aaja wapas.
h|Missed a few days? Normal. Do one round today.
h|You don't restart from zero. Just pick up where you left off."""),
learn=L("""b|New brain DLC just dropped. 40 seconds, tops.
b|Unlock today's lore: one idea, one move.
b|Brainrot off. Brain on. Today's lesson is up.
s|You've read 200 captions today. Read one idea.
s|Your bookshelf is decoration. This one takes a minute.
s|Learn one thing before the group chat gets you.
d|Aaj kuch naya seekho. Bas ek minute.
d|Gyaan ka daily dose aa gaya, garma garam.
d|Book poori nahi padhni, bas ek idea pakdo.
h|One small idea for a better day. Ready?
h|Today's lesson comes with one easy action.
h|A little wiser every morning. Tap in."""),
done=L("""b|W secured. Aura +100.
b|That was cinema.
s|Okay, fine. We're impressed. Don't tell anyone.
s|The Couch has requested a rematch.
d|Kya baat hai! Ekdum jhakaas.
d|Paisa vasool workout, boss.
h|You did the thing you said you'd do. Huge.
h|Another brick in the V. Proud of you."""))
hacks=[
("Kitchen","Freeze the ginger","Freeze ginger whole and grate it straight from the freezer. No peeling, no waste, no fibres."),
("Kitchen","Roti insurance","Cook rotis three-quarters through, cool and freeze with paper between them. Fresh roti in a minute."),
("Kitchen","Soak on autopilot","Put rajma or chana in water before bed. Tomorrow's protein sorts itself out overnight."),
("Kitchen","Slow the spoon","Put the spoon down between bites. You'll notice you're full before the plate does."),
("Productivity","Park downhill","Stop work mid-sentence or mid-task, with the next step written down. Starting tomorrow takes seconds."),
("Productivity","One-tab rule","When stuck, close every tab but one. If you need another, you'll remember it."),
("Productivity","Batch the boring","Do bills, replies and bookings in one 30-minute slot a week. They stop leaking into every day."),
("Productivity","Say it with a date","Replace soon with Thursday 5 pm. People trust dates."),
("Social","Arrive with a question","Before any party, prepare one good question. What are you excited about lately? works everywhere."),
("Social","Praise behind backs","Say something kind about someone who isn't there. It travels, and it always arrives."),
("Social","The graceful exit","It was great talking, I'm going to say hi to a few people. Smile, go. Nobody minds."),
("Home","Ten-minute reset","Set a timer and tidy until it rings. Stop even if you're winning."),
("Home","Dry shoes fast","Stuff wet shoes with newspaper and change it once. Ready by morning, even in July."),
("Home","The launch pad","One tray by the door for keys, wallet and earphones. You just got five minutes a day back."),
("Money","The 24-hour cart","Leave online carts alone for a day. Half of it stops being necessary."),
("Money","Name the savings","Rename your savings account after the goal. It's harder to raid something called Ladakh 2028."),
("Mind","Worry window","Give worries a 15-minute slot at 6 pm. When one shows up early, tell it to come back."),
("Mind","Change the room","Stuck on a thought? Change rooms or go outside. The scenery does half the work."),
("Travel","Photograph the essentials","Keep photos of your parking spot, hotel card and luggage. Lost things get found faster."),
("Travel","Roll, don't fold","Roll T-shirts and pack socks inside shoes. There's now space for dumbbells. Kidding. Mostly."),
("Kitchen","The curd upgrade","Hang dahi in a clean cloth in the fridge overnight. You get thick, higher-protein hung curd for the price of dahi."),
("Kitchen","Egg meal prep","Boil six eggs, store them unpeeled in the fridge and eat within a week. Snack crisis solved."),
("Kitchen","Chutney is a cheat code","Mint-coriander chutney makes plain chicken, eggs or paneer taste like a restaurant did it."),
("Kitchen","Batch the masala","Cook one big onion-tomato base on Sunday, freeze it in portions. Weeknight dal and paneer now take ten minutes."),
("Productivity","Two-minute door","Tell yourself you only have to do two minutes. Starting is the hard part and you just skipped it."),
("Productivity","Clothes on the chair","Put workout clothes where you'll trip over them. Laziness, weaponised."),
("Productivity","Phone in another room","Charge it outside the bedroom. You'll sleep sooner and your alarm gets you walking."),
("Productivity","Habit glue","Attach new habits to old ones: calf raises while brushing, squats while the kettle boils."),
("Productivity","The 80 percent rule","A lazy workout done beats a perfect one planned. Do the 80 percent version."),
("Social","The name trick","Repeat someone's name once when you meet them. You'll remember it and they'll remember you."),
("Social","Ask the second question","Everyone asks how was your weekend. Ask one follow-up. Instant charm."),
("Social","Slow down","Talk ten percent slower and pause before answering. Reads as confidence, costs nothing."),
("Home","Backpack gym","Backpack plus water bottles is an adjustable weight. One litre is one kilo."),
("Home","Quiet cardio","Living above someone? Shadow boxing and step-back burpees are silent. Turn on low-impact mode."),
("Home","Towel sliders","A towel on a tiled floor turns lunges and planks into sliding core torture."),
("Money","Protein per rupee","Eggs, soya chunks, chana and dal usually beat fancy powders on protein per rupee. Check the label maths."),
("Mind","Box breathing","In for 4, hold 4, out for 4, hold 4. Five rounds before a stressful call."),
("Mind","Bad day plan","Decide now what the ten-minute version of your workout is. Bad days need a plan too."),
("Mind","Brag file","Keep a note of small wins. Read it when your brain starts writing fan fiction about failure."),
("Travel","Hotel room kit","Pike push-ups, split squats, towel pulldowns, plank. No gym, no excuses, no baggage fee.")]
glow=[
("V-taper","Lats you can see","Most people row with their arms. Think elbow to back pocket and pause for a second. Your lats will finally get the message."),
("V-taper","Upper chest fills shirts","An incline angle, even feet-up push-ups, hits the upper chest that fills a collar."),
("V-taper","Neck and traps, gently","Farmer carries and rows build the traps that frame your neck. No special machine needed."),
("V-taper","Measure the same way","Same time, same spot, relaxed, tape level. Otherwise you're tracking the tape, not yourself."),
("Posture","Unlock the hips","Sitting shortens the front of the hips. Hold a half-kneeling stretch for 30 seconds a side and stand taller."),
("Posture","Walk like you've arrived","Eyes up, arms loose, slightly slower. It changes how the room reads you."),
("Style","White T-shirt test","Find one plain T-shirt that fits perfectly and buy three. Most outfits just got solved."),
("Style","Shoes get noticed","Clean shoes lift a cheap outfit. Dirty ones sink an expensive one."),
("Style","Iron the collar","No time? Iron only the collar and front placket. That's what people see."),
("Style","Roll the sleeves","Two neat folds to just below the elbow. Forearms are free advertising."),
("Grooming","Brow and nose patrol","Two minutes on Sunday for stray nose, ear and brow hair. Small job, big difference."),
("Grooming","Floss before the date","Fresh breath starts between the teeth and on the tongue, not in the mint."),
("Skin","Sunscreen amount","Roughly two finger-lengths for face and neck. Reapply every two hours in strong sun."),
("Skin","Patch test first","Try any new product on your inner arm for a day or two before it meets your face."),
("Presence","Finish your sentences","Trailing off sounds unsure. Land the last word at the same volume as the first."),
("V-taper","What the V is made of","Wider shoulders (side delts), a wider back (lats) and a leaner waist. You can train the first two directly. The waist comes from overall fat loss, not crunches."),
("V-taper","Side delts: little and often","Side delts respond well to lighter weights, higher reps and frequent work. That's why lateral raises keep turning up in your plan."),
("V-taper","Be honest about frame","Collarbone and hip width are genetic. Muscle and posture still change the outline a lot. Compare with last month's you only."),
("V-taper","Skip heavy side bends","Loaded side bends can thicken the obliques. Planks and dead bugs give you a strong waist without that."),
("Posture","Instant inch","Stand with your back to a wall, chin tucked, ribs down. Walk away holding that. You look taller today."),
("Posture","Tech-neck fix","Raise your screen to eye level. Nothing ruins a jawline like looking down at one all day."),
("Style","Fit beats brand","Shoulder seams should sit on your shoulder bone. A tailor makes a cheap shirt look expensive."),
("Style","Draw the V","Structured shoulders, slightly tapered shirts, open overshirts. Clothes can hint at the shape while you build it."),
("Style","Monsoon-proof","Quick-dry fabrics and a spare pair of socks. Nobody looks attractive squelching."),
("Style","Three-colour rule","Keep an outfit to about three colours. It looks planned, even when it isn't."),
("Grooming","Haircut on schedule","Book the next cut before you leave. Every three to five weeks keeps the sides sharp."),
("Grooming","Neckline check","Shave below the beard line, about two fingers above the Adam's apple. Jawline, defined."),
("Grooming","Hands and nails","Trimmed nails and moisturised hands. People notice, then never tell you."),
("Skin","The boring three","Gentle cleanser, moisturiser, sunscreen SPF 30 or more every morning. Boring works."),
("Skin","Post-workout rinse","Wash sweat off your face and back soon after training. Change the T-shirt too."),
("Skin","Pillowcase swap","Swap your pillowcase every week. Cheapest skin tip there is."),
("Scent","Two sprays","Fragrance on neck and chest, two sprays. They should notice when close, not from the lift."),
("Scent","Clean first","Deodorant goes on clean, dry skin. Cologne over sweat is a crime scene."),
("Presence","Eye contact, then smile","Hold eye contact a beat, then smile. In that order. Trust the process."),
("Presence","Be on time","Punctual, phone away, remembers details. Unfairly attractive.")]
def m(n,k,slot,p,c,how,e=""): return dict(name=n,kind=k,slot=slot,protein=p,kcal=c,how=how)
meals=[
m("Besan chilla, paneer filling","veg","breakfast",24,410,"2 besan chillas, 60 g grated paneer, onion, coriander."),
m("Idli, sambar, boiled egg","egg","breakfast",19,400,"3 idlis, big bowl of sambar, 1 boiled egg."),
m("Vegetable upma, curd, peanuts","veg","breakfast",16,390,"1 cup upma with vegetables, 150 g curd, a spoon of peanuts."),
m("Ragi dosa, paneer bhurji","veg","breakfast",21,420,"2 ragi dosas, 70 g paneer bhurji."),
m("Chicken sandwich, curd mint","chicken","breakfast",31,390,"100 g shredded chicken, hung curd, mint, brown bread."),
m("Egg and spinach wrap","egg","breakfast",21,370,"2 eggs, 30 g cheese, spinach, 1 roti."),
m("Coastal veg bowl","veg","lunch",24,560,"1 cup rice, 1 cup cowpea curry, 60 g paneer, cabbage thoran."),
m("Chicken keema, peas, roti","chicken","lunch",41,560,"150 g chicken keema, half cup peas, 2 rotis."),
m("Kadhi, rice, paneer tikka","veg","lunch",26,580,"1 cup kadhi, 1 cup rice, 80 g paneer tikka."),
m("Egg biryani, raita","egg","lunch",25,590,"3 eggs, 1.25 cups biryani rice, 150 g raita."),
m("Lemon chicken rice bowl","chicken","lunch",39,550,"150 g chicken, 1 cup rice, cucumber, lemon, curd."),
m("Sprouts bhel","veg","snack",11,210,"1 cup sprouts, puffed rice, onion, tomato, chutney."),
m("Makhana and milk","veg","snack",11,230,"25 g roasted makhana, 250 ml milk."),
m("Curd, banana, seeds","veg","snack",10,230,"200 g curd, 1 small banana, a spoon of seeds."),
m("Egg white chaat","egg","snack",15,130,"4 egg whites, onion, chilli, lemon."),
m("Chicken tikka salad","chicken","dinner",38,390,"150 g chicken tikka, big salad, hung curd dressing."),
m("Lauki chana dal, roti","veg","dinner",19,430,"1.25 cups lauki chana dal, 2 rotis, 100 g curd."),
m("Soya keema, roti","veg","dinner",32,430,"45 g dry soya granules, peas, tomato masala, 2 rotis."),
m("Egg drop soup, paneer toast","egg","dinner",27,400,"2 eggs in clear soup with vegetables, 50 g paneer on toast."),
m("Masala omelette, 2 toast","egg","breakfast",22,380,"3 eggs, onion, tomato, chilli, coriander. 2 slices brown bread."),
m("Egg bhurji and roti","egg","breakfast",23,420,"3 eggs scrambled with masala, 2 small rotis."),
m("Boiled eggs and fruit","egg","breakfast",19,310,"3 boiled eggs, a banana, black pepper and chaat masala."),
m("Moong dal chilla, curd","veg","breakfast",22,380,"2 chillas from soaked moong, 150 g curd on the side."),
m("Paneer paratha, curd","veg","breakfast",24,480,"2 small parathas with 80 g paneer, light ghee, 100 g curd."),
m("Overnight oats, whey or curd","veg","breakfast",25,400,"50 g oats, milk, hung curd or a scoop of whey, seeds, fruit."),
m("Sprouts poha","veg","breakfast",15,360,"Poha with a big handful of sprouts and peanuts, lemon."),
m("Chicken keema toast","chicken","breakfast",30,400,"100 g chicken keema, peas, 2 slices toast."),
m("Chicken curry, rice, salad","chicken","lunch",40,580,"150 g chicken, home curry, 1 cup rice, big salad."),
m("Tandoori chicken, roti","chicken","lunch",42,520,"170 g chicken in curd and masala, oven or tawa, 2 rotis, onions."),
m("Chicken pulao, raita","chicken","lunch",36,600,"130 g chicken, 1.25 cups pulao, 150 g raita."),
m("Rajma chawal, curd","veg","lunch",22,560,"1.25 cups rajma, 1 cup rice, 150 g curd, salad."),
m("Dal, paneer sabzi, roti","veg","lunch",30,580,"1 cup dal, 90 g paneer, 2 rotis, salad."),
m("Soya chunk curry, rice","veg","lunch",34,520,"50 g dry soya chunks, onion-tomato masala, 1 cup rice."),
m("Chole, roti, salad","veg","lunch",22,540,"1.25 cups chole, 2 rotis, salad, curd."),
m("Egg curry, rice","egg","lunch",24,540,"3 eggs in curry, 1 cup rice, cucumber."),
m("Roasted chana, chai","veg","snack",10,200,"40 g roasted chana, unsweetened or low-sugar chai."),
m("Hung curd dip, veg sticks","veg","snack",14,170,"150 g hung curd, garlic, mint, cucumber and carrot."),
m("Paneer tikka bites","veg","snack",18,280,"100 g paneer, capsicum, tawa-roasted."),
m("Peanut chaat","veg","snack",12,270,"40 g boiled peanuts, onion, tomato, lemon."),
m("2 boiled eggs, masala","egg","snack",13,150,"Pepper, chaat masala, done."),
m("Chicken tikka cup","chicken","snack",25,190,"100 g chicken tikka, lemon, onion."),
m("Grilled chicken, veg, roti","chicken","dinner",42,460,"160 g chicken, sauteed vegetables, 1 to 2 rotis."),
m("Chicken soup, toast","chicken","dinner",32,360,"120 g shredded chicken, vegetables, 1 toast."),
m("Chicken stir fry, small rice","chicken","dinner",38,480,"150 g chicken, capsicum, beans, soy, garlic, half cup rice."),
m("Palak paneer, roti","veg","dinner",25,480,"100 g paneer, spinach gravy, 2 rotis."),
m("Dal khichdi, curd","veg","dinner",20,460,"1.5 cups khichdi, vegetables, 150 g curd."),
m("Tofu or paneer bhurji, roti","veg","dinner",26,440,"130 g crumbled tofu or 100 g paneer, 2 rotis."),
m("Egg fried rice, heavy veg","egg","dinner",22,470,"3 eggs, 1 cup rice, two cups vegetables."),
m("Masala omelette, dal","egg","dinner",28,430,"3-egg omelette, 1 cup dal, salad.")]
lessons=[]
extra=open("tools/examples.txt",encoding="utf-8").read().strip().split("\n")
rows=open("tools/lessons.txt",encoding="utf-8").read().strip().split("\n")
assert len(extra)==len(rows),(len(extra),len(rows))
for ln,x in zip(rows,extra):
    example,reflect=x.split("|")
    p=ln.split("|"); assert len(p)==6,ln
    t,title,idea,act,book,by=p; assert len(idea)<240 and len(act)<150,title
    lessons.append(dict(id=title.lower().replace(" ","-"),topic=t,title=title,idea=idea,action=act,example=example,reflect=reflect,source=book,author=by))
assert len({l["id"] for l in lessons})==len(lessons)
drops=[
("New Year, Same Couch","Finish 12 workouts this month.",12,"January is not a personality. Showing up in the third week is."),
("Rizz Is Posture","Do wall angels on 10 different days.",10,"Tall spine, relaxed shoulders. Do them between meetings."),
("Holi Glow","Log 8 glasses of water on 15 days.",15,"Moisturise before the colours. Hydrate after."),
("Mango Discipline","Hit your protein on 15 days.",15,"Mango is allowed. Mango as a food group is not."),
("Heatwave Hustle","Train before 9 am or after 6 pm, 10 times.",10,"In serious heat, cut the session short and drink more. Dizzy means stop."),
("Monsoon Mode","12 indoor workouts, no rain excuses.",12,"The rain cancelled cricket, not you."),
("Pakora Peace Treaty","20 days with vegetables in two meals.",20,"Pakoras exist. So do salads. Coexist."),
("Freedom From Excuses","14 workouts this month.",14,"Declare independence from later."),
("Back To Basics","Log weights in 10 sessions.",10,"What gets logged gets lifted."),
("Festival Season Survival","Walk 10 minutes after dinner, 15 days.",15,"Enjoy the mithai. Then take it for a walk."),
("Diwali Delts","12 workouts, lights and all.",12,"Shoulders so capped they need their own rangoli."),
("Wrap-Up Arc","Finish the year with 12 workouts.",12,"Your year in review, featuring you.")]
c=dict(schema=1,version=2,updated="2027-01-01",lines=lines,lessons=lessons,
 hacks=[dict(tag=a,title=b,body=d) for a,b,d in hacks],glow=[dict(tag=a,title=b,body=d) for a,b,d in glow],
 meals=meals,drops=[dict(month=i+1,title=a,challenge=b,target=n,note=d) for i,(a,b,n,d) in enumerate(drops)])
for k,v in lines.items(): assert all(len(x["text"])<=95 for x in v),k
json.dump(c,open("App/Resources/content.json","w"),ensure_ascii=False,separators=(",",":"))
print(sum(map(len,lines.values())),"lines",len(meals),"meals",len(lessons),"lessons from",len({l["source"] for l in lessons}),"sources",len(hacks)+len(glow),"tips")
