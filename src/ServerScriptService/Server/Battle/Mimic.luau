--!strict
-- Project an allied cast onto Grand Mimic's attack. Budget the enemy-facing
-- parts only, using the reference formation and prices in tools/kits/price.py.
local Features = game:GetService("ReplicatedStorage").Features
local Definitions = require(Features.Heroes.HeroDefinitions)
local Status = require(Features.Battle.StatusEffects)
local prices: { [string]: number } = require(script.Parent.KitLabData).ENEMY :: any
type Ultimate = Definitions.Ultimate
local Mimic = {}
local BUDGET = 16.5
local LINE, SCREEN = 3, 3.3
-- The attacks a team of one hero of each class makes a second (tools/kits/kits_new_heroes_n3.py).
local TEAM_ATTACKS = 3.51
-- A Wall Tank's max HP as so many times his attack, for damage by max HP (kits_new_heroes_n6.py).
local WALL_HP = 35

local function price(effect: string, strength: number, focus: boolean): number
	if effect == "Confuse" then
		return prices.Blind * strength * 1.3
	end
	local armor = prices.ArmorBreak * (if focus then 1.5 else 1)
	if effect == "Stun" or effect == "Freeze" then
		return prices.Hold
	elseif effect == "TimeStop" then
		return prices.Hold + strength * armor
	elseif effect == "Flattened" then
		return strength * (armor + prices.Slow)
	elseif effect == "Seal" then
		return prices.Seal
	elseif effect == "Despair" then
		return strength * prices.Despair + prices.Seal / 2
	elseif effect == "ArmorBreak" or effect == "Moonless" then
		return strength * prices[effect] * (if focus then 1.5 else 1)
	end
	return strength * (prices[effect] or 0)
end

local function weights(u: Ultimate): (number, number)
	local shape, h = u.shape, u.hits or 1
	if shape == "None" then
		return 0, 0
	elseif shape == "One" then
		return if u.splash then LINE else 1, 1
	elseif shape == "Focus" then
		return 1, h
	elseif shape == "Weakest" then
		return math.min(h, LINE), h * 0.95
	elseif shape == "Random" then
		return math.min(h, LINE), h * 0.9
	elseif shape == "Sweep" then
		return math.min(h, LINE), h
	elseif shape == "Passes" then
		return LINE, LINE * h
	elseif shape == "Rings" then
		return math.min(LINE, h), h * (h + 1) / 2
	elseif shape == "Ends" or shape == "FirstTwo" then
		return 2, 2
	elseif shape == "CountIn" then
		return LINE, h * (h + 1) / 2
	elseif shape == "Doubling" then
		return LINE, 2 ^ h - 1
	elseif shape == "Screen" then
		return SCREEN, SCREEN * h
	end
	return LINE, LINE
end

