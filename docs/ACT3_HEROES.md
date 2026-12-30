# The heroes of Story Act 3: 16 more (116 to 132)

**Status (2026-12-29): all 16 are built (S3-4, S3-5, S3-6), not published. What still has to be looked at in Studio is under "How S3-5 and S3-6 were tested".**

Act 3's characters become heroes too. The cast, their rarities and origins and which sheet is whose are in
`docs/STORY_ACT3.md` (the owner's). Classes, kits and ascended names are Claude's proposals: the owner said "Implement it all"
and "Start the heroes" on 2026-12-29, so they're built without asking first. Rules as always: `docs/KIT_PLAN.md`,
`docs/ASCENSION.md`, `docs/HERO_KITS.md`, `docs/ULTIMATE_REWORK.md`.

- The enemy of the act keeps the plain id (`Morphique`), the hero gets `Hero` behind it (`MorphiqueHero`).
- The base sheet is the one the act already uses; the ascended ones are in `src/assets/Ascended_Heroes/chapter3asencions/`.
- "14.1 of 14" is the kit's price against its budget (within 15%). This part of the page is written by
  `python tools/kits/kits_act3_s4.py doc` (S3-5 and S3-6: `kits_act3_s5.py doc`): change the numbers there, not here.

## Batch S3-4: five Epics

### Morphique (`MorphiqueHero`): Epic Range, Mutant; ascends as Thousandface

Nobody knows which one she is, and she's the only one who enjoys that. Job Master copies moves; she copies people, on both sides of the line.

- **Ultimate: He's the Fake!** (14.1 of 14). Takes the face of the enemy with the most HP and points at the real one. Every other enemy in place falls for it and spends its next attack on it: 2.2x attack each. Then she drops the act: a kick for 5.4x. If it stands alone, she kicks it twice.
  - *Look:* The sheet's blue shapes run out of her and into the line. A second one of the biggest enemy stands beside it, pointing. The others turn on it one by one; the fake one turns blue, and it's her, with her foot in its face and the sheet's big blue wedge behind the kick.
- **Passive: Borrowed Face** (14.0 of 15). Each wave she wears the face of the next hero in the team, and gets what its class does best. A Tank's: she takes 25% less damage. A Fighter's: she deals 30% more. A Range hero's: she attacks 30% faster. A Support's: the hero with the least HP regenerates 2% a second.
- **Ascended ultimate: Trust No One** (16.6 of 16.5). Every enemy in place takes the one beside it for her, and spends its next attack on it, twice as hard as it meant to: 2.4x attack. Then the three of her step out and fire at the enemy with the most HP: 3 shots of 1x attack. One with nobody beside it gets that volley three times.
  - *Why:* On the ascended sheet there are two of her, then three, all shooting. With that many faces the enemies can't trust the one beside them either.
  - *Look:* The ring of shards closes over the line and her face flickers over every enemy's. They swing at each other. Then the ring bursts, and the sheet's three shooters stand where one stood.
- **Ascended passive: + Curtain Call** (17.9 of 18). When the hero whose face she wears uses its ultimate, she takes a bow with it: a shot at the enemy with the most HP for 80% of her attack.

### Bokpai (`BokpaiHero`): Epic Tank, Cosmic; ascends as Storm Geode

Crystals grow on him like barnacles. Hitting him is easy; the pieces that come off are the problem.

- **Ultimate: Crystal Garden** (14.0 of 14). Drives both fists into the ground and Taunts for 3 s: 2.35x attack to every enemy in place, and every splinter lying in the ground shoots up into a full crystal: 0.35x more for each, up to 2.1x.
  - *Look:* Every piece that came off him is still there on the ground. He slams, and they all go up at once, small ones first, the sheet's biggest crystal last, with lightning between the tips.
- **Passive: Rough Edges** (15.0 of 15). Each hit he takes breaks a splinter off him: it flies at a random enemy for 40% of his attack and stays in the ground, up to 6.
- **Ascended ultimate: Do Not Touch** (15.3 of 16.5). A crystal as tall as a house grows in front of the team and takes every hit meant for a hero, until it has taken 25% of his max HP. If they break it, it goes off in their faces: 3.6x attack to every enemy in place. If it still stands after 6 s, he takes it back and heals 20% of his max HP.
  - *Why:* The ascended sheet has one crystal twice his size with lightning running round it. You'd want to touch it. You shouldn't.
  - *Look:* The ground splits and the sheet's giant crystal pushes up in front of the heroes. Every hit puts a crack in it and a bolt into the crack. It bursts in a white-cyan star; or it sinks, and the light runs back into him.
- **Ascended passive: + Conductor** (19.1 of 18). Every 6 s lightning runs through the splinters in the ground and jumps at the enemy with the most HP: 8% of his attack for each.

### Arkangel (`ArkangelHero`): Epic Range, Mutant; ascends as Pale Horseman

He used to be the one with the nice wings. Death's horseman takes his time, and never throws a feather away.

- **Ultimate: Last Rites** (14.0 of 14). Steel feathers through every enemy in place: 2.4x attack. They stay in, and 4 s later the sentence is carried out: whoever is below 15% of its HP falls, and the others take 1.6x attack (a boss always takes the hit).
  - *Look:* His wings open and the sheet's fan of feathers goes through the line. One feather stands over each enemy's head, turning slowly, point down. Four turns. Then it drops.
- **Passive: Next of Kin** (15.1 of 15). Each shot leaves a feather in its target, up to 10. When that enemy falls, its feathers move on to the next one, all at once: 18% of his attack each. And they stay in that one.
- **Ascended ultimate: The Great Equalizer** (16.8 of 16.5). A whirlwind of feathers cuts through the line three times: 1.1x attack to every enemy in place. Then he strikes the weakest one for 1.5x and makes them even: every other enemy in place drops to the HP it has left, in percent, for at most 3.5x attack each. If it falls, they all take the 3.5x. One that stands alone takes 3.5x.
  - *Why:* The ascended sheet has him off the ground with a whirlwind of blades below. A horseman doesn't pick favorites: in the end everybody gets the same.
  - *Look:* He rises off the ground and the sheet's feather tornado walks the line. Then he strikes the weakest one, and the same blade of feathers falls on every other one, as long as its bar is too long.
- **Ascended passive: + Early Bird** (17.8 of 18). At the start of each wave two of his feathers are already in the front enemy.

### Absorbing Guy (`AbsorbingGuyHero`): Epic Tank, Mystic; ascends as Magma Convict

He turns into whatever he touches. So far that's been stone, steel, and once, by accident, a mattress.

- **Ultimate: Hit the Floor** (14.0 of 14). Touches the ground and becomes it. For 3 s there's nothing left of him but floor: he Taunts, and takes 50% less damage. Then the floor gets up: 2.8x attack to every enemy in place.
  - *Look:* He sinks into the ground up to his scalp and cracks run out under the enemies. Everybody stamps on him. Then the sheet's rocks and grey spikes throw the whole line up, and he climbs out of the hole with his ball.
- **Passive: Made of You** (14.7 of 15). He's made of whatever he attacked last: he takes 28% less damage from that enemy (14% if it's a boss).
- **Ascended ultimate: The Floor Is Lava** (16.6 of 16.5). For 4 s the ground under the enemies is lava. Every enemy in it, and every one that walks in, takes 0.55x attack a second, and hops from foot to foot: it attacks 20% slower (Slow). Then his ball comes down in the middle: 1.2x attack to every enemy in place.
  - *Why:* The ascended sheet is all lava. He was the floor before, so now the floor is lava.
  - *Look:* Lava cracks run along the line and the enemies really hop. Geysers go up under whoever lands. Then the giant ball drops on its chain, and the sheet's big eruption takes the line.
