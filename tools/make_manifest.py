#!/usr/bin/env python3
"""Build manifest.json for the ASHROOT Meshy pipeline. Existing entries keep their step order."""
import json

CHAR_TPL = ("Full-body character concept art of {d}. Standing in a clean symmetrical neutral T-pose with arms straight "
            "out to the sides, facing the camera, entire body visible from head to toe. Plain light grey studio "
            "background, even soft lighting, no text. Detailed painterly realistic 3D game character render, dark fantasy.")
PROP_TPL = ("Concept art of {d}. Single object, centered, three-quarter view from slightly above, entire object visible. "
            "Plain light grey studio background, even soft lighting, no text, no characters. Detailed painterly "
            "realistic 3D game asset render, dark fantasy.")
TEX_TPL = ("Seamless tileable texture, flat top-down orthographic view of {d}. Uniform even lighting, no cast shadows, "
           "no perspective, no objects, no border, fills the whole frame edge to edge. Game PBR albedo texture, highly detailed.")

PLAYER = [0, 613, 664, 97, 92, 242, 158, 178, 8, 344]
MOB = [11, 669, 673, 4, 219, 239, 226, 17, 178, 189]
CASTER = [251, 626, 129, 133, 127, 131, 179, 186]
GOLEM = [245, 669, 128, 127, 214, 17, 179, 187]
BOSS = [89, 112, 673, 242, 238, 105, 102, 88, 178, 8]
NPC = [0, 243, 342, 28]

assets = []


def add(aid, steps):
    assets.append({"id": aid, "steps": steps})


# ---- wave 0 (already running; DO NOT change order) ----
add("nightfox", [
    {"op": "remesh", "from": {"task": "cba7aab1-c1d9-4b4b-bbb9-ab7ae0da7b59"}, "polycount": 300000, "save": "model.glb"},
    {"op": "rig", "height": 1.7},
    {"op": "anim", "actions": PLAYER},
])
add("prop_mine_cart", [{"op": "i23d", "from": {"task": "01a1d6d9-541d-71e1-8f37-2abfc3fa8933"}, "polycount": 60000, "tex": "2k"}])
add("goblin", [
    {"op": "t2i", "prompt": "Full-body character concept art of a goblin scout for a dark fantasy action RPG: small wiry grey-green goblin with long ragged ears and yellow eyes, patched dark leather armor with rusty iron plates, a rusty cleaver gripped in the right hand, belt pouches, faint teal bioluminescent mycelium threads growing across the shoulders. Standing in a clean symmetrical neutral T-pose with arms straight out to the sides, facing the camera, entire body visible from head to toe. Plain light grey studio background, even soft lighting, no text. Detailed painterly realistic 3D game character render.", "aspect": "3:4"},
    {"op": "i23d", "polycount": 100000, "tex": "2k", "pose": "t-pose"},
    {"op": "rig", "height": 1.2},
    {"op": "anim", "actions": MOB},
])


# ---- helpers ----
def existing_char(aid, task, poly, height, kit):
    add(aid, [{"op": "remesh", "from": {"task": task}, "polycount": poly, "save": "model.glb"},
              {"op": "rig", "height": height}, {"op": "anim", "actions": kit}])


def image_char(aid, image_task, poly, height, kit, tex="2k", pose="t-pose"):
    add(aid, [{"op": "i23d", "from": {"task": image_task}, "polycount": poly, "tex": tex, "pose": pose},
              {"op": "rig", "height": height}, {"op": "anim", "actions": kit}])


def new_char(aid, desc, poly, height, kit, tex="2k"):
    add(aid, [{"op": "t2i", "prompt": CHAR_TPL.format(d=desc), "aspect": "3:4"},
              {"op": "i23d", "polycount": poly, "tex": tex, "pose": "t-pose"},
              {"op": "rig", "height": height}, {"op": "anim", "actions": kit}])


def existing_static(aid, task, poly):
    add(aid, [{"op": "remesh", "from": {"task": task}, "polycount": poly, "save": "model.glb"}])


def image_prop(aid, image_task, poly, tex="2k"):
    add(aid, [{"op": "i23d", "from": {"task": image_task}, "polycount": poly, "tex": tex}])