-- Keep the source immutable. Allocate fresh tables for every nested value
-- whose power or duration changes. Only allow hostile fields through.
function Mimic.copy(u: Ultimate): Ultimate?
	local flock = u.wingmen
	if flock then
		-- The Wingmen's dives and their flight, all at once.
		u = table.clone(u)
		u.wingmen = nil
		u.shape = "Random"
		u.hits = flock.birds * flock.seconds
		u.power = flock.power
		u.burstPower = flock.finish
	end
	-- Batch N3's lasting ultimates, all at once too (tools/kits/kits_new_heroes_n3.py has their usual counts).
	local later, escort, swat, inside = u.delayedBlast, u.escort, u.swat, u.inside
	if later and (escort or later.swell or later.snap) then
		u = table.clone(u)
		u.delayedBlast = nil
		if escort then
			u.escort = nil
			u.shape = "Random"
			u.hits = 10
			u.power = TEAM_ATTACKS * escort.seconds * escort.power / 10
			u.burstPower = later.power
		else
			local swell = later.swell
			u.shape = "InPlace"
			u.power = later.power
				+ (if swell then math.min(swell.max, TEAM_ATTACKS * later.seconds * swell.perHit) else 0)
		end
	elseif swat then
		u = table.clone(u)
		u.swat = nil
		u.shape = "Random"
		u.hits = 4
		u.power = swat.power
	elseif inside then
		u = table.clone(u)
		u.inside = nil
		u.shape = "Focus"
		u.pick = "MostHp"
		u.lockTarget = true
		u.hits = inside.stings
		u.power = inside.power
		u.burstPower = inside.splash
		u.finisher = { pick = "MostHp", power = inside.burst }
	end
	-- And batch N4's (tools/kits/kits_new_heroes_n4.py).
	local solos, duds, grab, double, storm = u.solos, u.duds, u.grab, u.double, u.landfall
	if solos and later then
		u = table.clone(u)
		u.solos, u.delayedBlast = nil, nil
		u.shape = "Random"
		u.hits = 4
		u.power = solos.power
		u.burstPower = later.power
	elseif duds then
		u = table.clone(u)
		u.duds = nil
		u.burstPower = duds.power
	elseif grab then
		u = table.clone(u)
		u.grab = nil
		u.shape = "One"
		u.pick = "MostHp"
		u.power = grab.power
		u.splash = grab.splash
		u.hold = "Stun"
		u.holdTo = "FirstHit"
		u.seconds = grab.seconds
	elseif double and later then
		u = table.clone(u)
		u.double, u.delayedBlast = nil, nil
		u.shape = "Focus"
		u.pick = "Back"
		u.hits = double.seconds
		u.power = 1
		u.burstPower = later.power
	elseif storm then
		u = table.clone(u)
		u.landfall = nil
		u.shape = "Passes"
		u.hits = storm.cuts
		u.power = storm.power
		u.burstPower = storm.crash + math.min(storm.max, storm.each * (LINE - 1))
	end
	-- And batch N5's (tools/kits/kits_new_heroes_n5.py).
	local fuel, blaze, shots, replay, song = u.fuel, u.blaze, u.firstShots, u.replay, u.beats
	if fuel then
		-- About 60% of his HP left as he casts it.
		u = table.clone(u)
		u.fuel = nil
		u.power += math.min(fuel.max, 6 * fuel.each)
	elseif blaze then
		u = table.clone(u)
		u.blaze = nil
		u.shape = "Passes"
		u.hits = blaze.runs
		u.burstPower = u.power
		u.power = blaze.power
	elseif shots and later then
		u = table.clone(u)
		u.firstShots, u.delayedBlast = nil, nil
		u.shape = "Random"
		u.hits = 10
		u.power = shots.power
		u.burstPower = later.power
	elseif replay then
		u = table.clone(u)
		u.replay = nil
		u.shape = "Focus"
		u.pick = "MostHp"
		u.hits = replay.hits
		u.burstPower = u.power
		u.power = replay.max
	elseif song and later then
		u = table.clone(u)
		u.beats, u.delayedBlast = nil, nil
		u.shape = "Passes"
		u.hits = song.count
		u.power = song.power
		u.burstPower = later.power
	elseif later and later.calls then
		-- (He has no missiles in the air to call.)
		u = table.clone(u)
		u.delayedBlast = nil
		u.shape = "InPlace"
		u.power = later.power
	end
	-- And batch N6's (tools/kits/kits_new_heroes_n6.py). Shared Drive and Zero-Day are their hits.
	local dark, wheel, flop, wall = u.blackout, u.wheel, u.flop, u.wall
	if dark and later then
		u = table.clone(u)
		u.blackout, u.delayedBlast = nil, nil
		u.shape = "Sweep"
		u.hits = dark.count
		u.power = dark.power
		u.hold = "Stun"
		u.seconds = dark.every
		u.burstPower = later.power
	elseif wheel then
		u = table.clone(u)
		u.wheel = nil
		u.shape = "Passes"
		u.hits = wheel.passes
		u.power = wheel.power
	elseif flop then
		u = table.clone(u)
		u.flop = nil
		u.shape = "InPlace"
		u.power = WALL_HP * flop.share
		u.hold = "Stun"
		u.seconds = flop.stun
	elseif wall then
		u = table.clone(u)
		u.wall = nil
		u.shape = "InPlace"
		u.power = WALL_HP * wall.share + wall.power
	end
	-- And batch N7's (tools/kits/kits_new_heroes_n7.py).
	local loan, giveTake, pierce, rows = u.loan, u.giveTake, u.pierce, u.rows
	if loan then
		u = table.clone(u)
		u.loan = nil
		u.shape = "Sweep"
		u.hits = loan.rings
		u.power = loan.power
	elseif giveTake and later then
		u = table.clone(u)
		u.giveTake, u.delayedBlast = nil, nil
		u.shape = "Screen"
		u.power = later.power
	elseif pierce then
		u = table.clone(u)
		u.pierce = nil
		u.shape = "One"
		u.pick = "Front"
		u.power = pierce.power
	elseif rows and later then
		u = table.clone(u)
		u.rows, u.delayedBlast = nil, nil
		u.shape = "Screen"
		u.power = later.power / SCREEN + rows.power
	elseif later and later.noon then
		u = table.clone(u)
		u.delayedBlast = nil
		u.shape = "Screen"
		u.power = later.power
	end
	-- And Story Act 3's (tools/kits/kits_act3_s4.py), who bring no splinters of his own.
	local accuse, crystals, crystal, even, fleet = u.accuse, u.crystals, u.monolith, u.equalize, u.fleet
	later = u.delayedBlast
	if accuse then
		u = table.clone(u)
		u.accuse = nil
		if accuse.at == "MostHp" then
			-- The two others' attacks and the kick, as three hits on the same enemy.
			u.hits = LINE
			u.power = (u.power + accuse.power * (LINE - 1)) / LINE
		else
			u.burstPower = accuse.power
		end
	elseif crystals then
		u = table.clone(u)
		u.crystals = nil
	elseif crystal then
		u = table.clone(u)
		u.monolith = nil
		u.shape = "InPlace"
		u.power = crystal.burst
	elseif even then
		u = table.clone(u)
		u.equalize = nil
		u.burstPower = even.max * 0.75
	elseif fleet then
		u = table.clone(u)
		u.fleet = nil
		u.shape = "Random"
		u.hits = fleet.ships * fleet.seconds
		u.power = fleet.power
	elseif later and (later.fells or u.busy) then
		u = table.clone(u)
		u.delayedBlast, u.busy = nil, nil
		u.shape = "InPlace"
		u.power += later.power
	elseif later and (u.vanish or u.absorb) then
		-- And batches S3-5 and S3-6 (tools/kits/kits_act3_s5.py): back from behind, or the table.
		u = table.clone(u)
		u.delayedBlast = nil
		if u.vanish then
			u.returnPower = later.power
		else
			u.shape = "InPlace"
			u.power = later.power
		end
	elseif u.tantrum then
		-- (He takes about 2.6 hits meanwhile.)
		local tantrum = u.tantrum
		u = table.clone(u)
		u.tantrum = nil
		u.shape = "Passes"
		u.hits = tantrum.blows + 2
		u.power = tantrum.power
	end
	local n, hits = weights(u)
	local passes = u.hits or 1
	local result: Ultimate = {
		name = "Mimic",
		kind = "Mimic",
		shape = u.shape,
		pick = u.pick,
		power = u.power,
		hits = u.hits,
		lockTarget = u.lockTarget,
		reach = u.reach,
		bounce = u.bounce,
		byPosition = u.byPosition,
		hold = u.hold,
		holdTo = u.holdTo,
		lastHold = u.lastHold,
		lowHp = u.lowHp,
		burstPoison = u.burstPoison,
		burstDoubleOn = u.burstDoubleOn,
		often = u.often,
	}
	local crowd = u.crowd
	if crowd then
		result.crowd = crowd
	end
	local damage = (u.power + (if crowd then math.min(crowd.max, crowd.each * (LINE - 1)) else 0)) * hits
	damage += (u.splash or 0) * (LINE - 1) + LINE * ((u.returnPower or 0) + (u.burstPower or 0))
	damage += (u.growth or 0) * (if u.shape == "Sweep" then 1 else SCREEN) * passes * (passes - 1) / 2
	if u.burstPerHit then
		damage += hits * u.burstPerHit
	end
	if u.shatter then
		damage += passes * LINE * u.shatter
		result.shatter = u.shatter
	end
	if u.cashOut then
		-- About half of the most it can take (tools/kits/kits_new_heroes_n3.py).
		damage += LINE * 0.52 * u.cashOut.max
		result.cashOut = u.cashOut
	end
	if u.discharge then
		-- About 1.5 enemies fall charged and discharge into two others (tools/kits/kits_new_heroes.py).
		damage += 1.5 * 2 * u.discharge.power
	end
	if u.pulses then
		for _, power in u.pulses do
			damage += (power - u.power) * LINE
		end
	end
	if u.hands then
		local weighted, total = 0, 0
		for _, hand in u.hands do
			weighted += hand.weight * hand.power
			total += hand.weight
		end
		damage += LINE * weighted / total
	end
	if u.blades then
		damage += u.blades.power * (LINE - 1) + u.blades.finish
	end
	if u.resonance then
		damage += 6.5 * u.resonance.seconds * u.resonance.share * 1.3
	end
	if u.wire then
		damage += 6.5 * u.wire.seconds * u.wire.share * (if u.wire.all then LINE - 1 else 1)
	end
	if u.unmake then
		-- An attack of each that never happens is worth 0.7x attack (tools/kits/kits_act3_s4.py).
		damage += LINE * 0.7
		result.unmake = true
	end
	if u.lowHp then
		damage += 1.6
	end
	if u.burstDoubleOn then
		damage += LINE * (u.burstPower or 0) * 0.7
	end
	if u.evenStrike then
		damage += math.floor(passes / 2) * (u.evenStrike.power - u.power)
	end
	local control = 0
	if u.markArmor then
		control += u.markArmor.seconds * price("ArmorBreak", u.markArmor.strength, true)
	end
	if u.hold then
		local count = if u.holdTo == "FirstHit" then 1 elseif u.holdTo == "OtherHits" then math.max(n - 1, 0) else n
		control += count * (u.seconds or 0) * price(u.hold, Status.DEFINITIONS[u.hold].strength, false)
	end
	local hostile: { Definitions.UltimateStatus } = {}
	for _, status in u.statuses or {} do
		local to = status.to
		if to == "Self" or to == "Team" then
			continue
		end
		local spec = Status.DEFINITIONS[status.effect]
		local count = if to == "FirstHit" or to == "Finisher"
			then 1
			elseif to == "OtherHits" then math.max(n - 1, 0)
			elseif to == "Screen" then SCREEN
			elseif to == "InPlace" or to == "Burst" then LINE
			elseif to == "Often" then 2
			else n
		control += count * price(status.effect, status.strength or spec.strength, count == 1) * (status.seconds or spec.seconds)
		table.insert(hostile, table.clone(status))
	end
	if u.finisher then
		damage += u.finisher.power
		control += (u.finisher.stun or 0) * prices.Hold
	end
	if u.delayedBlast then
		damage += LINE * u.delayedBlast.power
		local shatter = u.delayedBlast.shatter
		if shatter then
			control += LINE * prices.ArmorBreak * shatter.strength * shatter.seconds
		end
	end
	if u.missingHits then
		damage += 2 * u.power
		result.missingHits = u.missingHits
	end
	if u.seize then
		control += prices.Hold * u.seize.seconds + prices.ArmorBreak * u.seize.armor * u.seize.duration * 1.5
	end
	if u.followUp then
		local f = u.followUp
		-- A chain that needs kills lands about 1.7 strikes a cast.
		local strikes = if f.whileKills then math.min(f.hits, 1.7) else f.hits
		damage += strikes * f.power * (if f.pick == "LeastHp" then 0.95 else 1)
		control += (f.pin or 0) * prices.Hold + (f.seal or 0) * prices.Seal
	end
	if u.limbo then
		control += u.limbo.seconds * prices.Hold + u.limbo.seal * prices.Seal
	end
	if u.curse then
		control += 7.3 * n / SCREEN * u.curse.seconds / 4
	end
	if u.ringBreak then
		control += n * prices.ArmorBreak * u.ringBreak.strength * (passes + 1) / 2 * u.ringBreak.seconds
	end
	if u.pool then
		local pool = u.pool
		-- (Halving: 1 + 1/2 + 1/4... of the first tick.)
		local ticks = pool.ticks - 1
		damage += LINE * pool.power * (if pool.halves then 2 - 0.5 ^ (ticks - 1) else ticks)
		if pool.finish then
			control += LINE * pool.finish.seconds * price(pool.finish.effect, 1, false)
		end
		if pool.effect then
			control += LINE * pool.ticks * pool.every * price(
				pool.effect,
				pool.strength or Status.DEFINITIONS[pool.effect].strength,
				false
			)
		end
	end
	if u.zone then
		local z = u.zone
		control += LINE * z.seconds * z.slow * prices.Slow
		if z.growth then
			damage += LINE * (z.seconds - 1) * (u.power + z.seconds * z.growth / 2)
		else
			damage += LINE * (z.eruption or u.power)
		end
	end
	if u.devour then
		damage += u.devour.bossPower
	end
	if u.suits then
		damage += passes * u.power * (u.suits.spades - 1) / 4
		control += passes * (0.9675 + 0.25) / 4
	end
	if u.hpLoss then
		-- A Divine's percentage loss is priced as a full Divine cast.
		damage += 28
	end
	if u.whisper then
		damage += u.whisper.power
		control += 8
	end
	if u.board then
		damage += 2 * SCREEN * u.board
	end
	if u.tornado then
		damage += LINE * (2 * u.power + u.tornado)
	end
	if u.flare then
		damage += hits * u.flare
	end
	if u.timeLoop then
		damage += 4 * LINE * u.timeLoop.share
	end
	if u.army then
		damage += 4
	end
	for _, field in u.field or {} do
		control += LINE * field.seconds * price(
			field.effect,
			field.strength or Status.DEFINITIONS[field.effect].strength,
			false
		)
	end
	if damage + control <= 0 then
		return nil
	end
	local scale = BUDGET / (damage + control)
	result.power = u.power * scale
	if crowd then
		result.crowd = { each = crowd.each * scale, max = crowd.max * scale }
	end
	if u.shatter then
		result.shatter = u.shatter * scale
	end
	if u.cashOut then
		result.cashOut = { share = u.cashOut.share * scale, max = u.cashOut.max * scale }
	end
	if u.markArmor then
		result.markArmor = { seconds = u.markArmor.seconds * scale, strength = u.markArmor.strength }
	end
	if u.whisper then
		result.whisper = { power = u.whisper.power * scale, seconds = u.whisper.seconds * scale }
	end
	if u.board then
		result.board = u.board * scale
	end
	if u.tornado then
		result.tornado = u.tornado * scale
	end
	if u.flare then
		result.flare = u.flare * scale
	end
	if u.timeLoop then
		result.timeLoop = { seconds = u.timeLoop.seconds, share = u.timeLoop.share * scale }
	end
	if u.army then
		result.army = { seconds = u.army.seconds, lifetime = u.army.lifetime * scale }
	end
	result.lightningGap = u.lightningGap
	if u.field then
		local fields = {}
		for _, field in u.field do
			local copy = table.clone(field)
			if copy.strength then
				copy.strength *= scale
			else
				copy.seconds *= scale
			end
			table.insert(fields, copy)
		end
		result.field = fields
	end
	if u.pulses then
		local pulses = {}
		for _, power in u.pulses do
			table.insert(pulses, power * scale)
		end
		result.pulses = pulses
	end
	if u.placePower then
		local places = {}
		for _, power in u.placePower do
			table.insert(places, power * scale)
		end
		result.placePower = places
	end
	if u.wire then
		result.wire = { seconds = u.wire.seconds, share = u.wire.share * scale, all = u.wire.all }
	end
	if u.hands then
		local hands = {}
		for _, hand in u.hands do
			table.insert(hands, { name = hand.name, power = hand.power * scale, weight = hand.weight })
		end
		result.hands = hands
	end
	if u.blades then
		result.blades = { power = u.blades.power * scale, finish = u.blades.finish * scale }
	end
	if u.resonance then
		result.resonance = { seconds = u.resonance.seconds, share = u.resonance.share * scale }
	end
	result.growth = if u.growth then u.growth * scale else nil
	result.splash = if u.splash then u.splash * scale else nil
	result.returnPower = if u.returnPower then u.returnPower * scale else nil
	result.burstPower = if u.burstPower then u.burstPower * scale else nil
	result.burstPerHit = if u.burstPerHit then u.burstPerHit * scale else nil
	if u.discharge then
		result.discharge = { seconds = u.discharge.seconds, power = u.discharge.power * scale }
	end
	if u.hold then
		result.seconds = (u.seconds or 0) * scale
	end
	for _, status in hostile do
		local default = Status.DEFINITIONS[status.effect]
		if status.effect == "Poison" or status.effect == "Bleed" or status.effect == "Burn" then
			status.strength = (status.strength or default.strength) * scale
		else
			status.seconds = (status.seconds or default.seconds) * scale
		end
	end
	result.statuses = hostile
	if u.finisher then
		local f = u.finisher
		result.finisher = { pick = f.pick, power = f.power * scale, stun = if f.stun then f.stun * scale else nil }
	end
	if u.delayedBlast then
		local blast = u.delayedBlast
		local shatter = blast.shatter
		-- Copy the explosion, without Taunt, immunity or team energy.
		if blast.kinetic then
			result.shape = "InPlace"
		end
		result.delayedBlast = {
			seconds = blast.seconds,
			originals = blast.originals,
			line = blast.line,
			power = blast.power * scale,
			shatter = if shatter then { strength = shatter.strength * scale, seconds = shatter.seconds } else nil,
		}
	end
	if u.seize then
		local grip = u.seize
		result.seize = { seconds = grip.seconds * scale, armor = grip.armor * scale, duration = grip.duration }
	end
	if u.followUp then
		local f = u.followUp
		result.followUp = {
			hits = f.hits,
			pick = f.pick,
			distinct = f.distinct,
			whileKills = f.whileKills,
			power = f.power * scale,
			pin = if f.pin then f.pin * scale else nil,
			seal = if f.seal then f.seal * scale else nil,
		}
	end
	if u.evenStrike then
		result.evenStrike = { power = u.evenStrike.power * scale, heal = 0 }
	end
	if u.curse then
		result.curse = { pool = u.curse.pool, seconds = u.curse.seconds * scale }
	end
	if u.ringBreak then
		result.ringBreak = { strength = u.ringBreak.strength * scale, seconds = u.ringBreak.seconds }
	end
	if u.limbo then
		result.limbo = { seconds = u.limbo.seconds * scale, seal = u.limbo.seal * scale }
	end
	if u.pool then
		local p = u.pool
		result.pool = {
			ticks = p.ticks,
			every = p.every,
			power = p.power * scale,
			effect = p.effect,
			strength = if p.effect then (p.strength or Status.DEFINITIONS[p.effect].strength) * scale else nil,
			whirl = p.whirl,
			halves = p.halves,
			carries = p.carries,
			finish = if p.finish then { effect = p.finish.effect, seconds = p.finish.seconds * scale } else nil,
		}
	end
	if u.zone then
		local z = u.zone
		result.zone = {
			seconds = z.seconds,
			slow = z.slow * scale,
			eruption = if z.eruption then z.eruption * scale else nil,
			growth = if z.growth then z.growth * scale else nil,
		}
	end
	if u.devour then
		result.devour = { below = u.devour.below * scale, bossPower = u.devour.bossPower * scale }
	end
	if u.suits then
		local s = u.suits
		result.suits = {
			heal = 0,
			spades = s.spades,
			diamonds = { strength = s.diamonds.strength * scale, seconds = s.diamonds.seconds },
			clubs = { strength = s.clubs.strength * scale, seconds = s.clubs.seconds },
		}
	end
	if u.hpLoss then
		local loss = u.hpLoss
		result.hpLoss = {
			normal = loss.normal * scale,
			elite = loss.elite * scale,
			boss = loss.boss * scale,
			worldBoss = loss.worldBoss * scale,
		}
	end
	return result
end
return Mimic