- **Ascended passive: + Leftovers** (18.1 of 18). When the enemy he's made of falls, he absorbs the rest of it: he heals 2% of his max HP.

### Rama Tit (`RamaTitHero`): Epic Support, Tech; ascends as Eternal Pharaoh

A con man from the future who told ancient Egypt he was a god. The scheme is a pyramid. It has always been a pyramid.

- **Ultimate: Life Insurance** (14.0 of 14). Sells every hero a policy: an ankh for 8 s. The first time its HP drops below 40%, the ankh pays out: it heals 25% of its max HP. An ankh nobody needed pays 8 energy instead. And every hero attacks 20% faster (Haste) for 5 s.
  - *Look:* He raises the staff and a glowing ankh stamps itself over every hero, one after another. It hangs there. It breaks into light when it pays.
- **Passive: Pyramid Scheme** (17.6 of 18.75). Every 6 s each other hero that is still charging its ultimate pays in 3 energy, and the one closest to it gets 22 back.
- **Ascended ultimate: They Were Never Tombs** (16.0 of 16.5). The gate opens and three pyramid ships fly out. For 5 s each fires once a second at a random enemy: 0.45x attack, and the hero with the least HP heals 2% of its max HP. Every hero attacks 20% faster (Haste) for those 5 s.
  - *Why:* On the ascended sheet a gate opens and the pyramids fly out of it.
  - *Look:* The golden gate rises behind the team and the sheet's three ships come through it, one, two, three, and take their places over the heroes. Green beams go out, green sparks come down. They leave the way they came.
