# Hero sprites

Turns the hero sheets in `src/assets/` (one folder per class: `Tanks`, `Fighters`, `Range`,
`Support`) into the images the battle uses. The owner marks the pictures the game uses on each
sheet, always in this order: the idle poses, the basic attack pose and its effect, the ultimate
pose and its effect, the getting-hit pose and the death pose. The ultimate's effect can come in
named pieces that the game animates (Angry Hero's ground smash: burst, crater, rocks, debris,
dust). The battle's hero cards and boss bar show a head icon, and the ultimate and boss cut-ins
show a card picture: a sheet without its own icon and card gets them from its first idle pose (the
whole pose is the card, a square crop of its head and shoulders the icon).

Needs Python 3 with Pillow and numpy (`pip install pillow numpy`).

## One pixel grid for everything

The sheets were drawn at very different resolutions (the first batch went from 41 to 115 pixels for
a body), so shown at the same height their pixels came out different sizes. The cut step
redraws every battle image (hero frames, effects, background) onto one shared grid, set by
`pixelGrid` in `heroes.json`:

- `canvasHeight`: the screen is this many grid pixels tall (1080, so each grid pixel is exactly one
  screen pixel at 1080p). It was 360 until 2026-12-09, when the owner found the heroes blurry: a
  60-pixel hero kept only about a quarter of its sheet's detail.
- `heroHeight`: a hero with `displayScale` 1 is this many grid pixels tall (180).

Roblox images can't be bigger than 1024×1024 (`MAX_IMAGE`):
- A fighter whose frames don't fit in one image gets more: `<id>.png`, `<id>2.png` and so on, with
  the same cells. The game picks the image for each frame (`images` and `perImage` in
  `SpriteSheets.luau`).
- A background is cut at the grid's size divided by the smallest whole number that fits (960×540
  for a 1080 grid), so its pixels still cover whole grid pixels.
- When `pixelGrid` grows, a fighter whose source sheet is gone (Demise) keeps its last cut, redrawn
  bigger by copying each pixel as a block. That only works for a whole-number change.

On screens under 1080 pixels tall the game has to shrink the battle images, so there it smooths
them instead of keeping them blocky (`BattleLayout.resampleMode`); blocky shrinking would drop whole
rows of pixels.

