# Bridge guessing game: project plan

This file is the full context for building the game. It was written at the end of a design
conversation and a browser prototype. Read it before making changes. The reference physics
lives in `prototype_physics.js` (next to this file). Progression, scoring across levels,
replays and ads are in `rules.md` (next to this file), which wins where the two differ.

Name: **4 Bridges** (the user, 2026-12-16). Project folder: `bridge_guess_game`. The app id stays
`com.bridgeguess.game` and `config/name` stays `bridge_guess_game`: changing them would lose the saves.

## 1. Concept

A mobile game (Android and iOS) in the family of physics bridge games, but the player
never builds anything. Each round shows four finished bridge models spanning the same gap.
The player picks one. Then a convoy of vehicles of increasing weight crosses all four
bridges at the same time, and the weak ones collapse. The score is how long the chosen
bridge lasted.

The game is about judging designs, not making them. Everything the player sees is driven
by a real physics simulation, run live on the device.

## 2. Rules that are decided

- **Four bridges per round, same scenario.** Same gap, same vehicles, different designs.
- **Single choice.** The player picks exactly one bridge.
- **Time is frozen until the test starts.** Bridges are shown in their ideal built shape.
  When the player starts the test, gravity switches on. There is no pre-settling.
- **Some bridges collapse under their own weight** the moment the test starts, before any
  vehicle reaches them. This is intended. Give the bridges about half a second after
  the start before the first vehicle reaches the span, so a self-collapse is clearly
  separate from a vehicle-caused one.
- **Convoy.** Every level has three vehicles (or groups of vehicles) crossing in order,
  heavier each time (decided 2026-12-12). Damage carries over between them (a bridge can
  lose a piece under the first and fail under the second).
- **Stars = vehicles survived.** 0 stars if the bridge fell at the start or under the
  first vehicle, 1 if it carried the first only, 2 for the first two, 3 for all three.
  Time of failure is only a tiebreaker or display value, never the main score, because it
  is sensitive to tiny numeric changes.
- **The player gets what they see (decided 2026-12-12).** The phone runs the simulation
  live and the stars come from that run, not from the stored labels. The stored labels
  are only used to choose a level's four designs (one for each of 0 to 3 stars). They
  agree because the simulation is deterministic: every design kept has the same stars with
  vehicles a few percent lighter and heavier (15% on easy levels, 3% on the hardest), far
  beyond any rounding difference, and a check
  run on each target device (Android, iOS) must reproduce the stored results exactly
  before release. If a device ever disagrees, it still shows and scores what it
  simulated.
- **All four run at once** after the pick. The vehicle drives off the edge into the gap
  when a bridge is gone; it does not stop.
- **Replay on demand** for any of the four bridges after the test.
- **Fixed camera.** No camera movement during the run. All four views are framed the same.
- **A bridge that lets the vehicle across and then collapses behind it counts as holding.**

## 3. Worlds

Eight worlds of 30 levels, played as runs, with star totals to unlock each world. The
rules for runs, checkpoints, unlocking, replays and ads are in `rules.md`.

Each world has its own set of building pieces, its own landscape, its own vehicles, and
its own material behaviour (the simulation treats materials as sets of numbers, so a
world is mostly a parameter table plus a visual style).

| World | Pieces | Vehicles | Look |
|---|---|---|---|
| Workbench (lab) | Balsa, copper pipe, red thread, plaster | Weighted test carts (for example 1 kg, 2 kg, 5 kg) | Lab table, green cutting mat, steel blocks, glassware, a whiteboard |
| Toy room | Lolly sticks, plastic beams, yarn, toy blocks | Toy car, wind-up train | Thick bright pieces, warm wooden floor, a rug for the river |
| Green hills (real world) | Timber, steel, steel cable, stone | Pickup, van, truck, bus | Faceted valley, river, farm, warm sun |
| Wasteland | Scrap wood, scrap steel, chain, aged concrete | Rusty pickup with bull bar | Bleached canyon, dry riverbed, wrecks, dusty orange and teal light |
| Space | Carbon fibre, alloy, tether, printed regolith | Moon rover | Grey moon canyon, black sky, stars |
| Industrial | Creosoted timber, wrought iron, eyebar chain, brick | To be decided (horse cart, traction engine, steam locomotive suggested) | Brick mills and chimneys, canals, sooty brick, bottle-green and black paint, hazy grey-gold sky |
| Mountain jungle | Bamboo, hardwood logs, rope, dry stone | To be decided | Deep green gorges, waterfalls, mist, terraces, old stone ruins |
| Urban | Aluminium, steel box girder, stay cable, precast concrete | Car, taxi, bus, lorry, tram (suggested) | Skyline, river or canal between embankment walls, road markings, street lamps, traffic |

**Green hills is world 1 (decided 2026-12-12)**: the setting players know best. It is
built first and is the most polished world; the others come later.

**World order (decided 2026-12-13):** Green hills, Industrial, Toy room, Mountain
jungle, Workbench, Urban, Wasteland, Space (`game/worlds.gd`). The stars needed to
unlock a world and its checkpoint targets go with its position, not with the world.