- **Ascended passive: + Top of the Pyramid** (21.9 of 22.5). Whoever gets the payout also deals 10% more damage for 3 s.

### How S3-4 was tested (2026-12-29)

- `tools/kits/verify_act3_heroes.luau`: 35 checks, 0 failed. Every older kit check still passes (`verify_new_heroes.luau`: 171).
- `tools/battle/verify_new_heroes_modes.luau` with the five, base and ascended (`ModesIds`): story bosses, Origin Boss, the four
  raids alone and as a party, Emperor God, the three World Bosses, Infinite and duels, 0 problems. Boss Rush is lost there by
  every hero, the older ones too.
- All ten ultimates and five passives watched in the TEST LAB and in real story fights, the ascended ones also on both sides
  of an arena fight. The five ascension scenes watched.
- **Not tested:** two real players in a challenge, and phone size.
- **Level 100 with three set teammates** (`tools/kits/balance_maxed.luau`; new, then ascended and +5: waves reached, seconds to
  beat a boss):

| Hero | New: wave | New: boss | Maxed: wave | Maxed: boss |
|---|---|---|---|---|
| Absorbing Guy | 91.0 | 99 | 93.5 | 92 |
| Bokpai | 91.6 | 95 | 95.4 | 96 |
| Other Epic Tanks | 89.4 to 91.0 | 91 to 102 | 92.7 to 93.8 | 83 to 99 |
| Arkangel | 89.1 | 108 | 93.3 | 92 |
| Morphique | 89.9 | 100 | 93.4 | 90 |
| Other Epic Range | 89.5 to 90.6 | 83 to 108 | 92.4 to 93.8 | 78 to 91 |
| Rama Tit | 93.5 | 122 | 93.8 | 106 |
| Other Epic Supports | 90.2 to 94.1 | 122 to 133 | 92.5 to 94.8 | 114 to 126 |