def new_prop(aid, desc, poly, tex="2k"):
    add(aid, [{"op": "t2i", "prompt": PROP_TPL.format(d=desc), "aspect": "1:1"},
              {"op": "i23d", "polycount": poly, "tex": tex}])


def texture(aid, desc):
    add(aid, [{"op": "t2i", "prompt": TEX_TPL.format(d=desc), "aspect": "1:1"}])


# ---- existing account characters (remesh -> rig -> animate) ----
existing_char("paladin", "75dbd887-22bc-4dbd-b5eb-01452e67212c", 300000, 2.3, BOSS)
existing_char("priest", "366b6b5c-8af8-4130-adcc-a50160c848c0", 300000, 1.9, CASTER)
existing_char("golem_emerald", "85f91aa1-a919-4053-8bfc-319cfc7d6291", 150000, 2.6, GOLEM)
existing_char("golem_amethyst", "0bb81db8-3956-424a-ac55-60e92472d7f0", 150000, 2.6, GOLEM)
existing_char("golem_sapphire", "bbf2f339-7e4c-492e-abf5-f921f107041c", 150000, 2.6, GOLEM)
existing_char("golem_obsidian", "ccd6a60c-dba3-4116-a72d-5d2c4b6bcd74", 150000, 2.6, GOLEM)
existing_char("golem_topaz", "0fb993a4-dd59-4af0-a596-de30f249d9ca", 150000, 2.6, GOLEM)
existing_char("golem_frost", "ef737a4c-f513-46d0-861e-2765358cac35", 150000, 2.6, GOLEM)
existing_char("beastfolk", "afd9b16e-621f-425a-a3b0-704ed4d53e3e", 200000, 2.1, MOB)

# ---- characters from the user's concept images ----
image_char("unwritten", "cba13f07-b46d-4e40-85c0-83a47366bab6", 300000, 1.8, PLAYER, tex="4k", pose="a-pose")
image_char("gloomtaken", "01a1d6da-8061-768b-8a15-d4ad0e21a6ea", 120000, 1.9, MOB)
image_char("crimsontaken", "01a1d6d9-80e0-741d-870d-b56c14ba329e", 120000, 1.9, MOB)
image_char("gloom_champion", "01a1d6da-8570-75e7-880f-26be785bb4a8", 200000, 2.1, BOSS)
image_char("crimson_ascendant", "01a1d6d9-88df-732b-8dbc-629b13875617", 250000, 2.2, BOSS, tex="4k")
image_char("ascended", "01a1d6da-87e2-72a6-85db-786d0bf4877c", 300000, 2.4, BOSS, tex="4k")

# ---- player knight: restore the user's evolved knight to its living form, then 3D ----
add("knight", [
    {"op": "i2i", "from": {"task": "01a1d6da-8061-768b-8a15-d4ad0e21a6ea"}, "model": "gpt-image-2-5-sunburst",
     "prompt": "The exact same knight from the first image restored to his living, uncorrupted form: clean weathered steel plate armor with a closed great helm, a dark red scarf and tabard, brown leather belts, no fungus, no mushrooms, no crystals, no glow. A plain steel longsword held in the right hand. Same symmetrical T-pose, same proportions, entire body visible from head to toe, plain light grey background."},
    {"op": "i23d", "polycount": 300000, "tex": "4k", "pose": "t-pose"},
    {"op": "rig", "height": 1.85},
    {"op": "anim", "actions": PLAYER},
])

# ---- new characters ----
new_char("skeleton", "an undead skeleton warrior of a crimson ossuary: yellowed bones bound with crimson fungal sinew and red moss, cracked skull with ember-red glowing eye sockets, one rusted pauldron and tattered burgundy rags, a notched rusty sword in the right hand", 100000, 1.8, MOB)
new_char("cultist", "a cultist of the god-molecule: tall gaunt figure in layered dark violet robes embroidered with psychedelic fractal sigils, a deep hood over a porcelain mask shaped like a mushroom cap with three eye-slits, glowing pink and teal spore lanterns hanging from the belt, a gnarled root staff in the right hand", 120000, 1.9, CASTER)
new_char("warden", "an old lantern-warden alchemist: kindly stooped old man with a long grey beard and round brass goggles pushed up on his forehead, a heavy burgundy hooded coat with gold sigils, a leather apron full of potion vials, a glowing amber lantern hanging from his belt", 150000, 1.7, NPC)

