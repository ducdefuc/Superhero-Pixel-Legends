# New heroes: 28 more (88 to 116)

**Status (2026-12-25): all 28 are built and tested, and merged into main: batches N1 (six heroes), N2 to N5 (four
each), N6 and N7 (three each). The owner approved all the kits and ascended names.**

The owner sent the roster and the sheets on 2026-12-24: 17 of Act 2's villains and 11 new characters. Rarities and
origins are the owner's. The owner approved the classes, kits and ascended names of N1 to N4 on 2026-12-24 and of N5 to N7
on 2026-12-25.
The rules are the usual ones: `docs/KIT_PLAN.md`, `docs/ASCENSION.md` and `docs/HERO_KITS.md`.

## Decided (owner, 2026-12-24)

1. Act 2's villains become playable heroes too.
2. **The purple stinger is Barber and the yellow one is Vasp Hero.** The story had them swapped, so the
   owner had chapter 6's elite renamed to Barber (enemy id `BarberElite`), on the same purple drawing.

**Assumed, not confirmed:** "Iron Monger" in the owner's list is Metal Monger; Mandarin and the list's separate "Wasp"
(Skill, Epic) are left out, as no sheet is theirs; Angry Woman is Legendary although her row had four stars.

## The roster

"Chat copy": a full-size PNG in `build/new_heroes/` (not in git), made from the compressed picture the chat keeps.
**These are good enough to build with (tested 2026-12-24).** Barber's sheet exists both ways, so both were cut with the
game's settings: outlines and transparency are the same, and the poses' colors differ by 4 of 255 on average (6 to 10 on
the effects), which doesn't show side by side at 6x zoom. An original, if one turns up, is still the better source.
When a hero's batch is built, its sheets move to the usual folders: `src/assets/Heroes/<class>/<rarity>/` and
`src/assets/Ascended_Heroes/`.

| Hero | Rarity | Origin | Class | Base sheet | Ascended sheet |
|---|---|---|---|---|---|
| Agent Sister | Rare | Skill | Fighter | chat copy | chat copy |
| Arrow Apprentice | Rare | Skill | Range | chat copy | chat copy |
| Barber | Rare | Science | Range | in the repo (`chapter6_elite.png`) | chat copy |
| Snow Tempest | Rare | Tech | Range | in the repo | chat copy |
| Whip Hero | Rare | Tech | Fighter | in the repo | chat copy |
| Winged Juan | Rare | Tech | Fighter | chat copy | chat copy |
| 7/11 Shield Hero | Epic | Science | Fighter | chat copy | chat copy |
| Beatle Hero | Epic | Tech | Range | in the repo | chat copy |
| Elektri | Epic | Skill | Fighter | chat copy | chat copy |
| Metal Monger | Epic | Tech | Tank | in the repo | chat copy |
| Ms. Wonder | Epic | Cosmic | Fighter | chat copy | chat copy |
| Phantom | Epic | Tech | Fighter | in the repo | chat copy |
| Red Protector | Epic | Science | Tank | chat copy | chat copy |
| Vasp Hero | Epic | Science | Support | chat copy | chat copy |
| Whirlgust | Epic | Tech | Fighter | in the repo | chat copy |
| Yellowcoat | Epic | Science | Fighter | in the repo | chat copy |
| Aldich Kian | Legendary | Science | Fighter | in the repo | chat copy |
| Angry Woman | Legendary | Science | Tank | chat copy | chat copy |
| Ezzkil Sten | Legendary | Tech | Support | in the repo | chat copy |
| Fire Force | Legendary | Tech | Range | in the repo | chat copy |
| Klav | Legendary | Science | Range | in the repo | chat copy |
| Radioactive Guy | Legendary | Science | Tank | in the repo | chat copy |
| Red Dynamo | Legendary | Tech | Tank | in the repo | chat copy |
| Titanium Guy | Legendary | Tech | Tank | in the repo | chat copy |
| Canto | Mythic | Skill | Support | in the repo | chat copy |
| Living Beam | Mythic | Science | Range | in the repo | chat copy |
| Quantum Light | Mythic | Cosmic | Support | chat copy | chat copy |
| Sentri | Divine | Science | Tank | chat copy | doesn't ascend |

### Ids

A hero and an enemy can't share an id: their cut images share a folder and overwrite each other. 17 of the 28 have
a plain id that is an enemy's today: the 16 other Act 2 villains, and Vasp Hero (not Barber). None of batch N1's six does.

- The roster's way: add `Hero` to the id, as `CondorHero` is the hero and `Condor` the enemy (`KlavHero`, `CantoHero`).
- `VaspHero` and `Barber` are free for the heroes once main's rename to `BarberElite` is in this branch.
- `WhipHero` and `BeatleHero` already end in Hero, so they need another id. `WhipHero` becomes `WhipFighter`; `BeatleHero` becomes
  `BeatleFlyer`.

## Batch N1: the kits (approved 2026-12-24, built)

The data and prices are in `tools/kits/kits_new_heroes.py` (`python tools/kits/kits.py check` checks them).

### Agent Sister: Rare Fighter, Skill; ascends as Livewire Agent

The other half of Agent Hero's family, so she mustn't fight like her: Agent Hero stuns and goes for the back with her batons. She's the one with a pistol, a sharp tongue and a vest full of pockets.

- **Ultimate: Bullets and Batons** (12.0 of 12). Empties her pistol along the line: six shots of 1x attack, front to back and again. Then she crosses her batons and the shock jumps through the line: 2x attack to every enemy in place.
  - *Look:* New: the pistol's muzzle flash and bullet streaks run down the line, then the sheet's crossed batons burst in the big cyan blast.
- **Passive: So Many Pockets** (12.4 of 12). Every 5 s she pulls a gadget from her vest, in turn: a flashbang (Blinds her target 30% for 2 s), then a shock disc (100% of her attack to it).
- **Ascended ultimate: Loose Ends** (13.8 of 14). Dashes through the line and back, her lightning batons cutting a giant X: 1.7x attack to every enemy in place each way. The charge stays in them for 6 s: each enemy that falls discharges into the others in place for 1.2x attack.
  - *Why:* The ascended sheet has no pistol: her hands and batons are pure lightning. So she fights up close, and leaves a charge in everyone she touches.
  - *Look:* Two teal dashes cross into the sheet's giant lightning X; sparks crawl over the charged enemies, and each one that falls bursts into the branching bolts.
- **Ascended passive: + One More Pocket** (15.6 of 15). Each gadget comes with a stim shot: she heals 2.5% of her max HP.

### Arrow Apprentice: Rare Range, Skill; ascends as Violet Bowmaster

Arrow Hero's student: the same trick arrows, but she never labelled hers. His 5th shot always explodes; hers is a surprise. Her sheet draws the three kinds: shock, bomb and triple.

- **Ultimate: Meet in the Middle** (12.0 of 12). A shock arrow hits the enemy at the back (3x attack, stunned for 1.5 s) and a bomb arrow the one in front (3x). Lightning and fire meet in between: 1x attack to every enemy in place.
  - *Look:* New: the blue arrow and the orange one fly together and split; the two bursts run towards each other and end in the sheet's mixed fire-and-lightning blast.
- **Passive: Unlabelled Arrows** (12.1 of 12). Every 5th shot is a trick arrow, and she never knows which: shock (its target is stunned for 0.6 s), bomb (50% of her attack to every other enemy in place) or triple (two more arrows of 50% at it).
- **Ascended ultimate: Rain Check** (13.8 of 14). Fires eight arrows into the sky, which come down on random enemies for 1x attack each. They stay in the ground, and 2 s later they all go off: 2.2x attack to every enemy in place.
  - *Why:* The ascended sheet has no trick arrows left: energy arrows rain from the sky, and then burst up out of the ground. So her arrows count twice.
  - *Look:* Purple arrows rain down in the sheet's falling volleys and stand in the ground, humming; then the fan of five bursts up in the wide purple eruption.
- **Ascended passive: + Show-Off** (15.5 of 15). Each trick arrow gives her 2 energy.

### Red Protector: Epic Tank, Science; ascends as Scarlet Bulwark

Shield Hero's old rival, and a father before he's a soldier. Shield Hero charges and leads; he stands in the way.

- **Ultimate: Not on My Watch** (13.7 of 14). Leaps and slams his shield into the ground: 2.5x attack to the front enemies, and he Taunts for 3 s. The shield stays planted in front of the team and blocks the next 4 enemy hits on any hero.
  - *Look:* New: he drops shield first into the sheet's gold and dust burst, the ground cracks, and the shield stands there; each block rings and flashes, and the 4th sends it back to his arm.
- **Passive: Father Figure** (15.0 of 15). He takes 20% of the damage the other heroes would take.
- **Ascended ultimate: Red Comet** (15.9 of 16.5). Hurls his burning shield into the sky and Taunts for 3 s. It comes down on the enemy with the most HP for 6x attack and bounces through every other enemy in place for 2.5x; they all Burn (10% of attack a second, 5 s). It lands back on his arm, still glowing: a Shield of 12% of his max HP.
  - *Why:* The ascended sheet sets the shield on fire: it falls out of the sky, craters the ground and bounces on. He throws it away and holds the enemies with his bare hands.
  - *Look:* The bare-handed pose from his sheet; the shield falls with its trail of fire into the biggest crater, then skips from enemy to enemy, each crater smaller, and back to him.
- **Ascended passive: + War Story** (18.6 of 18). At the start of each wave he starts telling one of his war stories: he Taunts for 3 s.