(24 fights each; Bokpai's maxed waves are from 120, where four other Epic Tanks reached 93.1 to 93.7.) Bokpai's Do Not Touch took 35% of his HP at first and reached wave 96.5. It takes 25% now, and a crystal that's broken blocks
nothing more. He still lasts longest of the Epic Tanks, and is one of the slowest against a boss.

## Batch S3-5: six Legendaries

### Bladetooth (`BladetoothHero`): Legendary Fighter, Mutant; ascends as Savage Maneater

Every year he turns up on Claw Mutant's birthday. Nobody invites him. He never brings a cake.

- **Ultimate: Many Happy Returns** (16.9 of 16.5). Claws through every enemy in place: 2.8x attack, and he's gone. For 2.5 s nobody can reach him. Then he's back, from behind: 2.6x attack to every enemy in place.
  - *Look:* He tears through the line with the sheet's claw marks and leaps out of the picture. Two eyes glint behind the enemies. Then he comes back through them the other way, with the golden cross on every one.
- **Passive: Plays With His Food** (19.3 of 18). When he attacks an enemy below 30% HP, he takes his time: each attack heals him 3% of his max HP and gives him 5 energy.
- **Ascended ultimate: Nine Lives** (18.5 of 18.5). Nine pounces, each on the enemy with the least HP: 1.75x attack. For 5 s from the first one he can't fall (Undying).
  - *Why:* The ascended sheet has him in the air, and crosses of claws bigger than he is. A cat has nine lives, and he uses all of them at once.
  - *Look:* He's in the air and stays there: from one enemy to the next, a different claw mark each time, and a number counts his lives down. The ninth is the sheet's giant burst of claws.
- **Ascended passive: + Dessert** (22.2 of 21). An enemy that falls to him makes him hungrier: he attacks 25% faster for 3 s.

### B-Bomb (`BBombHero`): Legendary Tank, Science; ascends as Cobalt Meltdown

Everybody's sidekick, and now he's the size of a truck. He still asks if he can carry something.

- **Ultimate: Pick Up the Spare** (16.4 of 16.5). Curls up and bowls himself through the line: 3x attack to every enemy in place. He Taunts for 2 s, and whoever still stands is a spare: he rolls back through them for 2.2x.
  - *Look:* He folds up into the sheet's ball, takes a run-up and goes through them like ten pins: they really fly. A pause. Then he comes back for the ones that are left.
- **Passive: Duck and Cover** (17.1 of 18). When another hero drops below 40% HP, he curls up around it: for 4 s he takes every hit meant for it, and 30% less damage from them. At most once in 8 s for each hero.
- **Ascended ultimate: Contents Under Pressure** (18.3 of 18.5). He Taunts for 3 s and holds it in. Then he lets go: 4.3x attack to every enemy in place, and 0.35x more for every hit he took meanwhile (up to 2.1x more).
  - *Why:* The ascended sheet has him with both fists up in a ring of blue fire: he's about to go off. Better not hit him now.
  - *Look:* He swells up. The blue ring closes in on him, and every hit makes him rounder and the cracks brighter. Then all of the sheet's eruptions at once, the biggest one under him.
- **Ascended passive: + First Aid Kit** (20.5 of 21). The hero he covers also heals 4% of its max HP.

### Wonder Skroll Lieutenant (`WonderSkrollLieutenantHero`): Legendary Support, Cosmic; ascends as Skroll Field Marshal

Second in command of the Skroll Empire. He has the same four powers as his boss, and he does the paperwork too.

- **Ultimate: Knock, Knock** (16.8 of 16.5). Closes a force field round the enemies and knocks, once: the fist goes through it. 1.7x attack to every enemy in place, and they take 20% more damage (Armor break) for 6 s. Then the door's open: the next 2 attacks of every hero deal 50% more.
  - *Look:* The sheet's hexagon dome comes down over the line. His arm goes round it once, looking for the spot, and the burning fist goes through: the dome breaks into pieces over all of them.
- **Passive: Field Promotion** (23.2 of 22.5). A hero that fells an enemy is promoted on the spot: it deals 11% more damage until the wave ends, up to 33%.
- **Ascended ultimate: Twenty-One Fist Salute** (18.6 of 18.5). Seven volleys of three fists, 21 in all, each at a random enemy: 0.5x attack. Every hero stands a little straighter: 20% more damage (Might) for 7 s.
  - *Why:* The ascended sheet is fists: one, two, three at a time, with green fire behind them. Three at a time, seven times, is a proper military salute.
  - *Look:* He salutes. Fists in green fire go up behind him in threes and come down on the line, seven times, faster each time. The last three are burning, and as big as he is.
- **Ascended passive: + Danger Pay** (27.5 of 26.25). Each promotion also comes with 2 energy.

### Aberrant Cro (`AberrantCroHero`): Legendary Fighter, Science; ascends as Perfect Organism

Evolution takes millions of years. This one does it between two waves, and not always well.

- **Ultimate: Group Hug** (16.5 of 16.5). Winds its tentacles round every enemy in place and squeezes: 2.9x attack. For 4 s they're tied together: 15% of the damage one of them takes hits each of the others too.
  - *Look:* Tentacles come out of the ground behind the enemies, go round all of them and pull tight: they really slide together. The knot stays on them, and it glows with every hit.
- **Passive: Trial and Error** (17.7 of 18). At the start of each wave it grows something new, and keeps it: claws (7% more damage), sinews (attacks 7% faster) or hide (7% less damage taken). At random, up to two of each.
- **Ascended ultimate: Heart to Heart** (18.0 of 18.5). Takes its own heart out and throws it into the line. It beats three times, harder each time: 1.2x, 1.7x and 2.5x attack to every enemy in place. Then it comes home, and heals 15% of its max HP.
  - *Why:* The ascended sheet has a golden sun with claws round it. It's the light in its chest. It can take it out.
  - *Look:* The golden core leaves its chest and hangs over the enemies, with the claws round it. Every beat is a wave of gold light, bigger than the last one. The third one fills the sky. Then the heart flies back and it closes the door.
- **Ascended passive: + Good Genes** (21.3 of 21). It starts a battle with two of them already.

### Tyran (`TyranHero`): Legendary Support, Tech; ascends as Evergreen Caesar

The last emperor of an empire nobody remembers. He's 1,500 years old and doesn't look a day over 25. Ask him how. No, don't.

- **Ultimate: Undermined** (16.6 of 16.5). His drills have been under them for days. The ground gives way under every enemy in place: 1.8x attack, they're in the hole for 1 s (Stun), and they climb out 20% slower (Slow) for 4 s.
  - *Look:* He points down. The ground hums, and a row of rocks runs towards the enemies. Then the sheet's golden drills come up under every one of them, and they drop into the hole that's left.
- **Passive: Skincare Routine** (22.5 of 22.5). Every hero regenerates 0.6% of its max HP a second. What it doesn't need becomes a Shield, up to 8% of its max HP.
- **Ascended ultimate: Fountain of Youth** (18.3 of 18.5). The big drill breaks through to the spring. Geysers go up under every enemy in place: 2.4x attack. And it rains on the heroes: each heals 14% of its max HP, what it doesn't need becomes a Shield, and it attacks 15% faster (Haste) for 5 s.
  - *Why:* On the ascended sheet the drill has a fortress round it, and green light shoots out of the ground. He's found the spring.
  - *Look:* The drill fortress rises between the lines and goes down into the ground. A second of nothing. Then green geysers along the whole line, the tallest up to the sky, and it comes down on the heroes as soft green light.
- **Ascended passive: + Exfoliation** (25.9 of 26.25). Every 8 s it takes a debuff off the hero with the least HP.

### Red Centuri (`RedCenturiHero`): Legendary Range, Tech; ascends as Zero-Hour Centurion

Conqueror from another century, or the other way round. He's seen how this ends, and he can't keep it to himself.

- **Ultimate: Five Minutes Ago** (16.0 of 16.5). He fired these arrows five minutes ago, and they arrive now, from behind: 3.2x attack to every enemy in place. The attack each of them was about to make never happened: it has to start over.
  - *Look:* He just folds his arms. A red crosshair closes on every enemy, and one after the other the arrows come out of nowhere behind them. Only then does he raise his arm and fire.
- **Passive: Spoiler Alert** (16.9 of 18). He says who falls next: the enemy with the least HP. He goes after that one, and it takes 9% more damage from every hero until it falls. Then he was right: his next attack deals 40% more, and he names the next.
- **Ascended ultimate: Time's Up** (18.5 of 18.5). A clock as big as the sky opens over the line. Its hand goes round three times: 1.25x attack to every enemy in place each time. Then it stops, and so do they: Time stop for 1 s.
  - *Why:* The targets on the ascended sheet have hands and numbers: they're clocks. And they're all about to strike.
  - *Look:* The sheet's biggest dial fills the sky, and a beam of light is its hand: it sweeps over them once, twice, three times, faster each time. TICK. TOCK. Then everything's still, and the dial breaks.
- **Ascended passive: + Cliffhanger** (20.2 of 21). Each time he was right, the next attack of every other hero deals 12% more too.

## Batch S3-6: five Mythics

### Wonder Skroll (`WonderSkrollHero`): Mythic Fighter, Cosmic; ascends as Fourfold Emperor

Rock, fire, rubber and force fields. He stole all four powers, and he's better with them than the family he got them from. He says.

- **Ultimate: Knuckle Sandwich** (20.8 of 21). Both arms go round the line, one from each side: 2.5x attack to every enemy in place from the front, and 2.5x from the back. What's in between is Flattened for 3 s: it takes 15% more damage and attacks 15% slower.
  - *Look:* He stretches one arm along the ground and one through the sky, over all of them. The two rock fists, as big as he is, clap the whole line together, and they're flat.
- **Passive: The Right Tool** (26.9 of 24). One enemy left? Rock: he deals 45% more damage. More of them? Fire: each attack also hits every other enemy in place for 20%. Below half his HP? Force field: he takes 30% less damage.
- **Ascended ultimate: Four Against One** (24.0 of 24.5). All four powers. The arm: 1.3x attack to every enemy in place. The fire: 1.5x. Then the force field closes over them, so the rock fist can't get out again: it hits them twice, 2.6x each.
  - *Why:* On the ascended sheet one fist has everything round it at once: rock, fire, the purple arm and the force field.
  - *Look:* The arm sweeps them off their feet, the sheet's fire spiral walks through them, the blue dome slams down over the line. Then the fist with all four round it goes in, and the whole blast bounces back off the inside.
- **Ascended passive: + Spare Parts** (30.7 of 28). He heals 1.5% of his max HP every time he changes tools.

### Abom (`AbomHero`): Mythic Tank, Science; ascends as Living Catastrophe

He could have been Angry Hero. He tells everyone. He can't turn back either, and it's everybody's fault but his.

- **Ultimate: Temper Tantrum** (20.5 of 21). Lies down and pounds the ground with both fists: 6 blows in 3 s, each 0.75x attack to every enemy in place, and he Taunts. Every hit he takes meanwhile sets him off again: one more blow (up to 4 more).
  - *Look:* Left, right, left, right. Every blow has its own crater and its own green wave through the line, and he gets louder. When somebody hits him, he starts over.
- **Passive: Misery Loves Company** (22.7 of 24). When he's hurt, everybody's hurt: every enemy in place takes 12% of the damage he takes.
- **Ascended ultimate: Table Flip** (24.6 of 24.5). Gets his claws under the ground the enemies stand on and flips it over: 4.6x attack to every enemy in place, and they lie there for 1.2 s (Stun). Then the rest of it comes down on them: 1.2x.
  - *Why:* The ascended sheet has a whole slab of ground, cracked and glowing. He's lost, so he turns the table over.
  - *Look:* He digs in and heaves. The slab with the whole line on it goes up, stands on its edge, and turns over. Enemies, rocks and green light all over the sky. Then everything lands.
- **Ascended passive: + Nobody Asked** (26.6 of 28). Below half his HP it's 18%.

### Red Angry Hero (`RedAngryHeroHero`): Mythic Fighter, Science; ascends as Scorched General

He was a general with a famous mustache. Now he's red, he's huge, and the mustache is gone. Don't bring it up.

- **Ultimate: Drop and Give Me Twenty** (21.0 of 21). Drops on the line and gives them twenty: 20 punches down the line, one enemy after the other and over again, 1.05x attack each.
  - *Look:* He lands in the middle of them. Fists everywhere, orange streaks and stars, and a number counts to twenty over his head. The last one is the big one, with the sheet's eruption.
- **Passive: Don't Ask About the Mustache** (22.1 of 24). The first enemy to hit him has asked. He goes after that one and nobody else, with 40% more damage, until it falls. Then the next one to hit him has asked.
- **Ascended ultimate: Shock and Awe** (24.7 of 24.5). Shock: eruptions run through the line and the last one takes all of it: 5.2x attack to every enemy in place. One that stands alone gets three of them, 5.2x each. Awe: they stand there for 0.7 s (Stun), and deal 25% less damage (Weaken) for 3 s.
  - *Why:* The ascended sheet is one eruption after the other, each bigger than the last. A general has a name for that.
  - *Look:* Both fists into the ground. Fire goes up in front of him, then further, then under them, and then the sheet's two biggest eruptions over the whole line. When the smoke's gone they're still staring.
- **Ascended passive: + Cooling Off** (26.1 of 28). When the one that asked falls, he heals 5% of his max HP.

### Exudos (`ExudosHero`): Mythic Support, Mutant; ascends as Twilight Templar

He draws his strength from what others believe about him. He tells them what to believe.

- **Ultimate: Higher Ground** (21.0 of 21). Lifts every hero off the ground for 3.5 s: melee enemies can't reach them. And from up there they hit harder: 25% more damage (Might) for 4.5 s.
  - *Look:* He raises both hands. The sheet's purple rings open under every hero, and up they go, him too. The enemies swing at the air under their feet. Then he sets everyone down, gently.
- **Passive: Keep the Faith** (30.8 of 30). While nobody's faith has been tested this wave, every hero deals 6% more damage. Once a wave it catches a hero that would fall: every other hero gives it 8% of its own max HP, and it stands.
- **Ascended ultimate: Round Table** (24.5 of 24.5). A round shield for every hero: it takes damage worth 14% of its max HP, and the hero deals 20% more damage (Might) for 5 s. Then they come together as one table, and it falls on the enemies: 3.2x attack to every enemy in place.
  - *Why:* The ascended sheet has shields as round as a table, small ones and one that's huge. He used to be a knight.
  - *Look:* A purple disc snaps into place in front of every hero. When the time's up they fly together over the enemies, and there it is, the sheet's biggest shield, flat as a table and as wide as the line. He lets go of it.
- **Ascended passive: + Answered Prayer** (36.4 of 35). The one it catches also gets 25 energy.

### Mole Guy & Gaginto (`MoleGuyGagintoHero`): Mythic Tank, Skill; ascends as Kings of the Underworld

Gaginto is forty tons of monster. Mole Guy is the one who shouts. He can't see where they're going, and that has never stopped him.

- **Ultimate: Finders Keepers** (20.7 of 21). Gaginto rears up, and emeralds burst out of the ground under every enemy in place: 4.7x attack. He Taunts for 3 s, and Mole Guy keeps what they find: for every enemy they hit, every hero gets a Shield worth 3% of its max HP.
  - *Look:* Gaginto goes up on his hind legs, and the ground does the same: the sheet's emeralds, bigger and bigger down the line. A gem flies back from each of them to the heroes and breaks into a green shield.
- **Passive: Backseat Driver** (24.4 of 24). Every 4 s Mole Guy shouts an order, whichever comes to mind. BITE! 1.8x attack to the front enemy. STOMP! 0.6x to every enemy in place. DUCK! The next hit on them does nothing.
- **Ascended ultimate: Million-Year Nap** (24.6 of 24.5). Amber shoots up under the line and closes over every enemy in place: 3x attack, and they're stuck in it for 1.5 s (Stun). Then Mole Guy shouts, and Gaginto smashes all of it: 2.2x.
  - *Why:* The crystals on the ascended sheet are amber. Things that get stuck in amber stay in there for a while.
  - *Look:* Rocks with amber in them grow up the line, and golden light runs together round every enemy until they stand there like flies in a museum. Mole Guy points. Gaginto comes down on it, and the sheet's giant amber mountain blows apart.
- **Ascended passive: + No Indoor Voice** (29.8 of 28). Each order also Taunts every enemy for 1 s.

### How S3-5 and S3-6 were tested (2026-12-29)

- `tools/kits/verify_act3_heroes_s5.luau`: 44 checks, 0 failed. The older kit checks still pass (`verify_new_heroes.luau`: 171,
  `verify_act3_heroes.luau`: 35).
- `tools/battle/verify_new_heroes_modes.luau` with the 11, base and ascended, in every mode: 0 problems.
- All 22 ultimates watched in the TEST LAB with five enemies, and run with one and with three for errors.
- `tools/kits/verify_rarity.luau`: 15 misses, all a new StormMutant against a maxed Legendary Range hero. 12 are old
  (`NEW_HEROES.md`); Red Centuri has the same power as those four, so he adds 3.
- **On a stage in Studio's Edit mode** (the game's own fighters and scenes, without a battle): the ultimates whose words and
  pieces changed size, Shock and Awe on an enemy that stands alone, every passive's effect and all 11 ascension scenes. Fixed
  there: Red Centuri's crosshair and the burning ground under the one Red Angry Hero picked were smaller than the enemy and
  hardly showed; both now go round it.