# ---- existing static models ----
existing_static("prop_gothic_arch", "01a1de3d-681b-70dd-806b-f87dd3ef058b", 150000)
existing_static("enemy_skull", "01a1de3f-63c5-7316-977c-7ebeb694620e", 100000)
existing_static("item_sword", "b5c6d8f8-384e-434e-a76b-9eede7972331", 80000)
existing_static("beast_crab", "eca3683e-1202-41fb-ad35-4d1783b4cf1f", 150000)
existing_static("beast_crab_iri", "639a40de-1859-49a8-b897-b44e84567e39", 150000)
existing_static("prop_mandala", "01a1de43-2b7c-7448-84fb-9508c8d975f0", 120000)
existing_static("prop_knight_statue", "01a1de3c-0f64-709c-a3fa-fe6779b92b4b", 150000)

# ---- modular kit + props from the user's concept images ----
image_prop("kit_mine_wall", "01a1d6df-3d23-7487-9015-b610be5c3ad4", 40000)
image_prop("kit_mine_wall_door", "01a1d6d9-4edf-70c8-adfa-d6d0509e8d60", 40000)
image_prop("kit_mine_floor", "01a1d6d9-5073-77cf-83a6-77691b1ead5b", 40000)
image_prop("kit_mine_pillar", "01a1d6d9-522e-754e-a383-6312e68b8503", 50000)
image_prop("kit_cata_wall", "01a1d6d9-0a61-71a4-8434-7b10858006e5", 40000)
image_prop("kit_cata_floor", "01a1d6d9-0bf0-776b-abea-9f058e42eadf", 40000)
image_prop("kit_cata_pillar", "01a1d6d9-0d71-77f4-9f01-cd0af63182e5", 50000)
image_prop("prop_hazard_basin", "01a1d6d9-0f42-7250-aa98-d28ba6346adf", 40000)
image_prop("prop_throne_teal", "01a1d6da-30ef-71c4-82a7-ed62fc4c9818", 200000, tex="4k")
image_prop("prop_throne_crimson", "01a1d6d9-cbe2-7777-9ea4-8785aa27886c", 200000, tex="4k")
image_prop("item_ember_token", "01a1d848-031c-7067-8f01-f3ad6961f2b7", 20000)

# ---- new props: surface town (warm gothic alchemy town) ----
new_prop("town_house_a", "a narrow two-storey gothic alchemist's townhouse about nine metres tall: weathered grey stone ground floor, dark timber frame upper floor, very steep red-brown tiled roof with a small chimney, a round amber-glowing rose window, an iron hanging lantern by the door, a burgundy banner with a gold sigil", 150000, tex="4k")
new_prop("town_house_b", "a wide gothic guild shop building about eight metres tall: weathered grey stone walls, dark timber beams, steep red-brown roof with two dormers, a striped awning over a counter of potion bottles and blue crystals, amber-lit leaded windows, burgundy banners with gold sigils", 150000, tex="4k")
new_prop("town_lantern_tower", "a tall slender gothic stone lantern tower about fourteen metres tall, weathered grey stone with dark timber braces, an open belfry at the top holding a huge glowing amber lantern, a pointed red-brown roof", 120000, tex="4k")
new_prop("town_stall", "a small wooden market stall about three metres wide with a burgundy cloth canopy, shelves of glowing potion bottles, baskets of blue crystals and dried mushrooms, a hanging brass lantern", 60000)
new_prop("town_lamp", "a wrought iron street lantern post about three metres tall with a glowing amber glass lantern on a curled bracket, mossy stone base", 30000)
new_prop("town_banner", "a tall dark wooden banner pole about four metres tall with a long burgundy cloth banner bearing a gold alchemical sigil, iron fittings, stone base", 30000)
new_prop("town_barrels", "a cluster of old oak barrels and iron-bound wooden crates stacked together with a coil of rope and a small lantern on top", 40000)
new_prop("town_well", "an old round stone well about two metres wide with a small steep wooden roof on two posts, an iron winch and bucket, moss between the stones", 60000)
new_prop("town_tree", "a gnarled leafless old tree about six metres tall with twisted dark branches and thick exposed roots, a few amber paper lanterns hanging from the branches", 80000)
new_prop("town_board", "a wooden notice board about two and a half metres tall on two posts with a little shingled roof, parchment notices pinned to it and an iron lantern hanging at the side", 30000)

