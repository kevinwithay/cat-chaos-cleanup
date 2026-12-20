#!/usr/bin/env python3
"""Generate data/story.json — 10 chapters x 10 story pages + 100 collectibles for
'The Adventures of a Street Cat'. Run after tools/build_campaign.py."""
import os, json, datetime

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SGT = datetime.timezone(datetime.timedelta(hours=8))
levels_doc = json.load(open(os.path.join(ROOT, "data", "levels.json")))
levels = levels_doc["levels"]

STORY = [
 {
  "title": "The Back-Alley Trio", "art": "story_ch0", "theme": {"tint": "#FFF4DF", "accent": "#FF8A7A", "soft": "#FFE0B8", "deep": "#C94F6D", "motif": "paws", "sticker": "ui_paw", "kicker": "Where it all began"}, "summary": "Behind the café, Kairi, Flash and Yoongi share a soggy cardboard box and a lot of big feelings.",
  "pages": [
   ("Three Cats, One Box", "Rain taps on the cardboard roof behind the café. Kairi, Flash and Yoongi squeeze together to stay dry."),
   ("Kairi Cleans Up", "Kairi tucks a crumpled napkin into a neat little pile. She likes everything in its place, even in an alley."),
   ("Flash Finds a Snack", "Flash climbs three bins high and spots a paper bag with a warm bun inside. She lands with a thump and a very loud meow."),
   ("Yoongi's Cushion", "Yoongi curls up on an old flour sack and is asleep in seconds. Her whiskers twitch at a dream about dinner."),
   ("A Puddle Problem", "A puddle creeps under the box and soaks Flash's tail. Kairi sighs and starts pushing the water away with one paw."),
   ("The Kind Baker", "A bakery hand steps out with a tray and leaves three small pieces of bread by the wall. The cats wait until the door closes before dashing over."),
   ("Three Happy Purrs", "With full tummies, the trio purrs in a happy little round. For one warm moment the alley feels almost like home."),
   ("The Golden Window", "Across the lane, a big window glows gold behind soft curtains. Flash's ears lift, and she forgets all about the bread."),
   ("A Plan Forms", "Kairi watches the window too and tips her head. Maybe if the alley is tidy, someone will notice three very good cats."),
   ("First Tidy", "They sweep scraps into a neat row and line up bottle caps like tiny trophies. It is not perfect, but it is a start."),
  ],
  "collectibles": [("Red Yarn Ball", "item_ball"), ("Shiny Bottle Cap", "item_can"), ("Paper Bag", "item_paper"), ("Corrugated Scrap", "item_cardboard"),
                   ("Café Napkin", "item_napkin"), ("Warm Bread Crust", "item_croissant"), ("Puddle Splash", "item_glass"), ("Tiny Pebble", "item_blocks"),
                   ("Flour Sack", "item_bathmat"), ("Alley Leaf", "item_fernpot")],
 },
 {
  "title": "A Window Full of Warmth", "art": "story_ch1", "theme": {"tint": "#FFF6DA", "accent": "#F2A93B", "soft": "#FFE3A1", "deep": "#B86A1E", "motif": "stars", "sticker": "item_candle", "kicker": "A light left on"}, "summary": "A golden window and a kind pair of hands make the three street cats wonder if there is room for them inside.",
  "pages": [
   ("Nose Prints", "Flash presses her nose to the golden window and leaves a tiny smudge. Inside, a lamp glows beside a squashy green sofa."),
   ("The Kind Pair of Hands", "A woman with a gentle smile sets three bowls down outside the door. She does not shoo them away; she simply waves."),
   ("Kairi's Decision", "Kairi looks at the bowls, then at the window. If a tidy alley can earn three breakfasts, maybe a tidy house could earn something even bigger."),
   ("Knock, Knock", "Flash bats a pebble against the door just to see what happens. Yoongi hides behind Kairi, then peeks out anyway."),
   ("A Brave Invitation", "The door opens a crack, and a warm voice says, 'Well, hello, little mess-makers.' Nora has been watching them for days."),
   ("The First Tidy Job", "Nora points to a stack of old boxes and asks for help. The three cats look at each other, then get to work."),
   ("Flash Makes It Worse", "Flash tries to help by jumping into a box, which tips over three more. Everyone freezes, waiting for Nora to be cross — but she laughs."),
   ("Yoongi's Soft Spot", "Yoongi finds a folded blanket and tests it with one careful paw. It passes, so she sits down and stays."),
   ("A Promise", "Nora says they can earn a place indoors, one tidy room at a time. Kairi sits up very straight, already listing jobs in her head."),
   ("Three Helpers", "Three cats, three full hearts, one open door. The adventure begins right here on the doorstep."),
  ],
  "collectibles": [("Paw Print", "ui_paw"), ("First Breakfast Bowl", "item_plate"), ("Pebble Doorbell", "item_blocks"), ("Folded Blanket", "item_towel"),
                   ("Brass Doorknob", "item_ornaments"), ("Doorstep Note", "item_letter"), ("Old Moving Box", "item_cardboard"), ("Lamp Glow", "item_candle"),
                   ("Welcome Wave", "ui_paw"), ("Spare House Key", "ui_star")],
 },
 {
  "title": "The Kitchen Heist", "art": "story_ch2", "theme": {"tint": "#F1FBF2", "accent": "#3FB59A", "soft": "#CFF3E0", "deep": "#227A6D", "motif": "dots", "sticker": "item_cereal", "kicker": "Cereal down"}, "summary": "Flash discovers the kitchen, a cereal box takes the blame, and the trio learns that tidying together is faster than tidying alone.",
  "pages": [
   ("The Crunchy Shelf", "Nora's kitchen smells of toast and warm milk. Flash spots a tall cereal box wobbling near the edge of the counter."),
   ("Flash Strikes", "One quick paw is all it takes. The box tips, the lid pops, and crunchy golden pieces bounce across the floor like tiny hailstones."),
   ("Paw Prints in the Flour", "Yoongi pads through a spilled cloud of flour and leaves a row of perfect little prints. Kairi stares at them, then at the mess."),
   ("All Paws on Deck", "Nora hands out three cloths and a dustpan. Kairi sweeps, Yoongi wipes, and Flash tries very hard not to chase the dustpan."),
   ("The Spoon Bandit", "A runaway spoon slides under the fridge. Flash flattens herself to the tiles and fishes it out with one determined paw."),
   ("Sorting the Pantry", "Boxes go on the bottom shelf, jars on the middle, and snacks on the top. Kairi nudges each one until the row is straight."),
   ("A Snack Break", "Nora cuts three tiny pieces of cheese and sets them on a clean plate. Flash eats hers in one bite and looks hopeful for more."),
   ("Flash's Apology", "Flash sits beside the empty cereal box with her loudest, sweetest meow. It is not exactly an apology, but everyone understands."),
   ("Yoongi's Corner", "Yoongi finds the warm spot beside the oven and curls up for a nap. Nobody has the heart to move her."),
   ("Kitchen Quiet", "The counters shine, the floor is crumb-free, and three cats are purring. The kitchen feels bigger when it is tidy."),
  ],
  "collectibles": [("Cereal Box", "item_cereal"), ("Pasta Twirl", "item_pasta"), ("Milk Carton", "item_milk"), ("Cheese Wedge", "item_cheese"),
                   ("Runaway Spoon", "item_plate"), ("Mug Handle", "item_mug"), ("Pantry Label", "item_crackers"), ("Flour Pawprint", "ui_paw"),
                   ("Dish Towel", "item_towel"), ("Breakfast Crumb", "item_cookie")],
 },
 {
  "title": "Bedroom Whiskers", "art": "story_ch3", "theme": {"tint": "#F6F0FF", "accent": "#8B6FE8", "soft": "#E2D6FF", "deep": "#5F45A8", "motif": "moons", "sticker": "ui_star", "kicker": "Soft places"}, "summary": "Yoongi tests every cushion, Flash builds a blanket mountain, and Kairi discovers that making a bed can be a team sport.",
  "pages": [
   ("A Room of Soft Things", "Nora opens the bedroom door and three pairs of eyes go wide. There are pillows, blankets, a squashy chair and a rug like a cloud."),
   ("Yoongi Tests the Bed", "Yoongi climbs onto the duvet and kneads it carefully. Ten out of ten, she decides, and immediately falls asleep."),
   ("Flash's Blanket Mountain", "Flash drags every loose blanket into one giant pile. She climbs to the top, announces herself with a meow, and slides right down."),
   ("The Sock Pile", "A basket of clean socks waits by the wardrobe, and one by one they escape. Kairi catches them and lines them up by colour."),
   ("Under the Bed", "Something rolls under the bed with a soft thump. Three heads appear along the floor, staring into the dark like explorers."),
   ("The Lost Slipper", "Yoongi emerges with a dusty slipper in her mouth. She looks very proud, even though she has no idea whose foot it belongs to."),
   ("Pillow Fight?", "Flash bats a pillow and it lands on Kairi's head. Kairi slowly pushes it off, and Flash decides that maybe a pillow fight is a bad idea."),
   ("Making the Bed", "Nora lifts the corners and the cats pat the duvet flat. It is not quite hospital-neat, but it is very cosy."),
   ("Story Time", "Nora reads one page from a storybook aloud. Yoongi falls asleep on the second sentence, and Flash listens with her ears pointed forward."),
   ("Goodnight, Bedroom", "The lamp clicks off and the room glows blue with moonlight. Three cats find three soft places, and nobody feels like a stray."),
  ],
  "collectibles": [("Fluffy Pillow", "item_blocks"), ("Blue Duvet", "item_towel"), ("Stripy Sock", "item_sock"), ("Dusty Slipper", "item_slippers"),
                   ("Storybook Page", "item_storybook"), ("Bedroom Lamp", "item_candle"), ("Moonlight Patch", "ui_star"), ("Cushion Button", "item_ornaments"),
                   ("Warm Blanket", "item_hoodie"), ("Goodnight Moon", "ui_star")],
 },
 {
  "title": "Rain on the Roof", "art": "story_ch4", "theme": {"tint": "#EEF7FF", "accent": "#4E9BE6", "soft": "#CDE6FF", "deep": "#2F6CB0", "motif": "rain", "sticker": "item_boots", "kicker": "Dry and warm"}, "summary": "A storm floods the alley, so the cats shelter in Nora's storeroom and turn a dusty mountain of boxes into a dry little camp.",
  "pages": [
   ("Thunder Rolls", "The sky turns dark and thunder rumbles over the street. Flash's fur puffs up, and even Kairi looks at the door."),
   ("Running for Cover", "Hail bounces off the pavement like tiny pebbles. Nora holds the door open, and three wet cats dart inside."),
   ("The Dusty Storeroom", "Boxes tower in crooked stacks and old dust dances in the lamplight. It looks scary for one second, then very interesting."),
   ("Three Dry Blankets", "Nora finds three clean blankets and tucks them into an empty crate. Yoongi is asleep before she finishes folding the third one."),
   ("Sweeping the Storm In", "Wind blows leaves through the window, and the cats chase them around the floor. Kairi catches two; Flash catches none."),
   ("Boxes and More Boxes", "Holiday boxes, tool boxes, old photo albums — everything has a place. The cats help sort them into neat, labelled towers."),
   ("Flash's Fort", "Flash discovers that three boxes and a blanket make an excellent fort. She invites the others in by meowing until they come."),
   ("Yoongi's Lantern", "Yoongi curls beside Nora's warm lantern and purrs like a tiny engine. Her eyes say thank you better than any words."),
   ("The Storm Passes", "The rain softens to a whisper and the window stops rattling. Outside is still wet, but inside is warm and dry."),
   ("A Dry Tale", "The three cats sleep in a row, noses tucked under tails. They do not know it yet, but this is the first night they feel safe."),
  ],
  "collectibles": [("Rain Boot", "item_boots"), ("First Drop", "item_glass"), ("Dry Blanket", "item_towel"), ("Storeroom Lantern", "item_candle"),
                   ("Holiday Box", "item_ornaments"), ("Fairy Lights", "item_lights"), ("Photo Album", "item_photos"), ("Tiny Toolbox", "item_hammer"),
                   ("Cozy Fort Blanket", "item_hoodie"), ("Stray Feather", "item_duck")],
 },
 {
  "title": "Café Crumbs", "art": "story_ch5", "theme": {"tint": "#FFF2EC", "accent": "#F58C7A", "soft": "#FFD7CC", "deep": "#C25748", "motif": "hearts", "sticker": "item_croissant", "kicker": "Morning rush"}, "summary": "Nora's café opens for the morning rush and the trio learns that helping customers can be delicious, chaotic and very loud.",
  "pages": [
   ("The Morning Bell", "The café door jingles and the first customers step in out of the cold. Nora ties on her apron, and the cats take their stations."),
   ("Flash the Greeter", "Flash decides that every guest needs a personal meow. One table gets three meows and a small dance on the windowsill."),
   ("A Croissant Goes Missing", "A croissant vanishes from a plate, leaving only a warm buttery smell. Three cats look innocently at three different walls."),
   ("Kairi's Table Service", "Kairi shows a customer to the cleanest table by the window. She even nudges the chair in with her shoulder."),
   ("Yoongi at the Counter", "Yoongi settles on the counter beside the till and becomes the calmest café mascot in the city. Customers order extra just to say hello."),
   ("The Big Order", "Five lattes, four muffins and one very busy morning. The cups stack up fast, and a cup lid rolls across the floor."),
   ("Foam on the Floor", "One wobbly tray tips and a puddle of milk foam spreads under the tables. Three cats stare at it, then at Nora, then at the mop."),
   ("Crumb Patrol", "Nora hands out little brushes, and the trio sweeps crumbs toward the bin. Flash mostly eats her crumbs, but she is very enthusiastic."),
   ("The Regulars Cheer", "The customers clap when the café is shining again. A little girl asks if the three helpers live here, and Nora smiles her quiet smile."),
   ("Closing Time", "The sign flips to CLOSED and the chairs go up on the tables. Three tired cats curl up together beside the warm oven."),
  ],
  "collectibles": [("Café Napkin", "item_napkin"), ("Paper Cup", "item_latte"), ("Warm Croissant", "item_croissant"), ("Muffin Crumb", "item_muffin"),
                   ("Cup Lid", "item_lid"), ("Sticky Straw", "item_straw"), ("Cocoa Dust", "item_cocoa"), ("Takeaway Box", "item_takeawaybox"),
                   ("Milk Foam Bubble", "item_soap"), ("Brass Bell", "item_teacup")],
 },
 {
  "title": "The Little Garden", "art": "story_ch6", "theme": {"tint": "#F1FAEC", "accent": "#63B55C", "soft": "#D4F0C8", "deep": "#3B7F42", "motif": "leaves", "sticker": "item_fernpot", "kicker": "Things that grow"}, "summary": "A patch of sunlight behind the café becomes a tiny garden, and three cats discover that plants and paws can be friends.",
  "pages": [
   ("A Patch of Sun", "Behind the café there is a small square of sunlight and a lot of tangled weeds. Nora rolls up her sleeves and grins."),
   ("Digging In", "Three small trowels are placed on the paving stones. Kairi digs neat holes, Yoongi watches, and Flash digs one very large hole."),
   ("Muddy Paws", "The garden is soon dotted with muddy pawprints. Nora says they look like flowers, and Kairi decides she likes that idea."),
   ("The Watering Can", "Flash tips the watering can and water sloshes over her own paws. She shakes herself dry right next to Kairi, who is not amused."),
   ("Seeds and Wishes", "Each cat drops a seed into the soil. Yoongi pats her seed twice for luck and whispers a tiny wish."),
   ("A Prickly Friend", "A little cactus arrives in a bright pot. Flash tries to sniff it and learns a very quick lesson about spines."),
   ("Sunbeam Nap", "The afternoon sun moves across the paving stones, and Yoongi follows it inch by inch. She ends up asleep beside the new herbs."),
   ("The First Sprout", "A week later, tiny green leaves poke out of the soil. All three cats sit in a row and stare at the sprout like proud parents."),
   ("Garden Makeover", "Nora adds a little bench, a wind chime and a row of painted pots. The garden corner looks like it belongs in a storybook."),
   ("Paws and Petals", "A butterfly lands on Kairi's nose. She holds very still, and Flash does not pounce — for almost a whole minute."),
  ],
  "collectibles": [("Seed Packet", "item_seeds"), ("Trowel", "item_trowel"), ("Watering Can", "item_wateringcan"), ("Fern in a Pot", "item_fernpot"),
                   ("Prickly Cactus", "item_cactus"), ("Plant Food", "item_fertilizer"), ("Garden Gloves", "item_gloves"), ("Muddy Pawprint", "ui_paw"),
                   ("First Sprout", "item_fernpot"), ("Sunbeam Petal", "item_candle")],
 },
 {
  "title": "A Door Left Open", "art": "story_ch7", "theme": {"tint": "#FFF5E8", "accent": "#E8845B", "soft": "#FFD9BE", "deep": "#B65530", "motif": "paws", "sticker": "ui_paw", "kicker": "The warm side"}, "summary": "Neighbours start to notice the tidy café and its three helpers, and Nora's door stays open a little wider every day.",
  "pages": [
   ("Visitors at the Door", "The baker from across the lane knocks with a basket of bread. Three cats peek around Nora's legs, ready to help."),
   ("The Neighbours Notice", "The lane looks brighter than it has in years. A neighbour says the café feels like the heart of the street."),
   ("A Question at the Counter", "Someone asks why Nora lets three street cats run the place. Nora simply says they are family, and keeps pouring coffee."),
   ("Flash's Big Moment", "A delivery van blocks the lane, and Flash meows so loudly the driver stops to check. The whole café cheers for the little loudmouth."),
   ("Kairi's Notebook", "Kairi finds a little notebook and starts drawing tidy plans for every room. Nora finds it later and sticks it on the fridge."),
   ("Yoongi's Welcome Mat", "Yoongi refuses to move from the new doormat. Customers step over her carefully, and most of them give her a gentle pat."),
   ("A Rainy Afternoon", "Rain falls softly outside and the café stays warm and busy. Nobody minds the wet street when there is soup and company inside."),
   ("Tidy Up Together", "Nora, the neighbours and three determined cats tidy the whole café in record time. Flash turns out to be excellent at carrying napkins."),
   ("A Place That Feels Right", "The cats realize they have stopped looking at the window from outside. They are on the warm side now."),
   ("Thank You, Nora", "Kairi leaves a single flower on Nora's plate. It is not much, but it is the best thank-you a tidy cat can give."),
  ],
  "collectibles": [("Bread Basket", "item_bagel"), ("Fridge Note", "item_notebook"), ("Door Mat", "item_bathmat"), ("Wind Chime", "item_lights"),
                   ("Soup Bowl", "item_latte"), ("Napkin Stack", "item_napkin"), ("Thank-You Flower", "item_cactus"), ("Delivery Box", "item_cardboard"),
                   ("Neighbour's Smile", "ui_star"), ("Warm Windowsill", "item_candle")],
 },
 {
  "title": "The Night Before Home", "art": "story_ch8", "theme": {"tint": "#F3F0FF", "accent": "#6F6AD8", "soft": "#DAD8FF", "deep": "#444099", "motif": "moons", "sticker": "item_candle", "kicker": "Almost morning"}, "summary": "One last room, one last mess and a long quiet night. Tomorrow, Nora has a very special surprise for three street cats.",
  "pages": [
   ("The Last Empty Room", "Nora opens the door to the empty living room and grins. Tomorrow is a big day, she says, and this room needs to be ready."),
   ("Paint and Paper", "Rollers, paper sheets and a tin of pale peach paint fill the floor. The cats inspect every single item with great seriousness."),
   ("Flash Steps in Paint", "Flash puts one paw directly into the paint tray. What follows is a trail of coral pawprints across the clean floor."),
   ("Kairi's Big Sigh", "Kairi looks at the pawprints, then at Flash, then at the ceiling. She takes a deep breath and fetches the cloth."),
   ("Yoongi Keeps Watch", "Yoongi sits on the windowsill and watches the lane go dark. She has a funny feeling that tomorrow will change everything."),
   ("A Quiet Talk", "Nora sits on the floor and tells the cats about a form she signed and three little collars in a box. They do not understand every word, but they understand her voice."),
   ("Three Name Tags", "One by one, Nora shows them the tags: KAIRI, FLASH, YOONGI. Flash tries to eat hers, and everyone decides it still counts."),
   ("The Last Cushion", "Yoongi chooses one last cushion for the new room. She fluffs it twice and places it in exactly the right spot."),
   ("Almost Morning", "The room is tidy, the moon is high, and three cats curl up in a row. Nobody can sleep — not really."),
   ("Tomorrow", "Kairi whispers a tiny purr, Flash answers with a sleepy meow, and Yoongi snores softly. Tomorrow, they will wake up at home."),
  ],
  "collectibles": [("Paint Roller", "item_brush"), ("Peach Paint Tin", "item_bucket"), ("Painted Pawprint", "ui_paw"), ("Form Paper", "item_paper"),
                   ("Tiny Collar", "item_scarf"), ("Kairi's Name Tag", "ui_star"), ("Flash's Name Tag", "ui_star"), ("Yoongi's Name Tag", "ui_star"),
                   ("Last Cushion", "item_teddy"), ("Moon Window", "ui_star")],
 },
 {
  "title": "Forever Home", "art": "story_ch9", "theme": {"tint": "#FFF8E0", "accent": "#F2A93B", "soft": "#FFE7A8", "deep": "#B86A1E", "motif": "confetti", "sticker": "ui_home", "kicker": "Home at last"}, "summary": "The living room is finished, the door is open, and three former street cats finally have a place to call their own.",
  "pages": [
   ("Moving Day", "Boxes come in, boxes go out, and the new living room slowly fills with light. Nora hangs the last picture and steps back."),
   ("A Fireplace Glow", "A soft orange glow fills the room from the little fireplace. Three cats discover the warmest rug in the whole world."),
   ("Three Bowls", "On the kitchen mat sit three shining bowls, each with a painted name. Breakfast is served with extra hugs today."),
   ("Three Beds", "One basket by the window, one cushion by the sofa, one snug spot by the fire. Every cat has a favourite already."),
   ("The Photo Wall", "Nora hangs a photo of three muddy cats in a garden. Next to it goes a picture from the alley, back when they were only a trio in a box."),
   ("Neighbours Drop By", "The baker, the regulars and the neighbours squeeze in with flowers and treats. Flash greets each one as if she is the host."),
   ("Kairi's Speech", "Kairi sits on the coffee table and gives one small, serious meow. Everyone claps anyway, and she looks secretly pleased."),
   ("Yoongi's Perfect Nap", "Yoongi tries all three beds before choosing the sunniest one. She is asleep before anyone can ask her opinion."),
   ("The Big Hooray", "Confetti, music and three happy cats — Nora laughs until her cheeks hurt. The room is full of people who love them."),
   ("Home", "When the guests leave, three cats curl up in the tidy living room. They are not street cats anymore; they are home."),
  ],
  "collectibles": [("Welcome Home Sign", "item_wrapping"), ("Fireplace Glow", "item_candle"), ("Kairi's Bowl", "item_mug"), ("Flash's Bowl", "item_plate"),
                   ("Yoongi's Bowl", "item_teacup"), ("Sunny Window Basket", "item_teddy"), ("Photo Wall Frame", "item_photos"), ("Hooray Confetti", "item_ornaments"),
                   ("House Plant", "item_fernpot"), ("Forever Home Key", "ui_star")],
 },
]