**Red shots and slashes** are drawn as orange explosions (owner, 2026-12-28): `"orange"` on a fighter or background lists the
boxes on its sheet, `[x0, y0, x1, y1]`, whose reds turn orange in the cut. The sheet itself stays as drawn. `"orangeFrom"` (0 to 1) is how strong a red has to be, so gray rocks with a hint of red stay gray (Red Angry Hero's). `"feet": "between"` stands every pose on the middle between its two feet, for a sheet whose hero would otherwise jump sideways between poses (the New Year skins). `"upright"` names
the pieces that would land upside down (a runner's shadow, a crack in the floor) and are cut the other way up.

**The pixel filter is off** (owner, 2026-12-12: "no filter at all"; `"filter": false` in
`pixelGrid`). Fighters', pets' and effects' battle images are only resized to their size on the grid,
smoothly (Lanczos, with premultiplied alpha), keeping their soft edges and every color. Backgrounds and
menu pictures are cut as before. Fighters whose sheet is gone keep their last (filtered) cut until
their new sheet is wired. With `"filter": true` (or no `filter`), the cut works as the rest of this
section says:

Art that has to shrink is averaged down; art that has to grow is first doubled with Scale2x, which
rounds off diagonal edges. Afterwards every pixel is made fully solid or fully
clear and snapped to the image's own palette, so the result stays crisp. The game shows every image
at `size / canvasPixels` of the screen, so all pixels match. `displayScale` and `effectScale` are
baked into the images, and so is `ultimateEffectScale` for the ultimate's pieces. Head icons and card
pictures are for menus and keep their full resolution.

`build/sprites/scene.png` shows the background with every hero on it, the way a 1080p screen draws them.

## Adding or changing a hero

0. **A sheet on solid black** (one sent through the chat) needs its transparency back first:
   `python tools/sprites/unblack.py <sheet.png> <out.png> --poses <y under the pose row>`. Look at the result on a
   light ground before cutting it.
1. **Find the part numbers.** Every separate picture on a sheet gets a number:

   ```
   python tools/sprites/find_parts.py src/assets/<Class>/<sheet>.png build/parts.png --alpha 128 --dilate 1
   ```

   Open `build/parts.png` to see the numbers. If a frame is merged with its text label, lower
   `--dilate` (to 0) or raise `--alpha`. If a frame is split into pieces, raise `--dilate`.
   To look at chosen parts up close (to pick ultimate pieces), `crop_parts.py` puts them side by
   side, labelled with their numbers and sizes; `54+55` shows parts merged into one picture:

   ```
   python tools/sprites/crop_parts.py <sheet> build/crops.png 128 1 2 45 22 54+55
   ```
2. **Add the hero to `heroes.json`** with the same `alpha` and `dilate`, and the part numbers for
   the marked pictures:
   - `idle`: the idle poses, in order; `attack`, `ultimate`, `hit`, `death`: one pose each
     (`ultimate` and `hit` can be left out; the game then uses the attack and idle poses).
     **A pose includes its effects** (owner, 2026-12-15: "Make sure that the background effects are
     always included"): the sparks, flames, leaves, wisps and embers drawn loose around the body
     are separate parts, so list them with it, body first (`"attack": [22, 10, 11, 23, 29]`).
     Every loose part near a pose belongs to it, unless it's an ultimate piece. Check the cut
     frames side by side with the sheet. A first idle frame made taller by its effects needs a
     bigger `displayScale` (times the new height over the old) to keep the body's size, and its
     `effectHeight`, `ultimateEffectHeights` and `ultimateEffectWidths` smaller by the same ratio,
     since those count in that frame's height.
     `build.py cut` checks it: a small part drawn round a pose's body (level with it, within 15% of
     its height, nearer it than any other frame) that the hero doesn't use anywhere gets a
     `WARNING: <hero>: its <pose> pose leaves out parts [...]`. List them with the pose, or, if a
     part really isn't the pose's, in `looseParts` (a list of part ids) to quiet it. A part the
     warning says hangs below the feet would lift the pose if listed. The effect rows under the
     poses are too low to count (`loose_effects` in `build.py`).
   - `effect`: the basic attack's effect, pointing right. For a melee hero it bursts on the target;
     for a ranged hero it's the shot that flies there.
   - `hitEffect` (ranged heroes): the burst the shot makes on the target when it lands.
   - `ultimateEffects`: the ultimate's effect pieces by name, each a part number or a list of them
     merged into one picture. The names are what the game's code for that ultimate looks for
     (Rage Smash: `burst`, `crater`, `rocks`, `debris`, `dust`). A piece the sheet's haze joins to
     its neighbours (even at `dilate` 0) can be `{"parts": [...], "box": [x0, y0, x1, y1]}`: only
     those parts' pixels inside that box on the sheet (The Above All's pillars and targets, 2026-12-14).
     `effect` and `hitEffect` take a box too (Whip Hero's spark, cut free of the whip's handle).
     `"round": true` beside the box keeps only its oval (Canto's rings, cut out of their trails).
     `"without": [x0, y0, x1, y1]` leaves a box on the sheet out (the tip of the next pose's star, Happy Homan's).
   - `ultimateEffectsOf`: the hero whose pieces this one's ultimate plays, instead of its own sheet's. Only the
     ascended Panther Hero and Shukri: `shukri_A.png` is drawn as Panther Hero and `panther_hero_A.png` as Shukri, so
     their bodies are swapped but their ultimates' pieces aren't (2026-12-29).
   - `icon` and `card`: only if the sheet has its own; otherwise they're made from the first idle
     pose.
   - `effectsSheet` (a redrawn hero whose ultimate still uses its old pieces, 2026-12-12):
     `{"source", "alpha", "dilate", "body"}`. The poses come from `source`, while `effect`,
     `hitEffect` and `ultimateEffects` are part numbers on this other sheet (the old one, kept in
     `src/assets/Heroes_old_effects/`). `body` is the old sheet's first idle pose: the pieces are
     sized against it, so they come out as big as before next to the new body.
   - `oldEffects` (a hero whose own effects moved to its redrawn sheet, but whose old pieces another
     scene still borrows, 2026-12-13): `{"source", "alpha", "dilate", "body"}` like `effectsSheet`,
     plus that sheet's own `ultimateEffects`, `ultimateEffectScale`, `ultimateEffectHeights` and
     `ultimateEffectWidths`. Those pieces join the hero's ultimate pieces, cut and sized as they
     were, so their uploads still hold; their names mustn't repeat the hero's own. Red Skeleton keeps
     the glint, cube, lattice, ring and `cubeBurst` that Blue Room (Tesseract Fragment) borrows.
   - `extraEffects` (ultimate pieces drawn apart from the hero's sheet, 2026-12-13):
     `{"source", "alpha", "dilate"}` plus that picture's `ultimateEffects`, each sized in its
     `ultimateEffectHeights` or `ultimateEffectWidths` (it has no body to scale by). They join the
     hero's ultimate pieces; their names mustn't repeat the others. Gamble's four suit icons
     (`gamble_suits.png`, drawn by Claude for Royal Flush) are the example.

   **The attack effect's size (the standard since 2026-12-09):** set it as a multiple of the hero's
   height in the battle, so it comes out the same whatever size the sheet draws it:
   - melee heroes: `"effectHeight": 1.0` and `"effectHeightScale": 2`, a hit about as tall as the
     hero (like the first Tanks'), drawn twice as tall as the sheet has it. A thin piece that would
     come out a sliver can keep `effectHeightScale` 1 (Stretchy Hero).
   - ranged heroes: `"effectWidth": 0.8` (0.45 for a round shot like an orb or a bomb) and
     `"effectHeightScale": 1` for the shot, and `"hitEffectHeight": 0.9` for the burst.

   Pick a crisp piece in the hero's own colors that's drawn big on the sheet; a small piece blown
   up looks soft next to the others. `effectScale` (instead of `effectHeight`/`effectWidth`) and
   `ultimateEffectScale` size effects against the hero directly; the first seven Tanks still use
   `effectScale`. An ultimate's pieces can each get their own size instead:
   `"ultimateEffectHeights": {"<piece>": 0.9}` makes that piece 0.9 times the hero's height, and
   `"ultimateEffectWidths"` does the same by width (for wide, flat pieces like cracks or a beam).
   Pieces without one keep `ultimateEffectScale`. Gauntlet Titan is a full example. `displayScale` sizes the hero against the others (the owner's rule since 2026-12-12: the top of the head, without horns, crowns, tails or flames, is `heroHeight` above the feet; since 2026-12-15 also without helmet spikes, antennae, sparks, auras or a raised weapon, and the feet are the soles, with nothing hanging below them in the pose (owner: "I dont want accessories to be included in the sizing"); a hero whose first idle frame is taller than its head gets the scale that brings its head up to that line; heroes the owner calls naturally bigger get 1.1 or 1.2 on top). In `heroes.json`, Akoya is a full
   example of a melee hero and Oracle of a ranged one.
3. **Cut:** `python tools/sprites/build.py cut <id> <id> ...` cuts only those fighters, pets and backgrounds (and
   `gear`, `eggs` or `emblems` by those words); every other file stays as it is. `cut` alone cuts everything, which
   also undoes the pictures swapped by hand since (`Superhero-Pixel-Legends-old-art/README.md`, the folder next to this one), so use it only when the grid changes.
   Check `build/sprites/preview.png`: every frame should
   be whole, with the feet on the bottom line of its cell. Check `build/sprites/scene.png` for size (a full cut).
4. **Upload** the changed images from `build/sprites/` through Roblox Studio (Claude does this with
   the Studio MCP `upload_image` tool, from a local web server on 127.0.0.1). Save the result as JSON
   (`{"<url or file name>": "rbxassetid://..."}`) and record it:

   ```
   python tools/sprites/build.py record <uploaded.json>
   ```

5. **Write the Luau module:** `python tools/sprites/build.py luau`. It writes
   `src/ReplicatedStorage/Features/Sprites/SpriteSheets.luau` and warns about images that were never
   uploaded or changed since their upload. Then run `stylua` on that file: the step writes each
   gear piece on one line and StyLua splits the long ones, so without it the diff shows hundreds of
   changed lines that aren't changes.
6. Add the hero to `src/ReplicatedStorage/Features/Heroes/HeroDefinitions.luau` with the same id.

A fighter or background whose source file is gone from `src/assets/` keeps its last cut: the cut
step warns and reuses the earlier images and their uploads (so far Demise and the New York
background). Put the file back to cut it again.

## Enemies

Enemies with art (the boss Demise, and story mode's Act 1 from
`src/assets/Story_Mode/Act_1/Chapter_1/` to `Chapter_9/`: each chapter's three goons on its
`*_enemies.png`, its elites and bosses on sheets of their own) go under `enemies` in `heroes.json`,
with the same fields as heroes, and end up in `SpriteSheets.enemies`; the id must match the one in
`src/ReplicatedStorage/Features/Enemies/EnemyDefinitions.luau`. Enemies face left, so a sheet drawn
facing right gets `"flip": true`, which mirrors the battle frames. The effect isn't mirrored: the
game turns shots toward their target and expects them to point right. It doesn't turn a melee strike, a hit burst or a
special's `fan` or `slam`, so name the ones of those that point somewhere in `mirror`
(`"mirror": ["effect", "hitEffect", "fan"]`) and the cut turns them round, to point the way the enemy strikes.
Enemies without art stay colored blocks.

Act 2's (2026-12-24) are cut from `src/assets/Story_Mode/Act_2/Chapter_1/` to `Chapter_9/` the same way. `Chapter_9/`
holds chapter 10's enemies and map too: the two were one chapter until later that day (act 1's as well). Five were redrawn the same day; the first sheets that still give
effects (`effectsSheet`, `oldEffects`) are in `Act_2/Old_effects/`.

An enemy's id can't be a hero's id: the cut images share one folder (`{id}.png`, `{id}Effect.png`
...), so the enemy's would overwrite the hero's. Cold Soldier, Red Skeleton and Green Imp are
playable heroes too, so as bosses they're `ColdSoldierBoss`, `RedSkeletonBoss` and `GreenImpBoss`
(their names in the game are the same), and so are act 2's `MpakuBoss` and `DeathMongerBoss`.

The four raid bosses (`RaidDeceptiveGod`, `RaidMadRobot`, `RaidGauntletTitan`, `RaidDrDemise`,
`docs/RAIDS.md`) are cut from `src/assets/Raids_Mode/`, whose sheets are their heroes' own, byte for
byte. They use their heroes' poses, flipped, at 1.55 times the hero's `displayScale` (the Celestials'
size by the head rule, keeping a naturally bigger hero's 1.1 or 1.2), and cut the pieces their
scenes name at that scale. Pieces the sheets don't have are drawn by `tools/raids/draw_pieces.py`
(Mad Robot's reticle and brackets, Deceptive God's question mark) and come in through `extraEffects`. So do the
pieces of act 2's Mythic scenes that no sheet has, drawn by `tools/gear/draw_pieces.py` and kept with the boss whose
Mythic plays them (Klav, Mpaku, Death Monger, Whip Hero, Phantom, Red Dynamo; `docs/GEAR_PLAN.md`, "Story Act 2").

An enemy's special (EnemyDefinitions) shows with the `ultimateEffects` pieces the battle knows by
name: `buff` is drawn at every enemy's feet (a call for backup, the Lookout's), `fan` bursts in
front of the enemy as it fires (Cowseye's), `card` is what flies at each hero its special hits, and
`slam` comes down at the feet of each hero it hits instead (Bosspin's stomp, Electric's bolt). After
a card or a slam, the enemy's `hitEffect` bursts on the hero if it has one.
A story chapter's map is a background (`backgrounds` in `heroes.json`, such as `HellsKitchen`): the
battle's background in its stages and the map in the story menu. A stage can have its own
(`background` on the stage in StoryDefinitions); none has one since chapter 9 was split (2026-12-24).

**Where a map's floor begins (2026-12-24):** the fighters' upper row stands 69% of the way down the picture and the
lower one 80% (`BattleLayout.ROW_FEET_Y`), on every map. **A map's floor should begin 61 to 66% of the way down**, like
act 1's; if it begins lower, the upper row stands on the wall and looks like it's floating. Tell whoever draws the
next maps. A map that came out lower doesn't have to be drawn again: `"floor"` in `backgrounds` says how far down its
floor begins (`0.708`), and the cut raises it to `FLOOR_TOP` (0.625), or to the map's own `"floorTop"`. What stands on
the floor moves up as it is, losing a strip at the top, and the floor is stretched down to the bottom edge. Five of
act 2's maps are raised like this (`JabariGate`, `WakandanGate`, `TurbinePlant`, `PymReactor`, `TenRingsTemple`).
Check one in a fight with both rows filled, heroes and enemies.

## Pets and eggs

The pets' sheets are in `src/assets/Pets` (the plan is `docs/PETS.md`). A pet goes under `pets` in
`heroes.json`, by its id in `src/ReplicatedStorage/Features/Pets/PetDefinitions.luau`, and ends
up in `SpriteSheets.pets`:

- `idle` (two poses), `action` (the pose its skill uses) and `poses` (any extra poses its skill
  needs, by name, like Jeffy's `bellySlide`). There's no attack, hit or death pose.
- `height`: how tall its first idle pose is, in hero heights (`petSize.height`, 1, unless set). The
  cut shrinks it further if an idle pose would come out wider than `petSize.maxWidth` (1.5).
- `flies`: it hovers over a shadow instead of standing on the ground.
- `skillEffects`: its skill's pieces by name, like `ultimateEffects`, sized by
  `skillEffectHeights` or `skillEffectWidths` in hero heights (not the pet's).
- `effectsSheet` (`source`, `alpha`, `dilate`): cut the skill's pieces from this sheet instead of
  `source`, with its own part numbers. The 18 pets the owner redrew on 2026-12-11 keep their old
  sheets' pieces this way (`src/assets/Pets/old_effects/`). Every piece from it needs a height or
  width.
- Its menu pictures keep the sheet's resolution: `portrait` is a square from the top of its first
  idle pose at the right end, where the head is (pets face right), and `picture` is its second
  idle pose.

A pet's images start with `Pet` (`PetJeffy.png`, `PetJeffyPortrait.png`) so they can't clash with a
hero's. The cut also writes `pets-preview.png` (every frame) and `pets-lineup.png` (each pet at its
place in the formation's fifth spot, with the back hero behind it, at 1080p size, for checking
sizes).

`eggs` cuts `src/assets/Pets/eggs.png`: each rarity's `egg` and its hatch `pieces` as drawn (menu
pictures), with `pieceHeights` (how tall the hatch shows each piece, as a share of the egg's
height), and the `plain` egg from its own file. They end up in `SpriteSheets.eggs`. The plain egg
is a stand-in that `python tools/sprites/plain_egg.py` draws; a drawing saved over
`src/assets/Pets/egg_plain.png` replaces it.

## Gear

The item sheets are in story mode's chapter folders, one per chapter:
`src/assets/Story_Mode/Act_1/Chapter_N/`, the file with `items` in its name (the names differ a
little, such as `Chapter_1_items.png` and `chapter_2_items.png`). Each is a 3x3 grid of pieces, row
by row. `gear` in `heroes.json` lists each act's `source` and its nine
`items`, in the sheet's order, by their ids in
`src/ReplicatedStorage/Features/Gear/GearDefinitions.luau`. The cut makes one atlas per act
(`Gear1.png` ... `Gear9.png`), each piece centered in its own `cell`-pixel square (shrunk to fit
inside `padding`, or grown by whole pixels if it's small), so nine uploads cover the sheets' 81
pieces. A piece drawn later on a picture of its own goes in its act's `extras`
(`{"source", "item"}`): the cut takes the whole picture as the piece and puts it in its own
`cell`-pixel square, `Gear_<id>.png` (Reptile's Scaly Plate, chapter 9, 2026-12-13).
The `sheets` block cuts boss item sheets (Boss Rush, Origin Boss, World Boss, Raids), act 3's ten item sheets (atlases
`Act3Chapter1` to `Act3Chapter10`, seven pieces each) and its two sheets of Mythic armors (`Act3MythicArmor1` with six,
`Act3MythicArmor2` with four), act 2's nine item sheets
(atlases `Act2Chapter1` to `Act2Chapter9`, seven pieces each) and the four sheets of new pieces from the chapter split
(`Act1Chapter9New`, `Act1Chapter10New`, `Act2Chapter9New`, `Act2Chapter10New`) and the two of act 2's third Rares
(`Act2RareAccessories`, `Act2RareArmor`) the same way, a
`columns` x `rows` grid in the order of its `items`. A `null` item is a cell that isn't a piece (a
World Boss sheet's loot bag, cut for the BAG by `tools/ui/make_world_boss_art.py`), and it gets no square. An item
named in two cells is one piece drawn in two halves (Thunderlash Gauntlets).
`deleted` lists the pieces taken out of the game (10 Rares of act 1, 2026-12-24). They stay in `items` and on their
atlases, so no square moves and nothing is uploaded again, but `build.py luau` leaves them out.
They end up in `SpriteSheets.gear`, by gear id: the atlas and the piece's square on it, for
`ImageRectOffset` and `ImageRectSize`. A piece is every part whose middle falls in its third of the
sheet; specks under `minPixels` are left out.

## Emblems

`emblems` in `heroes.json` cuts the emblem sheet in `src/assets/Emblems` (a `columns` x `rows`
grid, row by row, in the order of its `items`, by their ids in
`src/ReplicatedStorage/Features/Emblems/EmblemDefinitions.luau`) into one atlas, `Emblems.png`,
each emblem centered in its own `cell`-pixel square. They end up in `SpriteSheets.emblems`, like
gear. The first sheet's emblems touch each other, so it's cut with `dilate` 0.

New uploads wait in Roblox moderation for a few minutes before they show in the game.

`asset-ids.json` keeps each uploaded file's id and a hash of the file, and the luau step warns when a
file changed since its upload. Changing `pixelGrid`, `displayScale` or `effectScale` changes the
images, so those need a new upload.
