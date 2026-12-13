# Ultimate rework playbook

How to rework a batch of hero ultimates the way the owner wants them, from a short list like this one:

> needs ultimate rework:
> Oracle is a support (give team buffs instead)
> Panther hero (hes a fighter, goes up close to each enemy and scratches them 1 by 1)
> Red witch (spawns a huge portal)
> Sorcerer hero (right now he has some kind of burn vfx on allies, thats wrong, make it a star or glow instead)

When a message like that comes in, follow this file from start to finish. The owner shouldn't have
to explain the why or the standard again.

**Since 2026-12-12, Claude plans hero ultimates, not Codex** (owner: "I actually dont wanna delegate
to codex anymore"). Every hero's ultimate is planned in `docs/KIT_PLAN.md`; where this file says
Codex writes a concept or names an ultimate, take it from that plan (or plan it there) instead. The
quality standard, the steps, testing and reporting here still apply.

## Why this is happening

- A friend of the owner added 47 heroes (on the branch `add-remaining-tanks`, now merged into
  `main`). Their ultimates are
  generic: small or faint effects, the hero doesn't act the move out, one flash for everything.
- The owner wants every ultimate as thought-through as the first seven Tanks (Angry Hero, Rock Hero,
  Shield Hero, Symbiote Vigilante, Claw Mutant, Insect Man, Steel Mutant). In their words: "I want
  this quality for every single hero."
- They send heroes in batches of about four or five, with a note per hero. Each note is one of
  these:
  - **A concept** ("spawns a huge portal", "fires a beam from his chest"): build it.
  - **A role fix** ("he's a support, give team buffs"): the ultimate's rule changes to fit the role.
  - **A visual bug** ("burn vfx on allies, that's wrong, make it a star or glow"): fix the look only.
  - **"Fix it" with no note:** design it yourself from the hero's sheet and role, and make it the
    standard below.

## Ask only what's really open

- **Don't ask** when the note is a concept that fits what the ultimate already does in battle. Build
  it straight away; the server side stays as it is.
- **Do ask** when the note changes the rule but leaves the details open: which buff, which enemies
  it reaches, how strong. Use one AskUserQuestion with one question per such hero (at most four).
  Give 2 to 4 concrete options with the numbers spelled out, and put your recommendation first,
  marked "(Recommended)". In the past batches the owner picked the recommended option every time.
  The rules are theirs, though, so still ask.
- **Don't ask the owner** about the details of the look. Codex decides those (next section).
- Mark any idea that goes beyond the note as a proposal in the report, whether it's yours or
  Codex's.
- Codex names new ultimates (Radiant Aegis, Chaos Portal were named this way). Say in the report that
  the owner can change the name.

## Codex is the creative director

The owner decided this on 2026-12-09. Codex is OpenAI's coding agent, installed here as the Codex
plugin, with the `codex` command line.

- **Codex designs, Claude builds.** Codex writes each ultimate's concept. Claude builds it as
  written, uploads the pieces, tests it in Studio and reports.
- **Codex is read-only.** It never edits files.
- **No approval step.** Build Codex's concepts straight away; the owner sees them in the report.
- **No review round.** The owner chose concept only, so Codex doesn't review the test frames
  afterwards.

**What Codex decides: the look.**
- the idea of the move;
- the beats with their timings;
- which sheet parts become which pieces, and roughly how big;
- where things happen on screen, and on which layer;
- the comic word, and the name if the ultimate is new.

**What Codex doesn't decide.**
- **The rules:** numbers, and who gets hit. They come from the owner's note. Open rule questions
  still go to the owner (see "Ask only what's really open"). Codex's concept can suggest options for
  them.
- **When the owner's note and Codex disagree,** the note wins.
- **The standard below still applies.** If a concept breaks it (teammates burning, a piece too small
  to read, a hero who doesn't act the move out), send it back to Codex to fix rather than quietly
  building something else.
- **What the scene system can't do** (3D, sound, particles beyond 2D sprite pieces): build the
  closest version and say what differs in the report.

**How to brief Codex.** Use one call for the whole batch.
1. Write the brief to `build/codex-<batch>-brief.md`. Per hero, include:
   - the owner's note, word for word;
   - his class and his current ultimate and rule, from `HeroDefinitions.luau` (and the new rule, if
     the owner settled one);
   - his sheet's path;
   - the numbered parts image from `find_parts.py` (save it as `build/parts-<HeroId>.png`), with his
     `alpha` and `dilate`;
   - his current ultimate pieces from `heroes.json`.
2. Point Codex at the brief's context:
   - this file's "The standard" section;
   - two or three scene modules, so it knows the building blocks (`FighterScene.luau`,
     `KineticBurst.luau`, `ChaosPortal.luau`);
   - the list of ultimates already made, so it doesn't repeat one.
3. Ask Codex to look at each sheet and parts image itself. It can open image files by their path:
   tested on 2026-12-09, it described Red Witch's sheet correctly.
4. Ask for this answer per hero:
   - the name (if new) and the comic word;
   - a short pitch;
   - the beats: time, what happens, which pieces, where, which layer;
   - the pieces: name, part numbers, size in hero heights (or widths for long pieces);
   - what sets it apart from the other ultimates;
   - rule options, only if the note asks for a rule change.
5. Run it from the repo root, in the background. It can take a few minutes. **Always use GPT-6.2-Sol
   on high reasoning** (the owner's choice, 2026-12-09). The flags set it for this call only;
   Codex's own default (`~/.codex/config.toml`) stays as it is:

   ```
   codex exec --sandbox read-only -m gpt-6.2-sol -c model_reasoning_effort="high" -o build/codex-<batch>.md - < build/codex-<batch>-brief.md
   ```

   Check that the run's header says `model: gpt-6.2-sol` and `reasoning effort: high`.
   `/codex:rescue` reaches the same Codex through the plugin, with `--model gpt-6.2-sol --effort
   high`. The direct command is simpler here, because it writes the answer to a file.
6. Read the answer and check the part numbers it picked with `crop_parts.py`. If a number points at
   the wrong picture, use the part that matches Codex's description.
7. If a concept needs changing (it breaks the standard, or a part doesn't exist), ask in the same
   Codex session: `codex exec resume --last -m gpt-6.2-sol -c model_reasoning_effort="high" "<what to fix>"`.

## The standard

Every reworked ultimate meets all of these points:

1. **The hero acts it out.**
   - He holds his ultimate pose from the sheet and charges up at a real point on his body: a hand,
     a chest reactor, a forehead gem. `FighterScene.fromFeet` and `scene.onHero` find these points.
   - Fighters physically go to the enemies (dash, blink, leap) using `FighterScene.flyer`, `hop` and
     `strikeFeet`, then come home.
   - Ranged heroes and Supports stay in their place and send the effect out from that body point.
2. **It has a shape:** charge (about 0.3 to 0.4 s), then release, then an impact on each enemy in
   turn, then the aftermath, then a close (the portal collapses, a final flash).
   - It takes about 1.5 to 2.5 s in all.
   - `SCENE_TIMEOUT` (3 s) in BattleView lands any hit the scene hasn't.
3. **Hits land when the effect reaches each enemy.**
   - For each target index, call `hit.land()` for each hit in `FighterScene.hitsOn(scene, index)`,
     at the moment the bolt, claw or blast arrives there.
   - Call `scene.impact(focus)` exactly once, at the hardest moment. That gives the zoom, the shake
     and the comic word.
4. **It's big.**
   - Size each piece against the hero's height in `tools/sprites/heroes.json`, using
     `ultimateEffectHeights` (or `ultimateEffectWidths` for flat or long pieces like beams, bolts and
     cracks).
   - Sizes that worked:

     | Piece | Size |
     |---|---|
     | A portal filling the sky | 3.8 |
     | A sigil | 2.4 |
     | A dome over a hero | 1.15 |
     | Claw marks | 1.2 |
     | An X finisher | 1.5 |
     | Rings | 1.1 to 1.6 |
     | Bursts | 0.8 to 1.1 |
     | Sparks and sparkles | 0.28 to 0.45 |
     | Beams and bolts, by width | 1.2 to 2.5 |

   - If something reads small in the test, cut it bigger and upload it again. Red Witch's portal
     went from 3.0 to 3.8.
   - **Secret, Divine and ascended ultimates go further** (owner, 2026-12-12): a set piece at the
     battlefield's scale, as Emerald Hex is: one main piece filling the sky or spanning the enemy
     line (3.5 heights or more), the screen tinted or darkened, a wind-up, the hit and an aftermath
     over about 2.5 to 3 s. The rule is `docs/KIT_PLAN.md`'s "Big ultimates"; each Secret and Divine
     hero's look there says its big moment. BattleView's `SCENE_TIMEOUT` (3 s) lands any hit a
     scene hasn't by then, so a scene that long lands its last hits before it.
5. **Plenty is going on, and it's layered.**
   - Draw on `scene.effectLayer` (over the fighters) and `scene.groundLayer` (under them). The
     ground layer is for rings, marks, sigils, glows and sky backdrops like a portal.
   - Add the extras that sell a move: afterimages on a dash, a streak, flickering lightning, a
     screen tint (Chaos Portal's red veil), falling sparkles, a ring closing in during the charge.
   - Use several variants of a piece where the sheet has them. Panther cycles three claw marks, then
     an X on the last enemy.
6. **It fits the role.**

   | Role | How its ultimate is staged |
   |---|---|
   | Tank | Heavy ground impacts |
   | Fighter | Up close: he goes to the enemies |
   | Range | Shots or beams from a body point |
   | Support | From its place, out to the team or the enemies |

   The role sets the staging, not the effect: what the ultimate does is free, as long as it fits
   the character (owner, 2026-12-12: no class restrictions, reward variety). An owner's role fix
   ("he's a support, give team buffs") still wins for that hero.

   Effects on teammates are always friendly: light, stars, glows, halos, sparkles, domes. Never fire,
   burns, blood or anything that looks like damage.
7. **It uses the hero's own art.**
   - Pieces come from the hero's sheet, in his colors. The owner marks the ultimate's effect "2." on
     each sheet; other parts of the sheet can be used too.
   - A crisp piece drawn big on the sheet beats a small one blown up.
8. **It has a comic word.** Give each ultimate its own word in `ULTIMATE_WORDS` in BattleView, sound
   effect style: VRRRMM!, RRRIIIP!, SHINE ON!, KA-BOOOM!.
9. **It lasts as long as it should.** BattleView turns a few named pieces into effects that stay
   while the effect lasts:
   - `pieces.dome` becomes the shield dome.
   - `pieces.glyph` becomes the boost mark under each hero.
   - `pieces.stuck` or `pieces.web` becomes the art over a stunned enemy.

   Wire these where BattleView sets `shieldArt`, `boostArt` and `webArt`. A pale dome gets its own
   transparency (`shieldTransparency`, Oracle's is 0.72) so the heroes stay visible under it.

## When the rule changes

Keep the server mechanics unless the note changes what the ultimate does. When it does:

- **Keep the strength in line.**
  - If it now reaches more enemies, lower the power per hit. Panther went from 4.5x on the front
    enemies to 3.5x on every enemy. Red Witch went from 6x and a 2.5 s stun on one enemy to 3x and a
    2 s stun on all of them.
  - Support buffs match the ones already in the game. Oracle gives 1.3x damage dealt and 0.7x damage
    taken for 6 s; Shukri's boost is 1.5x.
- **Which enemies it reaches** is the ultimate's `shape` (since 2026-12-12, `BUILD_PLAN.md` 0b;
  the shapes and their fields are documented above the `Ultimate` type in `HeroDefinitions`):
  - Most shapes reach only enemies that have walked to their place: `One`, `Front`, `InPlace`,
    `Focus`, `Weakest`, `Random`, `Sweep`, `Passes`. `None` reaches no enemy (team buffs only).
  - `shape = "Screen"` also reaches enemies still walking in (`fighter.x <=
    BattleConfig.ARENA_WIDTH`). It hits them by their places in the line, or with
    `byPosition = true` (Thunder Storm, Blade Field) by where they stand right now.
  - `One` and `Focus` aim at the enemy their `pick` says: `Front` (the default), `Back`, `MostHp`
    or `LeastHp`.
  - Pick whichever matches the note.
- **What it does** is its numbers, not its kind: `power`, `hold` (with `seconds`, and `holdTo`:
  every enemy hit, only the first one, or only the others), `splash`, `hits`, `damageDealt`,
  `damageTaken`, `attackSpeed`, `decoys`, `absorb`, `heal`, `revive`, `selfHeal`, `selfBuffs`
  (dodge, crit chance, damage, damage taken or attack speed on the hero for some seconds), `energy`
  and `statuses`. The kind only picks the scene the client shows.
- **Files to change for a rule change:**
  - `src/ReplicatedStorage/Features/Heroes/HeroDefinitions.luau`: the hero's `ultimate` entry (its
    `shape`, `pick` and numbers), and for a new scene the `UltimateKind` type and the scenes list
    above it.
  - `src/ServerScriptService/Server/Battle/BattleSim.luau`: only when the note needs something no
    shape or number does yet. Add it as a new shape or field that any ultimate can use, not as a
    branch for one kind.
  - `src/ReplicatedStorage/Features/Heroes/HeroStats.luau`: the Heroes menu text comes from the
    shape and the numbers; check it reads right, and add words for any new shape or field.
  - `tools/kits/price.py` reads the shape and numbers too (`current_spec`): run it to see the new
    price.
  - `src/StarterPlayer/StarterPlayerScripts/Client/Battle/BattleView.luau`: `SCENES`,
    `ULTIMATE_WORDS`, and the shield, boost and stun art.
  - If a kind is replaced (`MindBeam` became `RadiantAegis`, `ChaosHex` became `ChaosPortal`),
    remove the old kind everywhere, and delete its scene module with a plain `rm` (not `git rm`).

## Step by step

1. **Read what's there now:** the hero's entry in `HeroDefinitions.luau` (class, ultimate, numbers,
   and its `statuses` and `hold`: keep them unless the owner says otherwise, see
   `docs/STATUS_EFFECTS_REVIEW.md`),
   his block in `tools/sprites/heroes.json`, his current scene module if he has one, and his sheet
   in `src/assets/<Tanks|Fighters|Range|Support>/<snake_name>.png`. Look at the sheet image itself.
2. **Number the sheet's parts:**

   ```
   python tools/sprites/find_parts.py src/assets/<Class>/<sheet>.png build/parts-<HeroId>.png --alpha 128 --dilate 1
   ```

   Codex's brief points at this image. Then look at the candidates up close:

   ```
   python tools/sprites/crop_parts.py <sheet> <out.png> <alpha> <dilate> <zoom> 12 15 54+55+63
   ```

   `a+b` previews parts merged into one picture. Use the hero's own `alpha` and `dilate` from
   heroes.json.
3. **Ask the owner the rule questions** from "Ask only what's really open", all in one go, so
   Codex's brief can carry the settled rules.
4. **Get Codex's concepts** for the whole batch (see "Codex is the creative director"), and check the
   part numbers it picked.
5. **Set the pieces Codex picked** in `heroes.json`: `ultimateEffects` (name to part number, or a
   list of numbers merged into one picture), plus `ultimateEffectHeights` / `ultimateEffectWidths`
   at Codex's sizes. Change a size only if the Studio test shows it reads too small or covers the
   heroes, and say so in the report.
   - Mind the units: `ultimateEffectWidths` is in hero *heights* (the piece's width as a share of
     the hero's height), while Codex may give long pieces in hero *widths*. Convert by the hero's
     width over height (about 0.77 to 0.85 for the fourth batch's Fighters). Or ask Codex for
     heights only in the brief.
   - Piece names are free. The scene reads them as `scene.pieces.<name>`.
   - Remove pieces the new scene no longer uses.
   - heroes.json has LF line endings (since 2026-12-13). Write it back with
     `json.dumps(data, indent=2, ensure_ascii=False) + "\n"`.
6. **Cut and check:** `python tools/sprites/build.py cut`, then look at the new images in
   `build/sprites/` (`<HeroId>Ult<Piece>.png`).
7. **Upload** (see `tools/sprites/README.md`):
   1. Serve `build/sprites` in the background with
      `python -m http.server 8765 --bind 127.0.0.1`, run from inside `build/sprites`.
   2. Upload all the new pieces in one Studio MCP `upload_image` call, with `imagePaths` set to
      `http://127.0.0.1:8765/<file>.png`.
   3. Save the map it returns (`{"<url>": "rbxassetid://..."}`) as `build/<batch>-uploads.json`.
   4. Run `python tools/sprites/build.py record build/<batch>-uploads.json`, then
      `python tools/sprites/build.py luau`. The luau step must report 0 warnings.
   5. Stop the server when the batch is done.
8. **Write the scene module** in `src/StarterPlayer/StarterPlayerScripts/Client/Battle/<Kind>.luau`,
   following Codex's beats and timings.
   - Start with `--!strict` and a header comment that tells the whole animation in plain words and
     lists its pieces.
   - Put named constants at the top, each with a short comment. Times are real seconds.
   - Export one `play(scene)` and build it from the `FighterScene` helpers: `holder`, `pop`,
     `throw`, `stretch`, `arc`, `rise`, `flyer`, `hop`, `grow`, `fade`, `tweenLater`, `after`, `on`,
     `fromFeet`, `strikeFeet`, `middle`, `middleFeet`, `living`, `hitsOn`.
   - Mind the tween gotcha at the top of `FighterScene.luau`: a second tween on the same property
     cancels the first, so use `tweenLater`.
   - An ultimate with no enemy hits (a buff or a heal) registers with `noHits = true` and calls
     `scene.heal()` when the effect reaches the team.
   - Good examples to copy from:

     | Module | What it shows |
     |---|---|
     | `KineticBurst` | Dash to each enemy, afterimages |
     | `KatanaCyclone` | Blinking from enemy to enemy |
     | `ChaosPortal` | A sky effect with bolts to each enemy |
     | `RadiantAegis` | A team buff with a halo and a column on each hero |
     | `GemCataclysm` | A screen-wide effect with a glitch |
     | `EmeraldHex` | A meteor out of a rune circle |
     | `AnnihilationRay` | A chest beam |
     | `DaggerVolley` | A leap and a volley |
     | `SeismicSlam` | A slam and ground spikes |
     | `ReactorBarrier` | Domes going up |

9. **Wire it up:**
   - In `BattleView`: the `SCENES` entry (`require(script.Parent.<Kind>)`), the word in
     `ULTIMATE_WORDS`, and the shield, boost and stun art.
   - For a rule change, also the server and data files listed in "When the rule changes".
10. **Lint:** run `stylua <changed .luau files>`, then `stylua --check` on them, and `selene src`.
   Both must come out clean.
11. **Test in Studio** (next section).
12. **Write it up:**
    - Add a section to `docs/PLAN.md` under "Build order", after the last ultimates section, titled
      `### <Heroes> ultimates redone (part of step 6, <date>)`. Cover the owner's list and choices,
      the rules that changed (before and after numbers), one bullet per hero on what it looks like
      (with the module file and the comic word), the pieces, the upload count and what the Studio
      test showed.
    - Update the hero's row in the roster table under "Art" if his ultimate's description changed.
    - Add the batch to the "Batches done" list at the end of this file.
13. **Report and stop.**
    - Start with a table, before and now, for any rule changes.
    - Then one short paragraph per hero on what it looks like: Codex's concept as built, and where
      the build differs from it and why.
    - Then what the Studio test showed, then anything the owner should know (leftovers, limits).
    - The PLAN.md write-up also notes that Codex directed the batch.
    - End by asking whether to commit.
    - **Don't commit, stage, push or merge** unless the owner says yes. The owner handles git.

## Testing in Studio

- **Check before you drive it.** The owner sometimes plays in the Studio playtest while you work
  (they browse heroes there to pick the next batch). Call `list_roblox_studios`. If it's already in
  Play mode and you didn't start it, ask before taking over.
- **Studio needs the latest code.** `rojo serve` (port 34872) syncs it. Make sure the change reached
  Studio, for example with `script_read`, before you test.
- **The test save:** with `PlayerDataConfig.STUDIO_TEST_SAVE = true` (the setting on disk), Studio
  playtests use a throwaway save that owns every hero and is gone when the playtest stops. The
  owner's real save isn't touched.
- **The team:** the batch's heroes need to be in the test team. Don't swap the team without asking,
  even for a test. If they aren't already in it, ask the owner once for the whole batch.
- **Driving the battle** from the Client datamodel with `execute_luau`:
  - The remotes are `ReplicatedStorage.Remotes.BattleRequest` and `BattleEvents`. Events arrive as
    `("Events", list)`.
  - `BattleRequest:FireServer("Ready")` sends back a `"Snapshot"` with every fighter's `id` and
    `defId`.
  - Turn AUTO off with `FireServer("SetAuto", false)`. AUTO fires the first charged hero in slot
    order, so a hero further back may never fire.
  - Fire a hero with `FireServer("Ultimate", <fighter id>)`.
  - Log the `Ultimate`, `Hit`, `Stun`, `Heal`, `TeamShield`, `TeamBoost`, `TeamDodge`, `TeamHaste`,
    `Miss`, `Barrier` and `Status` events to check the rule. A `Status` event turns a status
    effect's icon on or off (see "Status effects: the shared system" in `docs/PLAN.md`).
  - To give a fighter a status effect by hand, use `ServerStorage.BattleTest` from the Server
    datamodel (Studio only): `Invoke("Status", player, fighterId, effect, seconds?, strength?)`.
  - Admin mode's tools work from the Client datamodel too, on the `Admin` remote (see "Admin mode,
    for testing" in `docs/PLAN.md`): `FireServer("SetMode", true)` first, then for example
    `("Wave", 50)`, `("Boss")`, `("Energy")`, `("ClearWave")`, `("Unkillable", true)` or
    `("Status", "Burn", "Enemies")`.
  - The TEST LAB (admin mode, 2026-12-11) needs no team swap: `FireServer("Lab", "Start", { kind =
    "Hero", id = <hero id>, dummies = 5, allies = false, repeats = false })` puts that hero alone
    against dummies already standing in all five places (no wait for them to walk in), and its
    ultimate fires 1 s later; `("Lab", "Fire")` fires it again, `("Lab", "Exit")` ends it. The
    dummies never attack or fall, so it can't show a revive. See "Admin mode: the TEST LAB" in
    `docs/PLAN.md`.
  - `user_mouse_input` takes its x and y below Roblox's top bar: take 58 off the y of a screenshot
    (the `GuiService:GetGuiInset()` height) to click what the screenshot shows there.
- **Wait for the enemies.** Line ultimates only reach enemies that have walked to their place
  (`BattleConfig.ENEMY_HOME_X`: 70, 75.5, 81, 86 and 91.5, the owner's prototype's). Fired right after `WaveStart`, they hit
  just the first one.
  - To see a dash through the whole line, run a client script that tracks each `Spawn`, works out its
    place, and counts it as arrived when a `Move` without `toward` reaches that place. Fire once 3 or
    more have arrived.
  - Running it in a spawned thread lets the video start first.
- **Record:**
  1. `video_capture` start, fire, wait about 4 s, `video_capture` stop.
  2. Pull frames with ffmpeg: `fps=5,scale=640:-1` for an overview, and `fps=15` with a crop of the
     battle row for fast moves. The video is 1600×624; the battle row is roughly
     `crop=800:300:570:225`.
  3. Label and tile the frames into contact sheets with PIL (ffmpeg's drawtext crashes on this
     machine), then look at them.
  4. Put each run's frames in a new folder; the safety check blocks `rm` with a glob.
  5. The capture can come out at about 10 frames a second with drops (ninth batch), too sparse for
     a beat of 0.3 s. To check such a beat, fire from a client script, find the scene's holder
     frame in PlayerGui by its name (`FighterScene.holder`'s name, such as `"GrenadeBarrage"`),
     and list its children's names and positions a few times while it plays.
- **What to check for each hero:**
  - The charge, every beat, and the hits landing as the effect arrives.
  - The right number of enemies hit.
  - The persistent art: domes, glyphs, stun art.
  - Nothing that hides the heroes.
  - Sizes that read as huge.
- **Afterwards:** stop the playtest (back to Edit mode) and stop the upload server.

## Batches done

- **Reference standard:** the first seven Tanks (Angry Hero, Rock Hero, Shield Hero, Symbiote
  Vigilante, Claw Mutant, Insect Man, Steel Mutant).
- **2026-12-09, Tank batch:** Gauntlet Titan (`GemCataclysm`, the owner's custom "Snap"), Giant
  Buster (`ReactorBarrier`), Stone Giant (`SeismicSlam`), Trunk King (`ThornLash`). Looks only.
- **2026-12-09, five more:** Death Monger (`DaggerVolley`), Deathpool (`KatanaCyclone`), Metal Hero
  (`PulseBarrage`), Dr Demice (`EmeraldHex`), Mad Robot (`AnnihilationRay`). Looks only, from the
  owner's concepts.
- **2026-12-09, third batch:**
  - Oracle (`RadiantAegis`): the rule changed to a team buff.
  - Panther Hero (`KineticBurst`): the rule changed to every enemy in the line.
  - Red Witch (`ChaosPortal`): the rule changed to every enemy on the screen.
  - Sorcerer Hero (`TimeLoop`): looks only, a star glow instead of the flame.
- **2026-12-09, fourth batch (the first directed by Codex):** Agent Hero (`ShockChain`), Akoya
  (`SpearStorm`), Beasto (`BoundingFury`), Cold Soldier (`ArmShockwave`). No notes, so looks only.
  The brief and the answer are in `build/codex-batch4-brief.md` and `build/codex-batch4.md`.
- **2026-12-09, fifth batch (Codex):** Spider Hero (`WebBarrage`, looks only), and three Supports
  turned into team effects: Deceptive God (`Mirage`, a 40% dodge for 5 s with decoys), Invisible
  Hero (`ForceBubbles`, a 25%-HP bubble on each hero for up to 6 s), Nicholas Furios (`FieldOrders`,
  was `OrbitalStrike`: 1.5x attack speed for 6 s, energy for the others). Empathy Alien was on the
  owner's list and swapped out for Nick. Brief and answer: `build/codex-batch5-brief.md`,
  `build/codex-batch5.md`.
- **2026-12-09, sixth batch (Codex):** Shukri (`PulseOverdrive`) and Stretchy Hero (`ElasticWall`),
  Supports whose rules were already team effects, so looks only, with new persistent art (a tile
  and power meter, a brace); Arrow Hero (`ExplosiveArrow`) and Battle Machine (`FullArsenal`), Range
  heroes who had no scene. Brief and answer: `build/codex-batch6-brief.md`, `build/codex-batch6.md`.
- **2026-12-09, seventh batch (Codex):** Conqueror (`TimeRift`, with a stopped clock on each frozen
  enemy), Flame Hero (`FireTornado`), Galaxy Lord (`TwinBlasters`) and Green Imp (`PumpkinBombs`),
  Range heroes with no notes and no scene before; rules unchanged. Brief and answer:
  `build/codex-batch7-brief.md`, `build/codex-batch7.md`.
- **2026-12-09, eighth batch (Codex):** Hellene (`BladeField`), Laser Eye (`OpticBlast`), Mind
  Professor (`MindLock`, a brain over each stunned enemy) and Professor Magnet (`IronSphere`, steel
  plates pinned at each stunned enemy's boots), Range heroes with no notes and no scene before;
  rules unchanged. Hellene is also drawn 1.3 times bigger (the owner said her model was too
  small). Brief and answer: `build/codex-batch8-brief.md`, `build/codex-batch8.md`.
- **2026-12-09, ninth batch (Codex):** Red Skeleton (`CubeSurge`), Rocket Vermin
  (`GrenadeBarrage`), Storm Mutant (`ThunderSquall`) and Winged Hero (`WingStorm`), Range heroes
  with no notes and no scene before; rules unchanged. The first batch cut on the 1080-pixel grid.
  Brief and answer: `build/codex-batch9-brief.md`, `build/codex-batch9.md`.
- **2026-12-13, the owner's review of the Range heroes:** every Range hero's ultimate sorted into
  kept, tweaked and changed or new (`KIT_PLAN.md`, "The owner's review of the Range heroes"). The
  first kit batch built from it, R1 (Claude), with the rules from `KIT_PLAN.md`:
  - Red Skeleton (`CubeSurge`): tweaked, he shoots beams from his gun instead of throwing his cube,
    on his redrawn sheet.
  - Rocket Vermin (`GrenadeBarrage`): tweaked, the grenades scatter from the launch instead of one
    blast that splits.
  - Zapper (`VibroShockwave`, new): a ground shockwave from his gauntlets through the line.
  - Arrow Hero, Galaxy Lord and Cowseye (on the stand-in's `ArrowRain` knives): looks kept.
  Details and tests: `HERO_KITS.md`, "Status", R1.
- **2026-12-13, R2 (Claude),** the Epic and Legendary Range heroes from the same review:
  - Winged Hero (`WingStorm`): changed, he flies out over the enemy line and shoots down into each
    enemy as he passes, then swoops home (the wing-wake sweep is gone).
  - Metal Hero (`PulseBarrage`): changed, no jet lift; he plants his feet and every pulse of the
    beam goes into the one enemy with the most HP (the ultimate locks on).
  - Gamble (`RoyalFlush`, new): a fan of charged cards, flicked one by one at random enemies, each
    blast showing the suit the server drew. The suit icons are a small picture Claude drew
    (`gamble_suits.png`), cut through a new `build.py` option, `extraEffects`.
  - Battle Machine (`FullArsenal`) and Laser Eye (`OpticBlast`): looks kept.
  Details and tests: `HERO_KITS.md`, "Status", R2.
- **2026-12-13, R3 (Claude),** the Legendary Range heroes from the same review:
  - Ebony Mao (`DebrisStorm`, new): rubble heaves up in front of him, its debris floats in an arc
    over him, and he hurls it piece by piece at random enemies.
  - Electric (`ChainLightning`, new): a crackling charge, a bolt from his hand into the front enemy
    (stunned), then the bolt jumps along the line and back (`bounce`), a sky bolt on the last.
  - Flame Hero (`FireTornado`) and Green Imp (`PumpkinBombs`): looks kept.
  Details and tests: `HERO_KITS.md`, "Status", R3.
- **2026-12-13, R4 (Claude),** the first five Mythic Range heroes from the same review:
  - Metal Surfer (`PowerCosmic`, new; he had Barrage as a stand-in): the Power Cosmic gathers in
    his hand as an orb, then he surfs low through the whole enemy line on a comet tail, a blast
    from his palm into each enemy he passes, and banks back home.
  - Conqueror (`TimeRift`), Hellene (`BladeField`), Mad Robot (`AnnihilationRay`) and Storm
    Mutant (`ThunderSquall`): looks kept (the owner: good already).
  Details and tests: `HERO_KITS.md`, "Status", R4.
- **2026-12-13, R7 (Claude),** the two Divine Range heroes:
  - Onslay (`PsionicCataclysm`, new and Big; he had Barrage as a stand-in): the screen washes red
    and violet, a ring closes on the gem in his chest, a psionic eye opens in the sky, and three
    psionic waves almost as tall as the screen sweep the battlefield, a crushing crescent on each
    enemy they reach.
  - Dr Demice (`EmeraldHex`): look kept as it is (the owner: good already, no Big rework); it now
    reaches the whole screen.
  Details and tests: `HERO_KITS.md`, "Status", R7.
- **2026-12-13, Big set pieces (Claude),** the owner's later request for the two heroes kept as
  they were:
  - Dr Demice (`EmeraldHex`, Doom's Judgement): now Big. A green veil, the redrawn sheet's rune
    circle in the sky, the meteor falling out of it, a crown of fire and a ring of runes on the
    ground, and a pillar of green fire under every enemy on the screen.
  - Professor Magnet (`IronSphere`): now Big. A violet veil, magnetic waves across the screen,
    scrap pulled in from every edge into a giant sphere over the front enemies, which slams down
    and bursts.
  Rules and numbers unchanged. Details and tests: `PLAN.md`, "Heroes: Big set pieces for Dr Demice
  and Professor Magnet".

Every other hero still has the friend's version and is waiting for its batch. From the fourth batch
on, Codex directs the look (see "Codex is the creative director").