assert len(STORY) == 10
pages_out = []
for ci, ch in enumerate(STORY):
    assert len(ch["pages"]) == 10 and len(ch["collectibles"]) == 10, (ci, len(ch["pages"]), len(ch["collectibles"]))
    lv_ids = [lv["id"] for lv in levels if int(lv["chapter"][2:]) == ci + 1]
    assert len(lv_ids) == 10, (ci, len(lv_ids))
    for k, (ptitle, text) in enumerate(ch["pages"]):
        lv = next(lv for lv in levels if lv["id"] == lv_ids[k])
        cname, cart = ch["collectibles"][k]
        pages_out.append({
            "index": lv["index"], "level_id": lv["id"], "level_title": lv["title"], "chapter": ci + 1,
            "chapter_id": f"ch{ci+1:02d}", "page_in_chapter": k + 1, "title": ptitle, "text": text,
            "collectible": {"id": f"col_{lv['index']:03d}", "name": cname, "art": cart},
        })
pages_out.sort(key=lambda p: p["index"])
assert [p["index"] for p in pages_out] == list(range(1, 101))

doc = {
    "version": 1, "title": "The Adventures of a Street Cat",
    "subtitle": "Three street cats. One tidy house. A hundred little steps to home.",
    "generated_at": datetime.datetime.now(SGT).isoformat(timespec="seconds"),
    "chapters": [{"index": i + 1, "id": f"ch{i+1:02d}", "title": ch["title"], "art": ch["art"], "summary": ch["summary"], "theme": ch["theme"]} for i, ch in enumerate(STORY)],
    "pages": pages_out,
}
with open(os.path.join(ROOT, "data", "story.json"), "w") as f:
    json.dump(doc, f, indent=1, ensure_ascii=False)
# story beat copy in levels chapters (for map card + story overlay)
ld = json.load(open(os.path.join(ROOT, "data", "levels.json")))
for i, ch in enumerate(ld["chapters"]):
    ch["story_summary"] = STORY[i]["summary"]
with open(os.path.join(ROOT, "data", "levels.json"), "w") as f:
    json.dump(ld, f, indent=1, ensure_ascii=False)
print("wrote data/story.json:", len(pages_out), "pages,", len(doc["chapters"]), "chapters,", sum(1 for p in pages_out if p["collectible"]["name"]), "collectibles")