### Elektri: Epic Fighter, Skill; ascends as Lotus Executioner

An assassin: she strikes whoever is looking the other way, and nobody is left to tell.

- **Ultimate: No Witnesses** (14.6 of 14). Throws her sai through the line: 1.5x attack to every enemy in place. Then she strikes the enemy with the least HP for 5.5x; if it falls she strikes the next one, up to 4 in all. The one that survives keeps her sai in it and Withers (15% of attack a second, 5 s).
  - *Look:* New: the sai fly out in red arcs; she flickers from enemy to enemy, a red crescent on each, faster every time.
- **Passive: Unseen Blade** (15.3 of 15). She deals 18% more damage to enemies that are attacking another hero.
- **Ascended ultimate: Blade Lotus** (16.4 of 16.5). Six sai bloom around the enemies and stab in: 1.1x attack each, at random enemies. Then she cuts a giant X and rips them out: 1.2x attack to every enemy in place, plus 1.1x for each sai in it, and they Wither (8% of attack a second, 4 s).
  - *Why:* The ascended sheet multiplies her sai: two, three, then four in a ring, opening like a flower. The base move hunts one enemy at a time; this one closes on them all.
  - *Look:* The sheet's rings of sai open over the line like petals and close one by one; the huge red X lands and all six fly back to her.
- **Ascended passive: + Black Mist** (18.8 of 18). When an enemy falls to her, she vanishes for 1 s: no enemy can attack her.

### Angry Woman: Legendary Tank, Science; ascends as Gamma Justicar

Angry Hero gets stronger the angrier he is. She's a lawyer who keeps her temper: her power is control, and she answers what the enemies do. Her double-fist slam is the gavel.

- **Ultimate: Order in the Court** (16.8 of 16.5). Slams both fists down like a gavel, twice: 2x attack to every enemy in place each time. Silence in the court: they're Sealed for 4 s (no specials), and she Taunts for 3 s.
  - *Look:* New: two ground slams, the second with the sheet's big rock burst and cracks; the green ring rolls out and a seal mark closes over each enemy.
- **Passive: Objection!** (18.5 of 18). When an enemy uses its special, she objects: 120% of her attack, and it's Weakened 15% for 3 s. While she's above 50% HP she keeps her cool: she takes 5% less damage.
- **Ascended ultimate: Fourth Wall** (18.1 of 18.5). Winks at you and jumps right out of the picture: no enemy can touch her for 1 s. She crashes back through it onto the enemy line: 3x attack to every enemy in place, stunned for 0.5 s. Then the ground erupts for 1.5x, and she Taunts for 4 s.
  - *Why:* She's the one hero who knows she's in a game. She leaves the picture and comes back down into it; the ascended sheet has the eruption for it.
  - *Look:* She jumps past the top edge; a crack snaps across the picture where she left; she lands in the sheet's tall green eruption, rocks flying, and the rings roll out.
- **Ascended passive: + Billable Hours** (21.2 of 21). Each objection gives her 3 energy.

### Quantum Light: Mythic Support, Cosmic; ascends as Quantum Aurora

She can turn into any kind of light. The other Mythic Supports save the team (Jean Gravy, Sorcerer Hero); she makes one hero shine and the whole team fast.

- **Ultimate: Speed of Light** (21.5 of 21). Turns into pure light and crosses the battlefield: 1.2x attack to every enemy on the screen, Blinded 20% for 4 s. On the way back she passes through the team: every hero heals 10% of its max HP and attacks 25% faster (Haste) for 5 s.
  - *Look:* New: she bursts into the sheet's star, a beam of its long segments crosses the screen and turns; each hero flashes cyan as it goes through.
- **Passive: Entangled Light** (29.2 of 30). A thread of light links her to the hero with the most attack: while she stands, it deals 18% more damage, and when it uses its ultimate every hero heals 5% of its max HP. If it falls, the thread moves to the next one.
- **Ascended ultimate: Full Spectrum** (24.1 of 24.5). She becomes a star over the battlefield and her light splits, a color for each class, for 5 s: Tanks take 30% less damage, Fighters deal 30% more, Range heroes attack 30% faster, and Supports get 15 energy at once. Then the star bursts: 2.4x attack to every enemy on the screen, Blinded 20% for 4 s.
  - *Why:* The ascended sheet splits her light: cyan and violet beams spreading and meeting. So every class gets the light it needs, which no other hero's ultimate does.
  - *Look:* Big: the screen goes dark and she rises as the sheet's huge star; four colored beams fan out to the heroes, then the violet and cyan lances meet on the enemy line and the whole screen flashes white.
- **Ascended passive: + Superposition** (34.3 of 35). Once a wave, when the linked hero would fall, it turns to light instead: it's left at 1 HP and can't drop below it (Undying) for 1.5 s.

### What the engine needs for N1

All built 2026-12-24 in `Passives.luau`, `HeroDefinitions.luau`, `PassiveRunner.luau` and `BattleSim.luau`; any later
hero can use them.