# ---- new props: systems ----
new_prop("sys_ember_well", "an ember well shrine: a low ring of dark carved stone about two metres wide around a pit of glowing orange embers, an iron cage brazier arching over it, small offering bowls and melted candles on the rim", 100000, tex="4k")
new_prop("sys_orrery", "an ancient constellation orrery about three metres tall: a weathered stone pedestal carved with roots holding nested brass rings and arms tipped with small glowing ember-orange crystal stars", 120000, tex="4k")
new_prop("sys_memorial", "a weathered stone grave monument about two metres tall: a cairn of dark stones with an old sword driven point-down into the top, a small iron lantern with an ember glow and a worn engraved plaque", 60000)
new_prop("sys_memorial_wall", "a long dark stone memorial wall about six metres wide and three metres tall carved with rows of names, small alcoves holding melted candles, a carved root motif along the top", 80000)
new_prop("sys_cocoon", "a large open mycelium cocoon about two and a half metres tall, a split chrysalis pod of pale woven fungal fibres torn open down the front, glowing teal threads and roots anchoring it to a mound of earth, empty hollow inside", 100000, tex="4k")
new_prop("sys_rootway", "a wide circular hole in the ground about four metres across rimmed with thick twisted dark roots and small glowing teal mushrooms, stone rubble around the edge, pitch black inside", 60000)
new_prop("sys_chest", "a heavy iron-bound dark wooden treasure chest about one metre wide with a rounded lid, rusty lock, glowing ember light leaking from the seams", 40000)
new_prop("item_flask", "a round glass flask of glowing amber liquid with a cork stopper wrapped in a leather strap harness, about the size of a hand", 15000)

# ---- new props: underground dressing ----
new_prop("cave_mushrooms_teal", "a cluster of large bioluminescent cave mushrooms about two metres tall with broad glowing teal caps and pale stalks growing from a dark rock base with fine mycelium threads", 60000)
new_prop("cave_mushrooms_crimson", "a cluster of sinister crimson fungal growths about two metres tall: red shelf fungi and tall thin red-capped mushrooms growing from a pile of old bones and dark stone", 60000)
new_prop("cave_stalagmites", "a cluster of dark blue-grey stalagmites about two and a half metres tall with thin glowing teal crystal veins, rough wet rock", 50000)
new_prop("cave_rubble", "a pile of collapsed dark rock rubble and broken timber beams about three metres wide", 40000)
new_prop("cave_crystals", "a cluster of large glowing blue crystals about one and a half metres tall growing from dark rock", 50000)
new_prop("cata_bones", "a heap of old yellowed bones and skulls about two metres wide with crimson moss creeping over it", 40000)
new_prop("cata_sarcophagus", "a heavy stone sarcophagus about two and a half metres long with a carved knight effigy on the lid, cracked and overgrown with crimson fungus", 80000)
new_prop("cata_brazier", "a tall wrought iron brazier about one and a half metres tall with a wide bowl of burning coals and flames on three clawed legs", 40000)
new_prop("root_tendrils", "a mass of thick twisting pale mycelium roots about three metres tall rising from the ground like a gnarled arch, with glowing violet and teal nodes", 80000)
new_prop("root_heart", "a colossal heart-shaped fungal mass about five metres tall woven from pale roots and mycelium, pulsing with violet, pink and teal bioluminescent veins, thick roots spreading from its base", 250000, tex="4k")
new_prop("root_censer", "an ornate brass censer on a tall tripod about two metres tall engraved with psychedelic fractal patterns, violet glowing embers inside, small mushrooms growing on the feet", 60000)
new_prop("trap_spikes", "a square iron floor trap plate about two metres wide studded with long rusty spikes pointing up, bolted dark iron frame, old bloodstains", 30000)

