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
	elseif shape == "Screen" then
		return SCREEN, SCREEN * h
	end
	return LINE, LINE
end

-- Keep the source immutable. Allocate fresh tables for every nested value
-- whose power or duration changes. Only allow hostile fields through.
function Mimic.copy(u: Ultimate): Ultimate?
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
	}
	local damage = u.power * hits + (u.splash or 0) * (LINE - 1) + LINE * ((u.returnPower or 0) + (u.burstPower or 0))
	damage += (u.growth or 0) * (if u.shape == "Sweep" then 1 else SCREEN) * passes * (passes - 1) / 2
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
			elseif to == "InPlace" then LINE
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
		damage += f.hits * f.power * (if f.pick == "LeastHp" then 0.95 else 1)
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
		damage += LINE * (pool.ticks - 1) * pool.power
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
