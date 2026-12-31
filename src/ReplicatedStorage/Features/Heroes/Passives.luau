--!strict
-- What a hero's passive is made of, and the text the menus show for it. Every hero's planned passive
-- is in docs/KIT_PLAN.md; a hero gets its `passive` in HeroDefinitions with its kit batch
-- (docs/HERO_KITS.md). Gear pieces have passives made the same way (GearDefinitions, planned in
-- docs/GEAR_PLAN.md), and a hero runs its own and its pieces' side by side. The server runs them
-- (Server/Battle/PassiveRunner).
--
-- A passive is a list of blocks. Each block is a trigger (`on`), what the trigger needs (every Nth,
-- an HP share, seconds, once a wave...), an optional condition (`when`) and its effects. The text
-- comes from the numbers (describe), as an ultimate's does, so the text can't drift from the rule.
--
-- A hero's passive is fixed: its numbers don't change with level or grade (owner, 2026-12-12). A share
-- of attack grows only because attack does. Only ascension changes a passive, and `ascended` holds the
-- blocks it has then (one line added or one number raised). Nothing ascends yet. A gear piece's
-- passive scales with the piece's grade instead (Passives.scaled; docs/GEAR_PLAN.md, "The rules").
--
-- Example (Arrow Hero, Trick Arrows): every 5th shot deals 60% more and 30% of attack to every
-- other enemy in place:
--   { on = "Attack", every = 5, effects = {
--       { kind = "Mod", stat = "damage", value = 0.6 },
--       { kind = "Strike", to = "OthersInPlace", power = 0.3 } } }

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)

type StatusEffect = StatusEffects.Effect