# ---- new non-rigged creatures ----
new_prop("enemy_slime", "a slime creature about one metre wide: a glossy translucent teal blob with glowing spores and thin white mycelium threads suspended inside, two dim glowing eyes", 40000)
new_prop("enemy_bat", "a large cave bat creature with wings spread wide, about one and a half metres wingspan, dark leathery wings, glowing teal eyes, small fangs, patches of pale fungus on its fur", 60000)
new_prop("enemy_sporepod", "a bulbous fungal pod creature about one and a half metres tall rooted to the ground, a puckered mouth-like opening at the top, glowing violet spots, thick root legs", 60000)
new_prop("enemy_ghost", "a spectral wraith: a floating hooded ghost with a hollow skull face, long tattered pale robes fading into wisps at the bottom, thin outstretched bony hands, pale blue-white", 80000)

# ---- tiling textures ----
texture("tex_mine_floor", "dark blue-grey cave rock floor with thin glowing teal mineral veins and fine gravel")
texture("tex_mine_wall", "rough dark blue-grey mine rock wall with chisel marks and thin teal veins")
texture("tex_cata_floor", "old dark grey flagstone floor with worn square slabs and crimson moss growing in the cracks")
texture("tex_cata_wall", "ancient dark stone brick wall with small skulls and bones set into the mortar and crimson lichen")
texture("tex_root_floor", "a floor woven of pale mycelium roots and fibres over dark soil with faint violet and teal bioluminescent specks")
texture("tex_root_wall", "a wall of dense tangled pale fungal roots and dark earth with faint violet glowing nodes")
texture("tex_town_cobble", "warm grey cobblestone street with moss between rounded stones")
texture("tex_town_dirt", "trodden dark earth path with small pebbles and patches of dry grass")

# ---- key art ----
add("ui_title", [{"op": "t2i", "aspect": "16:9", "prompt": "Epic dark fantasy key art, wide cinematic shot: a lone armored knight with a dark red scarf seen from behind stands at the edge of a vast collapsed sinkhole in the ground outside a warm gothic alchemy town with steep red roofs and amber lantern light. From the darkness of the pit rise glowing teal mycelium threads that reach toward the knight. Night sky, embers drifting upward, moody volumetric light, painterly realistic, no text, no logo."}])

# ---- root biome kit (third biome gets its own wall facade and pillar) ----
new_prop("kit_root_wall", "a single modular dungeon wall segment, a flat rectangular slab four metres wide and four metres tall and half a metre thick, "
         "made of densely woven thick pale mycelium roots over dark earth with glowing violet and teal bioluminescent nodes, straight vertical side edges "
         "so that copies tile seamlessly side by side, seen straight from the front", 40000)
new_prop("kit_root_pillar", "a single thick column of twisted pale fungal roots four metres tall and one metre wide, with glowing violet nodes and small teal mushrooms, "
         "standing upright on a small root base", 50000)

# ---- the edge of Lastlight (the camera is at eye level now, so the town needs walls you can see) ----
new_prop("town_wall", "a single modular segment of a gothic town rampart wall, a straight rectangular slab four metres long, five metres tall and one metre thick, "
         "built of large weathered grey stone blocks with moss in the joints, a crenellated battlement along the top and a dark timber brace across the middle, "
         "straight flat vertical side edges so that copies tile seamlessly side by side, seen straight from the front", 60000)
new_prop("town_gate_tower", "a square gothic stone gate tower about nine metres tall and three metres wide: weathered grey stone blocks, narrow arrow slits, "
         "dark timber bracing, a steep pointed red-brown tiled roof, an iron hanging lantern glowing amber, a long burgundy banner with a gold sigil", 90000)

# ---- effects pass: things that burst out of the ground, things that fall from above, and things that break ----
new_prop("fx_ice_spikes", "a tight cluster of jagged ice crystal spikes bursting straight up out of the ground, the tallest about two metres, "
         "sharp faceted pale blue ice shards leaning outward, white frost and cracked frozen ground around the narrow base", 40000)