| Part | Hero |
|---|---|
| A timer whose effects take turns | Agent Sister |
| One of several effects at random on an attack | Arrow Apprentice |
| A hit on both ends of the line, then one on everyone | Arrow Apprentice |
| A share of the other heroes' damage goes to him (his own defense counts, no loops with Reflect) | Red Protector |
| A planted shield that blocks the next N hits on any hero | Red Protector |
| A condition: the target is attacking another hero | Elektri |
| A strike that repeats while it kills | Elektri |
| A burst that counts the hits each enemy took | Elektri |
| Out of the fight for a moment, on herself (Wung's sanctuary does it for another hero) | Angry Woman |
| A link to the hero with the most attack: an aura, its ultimate and its fall | Quantum Light |
| A team buff that differs by class | Quantum Light |

### How N1 was tested (2026-12-24)

- `tools/kits/verify_new_heroes.luau`: 24 checks, one or more per ultimate and passive, 0 failed.
- All 12 ultimates watched in the TEST LAB against 5 dummies, some against 3. Four real fights (waves 5 to 11, base and
  ascended teams) and several duels, with a planted shield blocking part or all of an ultimate. All six ascension scenes.
- The kit lab and a level 100 comparison put them within their peers' range. Red Protector reads low in the lab because
  the dummies never attack, so his passive and shield do nothing there.
- **Not tested** (raids, World Boss and Origin Boss were tested later, with all 28 together, below): all 12 ultimates against a single enemy, and two
  real players.

**Each new hero also needs**, besides its kit and scenes: its eye centers in `AscendScene.eyes`, its sounds in
`HeroAudioMap`, and, for a Mythic, its banner in `SummonScenery.shots`. Without them nothing errors; the eye glow or the
scenery is just missing.

### Guesses in the prices

These stay guesses: the kit lab compares whole heroes, not one line of a kit.


- **Father Figure** has no price in the model: 20% is a guess at 15 points.
- **No Witnesses:** how often a strike kills (0.75 more strikes a use).
- **Unseen Blade:** 85% uptime, with a Tank in front. Fighting alone it does nothing.
- **Entangled Light:** 18% on the strongest hero is worth more than on an average one.
- **Objection!:** 1.3 enemy specials a round.

## Batch N2: the kits (approved 2026-12-24, built)

The data and prices are in `tools/kits/kits_new_heroes_n2.py` (run it to check
them; with `doc` it prints this section).

### Barber (`Barber`): Rare Range, Science; ascends as Razor Hornet

Small, quick and always taking a little more off. Stinger poisons one big enemy; she trims all of them down.

- **Ultimate: Buzz Cut** (11.6 of 12). Ten stings of 1x attack at random enemies. Each enemy stung three times or more is cut open: Armor break 15% for 4 s.
  - *Look:* She shrinks to a dot of light and the sheet's stings zip in from every side, in twos, threes and fives.
- **Passive: A Little Off the Top** (11.7 of 12). Each shot takes a bit off its target's attack: 2% weaker, up to 16%, until the wave ends.
- **Ascended ultimate: Close Shave** (13.7 of 14). Shrinks away, so no enemy can attack her for 1 s. Five stings close in on the enemy with the most HP from every side for 1.4x attack each, and burst: 2x attack to every enemy in place.
  - *Why:* The ascended sheet's stings close in on one point from all sides, and burst twice.
  - *Look:* Everything goes quiet, she's gone; the ring of stings hangs around the enemy, snaps shut, and the double star bursts.
- **Ascended passive: + Next, Please!** (15.3 of 15). When an enemy falls to her, her next shot comes with two more stings of 50%.

### Snow Tempest (`SnowTempestHero`): Rare Range, Tech; ascends as Polar Vortex

The cold builds up: slowly at first, then all at once. No Rare freezes with its normal attacks.

- **Ultimate: Cold Front** (12.0 of 12). A wedge of ice drives through the line and grows as it goes: 1.5x attack to the first enemy, 2.25x to the second, 3x to the ones behind. Every enemy hit is Slowed 20% for 4 s.
  - *Look:* The sheet draws it: a splinter of ice that's a bigger wedge at each enemy, until it stands up as a wall of spikes.
- **Passive: Frostbite** (11.4 of 12). Each shot chills its target. The 6th chill freezes it for 0.6 s and starts over (a boss takes 100% of his attack instead).
- **Ascended ultimate: Snowed In** (13.8 of 14). An ice tornado wanders through the line for 3 s: 0.5x attack to every enemy in place, six times. Then the ice closes in around them: they Freeze for 0.8 s.
  - *Why:* The ascended sheet has a tornado, a ring of ice and a forest of crystals; the base move is one straight wedge.
  - *Look:* The tornado grows as it wanders and leaves frost behind it; then the ring closes and the crystals shoot up.
- **Ascended passive: + Hairline Cracks** (14.7 of 15). When an enemy he froze thaws, it cracks for 35% of his attack.

### Whip Hero (`WhipFighter`): Rare Fighter, Tech; ascends as Arc Lasher

Two whips and a stolen reactor. He doesn't hit the line: he wires it together.

- **Ultimate: Jumper Cables** (11.8 of 12). A whip round each of the two front enemies: 2x attack to both. For 4 s they're wired together: 30% of the damage one takes hits the other too. If there's only one enemy, it takes both whips.
  - *Look:* Both whips fly out and coil round two enemies; blue current runs between them, and jumps across at every hit.
- **Passive: Left, Right** (11.9 of 12). His whips take turns: the left one hits 35% harder, the right one pulls its target back, so its special comes 0.3 s later.
- **Ascended ultimate: Full Circuit** (14.1 of 14). Whirls both whips in a spiral over the line: 0.7x attack to every enemy in place, four times. Then he drives them into the ground and the current runs along it: 1.3x attack, stunned for 0.3 s.
  - *Why:* On the ascended sheet the steel is gone and the whips are pure current: they whirl in a spiral and strike the ground.
  - *Look:* The sheet's blue spiral spins up around him, wider and faster; both whips come down and sparks race over the floor.
- **Ascended passive: + Residual Charge** (15.3 of 15). After his ultimate, his next 3 attacks lash twice: the second time for 25%.

### Winged Juan (`WingedJuan`): Rare Fighter, Tech; ascends as Jade Falconer

Winged Hero's student, and the wings are still new to him. Condor hunts the weakest and Winged Hero brings the storm; Juan gets better every time he tries.

- **Ultimate: Third Time's the Charm** (12.1 of 12). Flies through the line three times until he gets it right: 0.6x attack to every enemy in place, then 1.2x, then 2x. No enemy can attack him for 1 s.
  - *Look:* The first pass wobbles, the second is straight, the third is the sheet's huge blue comet and ends in the ground burst.
- **Passive: Fast Learner** (11.2 of 12). Each wave he deals 2% more damage than the last, up to 14%, until the battle ends.
- **Ascended ultimate: Wingmen** (13.8 of 14). Three metal birds each pick an enemy and dive at it for 5 s: 0.5x attack a second each. Then they form up behind him and they all fly through the line: 2.1x attack to every enemy in place.
  - *Why:* The ascended sheet gives him a flock of metal birds. He isn't learning to fly any more: he leads.
  - *Look:* The birds circle and dive on their own; he whistles, they fall in behind him, and the flock crosses in one turquoise comet.
- **Ascended passive: + Air Support** (14.8 of 15). Once a wave, when a hero drops below 30% HP, a bird brings it a Shield of 8% of its max HP.

### What the engine needs for N2

All built 2026-12-24, in the same files as N1's.

| Part | Hero |
|---|---|
| An effect on enemies hit a number of times by one ultimate | Barber |
| A debuff that builds up on one target with each attack | Barber, Snow Tempest |
| Damage that differs by place in the line | Snow Tempest |
| Two enemies linked, so each takes part of the other's damage (no loops) | Whip Hero |
| An attack that delays its target's special | Whip Hero |
| Damage that grows from pass to pass | Winged Juan |
| Helpers that attack on their own for a few seconds | Winged Juan |
| A passive that fires when an enemy the hero froze thaws | Snow Tempest |
| A charge that lasts several attacks | Whip Hero |

A charge (`Charge`) that only does something to the target now waits for the next attack when its own attack already killed
the target. This also holds for the older heroes and gear that have one (Spider-Sense, Shock Baton, Jobmaster's Sword).

### How N2 was tested (2026-12-24)

- `tools/kits/verify_new_heroes.luau`: 47 checks for N1 and N2, 0 failed. The older kit, raid and World Boss checks that run
  on the server still pass; `verify_rarity` has the same 6 old misses (StormMutant against GreenImp and LaserEye).
- All 8 ultimates watched against 5 enemies, 7 of them against one (not Snowed In), and in duels with all 8 on both sides.
  Waves that end during Snowed In and Wingmen, a wave won by the Wingmen's last flight, the REVIVE offer with the birds out,
  and all four ascension scenes.
- **Not tested:** two real players, and touch. Raids, World Boss and Origin Boss were tested later, with all 28 together (below).

**Guesses:** Jumper Cables counts the whole team's damage on a wired enemy; Fast Learner assumes a battle of 5 or more
waves; Barber and Snow Tempest build up less when the team kills fast.

## Batch N3: the kits (approved 2026-12-24)

The data and prices are in `tools/kits/kits_new_heroes_n3.py` (run it to check them; with `doc` it prints this
section); `kits.py` imports it.

**Changed after the yes,** because the first tests showed ultimates coming to nothing (a wave that ended first took away
19 of 53 Go Bigs and 30 of 57 High Five finishes). No number changed:

- Go Big's fist and High Five's last fist land on the next wave if theirs ends first.
- Yellowcoat charges energy while he's inside an enemy, as if he attacked.
- If the enemy he's in falls first, the 4x hit goes at the enemy with the most HP; it used to be lost.
- A payout with no enemy left to hit is added to the next one.

### 7/11 Shield Hero (`SevenElevenShield`): Epic Fighter, Science; ascends as Nightshift Patriot

Shield Hero from the corner store: same shield, half the price, open all night. Shield Hero charges and leads, Red Protector stands in the way; this one throws cheap shields until they break.

- **Ultimate: Buy One, Get One** (13.8 of 14). Throws his shield at the enemy with the most HP: 3x attack, and the cheap thing shatters, 1.3x attack to every enemy in place. Luckily it was two for one: he does it all again.
  - *Look:* The shield hits, cracks and bursts into the sheet's star of metal shards. He looks at his empty arm; a spare drops in from above, still with its scraps flying, and off it goes.
- **Passive: Open 24/7** (15.2 of 15). Every 7th attack he hands the hero with the least HP a snack: it heals 7% of its max HP. Every 11th attack is a heavy one: 160% more damage.
- **Ascended ultimate: Price Match** (15.8 of 16.5). Whoever hits harder, he matches it: this ultimate uses the highest attack in the team (up to 30% more than his own). Two throws through the line, 1.3x attack to every enemy in place each, then he slams the shield into the ground: 1.6x.
  - *Why:* The ascended shield doesn't break any more: it throws red crescents, one, two, three at a time. The copy is finally as good as the real thing.
  - *Look:* One crescent flies out with the first throw, three with the second; he braces, and the slam runs along the floor as the sheet's long red eruption.
- **Ascended passive: + Loyalty Card** (18.3 of 18). Every enemy that falls to him is a stamp. The 7th stamp gives him 40 energy.

### Ms. Wonder (`MsWonder`): Epic Fighter, Cosmic; ascends as Amethyst Idol

She's every hero's biggest fan, and now she's on the team. Everything she does gets bigger because of the others.

- **Ultimate: Go Big** (14.1 of 14). Raises a fist of light over the enemies. For 3 s every hit the team lands makes it bigger, then it comes down: 2.6x attack to every enemy in place, plus 0.2x for each hit (up to 3x more). If the wave ends first, it falls on the next one.
  - *Look:* She throws both arms up and shouts; the sheet's tiny fist appears in the sky and grows with every hit, one size at a time, until it drops and the crystals burst out of the ground.
- **Passive: Fangirl** (14.7 of 15). When another hero lands a critical hit, she cheers and her next attack is a giant fist: 160% more damage (at most once every 4 s).
- **Ascended ultimate: High Five** (16.0 of 16.5). Her bangle opens a ring beside every hero. For 5 s each attack a hero lands comes with a fist of light: 0.4x her attack to the same enemy. Then all the fists join into one: 3x attack to every enemy in place (of the next wave, if this one ends first).
  - *Why:* The ascended sheet has a bangle that opens like a ring and fists flying in twos and threes. She used to watch the others fight; now every one of them fights with her fists.
  - *Look:* A spiked violet ring spins open at each hero's shoulder; fists with cyan trails fly beside every attack; then they gather into the huge fist and the crystal ridge tears through the line.
- **Ascended passive: + You're Amazing!** (17.3 of 18). The hero she cheers for (Fangirl) gets 2 energy.

### Vasp Hero (`VaspHero`): Epic Support, Science; ascends as Gossamer Queen

A fashion designer who can change anyone's size. The other Epic Supports heal, blind or arm the team; she takes one fighter in and lets another out.

- **Ultimate: Swat Team** (13.6 of 14). Shrinks and buzzes around the enemies' heads for 3 s. They swat at her instead of fighting: 60% of the attacks of every enemy in place miss (Blind), and each miss gets stung for 0.5x attack.
  - *Look:* She stays on screen, tiny, drawing loops round their heads with the sheet's blue wing streaks; every swing that misses gets a gold sting back. She pops up to full size at the end.
- **Passive: Alterations** (19.8 of 18.75). Every 8 s she takes the enemy with the most HP in a size (it deals 25% less damage for 3 s) and lets the hero with the most attack out a size (it deals 25% more for 3 s).
- **Ascended ultimate: Growing Pains** (16.4 of 16.5). Blue stings shrink every enemy in place for 4 s: they deal 25% less damage. Gold ones let the team out a size: every hero deals 15% more. Then the enemies snap back to full size too fast: 2x attack to each.
  - *Why:* Every dart on the ascended sheet is half blue, half gold: one half shrinks, the other grows. She used to shrink herself; now she does it to everyone.
  - *Look:* The whole battlefield changes scale: the enemies run around at half size, the heroes stand a head taller; then the big blue and gold star bursts on each enemy as it pops back.
- **Ascended passive: + Perfect Fit** (23.2 of 22.5). The hero she lets out also heals 4% of its max HP.

### Yellowcoat (`YellowcoatHero`): Epic Fighter, Science; ascends as Hive Baron

A businessman in a stolen suit: every enemy is an investment. Barber and Vasp Hero shrink to get around an enemy; he shrinks to get inside it.

- **Ultimate: Inside Job** (13.8 of 14). Shrinks and slips inside the enemy with the most HP for 2 s, where no enemy can attack him: four stings of 1.5x attack from within. Then he grows back and bursts out: 4x attack to it, and 1.2x to every other enemy in place. If it falls while he's inside, he's out at once: the stings that were left and the 4x go at the enemy with the most HP.
  - *Look:* He's gone; the enemy glows from inside, twitches, and a gold beam shoots out of it for each sting, a new side every time. Then the sheet's big star, and he's standing there at full size.
- **Passive: Return on Investment** (15.5 of 15). When an enemy falls, 16% of all the damage he dealt to it is paid out: it hits the enemy with the most HP. If no enemy is left, it's added to the next one.
- **Ascended ultimate: Liquidation** (16.2 of 16.5). Seven stings along the line, 1.2x attack each. Then a hexagon locks on every enemy in place and cashes out: each takes 30% of all the damage he has dealt to it so far (up to 5x attack).
  - *Why:* The ascended sheet turns his stings into a hexagon that locks and bursts. He doesn't wait for an enemy to fall any more: he closes every account at once.
  - *Look:* All his stingers fire in turn, one, two, three, four darts at a time; a gold hexagon snaps round each enemy, and the more he has put into it, the bigger it blows.
- **Ascended passive: + Golden Parachute** (18.8 of 18). Once a battle, when he would fall, he bails out instead: he's left at 20% HP and no enemy can attack him for 2 s.

### What the engine needs for N3

All built 2026-12-24, in the same files as N1's.

| Part | Hero |
|---|---|
| A whole throw that repeats and picks its target again | 7/11 Shield Hero |
| An ultimate that goes by the highest attack in the team, up to a limit | 7/11 Shield Hero |
| Every Nth enemy that falls to him | 7/11 Shield Hero |
| A hit that grows with each hit the team lands before it falls | Ms. Wonder |
| A passive that fires on another hero's crit, and pays that hero | Ms. Wonder |
| An extra hit with each attack of the whole team, for a few seconds | Ms. Wonder |
| A Blind whose misses hurt the enemy that missed | Vasp Hero |
| An effect on the hero with the most attack, herself included | Vasp Hero |
| Fighters drawn smaller or bigger for a few seconds (only the giant form does it now) | Vasp Hero |
| Out of the fight inside an enemy, and out early if it falls | Yellowcoat |
| How much damage a hero has dealt to each enemy: paid out when it falls, or by the ultimate | Yellowcoat |
| A late hit that waits for the next wave (`delayedBlast.carries`): 1.5 s in, once all of it is in place | Ms. Wonder |

Chapter 6's elite is `BarberElite` (8561ace), so `VaspHero` is free for the hero.

### How N3 was tested (2026-12-24)

- `tools/kits/verify_new_heroes.luau`: 75 checks for N1 to N3, 0 failed. The older kit, raid and World Boss checks that run on
  the server still pass; `verify_rarity` has the same 6 old misses (StormMutant against GreenImp and LaserEye).
- All 8 ultimates watched against 5 enemies and run against 3 and against 1, in real waves (also cut short in the middle of
  a scene, on a boss wave and into a full wipe), and in duels with all 8 on both sides. High Five was watched landing on
  the next wave. A duel that ends with Yellowcoat inside or a fist in the air leaves nothing behind. All four ascension scenes.
- **Level 100 with three set teammates** (36 wave seeds, 6 boss seeds; the first two numbers are a new hero, the last two one at
  ascended and +5; waves reached, then seconds to beat a boss):

| Hero | New: wave | New: boss | Maxed: wave | Maxed: boss |
|---|---|---|---|---|
| 7/11 Shield Hero | 91.5 | 99.9 | 93.6 | 96.5 |
| Ms. Wonder | 89.9 | 102.1 | 92.2 | 86.0 |
| Yellowcoat | 89.0 | 100.8 | 91.5 | 85.1 |
| Other Epic Fighters | 89.5 to 91.6 | 87.5 to 109.4 | 92.4 to 94.0 | 74.8 to 91.3 |
| Vasp Hero | 90.6 | 129.0 | 91.8 | 114.8 |
| Other Epic Supports | 90.4 to 93.4 | 122.0 to 133.1 | 93.1 to 93.9 | 113.9 to 126.0 |

  Maxed, Yellowcoat and Vasp Hero end about a wave under the lowest of their class, and Ms. Wonder just under it. Stronger
  versions of single numbers (Growing Pains at 2.5x, Liquidation's stings at 1.5x) moved that by less than half a wave.
- **Not tested:** two real players, and touch. Raids, World Boss and Origin Boss were tested later, with all 28 together (below).

### Guesses in N3's prices

- **Fangirl:** 1.9 cheers a round. Crit gear on the others makes it better, and the 4 s limit keeps it in check.
- **Price Match:** 25% more attack on average. Alone, or as the strongest in the team, he gets nothing from it.
- **Go Big and High Five** count one hero of each class; fast teams get more out of them.
- **Return on Investment:** 80% of his damage is on enemies that fall. In a fight against a single boss it does nothing, while
  Liquidation reaches its limit there.

## Batch N4: the kits (approved 2026-12-24)

The data and prices are in `tools/kits/kits_new_heroes_n4.py` (run it to check them; with `doc` it prints this
section); `kits.py` imports it. No number changed after the yes.

**Settled while building:**

- Metal Monger uses the existing "Blaster" build: he shoots from range 30 and has 10% less HP than a standard tank.
- If the enemy with the most HP falls before Count-In's last four bolts are in, the rest go at the next one.
- Double Exposure's last run lands on the next wave if its own ends first, like Everybody Solos' finale.
- Beatle Hero's own solo counts as one of her shots, so it can be a downbeat.
- The enemy Metal Monger holds is only drawn in front of him: the battle keeps it in its place, stunned.

### Beatle Hero (`BeatleFlyer`): Epic Range, Tech; ascends as Scarab Virtuoso

The spelling is the idea: she fights to a beat, and the team plays along. Shield Hero gives orders and Ms. Wonder cheers; she keeps time.

- **Ultimate: Count-In** (14.0 of 14). One, two, three, four: four volleys on the beat, 1.4x attack a bolt. One bolt at the front enemy, one at each of the first two, one at each of the first three, then four at once at the enemy with the most HP.
  - *Look:* The sheet's volleys in order: the single bolt, the pair, the three, the four. Her wings snap open wider on each beat, and the last four run together into the sheet's big pink cluster.
- **Passive: Backbeat** (14.5 of 15). Every 4th shot is the downbeat: every other hero's next attack deals 40% more.
- **Ascended ultimate: Everybody Solos** (16.5 of 16.5). Each hero in the team takes a solo, one after another: an extra attack at once, for 150% of its damage. Then the finale: 3.5x attack to every enemy in place (of the next wave, if this one ends first).
  - *Why:* On the ascended sheet she's in the air and her burst opens into four petals: one for each hero in the team. She isn't the soloist any more, she leads the band.
  - *Look:* A pink light falls on each hero in turn as it strikes, with winged bolts flying beside the blow. Then she shoots up, and the four-petal flower opens over the line, one petal for each solo.
- **Ascended passive: + Upbeat** (18.4 of 18). Her first shot each wave is a downbeat too.

### Metal Monger (`MetalMongerHero`): Epic Tank, Tech; ascends as Plasma Warlord

He deals in weapons and is wearing the whole catalogue. Giant Buster and Shield Hero cover the team; he's a gun emplacement that has to reload.

- **Ultimate: Three Duds** (14.1 of 14). Fires six missiles at the line and Taunts for 3 s. Three of them work: 2.4x attack to every enemy in place. The other three stay stuck in the ground until any hero uses its next ultimate, and then they go off after all: 1.9x attack to every enemy in place.
  - *Look:* Both shoulder racks open and six missiles arc over. Three blow up in the sheet's big smoke and fire; three land nose down, fizzing, and he looks at them. At the next ultimate they light up red and blow.
- **Passive: Reload** (15.9 of 15). He fires 8 shots 40% faster. Then he reloads for 3 s behind his armor: no shots, but he takes 35% less damage.
- **Ascended ultimate: Borrowed Armor** (16.4 of 16.5). His rocket fist grabs the enemy with the most HP and holds it up in front of him for 2 s: it can't act, he Taunts, and every hit meant for him lands on it. Then he fires the plasma arm at point-blank range: 3.6x attack to it, 1.1x to every other enemy in place. A boss is too heavy to lift: he takes 40% less damage for those 2 s instead.
  - *Why:* The ascended sheet swaps the minigun for a rocket fist and a plasma arm. The fist can grab, so he takes his armor from the other side.
  - *Look:* The fist rockets out, clamps on and drags the enemy back; it jerks with every hit it takes for him. The plasma cells light up one by one, and the sheet's chevron beam blasts it back into the line.
- **Ascended passive: + Spare Hand** (19.1 of 18). Each time he reloads, his rocket fist flies at the enemy with the most HP: 60% of his attack.

### Phantom (`PhantomHero`): Epic Fighter, Tech; ascends as Riftwalker

He's never quite in the same moment as everyone else. Invisible Warrior and Insect Man make a hit miss; his hits land, only later, and that gives him time to do something about it.

- **Ultimate: Double Exposure** (14.1 of 14). For 5 s he's here twice: a second Phantom steps out behind the line and, with each of his attacks, strikes the enemy at the back for the same damage. No enemy can target it. Then the two run at each other through the line: 2.9x attack to every enemy in place.
  - *Look:* The sheet's cracks open in the air on both sides of the line. The second one flickers, half see-through. They cross in the middle in the big blue arrow of shards, and only one is left.
- **Passive: It Hasn't Hit Me Yet** (14.0 of 15). The damage he takes reaches him 4 s late. When an enemy falls to him, everything still on its way is gone.
- **Ascended ultimate: Wrong Door** (16.6 of 16.5). A rift tears open under the line: 1.9x attack to every enemy in place. For 4 s a small one waits in front of each of them: its next attack goes in and never lands, and Phantom's fist comes out behind it for 1.5x.
  - *Why:* The ascended sheet has round rifts, and a fist coming out of one. He used to slip through the world himself; now he decides where other people's punches come out.
  - *Look:* The jagged rift rips open and shuts. A thin teal slit hangs before each enemy; its shot or fist vanishes into it, a ring opens at its back, and the sheet's fist comes out.
- **Ascended passive: + Return to Sender** (17.6 of 18). When damage on its way to him is gone, it comes out of a rift at the enemy with the most HP: 100% of his attack.

### Whirlgust (`WhirlgustHero`): Epic Fighter, Tech; ascends as Cyclone Ripper

Saws and wind. Winged Hero slows a line and Flame Hero burns it; his storm uses the enemies themselves, and the more there are, the worse it gets.

- **Ultimate: Spin Cycle** (13.8 of 14). Spins up into a tornado and sweeps every enemy in place off its feet for 0.5 s (on a boss, its special is pushed back). They crash into each other: each takes 1.8x attack, and 0.9x more for every other enemy in the storm (up to 2.7x more).
  - *Look:* He becomes the sheet's tornado and runs down the line. The enemies go round inside it with his two saws, bump into each other with a spark each time, and drop back into their places.
- **Passive: Left Running** (14.4 of 15). One of his saws stays stuck in the enemy with the most HP and keeps cutting: 28% of his attack a second. When that enemy falls, it flies to the next one.
- **Ascended ultimate: Landfall** (16.8 of 16.5). Two storms make landfall, and every enemy still walking in is dragged into place at once. Both saw through the line for 2 s: 0.6x attack to every enemy in place, four times. Then they meet, and everyone crashes together: 1.3x attack, and 0.6x more for every other enemy in the storm (up to 1.8x more).
  - *Why:* The ascended sheet has two tornadoes side by side, and they grow. One storm picks up what's there; two of them drag in the rest.
  - *Look:* One tornado rises at each end; enemies come tumbling in from the edge of the screen. The storms close in with saw teeth round their rims, and merge into the sheet's giant one with the green ring.
- **Ascended passive: + Carried Away** (17.6 of 18). When an enemy falls to him, the damage it had no HP left for blows on to the next one.

### What the engine needs for N4

All built 2026-12-24, in the same files as N1's.

| Part | Hero |
|---|---|
| Every Nth attack makes each other hero's next attack stronger | Beatle Hero |
| An extra attack by every hero in turn, which counts as its own (passives and effects included) | Beatle Hero |
| A blast that waits, also into the next wave, until any hero uses its ultimate | Metal Monger |
| A number of faster attacks, then a pause with Guard | Metal Monger |
| Holding an enemy that takes the hits meant for the hero, with another rule for bosses | Metal Monger |
| A copy of the hero that repeats his attacks on the enemy at the back | Phantom |
| Damage that arrives late, and can be cancelled on its way | Phantom |
| An enemy's next attack stopped and answered, once for each enemy | Phantom |
| Damage that grows with the number of enemies hit | Whirlgust |
| Pulling the enemies still walking in to their places | Whirlgust |
| A saw that stays in the enemy with the most HP and moves on when it falls | Whirlgust |
| The damage left over from a killing hit goes to the next enemy | Whirlgust |

### How N4 was tested (2026-12-24)

- `tools/kits/verify_new_heroes.luau`: 100 checks for N1 to N4, 0 failed. The older kit, balance, Act 2, raid and World Boss
  checks that run on the server still pass; `verify_rarity` has the same 6 old misses (StormMutant against GreenImp and LaserEye).
- All 8 ultimates watched against 5 enemies and run against 1, in real waves at 1x to 3x with bosses, and in simulated duels
  (one player, the other side played by a script). All four ascension scenes.
- The review found five bugs, all fixed: doors drawn after they were used, late kills on Phantom in a duel that didn't count
  for the killer, late damage left on his bar, a saw left behind when Whirlgust falls, and a second Phantom stepping out
  after the battle. The duel one has its own check. The last two depend on moments too short to stage: the runs after
  the fix had no errors, but those exact moments weren't seen.
- **Level 100 with three set teammates**, measured as for N3:

| Hero | New: wave | New: boss | Maxed: wave | Maxed: boss |
|---|---|---|---|---|
| Beatle Hero | 89.9 | 88 | 93.4 | 83 |
| Metal Monger | 90.1 | 97 | 93.1 | 92 |
| Phantom | 93.4 | 100 | 95.7 | 97 |
| Whirlgust | 90.7 | 106 | 92.1 | 94 |

  Other Epics reach 91.7 to 94.4 maxed, so Phantom is now the highest Epic, by about a wave.
- **Not tested:** two real players, and touch. Raids, World Boss and Origin Boss were tested later, with all 28 together (below).

### Guesses in N4's prices

- **Everybody Solos** counts each hero's attack as worth the same as hers. It's stronger with heroes whose attacks do extra
  things.
- **Wrong Door:** an enemy attack that never lands counts as 2.1 BP, halfway between Blind's price and Red Protector's
  blocked hit.
- **It Hasn't Hit Me Yet:** he fells 0.8 enemies a round, so about a quarter of his damage never arrives. Against a
  single boss it only delays the damage.
- **Whirlgust's ultimates** count three enemies. Against a single boss they're weak (1.8x and 3.7x attack), and his saw has
  to make up for it.
- **Reload:** 8 shots and one reload take about as long as 8 normal attacks, so the passive is priced as defense only.

## Batch N5: the kits (approved and built 2026-12-25)

The owner asked to plan and build it in one go ("Plan and build next"), and approved the kits and ascended names once they
were built.

Details settled while building:

- Runs Hot's 40% counts for his attacks only, not for ultimates or passive hits. The HP they burn shows as a number, without the flash of a hit.
- A missile, Time on Target's blast, Pre-Emptive Strike's, The Drop's and what's left of Half-Life all wait for the next wave if theirs ends first. The Drop's build-up stops with the wave.
- What Klav plays back isn't recorded again. In Greatest Hits, an empty record counts as his own plain attack.
- The doses of the last enemy in a wave wait for the next wave. A hero who gets back up in a duel has none left.

### Aldich Kian (`AldichKianHero`): Legendary Fighter, Science; ascends as Molten Dragon

He put the fire inside himself, and it burns whatever it finds. Angry Hero hits harder the less HP he has; he pays for his fire in HP, grows it back and starts again.

- **Ultimate: Flash Point** (15.1 of 16.5). Burns a fifth of the HP he has left, all at once, and breathes it out over the line: 3.8x attack to every enemy in place, and 0.2x more for every 10% of HP he had (up to 2x). They Burn (10% of attack a second, 5 s).
  - *Look:* The cracks in his skin light up from his chest to his throat; he leans back, and the sheet's flame waves pour out of his mouth, each wider than the last, over a floor of fire.
- **Passive: Runs Hot** (19.1 of 18). Each attack burns 1.2% of his max HP and deals 40% more damage. At 35% HP the fire goes out: no extra damage, but he grows back 4% of his max HP a second, until he's at 70%.
- **Ascended ultimate: Spontaneous Combustion** (18.4 of 18.5). Goes up in flames, all of him: 3.3x attack to every enemy in place. For 2 s there's nothing left of him but fire: no enemy can attack him, and it burns the line four times for 0.4x. Then he grows back out of it and heals 15% of his max HP.
  - *Why:* On the ascended sheet he's on fire from head to toe, with a dragon over his chest and a wall of flame as big as he is. So he stops holding it in: all of him burns.
  - *Look:* He glows white and bursts into the sheet's great wall of fire; ash drifts where he stood. The fire runs along the line and back, draws together into a pillar, and he steps out of it, whole.
- **Ascended passive: + Let It Out** (22.4 of 21). When the fire goes out (Runs Hot), it goes out through the line: 40% of his attack to every enemy in place.

### Fire Force (`FireForceHero`): Legendary Range, Tech; ascends as Inferno Bombardier

Battle Machine empties his guns at what he sees, and Metal Monger's missiles don't always work. His always do, only not yet: he's shooting at where the enemy is going to be.

- **Ultimate: Time on Target** (15.8 of 16.5). Six missiles go up one after another, each on a shorter path, and all of them land at the same moment: 4.6x attack to every enemy in place (of the next wave, if this one ends first). The missiles he already has in the air land with them, twice as hard.
  - *Look:* The tubes on his back tip up and fire the sheet's missiles one by one: the first almost straight up, the last nearly flat. For a moment nothing happens. Then six points of light come together and the whole line goes up.
- **Passive: Fire and Forget** (18.0 of 18). Every 3rd shot also sends a missile straight up. 6 s later it comes down on the enemy with the most HP for 120% of his attack, in the next wave too.
- **Ascended ultimate: Pre-Emptive Strike** (18.0 of 18.5). For 5 s he shoots first: each time an enemy attacks, one of his missiles hits it before its attack lands, for 0.9x attack. If that fells it, the attack never comes. Then both racks fire at once: 2.8x attack to every enemy in place.
  - *Why:* The ascended sheet's launchers stand open and glowing, loaded, with a palm out like a stop sign. He doesn't wait to be shot at any more.
  - *Look:* Red locks close on every enemy. Whenever one raises its arm, a missile is already there. Then the racks empty themselves in the sheet's swarms of three, into its great cloud of smoke and fire.
- **Ascended passive: + Standing Order** (21.0 of 21). A missile is already on its way when a wave arrives: 100% of his attack.

### Klav (`KlavHero`): Legendary Range, Science; ascends as Ultrasonic Maestro

Zapper Hero shakes the line and White Noise drowns it out. He's a collector: his cannon records every hit the team lands, and plays back the best ones.

- **Ultimate: Greatest Hits** (16.3 of 16.5). Plays back the three hardest hits the team has landed in this battle, one after another, at the enemy with the most HP: each as hard as it was, up to 3.4x his attack. Then he turns it up all the way: 2.2x attack to every enemy in place.
  - *Look:* Three of the sheet's sound discs come up over his cannon like records, small, middle and large. Each spins and fires its beam, wider every time; then the biggest one breaks into rings that roll over the line.
- **Passive: Playback** (16.2 of 18). His cannon records the hardest hit the team lands. Every 8 s it plays it back at the enemy with the most HP: the same hit again, up to 250% of his attack.
- **Ascended ultimate: The Drop** (18.9 of 18.5). The build-up: eight beats, each a little sooner than the last, 0.3x attack to every enemy in place. Then a moment of silence: they hang in the air for 0.6 s. Then the drop: 2.7x attack to every enemy in place.
  - *Why:* The ascended cannon is made of vibranium and lets go of nothing. The sheet shows waves crossing and a ring lying flat on the floor: a dance floor, with everyone on it.
  - *Look:* The sheet's flat ring beats on the floor under the line, faster and faster, and the enemies bounce with it. Everything stops: they float, the light dims. Then the four-petal disc drops on them.
- **Ascended passive: + B-Side** (22.7 of 21). After each Playback he turns the record over: 20% of that hit to every other enemy in place.

### Radioactive Guy (`RadioactiveGuyHero`): Legendary Tank, Science; ascends as Fallout Behemoth

Stinger and Green Imp poison; radiation goes by numbers. What he gives off halves every second, and what the enemies pick up from him stays until they fall, and then moves on.

- **Ultimate: Half-Life** (17.4 of 16.5). Opens up and irradiates the line: 2.8x attack to every enemy in place, and he Taunts for 4 s. Every second it hits again for half as much: 1.4x, 0.7x and 0.35x.
  - *Look:* The sheet's biggest trefoil opens over the line, and a ring goes through it. A second later a trefoil half the size, then half of that: each beat smaller and quieter, down to a single click.
- **Passive: Daily Dose** (18.7 of 18). Every hit he takes gives the attacker a dose: it deals 2% less damage for each, up to 10%, until it falls. Then its doses pass to the enemy with the most HP.
- **Ascended ultimate: Chain Reaction** (18.4 of 18.5). One hit, then two, then four, then eight: 1.05x attack each, at random enemies, and every one leaves a dose (Daily Dose). He Taunts for 4 s.
  - *Why:* The ascended sheet is full of splitting rings and sparks flying apart. The base form halves; this one doubles.
  - *Look:* He presses his hands together and lets one bright spark go. It splits where it hits, and each half splits again, until the line is full of green sparks and the last eight go off in the sheet's pillar.
- **Ascended passive: + Glow in the Dark** (22.8 of 21). An enemy with all five doses glows: every hero deals 3% more damage to it.

### What the engine needs for N5

All built 2026-12-25, in the same files as N1's.

| Part | Hero |
|---|---|
| An ultimate that spends HP and hits harder the more he had | Aldich Kian |
| Attacks that cost HP and hit harder, until a low mark; then healing until a high one | Aldich Kian |
| Being only fire: out of every enemy's reach while it runs through the line | Aldich Kian |
| Missiles that land seconds later, also in the next wave, and that an ultimate can call down | Fire Force |
| A hit before an enemy's attack, which never comes if that fells it | Fire Force |
| The three hardest hits of the battle, kept and played back | Klav |
| Beats that come sooner and sooner, a silence, then a blast | Klav |
| A pool that halves each second and goes on in the next wave | Radioactive Guy |
| Doses that stay on an enemy until it falls and then move on | Radioactive Guy |
| Rounds of hits that double | Radioactive Guy |

### How N5 was tested (2026-12-25)

- `tools/kits/verify_new_heroes.luau`: 127 checks for N1 to N5, 0 failed. The older kit, rebalance, Act 2 gear, raid, World Boss and
  ascension checks that were run still pass.
- `verify_rarity` has 12 misses: the 6 old ones (new StormMutant against maxed GreenImp and LaserEye), and the same 6 against Klav and
  Fire Force, who have the same Legendary Range stats.
- Four N5 checks were wrong and were corrected: the missile check waited past its landing, the first-shot check counted another
  enemy's attack, the Half-Life check ended the wave exactly on a tick, and Klav fell in the duel check before his 8 s were up.
- All 8 ultimates watched against 5 enemies, four of them also against 1 and 3; the passives in a staged fight; the base forms in
  real waves at 3x with bosses; an ascended duel with all four on both sides (played by a script); all four ascension scenes.
- The review found that doses stayed on a duel hero who fell to Burn and was revived. Fixed, with its own check.
- **Level 100 with three set teammates**, measured as for N3:

| Hero | New: wave | New: boss | Maxed: wave | Maxed: boss |
|---|---|---|---|---|
| Aldich Kian | 91.2 | 96 | 94.8 | 92 |
| Fire Force | 91.5 | 92 | 93.5 | 86 |
| Klav | 91.3 | 88 | 93.9 | 88 |
| Radioactive Guy | 91.9 | 93 | 93.4 | 74 |

  The other Legendaries reach 92.6 to 95.0 (Fighters), 91.5 to 93.5 (Range) and 92.9 to 98.1 (Tanks) maxed. So Klav is now the
  highest Range by 0.4 of a wave, and Radioactive Guy is the quickest Tank at a boss.
- **Not tested:** two real players, and touch. Raids, World Boss and Origin Boss were tested later, with all 28 together (below).

### Guesses in N5's prices

- **Runs Hot:** he's on fire 65% of the time.
- **Daily Dose:** the enemies that hit him have 8% less damage on average, of at most 10%.

## Batch N6: the kits (approved and built 2026-12-25)

The owner asked to plan and build it in one go ("plan and build n6"), and approved the kits and ascended names once they were
built.

### Ezzkil Sten (`EzzkilStenHero`): Legendary Support, Tech; ascends as Voltaic Prodigy

Shukri builds the team new gear and Nicholas Furios gives it orders. He thinks good ideas should be free: he hacks what the heroes already have, wires them together and shares it out.

- **Ultimate: Shared Drive** (16.3 of 16.5). A shock runs through the line: 1.5x attack to every enemy in place. Then he wires the heroes together for 6 s: every hit on one of them is split evenly between them all, and they take 20% less damage (Guard).
  - *Look:* The window on his chest lights up and the sheet's widest bolt forks through the line. Then he throws his arms out: his own current runs from hero to hero, and every hit races along it to all of them.
- **Passive: Open Source** (21.6 of 22.5). While he stands, every hero has 15% of each other hero's crit chance on top of its own.
- **Ascended ultimate: Zero-Day** (18.5 of 18.5). Finds the hole in every enemy's armor: 2x attack to every enemy in place. For 2.5 s, every attack and ultimate hit the team lands is a critical hit. And the heroes are wired together for 6 s: every hit on one of them is split evenly between them all.
  - *Why:* The ascended sheet has a glowing window with sparks on every side, and bolts that find their way through anything. He stops sharing and starts breaking in.
  - *Look:* The screen goes dark and the sheet's windows pop up all over the enemy line, one on top of the other. The big bolt goes in through all of them at once, and a crack stays open on every enemy.
- **Ascended passive: + Bug Bounty** (25.5 of 26.25). Every 10th critical hit the team lands, a bolt strikes the enemy with the most HP: 80% of his attack.

### Red Dynamo (`RedDynamoHero`): Legendary Tank, Tech; ascends as Redline Reactor

Electric throws lightning around. He's a power station: he turns everything that moves into current, and decides who gets any.

- **Ultimate: Rolling Blackout** (17.5 of 16.5). Switches the enemies off, one after another down the line, five times: 0.6x attack, and that enemy is out for 0.7 s (on a boss, its special is pushed back). Then the power comes back all at once: 1.2x attack to every enemy in place. He Taunts for 4 s and takes 20% less damage (Guard).
  - *Look:* The lights go down. He closes his fist, and one enemy at a time goes black with a last spark over its head. Then he opens both hands, and the sheet's great net of lightning lights the whole line at once.
- **Passive: Nothing Wasted** (17.8 of 18). Every hit in the battle, theirs or ours, gives his dynamo a turn. At 30 turns it discharges: 110% of his attack to every enemy in place.
- **Ascended ultimate: Perpetual Motion** (20.3 of 18.5). A wheel of lightning rolls through the line and back, and he punches it off again every time: eight passes, each faster than the last, 0.5x attack to every enemy in place. It doesn't stop between waves. He Taunts for 5 s and takes 25% less damage (Guard).
  - *Why:* The ascended sheet has the dynamo itself, a wheel of crimson lightning with spokes. So he takes it out and sets it rolling.
  - *Look:* He pulls the wheel out of his chest, as tall as he is, and sends it off with a punch. It tears along the ground through every enemy, turns round at the back and comes home to his other fist, faster and faster.
- **Ascended passive: + Backup Power** (20.6 of 21). Once a battle, when he would fall, the dynamo starts him up again: he's left with 1% of his max HP for every turn it had (up to 30%), and it's empty.

### Titanium Guy (`TitaniumGuyHero`): Legendary Tank, Tech; ascends as Emerald Goliath

Gravelman and Insect Man turn into giants for a moment. He's just a guy who never stops growing, and he throws all of it around.

- **Ultimate: Belly Flop** (17.3 of 16.5). Fires both cannons at the ground and takes off; no enemy can attack him up there. After 0.8 s he lands flat on the enemy line with all his weight: 8% of his max HP as damage to every enemy in place, stunned for 0.6 s. Then he Taunts for 4 s.
  - *Look:* He points both cannons down and rides the sheet's twin beams up past the top of the screen. A shadow grows under the enemies, one of them looks up, and he lands flat on his face: rocks fly, and the ring rolls out.
- **Passive: Growth Spurt** (18.8 of 18). Every 6 s he grows: 2.5% more max HP, up to 25%, until the battle ends.
- **Ascended ultimate: No-Fly Zone** (19.1 of 18.5). Holds up a wall of green light in front of the team for 3 s. No shot gets through it: ranged enemies' attacks burn up. Enemies that reach through burn themselves: 0.8x attack each time they attack. Then he shoves the wall through the line: 5% of his max HP as damage to every enemy in place.
  - *Why:* On the ascended sheet his chest and both cannons are lit, and three beams run together into one. Pointed at the sky, that's a wall.
  - *Look:* The three beams meet in front of him and shoot straight up: a curtain of green fire from the floor to the sky. Shots flare up in it and are gone. Then he leans in, and the whole wall slides over the enemies.
- **Ascended passive: + Built Different** (21.8 of 21). No hit can take more than 8% of his max HP. Against a World Boss this grows as the fight goes on.

Details settled while building:

- Shared Drive's wires, Zero-Day's open hole and the wheel go on in the next wave. The wall ends with the wave, and so does the
  switching off; the blackout's blast waits for the next wave.
- The blackout goes on and its blast still comes if Red Dynamo falls. The wheel stops with him, as he has to punch it.
- If the wave ends while Titanium Guy is in the air, he just lands back in his place.
- The dynamo keeps the hits over 30 when it discharges. Its own discharge doesn't turn it.
- The wall stops ranged enemies' normal attacks, not boss specials.
- A level-up in the battle keeps what Titanium Guy has grown.
- Against a World Boss, Built Different's 8% grows by 1% of his max HP every 5 s (owner, 2026-12-25: "Loosen the cap"). It
  follows a quarter of the boss's growth (`WorldBossConfig.HIT_CAP_GROWTH`). Every other mode keeps the 8%.

### What the engine needs for N6

All built 2026-12-25, in the same files as N1's (in `BattleSim.luau`, the table `Lasting`).

| Part | Hero |
|---|---|
| Every hit on one hero split evenly between them all | Ezzkil Sten |
| Each hero lends the others a share of its crit chance | Ezzkil Sten |
| Every hit of the team a crit for a while | Ezzkil Sten |
| A strike on every 10th crit of the team | Ezzkil Sten |
| Enemies switched off one after another | Red Dynamo |
| A count of every hit in the battle that discharges when it's full, and can save him from falling | Red Dynamo |
| A wheel that rolls through the line and back, quicker each time, also in the next wave | Red Dynamo |
| Damage by the hero's own max HP | Titanium Guy |
| Out of reach in the air, then down on the line | Titanium Guy |
| A wall that stops shots and burns melee attackers | Titanium Guy |
| Max HP that grows until the battle ends | Titanium Guy |
| A most that one hit can take | Titanium Guy |

### How N6 was tested (2026-12-25)

- `tools/kits/verify_new_heroes.luau`: 147 checks for N1 to N6, 0 failed. The older kit, rebalance, Act 2 gear, raid boss, World Boss
  and ascension checks that were run still pass. `verify_rarity` has the same 12 misses as after N5.
- Three N6 checks were wrong and were corrected: Zero-Day's looked at a shot that Iaido Draw doubles, Red Dynamo's count took in Wither
  ticks and several hits in one step, and Titanium Guy's wave-end check turned the TEST LAB off before the cast.
- All six ultimates watched in scripted fights: at 1x, at 3x with waves ending in the middle and bosses, with heroes falling in the
  middle, and in duels with all three on both sides (played by a script). Belly Flop also against one enemy. All three ascension scenes.
- The review found two bugs, both fixed: a level-up in the battle made Titanium Guy's next growth shrink him (now has its own check), and
  the wall could go up after its wave had ended.
- **Level 100 with three set teammates**, measured as for N3:

| Hero | New: wave | New: boss | Maxed: wave | Maxed: boss |
|---|---|---|---|---|
| Ezzkil Sten | 93.8 | 124 | 94.2 | 110 |
| Red Dynamo | 91.1 | 92 | 94.0 | 88 |
| Titanium Guy | 93.2 | 97 | 95.2 | 96 |

  In the same run, maxed: Angry Woman 93.4, Rock Hero 94.4, Radioactive Guy 93.1 and Stone Giant 92.5 (Tanks); Deceptive God 93.9 and
  Stretchy Hero 93.9 (Supports). So all three are about level with the other Legendaries.
- **Not tested:** two real players, and touch. Raids, World Boss and Origin Boss were tested later, with all 28 together (below).

### Guesses in N6's prices

- **Shared Drive and Zero-Day:** splitting every hit evenly for 6 s is worth 4 points.
- **Nothing Wasted:** how many hits a battle has a second (1.6 to 3.7 measured).

## Batch N7: the kits (approved and built 2026-12-25)

The owner asked to plan and build it in one go ("Plan and build N7"), and approved the kits and ascended names once they were
built.

### Canto (`CantoHero`): Mythic Support, Skill; ascends as Tenfold Sovereign

Ring Hero throws the ten rings himself, over and over. Canto is a master with people for that: he lends his rings out, and he expects a bow.

- **Ultimate: On Loan** (21.2 of 21). Lends the team his ten rings. Each one catches a hit on a hero: the hero takes half the damage, and the ring flies on into whoever dealt it for 0.6x his attack. The rings stay until all ten are used.
  - *Look:* He opens both hands and the sheet's circle of ten rings slips off his fingers. They circle the heroes, two or three each. A hit rings like a bell on one of them, and it shoots back at the enemy and home to his hand.
- **Passive: Bow Down** (29.7 of 30). The first time an enemy drops below half its HP, a ring closes round it and it bows: it's held for 0.5 s, and deals 15% less damage until it falls.
- **Ascended ultimate: Give and Take** (24.7 of 24.5). Five rings fly at the enemies and take: every enemy on the screen deals 20% less damage for 4 s (Weaken), and its special comes 3 s later. Five fly to the heroes and give it to them: every hero deals 20% more damage for 4 s (Might), and every other hero gets 12 energy. Then both hands together: 2.4x attack to every enemy on the screen.
  - *Why:* On the ascended sheet the ten rings have ten colors, and they fly in two rows of five: two hands. What the left hand takes, the right hand gives.
  - *Look:* Big: the sky turns deep green and the circle of ten rings opens in it, wider than the enemy line. Its gems light up one by one, each in its own color: five shoot down at the enemies, five at the heroes, and colored light runs from the first to the second. Then the circle closes, and the sheet's double row of rings crosses the screen as one green lance.
- **Ascended passive: + Pay Respects** (35.3 of 35). When an enemy bows, the hero with the least HP heals 2.5% of its max HP.

### Living Beam (`LivingBeamHero`): Mythic Range, Science; ascends as Photon Wraith

Laser Eye, Star Hero and Mad Robot fire beams. He is one, and light doesn't stop because the first thing in its way is gone.

- **Ultimate: Cut Through** (21.0 of 21). One beam with 19x attack in it. It burns into the front enemy, and whatever it didn't need to fell it goes on into the next one, until the beam is spent.
  - *Look:* He crosses his arms, the lights on his shoulders flare, and the sheet's widest beam stands between his hands and the front enemy. It turns white, breaks, and the beam jumps on to the next, a bit thinner each time.
- **Passive: Undivided Attention** (24.0 of 24). The fewer enemies there are, the narrower his beam: he deals 48% more damage to a lone enemy, and 12% less than that for every other one in place.
- **Ascended ultimate: Nowhere to Duck** (24.6 of 24.5). Three walls of beams sweep across the screen. The first is low and hits every second enemy, the next is high and hits the others: 2x attack. The third is a grid from the floor to the sky, and it hits them all: 18x attack, split evenly between them.
  - *Why:* The ascended sheet leaves the armor out: he's only light now. Its three beams side by side, its crossed ones and its eight-pointed star are what a laser grid is made of.
  - *Look:* Big: the lights go out. Three beams side by side cross the screen at knee height, and the enemies they miss jump over them; the next three come at head height, and the others duck. Everyone looks relieved. Then a grid as high as the sky lights up from edge to edge, a star on every crossing, and rolls over the whole line.
- **Ascended passive: + Prism** (28.1 of 28). When an attack of his crits, the light splits: 0.3x attack to the two enemies nearest to the one it hit.

### Sentri (`Sentri`): Divine Tank, Science; doesn't ascend

Azure Marvel burns antimatter and Quantum Light is a star for a moment. He has a million suns' worth, and behind him there's a shadow of the same size that he'd rather not talk about.

- **Ultimate: Total Eclipse** (27.9 of 28). Steps in front of the sun, and for 3 s it's dark. Something in the dark fights for the team: every hero takes 30% less damage (Guard), and everything the enemies do to them happens to the enemies too (Reflect 100%). He Taunts for 3 s. Then the sun comes back all at once: 4.2x attack to every enemy on the screen, and it's noon (Good Morning).
  - *Look:* Big (Divine): he rises, and the sun behind him goes black: only the sheet's ring of fire is left, as wide as the enemy line, and the whole screen is night. A shadow of himself, three times his size, stands up behind him with two lit eyes, and its arms strike back at whoever attacks. Then one bright point on the ring's edge, and the sun explodes over the whole battlefield.
- **Passive: Good Morning** (30.2 of 32). Each wave the sun comes up behind the team. Every 2 s it climbs a step, five at most, and its light hits every enemy in place for 20% of his attack; at noon it goes on. For each step, every hero takes 2% less damage.

Details settled while building:

- On Loan's rings go on in the next waves until all ten are used, and stop when Canto falls. His next cast fills them up to ten
  again. In a raid with two Cantos each has his own ten, and a hit uses one ring.
- Give and Take's Weaken and Might come during the cast. If the wave ends before the right hand gives, it gives at once. Its blast,
  the grid's and the eclipse's wait for the next wave if theirs ends first.
- Cut Through and the two walls of Nowhere to Duck end with their wave.
- A boss's special is never pushed back by more than its own cooldown.
- The sun starts again each wave, and when Sentri gets back up. During the eclipse it keeps climbing, out of sight. The blast still
  comes if Sentri falls, but then it isn't noon.
- The third wall of Nowhere to Duck splits 18x evenly. At 5.4x for each enemy, a maxed Living Beam was slower against bosses than a new one.
- The first plan for Living Beam's ascended line ("Straight Through") did too much of what Cut Through does, so it became Prism.

### What the engine needs for N7

All built 2026-12-25, in the same files as N1's (in `BattleSim.luau`, the table `Lasting`).

| Part | Hero |
|---|---|
| Rings that each halve a hit and fly back into whoever dealt it | Canto |
| Enemies that bow once at half HP: held for a moment, weaker until they fall | Canto |
| Take from the enemies, then give to the heroes | Canto |
| A beam that goes on with what the last enemy didn't need | Living Beam |
| Two walls that each hit every second enemy, and a blast split evenly | Living Beam |
| More damage the fewer enemies there are | Living Beam |
| A sun that climbs step by step each wave, with light on the enemies and cover for the team | Sentri |
| A blast that puts the sun at its highest | Sentri |

The sprite cutter (`tools/sprites/build.py`) has a new `"round"` option, used for this batch's art.

### How N7 was tested (2026-12-25)

- `tools/kits/verify_new_heroes.luau`: 170 checks for N1 to N7, 0 failed. The older kit, energy, rebalance, Act 2 gear, raid boss,
  raid gear, raid party and World Boss W4 to W6 checks still pass. `verify_rarity` has the same 12 misses as after N5 and N6.
- Six N7 checks were wrong and were corrected: four ended the TEST LAB before the cast, the bow's stopped watching too early, and
  Sentri's asked for an ascended form, which a Divine doesn't have.
- All five ultimates watched in the TEST LAB and in real waves: at 1x, at 3x with waves ending in the middle, against a boss, and in
  a duel with base forms against ascended ones (played by a script). Both ascension scenes, Sentri's reveal and the recruit backdrops.
- The review found three bugs, all fixed: a second Canto in a raid wiped out the first one's rings (now has its own check), a new sun
  came up beside the black one when the eclipse went on into the next wave, and an eclipse cast as a stage ended stayed on the screen.
  The last two were checked by sending those events to the running game.
- **Level 100 with three set teammates**, measured as for N3 (before the review's fixes, which don't change a team with one Canto):

| Hero | New: wave | New: boss | Maxed: wave | Maxed: boss |
|---|---|---|---|---|
| Canto | 95.8 | 112 | 97.0 | 104 |
| Living Beam | 94.7 | 53 | 96.0 | 46 |
| Sentri | 100.9 | 76 | 102.7 | 74 |

  In the same measure, maxed: Jean Gravy 103.0 / 109, Quantum Light 96.2 / 99 and Mind Professor 93.6 / 93 (Mythic Supports); Mad Robot
  98.9 / 45 and Metal Surfer 95.2 / 81; Gauntlet Titan 100.8 / 59 and Crisis 103.2 / 82.
- **Known and left:** in a duel with an eclipse on both sides, Give and Take's circle is hidden behind the eclipse.
- **Not tested:** two real players, and touch. Raids, World Boss and Origin Boss were tested later, with all 28 together (below).

### Guesses in N7's prices

- **Cut Through:** that no damage is wasted is worth 2 points.
- **On Loan:** all ten rings are used up between two casts.

## How all 28 were tested together (2026-12-25)

- **Every mode, headless:** `tools/battle/verify_new_heroes_modes.luau` puts all 55 forms (27 ascend, Sentri doesn't) through
  Story 1-9-7 on Hard and 2-9-5, Boss Rush, their own Origin Boss on Nightmare, the four raids, a party of four with two of the
  same hero, the three World Bosses, Infinite from wave 78 and a duel, with gear, a pet and full bonds. 6 seeds: 0 problems. Every
  form wins Story, the raids, Origin Boss and Infinite. Boss Rush is lost by nearly all of them, as by the 16 older heroes run beside them.
- **After the merge into main (2026-12-25):** the same check, now on Story 1-10-6 and 2-10-4 (the chapter 9 split) and with Emperor
  God on Hard: 2 seeds, 0 problems, every form beats him. All 55 ultimates also played at his four seals on the real screen:
  no errors, and the seals shown matched the fight.
- **On screen at 1x:** the four raids and four Origin Bosses on Nightmare, the three World Bosses, both stages, Boss Rush and Infinite,
  with teams that cover all 28: no errors or warnings, and nothing left behind after the fights.
- **Clips:** 97 of them for the owner, in `build/hero_clips/` (git-ignored): each form's ultimate and passive, the 27 ascension
  scenes, Sentri's recruit scene and 14 mode fights.
- **Titanium Guy against World Bosses:** ascended, he was the best Tank there, as Built Different's 8% ignored the way a World Boss's
  damage grows. The owner had the cap loosened (2026-12-25). Average damage over the three bosses with all 21 Tanks from Epic up in
  the same place, maxed, 6 fights a boss:

| The three others | Before | After | Best Tanks |
|---|---|---|---|
| Thunder Hero, Storm Mutant, Jean Gravy | 20.9M in 139 s (1st) | 16.9M in 101 s (4th) | Crisis 20.7M, Gauntlet Titan 20.6M, Sentri 18.6M |
| Red Witch, Oracle, Ebony Mao | 27.5M in 133 s (1st) | 19.3M in 97 s (7th) | Sentri 23.6M, Gauntlet Titan 23.3M, Crisis 22.2M |

  A cap that grows as fast as the boss's damage almost never triggered, so it follows only a quarter of it: it still stops 1 to 15
  hits a fight. (Before, this note put the strongest older team at 39 to 44M. A search over the older Legendaries and up found Infinity
  Mad Robot, Red Witch, Oracle and Ebony Mao, which average 52 to 74M a boss over 10 fights; Titanium Guy didn't raise that.)
  After the change: `verify_new_heroes` 171 checks (one new), 0 failed; World Boss W4 to W6 pass; both his forms through every
  mode, 6 seeds, 0 problems.
- **Not tested:** two real players, and touch.

## Batches

| Batch | Heroes | Status |
|---|---|---|
| N1 | Agent Sister, Arrow Apprentice, Red Protector, Elektri, Angry Woman, Quantum Light | Approved, built and tested 2026-12-24 |
| N2 | Barber, Snow Tempest, Whip Hero, Winged Juan (Rares) | Approved, built and tested 2026-12-24 |
| N3 | 7/11 Shield Hero, Ms. Wonder, Vasp Hero, Yellowcoat (Epics) | Approved, built and tested 2026-12-24 |
| N4 | Beatle Hero, Metal Monger, Phantom, Whirlgust (Epics) | Approved, built and tested 2026-12-24 |
| N5 | Aldich Kian, Fire Force, Klav, Radioactive Guy (Legendaries) | Approved, built and tested 2026-12-25 |
| N6 | Ezzkil Sten, Red Dynamo, Titanium Guy (Legendaries) | Approved, built and tested 2026-12-25 |
| N7 | Canto, Living Beam (Mythics), Sentri (Divine) | Approved, built and tested 2026-12-25 |