**Idea, not decided (2026-12-14): the same places at another time.** The Wasteland
could reuse some of the Green hills scenarios as the same place later in time, in its
own look: the same valley, river bend and banks, even the same buildings, now
run-down (the farmhouse roofless, the fences broken, the river dried to puddles, the
old bridge's abutments still standing). Industrial and Urban could do the same, as
the place in an earlier or a later age (the brook with a mill and a canal, then built
up with embankment walls and street lamps). A player would recognise a place across
worlds, which gives the worlds a story without words. It also saves work: the
scenario's landform, gap and banks carry over, and the world restyles the ground,
scenery and buildings. This would go further than the note in section 4 that
scenarios are reused "sparingly": decide how many places carry over per world (a
few recognisable ones, most still the world's own) before building those worlds.
Keep in mind: each world has its own materials and vehicles, so a carried-over
place gets its own pool of designs and labels.

**Workbench and tutorial (decided 2026-12-12).** The Workbench stays as a world: a
model-testing lab (fifth in the order below). The tutorial is not a world: it uses the blueprint look (white line
on blue), introducing each role's rule once, with no stars. A classroom challenge
(spaghetti, skewers, string) was considered and not chosen.

The world list was set on 2026-12-12: eight worlds in all. Space, Industrial,
Mountain jungle and Urban were added that day. Urban uses modern city materials, so it
does not repeat the green hills set; its steel is smooth welded boxes, not bolted trusses.
Seven worlds is a lot for a casual game: later worlds may come as updates after launch. The Industrial world fits the roles with real
materials of its era (brick railway viaducts, riveted wrought iron, eyebar chains of the
early suspension bridges); cast iron appears there only as detail (railings, lamp posts,
bearings). The Mountain jungle exists to give rope its iconic bridge, a walkway across a
gorge, and gives stone a second, rougher home. Medieval and ancient Rome were considered
and not chosen: neither has an honest "strong" material, and their timber and stone
repeat other worlds. Rome may return as a special world if it brings a new rule
(pontoon bridges that float).

**Materials per world (decided 2026-12-12).** Four materials in a world: this is a
casual game. The sets differ between worlds, but a material can have a counterpart in
another world with a different name and look and the same strengths. The four roles come
in two pairs of opposites (light and strong, pull and push), each with a rule a player
can see and a bridge shape it suits:

| Role | Behaviour | Lab | Green hills | Urban | Industrial | Mountain jungle | Wasteland | Space | Toy room |
|---|---|---|---|---|---|---|---|---|---|
| Light | Cheap and light, weak | Balsa | Timber | Aluminium | Creosoted timber | Bamboo | Scrap wood | Carbon fibre | Lolly sticks |
| Strong | Strong when pushed and pulled, costly | Copper pipe | Steel | Steel box girder | Wrought iron | Hardwood logs | Scrap steel | Alloy | Plastic beams |
| Pull only | Holds only when pulled | Red thread | Steel cable | Stay cable | Eyebar chain | Rope | Chain | Tether | Yarn |
| Push only | Holds only when pushed; teaches arches | Plaster | Stone | Precast concrete | Brick | Dry stone | Aged concrete | Printed regolith | Toy blocks |

Lab looks: balsa is pale square sticks with a steel pin through each joint and a balsa
sheet deck; copper pipe is about twice as thick as the balsa, with darker soldered fittings at the joints and a grey card deck
(brass rod was tried first and dropped: it looked too much like balsa); red
thread has a knot at each end; plaster is white cast blocks, which like the real thing are
strong pushed and brittle pulled. The plaster arch springs from steel blocks on the
cutting mat.

The world data lives in `world/material_sets.gd`, shared by the showcase and the
Materials strips.

**Strong looks strong.** In every world the strong piece is drawn about twice as deep as
the light one (`LIGHT_D` 0.036 against `BEAM_H` 0.072 in `world/real_bridge.gd`), so
players read it as the stronger choice at a glance, before any colour or label.

Stone replaced brick as the green hills' push-only material on 2026-12-12: an old stone
arch is the classic country bridge, and brick moved to the Industrial world, where brick
viaducts are the bridge of the era. All 32 materials are built and shown in the
showcase. Scenes exist for the lab, green hills, wasteland, space and toy room; Urban, Industrial
and Mountain jungle have materials but no scene yet.

Looks. Green hills stone: dressed golden limestone blocks set on end, so an arch shows a
ring of voussoirs, a few weathered green, and low stone walls with flat coping along the
deck. Urban: aluminium is pale square tubes with a groove along each face and a ribbed
plank deck; steel box girders are smooth blue boxes, welded, with node blocks instead of
plates; stay cables are white with grey sockets; precast concrete is clean pale segments
with a slim steel railing. Industrial: creosoted timber is tarred
dark brown-black; wrought iron is riveted plate or lattice girders painted bottle green;
eyebar chain is flat grey iron bars joined by pins; brick is small sooty red brick with
a course of blue-black engineering brick underneath. The creosoted timber deck carries a
railway on sleepers; the wrought iron deck is granite setts. Mountain jungle: bamboo is pale, thin and ringed,
lashed at the joints; hardwood logs are thick, dark and round, bound with rope lashings;
rope is twisted fibre with knots at the ends; dry stone is rough stacked stones without
mortar.

The four worlds and their sets were picked on 2026-12-12. The showcase
(`style_test/showcase.tscn`) shows a sample of all sixteen in one view on a plain
backdrop, a row per world and a column per role: two truss panels for light and strong,
a post with two cables for pull, a small arch for push. The Materials scene
(`style_test/materials.tscn`) shows each one as a game strip in its world, grouped by
world or by role.

Space looks: carbon fibre is thin dark round tubes with pale alloy sleeves at the ends;
alloy is white box girders with an orange stripe and a white plate deck with orange
kerbs; tether is flat orange straps with grey buckles; printed regolith is grey blocks
printed from moon dust, with print lines on their faces, built as an arch from printed
abutments. Toy room looks: lolly sticks are overlapped and glued with no joint plates,
with a deck of sticks laid across; plastic beams are one bright colour each, with a row
of holes and white round hubs at the joints; yarn is a purple cord with a knot at each
end; toy blocks are chunky painted blocks in random colours, built as an arch from block
stacks, with a wooden ruler as the deck.

A fifth "heavy" role (reinforced concrete: very strong, very heavy) was prototyped and
dropped: its rule can't be seen at a glance and it overlaps steel and brick. A world may
swap one role for a material of its own only if it brings a new rule (pontoons that
float, ice that cracks), not a heavier version of an old one. The concrete builder is
kept in code.

Green hills looks (prototyped in the style test, `world/real_bridge.gd`): timber is two
sawn boards side by side with black iron strap plates and a plank deck; steel is painted
I-beams with bolted gusset plates and a concrete deck; cable is dark steel rope with end
sockets; brick is courses of brick on mortar with stone springer blocks and brick
parapets. Timber and steel form two trusses, one each side of the road; brick runs across
the full width (arches, columns).

**Wasteland (2026-12-12).** The canyon became a post-apocalyptic wasteland
(`world/wasteland.gd`, built on the canyon's landforms): bleached rock, a dry riverbed of
cracked mud with stagnant puddles, sand drifts and wrecks, a broken road with potholes,
a scrap fort selling fuel with a fire in a drum, a rusted water tank, a windmill with its
blades gone, leaning telephone poles, tyre piles and oil drums. Dusty haze, a harsh sun
and an orange and teal grade. The vehicle is a rusty pickup with a bull bar, a mismatched
door and a spare tyre on the roof. Its bridges are salvage: scrap wood is weathered grey
planks set a little crooked; scrap steel is grey box beams welded from offcuts, with
weld bands and a few rust patches, on a patchwork plate deck; chain is heavy links;
aged concrete is cast in short stained sections with cracks between them, rust running
down the sides and rebar showing at broken corners, built as an arch with a patched road
and what is left of a railing. Abutments are cracked concrete patched with oil drums or
railway sleepers, or full height with broken slabs against them for the arch, with
stacked tyres at the bridge corners. FUEL is painted on the scrap fort's roof so it
reads from above.

Each material keeps the colour family people expect, whatever the world: steel reads
grey or painted, wood reads brown, concrete reads pale grey. Age and wear go on top
(rust patches, stains, crooked planks), never in place of it. Crushed car blocks were
tried for push-only and dropped (2026-12-12): too colourful, and they did not read as
something that holds. The earlier canyon (blue steel bridge,
river, diner) is kept in code (`CANYON` in the style test).

Bridge detail matches the world (2026-12-12): no detail smaller than about two pixels in
a strip (no bolts or thin bracing rods); bridge faces are cut into small triangles with a
slightly different shade each, like the faceted ground; joint plates are angular and close
in colour to the members, so they never read as round pins. Detail steps down from the
bridge: the abutments and approaches match the bridge (concrete seat with steel bearings
under steel, dressed stone with a timber sill under timber, full-height stone under a brick
arch; stone or concrete posts at the bridge corners; W-beam guard rails with flared ends),
and the scenery further away stays simpler.

Within a world, each material has one fixed colour and one fixed shape (thick stick,
thin string, chunky block). Shape as well as colour, so it reads at small size and for
colour-blind players. A blueprint (white line on blue) look is reserved for non-gameplay
screens: the tutorial, a one-page explainer at the start of each world, a "why it broke"
view, credits.

**Visual style (decided 2026-12-12 from the style test scene).** One style across all
worlds:

- **MUST (the user, 2026-12-16): everything is faceted low poly**, in every world: round
  shapes (balls, animals, wheels, boilers, pots, rings) are cut into a few flat faces that
  can be seen, never shaded smooth. Check every new toy, animal, vehicle and prop close up
  beside the older ones before showing it.
- Bridge pieces and vehicles are plain solid shapes with flat colours and soft shadows.
- **MUST (the user, 2026-12-17): one level of detail and one set of sizes for every new place**, in
  every world. People: `folk` (world/hills_mill.gd), size 0.26. Vehicles: as detailed as those of
  tools/make_hills.gd, sized to match the people. Landscape: as Green hills' and the jungle's
  (world/hills_land.gd, world/jungle_base.gd). Compare a new place with a finished one before it is shown.
- Natural ground (canyon banks, cliffs, moon surface, rocks, trees) is faceted: flat
  triangles, each a slightly different shade.
- Made or calm surfaces are plain and flat (no bumps): water, roads, floors, rugs, toy blocks.
- Water carries a faint mirror reflection of the bridge and scenery (strength 0.13). The
  full-strength reflection and no reflection were both tried and set aside.
- Indoors everything round is faceted too, soft or painted (until 2026-12-16 only soft
  things were, which left a smooth elephant beside faceted bears).
- Each scene is a full world that fills the view. No cut-out diorama tiles, because that
  is the Poly Bridge look.
- A dusk lighting (low orange sun, haze, glow, street lamps, headlights) was built and set
  aside: it looks good large but makes the bridge harder to read in a strip. Its code is
  kept (`DUSK_CANYON` in the style test) in case we return to it.
- Tried and rejected: toon shading with outlines, a rounded "storybook" look, a desk lamp
  lighting variant, and fully faceted water.

Sets built so far in the style test: Canyon (outdoor, with a river), Green hills, Lab (lab table with equipment), Moon (dry canyon,
for the Space world) and Toy room.

Outdoor scenes are faceted (decided 2026-12-12). The same detailed valley was built in
both styles to compare them (faceted and smooth, from one layout in
`world/hills_smooth.gd`); the smooth versions of the valley and the moon are kept in code
but not shown. The faceted look is applied to any scene by the model's `flat_shapes`
switch, which cuts round shapes down to a few flat faces with a shade per face. Poly
Bridge 3 has moved to smoother faces, so faceted ground also sets us apart from it.

Bridge materials: the Toy room, Lab and Moon worlds each get their own bridge materials.
Real-world settings (Canyon, Green hills and the like) use real-world materials, drawn in
a style that is not Poly Bridge's. Tilt-shift miniature was tried and
dropped (it doesn't read in the narrow strip). Papercraft (paper grain, fold creases, light
cut edges) was tried and set aside when faceted was chosen; the model still supports it
(`paper = true`).

Setting faceted apart from Poly Bridge (2026-12-12):

- Real-world bridges are painted steel (`bridge = "steel"`): I-beams meeting at bolted
  gusset plates, a concrete deck with kerbs on floor beams, crossed bracing along the top,
  and steel rope with end sockets for cables. No round joint pins, which are Poly Bridge's
  look. The paint colour is set per scene (blue-grey in the canyon, red oxide in the hills).
- Outdoor light: a lower warm sun with cool blue shadows, a sky that goes from a warm pale
  horizon (also the fog colour) to blue overhead, and a slight warm/cool colour grade.
- Plain faceted shading, no edge lines (decided 2026-12-12). Two edge treatments were
  tried on the canyon and set aside: ink outlines (a full-screen pass drawing dark lines
  where depth jumps) and facet edges (a thin light line on each facet). Both are kept in
  code (`outline = true`, `facet_edges = true`). The bridge materials are what sets the
  look apart from Poly Bridge.

The art direction is low poly 3D. It must not look like a copy of Poly Bridge: the
differences are the four-at-once layout, the pick-one interface, the block sets per
world, and our own vehicles and UI.

## 4. Content: how bridge designs are made

**Scenarios (decided 2026-12-12).** A scenario is the gap a round is played on: span,
bank heights, anchors (road ends, cliff faces, rocks in the river, hooks above), areas to
keep clear, soft ground that takes no pins, and the convoy. They are data in
`world/scenarios.gd`, in simulation units, and drawn for review by
`style_test/scenarios.tscn`. Green hills is the first world to be built, with 10
scenarios: Brook, Mill river, Wide river, Rock in the river, Up the valley, Barge
channel, Under the power line, Crag and meadow, Soft banks, Gorge. A scenario may be
reused in another world under a new skin (the rock in the river becomes a broken pylon in
the wasteland), but sparingly: most of each world's scenarios are its own.

**Pools and loads (decided 2026-12-12).** Each scenario is three levels (tiers 1, 2, 3,
easy to hard), so Green hills has 30. A scenario has a pool of about 40 designs,
and the world has a list of test loads (`world/loads.gd`): three vehicles each, heavier in
turn, some stopping halfway across for 2 s (a still load in the worst place). Every design
is tested against every load. Each time a level is played it draws a load its tier allows
and four designs from the pool: one that gets 0 stars under that load, one 1, one 2 and
one 3, so there is always one best answer and near misses still score. The draw
(`world/round_draw.gd`, shared by the game and the tools):
- Tier 1 draws from the lighter loads, needs results with a 15% margin and holders below
  90% of breaking, and favours designs that look as strong (or as weak) as they are,
  from four different families.
- Tier 2 adds loads with a vehicle stopping; 8% margin, holders below 95%.
- Tier 3 draws from every load; 3% margin, holders below 98%; favours designs that look
  stronger or weaker than they are, and weak links and other variants.
- Higher tiers draw bridges closer in what they can carry (decided 2026-12-12): results
  near the edge (a small margin) and holders that come close to breaking are favoured.
- When no design reaches a star count with the tier's margin, that star count uses the
  next tier's margin (the Barge channel, where barges leave few possible designs, plays a
  little tighter at tier 1 rather than losing loads).
- A bridge that starts breaking under its own weight still scores every vehicle that
  gets across before it collapses (decided 2026-12-12: the player gets what they see).
- No two bridges of the same shape in one round (decided 2026-12-12): if they share
  half their pieces or more (by where the pieces run, whatever the material), the
  material alone gives the answer. This keeps a design apart from its material swaps,
  its missing-piece variants and hybrids built on it.
  From tier 2 the same pattern at another height counts as the same shape too (a taller
  Warren truss, a higher arch, taller cable-stay towers): joints are compared by their
  position along the span and whether they are above or below the road. If a load can
  only make a round with two alike, the draw tries another load.
- A bridge that falls on its own may appear in about a third of tier 1 rounds, a fifth
  of tier 2 and a tenth of tier 3.

**Level order: a staircase (decided 2026-12-12)**, `world/levels.gd`. A new scenario at
tier 1, then the ones before it come back a tier harder: Brook 1, Mill river 1, Brook 2,
Wide river 1, Mill river 2, Brook 3, Rock in the river 1, ... Gorge 3. Difficulty rises
smoothly, scenarios keep rotating, and each returns harder.
Because every play is a fresh draw, a repeat attempt is a new puzzle, and a design seen
before may score differently under another load.

Green hills vehicles: car (light, fast), pickup, van, tractor (heavy for its size, slow),
truck, tanker (long, heavy), bus.

**Loads step up enough for their tier (learnt 2026-12-12).** A tier 1 result must hold
with every vehicle 15% lighter or heavier, so each vehicle in a tier 1 load must weigh at
least 1.35 times the one before (1.15 / 0.85); otherwise no bridge can carry one and
break under the next with that margin. Tier 2 (8%) needs x1.17, tier 3 (3%) x1.07.
Weights: car 13, pickup 15, van 19, tractor 22, truck 28, tanker 30, bus 32. Tier 1 loads
are therefore like car, van, truck; pickup, van, tractor only appears at tier 3.

**Designs are generated per scenario**, not drawn by hand and not shared as one pool
across a world, because they have to fit each gap's anchors. A generator combines
families (trusses above or below, arches, cable stays, suspension, cantilevers, knee
braces, king and queen posts), their settings (depth, bays, height), deliberate flaws, and
the choice of material for each piece (the same shape can hold in strong pieces and fail
in light ones, or fail with rope where a strut is needed). The simulation labels them, a
script builds each scenario's pool from the clearly different ones.

**To do (asked 2026-12-13): a few more bridge designs per pool, made as the same design
with different materials** (its pieces in another material, for example timber where
it was steel, rope where it was a cable). They join the pool like any other design and
are labelled by the simulation. Being material swaps, the rule above keeps two of the
same shape out of one round, so they meet the player in different rounds.

**Rule (asked 2026-12-14): in harder levels, arches must not be the strongest designs.**
Players notice arches are strong and start picking the arch without reading the bridges.
Brook now: 3 of its 7 arches pass every test set, and in the hardest sets (19, 20, 26,
27) only 5-6 of the 40 designs pass, 2-3 of them arches; the other 4 arches always fail.
So, from the middle levels on:
- deal failing arches as decoys (in Brook, the 4 that always fail), and in a round
  with a passing arch, at least one other family that does as well or better;
- each pool needs strong designs from other families (trusses, braces, hybrids) that
  beat its arches on the hard test sets, and arches with flaws (thin ribs, light
  material, rope hangers) that break under the heavy loads;
- check it per pool: in the hardest sets, arches at most a fair share of the designs
  that pass, and never the only family that passes.

Designs are made once, offline, and shipped as data. Nothing is generated on the device.

1. **AI proposes designs** as data: a list of joints and a list of pieces, using only the
   world's block set. Include deliberately flawed ones (missing diagonal, support on one
   side only, truss that stops short) and unusual ones, not only textbook types.
2. **The simulation labels them.** Each design is run headless against every vehicle
   convoy and gap used in that world. Store: vehicles survived (0 to 3), time of failure,
   whether it fell on its own, and the peak stress ratio (how close it came to breaking).
   Labels always come from the simulation, never from anyone's opinion.
3. **A script filters.** Reject designs that are disconnected or borderline (peak stress
   ratio close to 1 for a holder, or a failure that only just happens).
4. **No manual approval (decided 2026-12-12).** The generator's designs proved good enough
   that the pool is built automatically. The review sheet stays as an optional tool: a
   rejected design leaves the pool, an approved one is always kept.

The pool is per scenario, not per world, because designs have to fit the gap's anchors.

**Vehicle models (decided 2026-12-12).** Kenney's kits, all CC0: Car Kit for Green hills
and Urban (separate wheel models, which suit the simulation's two wheel points, and crash
debris for failures), Toy Car Kit for the Toy room, Train Kit for Urban double-decker
bridges with track. Listed in `assets/CREDITS.md`.

## 5. Technical decisions

- **Engine:** Godot 4.8, GDScript (not C#), Mobile renderer. Minimum Android 9.
  iOS export will be done on a Mac with Xcode; development is on Linux.
- **Physics is custom and 2D.** Do not use Godot's physics engine for the bridges. Port
  the simulation in `prototype_physics.js`. Bridges only move in their own plane.
- **Rendering is 3D.** Each piece is drawn as a simple 3D shape, duplicated on both sides
  of the deck, positioned every frame from the 2D simulation state. Low poly, flat shaded.
- **Determinism.** Fixed timestep, results identical on every device. The same design
  must always give the same label. Keep the simulation free of anything frame-rate
  dependent; step it from an accumulator.
- **Pieces are generated from data** at runtime (they flex, snap, and fall), not modelled
  by hand. Only vehicles and scenery may be static models.
- **Orientation and layout:** portrait phone, four full-width strips stacked in a column,
  one bridge each. Tapping a strip selects it. An optional full-screen view per bridge.
- **Version control:** git, commit before and after each working session.

### Sharing a test as a clip (planned 2026-12-14, not built)

After a test, the pick's card has a "Share clip" button (beside Watch again; for
now it says "coming soon"). It makes a short video of the test and opens the phone's
share sheet, so the player can post it to TikTok, YouTube Shorts, Instagram Reels and
similar sites, or send it to a friend.

**What the clip shows.** Vertical 9:16, 720 x 1280, 30 fps, about 10-20 s:
1. About 1.5 s: "Which bridge holds?" over the level's four bridges, the pick lit.
2. The picked bridge's test, full height: the same 3D scene with a taller framing,
   the three test chips with their stars filling, the collapse if it fails.
3. About 2 s: an end card with the stars, the game's name and icon, and a line
   inviting viewers to try it ("Can you pick the bridge that holds?").
A failed test may be the most shared moment: keep collapses whole, not cut short.

**How it is made: replayed, not recorded.** The simulation gives identical results on
every run (Watch again already relies on it). So the clip does not record the screen:
when Share is tapped, the game replays the pick's test in a separate SubViewport of
its own size, one fixed step per frame, and reads each finished frame back. This
gives a clean picture (no buttons, gauges or other cards), a steady 30 fps whatever
the phone manages live, and needs no screen-recording permission. Screen recording
(Android MediaProjection, iOS ReplayKit) was considered: it asks the player for
permission every time, records the whole screen and the phone's own frame rate.

**Encoding.** Godot has no video encoder for a running game (its Movie Maker mode only
works from the command line), so each platform encodes:
- Android: a small plugin (Kotlin, Godot's Android plugin system) with MediaCodec
  (H.264) and MediaMuxer (MP4). Frames go in as images drawn onto the encoder's
  input surface; the file is written to the app's cache folder.
- iOS (when the iOS build is made): a plugin with AVAssetWriter.
- Desktop (development only): the frames as PNG files, to review the clip's look.

**Sharing.** Android: an ACTION_SEND intent with the file as video/mp4 through a
FileProvider. iOS: the share sheet (UIActivityViewController). The phone's own share
sheet lists the clip apps the player has. Neither needs a storage permission. The game
uploads nothing and needs no account. The latest clip is kept, so sharing it again is
instant; older ones are deleted.

**Making it on the phone.** A progress overlay over the card ("Making your clip" with a
bar and Cancel) while it renders. Reading 720 x 1280 frames back from the GPU may cost
around 10-30 ms each on the Sony, so a 15 s clip would take about 5-15 s: measure first,
and if it is too slow, render at 540 x 960 or hand the frames to the encoder without
reading them back. Sound: none until the game has sounds; then the clip gets an audio
track made from the test's events (snaps, creaks, the vehicle), mixed in the plugin.

**Order of work.**
1. The clip scene and the replay driver, desktop only, writing PNG frames: settle the
   framing, the opening, the end card and the length.
2. The Android plugin (encode and share) and the progress overlay; time it on the Sony.
3. Sound in the clip, once the game has sounds.
4. iOS, with the iOS build.

**Ask before building:**
- The game's name and icon for the end card and the corner of the clip (not decided).
- A store link or a short line in the shared post's text (many apps ignore the text).
- Whether the opening shows all four bridges (the guess) or only the pick.
- No reward for sharing (stars, retries): app stores and the clip sites' own rules
  discourage rewarded sharing, and it would add to the rules in section 8.

**Other languages.** Button words may be longer than in English. The pick's button
row already fits itself: smaller words (down to 12 px), then icons alone, from the
left. Translations should still keep these words short.

## 6. The game screen (from the mockup)

Portrait, 390 x 844 reference size, top to bottom:

1. Header: back button, world name ("Green hills"), "World 1 · Test 4 of 12", star total.
2. Test load bar: the convoy in order, for example 1 kg, 2 kg, 5 kg.
3. Four strips labelled A to D, each a three-quarter view of one model spanning two
   blocks on the workbench, with the first cart waiting on the left block.
4. Footer while choosing: "Which model lasts longest?", a line explaining the stars, and
   the start button ("Release the clamps").
5. Footer after the test: stars earned, which model was best, "Watch again", "Next test".

States of a strip: unselected (neutral border); selected (green border, "Your pick" tag);
after the test every strip shows its stars and a short reason ("Carried all three",
"Snapped under 5 kg", "Fell on release"), and the picked strip's border is green for
3 stars, amber for 1 or 2, red for 0.

## 7. Reference physics (`prototype_physics.js`)

The prototype is a spring network with explicit integration:

- Nodes with mass; beams are stiff springs with damping; cables carry tension only.
- A beam breaks when its strain exceeds its material limit, and is replaced by two
  dangling half pieces.
- The vehicle is two wheel particles joined by a stiff link. Wheels collide with deck
  beams by a penalty force that is also applied back to the beam's two nodes. A drive
  force along the deck holds the vehicle at its target speed.
- Timestep 1/600 s, 10 substeps per rendered frame, gravity 300 units/s².
- World: gap 300 units wide with deck joints every 50 units, banks at x = 60 and x = 360,
  deck at y = 100, y pointing down.

Important difference from the planned game: the prototype settles each bridge under its
own weight for 2400 steps before showing it, with breaking disabled. The game will not
do this (see section 2). Keep settling as a switch so the port can be checked against
the prototype first.

### Expected results for checking the port

With settling on, single vehicle, prototype values (car mass 13, van 19, truck 28).
"held" means the vehicle reached the far bank. The number is the peak stress ratio.

| Design | Car | Van | Truck |
|---|---|---|---|
| warren | held 0.54 | held 0.76 | failed |
| warrenGap | held 0.99 (borderline) | failed | failed |
| archBraced | held 0.81 | held 0.88 | failed |
| archPosts | failed | failed | failed |
| cableStay | held 0.49 | held 0.71 | held 0.81 |
| cableHalf | held 0.76 | held 0.92 (borderline) | failed |
| strutBraced | held 0.49 | held 0.70 | failed |
| strutShort | held 0.88 | failed | failed |
| trussShort | failed | failed | failed |
| kingPost | failed | failed | failed |
| strutOne | failed | failed | failed |
| cableOne | failed | failed | failed |
| trussSparse | failed | failed | failed |
| underTruss | held 0.55 | held 0.74 | failed |

The port should reproduce every held/failed result except possibly the two marked
borderline, and peak ratios within a few percent. GDScript floats are 64-bit, the same as
JavaScript numbers, so a faithful port should match closely.

## 8. Milestones

1. **Port the physics. Done 2026-12-12.** `sim/bridge_sim.gd`, with the 14 prototype
   designs in `sim/prototype_designs.gd`. `tools/test_sim.gd` runs every design with every
   vehicle and compares each run with the JS prototype's own output
   (`sim/reference.json`, made by `node tools/sim_reference.js`): all 42 runs are
   identical to the last digit, and the set takes about 5 s. Run it with
   `godot --headless --path . --script res://tools/test_sim.gd`. Found while porting: in
   archPosts and archBraced with the truck, joints fly off to infinity (NaN) after the
   collapse; the game needs a guard for that before it draws a run.
2. **New rules in the simulation. Done 2026-12-12.** The gap comes from the scenario
   (`set_gap`), designs are data built onto a scenario by `sim/design_builder.gd`, and the
   four roles are piece types: light, strong, pull (slack when pushed) and push (slack
   when pulled, parts once stretched 25%). No settling; gravity comes on over 0.6 s so a
   bridge is not hit by its whole weight in one step; a 1 s start delay; convoys cross one
   vehicle at a time with damage carried over; results are vehicles survived, first break
   time and whether it fell on its own. Joint speed is capped in game mode so wreckage
   cannot fly off to infinity. The prototype test still matches the JS exactly.
   `tools/test_scenarios.gd` runs a first set of families (`sim/families.gd`) on every
   scenario and run. Role values are a first guess. Findings: a truss with rope
   diagonals falls on its own (right: half its diagonals are pushed); stone arches fall on
   their own because a parabola is not the line their forces follow, and pieces that only
   push fold off that line, as real masonry does. Later fixed in part (milestone 5): arches
   can be shaped by their loads, and stone is now stiff (EA 4 000 000, breaks at 1%
   strain: the same crushing force as before). Before, a flat arch squashed a few percent
   under its own weight and its crown dropped far enough to pull the posts apart. Flat
   stone arches on the wide rivers still fall, as they would in real life.
3. **One 3D test scene.** A single Green hills bridge drawn in 3D from the simulation,
   with the real materials and a vehicle. Fixed three-quarter camera. This is
   for judging the look; expect several rounds of visual feedback with screenshots.
   **3D level view, first version 2026-12-13** (`world/level_view.gd`, level screen arg
   `3d`). Each strip is a 3D view in the Green hills picture's look and light. The
   ground is built from the same shapes the simulation collides with
   (`sim/design_builder.gd` `ground_shapes`): banks run along the river, the rock in
   the river is a block as wide as the bridge, the crag has a road-wide tunnel. Every
   piece is built once with `world/real_bridge.gd` (light timber, strong steel, pull
   cable, push stone, steel deck) lying along x, then placed between its joints each
   frame and stretched to its length; snapped halves are built when the simulation adds
   them; joints turn with their first unbroken piece. The vehicle is the picture's
   pickup, stretched to each vehicle's wheelbase and coloured like the 2D drawing. To do:
   real models for the other vehicles, a more natural rock and banks, joint plates left
   floating when their pieces snap, load tint, one shared scene for the four strips
   (each strip builds its own now), and the phone's frame rate.

   **Level 1 in the world picture (2026-12-13):** Brook is marked `picture` in
   `world/scenarios.gd`, so its 3D view is the world picture's valley
   (`world/hills_faceted.gd`: farm, road, river, signs), fitted to its gap: `half`,
   `water_y` and `bed_y` set the span, water and river bed, and `flush` puts concrete
   abutment faces at the road ends, straight down to the bed, with the soft banks kept
   out of the bridge's path, so the scene is what the simulation collides with. With
   the defaults the world picture is unchanged (checked pixel for pixel).
   **Tests by number (2026-12-13):** the level screen names tests, not vehicles: the
   load row shows Test 1, Test 2, Test 3 with a star each, and the strips say "Test 2",
   "Broke in test 2", "Passed all three tests".
   **Vehicles from the Car Kit (2026-12-13):** `world/level_view.gd` uses Kenney Car Kit
   models: car sedan, pickup truck (Kenney's pickup), van van, tractor tractor, truck
   truck-flat, tanker and bus the green delivery van (fire and garbage trucks are for
   Urban). Each is scaled so its axles are the simulation's wheelbase apart, standing on
   the road under the simulation's wheel centres; one wider than the road between the
   trusses (0.42) keeps that width and is lengthened instead (the bus). Wheels turn as it
   drives. `tools/vehicle_sheet.gd` shows each on level 1's bridge (with --write-movie).
   **Pairs of vehicles (2026-12-13):** a vehicle always weighs the same (car 13, pickup 15,
   van 19, tractor 22, truck 28, tanker 30, bus 32), so a vehicle that crossed a bridge
   always crosses that bridge. Heavier tests come from pairs instead: a convoy step
   "car+car" is two cars crossing together, the second 34 behind (rear wheel to front
   wheel, past their radii), at the slower one's speed, stopping together; it passes when
   the second is across. Ten pair loads in `world/loads.gd` (marked `pairs`); only
   scenarios with `pairs = true` draw them, so far Brook (level 1). Labels version 4,
   which also stops the labeller copying a "fell before the first vehicle" result to
   other loads when something still got across. Single vehicles give exactly the results
   they did (prototype comparison, and a sample of Brook re-run on old and new code).
   **Models that fit the Car Kit (2026-12-13):** a new vehicle must look like the Car Kit
   (chunky body 1.5 wide, grey-blue wheels with light hubs, flat colours, no texture
   detail). The downloaded CC-BY "Truck Tank" (KolosStudios, Poly Pizza) did not: army
   green, rusty, black octagonal wheels, three thin axles. So the tanker is built by
   `tools/make_vehicles.gd` from the kit's flatbed carrying a flattened steel drum in the
   kit's greys (assets/vehicles/built/tanker.tscn). The rusty download is kept for the
   wasteland world (assets/vehicles/truck_tank, credit required: assets/CREDITS.md). The bus is
   Quaternius's school bus body (CC0) in the kit's palette on the van's wheels
   (assets/vehicles/built/bus.tscn); its axles sit closer than the source's so the
   game's wheelbase scaling makes it the biggest vehicle. (Removed the same day: the
   user did not like it.) Fitting includes detail: the kit's vehicles are 2000 to 2600
   triangles (body 500 to 900); the tanker is 2676 (`tools/poly_count.gd`).
   **Few vehicles per world (2026-12-13):** a world keeps a short vehicle list so
   players learn what each weighs; pairs give the variety and the heavier tests.
   Brook (level 1) has `vehicles = car, van, tractor, truck`: Loads.for_scenario skips
   any load using another, and seven loads remade from those four were appended (pool
   files keep loads by index, so nothing is inserted or removed). The pickup, tanker
   and bus stay in the other scenarios until they are re-tested with the same list
   (the bus shows as the delivery-flat placeholder there). Quaternius's Cars pack (7 cars) is in
   assets/vehicles/quaternius_cars for other worlds, but as shipped it is sleeker and
   heavier (2950 to 3300 triangles) than the kit: it needs the same treatment first.
   `tools/model_lineup.gd`
   renders models side by side at the same width for checking a new one against the kit.
   **Level screen look (2026-12-13):** the header is a band of blueprint paper like the
   world screen: back, the level number in a white stop ringed in green (as on the run
   map), the world's name in bold capitals over "LEVEL n OF 30", the run's stars in a
   dark pill, then the next target and replays. The tests bar shows each test's number,
   its vehicle (both for a pair) as rendered from the 3D models
   (`tools/make_vehicle_icons.gd` -> assets/vehicles/icons, one scale for all, so sizes
   compare), a small stop sign when it stops, and its star. The picked bridge gets a thick
   bright-green frame with a glow and a bigger "Your pick" tag; the other three dim while
   choosing. Buttons are the world screen's: the flat green one to go on, the white
   "paper" one beside it (ui_kit Chunky now takes Button text and fades when disabled).
   3D is the level screen's default; arg `2d` brings back the flat drawing.
   **Bridge cards (2026-12-13):** nothing on the level screen changes height between
   choosing, the test and the result, so the cards keep theirs. Each card has one line
   above the bridge: the letter in a round badge (green when picked), then the bridge's
   name while choosing, nothing more while the test runs, and the result after;
   the tag at the end. The 3D view fills the rest of the card edge to edge, closer in
   (the gap plus 40 either side). The footer is a line over a 58-px slot: while
   choosing, the tests in brief over the start button ("Pick a bridge" until one is
   picked); during the test, "Testing…" over the tests' chips with their stars; after
   it, the result over the buttons. Vehicle icons have a thin dark outline so white
   ones show; they shrink if a load would not fit (truck + truck fits at full size).
   Check args: `load=N` forces a load, `steps=car,van,truck+truck` the tests shown.
   Later the same day: the header lost the level badge (world name over "LEVEL n OF 30");
   cards name only the bridge's type (`type_name`: "Warren truss", not "Warren truss
   above, one piece missing"); stars show only on the pick's card, the others just say
   how they ended; the footer says "Test n of 3" (centred) during the test and
   "Result" with gold stars after; in a chip STOP comes before the star, and a pair's
   icons overlap by 0.65 of their height, the left one on top.
   The result and buttons come as soon as the pick is done (0.8 s after); the other
   bridges finish behind it at speed, and the player may go on before they do. "Best"
   is tagged once all four are done.
   A bridge's view turns grey once it has collapsed and stays grey in the result.
   "Watch again" is a round ↻ button on the pick's card (bottom right of its view);
   the footer keeps two buttons, "Replay · …" and "Next level". Replay stays in the
   footer: it deals four new bridges, so it is about the level, not that bridge.
   Later: the grey fades in over 1.2 s. "Watch again" is a white pill with a play mark
   and the words; the replay button is now "Try again · free / watch ad", and the
   header and world screen say "Retries" / "free retry" (the code still says replay).
   Vehicles: once a vehicle has failed it lands without bouncing (its contacts and axles
   near critically damped; `calm_landing`, off only in tools/test_sim.gd). It changes
   nothing before the failure: Brook every 8th design (1,710 runs) gives identical
   labels with old and new code.
   Drawing cost (2026-12-13, tools/perf.gd): a test frame was 23 ms on the desktop, 14 of
   them re-shaping labels whose colour/style was set every frame (now only on change).
   The 3D cards: each drew its scene three times a frame (view, 4-cascade shadow map,
   full-size water reflection). Now: drawn only when something in them changed (all
   four stop while choosing after the camera move, and a settled bridge stops); the
   reflection at half size, no anti-aliasing, every 4th draw; one shadow cascade over 12
   units; shadow map 2048, soft filter low; at most 2 pixels a point on dense screens.
   `LevelView.quality` holds these. Choosing: 9.8 -> 3.2 ms a frame; test: GPU 4.5 ->
   3.3 ms. Physics is 1-2.5 ms a frame on the desktop: next, C++.

   The physics in C++ (2026-12-13): native/ builds a GDExtension (BridgeCore, godot-cpp
   4.8 as a submodule, CMake) with the stepping of sim/bridge_sim.gd, operation for
   operation, built with -ffp-contract=off (no fused multiply-add, which ARM compilers
   use by default) so results stay bit for bit the same on every device.
   bridge_sim.gd still builds the bridge and is the reference; with the library loaded
   start() hands the bridge over and the state comes back after each frame. Without a
   library for the platform it runs the GDScript as before. tools/test_native.gd runs
   designs both ways and compares every joint, wheel and result after every frame
   (all scenarios, the labelling options, the prototype's settled designs). A test run
   is about 95x faster (230 -> 2.4 ms on the desktop); in the game the physics went
   from 1.16 to 0.10 ms a frame. Building it:
       cmake -S native -B native/build -DCMAKE_BUILD_TYPE=Release && cmake --build native/build -j
   Phone speed-ups and entries, labels v9 (2026-12-13):
   - A new deal of the same place keeps each card's ground (restart on the Sony ~5 s ->
     0.38 s).
   - Scenery merged (world/level_view.gd _merge_static): a card's ~2,040 scenery meshes
     (94 colour materials) become a few, colours baked into the vertices, joined per
     2-unit square of ground so culling still works. Picture unchanged (max pixel
     difference 21/255, mean 0.04). Sony, test with all four moving: 26-27 fps -> 42-44
     (one mesh per look: 35-36, too many triangles off camera). Phone experiments
     through perf_flags.txt: "nomerge", "cell:<width>". tools/view_census.gd counts a
     card's meshes, draws and triangles.
   - One framing for the level's four cards (the tallest bridge's top), so banks, road
     and vehicles stand at the same places on all four.
   - Test 1's vehicle waits in view near the bridge (52 before it) and sets off from
     standstill. Tests 2 and 3 start out of view: each scenario's `entry` (front wheel
     before the gap) is what the widest cards (the Sony's, 2.9:1, tallest bridge
     framing) show of the road, plus about 12 (tools/road_view.gd measures it).
     Vehicles that got across drive on out of view in the 3D card (view only) while
     the next comes in. Brook re-labelled v11 (pool the same 40 designs). Other
     scenarios still on older labels.
   - **Labels v12 (2026-12-14), Mill river brought up to Brook's setup.** A vehicle's
     time to cross was 13 s (plus a pair's extra length): a van+tractor pair (speed 40)
     on the Mill river needs about 15 s just to drive its 592, so it failed on bridges
     that held (no Mill river design passed "van, car+car, van+tractor"); a lone
     tractor would time out on every wider river. The limit is now also the distance
     the last wheel drives at its speed plus TIME_SLACK (4 s), whichever is longer
     (sim/bridge_sim.gd and native/; both arm64 libraries rebuilt, no fused
     multiply-adds; test_native 0 differences on Brook and Mill river). Brook: 13,661
     runs re-checked, 0 different; same 50-design pool. Mill river: the valley picture,
     pairs and Brook's vehicles (car, van, tractor, truck); entry 210 (its new pool's
     tallest bridge shows 196 of road); 687 candidates, 42-design pool, every load
     dealable at every tier (3,000 deals per tier: no empty, clash or identical shapes).
     The generator saves each scenario's entry and re-tests when it changes (a changed
     entry once reused old labels). Phone: level 2 plays, 43-60 fps in a test.
   - **Mill river's own valley (2026-12-14).** Level 2 was drawn in Brook's valley;
     it now has its own (world/hills_mill.gd, the scenario's `look = "mill"`), so the
     first two levels look like different places. Same ground, road and furniture
     code; other noise for the hills, and the river turns left upstream (`bend` -0.2).
     Seen in the cards: a stone watermill built into the left bank at the water
     (three floors, slate roof, quoins, a hoist and sack, a MILL board) with its wheel
     facing the bridge and turning in the river; a weir across the river with white
     water; swans and cygnets; an angler on a little platform under the right bank;
     dry-stone walls behind the road; an orchard; a bench, bin and lamp; a milestone.
     Further back (the opening move): the miller's cottage and a cart of sacks, a
     village of four cottages (slate, tile and thatch, gardens with picket fences), a
     church with a tower, spire, clock and yard, hedged fields in a patchwork, cows,
     poplars along the river, copper beeches, a red pillar box, a red canoe.
     tools/valley_shot.gd takes large stills of a valley (card, opening, free views)
     and prints its triangles per pass. Same bridge, same card: 152k triangles drawn
     (view, shadow, reflection) against 147.5k in Brook's valley; the whole valley is
     128k (Brook 123k); small things (foam, apples, fences) cast no shadow. Phone in a
     test, all four cards running: 38-41 fps, then 51-52 (this deal's bridges were
     bigger than the last test's). Baked into world/baked/mill_river_valley.scn
     (Brook's bake comes out the same, mesh for mesh).
   - **Mill river: turning wheel, own light; both valleys: river round the bend
     (2026-12-14).** The wheel is one joined mesh on its own node (meta `spin`, axis
     and radians a second), kept out of the valley's merge; LevelView.sync turns it
     by the test's clock, so it turns in a card running a test and stands still in
     the others (drawn on demand, as before). A scenario's `light` (sun, sun_color,
     sun_dir, ambient, ambient_color, bg, sky_top) goes over the card's style when
     the ground is built: Mill river has a low warm late-afternoon sun, a golden
     haze and slightly more golden grass and greener water. The far end: the river's
     channel ran on past the flat water and met the closing hill as pale walls; the
     closing hill now slopes down into the channel, and a plain water strip
     (_bend_water, under the reflecting water, not reflected) follows the river round
     its bend. VALLEY_VERSION 3, both valleys re-baked. Phone in a test, four cards
     running: 38-39 fps, then 45-51 (the lower sun's longer shadows add a little
     to Mill river's shadow pass: 55k against 48k).
   - **Wide river brought up to Brook's setup, labels v12 (2026-12-14).** The valley
     picture, pairs and Brook's vehicles; entry stays 175 (the new pool's tallest bridge
     shows 145 of road). 649 candidates (126 dropped: 116 with a piece too long, 10
     duplicates), 40-design pool, 42 s on 15 cores. Tiers 1 and 2: every load can make
     a round. Tier 3: 17 of 19; no candidate at all gives "van (stops halfway), van+van,
     truck+truck" three stars, or "car+car (stops halfway), van+van (stops halfway),
     tractor+tractor" two, at tier 3's margins, so those two are not dealt there (about
     2 million different rounds remain). 3,000 deals per tier: no empty, clash or
     identical shapes.
   - **Wide river's own valley: a farm on a water meadow (2026-12-14).**
     world/hills_farm.gd (`look = "farm"`, `bend` 0.15; built on hills_mill.gd's
     helpers). Upstream of the bridge the left bank comes down to a meadow just above
     the water (`_h_open`), so the farm shows behind the bridge in the cards: a black
     tarred timber barn on a brick plinth with a grey roof (red bridges stand out
     against it) and open threshing doors, a red-brick farmhouse, an open hay barn
     full of bales, a tractor and trailer, hens, pigs, two horses in a paddock, a
     washing line, a gravel lane down from the road through an open five-bar gate, a
     landing stage with a rowing boat, and a windpump whose fan turns during a test
     (the `spin` node, as the mill wheel). On the right bank: an egg stall, beehives, a
     tractor ploughing with gulls, a scarecrow, straw bales, oaks. On the hills: rapeseed,
     ploughed and green fields, an oast house; a hot-air balloon. A spring-morning light
     from the left. Valley 105k triangles (Mill 127k); a card draws 60k + 50k + 51k.
     Phone, four cards in a test: 39-41 fps, then 45-52.
   - **Rock in the river: Brook's setup, labels v12, and its own valley, a Highland glen
     (2026-12-14).** Picture, pairs and Brook's vehicles; entry stays 175 (cards show 145
     of road). 908 candidates, 41-design pool, 2 minutes on 15 cores; every load can make
     a round at every tier; 3,000 deals per tier: no empty, clash or identical shapes.
     The cards' valley never drew piers: a scenario's piers now reach the valley
     (`piers`, model units) and hills_smooth `_rock_stack` draws each as a rock: across
     the bridge (|z| < 0.42) inside the simulation's outline, a rounded hump whose crest is
     the anchor at the outline's top, sides near straight down, a skirt of fallen rock at
     the water; up- and downstream lower, wider, in ledges. world/hills_rock.gd
     (`look = "rock"`, bend -0.25): steep ground is grey crag (`_face_colour` by slope),
     heather and bracken on the hills, white water round the rock and over rocks upstream,
     a waterfall from a burn down the sunlit left bank, a ruined tower house, Scots pines,
     birches, rowans and gorse, Highland cattle, a stag, an eagle, a whitewashed croft
     with smoke and a peat stack, a walker, a kayaker below the bridge. Cool misty light
     (`light` may now set fog_begin and fog_end). Valley 100k triangles. Phone, four cards
     in a test: 38-39 fps, then higher.
     **The rock lowered to just above the water (2026-12-14).** Real bridges build
     pillars up from the river bed; a rock rising nearly to the road was unlikely. Pier
     top 100 (water 115), w 60; anchor [200, 100]. Bridges on it stand on a pillar, or a
     braced pillar (struts to the deck joints either side, `with_piers(..., braced)`).
     1,299 candidates, 42-design pool (17 on pillars), every load dealable at every
     tier; deals clean. Labels are re-tested when a scenario's piers change, and the
     baked valley's key carries the piers. The rock ends where it meets the water.
     The glen's abutments are dressed stone (concrete matched the crag; its seams
     looked like scratches). Rule for new scenarios: a middle anchor sits at the water.
   - **Tractor speed 40 -> 55 (2026-12-14), labels v13.** The tractor slowed the game
     down (a pair with it drives at its speed). Weight unchanged. Brook, Mill river, Wide
     river and Rock in the river re-run: every load dealable at every tier except one on
     Wide river (Van stopping halfway, Van+Van, Truck+Truck: none of the 649 candidates
     passes all three); 3,000 deals per tier clean. The scenarios not yet on v12 need re-running too.
   - **Thin 2-star spots filled (2026-12-14).** Bridges that carried the first two
     vehicles nearly always carried the third, so some loads had one 2-star bridge.
     One-piece-missing variants now at every other piece (was two positions):
     candidates Brook 1,071, Mill 1,417, Wide 1,753, Rock 3,333. The draw borrows the
     next tier's bridges when fewer than two are clear enough (was: only when none; a
     new clear bridge crowded out several). POOL_MIN 40 (pool fills to 40, plus up to
     10 gap fillers and twins: 45-49). Left: Brook tier 1 Car, Van, Car+Car has one
     2-star candidate; Wide river's undealt load. Full candidate files no longer go in
     the APK (export excludes them by name; the game reads only the pools).
   - **Missing-piece bridges rarer as a world goes on (2026-12-14).** They make the
     puzzle easier. `Draw.draw(..., progress)` (level index / last index): their pick
     weight x 0.05^progress, and a load that would need one (a star count with nothing
     else) is put off with chance = progress, tried only if no other load works. Per
     round: about 1.1 at level 1, 1.0 at Rock in the river tier 3 (level 15, its pool is
     40% missing-piece), 0.05-0.2 at the end of a world (fewer kinds of load there).
   - **Up the valley: labels v13 and its own valley, a Dales village in autumn
     (2026-12-14).** Picture, pairs, the four vehicles; entry 265 -> 280 (the new pool's
     tallest bridge shows 265 of road). 1,402 candidates, 45-design pool, every load
     dealable at every tier, deals clean. Picture valleys take a climbing road:
     hills_smooth `lift` (from the scenario's rise) raises the right bank's ground from
     road height up, less down the bank, not at the water; `top_at(side)` for the road,
     rails, bridge ends and abutments. hills_faceted `near_z`: ground reaches nearer the
     camera (the raised bank showed the near edge). world/hills_dales.gd (`look =
     "dales"`, bend 0.12): pale limestone gorge in beds (steep faces, darker wet at the
     water), no built abutments (the user: just a rock face), autumn woods and larches,
     dry-stone field walls down to the road, field barns, a gritstone terrace with chimney
     smoke, the pub (The Packhorse) with benches and a red phone box, a church with a
     battlemented tower, a cricket match and pavilion on the green, sheep, a walker and
     dog at a stile, leaves floating on the river, bushes on the ledges, a heron. A stone
     railway viaduct was tried: out of sight at the valley's head, and behind the bridges
     its piers read as bridge members; left out (code kept, not built). Crisp autumn
     light. Card 54k triangles. Phone, four cards in a test: 44-46 fps, then 53-58.
   - **Rock in the river: no built abutments (2026-12-14).** As in the Dales, the user
     wants a plain rock face under the bridge ends; the glen's stone blocks removed.
   - **Barge channel: labels v13 and its own valley, a canal town in summer
     (2026-12-14).** Picture, pairs, the four vehicles; entry stays 185 (171 shown).
     658 candidates (980 dropped for entering the barges' space: arches, trusses below,
     king posts and lens trusses cannot be built here), 45-design pool in 7 families,
     27 s. Every load dealable at tiers 1 and 2; 18 of 19 at tier 3 (no candidate gives
     "car+car (stops halfway), van+van (stops halfway), tractor+tractor" two stars).
     Tier 1's "car, tractor, car+van" has one 2-star design (the draw borrows from tier
     2). 3,000 deals per tier clean. LevelView "glide": scenery moved by a test's clock
     (Vector4 velocity and seconds), as "spin" turns it. world/hills_canal.gd (`look =
     "canal"`, bend -0.08): red sandstone cutting with ivy, no built abutments; a working
     barge (Elsie May) waits behind the bridge and glides under it in every test, inside
     the keep-clear space; a towpath at the foot of the right bank with moored
     narrowboats, a horse and boy, a cyclist, an angler; a lock upstream with its gates
     open (closed gates showed as a dark band under the deck, open leaves end-on as
     posts under the bridge ends: both read as pieces below the deck, so only the
     balance beams on the lock sides); a brick warehouse (Canal Carrying Co.) on a
     cobbled wharf with a crane, a mill chimney; the pub (The Navigation) with hanging
     baskets and sunshades, a brick terrace, the lock-keeper's cottage; hedged wheat and
     hay fields with bales, willows, cows, swans, ducks. Bright midsummer light, ambient
     0.62 (the shaded left wall was a heavy brown). Card 62k triangles.
   - **Under the power line: labels v13 and its own valley, a hydro valley on a spring
     evening (2026-12-14).** Picture, pairs, the four vehicles; entry 175 -> 225 (210
     shown: the card framing now reaches up to the power line, `power_line` - 30, so the
     wires show over the deck). 794 candidates (640 dropped for entering the line's
     space), 45-design pool in 4 families: truss below 21, arch 20, knee braces 3, deck
     only 1 (everything works from below, the mirror of the Barge channel). Every load
     dealable at all three tiers; tier 1's "car, tractor, car+van" has one 2-star design
     (borrows from tier 2). 3,000 deals per tier clean. world/hills_power.gd (`look =
     "power"`, bend 0.15): blue-grey slate gorge with quartz and lichen, no built
     abutments; the line on wooden H-poles along the road (three wires on glazed
     insulators, sagging over the gap), a pole transformer and a brick substation kiosk,
     a bucket truck in a lay-by with a lineman up at a pole; a curved concrete dam at
     the head of the gorge (out of the cards' sight round the bend: closer, it filled
     their background as a pale wall) with a spillway and a reservoir behind, the power
     station at its foot fed by two penstocks, its switchyard and steel pylons going
     over the hill, an outfall pouring into the gorge; a stone chapel (Salem 1868) and
     whitewashed cottages with lit windows, street lamps; rapeseed and green fields,
     blossom, bluebells, gorse, ewes with lambs, horses in a paddock, a couple on a bench,
     a heron. Rose-gold evening light. hills_smooth `phone_poles` switch (the roadside
     telephone poles left out here). Card 63k triangles.
   - **Crag and meadow: labels v13 and its own valley, a fell valley in June
     (2026-12-15).** Picture, pairs, the four vehicles; entry stays 165 (vehicles start
     inside the tunnel). **Crag stays (asked 2026-12-15):** a family hung from the
     crag's two hooks (sim/families.gd `crag_stays`): cables fanning from the lower
     hook to the nearer deck joints and the higher one to the further, or both hooks
     to every joint ("doubled"), out to 3-5 joints. Like material twins, two plain
     crag-stay designs (one is the other with more or fewer cables) never share a
     round or a level's replay (round_draw `SAME_IDEA`; 3,000 deals per tier clean); also under a Warren truss, a Pratt
     truss below, a queen post and knee braces; cable to light swaps. Cables only: a
     rigid stay is longer than 125 past the first joint. Other scenarios get none (no
     hooks). Tier 1's "car, van, car+car" two stars had one bridge (the van and two
     cars are only x1.37 apart): a probe of 1,305 finer variants found 7 that hold it
     with 8% to spare, so the generator gained stays to 2 joints (and their timber
     swaps) and trusses at height 48 (every scenario, next time it is generated).
     930 candidates, 45-design pool, 3+ designs in every load, tier and star count.
     world/hills_crag.gd (`look = "crag"`, bend -0.15): on the left a grey crag over the
     road, its face sheer near the road (the hooks' steel plates on it) and breaking back
     into ledges along the river; the road enters a tunnel through a dressed-stone
     portal (Hollin Crag Tunnel, datestone 1887), the mouth dark so the waiting vehicle
     shows in it; climbers roped up the face with a belayer at its foot, a cairn, a fell
     walker, rowans and Scots pines on top, Herdwick sheep. On the right a soft earth bank
     and a hay meadow: flowers, half of it mown with the hay in rows, a tractor and hay
     turner, small bales, a whitewashed fell farm with a stone bank barn and a washing
     line, a campsite with tents, a camper van and a fire. Bare rock only on the crag and
     the river's banks (every steep slope had turned grey). A June morning, sun from the
     right on the crag's face.
   - **Soft banks: labels v13 and its own valley, a lowland river in October
     (2026-12-15).** Picture, pairs, the four vehicles; entry stays 140 (126 shown on
     the widest cards). 897 candidates, 45-design pool in 7 families: truss above 14,
     truss below 10, queen post 6, bowstring 6, lens truss 6, hybrid 2, deck only 1
     (only the road ends can be pinned). Every load dealable at all three tiers; the
     thinnest spots have 2 designs (tier 1 "car, van, car+car" and "car, van,
     car+van", tier 2 "car, van, car+car" and "van, car+van, van+van", two stars).
     world/hills_soft.gd (`look = "soft"`, bend 0.12): both banks bare red earth that
     slopes straight from the road's end to the river bed, 48 out at the bottom, as the
     simulation's earth banks do (the first valley whose banks match an earth slope;
     Crag and meadow's earth bank still drops sheer), with turf slumped to the water,
     sand martin holes and roots under the grass; red and white barriers along the edge
     and a "Bank slip" sign; a crack willow fallen into the river. Left: an apple
     orchard being picked (ladders, pickers, bins, windfalls, a tractor with a trailer
     of bins by the road). Right: an oast house (round brick kiln, tiled cone, white
     cowl) with its weatherboarded barn and hop pockets, a brick cottage with pumpkins,
     a black barn; autumn hedges, ploughed fields and stubble, trees in orange and gold,
     willows by the river, pheasants, a rowing boat, ducks, leaves on the water. A
     golden October afternoon, the sun from the left (the left bank in shade).
   - **Gorge: labels v13 and its own valley, a limestone gorge on a frosty December
     morning (2026-12-15).** Picture, pairs, the four vehicles; entry stays 235 (222
     shown). 45-design pool in 10 families: truss below 11, truss above 6, bowstring 6,
     lens truss 5, arch 5, cable stay 5, hybrid 2, suspension 2, knee braces 2, deck
     only 1. Every load dealable at all three tiers; the thinnest spots have 2 designs
     (all two stars: "car, tractor, car+van" at tiers 1 and 2, its stopping version at
     tier 2, the tier 3 pairs load). world/hills_gorge.gd (`look = "gorge"`, bend
     -0.12): pale limestone walls, streaked and mossy, wet at the foot, no built
     abutments; a side stream falling into the gorge at the bend upstream (on the side
     walls it read as a thin line from the cards' angle; at the bend it faces them),
     ice at the water's edges and icicles under the rim; a ruined stone tower with its
     curtain wall on the left rim, a viewing platform with walkers and a dog; an old
     stone inn (Gorge Inn) with lit windows, chimney smoke, benches and a hanging sign
     on the right; frosted grass, snow on the high ground, snowy pines, bare birches
     and holly (the shared scenery's trees and bushes swapped for these), frosted
     dry-stone walls, red deer, a yellow grit bin. A low pale-gold sun from the right.
     **More snow and ice (asked 2026-12-15):** drifts and patches of lying snow off the
     road, snow from lower down the hills, snow on the faces' rim, ledges and in
     patches, ploughed snowbanks along the verges, snow on the inn's roof slopes and on
     boulders, a snowman by the inn; wider ice shelves at the water's edges, floes on
     the river, three times the icicles under the rim and frozen seeps down the face by
     the bridge; the shared scenery's flower clumps turned into frosted tufts.
   - Picked card's border thicker again (FRAME_OUT + 6).
   - The opening camera move plays on every level start, restarts included.
   - The cards' valley (Brook) is closed at the far end (hills_smooth close_valley): a
     grassy hill rises across the river from 7 to 12 units back, the ground running
     right across, and the far banks fade from earth to grass. Before, the valley opened
     onto the hazy sky: a bright gap with the hill's hard edge beside it. The world
     picture elsewhere is unchanged. The plain block ground of the other places still
     runs the river into the haze.
   - Then the river turns right upstream (hills_smooth bend 0.2: its centre line leaves
     x 0 from 4 back, the ground, colours, banks, reeds and rocks following it), cutting
     through the far hill and out of sight behind the right bank. The far ground grid is
     finer for the cards (0.2 x 0.22) so the turned banks stay smooth: +8k triangles a
     card. Level 1 first: the other places wait until this one is right (2026-12-13).
   - Idle screens rest: while nothing moves on the level screen (choosing once the
     camera has settled, a result with every bridge done) it is in low-power mode and
     only drawn when something changes (0 frames a second instead of 60). The water
     reflection's camera is now set only when it moves (setting it every frame counted
     as a change). The debug frame log shows frames drawn and any stall over 50 ms.
   - Stalls on the phone (real clock; the engine's frame time is smoothed and hid
     them) were not shader compiles: they came back on every launch and every level.
     Fixed at the source:
     - Opening a level built the same valley four times (~1 s each on the desktop,
       ~4 s on the Sony). The cards now share one build, and Brook's valley is baked
       into world/baked/brook_valley.scn (2.4 MB) by tools/bake_valleys.gd: opening
       is 0.64 s on the desktop (was 4.7 s). Raise LevelView.VALLEY_VERSION and bake
       again after any change to the valley's look; an out-of-date bake is ignored
       (built instead, with a note in the debug log).
     - Star glyphs (★ ☆) are not in the game's font: each new label searched the
       fallback fonts (8.6 ms on the desktop). Every star on the level screen is now
       drawn (UI.star_mark). The result went from 53 ms to under 1 ms.
     - Snapped halves are no longer joined during a test (up to 4.6 ms each on the
       desktop): a few extra draws, briefly.
     Sony after: no stall over 61 ms in tests, results or restarts. Still slow: the
     world select screen's start (one 1.1 s frame) and world_intro's star glyphs.
   - Test frames on the Sony are limited by shading the four cards' pixels, not by
     triangles or script (about 2 ms). Measured (fps with all four bridges up, 45
     before): no shadows 60, half resolution 57-60, no antialiasing 50, reflections
     frozen 50, 2x antialiasing 46, ground casting no shadow 45. Shadow map 2048 ->
     1024 (picture nearly the same; set size.mobile too, Android reads that): 51-52. 512 loses the deck's shadow on the arch;
     a shorter shadow distance cuts off the shadow under the bridge. FXAA and the
     soft shadow filter quality do nothing in the Compatibility renderer. Godot
     can't antialias some objects only. Rejected: cards not picked drawn at 30 fps.
   - Water reflections: redrawn with every frame of a card (was every 4th; the lag
     showed). The reflection's resolution makes no difference: the cost is drawing
     the valley again. So the reflection leaves out ground that can never show in
     the water (LevelView._cull_reflection): a joined mesh stays in its layer only if
     its image flipped through the water's surface lands on the river's open water
     in the picture, from points along the opening move and at the end. The ground
     mesh is cut into the same 2-unit squares as the scenery to allow it (188 meshes,
     was 150). The reflection draws 62k of the valley's 122k triangles; the cards'
     picture is unchanged (only noise-level speckles). Sony, four bridges up: every
     frame 46-48 fps (40 without the skipping), every 2nd frame 51-52.
     Sunken pieces and vehicles leave the reflection (no clip plane: they showed
     mirrored above the surface, "further away" in the water).
   - Ruled out on the Sony (no gain): the cards already render at the screen's own
     pixels (390-point layout on 720 px, no oversampling); the colour grade off
     (slower, 39-41 fps); the reflections without the grade (40-41); materials
     without the specular term (45-47 against 44-46, noise). Shadows and the second
     drawing of the valley for the reflection are what remain, and both show.
   - Bridge parts merged too (_merge_part): each piece or joint's ~5 meshes joined
     into one, still moved and stretched as before; merged meshes of one look share
     a material. A Brook card: 339 -> 129 draws. Sony, test: ~1,650 -> 625 draws a
     frame, 46-58 fps (was 42-44). Picture unchanged (mean difference 0.1/255).

   Stretching posts fixed, labels v8 (2026-12-13): a snapped push piece's two halves
   kept the push rule (slack when pulled) and can never break, so a half hanging from
   the deck carried no pull, its loose end fell free and the half was drawn stretched
   (up to 21x) down to it. Now a half holds its length both ways (sim/bridge_sim.gd and
   native/src/bridge_core.cpp, one line each). Brook re-labelled (v8): 1,623 of 13,661
   labels changed (295 in stars, nearly all down), the pool kept the same 40 designs,
   and one pool design changed stars: "Curved arch with solid spandrels, one piece
   missing" now 0 everywhere. check_labels 0 different, test_native 0 failed, test_sim
   0 failed. THE OTHER NINE SCENARIOS STILL HOLD v7 LABELS made before this fix; their
   arch-on-posts designs and any other design with push pieces can now play out
   differently from their labels (the user: physics for level 1 only, for now).

   Level screen, more room for the bridges (2026-12-13): the 3D view fills each card;
   the letter and name or result sit on a white chip over its top left, the tag
   ("Your pick", "Best") on the top right. The header is the world, the level and the
   run's stars only; the next target and the retries left show after the test on the
   footer's line. After the test the footer holds the result (stars) beside Next level,
   and the picked card holds Try again (blue, a circular arrow) beside Watch again
   (green, play). The footer's line keeps the tests' chips (vehicles and a star each)
   while choosing and during the test, the current one outlined; the button stays,
   off, reading "Test 2 / 3". Once the pick is done the result and Next come up while
   the others go on at normal speed (no more speed-up). The result is "Result ★★☆" on
   a dark pill, as the run's stars are in the header. While a bridge is in play its
   chip holds only the letter: the footer shows the test.
   THE END OF A LEVEL, CHANGED 2026-12-16 (the user, over the two paragraphs above):
   the result pill is on the picked card, over "Share clip" and "Watch again"; that card
   has no "Failed test N" and no "Your pick" (the frame says it). The other cards' chips
   show their stars too, in the colour of the words. The footer holds "Try again (N)"
   left of "Next level": N is the free retries left, then those for an ad, with the AD
   chip only then; no button after 3 stars or a second try. Its line is only the target,
   with a green tick once the run has the stars. No retries line any more.
   A card's result is only "Passed all three tests" or "Failed test N" (the first test
   whose vehicle didn't get across): not "Broke in test N", since a bridge can break and
   still get the vehicle across, and no more "Fell on its own" / "Falling apart, still
   got N across". The pick's stars come after that text (2026-12-15).

   Phones use the Compatibility renderer (OpenGL ES 3; project setting
   rendering_method.mobile). On the test phone (Sony XZ1 Compact, Adreno 540, Android 9)
   Vulkan was below Godot's minimum: grey cards flickered (every other frame without
   their material) and it ran 17-30 fps, capped at 30; Compatibility runs 52-60 fps in
   a test and 60 otherwise. It lights the same scene brighter, so SceneView.gl scales
   the sun (0.65) and ambient (0.3) there, tuned against Mobile renders of levels 1-2.
   Phone timing: debug builds log a line every 2 s (game/perf_log.gd, adb logcat -s godot).

   Android (arm64, Android 7.0 / API 24 up), with the NDK in ~/Android/Sdk/ndk:
       cmake -S native -B native/build-android-template_release -G Ninja \
         -DCMAKE_TOOLCHAIN_FILE=<ndk>/build/cmake/android.toolchain.cmake \
         -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=android-24 \
         -DCMAKE_BUILD_TYPE=Release -DGODOTCPP_TARGET=template_release
   (and the same with template_debug). Both arm64 libraries were checked to contain no
   fused multiply-add instructions.

   Labels v6 (Brook): vehicles damped on the road and the deck (TYRE_ZETA), the bank
   contact damping sign fixed. Found while checking them: a saved design's joints are
   rounded when written to JSON (15 significant digits), so the game runs a design up to
   1e-14 off the one labelled; in Brook that moved 8 of 13661 failure times by 0.01 s,
   no stars. Fixed in labels v7: joints snap to a 1/1024 grid (at most 0.0005 off),
   which JSON saves exactly (all 5556 candidates of the ten scenarios checked); ids are
   unchanged in Brook (two change elsewhere, neither reviewed). Brook v7: check_labels
   0 different of 13661; 2 runs changed stars against v6; same pool. Re-labelling Brook
   on the C++ physics takes 51 s (was 52 min).
   **Opening camera move (2026-12-13):** at level start each strip's camera swings down
   from high over the valley to its side view of the gap in 2.4 s, the strips 0.15 s
   apart.
   **Re-test paused (2026-12-13):** at the user's request, no more labelling until the
   physics is settled. Brook is at labels version 3 (no star changed); the other nine
   scenarios are still version 2, from before terrain collision. Work is on level 1.
   **No level names (2026-12-13):** the header says "Level 1 of 30" only. Scenario names
   stay in `world/scenarios.gd` for the data files and tools; players never see them.
4. **The game screen. First version done 2026-12-12** (`game/level_screen.tscn`, now the
   then the main scene). Header (back, Green hills, "Level 1 of 30 · Brook", star total), the test
   load as three vehicle icons each with a star (decided 2026-12-12: no vehicle names; a
   star fills when the picked bridge carries that vehicle over, and the vehicle crossing
   is highlighted), four strips A to D, and a short footer: "Which bridge lasts longest?"
   and "Start the test". Little explaining: players learn it in one try. The materials
   are introduced on the world intro screen instead (`game/world_intro.tscn`), opened by
   tapping a world on world select. **World intro, second pass (2026-12-13):** after research on casual mobile
   game screens (Brawl Stars' trophy road, Royal Match and Candy Crush start screens), the
   main button is a chunky gold game button with a darker lip it presses into and a slow
   pulse (`UI.chunky`, green as the alternative); the 3D picture is lit brighter
   (`exposure` in `world/scene_view.gd`) with the name in outlined lettering and a gold
   "WORLD 1" chip instead of a dark shade; the run is three stops (levels 1–10, 11–20,
   21–30) like a trophy road, each with its flag target, a bar and a pip per level; the
   materials and the three test runs are drawn as blueprint details on the paper (a
   test, not final: materials keep their colours); the buttons stay fixed at the bottom.
   Then: the button is green; the materials show pull and push only as arrows (no
   words); the paper behind the intro has no drawings of its own (the materials and
   tests are the drawings); the tests show loads of one, two and three blocks instead
   of a car, van and truck, since the vehicles vary by scenario. Then: each material
   shows the forces it takes (tension, compression; the words "pull" and "push" are
   not used) as arrows and its advantage in one word on the same line (Light, Strong,
   Lightest, Strongest); the test line reads "Each test is heavier than the last.
   Every test your bridge passes is a star."; the picture's sun is high and from the
   front right with a cool fill light and softer shadows, so the slopes facing the
   camera are lit, and the extra colour boost is gone (it made the grass neon).
   The world select tiles of Green hills and the Wasteland use the same light
   (`world_pictures.gd`, `RELIT`), also without the colour boost the other tiles get.
   The Workbench picture was dark because its cutting mat and steel blocks are dark
   and fill much of it: for the menu pictures they are lighter (mat 3C9480, blocks
   8798A8), with a little more fill light and softer shadows.
   **A different kind of bridge on each tile (2026-12-13)**, so the pictures do not
   hint that one kind is the strongest: Green hills steel truss, Industrial brick
   arches, Toy room plastic-beam (Meccano-like) camelback truss, Mountain jungle rope
   suspension, Workbench plaster arch, Urban cable-stayed, Wasteland chain
   cable-stayed, Space carbon fibre truss (seen from higher up, so the dark tubes are
   against lit ground, not the black sky, and drawn a little lighter: 5C6570). None is a design from the levels. The
   camelback is a new picture design, `bow` in `workbench_model.gd`.
   **Tile pictures without a bridge (tried 2026-12-13, not chosen).** For Green hills:
   the open gap with the pickup waiting, the farmhouse, the sheep field. The bridge
   picture stays. The scene view keeps the options made for them (`yaw`, `target`,
   `fov`, `no_bridge`, `vehicle_x`).
   The glossy game button did not match the rest of the screen: it is now the "flat"
   look for now (one flat green, the green of a passed stop, with a soft shadow like
   the cards, plain white text). `UI.chunky` keeps "game", "soft" (flat face on a
   thin darker edge) and "paper" (white) for comparison.
   **Drawing sheet**, after research on calm puzzle
   games (Mini Metro borrows the transit map, Hitman GO frames levels as boxes,
   Monument Valley keeps words out): the screen reads as the world's first drawing
   sheet. The picture has a thin drawing frame and no lettering over it; a title block
   under it holds the name, a subtitle ("Farmland · rivers · gorges"), the world number,
   the best run and the levels; the run is a metro line of 30 stations winding in three
   rows, played part green, stations gold by stars, interchanges with the targets after
   levels 10 and 20, and a terminus with a trophy at 30. Chosen as the intro
   (the earlier layout with three run cards stays behind the `cards` arg). The title
   block holds only the name and subtitle; the best run stays in the top corner pill
   (the world number and level count were redundant). The metro line is taller and carries
   the detail: every stop has its level number above; a played stop has its stars
   under it (three small stars, gold for each earned) and is tinted to match; the next
   stop has NEXT under it; each interchange shows its target and, under it, how many
   stars are still missing ("6 more") or the stars reached once passed ("✓ 21").
   (A separate table of the stretch was tried and dropped for this.) The stars sit in
   a column under each stop; the checkpoint numbers have no star (the stop has one) and
   sit inside the turns, beside the checkpoint; the rows stop a little short of the
   turns to leave them room. Before a run starts the line is the
   compact one (rows close together, only levels 1 and 30 numbered), with its stops
   in the same places as on the full line.
   The text below describes the first pass. **World intro (rebuilt 2026-12-13)**, on blueprint
   paper: "‹ Worlds" and the world's best run; a large still of the world's 3D set
   (same renderer as the tiles, `game/world_pictures.gd`; its bridge is the style test's,
   not a level design, so it gives nothing away) with "WORLD 1" and the name over it, and
   a one-line description; the run as a track of 30 dots in three groups of ten, with a
   flag after levels 10 and 20 showing the stars needed there (from `game/worlds.gd`):
   played levels fill with gold by their stars, the next level has a green ring, a flag
   turns green once passed (red if missed), with one line on what the flags mean; the
   four materials as 2×2 cards (sample, name, a pull or push symbol with "Pull and
   push", "Pull only" or "Push only", and one or two words such as "Strong, heavy"); the
   vehicles as icons with one line on stars. Buttons: "Start run"; or, with a run open
   here, "Continue · Level 14" and "New run" (asks to confirm: the run's stars count as
   its score); or, with a run open in another world, a note that starting ends it and a
   confirmation. From the second visit in a session the materials and vehicles fold into
   one row ("Materials and vehicles ›") that opens on tap, so everything fits without
   scrolling. The back button on the level screen returns here.
   **World select (2026-12-13, the main scene: `game/world_select.tscn`).** Chosen from
   three mockups (3D cards in a list, 2D drawings in a grid, 3D samples in a grid; the
   mockups are `style_test/select_2d.tscn` and `style_test/select_3d.tscn`, with `grid`
   for the third). A two-column grid of the eight worlds: each tile has a picture, the
   world's number and name, and its best run ("★ 71 of 90", "Not played yet"). A locked
   world shows only its number, "Locked" and "Opens at ★ 172": its name stays hidden
   until it opens (decided 2026-12-13), in the tiles, the header and the messages. On top: "Worlds", the total of every world's best run,
   and a bar with the stars still needed for the next world; under it, the open run (if
   any) with Continue. Locked worlds are dark silhouettes with a padlock; tapping one
   shakes it and says how many stars it needs. A world that opened since the screen was
   last shown unlocks in front of the player (the picture lightens, the lock pops, and a
   message names it). A perfect world adds "Perfect". To make the screen livelier
   (2026-12-13): stars are drawn bright gold icons with a darker edge, star counts and
   open world names are bold, open tiles cast a soft shadow, and open pictures get a
   little more colour and contrast. The page is blueprint paper (2026-12-13,
   `game/blueprint_bg.gd`, reusable for the other non-gameplay screens): deep blue with a
   fine and a coarse grid and faint white bridge drawings with dimension lines and a
   title block, kept clear of the header; white text on the page, white tiles for open
   worlds, blue-grey tiles for locked ones. `bg=plain` shows the earlier grey page. Pictures are stills of each
   world's 3D set (`world/scene_view.gd`, shared with the style test), rendered once at
   the tile's pixel size, one at a time, then cached for the session, so no 3D runs while
   the screen is open. Worlds without a 3D set yet (Urban, Mountain jungle)
   use flat 2D drawings (`game/world_art.gd`). The world order is in section 3. Best runs and the
   open run come from the saved progress (milestone 6); only Green hills has levels,
   other worlds say "coming soon".
   **Give little away (decided 2026-12-12, stricter 2026-12-15):** during the test no
   bridge shows a stress gauge or reddens, the pick included: after test 1 a gauge under
   50% meant a 98% chance of passing test 2, over 90% about 8%. There is
   no stress gauge at all and no "Max stress" label (removed 2026-12-16); the pick's
   pieces redden with its result and in a replay, the other bridges' never. When the
   next vehicle sets off, bridges that have already failed turn grey, so the eye goes
   to the ones still in the test (decided 2026-12-12); colour returns in the results. The test does not stop
   when the pick breaks: seeing which bridge did best is how players learn, so once the
   pick has finished the rest plays three times faster. Each play draws a
   fresh round (`world/round_draw.gd`); the stars come from the live simulation. During
   the test each strip's result appears as it finishes ("Carried
   all three", "Broke under the van", "Fell on its own"). Results: the picked strip's
   border and tag in the colour of its stars, the best bridge tagged, the bridges' names
   revealed (hidden before, since a name like "one strong piece in light" gives the answer
   away), "Watch again", "New bridges" (a fresh draw of the same level) and "Next level"
   (the staircase). Tapping a strip after the test replays it alone. Strips are drawn
   flat in 2D by `style_test/scenario_card.gd` (play mode) inside `game/bridge_strip.gd`;
   the 3D view (milestone 3) replaces that drawing. Not done yet: the back button and a
   map, saving progress (best stars are kept for the session only), sound, and the
   simulation is stepped once per drawn frame (needs a fixed-step accumulator so a slow
   phone does not slow the test down).
5. **Design pipeline. Started 2026-12-12; first level done.**
   - `sim/families.gd`: Warren, Pratt and Howe trusses above and below (also stopping
     short), king and queen posts, arches (curved or shaped by their loads; on posts,
     braced or with solid spandrels), knee braces (also on one bank only), cable stays
     (also from one bank), suspension, and posts down to rocks in the river.
   - `sim/generator.gd` makes every family with its settings and material mixes, adds
     flaws (a piece left out), and drops anything that breaks the scenario's rules: joints
     or pieces in the ground or under water, pieces in keep-clear areas, pieces too long,
     loose joints, duplicates. It makes 240 to 750 candidates per scenario.
   - `tools/generate.gd <scenario> <run>` labels every candidate on all three runs: stars,
     fell on its own, failure time, first break time, peak, and the first piece to break.
     Each run is repeated with vehicles 3%, 8% and 15% lighter and heavier; the result's
     margin is the largest change that leaves it the same (decided 2026-12-12: easy levels
     need 15%, harder ones 8% and 3%, and holders may come within 90%, 95% and 98% of
     breaking). Checking the small changes as well catches results that are a coin toss,
     such as a vehicle racing a bridge that is already breaking: one Pratt truss below
     failed at 85% and 115% weight but got the pickup across at 92%. It then picks a review set for that run: 12 that
     hold (peak under 90%) and 12 that fail, alternating families and then material mixes.
     Add `pick` to choose again from the saved labels without simulating. The Brook takes
     about 8 minutes (591 candidates). Output: `designs/hills/<scenario>.json`.
   - `style_test/review.tscn` is the contact sheet: each design drawn on its scenario,
     coloured by material, with its result on all three runs and Approve / Reject buttons
     saving to `designs/hills/<scenario>_review.json`.
   - More families for harder levels: bowstring arches, lens trusses, trusses in two
     halves that meet unjoined, hybrids (two systems at once), and weak and strong links
     (a design with one piece in another material, which looks almost the same).
   - Labelling runs on every core (`tools/generate.gd <scenario>`; the Brook's 719
     candidates take 90 s) and picks a set for each of the three runs. Run 1 puts first
     the designs that look as strong or as weak as they are; runs 2 and 3 put first those
     that look stronger or weaker than they are (a "looks strong" score from how much
     material a design uses and which), closer calls and the unusual variants. Sets with
     more than one vehicle split between designs that carry all of the convoy, some of it
     and none. At most 2 designs per set fall on their own (decided 2026-12-12).
   - Design ids come from the design itself, so they stay the same when designs are
     added. Approved designs keep their place in a set when it is picked again; rejected
     designs are never picked.
   - `style_test/run_view.tscn` plays four designs on a run at once, like a round, with
     pieces reddening as they near breaking. `tools/record_run.sh out.mp4 brook 3
     id,id,id,id` records one to video.
   - **Pools and loads (2026-12-12).** `tools/generate.gd <scenario>` tests every candidate
     against every load (the Brook: 719 candidates, 12 loads, 15 minutes on 15 cores),
     then builds the pool: approved designs first, then one at a time the candidate that
     fills the most gaps, a gap being a load, star count and tier with fewer than three
     designs. `tools/generate.gd <scenario> pool` rebuilds the pool from the saved results
     after a review, in seconds. Output: `designs/hills/<scenario>.json` (every candidate)
     and `<scenario>_pool.json` (what the game ships).
   - Brook pool: 40 designs, 10 families. Every load can make a round at every tier, with
     at least 2 designs for each star count at tier 1 and 3 at tiers 2 and 3: about
     47 000 different rounds at tier 1, 470 000 at tier 2 and 1.3 million at tier 3.
     24 were approved by hand before manual approval was dropped.
   - All ten Green hills scenarios have pools (2026-12-12): 30 to 40 designs each, every
     load usable at every tier, about 17 000 to 52 000 different rounds per scenario at
     tier 1 and 360 000 to 1.3 million at tier 3. Labels are cached by design and load,
     so changing a few loads only re-tests those (all ten scenarios: about 85 minutes).
   - **Labels version 2 (2026-12-12).** Two game-mode rules were added to the simulation,
     and labels now record `label_version` (2) so old cached results are re-tested:
     - *Stuck vehicle:* a vehicle sitting on wreckage below the road (both wheels more than
       20 px below it, nearly still, not at a planned stop) for over 1 s fails, instead of
       waiting for the 13 s time limit.
     - *Passes start together:* every bridge waits at the end of a pass until all the
       bridges still standing have finished it, then the next vehicle sets off on all of
       them at once. Each load is tested both ways (start right away, and wait for the
       slowest); a result that changes is marked `wait_changes` and gets margin 0, so the
       draw never uses it.
     - Re-tested: the first five scenarios (Brook, Mill river, Wide river, Rock in the
       river, Up the valley), which cover levels 1 to 12 and some later ones. Of 43 620
       results, 94 changed stars (89 lost one, mostly vehicles that now fail when stuck)
       across 33 designs, and 548 are marked `wait_changes`. The pools kept 146 of 160
       designs; every load still makes a round at every tier, and 6000 test draws gave no
       empty rounds and no two alike bridges.
     - Re-tested 2026-12-13: the other five (Barge channel, Under the power line, Crag
       and meadow, Soft banks, Gorge), 8 to 15 minutes each on 15 cores. Of 23 052
       results, 61 changed stars (60 lost one, 1 gained one) across 17 designs, and 236
       are marked `wait_changes`. The pools kept 137 of 150 designs, 30 in each; every
       load still makes a round at every tier, and 6000 test draws over all ten pools
       gave no empty rounds and no two alike bridges. All ten scenarios are now on
       version 2 labels. As before the re-test, three tier 1 loads have only one design
       for one of the star counts (Barge channel: car, van, tanker; Gorge: car, van,
       truck and car, van, tanker), so those rounds always show that bridge.
   - `style_test/review.tscn` reviews the pool: each design with its stars under every load.
     `style_test/run_view.tscn` (and `tools/record_run.sh out.mp4 file=brook tier=2
     seed=7`) plays a drawn round with a stress gauge per bridge, and flags any result that
     differs from its stored label.
6. **Progression. Run rules built 2026-12-13** (the rules are in `rules.md`).
   - `game/run.gd` is a run, as a plain dictionary with no screen: the levels in order,
     one final pick per level, targets after levels 10 and 20, one replay per level
     (free ones first, then three ad ones per set of ten), the score, the stars per set
     and the longest 3-star streak. A run keeps the settings it started with.
   - `game/progress.gd` holds the best run per world and each world's open run (`run` is the one
    played last, `parked` the others; since 2026-12-15), saved to
     `user://save.json` at every step (`save=<name>` uses another file, `nosave`
     none). The open run counts toward its world's best, so worlds unlock mid-run.
   - The level screen plays the open run: a level's four bridges are saved when shown
     (with what the advance test gave each, so a later re-test of the pools changes
     nothing), the pick when the test starts, the result when it ends. Coming back
     shows the same bridges, or goes straight to the result (the test is run at once,
     unseen). The stars are the higher of the simulation and the advance test. The
     header shows the run's stars, the next target and the replays left; after a result
     the buttons are Watch again, Replay and Next level (Checkpoint, Finish run).
   - **The world intro is the score screen** (2026-12-13; a separate screen was tried
     first). After a target is reached, and when a run ends (after level 30, at a missed
     target, or on quitting), the level screen goes to the intro, where a banner under
     the world's name says what happened with the run's stars (green: target reached or
     run complete, red: run over, dark: run ended; "New best!" when it beat the best);
     the run line shows every level's result and the target that was met or missed;
     under it are the stars per ten levels and, for a checkpoint, the free replay earned
     and the next target (Continue), or for a finished run how far it was from 90, its
     longest 3-star streak and the best run (Restart, Worlds). World select sends the
     player to it while a score is waiting to be seen. The intro also has Restart (called New
     run at first), with a confirmation while the run is open; none once it is over. There is no Quit run (removed 2026-12-13): a run can always be
     resumed until it reaches level 30, misses a target, or a new run is started. `report=pass|fail|complete|...` shows a
     made-up run's score. A replay's load may differ from the first attempt's
     (decided 2026-12-13).
   - **Replay draws.** A replay must not deal a bridge just shown or one of the same
     shape. The pools (30 to 40 designs) are too small for that at tiers 2 and 3, where
     "same shape" also covers the same pattern at another height: about 4 replays in 10
     could not be dealt. `Draw.draw_replay` therefore loosens the test a step at a
     time: the tier's own test, then exact shape only, then only the four designs
     themselves. Over 1800 test replays: 57% needed no loosening, 39% exact shape, 3%
     the four only; a round could always be dealt. Bigger pools would remove the need.
   - **Level screen in the blueprint look (tried 2026-12-13, not final):** arg `bp`. The
     blueprint paper of the menus; each bridge in a thin white frame; the ground drawn
     in section (white outline and hatching, closer for soft earth), water a pale blue
     band, the road a white line; bridge pieces keep their material colours with a
     white casing; the run's stars in the dark pill of the menus. The default look is
     unchanged.
   - **Terrain collision (2026-12-13):** joints, pieces and wheels stop at the banks, the
     rock in the river and the crag, not only at the river bed (`add_ground`,
     `add_corner` in `sim/bridge_sim.gd`, shapes from `sim/design_builder.gd`). Before,
     wreckage passed through the rock. Labels version 3.
   - **Ads** (`game/ads.gd`): no ad network yet. A debug build grants the reward at
     once; a release build shows "No ad available".
   - `tools/test_rules.gd` checks the rules of `rules.md` section 10 that need no screen
     or device (57 checks). Not built: consent and privacy screens, the ad network, the
     per-device check of results, and backup settings in the export.
7. **The other worlds (Urban, Industrial, Mountain jungle, Wasteland, Space, Toy room,
   Workbench), explainer pages, export to Android and iOS.**

## 9. Still open (ask before deciding)

- **Home and Settings (built 2026-12-14: `game/home.gd`, `settings.gd`, `credits.gd`;
  Home is the first screen).** Still open: the ad choices and privacy rows (toasts until ads and the
  policy exist). Settings and Credits share a blueprint full of bridge drawings (a
  bridge being built, sections, a cable-stayed and an arch bridge: `blueprint_bg.gd`
  scene "building"); the privacy policy and ad choices screens use it too, when built.
  How to play (built 2026-12-14, `game/how_to_play.gd`): six blueprint
  sheets, one idea each (pick a bridge; three tests; one bridge of each result; the
  materials; a run of 30 with its two targets and free retries; worlds opening with
  stars), turned by Next or a swipe; Back and the last sheet's "Got it" go home. It
  borrows the world screen's sheet title, material cells and tests drawing. Open:
  whether a first-time player sees it before level 1, and the per-role tutorial above. Music and sound buttons stay on Home, Worlds and the world screen too.
  Background (chosen 2026-12-14): a level's valley full screen, the name and buttons
  over it. For now the brook with an all-timber Warren truss above the deck
  (`home.gd` SCENE and BRIDGE), rendered beforehand into `assets/home/hills.webp` by
  `tools/render_home_bg.gd` (run it again when the valley, light or bridge change, and
  check `home.gd` BRIDGE_CROP). The same picture cropped around the bridge is Green
  hills' tile on Worlds and its world screen picture. **To do:** a scene from the last
  played world, once a second world is playable (each world then needs its own
  picture, bridge and crop).
  The plan as it was: A home screen before Worlds:
  the game's name (not chosen yet) and a one-line promise, one still 3D picture, one big
  green button, then Worlds, How to play and Settings. The big button reads "Continue"
  with "world · level · stars" under it while a run is open, else "Play" with the world
  it goes to (Green hills on first launch, which opens its world screen and Start run).
  The phone's Back on Home closes the game; Back on Worlds and its "‹" go to Home.
  Settings holds language, music, sound, ad choices (the consent tool, rules.md
  section 6), the privacy policy, and credits (the credits screen above). Home shows
  none of these again. Open: whether Worlds and the world screen keep their quick music
  and sound buttons; the language row waits until a second language exists.
- **Credits screen (to build, asked 2026-12-14).** Credit Kenney (vehicles: Car Kit;
  sounds: Interface Sounds, UI Audio, Impact Sounds) and every other source in
  `assets/CREDITS.md`: Quaternius, and KolosStudios' Truck Tank (CC BY 3.0, credit
  required) if the wasteland uses it. Kenney and Quaternius are CC0 and need no credit,
  but get one anyway. Keep `assets/CREDITS.md` the one list: every new asset or sound is
  added there when it joins the game, and the screen is made from it.
- **Music for another screen (asked 2026-12-14).** `assets/music/happy_lullaby.ogg`
  (cynicmusic, CC0) is kept for the end of the game or the credits screen; play it with
  `Sfx.music("happy_lullaby")`. Green hills plays Apple Cider, Shepherd Dog and
  Gone Fishin'; Industrial plays ragtime jazz, Joy Ride and Banjo something (chosen by ear
  2026-12-15). One song for each stage of a run (levels 1-10, 11-20, 21-30), repeating
  through all its levels (asked 2026-12-16: the levels are too short to change song in).
- **Music in the menus (asked 2026-12-15, done).** Home, Worlds, a world's screen and the
  score screens play the music of the world played last, carrying on from the level where
  it was (`Sfx.music_for_menu`, saved as `last_world`). Before any game: Green hills.
  The old menu song (`menu_course_2`) is no longer played. The Toy room plays Toy Soldiers,
  Activity and Silly Boy (chosen by ear 2026-12-16).

Settled by `rules.md` (12 December 2026): one bridge of each star value per level, a level
is one test, runs with checkpoints instead of lives, one replay per level, rewarded ads
only, no daily puzzle, the phone's own backup for saves, a summary after every run.
Still open there: a no-ads purchase, synced saves, the end of the game, and the target
age.

- Vehicles for the Industrial and Mountain jungle worlds.
- Names: the worlds, the vehicles. The game is 4 Bridges (2026-12-16; a web search that day showed no app
  called that, not a full trademark search).
  Earlier candidates, checked by web search on 2026-12-14 (not a full trademark
  search):
  - Taken or too close: "Truss Me!" (an iPad truss-building game); "Will It Hold?"
    (the tagline of BoomBit's "Build a Bridge!"); "Cross Fingers" (a Mobigame puzzle
    game, too close to "Crossing Fingers"); "Snap Judge" and "SnapJudge" (quiz apps)
    and the radio show "Snap Judgment", too close to "Snap Judgement".
  - Free but leaning to poker: "Hold or Fold" (no app or live US trademark by that
    name, an itch.io prototype only; the App Store groups "Hold 'em or fold 'em" with
    casino apps, so the name may read as gambling).
  - Free as far as searched: "Span or Snap", "Trussworthy". Avoid "bridge" in the
    name: searches fill with the card game.

## 10. Working rules for this project

- Run the headless tests after any change to the simulation, and report the results.
- Never change a physics constant without re-running the labels, since every stored
  label depends on them.
- Prefer generating scene content from code and data over hand-editing scene files.
- After visual changes, run the scene and take a screenshot to check the result.
- Commit after each working step with a clear message.
- When a choice affects how the game plays or looks and is not covered here, ask first.

**Green hills playable from 1 to 30 (2026-12-15).** `REPEAT_LEVEL` is off: Next level
goes on through the run, Checkpoint after levels 10 and 20, Finish run after 30. The ad
for a replay is a stand-in (`game/ads.gd`): a dark full-screen "Your ad here" card,
5 seconds with a countdown bar, then ✕; the replay is granted when it closes. A real
ad network replaces it later. `tools/autoplay.gd` plays a whole run through the real
screens on its own save file (picking the strongest bridge, a few weak picks to try a
free and an ad replay) and saves a screenshot of each step: first run 84 of 90, both
checkpoints and the end screen reached, no script errors.

**Place backgrounds (2026-12-15).** A place whose look has an `ambience_<look>` sound
plays it instead of the hills' birds over the river: Mill river (the weir, the wheel
creaking every 4 s), Gorge (waterfall roar, cold gusts, a far crow, no birdsong), Under
the power line (a faint buzz), Soft banks (rooks), Crag and meadow (a breeze). All CC0;
see assets/CREDITS.md. The other places keep ambience_hills in Green
hills; all ten Industrial places have their own (forge, looms, sawmill, furnace, gulls, a
standing engine, the waterfall), all CC0.