new_prop("fx_rock_spikes", "a tight cluster of jagged dark basalt stone spikes thrust up out of broken ground, the tallest about two metres, "
         "sharp angular shards leaning outward, rubble and cracked earth around the base", 40000)
new_prop("fx_root_spikes", "a tight cluster of sharp thorned pale mycelium root spikes bursting up out of dark soil, the tallest about two metres, "
         "twisted barbed roots tapering to points with glowing violet tips", 40000)
new_prop("fx_meteor", "a single rough craggy meteor boulder about one metre across, dark cracked volcanic rock with deep glowing orange molten fissures", 30000)
new_prop("prop_ember_keg", "a single stout wooden powder keg about one metre tall bound with black iron hoops, charred dark staves with glowing orange "
         "ember cracks, a short rope fuse on the lid and a painted red flame warning sigil", 40000)
new_prop("prop_urn", "a single tall ancient burial urn of dark cracked clay about 1.2 metres tall with a domed lid, bands of crimson glaze, "
         "small skull reliefs around the shoulder, dusty cobwebs", 40000)
new_prop("prop_crate", "a single rough wooden mining supply crate, a one metre cube of dark weathered planks with rusted iron corner brackets, "
         "a rope handle and a stencilled teal pickaxe mark", 40000)

# ---- effects pass: flat marks for the ground (turned into masks by tools/make_fx_textures.py) ----
MARK_W = (" seen flat from directly above, bright white on a pure black background, perfectly centred, empty black margin all around, "
          "no perspective, no other objects, no text, high contrast.")
MARK_B = (" seen flat from directly above, on a pure white background, perfectly centred, empty white margin all around, "
          "no perspective, no other objects, no text, high contrast.")


def mark(aid, desc, tail):
    add(aid, [{"op": "t2i", "prompt": desc + tail, "aspect": "1:1"}])


mark("fxtex_circle_arcane", "A glowing arcane magic circle: three thin concentric rings filled with small runes, a seven-pointed star and fine "
     "geometric construction lines, symmetrical line art,", MARK_W)
mark("fxtex_circle_summon", "A sinister summoning circle: a ring of jagged thorn-like glyphs, an inverted five-pointed star, dripping sigils "
     "and claw marks, symmetrical line art,", MARK_W)
mark("fxtex_circle_holy", "A radiant holy seal: a sunburst of long straight rays, a ring of small crosses and laurel leaves, fine concentric "
     "circles, symmetrical line art,", MARK_W)
mark("fxtex_frost", "Frost crystals: feathery ice fern patterns radiating from the centre, delicate branching hoarfrost,", MARK_W)
mark("fxtex_roots", "A patch of thin twisting roots and mycelium threads spreading outward from the centre,", MARK_W)
mark("fxtex_scorch", "A scorch mark: an irregular burnt black soot stain with charred streaks radiating outward and scattered ash flecks, "
     "pure black", MARK_B)
mark("fxtex_cracks", "A shattered impact crater in stone: jagged black fracture lines radiating from the centre with broken concentric rings, "
     "thin and thick cracks, pure black lines", MARK_B)
mark("fxtex_blood", "A splatter of dark red blood: one irregular pool with long spatter droplets flung outward,", MARK_B)

# ---- separate armour: every playable being wears its own set, one piece at a time ----
ARM_TPL = ("Concept art of {d}. One single isolated piece of armour floating upright exactly as it sits when worn by an "
           "invisible standing person, seen straight from the front at eye level, centred, the whole piece visible with "
           "an empty margin all around. No person, no body, no mannequin, no stand, no weapon, no other objects. "
           "Plain light grey studio background, even soft lighting, no cast shadow, no text. Detailed painterly "
           "realistic 3D game asset render, dark fantasy.")


def armour(aid, desc, poly):
    add(aid, [{"op": "t2i", "prompt": ARM_TPL.format(d=desc), "aspect": "1:1"},
              {"op": "i23d", "polycount": poly, "tex": "2k"}])