- **Not looked at yet:** the passives in a real fight, and the arena screen.
- **Known:** B-Bomb's swelling and Exudos' lift both set the size and height of the same picture, so when they overlap he stands
  on the ground. Looks only.
- **Level 100 with three set teammates** (`tools/kits/balance_maxed.luau`, 24 fights for the waves and 8 for the boss; new, then
  ascended and +5: waves reached, seconds to beat a boss):

| Hero | New: wave | New: boss | Maxed: wave | Maxed: boss |
|---|---|---|---|---|
| B-Bomb | 92.4 | 94 | 94.2 | 90 |
| Other Legendary Tanks | 90.3 to 95.0 | 85 to 100 | 93.4 to 97.5 | 74 to 96 |
| Bladetooth | 90.8 | 105 | 94.3 | 76 |
| Aberrant Cro | 91.5 | 104 | 95.5 | 89 |
| Other Legendary Fighters | 90.6 to 92.2 | 86 to 107 | 92.3 to 94.8 | 70 to 97 |
| Red Centuri | 91.6 | 96 | 93.1 | 88 |
| Other Legendary Range | 90.0 to 92.6 | 78 to 96 | 92.2 to 94.3 | 64 to 89 |
| Tyran | 92.7 | 125 | 93.8 | 115 |
| Wonder Skroll Lieutenant | 91.3 | 110 | 92.5 | 99 |
| Other Legendary Supports | 91.0 to 93.8 | 124 to 131 | 93.3 to 94.4 | 111 to 124 |
| Abom | 94.5 | 91 | 98.8 | 85 |
| Mole Guy & Gaginto | 97.0 | 86 | 98.6 | 83 |
| Angry Hero (the other Mythic Tank) | 95.8 | 84 | 99.7 | 80 |
| Wonder Skroll | 94.7 | 77 | 97.4 | 66 |
| Red Angry Hero | 94.0 | 57 | 97.1 | 56 |
| Other Mythic Fighters | 94.4 to 94.7 | 77 to 87 | 95.8 to 96.2 | 77 to 85 |
| Exudos | 92.8 | 109 | 96.8 | 98 |
| Other Mythic Supports | 94.5 to 99.1 | 103 to 121 | 96.1 to 102.0 | 99 to 109 |

Red Angry Hero got weaker against a boss when he ascended (74 s, 53 s with +5 alone): all twenty punches land on an enemy that
stands alone, Shock and Awe hit it once. It hits one like that three times now. Four times made him the best World Boss
hero by far. Only the last hit stuns: a boss puts its special off with every Stun.