**Worlds screen opening (2026-12-15, Pixel 5).** It took about 0.55 s to appear the first
time, then froze for 1.8 s in four steps while it built the four 3D sets for the locked
worlds' pictures; every time, the pictures drew at full height for a frame and then shrank
to fit, so the tiles moved. Now: those pictures are rendered beforehand
(`tools/render_world_tiles.gd` → `assets/worlds/tile_<key>.webp`; run it again when a
world's set or light changes), Home loads the Worlds scene in the background, and the
fitted picture height is kept for the session (the first time the page stays hidden for
the one frame it takes to measure). Tap to first frame 0.18 s, no freezes, no shift.

**Going on from a result (2026-12-15, timed on the Sony).** Next level held the screen
still for 1.3 to 1.4 s (four bridges and a new valley in one go). Now the tap is answered
in about 0.1 s: the cards are covered and the bridges appear one a frame, all there after
1.2 s. While the player chooses, with nothing moving, the next level's valley and the map
screen load on another thread (`level_screen.gd _warm_next`, `level_view.gd
preload_valley`/`warm`); to the map 0.3 s instead of 0.5 s. The reflection's sorting no
longer goes over the last place's ground as well.

**Every level starts the same way (asked 2026-12-15).** From a menu a level used to open behind a
"Loading level…" message with everything already there. Now a level to choose in always opens as
the next level does: the screen at once with its four cards covered, then the bridges one by
one (`_enter(staged)`). Home, Worlds and a world's intro load the level screen and the place
ahead (`game/level_ahead.gd`); a tap before that is done shows a stand-in of the same screen. On
the Sony, from the tap to the screen and to all bridges: from Home 0.23 and 1.4 s, from a
world's intro 0.12 and 1.15 s, the next level 0.05 and 1.3 to 1.4 s. A level left during its
test or on its result still opens as it was. Debug builds print "level start: ..." with both times from the tap.

**The map's picture is the last bridge the player picked (2026-12-15).** A still of the
pick's card, taken when its opening camera move is over at the start of the test
(`game/last_bridge.gd`), kept beside the save as `<save>_bridge_<world>.webp`. Until a
bridge has been picked: the home picture, as before.

**World 2, Industrial: the ten places (approved as 2D schematics 2026-12-15).** In
`world/scenarios.gd INDUSTRIAL`, drawn by `style_test/scenario_card.gd`. All ten are built in 3D (below).
In order: Mill race (5 bays), Canal wharf (6, boats under the left half), Old piers (8,
two stumps), Full dock (7, water just under the road), Lock flight (7, downhill one bay),
Between the mills (7, hooks on both sides), Under the gantry (7, crane over the middle),
Slag bank (8, one soft bank, a stump near it), Railway cutting (7, dry, trains under),
Chain gorge (9, the longest, two towers).
A sample of 160 generated bridges in each, with car, van, van+van, gave every result from
0 to 3 stars in all ten. What the last five needed from the generator and the
simulation is in (see "The last five Industrial places" below).

**To do, Industrial: just a bit more light (asked 2026-12-15).** All its levels are slightly too
dark. Not done yet. Each place's `light` in `world/scenarios.gd INDUSTRIAL` (sun, ambient).

**World 3, Toy room: ten places (schematics approved 2026-12-15).** In
`world/scenarios.gd TOYS`; a sheet of them all: `tools/schematics.gd`. Asked: rail bridges for toy
trains, and two double deckers whose tests may use one deck or both. Five road places (Rug river 5
bays, Cushion landing 6, Book stairs 7 uphill, Sleeping cat 8, Up from the floor 7, a ramp two bays
up that starts at floor level), three rail (Block
viaduct 8, Under the bed 7, Bunk bed 7), two double deckers (Two shelves 6, road over rail; Grand
junction 8, rail over road). Trains get heavier by adding wagons; rails are always level. The
simulation does not know a second deck yet.
The ramp was tried with generated bridges and Green hills' car, van and van+van: 1145, 458, 613 and
493 bridges with 0 to 3 stars. In 21 of the 2709 a vehicle drove over a broken road lying on the
floor and still passed: leave those out of its pool. No bridge may touch the floor
except at its anchors, as built or as it sags (asked; `clear_floor`). An eleventh, First train, was
dropped: the world stays at ten places and 30 levels.

**Industrial vehicles (2026-12-15): all steam.** `tools/make_industrial.gd` builds them
into `assets/vehicles/built/`, all our own: steam_car (13), steam_bus (19), steam_wagon (22),
traction_engine (28), the weights of Green hills' car, van, tractor and truck. No people on
them. Tried and dropped the same day: a horse and cart and a horse bus. The horses leapt to
the bank when a bridge broke (so none fell), which looked weird; they also reached far in
front and were heavy to draw. Their engine sounds (2026-12-15, `game/sfx.gd` ENGINE): a light
chuff for the car and bus, a heavy one for the wagon and traction engine, picked by ear by the
user; `assets/sounds/engine_train.ogg` is kept for a steam train. Their 19
loads are at the end of `world/loads.gd ALL`, mirrors of Green hills' own.

**Mill race, the first Industrial place in 3D (2026-12-15).** `world/ind_race.gd`, on
`world/ind_base.gd` (the parts the other places will share: brickwork, mill windows, setts,
quays, railings, gas lamps, chimneys, terraces, workers, goods). Albion Mill and its turning
wheel on the left, sluice gates and Victoria Mill across the race, a goods yard with crane
and tramway on the right, a street, chimneys and hills behind. Pool: 45 designs in 10
families (`designs/industrial/`), entry 175. One tier 3 load (steam bus, traction engine, two
steam buses) has no 2-star design, so the draw skips it. Bridge materials: creosoted timber,
green wrought iron, dark eyebar chain, plum-dark brick with pale joints (redder brick was lost
against the quay). Brick pieces stop short of the road (`_brick_ends`), or their corners came
up through the deck. Moving water uses the "flow" meta: a slide that repeats. About 130,000
triangles, as Mill river. On the Sony (2026-12-15), four bridges up: 35-40 fps, 48 with
three, 60 with two; Mill river, Rock in the river and Barge channel 37-42 in the same test,
Brook 45. Ground under paving is left out (`_hidden`; shadow-only pieces keep the quays'
shadow), and far houses and trees have less detail. To time a level on a phone, also in a
world not open yet: the `level:` flag in `game/perf_log.gd` (debug builds). The world stays locked in the game;
`world=1 level=1` opens it for tests. Places are found with `Scenarios.by_index` (0-9 Green
hills, 100 up Industrial), and kinds and styles per world in `LevelView.WORLD_KINDS`.

**The next four Industrial places in 3D (2026-12-15).** Same way of working as Mill race:
bridges and labels first, then the scene in several picture passes.
- *Canal wharf* (`world/ind_wharf.gd`, entry 202): narrowboats along the left wall and under
  the bridge, the canal company's buff-brick warehouse and glazed canopy, a boatyard with a
  hull on the stocks, an eight-sided toll house, lime kilns, an old humped bridge behind. A
  boat drifts under the span during a test.
- *Old piers* (`world/ind_piers.gd`, entry 160): an ironworks toward evening. Two broken
  stone stumps (inside the simulation's outline across the bridge), mud, a sailing barge, two
  blast furnaces running iron into a pig bed, a rolling mill, a brick viaduct; a train crosses
  it during a test.
- *Full dock* (`world/ind_dock.gd`, entry 76: the card is close in, as nothing hangs below):
  a three-master, a transit shed, a bonded warehouse on red iron columns, the harbour tower,
  a custom house; a paddle tug steams away during a test.
- *Lock flight* (`world/ind_locks.gd`, entry 222): paired locks in three steps behind the
  bridge among bottle kilns, the lock-keeper's cottage, a turning flint mill. The gates are
  weathered grey-green, as brown ones hid timber bridges.
New bridges in the generator, for places that need them only (Green hills' candidates are
unchanged): a bracket from one bank and knee braces on one bank, alone or with half a truss,
cable stays or a king post above (Canal wharf); arches from pier to pier (two or more piers).
`ind_base.gd` now also has boats, ships, a tug, horses, warehouses with loading doors,
bottle kilns, a viaduct, tank engine, wagons and track, and the wall the water ends at.
Full dock and Lock flight each have one tier 3 load without a 2-star design (the draw skips
it, as in Mill race).
On the Sony, four cards during a test, once running steadily: Canal wharf 49 fps, Old piers
44, Full dock 49-50, Lock flight 46 (Mill race 48); the first seconds of a test run at 33-41,
as in Mill race. `tools/autoplay.gd -- world=1` plays the 15 levels built so far.

**Industrial is open (decided 2026-12-15).** Players open it at 50 stars, as in rules.md section 4.
Development builds (the editor and debug exports, `OS.is_debug_build()`) keep every built world
open whatever the stars: `Progress.dev_open`; run with `-- locks` to see the player's version. A
world counts as built by `built = true` in `game/worlds.gd`; the others say "coming soon". Its
intro has its own subtitle, materials (timber, wrought iron, chain, brick) and piece colours.
Its picture on Worlds and the intro is a still of Mill race with a whole brick arch made for
the picture (`tools/render_place_tiles.gd`; run it again if Mill race's set changes). The Toy
room's is made the same way from Rug river (`-- world=toy`, 2026-12-16): the old one, from the first
style test, was too bright and hot.

**The Toy room is open (user, 2026-12-16).** Players open it at 108 stars; development builds have it open. Opening a
world takes: `built = true` in `game/worlds.gd`; its subtitle, blurb, materials and `PIECE_COLOURS` in
`game/world_intro.gd`; `designs/<world>/*.json` in `export_presets.cfg` (and the full, non-pool files left out); the
check in `tools/test_rules.gd`; then `tools/autoplay.gd -- world=<n>`.
On the Pixel 5 all ten places run faster than Green hills and Industrial do: 41-55 fps with four cards once running
(35-46 at Block viaduct, the slowest; Green hills 36-45, Industrial 32-43), 60 and more as bridges fall.

**No bridge overused (asked 2026-12-15: spread them, but no level harder).** Drawing every level
hundreds of times showed the same winner in nine rounds of ten at Green hills 16 and 22, and the
same failing bridge in up to 88% at Industrial 1. Now (`world/round_draw.gd`): no design gets more
than `MOST_SHARE` of the picks for its star count under a load, and a share of the rounds
(`READS_RIGHT`) is made to read right, the winner looking the strongest, so easy levels stay as
easy. Added to the pools, from the candidates already tested: whole, modest-looking bridges that
fail the first test, 5 each for Mill race and Between the mills, 4 each for Up the valley, Crag
and meadow and Soft banks, 2 for Brook (marked "extra" in the `_review.json` files, which
`generate.gd -- <n> pool` adds on top). The most repeated winner or failing bridge of any level is
now 45%. A player going by looks alone does as well as before or slightly better. The star targets
stay (17 and 36 in Industrial): picking at random should not be enough.

**Moving smoke in Industrial (asked 2026-12-15).** The puffs were fixed shapes stuck to the
engines, so a train that had stopped kept its plume. Now all the smoke of a place (trains, the
tug, chimneys, steam pipes) is one mesh that `world/smoke.gdshader` moves by the test's clock, so
a replay shows the same. Puffs stay where the engine let them go, so a moving train trails them;
one that stands gives a small wisp. Trains and the tug also gather speed and slow to their stop
(`LevelView.glide_at`). `ind_base.gd build_smoke`; one moving engine or boat a place. Green hills'
smoke is still fixed shapes. `LevelView.WORLD_VERSION` lets one world's places be baked again alone.

**The last five Industrial places in 3D (2026-12-15).** All ten are built: 30 levels. The world
stays locked until it is opened on purpose.
- *Between the mills* (`world/ind_mills.gd`, entry 90: vehicles start inside the mill): a lane
  of water between two cotton mills, the road through an archway in each, iron wall plates as
  hooks, two footbridges, hoists, an engine house with a clock.
- *Under the gantry* (`world/ind_gantry.gd`, entry 207): a travelling steam crane over the road,
  a stone yard, a sawmill with its saw turning, log rafts.
- *Slag bank* (`world/ind_slag.gd`, entry 167): copper works at dusk, a black slope of slag on
  the right with glowing runs, an engine with ladle wagons on the tip. Ambient light 0.9, so
  bridges show on small cards.
- *Railway cutting* (`world/ind_cutting.gd`, entry 192): no water. Earth slopes, four tracks, an
  island platform, signals; a train passes under the span during a test.
- *Chain gorge* (`world/ind_chains.gd`, entry 187): rock walls, two stone towers with the
  chains' saddles, a slate quarry, an inn, a waterfall; a ketch sails under.
New in the generator (the candidates of the 15 older places are unchanged): stays from hooks on
either or both walls, low trusses under a crane, an arch to a lone stump, chains and stays from
standing towers. The simulation's ground has the right-hand building (`crag_right`). A place
with `dry = true` gives empty `water_args()`: no water is drawn and nothing splashes.
`ind_base.gd` now also has a stump, a lattice girder, sloping banks, carriages and steam.
Between the mills, Under the gantry and Railway cutting each have one tier 3 load without a
full set of stars (the draw skips it).
Checked: every stored result simulated again (165,889 runs, 0 different); the C++
physics against the GDScript one (3,216 runs, 0 failed); all 30 levels played
by `tools/autoplay.gd`. On the Sony, steady: Between the mills 50 fps, Under the gantry 47, Slag
bank 48, Railway cutting 47, Chain gorge 51 to 59; 33 to 46 in the first seconds.

**The tutorial's map is the world screen's own (2026-12-15).** `game/how_to_play.gd` draws
`Intro.Metro` from `game/world_intro.gd`, so the two cannot drift apart again.

**Built so far.** 1, Rug river (2026-12-15): `world/toy_rug.gd`, shared parts in
`world/toy_base.gd`; 51 bridges in 10 families; the toy train runs round while a test runs.
Scenery near the bridge is pale wood, as the bright blocks are bridge pieces. Not timed on
a phone yet. To see it: `level:world=2 level=1..9` (the world itself stays closed).
2, Cushion landing (2026-12-15): `world/toy_landing.gd`, entry 202; 50 bridges in 9 families.
A toy airfield on a play mat under the bridge; the carousel of planes and the helicopter's
rotor turn while a test runs. Keep what stands right behind the bridge free of hard
stripes (the radiator's fins were). Not timed on a phone yet.
3, Block viaduct (2026-12-15), the first for trains: `world/toy_viaduct.gd`, entry 190; 49
bridges in 8 families. No toy train in the scenery near a rail bridge: it is taken for the
one being tested. Labelling took 34 min (road places 3 to 5): a train has up to 8 wheels.

**Toy trains (2026-12-15).** A train is a group like a pair of cars ("toy_engine+toy_wagon"), up to
an engine and three wagons. Engine 18, coach 10, brick wagon 15. `follow` in VEHICLES couples a
wagon 11 behind the one before (instead of FOLLOW), in `bridge_sim.gd` and `native/` (all three
libraries rebuilt). Each piece drives itself; nothing pulls between them. 19 train loads at the end
of `world/loads.gd`; `deck = "rail"` in a place gives its bridges rails.

**Places 4 and 5 (2026-12-16).** 4, Book stairs: `world/toy_stairs.gd`, entry 265, 50 bridges in 10
families; the road climbs 50 from a low pile of books to a tall one, over an open picture book, a
pop-up castle behind. 5, Two shelves: `world/toy_shelves.gd`, entry 158, 52 bridges in 14 families; the
first double decker, road over rail between two low bookcases, a dolls' house and a big wheel behind.

**Places 6 to 10 (2026-12-16).** 6, Under the bed: `world/toy_bed.gd`, entry 115; the bed's rail over the
whole track (`ceiling`), so nothing stands more than 28 high. 7, Sleeping cat: `world/toy_cat.gd`, entry 158;
the cat lies just behind the road, so that nothing falls on her, and breathes while a test runs ("breathe" in
`LevelView._move_scenery`). 8, Up from the floor: `world/toy_ramp.gd`, entry 184. 9, Bunk bed:
`world/toy_bunk.gd`, entry 275; yarn is tied to hooks on the bed's end frame (`post`). 10, Grand junction:
`world/toy_junction.gd`, entry 175; trains above, cars below. `decks` in `world/loads.gd` now says what runs on
top, "road" or "rail", and each double decker draws only its own tests. Bed and desk in Bunk bed are painted,
not bare wood: lolly sticks must stand out from what is behind them.
Bridges: Under the bed 58, Sleeping cat 48, Up from the floor 50, Bunk bed 46, Grand junction 53. Pixel,
steady in a test: 54-56 fps (Sleeping cat 53, Grand junction 48-49). Test windows on the desktop need `--disable-vsync`: a covered
window gets no frames and looks frozen.

**The cat wakes (2026-12-16, user).** She opens her eyes, only half (wide open looked wrong), when her
card's bridge has fallen (`BridgeSim.fail_t`): nodes with an "awake" meta, shown after the fall (x 1) or until
it (x 0), in `LevelView._move_scenery`. Watch again puts her back to sleep.

**The Toy room's sounds (2026-12-16, approved by ear).** Each place has its own background (`ambience_<look>`:
the cat purrs, children play outside Up from the floor, a toy train runs at Grand junction, else a clock, birds
through the window, toys being handled). Pieces break as toys (`TOY_SOUND` in `level_screen.gd`), a lost vehicle
clatters on the floor (`fall_toy`) and the toy train has its own engine. Made by
`../sound_packs/oga/toy_2026_12/mix.py`.

**Engines (2026-12-16, user).** One loop for each kind of engine on the followed bridge, so a van and a train are both
heard (it was the first vehicle's only). 

**The home screen moves (2026-12-16, user).** A car, a van and a tractor cross the bridge with their shadows, one at a
time, and the wind turbine turns, at 30 fps at most. No 3D runs: the camera never moves, so `game/home_scene.gd`
plays pictures rendered by `tools/render_home_bg.gd` (the valley, the blades, 24 views of each vehicle along the road,
and what stands in front of the road). The still picture shows at once, the rest joins when loaded. Run the tool, then
`--import`, after changing that valley, bridge, light or the vehicles. The turbine stands lower and nearer than in the
level (`TURBINE` there), its hub just under the star counter on a tall phone; a blade may leave the screen (user).
The bridge's shadows slide over the vehicles (user): `beams.webp` is the bridge as the sun sees it, `sun.webp` has for each
point of each view where the sun's ray to it passes, and how dark it gets. They lie where the sun really puts them; the
3D's own sit a little higher and to the right (its shadow normal bias). The old picture also had the level camera's reflection in the
water (a tree that was nowhere): `LevelView.look_from` now draws the reflection anew.

**Less stutter at a level's and a test's start (2026-12-16, user; timed on the Pixel).** Joining a bridge's parts
(`LevelView._append`) moves whole lists at once and reads each shape back from the graphics chip only once: the same
meshes (3333 compared), in a third of the time on the desktop; on the Pixel the next level's four bridges are there after
0.53 s instead of 0.76 s (Toy room). The four cameras wait until all bridges are there and frames come smoothly
(`level_screen.gd _swing`). Once after each app start, some six frames after four cards are first drawn, the Pixel's
driver stops for 0.25 s: the first level's cameras wait for that too. The picture of the pick is taken while it waits for
Start, and the graphics chip is woken as the finger goes down on Start: its first frame 55 ms instead of 84.
`detail` in perf_flags.txt logs where every frame over 30 ms went.

**"Level 8" over the opening (2026-12-16, user).** Big in the middle of the four cards from the moment a level opens,
while the cameras wait and swing in; it fades as they settle, or at once when a bridge is picked. Taps go through it.
Try again has neither: the place is there already, so its four new bridges are swapped in where the old ones stood,
the cameras in place (asked the same day; `level_screen.gd _enter(true, true)`).

**Credits in categories (2026-12-16, user).** Music, Vehicles, Vehicle sounds, Background sounds, Sound effects, Game
engine: the headings of `assets/CREDITS.md`, each with its own table. A new asset goes in the table it belongs to.

**World 4, Mountain jungle: ten places as 2D schematics (2026-12-16, waiting for approval).** `world/scenarios.gd
JUNGLE`; the sheet: `tools/schematics.gd -- world=jungle`. Not tried in the simulation yet. Jungle stream 5 bays, Great
fig tree 6, Three boulders 9, Rice terraces 7 up one, Waterfall 8, Down to the river 7 down two, Leaning giant 7,
Temple steps 8, Tunnel railway 8 (asked: a double decker, a train
coming out of a tunnel under the road; it took the place of Two giants, 8 bays, mud and a tree on both sides), Lost city gorge 10 (the longest gap in the game). New: trees as anchors for ropes, ledges part way down a bank,
a tree over half the road. Vehicles proposed, not decided: tuk-tuk, jeep, country bus, log truck (as heavy as Green
hills' car, van, tractor and truck), and a little steam train for Tunnel railway (as heavy as the toy train). To check when building: whether a vehicle rolls over a fallen road at Down to the
river, as on the Toy room's ramp, and whether 10 bays still read on a small card.

**Loudness (2026-12-16, user).** Everything is 2 dB up (`Sfx.ALL_DB`, through a limiter on the main audio bus), and Industrial and the
Toy room are matched to Green hills by measured loudness (LUFS): songs about -28, cars and vans -36.5, trucks -31.4,
backgrounds -45, collapse -24. **Must, for every remaining
world (user):** its sounds and songs get the same numbers; `python3 tools/loudness.py` measures them.

**1-star gaps (2026-12-16).** Up from the floor, Bunk bed and Under the bed had few kinds of 1-star bridge in easy
rounds (one came up in 43% of level 19; two in three at level 13 were arches with a piece missing). Filled from the
tested ones and with new ones; no level in any world now shows one bridge in 40% of rounds.

**One faceted style (2026-12-16, user: a MUST, see "Visual style").** The Toy room was partly smooth. Now
`ToyBase.facets()` starts every place's `build()`: balls ten sides at most, other round shapes twelve. Bodies
of animals are made with `lump` (a ball of flat faces; `paint` colours it by rows) and `tube`. Toy vehicles
(`tools/make_toys.gd`) have twelve-sided wheels and a matt finish. Green hills' vehicles were flat-faced copies of
the Car Kit until 2026-12-17; now they are our own too (`tools/make_hills.gd`, see "People and vehicles alike").

**Second deck (2026-12-16).** `deck2 = {y, deck}` in a place. A test step names what drives below after
"low:", and "&" joins the two decks: "toy_van&low:toy_engine+toy_wagon stop". Each deck is a lane with its
own vehicles (`BridgeSim.lanes`); the test holds when both are across and fails as soon as one fails.
Single tests may use one deck or both, but every set of three uses each deck at least once (user).
The lower road is pieces of role "deck". Designs: `Families.double`, `decks_web`, `through_arch`. 20 loads
with `decks = "road"`, 21 with `"rail"`. `tools/fill_gaps.gd` does not know double deckers; `tools/fill_decks.gd` makes theirs.

**Which deck takes the heavy load (2026-12-16, user: one deck may hold more than the other, so the answer
depends on which one it is).** Before, the order of two bridges swapped between loads for under 2% of pairs: nearly
every last test filled both decks, and every bridge tied them together well. Now 18 more loads for each place, in
pairs where the top deck decides and then the bottom one; lopsided bridges (`tools/fill_decks.gd`: one deck holds
1.6 times the other or more) in the pools (`_add_rivals`); and the draw puts a loser that would win under another
load beside the winner (`RoundDraw.DECK_MATTERS`). It now matters in 33-39% of rounds in Two shelves and 8, 56 and
76% in Grand junction (tiers 1 to 3; it was 0-8%). Going by looks still beats picking blind (`READS_RIGHT_DECKS`). A place must have
`picture = true` before `tools/generate.gd` runs on it.

**Cards and test row (2026-12-16, user).** Vehicles in the test row are one size in every level (24); a
row too long for the line is scaled down as a whole (`_fit_load_row`). The camera stands higher when the
road would be above a card's middle, and no bridge piece should be behind the name chip
(`LevelView._aim`, `frame_left`). The picked card's border reaches 6 past
the card and 4 over the picture (`FRAME_OUT`, `FRAME_IN`); a card cuts its children to its own shape, so the
card grows with it, and the glow is drawn by the parent, or the view's square corners show in it.
Industrial's bridge materials are lighter (`RealBridge.INDUSTRIAL`): their details must be easy to see
in every world.

**Vehicles never pass through a bridge (2026-12-16, user).** The two sides stand at 0.25 (were 0.2), wider
than any vehicle. Masonry and toy blocks over a road are two ribs, one a side (`RealBridge.RIB`,
`LevelView._stands_over_road`); below every road they stay full width. Struts across the bridge are left
out where they are lower than the place's tallest vehicle (`_clear`, `VEHICLE_TOP`: add new vehicles
there). Drawing only: labels unchanged. Toy pieces that cross each other also get their own depth.

**Trains keep going (2026-12-16, user).** A scenery train ("gentle") drives on after its card's test until
it has gone by (`LevelView.drive_on`), but a card that has gone grey is still: on the Pixel, Railway
cutting ran 33 fps with the grey cards drawn, 42 in a test and 54 at the result without. Pixel, steady in
a test: Two shelves 50, Book stairs 48. Stray steam taken out of Between the mills and Railway cutting.
Scenery changes show only after `tools/bake_valleys.gd -- "<place>"`.


**Limp cables and toy joints (2026-12-15).** Pieces that only pull (cable, eyebar chain, yarn) are
drawn limp once snapped or slack: `world/limp.gd`, links that swing in the picture only. The
simulation still has solid halves, so labels do not depend on it. Costs about 0.5 to 0.8 ms a
collapsing bridge on the desktop; not timed on a phone. Toy pieces meeting at a joint are set 0.003
apart in depth (`_set_layers` in `level_view.gd`), or their colours flicker.
Test windows run with `--fixed-fps 30` play at twice the real speed on a 60 Hz screen: judge movement
without it, or from `--write-movie` at 60.

**Calmer bridges (2026-12-15).** Bridges swayed too long after a vehicle or a break (user), the
same in every world. `BridgeSim.GAME_DAMP` is 2.0 (was 0.25: how fast the joints' motion dies
away); stiffness is as before. In both simulations, libraries rebuilt; the prototype's check
(`tools/test_sim.gd`) keeps 0.25. Label version 14: all 23 places tested again.
- Gaps the new results left in 12 places were filled with new designs: `more = true` in a place
  gives it sizes in between and single swapped pieces (`Generator._between`), and
  `tools/fill_gaps.gd` searches for a load and star value nothing fits (Mill race, Under the
  gantry, Chain gorge, Block viaduct; saved as `_added.json`, read by the generator).
- Sets: 8 whole failing bridges each (was 5), up to 4 more kinds of winner where a load had few
  (`_add_winners`). 47 to 56 bridges a place.
- Draw: `READS_RIGHT` is now set per world, so going by looks does as well as before; the winner
  stays through the attempts at a round, and easy rounds need three bridge types in half of them,
  not always four. Levels where one bridge comes up in 40% of rounds or more: 2, from 13.

### Jungle stream built (2026-12-16)

World 4's first place: `world/jungle_stream.gd`, its plants, animals, rock, falls and dirt road in
`world/jungle_base.gd` for the other nine. Vehicles in `tools/make_jungle.gd`: tuk-tuk 13, jeep 19,
country bus 22, log truck 28 (Green hills' weights). 51 bridges, every test can make a round. Bridge
pieces: bamboo, logs, rope, dry stone; logs and stone were made lighter so they read against the
green. **The whole world is Southeast Asia** (user): hornbill, gibbon, parakeets, red ginger, no
American animals or plants. The world stays closed; try it with `nosave world=3 level=3`. On the Pixel
35-38 fps with all four bridges tested, as Toy room, a little over Industrial (it was 25, then 31-32: small plants are now left
out of the reflection and the shadows, and leaf sides no camera sees are not made, `unseen_out`).
**The water upstream moves** (`run_water`, world/stream.gdshader): the pools glimmer downstream, foam
drifts along them, strands run over the steps; one mesh, by the test's clock like the smoke.
**Trimmed** (tools/trim_valleys.gd, after every bake of this place): the picture, the shadows and the
reflection each get a mesh with only the triangles that show in them, looked for from 162 camera
places, the sun and the water. 215 meshes became 30, a card 177k triangles became 85k, the picture
the same (at most 0.13% of the pixels differ). **All 31 places are trimmed** (2026-12-16): a card draws 25-60% fewer triangles and up to half the
pieces, the baked files went from 52 to 21 MB. Each was compared with its old picture at 30 moments:
at most 0.15% of the pixels differ (Grand junction 0.5%, a soft shadow in a drawer). The Industrial
water has never mirrored its buildings (LevelView leaves them out); kept so. On the Pixel with
four bridges tested, before -> after (fps): Green hills level 7 36-37 -> 39-42, Industrial level 1
33-37 -> 36-39 and level 8 31-32 -> 35, Toy room level 8 36-37 -> 37-38 and level 22 45-48 -> 47-49.
**The released game's levels are capped at 30 fps** (user, 2026-12-16, after trying it; level_screen.gd
MAX_FPS); the Pixel holds a steady 30 in the heaviest levels. Development (debug) builds are unlocked,
to measure a level's real speed: before the release, play a release build at 30 on both phones. Menus have no cap: at 60 scrolling looked worse on a
90 Hz screen. The home screen stays at 30. Android 15+ holds games to 60 Hz by itself. What limits the
speed now is the number of pixels, not the scenery (52-57 fps at half the sharpness; without shadows
or reflection only 2-3 more; light per corner instead of per pixel: no gain). A free view
(`look_from`) must build the valley afresh (`use_baked = false`).
On the Sony 37-47 fps with
all four bridges tested, 52-57 once only one or two move. Its own sounds and songs came on 2026-12-17 (below; then the Green hills
background and the real engines), the other six places.

### Fig tree, boulders and rice terraces built (2026-12-16)

World 4's places 2 to 4, on a shared river and banks (`world/jungle_river.gd`: curving edges, earth or
rock banks, bamboo, stilt houses, buffalo, egrets, people, longboat). Try them with
`nosave world=3 level=2` (fig), `level=4` (boulders), `level=7` (terraces).

- **Great fig tree** (`jungle_fig.gd`): late afternoon on a green river. The road comes out through the
  tree's own roots, as at Bunut Bolong on Bali; cloths and ropes round the trunk, ropes from it to the
  road. Spirit house, stilt village, lotus, wallowing buffalo, a boatman gliding by. 57 bridges.
- **Three boulders** (`jungle_boulders.gd`): noon among limestone towers (Thailand, Laos, Vietnam). White
  water parts round the three rocks; elephants bathing, a bamboo raft with cormorants, a temple. 48 bridges.
- **Rice terraces** (`jungle_paddies.gd`): morning on a hillside cut into 16 levels (a height field sliced
  at each step, walls along the cuts; by the bridge exactly the simulation's `ledges`). Planters,
  a buffalo at the plough, water falling from field to field. Paler behind the bridge. 53 bridges.

New in the simulation: `ledges` are solid ground with an anchor on each edge; no tower of its own
where a tree stands. New bridge kinds: props and arches standing on the terraces, pillars on the
rocks with braces, ropes from the tree with half trusses, bowstrings and lens trusses. A bridge that
uses the place's own anchors comes up in about 70% of the fig's rounds, 95% of the boulders' and
58-87% of the terraces'; no bridge in more than 28% of rounds. (A pool's `_review.json` with "extra"
adds tested designs by hand.) Trimmed and compared: 0.17%, 0.004% and 0.03% of the pixels differ at most.
On the Pixel with four bridges tested (unlocked, fps): fig 36-37, boulders 32-35, terraces 32-33: all over
the 30 cap, with little to spare in the last two.
Take pictures with `--disable-vsync`: with the screen off a window is never drawn and the tool waits.

### Waterfall built (2026-12-17)

- `world/jungle_falls.gd`: three limestone rims with turquoise pools (Kuang Si, Laos), the great fall right
  beside the bridge where the scenario's `falls` keeps pieces out, a tall fall off a cliff behind, a turning
  bamboo water wheel, bathers, macaques, otters. The wall behind the bridge is kept calm on purpose.
- Own designs (`sc.falls` in sim/generator.gd): brackets, half arches and branching braces from the left bank's
  deep pins (one straight piece would be too long), with half trusses, rope stays or bowstrings over the falls.
  2929 tested, 61 in the pool (11 picked by hand); in 91-96% of rounds; most shown 29%. entry 214.
- `Families.struts(..., "right")` used to make the left bank's braces: the fig tree's "Rope stays and knee
  braces" were never made. Fixed; 16 tested, 3 added to its pool (60).
- Pixel, unlocked, four bridges tested: 34-36 fps. Seen in closed-world test levels 10 and 13.

### People and vehicles alike in every world (2026-12-17)

User: the level of detail of Industrial for both, and one size of person everywhere.

- **People:** one builder, `folk` in `world/hills_mill.gd`, for Green hills and the jungle: Industrial's
  `worker` look (straight limbs, rounded body, round head), 0.26 tall with a cap, the size Industrial's had.
  Poses (stand, walk, carry, pick, climb, sit, cycle, pole), hats, a rucksack, stooping, rolled trousers.
  Before: 0.15 to 0.30 in Green hills, about 0.4 in the jungle. Use it for any new person; never another size.
- **Vehicles:** Industrial's, the Toy room's and the jungle's were alike already; Green hills' Car Kit models
  were plainer. `tools/make_hills.gd` builds its seven (car, pickup, van, tractor, gravel lorry, flatbed with
  pipes, milk tanker) on the same wheels, at the same length, height and colour; weights and labels unchanged.
  After a change: `tools/make_vehicle_icons.gd`, `tools/render_home_bg.gd`, then --import.
- The raw vehicle packs no longer ship in the app (export filter).
- Next: Green hills' landscape against the jungle's (cliffs, open ground, water, trees).

### Green hills' landscape like the jungle's: Crag and meadow first (2026-12-17)

User: one place first, shown before and after; then "do all nine", and "also to any people in there".

- `world/hills_land.gd` (under `hills_mill.gd`, over `hills_faceted.gd`): a place asks for it with `rich = true;
  _ready_kit(seed); _rich_land()`, others are unchanged. The ground follows the bank (rows along the river,
  columns from its top), so cliffs are blocks instead of thin spikes; trees with boughs and leaves, ferns, grass,
  flowers, shore stones, moving glints and foam on the water (from the jungle's builders).
- Crag and meadow: 130k triangles, 94k drawn per card after trimming.
- Trimming bug fixed (tools/trim_valleys.gd): the view's own bridge, the pool's first, set the framing, so where
  that one is tall the closest views were never looked from and small holes could show there. All packed again since.
- The other nine, the same day: `_rich_start(seed, stones)` in a place's build() stands for the old ground and water;
  stones' colours, grass, flowers and bracken are the place's own (`rock_cols`, `leaf_cols`, `cover_cols`, `petals`,
  `fern_share`, `keep_out`). New plants: poplar, weeping willow, oak, fruit trees, blossom, clipped hedges, bluebells,
  snowy firs, bare trees, holly, frosted grass. Waterfalls and burns run (`_running`). Faces turned from the sun are
  lighter (`shade_lift`), so no bank is near black. Brook has its own script now (world/hills_brook.gd).
- The last people not on `folk`: the cricketers (bats, pads, stumps in scale), the kayaker, the lineman in the bucket.
- 100-156k triangles a place, 45-82k drawn per card before trimming.
- Home picture rendered again with the new Brook. Its vehicles' wheels roll: the shader turns the rim and bolts
  inside the picture (`spin`, `hubs` in layers.json); the tractor has 3 pictures of its lugs a view (`PHASES`).
  Stones and reeds keep off Brook's jetty, ducks and boat, which only the home camera sees.
- Tried and taken back at the user's wish: the first test's vehicle coming from out of view. It waits in view,
  as before; test results unchanged (label version 14).

### The Mountain jungle's last five places (2026-12-17)

All ten places are built; its music and sounds are in and it is open (below). Scripts over
`world/jungle_life.gd` (animals, people's things, `hook_bough`), which lies over `jungle_river.gd`.

- **Down to the river** (`jungle_landing.gd`): off a high rock to a landing on the Mekong; stilt houses, fruit
  boats, a barge, a golden stupa. Vehicles fall into the water when the road breaks; none rolls on down.
- **Leaning giant** (`jungle_leaning.gd`): old lowland forest, the trunk over half the bridge; tapirs, sun bear, rafflesia.
- **Temple steps** (`jungle_temple.gd`): a Khmer temple's moat with stepped sandstone banks; five towers, monks, macaques.
- **Tunnel railway** (`jungle_railway.gd`): double decker in tea hills, the cane train on sleepers and rails (deck style
  `jungle_rail`) between a stone gallery and a tunnel. The engine is red: in dark green it was lost among logs and leaves.
- **Lost city gorge** (`jungle_city.gd`): 10 bays, a gate with stone faces, a tree on a ruin, two falls, pyramids in
  mist, a tiger. Its rock is grey: in brown, bamboo did not stand out. 10 bays still read on a card.

| Place | Pool | Most shown (tiers 1-3) | Rounds with a bridge on the place's own anchors |
| --- | --- | --- | --- |
| Down to the river | 54 | 26, 18, 21% | 87-94% |
| Leaning giant | 53 | 28, 24, 19% | 83-89% |
| Temple steps | 54 | 26, 20, 22% | 74-83% |
| Tunnel railway | 70 | 20, 20, 18% | 75-85% |
| Lost city gorge | 53 | 28, 18, 16% | 99% |

- **The double decker needed specialists.** At first the deck that takes the heavy load decided only 1, 13 and 23%
  of rounds (tiers 1-3): a few bridges won every test, and no road held more than the railway. `tools/fill_decks.gd`
  now also makes, for the jungle, roads that hold 47-56 over a railway of 18-28, and railways that hold 63 under a
  road of 13-28. Now 47, 54 and 49%.
- New vehicle icons need `--import` before the game shows them (the train's were blank in the test row).
- Seen: in every place 1 to 14 pool bridges (244 of 2,139) have a frame that drops through the road under its own weight
  and still counts as whole; 190 of them have one piece of the wrong material. Being fixed world by world: "Stiff joints" below.
- Pixel 5, unlocked, four bridges tested: Down to the river 36-43 fps, Leaning giant 38-47, Temple steps 37-38,
  Tunnel railway 33-37, Lost city gorge 33-34; an earlier jungle place (level 4) the same day 31-34.
- **Gaps filled, all ten jungle places (user asked).** For some hard vehicle sets nearly all bridges worth exactly 2 (or 1)
  stars had a visible missing piece, which gives them away. Now at least 3 whole bridges (at the game's margin, 0.03) for
  1, 2 and 3 stars in every set: `tools/fill_gaps.gd` for slot 11 in five places, the rest picked by hand ("extra" in the
  review files). Pools 53-70, most shown 30%, 8-12 whole bridges that always fail; the deck decides 47, 54, 49% in Tunnel railway.

### The Mountain jungle's music and sounds (2026-12-17, approved by ear)

- **Songs (user's choice):** Kingdom of a Million Elephants (levels 1-10), Bamboo Blitz (11-20), Chill Jungle (21-30).
- **Backgrounds:** one for each place, from what is seen there (koels in the fig, elephants at the boulders, the buffalo
  and bamboo chimes on the terraces, a Vietnamese temple's bell, gibbons, a long-tail boat, a far engine's whistle, a tiger).
  Mostly recorded in Malaysia, Borneo, Thailand and Vietnam.
- **Breaking:** bamboo, hardwood logs and rope have their own (`JUNGLE_SOUND` in `level_screen.gd`); stone and planks as
  everywhere. The wood's sharp peaks are held down in the files, or it would be 10 dB under timber without clipping.
- **Tuk-tuk:** its own engine, from a ride in Thailand. The other vehicles keep theirs.
- Loudness as Green hills (`tools/loudness.py`): songs -28.0, backgrounds -42.9, tuk-tuk -36.4, wood -21.8, rope -34.5.
- Played in the game: each place's background, the three songs and the breaks come at the right time; a recorded collapse
  does not clip. Made by `../sound_packs/oga/jungle_2026_12/mix.py`; its `listen.html` has the songs not chosen too.

### The Mountain jungle is open (2026-12-17, user)

- `built = true`; players open it at 172 stars, development builds always.
- Its intro has its own subtitle, materials (bamboo, logs, rope, dry stone; "Hardwood logs" ran out of its box) and colours.
- Its picture is a still of the Waterfall with a rope suspension bridge made for it (`tools/render_place_tiles.gd -- world=jungle`).
- The raw test results (`designs/jungle/<place>.json`, 119 MB) stay out of the builds, as the other worlds' do.
- `tools/autoplay.gd -- save=autoplay world=3` played a whole run: 30 levels, both checkpoints, retries, end screen, no errors.

### Stiff joints, and frames that break on the road (2026-12-17, user)

- Every joint was a loose hinge, so a steel top chord folded under its own weight where a beam really runs on through the
  joint, and the fallen frame passed through the road without breaking.
- **Beams run on (`BEND` in `sim/bridge_sim.gd`).** At each joint, the straightest pairs of the same material bend instead of
  turning: steel and timber within 35 degrees of straight, stone within 53 (its stones are cut to the curve). Bent past
  what their push or pull leaves over, steel and timber give way and stay bent. Joints on the ground are still hinges.
- **Stone holds only while squeezed (user's choice).** Past the edge of the stone the joint opens, and closes again when the
  load has gone. On the Brook this changes one bridge of 55: the arches are light, so the squeeze is small. Glued
  joints would save four more, two of them with a piece missing; not wanted.
- **Frames break on the road.** A joint that starts above the road and lands on it snaps its pieces.
- The same in C++ (`native/src/bridge_core.cpp`), checked bit for bit by `tools/test_native.gd`.
- **World by world.** `Scenarios.STIFF_WORLDS` has the worlds that use it: all four built worlds (Green hills, Industrial, Toy room,
  Mountain jungle). A new world is labelled with them from the start: add it there before running `tools/generate.gd`.
- Labels version 15 for those worlds (`STIFF_VERSION`), 14 for the others.
- **Green hills re-tested.** Of the 518 pool bridges, 95 got other stars, mostly up. Gaps filled from designs already
  tested, plus new ones for the Gorge: every place has at least 3 whole bridges for 1, 2 and 3 stars at each load, and
  at least 8 whole ones that always fail. No frame passes through the road any more. `READS_RIGHT.hills` is now
  [0.7, 0.36, 0.3], so levels are as hard to read as before; no bridge is in more than 37% of a level's rounds.
- **Industrial re-tested (same day).** 100 of its 502 pool bridges got other stars; 58 had a frame that dropped through
  the road, now none (an arch under Lock flight's road is touched by the sagging road as it fails). Gaps filled, with new
  designs for Full dock, Lock flight and Railway cutting: 560 bridges, the same floor as Green hills.
  `READS_RIGHT.industrial` is now [0.95, 0.55, 0.43]; no bridge is in more than 34% of a level's rounds.
- **Toy room re-tested (2026-12-18).** Its pools changed the most (Two shelves kept only 24 of 65 bridges). Nothing
  passes through the lower road of a double decker either, so the road check needs no second deck. Gaps filled, new
  designs for Under the bed and Bunk bed: 587 bridges. `READS_RIGHT.toy` is now [0.65, 0.5, 0.3]; the double deckers
  read as before without a change. Most shown 36%.
- **Mountain jungle re-tested (2026-12-18).** 70 of its 570 pool bridges had a frame through the road, now none (Tunnel
  railway's lower road too). Gaps filled from tested designs, plus new 1-star ones for Leaning giant, whose bowstring was
  in 42% of the easy rounds: 589 bridges. `READS_RIGHT.jungle` is now [0.65, 0.28, 0.13], as hard to read as before;
  most shown 34%.
- **A failing bridge** is one where the vehicle does not get across, nothing else (user, 2026-12-18): one that falls
  under its own weight counts too. Every place has at least 8 that fail every test and have no piece missing.

### Smoke and water trails that move (2026-12-17, user)

- The Barge channel's barge had still smoke and a wake stuck to its hull. All places checked for the same.
- **Smoke** (`_smoke`, `_plume`, now in `world/hills_mill.gd` for every world): the barge, the chimneys in Barge channel, Up
  the valley, Rock in the river, Under the power line and Gorge, and Up the valley's steam train.
- **Wakes** (`wake`, `world/wake.gdshader`): marks stay on the water where the boat was, spread and fade; none while it stands.
  The barge, Full dock's tug, Canal wharf's boat, the Waterfall's otter.
- **Still falls** (`falling`): the dam in Under the power line, Chain gorge's fall, the rush at Lock flight's gates.
- A boat that moves needs `wake()` between `before` and `group()`. `tools/bake_valleys.gd -- "Gorge"` now bakes only the Gorge.