def reskin(aid, source, style):
    """A later form of a piece: the same model with a new skin (Meshy retexture)."""
    add(aid, [{"op": "retex", "from": {"asset": source}, "prompt": style, "tex": "2k"}])


# the Knight out of his plate: the body his separate pieces are worn on (rigged and animated by char_pipeline.py)
add("knight_body", [
    {"op": "i2i", "from": {"task": "01a1de89-c867-77ba-ba03-c16651ffbd90"}, "model": "gpt-image-2-5-sunburst",
     "prompt": "The exact same knight from the first image with every piece of steel plate armour and the helm taken off, "
               "the same man in only his arming clothes: a close-fitting quilted dark grey-brown padded gambeson with a high "
               "collar, a chainmail coif hood covering his head and neck and framing a weathered bearded face, brown leather "
               "belts, dark trousers, plain brown leather boots and gloves, and the same dark red scarf. No plate armour, no "
               "pauldrons, no helmet, no shield, no sword, empty open hands. Standing in a clean symmetrical neutral T-pose "
               "with arms straight out to the sides, facing the camera, entire body visible from head to toe. Plain light "
               "grey studio background, even soft lighting, no text."},
    {"op": "i23d", "polycount": 300000, "tex": "4k", "pose": "t-pose"},
])

# Ashen Knight: plate
armour("arm_knight_head", "a closed medieval knight's great helm of clean weathered grey steel: a rounded skull with a raised "
       "central ridge, a narrow horizontal eye slit, small breathing holes on the pointed faceplate, a riveted brass brow band "
       "and a short dark red horsehair crest along the ridge, hollow inside", 100000)
armour("arm_knight_shoulder", "a single knight's shoulder pauldron for the wearer's left shoulder, of clean weathered grey "
       "steel: a large domed plate over three overlapping curved lames with riveted edges, a low upright guard ridge on the "
       "neck side, brown leather straps and a strip of dark red cloth lining", 80000)
armour("arm_knight_chest", "a knight's steel cuirass with no helmet and no arms: a clean weathered grey steel breastplate and "
       "backplate with a raised central ridge, a riveted waist plate, a steel collar at the neck, short plate skirts at the "
       "hips, brown leather side straps with brass buckles and a narrow dark red cloth tabard hanging at the front, hollow "
       "with open neck and arm holes", 100000)
armour("arm_knight_legs", "a single knight's plate greave for one lower leg, of clean weathered grey steel: a long shin plate "
       "with a central ridge, an articulated knee guard with a small fan plate at the side, brown leather straps behind the "
       "calf, hollow inside", 80000)

# Nightfox: moonsteel
armour("arm_fox_head", "a kitsune fox war mask of polished pale silver-violet moonsteel: a stylised fox face plate with a "
       "short pointed snout, narrow slanted eye slits glowing cyan, an engraved cyan crescent moon on the brow, fine engraved "
       "whisker lines on the cheeks, no ears, dark leather strap ends at the sides", 100000)
armour("arm_fox_shoulder", "a single small shoulder guard for the wearer's left shoulder, of polished pale silver-violet "
       "moonsteel: two layered leaf-shaped plates curved like a crescent moon over the shoulder, engraved glyphs glowing cyan, "
       "a trim of dark violet fur along the lower edge, thin dark leather straps", 80000)
armour("arm_fox_chest", "a light chest harness for a small slender fox-person, with no head and no arms: a small sculpted "
       "breastplate of polished pale silver-violet moonsteel with a crescent moon inlay glowing cyan in the centre, a narrow "
       "backplate, crossing dark leather straps with silver buckles over the shoulders and around the ribs, hollow with open "
       "neck and arm holes", 100000)
armour("arm_fox_arms", "a single forearm bracer of polished pale silver-violet moonsteel standing upright with the wrist end "
       "down: a slim curved plate around the forearm with engraved glyphs glowing cyan, dark leather lacing at the back, and "
       "three short curved claw blades reaching down past the wrist end", 80000)