-- When a block fires:
--   "Always": all the time (stats at the start of the battle, and modifiers while `when` holds).
--   "Attack": each normal attack, or `every` Nth (from the battle's first attack; `offset` says which
--     of the N: every 2 with offset 1 is the 1st, 3rd, 5th...), or with `first` the first attack each
--     wave. Its Mods change that attack's damage.
--   "EnemySpecial": an enemy casts its special, once per cast regardless of targets.
--   "Crit": a normal attack crits (every Nth crit with `every`, `once` "Wave": the first crit each wave). "Dodge": the hero dodges an
--     enemy's attack.
--   "Kill": an enemy falls to the hero's damage (`by` "Blow", the default) or one it hit this wave
--     (`by` "Hit"); with `every`, each Nth of them in the battle. "AnyKill": any enemy falls.
--   "AllyCrit": another hero's hit crits (at most once a `cooldown`). "TeamCrit": every Nth (`every`)
--     hit of any hero that crits, a moment after it. "Bowed": an enemy bows to the hero (Bow).
--   "Hit": an enemy's attack or special lands on the hero: each, every Nth (`every`), at most once a
--     `cooldown`, or the first each wave (`once` "Wave"). A Halve effect halves that hit.
--   "HpBelow": the first time each wave the hero's HP drops below `share`.
--   "AllyBelow": a hero (`others`: another hero) drops below `share`, once per hero each wave (`once`
--     "Wave") or at most once a `cooldown` for each hero.
--   "WaveStart", "BattleStart": the start of each wave, of a battle (BattleStart gives only energy).
--     With `laterWaves`, not the first wave the hero fights.
--   "Thaw": an enemy the hero froze thaws (its Freeze ran out).
--   "Timer": every `seconds`, while enemies are in place (it starts over each wave).
--   "OwnUltimate": the hero uses its ultimate. "AnyUltimate": any hero does (`others`: another hero).
--     Both fire before the ultimate's hits land.
--   "WouldFall": the hero (`anyHero`: any hero) would fall; `once` a wave or a battle.
--   "Fall": the hero falls: a Revive, `uses` times a battle (once if left out), or other effects
--     (Sapling's team Regen), each time unless `uses` is given.
export type Trigger =
	"Always"
	| "Attack"
	| "Crit"
	| "AllyCrit"
	| "TeamCrit"
	| "Bowed"
	| "Dodge"
	| "Kill"
	| "FirstContact"
	| "AnyKill"
	| "Hit"
	| "HpBelow"
	| "AllyFall"
	| "AllyBelow"
	| "Resist"
	| "WaveStart"
	| "BattleStart"
	| "Timer"
	| "OwnUltimate"
	| "AnyUltimate"
	| "EnemySpecial"
	| "WouldFall"
	| "Fall"
	| "Revived"
	| "Thaw"

-- What must hold for a block (or one effect) to work. All that are given must hold.
export type Condition = {
	-- The target (the enemy attacked or hit) has any of these effects.
	targetHas: { StatusEffect }?,
	-- The target has at least this many debuffs.
	targetDebuffs: number?,
	-- The target's HP is below this share.
	targetBelow: number?,
	-- The target is an elite or a boss.
	targetTough: boolean?,
	-- The target has at least this many doses (Dose).
	targetDoses: number?,
	-- The target has more max HP than the hero.
	targetBigger: boolean?,
	-- The hero hasn't hit this target yet this wave.
	firstHit: boolean?,
	-- The target is attacking another hero (Elektri's Unseen Blade). Alone, a hero never has it.
	targetBusy: boolean?,
	-- The hero's HP is below this share.
	selfBelow: number?,
	selfAbove: number?,
	-- The hero has any of these effects (Bosspin's ascended Heavyweight: while he Taunts).
	selfHas: { StatusEffect }?,
	-- The hero has none of these effects.
	selfLacks: { StatusEffect }?,
	-- The enemy attacking is ranged (for damage the hero or the team takes).
	attackerRanged: boolean?,
	specialHit: boolean?,
	ownStatus: boolean?,
	-- AnyKill: the enemy that fell had this effect.
	fallenHad: StatusEffect?,
	-- AnyKill: the enemy that fell is the one the hero is made of (MadeOf).
	madeOf: boolean?,
	-- Within this many seconds after the hero's own ultimate.
	afterUltimate: number?,
	afterFirstHit: number?,
	-- Within the first this many seconds of each wave.
	waveTime: number?,
	-- A roll (not for "Always" blocks).
	chance: number?,
}

-- The stats a Stat (at the start of the battle) or a Mod, Buff, Stack or Aura changes:
--   maxHp, attack, critChance (added), critDamage (crits deal this much more), lifesteal (added),
--   dodge, energy (charges energy faster), special (ultimate damage), attackSpeed;
--   damage (deals more), damageTaken (takes more; negative for less);
--   for auras also enemyDamage (enemies deal more; negative for less), enemyDamageTaken (enemies
--   take more), regen (a share of max HP healed each second) and reflect (a share of the damage an
--   enemy deals the hero sent back at it; the stronger of it and a Reflect effect counts).
export type Stat =
	"maxHp"
	| "attack"
	| "critChance"
	| "critDamage"
	| "lifesteal"
	| "dodge"
	| "energy"
	| "special"
	| "attackSpeed"
	| "damage"
	| "damageTaken"
	| "enemyDamage"
	| "enemyDamageTaken"
	| "regen"
	| "reflect"

-- Who an effect goes to.
--   Strike: "Target", "Behind" (the enemy behind the target), "AllBehind" (every enemy behind it),
--     "Second" (the enemy nearest the target), "Near" (the other enemies close to the target),
--     "AllInPlace", "OthersInPlace", "Random", "RandomOther", "LeastHp", "MostHp", "Front" (the enemy
--     at the front), "Back" (the enemy at the back), "Attacker", "AllEnemies" (every enemy on the
--     screen, also those still walking in: Tesseract Fragment's Blue Room).
--   Status, Heal, Energy, Cleanse: "Target", "Self", "Team", "Others" (every other hero),
--     "LeastHpHero", "Ally" (AllyBelow's hero), "Attacker", "Caster" (the hero using its ultimate),
--     "NotCaster", "Pair" (the hero and its team-up partner, TeamUps), "RandomEnemy", "AllEnemies",
--     and for a Status any of the Strike's enemies, or
--     "Struck": the enemies the block's Strike before it just hit (Hellene's blade and its wound).
--     "Strongest": the hero with the most attack, this one too (Vasp Hero's Alterations).
--   Aura: "Team" (the default), "LeastHpHero" (the hero with the least HP), "Below" (every hero
--     below `share`) or "Linked".
--   "Linked": the hero this one is linked to, the other living hero with the most attack (Quantum
--     Light's Entangled Light). When it falls the link goes to the next.
export type Who =
	"Target"
	| "Behind"
	| "AllBehind"
	| "Second"
	| "SecondOrTarget"
	| "Near"
	| "TwoNear"
	| "AllInPlace"
	| "OthersInPlace"
	| "Random"
	| "RandomOther"
	| "LeastHp"
	| "MostHp"
	| "Front"
	| "Back"
	| "Attacker"
	| "Self"
	| "Team"
	| "Others"
	| "LeastHpHero"
	| "Strongest"
	| "Ally"
	| "Caster"
	| "NotCaster"
	| "Pair"
	| "RandomEnemy"
	| "AllEnemies"
	| "Below"
	| "Struck"
	| "Linked"

-- What a block does:
--   "Stat": `stat` raised by `value` from the start of the battle ("Always" blocks without `when`).
--   "Mod": `stat` (damage, damageTaken, attackSpeed, dodge or critChance) changed by `value` while the block
--     holds; on an "Attack" block, for that attack. `scaling` "Unhit": `value` for each second the
--     hero isn't hit; "MissingHp": `value` for each share of HP missing (0.5 is 1% per 2% missing).
--     Up to `max`.
--   "Strike": `power` times attack to `to` (it can't miss or crit).
--   "Status": `effect` on `to`, for `seconds` at `strength` (the effect's usual ones if left out). With
--     `size` the fighter is drawn at that scale meanwhile.
--   "Heal": `share` of max HP to `to`. "Regen": the hero heals `share` of its max HP a second
--     ("Always" blocks; for the team use a regen Aura).
--   "Energy": `amount` to `to`.
--   "Stack": `stat` (damage, attackSpeed, damageTaken or energy) by `value` each time (a negative
--     `value` and `max` for less damage taken), up to `max`, until the wave
--     ends (`scope` "Wave"), the battle ends ("Battle") or the hero attacks a new target
--     ("Target"). With `team`, every hero gets it.
--   "Buff": `stat` (dodge, damage, damageTaken, attackSpeed or critChance) by `value` for `seconds`.
--   "Empower": the next `attacks` attacks deal `value` more.
--   "Charge": the hero's next attack that lands also does `effects`; with `attacks`, its next that many
--     do (charging again starts the count over).
--   "Crit": the attack is a crit. "Halve": the hit deals half damage, or `share` of it (0: none).
--   "Undying": the hero is left at 1 HP and gets Undying for `seconds`. "Restore": it's left at
--     `share` of its max HP instead, with `seconds` out of every enemy's reach for that long.
--   "Revive": the hero gets back up after `seconds` with `share` of its max HP.
--   "Curse": a random effect from `pool` on the target for `seconds`.
--   "Cleanse": ends `count` debuffs on `to`.
--   "Aura": `stat` by `value` for `to` while the hero stands.
--   "Immune": effects in `list` (or with `debuffs`, every debuff) don't touch the hero.
--   "HoldTime": effects in `list` last `value` times as long on the hero.
--   "Target": the hero always attacks the enemy with the least HP (`pick` "LeastHp") or the most
--     ("MostHp").
--   "Untargetable": enemies can't attack the hero while another hero stands.
--   "UltimateCrits": the hero's ultimate can crit.
--   "ShieldPower": the Shields the hero gives are `value` stronger.
--   "Stones": at each WaveStart the next of `stones` glows, in turn, and its effects (Auras and
--     Statuses) last the wave.
--   "Execute": an enemy the hero hits (an attack, its ultimate, its own passive's strikes; not damage
--     over time, Reflect, pets or gear) that is left below `share` of its max HP falls; not a boss.
--   "DespairStops": while the hero stands, an enemy in Despair can't charge its special at all (Despair
--     alone halves it).
--   "TakeShare": while the hero stands, it takes `value` of the damage an enemy's hit would do to
--     another hero, cut by its own defense (Red Protector's Father Figure).
--   "Trim": the target deals `value` less damage, more each time, up to `max`, until the wave ends. It's
--     no debuff: nothing takes it off (Barber's A Little Off the Top).
--   "Chill": chills the target. The `count`th chill freezes it for `seconds` and starts over; a boss
--     takes `power` times attack instead (Snow Tempest's Frostbite).
--   "Hinder": the target's special comes `seconds` later, never more than one full cooldown away (Whip
--     Hero's Left, Right). A hero in a duel has no special.
--   "Payout": `share` of all the HP this hero took from the enemy that fell (AnyKill) hits `to`. It's
--     the damage itself: nothing changes it (Yellowcoat's Return on Investment).
--   "Reload" ("Always" blocks): `count` attacks `value` faster, then no attacks for `seconds`, with
--     `share` less damage taken; each reload also does `effects` (Metal Monger).
--   "Late" ("Always" blocks): the damage the hero takes reaches it `seconds` later. "Forget": all of it
--     still on its way is gone, and if there was any, `effects` (Phantom's It Hasn't Hit Me Yet).
--   "Saw" ("Always" blocks): a saw stuck in the enemy `to` picks deals `power` times attack a second and
--     stays there until that enemy falls (Whirlgust's Left Running).
--   "CarryOver": the damage the enemy that fell (Kill) had no HP left for hits the next one in the line,
--     as it is (Cyclone Ripper's Carried Away).
--   "RunHot" ("Always" blocks): each attack costs the hero `share` of its max HP and deals `value` more. At
--     `low` HP that stops and it heals `regrow` of its max HP a second, until it's at `high`. `effects`
--     happen each time it stops (Aldich Kian's Runs Hot).
--   "Missile": goes up now and comes down `seconds` later on `to` for `power` times attack. With nobody in
--     place it waits, also into the next wave (Fire Force's Fire and Forget).
--   "Playback": the hardest hit the team has landed in the battle, on `to` again: the same damage, which
--     nothing changes, at most `value` times attack. With `share`, that much of it hits every other enemy
--     in place too (Klav).
--   "Dose": a dose for `to`: it deals `value` less damage for each, `count` doses at most, until it falls.
--     Then they pass to the enemy with the most HP, or wait for one (Radioactive Guy's Daily Dose).
--   "ShareCrit" ("Always" blocks): while the hero stands, every hero has `value` of each other hero's
--     crit chance on top of its own (Ezzkil Sten's Open Source).
--   "Dynamo" ("Always" blocks): every hit that lands in the battle, on anyone, is a turn. At `count`
--     turns, `power` times attack to every enemy in place, and it starts over; those hits don't turn it
--     (Red Dynamo's Nothing Wasted). A Restore with `turns`: 1% of max HP for every that many turns the
--     dynamo has, up to `share` (at least 1%), and it's empty.
--   "Grow": `value` more max HP (of what the hero began the battle with), and that much HP with it, up to
--     `max`, until the battle ends. The hero is drawn a little bigger each time (Titanium Guy).
--   "Bow" ("Always" blocks): an enemy whose HP drops below `share` bows, once: it's held (Stun) for
--     `seconds` and deals `value` less damage until it falls (Canto's Bow Down).
--   "Focus" ("Always" blocks): the hero deals `value` more damage, `less` less of it for every enemy in
--     place beyond the first (Living Beam's Undivided Attention).
--   "Sunrise" ("Always" blocks): each wave a sun climbs a step every `seconds`, `count` at most, and stays
--     up there. While the hero stands every hero takes `value` less damage for each step, and every
--     `seconds` it deals `power` times attack to every enemy in place (Sentri's Good Morning).
--   "Face" ("Always" blocks): each wave the hero wears the face of the next hero in the team, and gets what
--     `faces` has for that one's class: a Tank's takes that much less damage, a Fighter's deals more, a
--     Range hero's attacks faster, and with a Support's the hero with the least HP regenerates that share of
--     its max HP a second. Alone it wears its own (Morphique's Borrowed Face).
--   "Splinter": one breaks off and hits a random enemy for `power` times attack, and stays in the ground,
--     also in the next waves, `count` at most (Bokpai's Rough Edges). "Conduct": `power` times attack for
--     each splinter in the ground, in one hit on the enemy with the most HP.
--   "Feather": a feather (`amount` of them) stays in the target, `count` at most. When that enemy falls they
--     all move on to the next in line, for `power` times attack each, and stay in that one (Arkangel's Next
--     of Kin).
--   "MadeOf" ("Always" blocks): the hero takes `value` less damage from the enemy it attacked last, `share`
--     less if that's a boss (Absorbing Guy's Made of You).
--   "Scheme": every other hero that doesn't have its ultimate yet pays `amount` energy, and the one closest to
--     it gets `value`. That one also deals `strength` more damage for `seconds` (Rama Tit's Pyramid Scheme).
--   "HitCap" ("Always" blocks): no hit takes more than `share` of the hero's max HP. Damage over time
--     isn't a hit. Against a World Boss the share grows with the fight (Emerald Goliath's Built Different).
--   "Quiet" ("Always" blocks): every second since its last ultimate makes the next one `value` stronger, up to
--     `max` (Dark Bolt's Not a Word).
--   "Hush" ("Always" blocks): once every `seconds`, from the start of the battle, an enemy's special doesn't
--     happen (a boss's, while there's a boss). In a duel it's a rival's ultimate.
--   "Trophy" ("Always" blocks): the first enemy of each origin to fall (a boss when it has lost `share` of its
--     HP) goes on its wall for the battle. Every hero deals `value` more damage to that origin, whose hits are
--     never Strong and never leave a hero's Weak (Masteros's Trophy Room).
--   "Feed": the hero with the least HP (the one with the most attack, if nobody is hurt) heals `share` of its max HP
--     and gets Might at `strength` for `seconds` (Happy Homan's Nobody Skips Lunch).
export type EffectKind =
	"Stat"
	| "Mod"
	| "Strike"
	| "Stars"
	| "Overheat"
	| "SpendHp"
	| "Hide"
	| "Delay"
	| "BreakShield"
	| "Titan"
	| "Status"
	| "Heal"
	| "Regen"
	| "Energy"
	| "Stack"
	| "Buff"
	| "Empower"
	| "Charge"
	| "Crit"
	| "Mark"
	| "Wildfire"
	| "StormFront"
	| "Foresight"
	| "MirageGuard"
	| "BounceBack"
	| "AllyDodge"
	| "MirrorSigil"
	| "JetDodge"
	| "Halve"
	| "Undying"
	| "Restore"
	| "Revive"
	| "Afterimage"
	| "Curse"
	| "Cleanse"
	| "Aura"
	| "Immune"
	| "ShieldReflect"
	| "HoldTime"
	| "Target"
	| "Untargetable"
	| "UltimateCrits"
	| "ShieldPower"
	| "Stones"
	| "Execute"
	| "DespairStops"
	| "TakeShare"
	| "Trim"
	| "Chill"
	| "Hinder"
	| "Payout"
	| "Reload"
	| "Late"
	| "Forget"
	| "Saw"
	| "CarryOver"
	| "RunHot"
	| "Missile"
	| "Playback"
	| "Dose"
	| "ShareCrit"
	| "Dynamo"
	| "Grow"
	| "HitCap"
	| "Bow"
	| "Focus"
	| "Sunrise"
	| "Face"
	| "Splinter"
	| "Conduct"
	| "Feather"
	| "MadeOf"
	| "Scheme"
	| "Shelter"
	| "Promote"
	| "Spoiler"
	| "Tools"
	| "Misery"
	| "Grudge"
	| "Faith"
	| "Duck"
	| "Quiet"
	| "Hush"
	| "Trophy"
	| "Feed"

export type CurseOption = {
	effect: StatusEffect,
	strength: number?,
}

export type Stone = {
	name: string,
	effects: { Effect },
}

export type Effect = {
	cue: string?,
	wake: { seconds: number, strength: number }?,
	kind: EffectKind,
	stat: Stat?,
	value: number?,
	max: number?,
	scaling: ("Unhit" | "MissingHp" | "MissingSteps" | "Debuffs")?,
	to: Who?,
	power: number?,
	effect: StatusEffect?,
	seconds: number?,
	strength: number?,
	size: number?, -- Status: the scale the fighter is drawn at while it lasts.
	share: number?,
	amount: number?,
	attacks: number?,
	count: number?,
	low: number?, -- RunHot: the HP shares it stops at and starts again at, and what it heals a second.
	high: number?,
	regrow: number?,
	less: number?, -- Focus: how much less for each enemy beyond the first.
	decoy: string?, -- Afterimage: the gear piece that stands in for it (Decoy Duck), drawn beside the hero.
	turns: number?, -- Restore: the Dynamo turns each 1% of max HP costs.
	faces: { [string]: number }?, -- Face: what each class's face gives.
	-- A regen aura: what a hero doesn't need of it becomes a Shield, up to this share of its max HP.
	spill: number?,
	scope: ("Wave" | "Battle" | "Target")?,
	retain: number?, -- Fraction of a target stack kept on a switch.
	staticCharge: boolean?,
	refresh: boolean?, -- Refresh this effect's unused empowerment or charge on another proc.
	team: boolean?,
	effects: { Effect }?,
	pool: { CurseOption }?,
	list: { StatusEffect }?,
	debuffs: boolean?,
	pick: ("LeastHp" | "MostHp")?,
	stones: { Stone }?,
	when: Condition?,
}

-- One of a block's `options`: its name (the screen says it when it's the one) and what it does.
export type Option = {
	name: string,
	effects: { Effect },
}

export type Block = {
	on: Trigger,
	every: number?,
	offset: number?,
	first: boolean?,
	alsoFirst: boolean?,
	evenOnMiss: boolean?, -- Heat and HP costs apply on every swing.
	waveTicks: number?,
	laterWaves: boolean?,
	rebirthOnly: boolean?,
	seconds: number?,
	share: number?,
	cooldown: number?,
	once: ("Wave" | "Battle")?,
	anyHero: boolean?,
	others: boolean?,
	by: ("Blow" | "Hit" | "Ultimate")?,
	-- Fall: how many times a battle it works (once if left out).
	uses: number?,
	-- A name the text puts first ("Power (the 1st of every 6 attacks): ..."), and the screen says
	-- when it's loud, in place of the passive's name.
	label: string?,
	-- Whether the screen says the passive's name over the hero when it fires (the default goes by
	-- the trigger: see PassiveRunner).
	loud: boolean?,
	when: Condition?,
	-- AnyUltimate and WouldFall: only when it's the hero this one is linked to ("Linked").
	linked: boolean?,
	-- AnyUltimate: only when it's the hero whose face this one wears (Face).
	faced: boolean?,
	-- Each time the block fires, one of these also runs, before `effects`: a random one (Arrow
	-- Apprentice's trick arrows), or with `inTurn` the next one (Agent Sister's gadgets).
	options: { Option }?,
	inTurn: boolean?,
	-- With `options` of Stacks: how many of them the hero starts a battle with (Aberrant Cro's Good Genes).
	startWith: number?,
	effects: { Effect },
}

export type Passive = {
	name: string,
	blocks: { Block },
	-- The blocks once the hero ascends (nothing ascends yet).
	ascended: { Block }?,
}

local Passives = {}

local function number(value: number): string
	return string.format("%g", value)
end

-- A share as a percent: 0.015 is "1.5".
local function percent(share: number?): string
	return number(math.round((share or 0) * 1000) / 10)
end

local function ordinal(n: number): string
	local tens = n % 100
	local suffix = "th"
	if tens < 11 or tens > 13 then
		local last = n % 10
		suffix = if last == 1 then "st" elseif last == 2 then "nd" elseif last == 3 then "rd" else "th"
	end
	return `{n}{suffix}`
end

-- "a, b or c".
local function either(words: { string }, joiner: string): string
	if #words <= 1 then
		return words[1] or ""
	end
	return table.concat(words, ", ", 1, #words - 1) .. ` {joiner} ` .. words[#words]
end

-- How an enemy with the effect is called ("Burning enemies").
local ADJECTIVE: { [string]: string } = {
	Burn = "Burning",
	Poison = "Poisoned",
	Bleed = "Bleeding",
	Freeze = "Frozen",
	Stun = "Stunned",
	TimeStop = "Time stopped",
	Slow = "Slowed",
	Weaken = "Weakened",
	ArmorBreak = "Armor-broken",
	Blind = "Blinded",
	Confuse = "Confused",
	Seal = "Sealed",
	Despair = "Despairing",
	Moonless = "Moonless",
	Flattened = "Flattened",
}

local function adjective(effect: StatusEffect): string
	return ADJECTIVE[effect] or StatusEffects.DEFINITIONS[effect].name
end

local function effectNames(list: { StatusEffect }, joiner: string): string
	local names = {}
	for _, effect in list do
		table.insert(names, StatusEffects.DEFINITIONS[effect].name)
	end
	return either(names, joiner)
end

-- What a condition adds to the end of a sentence (" against Burning enemies").
local function describeCondition(when: Condition?): string
	if when == nil then
		return ""
	end
	local parts = {}
	if when.targetHas then
		local words = {}
		for _, effect in when.targetHas do
			table.insert(words, adjective(effect))
		end
		table.insert(parts, `against {either(words, "or")} enemies`)
	end
	if when.targetDebuffs then
		table.insert(parts, `against enemies with {when.targetDebuffs} or more debuffs`)
	end
	if when.targetBelow then
		table.insert(parts, `against enemies below {percent(when.targetBelow)}% HP`)
	end
	if when.targetTough then
		table.insert(parts, "against Elites and Bosses")
	end
	if when.targetBigger then
		table.insert(parts, "against enemies with more max HP")
	end
	if when.firstHit then
		table.insert(parts, "on the first hit on each enemy")
	end
	if when.targetBusy then
		table.insert(parts, "against enemies attacking another hero")
	end
	if when.selfAbove then
		table.insert(parts, `while above {percent(when.selfAbove)}% HP`)
	end
	if when.selfBelow then
		table.insert(parts, `while below {percent(when.selfBelow)}% HP`)
	end
	-- "while it Taunts" for a Taunt; "while it has Guard or Shield" for the others.
	if when.selfHas then
		local list = when.selfHas
		if #list == 1 and list[1] == "Taunt" then
			table.insert(parts, "while it Taunts")
		else
			table.insert(parts, `while it has {effectNames(list, "or")}`)
		end
	end
	if when.selfLacks then
		local list = when.selfLacks
		if #list == 1 and list[1] == "Taunt" then
			table.insert(parts, "while it doesn't Taunt")
		else
			table.insert(parts, `while it has no {effectNames(list, "or")}`)
		end
	end
	if when.specialHit then
		table.insert(parts, "from an enemy special")
	end
	if when.attackerRanged then
		table.insert(parts, "from ranged enemies")
	end
	if when.afterFirstHit then
		table.insert(parts, `for {number(when.afterFirstHit)}s after the first hit taken each wave`)
	end
	if when.afterUltimate then
		table.insert(parts, `for {number(when.afterUltimate)}s after its ultimate`)
	end
	if when.waveTime then
		table.insert(parts, `in the first {number(when.waveTime)}s of each wave`)
	end
	if #parts == 0 then
		return ""
	end
	return " " .. table.concat(parts, " ")
end

local STRIKE_WHO: { [string]: string } = {
	Target = "the target",
	Behind = "the enemy behind the target",
	AllBehind = "every enemy behind the target",
	Second = "a second enemy",
	SecondOrTarget = "the nearest other enemy, or the target again if alone",
	Near = "every other enemy near the target",
	TwoNear = "the two other enemies nearest the target",
	AllInPlace = "every enemy in place",
	OthersInPlace = "every other enemy in place",
	Random = "a random enemy",
	RandomOther = "another random enemy",
	LeastHp = "the enemy with the least HP",
	MostHp = "the enemy with the most HP",
	Front = "the enemy at the front",
	Back = "the enemy at the back",
	Attacker = "the attacker",
	AllEnemies = "every enemy on the screen",
}

local WHO: { [string]: string } = {
	Target = "the target",
	Self = "this hero",
	Team = "every hero",
	Others = "every other hero",
	LeastHpHero = "the hero with the least HP",
	Strongest = "the hero with the most attack",
	Ally = "that hero",
	Attacker = "the attacker",
	Caster = "that hero",
	NotCaster = "every other hero",
	Pair = "both heroes",
	RandomEnemy = "a random enemy",
	AllEnemies = "every enemy",
	Struck = "that enemy",
	Linked = "the linked hero",
}

local function who(to: Who?, default: Who): string
	return WHO[to or default] or STRIKE_WHO[to or default] or WHO[default]
end

-- "+30% damage", "takes 25% less damage" and so on.
local function describeStat(stat: Stat?, value: number): string
	local amount = percent(math.abs(value))
	local more = value >= 0
	if stat == "maxHp" then
		return `{if more then "+" else "-"}{amount}% max HP`
	elseif stat == "attack" then
		return `{if more then "+" else "-"}{amount}% attack`
	elseif stat == "critChance" then
		return `+{amount}% crit chance`
	elseif stat == "critDamage" then
		return `crits deal {amount}% more`
	elseif stat == "lifesteal" then
		return `heals {amount}% of the damage it deals`
	elseif stat == "dodge" then
		return `dodges {amount}% of attacks`
	elseif stat == "energy" then
		return `charges energy {amount}% faster`
	elseif stat == "special" then
		return `its ultimate deals {amount}% more`
	elseif stat == "attackSpeed" then
		return `attacks {amount}% {if more then "faster" else "slower"}`
	elseif stat == "damage" then
		return `deals {amount}% {if more then "more" else "less"} damage`
	elseif stat == "damageTaken" then
		return `takes {amount}% {if more then "more" else "less"} damage`
	elseif stat == "regen" then
		return `regenerates {amount}% of max HP a second`
	elseif stat == "reflect" then
		return `sends {amount}% of the damage it takes back at its attacker (Reflect)`
	end
	return ""
end

-- What an aura gives, with who gets it ("every hero deals 3% more damage").
local function describeAura(effect: Effect): string
	local value = effect.value or 0
	local amount = percent(math.abs(value))
	local more = value >= 0
	local stat = effect.stat
	if stat == "enemyDamage" then
		if effect.when and effect.when.specialHit then
			return `enemy specials deal {amount}% less damage to every hero`
		end
		local whom = if effect.when and effect.when.attackerRanged then "ranged enemies deal" else "every enemy deals"
		return `{whom} {amount}% {if more then "more" else "less"} damage to the heroes`
	elseif stat == "enemyDamageTaken" then
		local whom = if effect.when and effect.when.targetDebuffs
			then `enemies with {effect.when.targetDebuffs} or more debuffs`
			elseif effect.when and effect.when.targetDoses then `enemies with {effect.when.targetDoses} doses`
			else "every enemy"
		return `{whom} take {amount}% {if more then "more" else "less"} damage from every hero`
	end
	local to = effect.to or "Team"
	local whom = if to == "LeastHpHero"
		then "the hero with the least HP"
		elseif to == "Below" then `every hero below {percent(effect.share)}% HP`
		elseif to == "Linked" then "it's linked to the other hero with the most attack, who"
		else "every hero"
	if stat == "special" then
		return `{whom}'s ultimate deals {amount}% more`
	end
	local verb = describeStat(stat, value)
	-- "the hero with the least HP takes 20% less damage": the verb as it is, after the subject.
	return `{whom} {verb}`
end

local describeEffects: (effects: { Effect }) -> string
local describeEffect: (effect: Effect) -> string

-- A stone's effect in a few words ("heroes +9% damage", "enemies Blinded (misses 15% of attacks)").
local BRIEF_STAT: { [string]: string } = {
	damage = "damage",
	damageTaken = "damage taken",
	attackSpeed = "attack speed",
	energy = "energy charge",
	special = "ultimate damage",
}
local function briefStoneEffect(effect: Effect): string
	local value = effect.value or 0
	if effect.kind == "Aura" and (effect.to or "Team") == "Team" then
		if effect.stat == "regen" then
			return `heroes heal {percent(value)}% of max HP a second`
		end
		local stat = BRIEF_STAT[effect.stat or ""]
		if stat then
			return `heroes {if value >= 0 then "+" else "-"}{percent(math.abs(value))}% {stat}`
		end
	elseif effect.kind == "Status" and effect.to == "AllEnemies" and effect.effect then
		local status = effect.effect :: StatusEffect
		return `enemies {adjective(status)} ({StatusEffects.brief(status, effect.strength, true)})`
	end
	return describeEffect(effect)
end

function describeEffect(effect: Effect): string
	local kind = effect.kind
	local text = ""
	if kind == "Stat" or kind == "Mod" then
		local scaling = effect.scaling
		if scaling == "Unhit" then
			text =
				`deals {percent(effect.value)}% more damage for each second it isn't hit (up to {percent(effect.max)}%)`
		elseif scaling == "Debuffs" then
			text = `deals {percent(effect.value)}% more damage per debuff on the target (up to {effect.count})`
		elseif scaling == "MissingSteps" then
			text =
				`takes {percent(-(effect.value or 0))}% less damage per {percent(effect.share)}% of HP missing (up to {percent(
					-(effect.max or 0)
				)}%)`
		elseif scaling == "MissingHp" then
			text = `deals {percent((effect.value or 0) * 0.02)}% more damage for every 2% of HP missing (up to {percent(
				effect.max
			)}%)`
		else
			text = describeStat(effect.stat, effect.value or 0)
		end
	elseif kind == "Overheat" then
		text =
			`gains {percent(effect.value)}% attack speed up to {percent(effect.max)}%, then stops attacking for {effect.seconds}s and blasts its target for {percent(
				effect.power
			)}% of attack`
	elseif kind == "SpendHp" then
		text = `spends {percent(effect.share)}% of max HP (never below {percent(effect.value)}%)`
	elseif kind == "Hide" then
		text = `becomes untargetable for {effect.seconds}s`
	elseif kind == "Delay" then
		local aim = if effect.to then `marks {who(effect.to, "Target")}, then ` else ""
		text = `{aim}after {effect.seconds}s, {describeEffects(effect.effects or {})}`
	elseif kind == "BreakShield" then
		text = `removes Shields from {who(effect.to, "AllEnemies")}`
	elseif kind == "Stars" then
		text = `sets a star on the target. At {effect.count} stars they burst for {percent(effect.power)}% of attack`
	elseif kind == "Titan" then
		text =
			`grows for {effect.seconds}s, striking every other enemy in place for {percent(effect.power)}% of attack with each attack`
	elseif kind == "Strike" then
		text = `{percent(effect.power)}% of attack to {STRIKE_WHO[effect.to or "Target"]}`
	elseif kind == "Status" then
		local status = effect.effect :: StatusEffect
		local definition = StatusEffects.DEFINITIONS[status]
		local seconds = effect.seconds or definition.seconds
		local self = (effect.to or "Target") == "Self"
		-- "on every hero", or nothing for the hero itself ("gains Might ...").
		local on = if self then "" else ` on {who(effect.to, "Target")}`
		local gains = if self then "gains " else ""
		if status == "Shield" then
			text = `{gains}a Shield of {percent(effect.strength or definition.strength)}% of max HP{on}`
		elseif status == "Taunt" or status == "Seal" then
			text = `{if self then "Taunts" else definition.name .. on} for {number(seconds)}s`
		else
			local enemy = effect.to == nil
				or effect.to == "Target"
				or effect.to == "Attacker"
				or effect.to == "AllEnemies"
				or effect.to == "RandomEnemy"
				or effect.to == "Struck"
			local brief = StatusEffects.brief(status, effect.strength, enemy)
			local long = seconds >= 60
			text = `{gains}{definition.name} ({brief}){on}{if long then "" else ` for {number(seconds)}s`}`
		end
	elseif kind == "Heal" then
		local to = effect.to or "Self"
		text = if to == "Self"
			then `heals {percent(effect.share)}% of its max HP`
			else `heals {who(to, "Self")} {percent(effect.share)}% of max HP`
	elseif kind == "Regen" then
		text = `regenerates {percent(effect.share)}% of max HP a second`
	elseif kind == "Energy" then
		local to = effect.to or "Self"
		text = if to == "Self"
			then `+{number(effect.amount or 0)} energy`
			else `{who(to, "Self")} gets {number(effect.amount or 0)} energy`
	elseif kind == "Stack" then
		local whom = if effect.team then "every hero gets " else ""
		local scope = effect.scope or "Wave"
		local up = `up to {percent(math.abs(effect.max or 0))}%`
		local lasting = if scope == "Battle"
			then ` ({up}) until the battle ends`
			elseif scope == "Target" and effect.retain then ` on the same enemy ({up}). A new target keeps {percent(
				effect.retain
			)}% of the bonus`
			elseif scope == "Target" then ` on the same enemy ({up}; a new target starts over)`
			else ` ({up}) until the wave ends`
		local value = effect.value or 0
		if effect.stat == "damageTaken" then
			text = `{whom}{percent(math.abs(value))}% {if value < 0 then "less" else "more"} damage taken{lasting}`
		else
			local stat = if effect.stat == "attackSpeed"
				then "attack speed"
				elseif effect.stat == "energy" then "energy charge"
				else "damage"
			text = `{whom}+{percent(value)}% {stat}{lasting}`
		end
	elseif kind == "Buff" then
		text = `{describeStat(effect.stat, effect.value or 0)} for {number(effect.seconds or 0)}s`
	elseif kind == "Empower" then
		local attacks = effect.attacks or 1
		local whose = if effect.to and effect.to ~= "Self" then `{who(effect.to, "Self")}'s` else "its"
		text =
			`{whose} next {if attacks == 1 then "attack deals" else `{attacks} attacks deal`} {percent(effect.value)}% more`
	elseif kind == "Charge" then
		local attacks = effect.attacks or 1
		local when = if attacks == 1 then "its next attack" else `each of its next {attacks} attacks`
		text = `on {when}, {describeEffects(effect.effects or {})}`
	elseif kind == "Crit" then
		text = "it's a crit"
	elseif kind == "Wildfire" then
		text = "each Burning enemy ignites the next for 8% of attack per second for 3s"
	elseif kind == "StormFront" then
		text = "lightning hits a random enemy for 50% of attack"
	elseif kind == "Foresight" then
		text = "delays the next enemy special by 2s"
	elseif kind == "AllyDodge" then
		text = "that hero gains 40% dodge for 3s"
	elseif kind == "MirageGuard" then
		text = "an illusion takes the next hit for the lowest-health hero"
	elseif kind == "BounceBack" then
		text = "the first Stun or Freeze on any hero ends immediately"
	elseif kind == "MirrorSigil" then
		text = "half the first special hit on any hero goes back to the attacker"
	elseif kind == "JetDodge" then
		text = "dodges the first enemy special aimed at it this wave"
	elseif kind == "Mark" then
		text = `marks its target so the next hit by any hero deals {percent(effect.value)}% more damage`
	elseif kind == "Halve" then
		local share = effect.share or 0.5
		text = if share == 0
			then "that hit deals no damage"
			elseif share == 0.5 then "that hit deals half damage"
			else `that hit deals only {percent(share)}% of its damage`
	elseif kind == "Undying" then
		text = `it's left at 1 HP and can't drop below it for {number(effect.seconds or 0)}s (Undying)`
	elseif kind == "Restore" then
		text = if effect.turns
			then `its dynamo starts it up again: it's left with 1% of its max HP for every {effect.turns} turns (up to {percent(
				effect.share
			)}%), and the dynamo is empty`
			else `it's left at {percent(effect.share)}% HP instead`
		if effect.seconds then
			text ..= ` and no enemy can attack it for {number(effect.seconds)}s`
		end
		if effect.effects then
			text ..= ", " .. describeEffects(effect.effects)
		end
	elseif kind == "Afterimage" then
		text = if effect.decoy
			then "a decoy takes the next attack in its place"
			else "an afterimage takes the next attack in its place"
	elseif kind == "Revive" then
		text = `it gets back up {number(effect.seconds or 0)}s later with {percent(effect.share)}% HP`
	elseif kind == "Curse" then
		text =
			`a random curse on {who(effect.to, "Target")} for {number(effect.seconds or 0)}s: {Passives.describeCurses(
				effect.pool or {}
			)}`
	elseif kind == "Cleanse" then
		local count = effect.count or 1
		text = `ends {if count == 1 then "a debuff" else `{count} debuffs`} on {who(effect.to, "Self")}`
	elseif kind == "Aura" then
		text = describeAura(effect)
		if effect.spill then
			text ..= `. What it doesn't need of that becomes a Shield, up to {percent(effect.spill)}% of its max HP`
		end
	elseif kind == "ShieldReflect" then
		text = `reflects {percent(effect.value)}% of damage absorbed by its own Shield`
	elseif kind == "Immune" then
		if effect.debuffs then
			text = "debuffs can't touch it"
		else
			local words = {}
			for _, status in effect.list or {} do
				table.insert(words, if status == "Burn" then "Burned" else adjective(status))
			end
			text = `it can't be {either(words, "or")}`
		end
	elseif kind == "HoldTime" then
		local long = if effect.value == 0.5 then "half" else `{percent(effect.value)}% as`
		text = `{effectNames(effect.list or {}, "and")} on this hero last {long} as long`
	elseif kind == "Target" then
		text = `it always attacks the enemy with the {if effect.pick == "MostHp" then "most" else "least"} HP`
	elseif kind == "Untargetable" then
		text = "enemies can't target it while another hero stands"
	elseif kind == "UltimateCrits" then
		text = "its ultimate can crit"
	elseif kind == "ShieldPower" then
		text = `the Shields it gives are {percent(effect.value)}% stronger`
	elseif kind == "Execute" then
		text = `an enemy it hits below {percent(effect.share)}% HP is wiped out (not a Boss)`
	elseif kind == "DespairStops" then
		text = "while it stands, an enemy in Despair can't charge its special at all"
	elseif kind == "TakeShare" then
		text = `takes {percent(effect.value)}% of the damage enemies would deal to the other heroes`
	elseif kind == "Trim" then
		text =
			`its target deals {percent(effect.value)}% less damage (up to {percent(effect.max)}%) until the wave ends`
	elseif kind == "Chill" then
		text =
			`chills its target. The {ordinal(effect.count or 1)} chill freezes it for {number(effect.seconds or 0)}s and starts over (a Boss takes {percent(
				effect.power
			)}% of attack instead)`
	elseif kind == "Hinder" then
		text = `its target's special comes {number(effect.seconds or 0)}s later`
	elseif kind == "Payout" then
		text =
			`{percent(effect.share)}% of all the damage it dealt to that enemy hits {who(effect.to, "MostHp")}. If no enemy is left, it's added to the next one`
	elseif kind == "Reload" then
		text =
			`{effect.count} attacks {percent(effect.value)}% faster, then it reloads for {number(effect.seconds or 0)}s: no attacks, but it takes {percent(
				effect.share
			)}% less damage`
		if effect.effects then
			text ..= `. Each time it reloads, {describeEffects(effect.effects)}`
		end
	elseif kind == "Late" then
		text = `the damage it takes reaches it {number(effect.seconds or 0)}s late`
	elseif kind == "Forget" then
		text = "all the damage still on its way to it is gone"
		if effect.effects then
			text ..= `, and if there was any, {describeEffects(effect.effects)}`
		end
	elseif kind == "Saw" then
		text =
			`one of its saws stays in {who(effect.to, "MostHp")} for {percent(effect.power)}% of attack a second, and flies to the next when that one falls`
	elseif kind == "CarryOver" then
		text = "the damage it had no HP left for hits the next one"
	elseif kind == "RunHot" then
		text =
			`each attack burns {percent(effect.share)}% of its max HP and deals {percent(effect.value)}% more damage. At {percent(
				effect.low
			)}% HP the fire goes out: no extra damage, but it heals {percent(effect.regrow)}% of max HP a second until it's at {percent(
				effect.high
			)}%`
		if effect.effects then
			text ..= `. Each time the fire goes out, {describeEffects(effect.effects)}`
		end
	elseif kind == "Missile" then
		text = if (effect.seconds or 0) > 2
			then `sends a missile up. {number(effect.seconds or 0)}s later it hits {who(effect.to, "MostHp")} for {percent(
				effect.power
			)}% of attack, in the next wave too`
			else `a missile is already on its way to {who(effect.to, "MostHp")} ({percent(effect.power)}% of attack)`
	elseif kind == "Playback" then
		text =
			`the hardest hit the team has landed in this battle hits {who(effect.to, "MostHp")} again, for up to {percent(
				effect.value
			)}% of attack`
		if effect.share then
			text ..= `, and every other enemy in place for {percent(effect.share)}% of that`
		end
	elseif kind == "Dose" then
		text =
			`{who(effect.to, "Attacker")} gets a dose and deals {percent(effect.value)}% less damage for each (up to {percent(
				(effect.value or 0) * (effect.count or 1)
			)}%) until it falls. Then its doses pass to the enemy with the most HP`
	elseif kind == "ShareCrit" then
		text =
			`while it stands, every hero has {percent(effect.value)}% of each other hero's crit chance on top of its own`
	elseif kind == "Dynamo" then
		text = `every hit in the battle, on anyone, turns its dynamo. At {effect.count} turns it discharges: {percent(
			effect.power
		)}% of attack to every enemy in place`
	elseif kind == "Grow" then
		text = `it grows: {percent(effect.value)}% more max HP, up to {percent(effect.max)}%, until the battle ends`
	elseif kind == "HitCap" then
		text =
			`no hit can take more than {percent(effect.share)}% of its max HP. Against a World Boss this grows as the fight goes on`
	elseif kind == "Bow" then
		text = `the first time an enemy drops below {percent(effect.share)}% HP it bows: it's Stunned for {number(
			effect.seconds or 0
		)}s and deals {percent(effect.value)}% less damage until it falls`
	elseif kind == "Focus" then
		text =
			`it deals {percent(effect.value)}% more damage to a lone enemy, and {percent(effect.less)}% less than that for every other one in place`
	elseif kind == "Sunrise" then
		text =
			`each wave the sun comes up behind the team and climbs a step every {number(effect.seconds or 0)}s, {effect.count} at most. For each step every hero takes {percent(
				effect.value
			)}% less damage. Every {number(effect.seconds or 0)}s its light deals {percent(effect.power)}% of attack to every enemy in place`
	elseif kind == "Face" then
		local faces = effect.faces or {}
		text =
			`each wave it wears the face of the next hero in the team and does what that class does. A Tank's: it takes {percent(
				faces.Tank
			)}% less damage. A Fighter's: it deals {percent(faces.Fighter)}% more damage. A Range hero's: it attacks {percent(
				faces.Range
			)}% faster. A Support's: the hero with the least HP regenerates {percent(faces.Support)}% of max HP a second`
	elseif kind == "Splinter" then
		text =
			`a splinter breaks off, hits a random enemy for {percent(effect.power)}% of attack and stays in the ground (up to {effect.count})`
	elseif kind == "Conduct" then
		text = `lightning runs through the splinters in the ground and hits {who(effect.to, "MostHp")}: {percent(
			effect.power
		)}% of attack for each`
	elseif kind == "Feather" then
		text = if (effect.amount or 1) > 1
			then `{effect.amount} feathers are already in {who(effect.to, "Front")}`
			else `leaves a feather in its target, up to {effect.count}. When that enemy falls its feathers move on to the next one, for {percent(
				effect.power
			)}% of attack each, and stay in it`
	elseif kind == "MadeOf" then
		text =
			`it's made of the enemy it attacked last, and takes {percent(effect.value)}% less damage from it ({percent(
				effect.share
			)}% from a Boss)`
	elseif kind == "Scheme" then
		text =
			`every other hero whose ultimate isn't ready pays {number(effect.amount or 0)} energy, and the one closest to its ultimate gets {number(
				effect.value or 0
			)}`
		if effect.strength then
			text ..= `. That one also deals {percent(effect.strength)}% more damage for {number(effect.seconds or 0)}s`
		end
	elseif kind == "Shelter" then
		text =
			`it curls up around that hero: for {number(effect.seconds or 0)}s it takes every hit meant for it, and {percent(
				effect.value
			)}% less damage from them`
	elseif kind == "Promote" then
		text =
			`a hero that finishes an enemy is promoted on the spot: it deals {percent(effect.value)}% more damage until the wave ends (up to {percent(
				effect.max
			)}%)`
		if effect.amount then
			text ..= ` and gets {number(effect.amount)} energy`
		end
	elseif kind == "Spoiler" then
		text = `it names who falls next: the enemy with the least HP. It goes after that one, which takes {percent(
			effect.value
		)}% more damage from every hero until it falls. Then its next attack deals {percent(effect.strength)}% more`
		if effect.amount then
			text ..= `, and that of every other hero {percent(effect.amount)}%`
		end
	elseif kind == "Tools" then
		text =
			`one enemy left: rock, it deals {percent(effect.value)}% more damage. More of them: fire, each attack also hits every other enemy in place for {percent(
				effect.power
			)}% of attack. Below half its HP: a force field, it takes {percent(effect.share)}% less damage`
		if effect.regrow then
			text ..= `. It heals {percent(effect.regrow)}% of its max HP every time it changes`
		end
	elseif kind == "Misery" then
		text = `every enemy in place takes {percent(effect.share)}% of the damage it takes`
		if effect.max then
			text ..= ` ({percent(effect.max)}% while it's below half its HP)`
		end
	elseif kind == "Grudge" then
		text =
			`the first enemy to hit it has asked. It goes after that one and nobody else, with {percent(effect.value)}% more damage, until it falls. Then the next one to hit it has asked`
		if effect.share then
			text ..= `. When the one that asked falls, it heals {percent(effect.share)}% of its max HP`
		end
	elseif kind == "Faith" then
		text = `every other hero gives it {percent(effect.share)}% of its own max HP, and it stands`
		if effect.amount then
			text ..= `. It also gets {number(effect.amount)} energy`
		end
		text ..= `. Until that happens every hero deals {percent(effect.value)}% more damage`
	elseif kind == "Duck" then
		text = "the next hit on it does nothing"
	elseif kind == "Quiet" then
		text = `every second it keeps quiet makes its next ultimate {percent(effect.value)}% stronger, up to {percent(
			effect.max
		)}%`
	elseif kind == "Hush" then
		text =
			`once every {number(effect.seconds)}s, from the start of the battle, an enemy's special stops in its throat and doesn't happen (the boss's, if there's a boss)`
	elseif kind == "Trophy" then
		text =
			`the first enemy of each origin to fall goes up on its wall for the whole battle (a boss does when it has lost {percent(
				effect.share
			)}% of its HP). Against an origin on the wall every hero deals {percent(effect.value)}% more damage, its hits are never Strong and nobody's hits on it are Weak`
	elseif kind == "Feed" then
		text =
			`the hero with the least HP gets a burger (the one with the most attack, if nobody is hurt): it heals {percent(
				effect.share
			)}% of max HP and gives {percent(effect.strength)}% more damage for {number(effect.seconds or 0)}s (Might)`
	elseif kind == "Stones" then
		local names = {}
		for _, stone in effect.stones or {} do
			local parts = {}
			for _, inside in stone.effects do
				table.insert(parts, briefStoneEffect(inside))
			end
			-- "Power: heroes +9% damage" (Gauntlet Titan's six stones fit the ultimate card).
			local short = string.gsub(stone.name, " Stone$", "")
			table.insert(names, `{short}: {table.concat(parts, ", ")}`)
		end
		text = `the next stone glows, in turn, for the wave. {table.concat(names, ". ")}`
	end
	-- An effect's own condition (Agent Hero's extra damage against held enemies).
	if kind ~= "Aura" then
		text ..= describeCondition(effect.when)
	end
	if effect.wake then
		text ..= ", then Weakened 10% for 3s when it wakes"
	end
	return text
end

-- Whether two effects are the same hit (three random shots say "..., 3 times").
local function sameStrike(a: Effect?, b: Effect?): boolean
	return a ~= nil
		and b ~= nil
		and a.kind == "Strike"
		and b.kind == "Strike"
		and a.to == b.to
		and a.power == b.power
		and a.when == nil
		and b.when == nil
end

-- Strikes that reach more than one enemy: an effect on the enemies they "Struck" goes on each one hit.
local MANY_STRUCK: { [string]: boolean } = {
	AllInPlace = true,
	OthersInPlace = true,
	AllBehind = true,
	Near = true,
	TwoNear = true,
	AllEnemies = true,
}

describeEffects = function(effects: { Effect }): string
	local parts = {}
	local repeats = 0
	local lastStrike: Effect? = nil
	for index, effect in effects do
		if effect.kind == "Strike" then
			lastStrike = effect
		end
		if sameStrike(effect, effects[index + 1]) then
			repeats += 1
			continue
		end
		if repeats > 0 then
			table.insert(parts, `{describeEffect(effect)}, {repeats + 1} times`)
			repeats = 0
			continue
		end
		local before = effects[index - 1]
		local text = if before
				and effect.kind == "Mod"
				and before.kind == "Mod"
				and effect.stat == before.stat
				and effect.when
				and not before.when
			-- Agent Hero: "deals 80% more damage, and another 80% against Stunned... enemies".
			then `another {percent(effect.value)}%{describeCondition(effect.when)}`
			else describeEffect(effect)
		if effect.kind == "Status" and effect.to == "Struck" and lastStrike and MANY_STRUCK[lastStrike.to or ""] then
			text = string.gsub(text, " on that enemy", " on each enemy hit")
		end
		if text ~= "" then
			table.insert(parts, text)
		end
	end
	return either(parts, "and")
end

-- How a block starts its sentence ("Every 5th attack"), nil for "Always".
local function describeTrigger(block: Block): string?
	local on = block.on
	local every = block.every or 1
	if on == "FirstContact" then
		return "On the first hit against each enemy"
	elseif on == "Attack" then
		if block.alsoFirst then
			return `Its first attack each wave and every {ordinal(every)} attack`
		end
		if block.first then
			return "Its first attack each wave"
		elseif every == 2 and block.offset == 1 then
			return "Every other attack, from the first"
		elseif every == 2 and block.offset ~= nil then
			return "Every other attack, from the second"
		elseif block.offset ~= nil and every > 2 then
			-- A wheel of blocks, one each attack in turn (Infinity Mad Robot's gems).
			return `The {ordinal(block.offset)} of every {every} attacks`
		elseif every <= 1 then
			return "Each attack"
		end
		return `Every {ordinal(every)} attack`
	elseif on == "EnemySpecial" then
		return "When an enemy uses its special"
	elseif on == "Crit" then
		if block.every then
			return `Every {ordinal(block.every)} crit`
		end
		return if block.once == "Wave" then "Its first crit each wave" else "Each crit"
	elseif on == "AllyCrit" then
		local limit = if block.cooldown then ` (at most once every {number(block.cooldown)}s)` else ""
		return `When another hero lands a crit{limit}`
	elseif on == "TeamCrit" then
		return `Every {ordinal(every)} crit the team lands`
	elseif on == "Bowed" then
		return "When an enemy bows"
	elseif on == "Dodge" then
		return "After it dodges"
	elseif on == "Kill" then
		if block.by == "Ultimate" then
			return "When its ultimate finishes an enemy"
		end
		if every > 1 then
			return `Every {ordinal(every)} enemy it finishes`
		end
		return if block.by == "Hit" then "When an enemy it hit falls" else "Each enemy it finishes"
	elseif on == "AnyKill" then
		if block.when and block.when.madeOf then
			return "When the enemy it's made of falls"
		end
		if block.when and block.when.ownStatus and block.when.fallenHad == "Slow" then
			return "When an enemy it Slowed falls"
		end
		local had = block.when and block.when.fallenHad
		return if had then `When a {adjective(had)} enemy falls` else "When any enemy falls"
	elseif on == "Hit" then
		if every > 1 then
			return `Every {ordinal(every)} hit it takes`
		elseif block.once == "Wave" then
			return "The first time it's hit each wave"
		elseif block.cooldown then
			local gap = if block.cooldown == 1 then "a second" else `every {number(block.cooldown)}s`
			return `When it's hit (at most once {gap})`
		end
		return "When it's hit"
	elseif on == "HpBelow" then
		return `The first time each wave its HP drops below {percent(block.share)}%`
	elseif on == "Resist" then
		return "When immunity stops an effect"
	elseif on == "AllyBelow" then
		local whom = if block.others then "another hero" else "a hero"
		local limit = if block.cooldown
			then ` (once every {number(block.cooldown)}s for each hero)`
			elseif block.once == "Wave" then " (once each wave)"
			else " (once per hero each wave)"
		return `When {whom} drops below {percent(block.share)}% HP{limit}`
	elseif on == "WaveStart" then
		return if block.laterWaves then "Each wave after the first" else "At the start of each wave"
	elseif on == "Thaw" then
		return "When an enemy it froze thaws"
	elseif on == "BattleStart" then
		return "At the start of a battle"
	elseif on == "AllyFall" then
		return "When another hero falls"
	elseif on == "Timer" then
		if block.waveTicks then
			return "Each second for the first 5s of every wave"
		end
		return `Every {number(block.seconds or 0)}s`
	elseif on == "OwnUltimate" then
		return "Each time it uses its ultimate"
	elseif on == "AnyUltimate" then
		if block.linked then
			return "When the linked hero uses its ultimate"
		elseif block.faced then
			return "When the hero whose face it wears uses its ultimate"
		end
		return if block.others then "When another hero uses its ultimate" else "When any hero uses its ultimate"
	elseif on == "WouldFall" then
		local once = if block.once == "Battle" then "Once a battle" else "Once a wave"
		local whom = if block.linked then "the linked hero" elseif block.anyHero then "a hero" else "it"
		return `{once}, when {whom} would fall`
	elseif on == "Revived" then
		if block.rebirthOnly then
			return "When Rebirth brings it back"
		end
		return "Each time it gets back up"
	elseif on == "Fall" then
		local revives = false
		for _, effect in block.effects do
			revives = revives or effect.kind == "Revive"
		end
		if not revives and block.uses == nil then
			return "When it falls"
		end
		local uses = block.uses or 1
		local times = if uses == 1 then "Once" elseif uses == 2 then "Twice" else `{uses} times`
		return `{times} a battle, when it falls`
	end
	return nil
end

local function capitalize(text: string): string
	return string.upper(string.sub(text, 1, 1)) .. string.sub(text, 2)
end

-- A block's options: "in turn: flashbang (...), then shock disc (...)", or "at random: ... or ...".
local function describeOptions(block: Block): string
	local names = {}
	for _, option in block.options or {} do
		table.insert(names, `{option.name} ({describeEffects(option.effects)})`)
	end
	if block.startWith then
		return `at random, {either(names, "or")}. It starts a battle with {block.startWith} of them already`
	end
	return if block.inTurn then `in turn, {table.concat(names, ", then ")}` else `at random, {either(names, "or")}`
end

-- One block as a sentence.
function Passives.describeBlock(block: Block): string
	local lead = describeTrigger(block)
	local when = block.when
	local condition = ""
	-- Each attack on an enemy it hasn't hit yet: "Its first attack on each enemy".
	local firstOnEach = block.on == "Attack" and (block.every or 1) <= 1 and not block.first and when and when.firstHit
	if firstOnEach then
		lead = "Its first attack on each enemy"
	end
	if when then
		-- AnyKill's fallenHad is in the lead already; a chance goes after the lead.
		local rest = table.clone(when)
		rest.fallenHad = nil
		rest.chance = nil
		if firstOnEach then
			rest.firstHit = nil
		end
		condition = describeCondition(rest)
		if when.chance and lead then
			lead ..= ` ({percent(when.chance)}% chance)`
		end
	end
	local effects = describeEffects(block.effects)
	if block.options then
		local options = describeOptions(block)
		effects = if effects == "" then options else `{options}, and {effects}`
	end
	local label = block.label
	if label then
		-- "Power (the 1st of every 6 attacks): ...", or "Annihilate: ..." for an "Always" block.
		if lead then
			return `{label} ({string.lower(string.sub(lead, 1, 1))}{string.sub(lead, 2)}{condition}): {effects}`
		end
		return `{label}: {effects}{condition}`
	end
	if lead then
		return `{lead}{condition}: {effects}`
	end
	return capitalize(effects .. condition)
end

-- The effects a gear piece's grade scales, and the number in each it scales.
local SCALED: { [string]: { string } } = {
	Stat = { "value" },
	Mod = { "value", "max" },
	Strike = { "power" },
	Stars = { "power" },
	Overheat = { "value", "max", "power" },
	Titan = { "power" },
	Revive = { "share" },
	Status = { "strength" },
	Heal = { "share" },
	Regen = { "share" },
	Energy = { "amount" },
	Stack = { "value", "max" },
	Buff = { "value" },
	Empower = { "value" },
	Aura = { "value" },
	Restore = { "share" },
	Grow = { "value", "max" },
	-- (A chill's freeze is a hold, so its length scales too.)
	Chill = { "power", "seconds" },
}

local function scaledEffects(effects: { Effect }, strength: number): { Effect }
	local list = {}
	for _, effect in effects do
		local copy = table.clone(effect)
		for _, field in SCALED[effect.kind] or {} do
			local value = (copy :: any)[field]
			if type(value) == "number" then
				(copy :: any)[field] = value * strength
			end
		end
		if effect.kind == "Status" and effect.effect then
			local definition = StatusEffects.DEFINITIONS[effect.effect]
			-- A hold (Stun, Freeze, Seal) has no size: its length is what scales.
			if definition.strength == 0 and not definition.buff then
				copy.seconds = (effect.seconds or definition.seconds) * strength
			elseif effect.strength == nil then
				copy.strength = definition.strength * strength
			end
		end
		if effect.effects then
			copy.effects = scaledEffects(effect.effects, strength)
		end
		if effect.pool then
			local pool = {}
			for _, option in effect.pool do
				local definition = StatusEffects.DEFINITIONS[option.effect]
				table.insert(
					pool,
					{ effect = option.effect, strength = (option.strength or definition.strength) * strength }
				)
			end
			copy.pool = pool
		end
		table.insert(list, copy)
	end
	return list
end

-- A gear piece's passive at its grade (`strength`, GearStats.strength: 0.5 to 1). Its strengths scale:
-- damage, heals, shields, energy, an effect's size and a hold's length. Counts, HP shares, seconds and
-- once-a-wave limits don't (docs/GEAR_PLAN.md, "The rules"). A new passive; the one given is untouched.
function Passives.scaled(passive: Passive, strength: number): Passive
	local blocks = {}
	for _, block in passive.blocks do
		local copy = table.clone(block)
		copy.effects = scaledEffects(block.effects, strength)
		if block.options then
			local options = {}
			for _, option in block.options do
				table.insert(options, { name = option.name, effects = scaledEffects(option.effects, strength) })
			end
			copy.options = options
		end
		table.insert(blocks, copy)
	end
	return { name = passive.name, blocks = blocks }
end

-- A gear piece's ability's effects at its grade (GearDefinitions.Ability), as `scaled` does a
-- passive's. A new list; the one given is untouched.
function Passives.scaledEffects(effects: { Effect }, strength: number): { Effect }
	return scaledEffects(effects, strength)
end

-- A gear piece's ability's effects as the menus show them ("180% of attack to the enemy at the front,
-- ...").
function Passives.describeEffects(effects: { Effect }): string
	return capitalize(describeEffects(effects)) .. "."
end

-- Use the same names and strengths for both of Red Witch's curse lists.
function Passives.describeCurses(pool: { CurseOption }): string
	local list = {}
	for _, option in pool do
		local definition = StatusEffects.DEFINITIONS[option.effect]
		local strength = option.strength or definition.strength
		table.insert(list, if strength > 0 then `{definition.name} {percent(strength)}%` else definition.name)
	end
	return either(list, "or")
end

-- The whole passive as the menus show it, its ascended blocks if `ascended`.
function Passives.describe(passive: Passive, ascended: boolean?): string
	local blocks = if ascended and passive.ascended then passive.ascended else passive.blocks
	local sentences = {}
	for _, block in blocks do
		table.insert(sentences, Passives.describeBlock(block))
	end
	return table.concat(sentences, ". ") .. "."
end

return Passives