# Unwritten: graftshell
armour("arm_nil_head", "an open-faced helm grown from pale ivory root-bone: a smooth skull cap with a crown of five short "
       "root antlers curling up and back, layered bone cheek guards, an open face, thin mycelium veins glowing teal in the "
       "cracks, dark cord bindings, hollow inside", 100000)
armour("arm_nil_shoulder", "a single shoulder guard for the wearer's left shoulder, grown from pale ivory root-bone: a curved "
       "shell of fused bone plates with three short upward thorn spurs, dark cord lashing, mycelium veins glowing teal and "
       "tiny teal mushrooms along the edge", 80000)
armour("arm_nil_chest", "a chest guard grown from pale ivory root-bone in the shape of an outer rib cage, with no head and no "
       "arms: curved rib plates wrapping round the chest and back from a ridged breastbone, a woven lattice of dark roots "
       "between the ribs, mycelium veins glowing teal, dark cord bindings at the sides, hollow with open neck and arm holes",
       100000)
armour("arm_nil_legs", "a single shin greave for one lower leg, grown from pale ivory root-bone: a long curved bone shin plate "
       "with a knee cap like a knuckle of root, wound with thin pale roots and dark cord, mycelium veins glowing teal, hollow "
       "inside", 80000)

# second forms: the same pieces re-skinned
SKIN2 = {
    "knight": "blackened soot-dark steel plate armour with deep cracks and seams glowing molten ember orange, scorched edges, "
              "charred dark red cloth, dark brass rivets, dark fantasy",
    "fox": "matte black-indigo steel with crescent glyphs and thin edge lines glowing bright magenta and cyan, black leather "
           "straps, dark purple fur trim, dark fantasy",
    "nil": "pale bone and root armour overgrown with lush fungus glowing teal and green, small glowing mushroom caps, moss, "
           "bright bioluminescent veins, dark cord, dark fantasy",
}
ARMOUR_SLOTS = {"knight": ["head", "shoulder", "chest", "legs"], "fox": ["head", "shoulder", "chest", "arms"],
                "nil": ["head", "shoulder", "chest", "legs"]}
for being, slots in ARMOUR_SLOTS.items():
    for slot in slots:
        reskin(f"arm_{being}_{slot}_t2", f"arm_{being}_{slot}", SKIN2[being])

# third forms: one Meshy-made material for each being, worn over the piece's own sculpted detail by the game
# (twelve more re-skins did not fit in the credits that were left)
texture("tex_arm_knight_t3", "polished white-gold armour plate: smooth ivory enamel panels framed by engraved golden "
        "filigree scrollwork with small sunburst motifs and tiny golden rivets")
texture("tex_arm_fox_t3", "mirror-polished silver steel inlaid with deep blue night-sky enamel full of tiny bright white "
        "stars, thin silver constellation lines and a few small pale cyan crescent moons")
texture("tex_arm_nil_t3", "polished obsidian-black bone engraved with dense rows of tiny golden script and runes, "
        "hairline cracks filled with gold leaf")

# the Knight's own sword, now that his hands are empty
add("item_knight_sword", [
    {"op": "t2i", "aspect": "1:1", "prompt": "Concept art of a plain knight's longsword of clean weathered grey steel standing "
     "perfectly upright with the point up: a long straight double-edged blade with a shallow fuller, a simple straight steel "
     "crossguard, a grip wrapped in dark brown leather and a round steel wheel pommel. Single object, centred, seen straight "
     "from the front, the entire sword visible with an empty margin all around. No hand, no person, no stand, no other objects. "
     "Plain light grey studio background, even soft lighting, no cast shadow, no text. Detailed painterly realistic 3D game "
     "asset render, dark fantasy."},
    {"op": "i23d", "polycount": 60000, "tex": "2k"},
])

# the sign of the Armourer's forge in Lastlight: a flat mark for the ground, the banner and the screens
mark("fxtex_armourer", "An armourer's guild sigil: a blacksmith's anvil with a hammer crossed over a knight's helm, inside a ring "
     "of small round rivets, bold clean symmetrical emblem line art,", MARK_W)

json.dump({"exit_when_idle": False, "assets": assets}, open("/home/claude/pipeline/manifest.json", "w"), indent=1)
print("assets:", len(assets))
