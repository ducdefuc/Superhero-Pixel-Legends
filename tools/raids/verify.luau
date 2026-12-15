-- Run on the Studio playtest server. Uses only synthetic saves and seeded rolls.
local f = game.ReplicatedStorage.Features
local s = game.ServerScriptService.Server
local defs = require(f.Raids.RaidsDefinitions)
local rules = require(f.Raids.RaidsRules)
local config = require(f.Raids.RaidsConfig)
local prog = require(s.Raids.RaidsProgress)
local progress = require(s.PlayerData.Progress)

local bag = require(f.Gear.GearConfig).BAG
local gear = require(f.Gear.GearDefinitions)
local armory = require(s.Gear.Armory)
local data = progress.template()
progress.giveAllHeroes(data)
data.gear = {}
data.raids = nil
progress.normalize(data)
local it = defs.BOSSES[1].id
local squad = { "Mpaku", "ArrowHero", "AgentHero", "NicholasFurios" }
assert(data.raids.won == 0 and not data.raids.auto and rules.open(data.raids, it, 1), "old save")
assert(
	not prog.prepare(data, it, "Hard", squad) and not prog.prepare(data, defs.BOSSES[2].id, "Normal", squad),
	"Ladder locks"
)
assert(
	not prog.prepare(data, it, 1, squad) and not prog.prepare(data, "bogus", "Normal", squad),
	"Invalid tier or boss"
)
for _, bad in
	{
		{},
		{ "Mpaku" },
		{ [4] = "Mpaku" },
		{ "Mpaku", "Mpaku", "AgentHero", "ArrowHero" },
		{ "Mpaku", "ArrowHero", "AgentHero", "bogus" },
		{ untrusted = true },
	}
do
	assert(not prog.prepare(data, it, "Normal", bad), "rejected squad")
end
local hero = data.heroes.Mpaku
data.heroes.Mpaku = nil
assert(not prog.prepare(data, it, "Normal", squad), "unowned hero")
data.heroes.Mpaku = hero
data.team = { "Mpaku", "", "", "" }
assert(#assert(prog.prepare(data, it, "Normal", nil), "Fallback roster").squad == 4, "default team")
local rng = Random.new(94)
local trials = 0
local checks = 0
for rung, boss in defs.BOSSES do
	assert(#boss.items == 5 and defs.rung[boss.id] == rung, "Boss set")
	for tier, diff in config.DIFFICULTIES do
		local id = boss.id
		local odds = rules.dropChances(boss, tier)
		local roll = 0
		for _, rarity in config.RARITIES do
			local total, count = 0, 0
			for _, piece in boss.items do
				if piece.rarity == rarity then
					total += odds[piece.id]
					count += 1
				end
			end
			if count > 0 then
				assert(math.abs(total - config.ODDS[tier][rarity]) < 1e-8, "Rarity odds")
				for _, piece in boss.items do
					if piece.rarity == rarity then
						assert(math.abs(odds[piece.id] - total / count) < 1e-8, "Shared odds")
					end
				end
				for n = 1, count do
					local pick = {
						NextNumber = function()
							return roll + total / 2
						end,
						NextInteger = function()
							return n
						end,
					}
					local chosen = rules.rollDrop(boss, tier, pick)
					assert(chosen and defs.byPiece[chosen] == boss and odds[chosen] == total / count, "Selected gear")
					checks += 1
				end
				roll += total
			end
		end
		assert(rules.rollDrop(boss, tier, {
			NextNumber = function()
				return 0.999
			end,
		}) == nil, "No drop")
		local before = data.raids.won
		local gems, ore, tokens = data.gems, data.ore, data.emblemTokens
		local loss = assert(prog.prepare(data, id, diff, squad), "Loss setup")
		assert(not prog.finish(data, loss, false, 10, 4, rng).won, "Loss result")
		assert(not prog.finish(data, loss, true, 10, 0, rng), "Late win rejected")
		assert(
			data.raids.won == before and data.gems == gems and data.ore == ore and data.emblemTokens == tokens,
			"Loss paid currency"
		)
		local run = assert(prog.prepare(data, id, diff, squad), "Win setup")
		local pay = rules.pay(boss, tier)
		local scrolls = data.scrolls[pay.scroll]
		run.forced = boss.items[tier].id
		local result = assert(prog.finish(data, run, true, 45, 0, rng), "Missing payout")
		assert(result.raidsWon == before + 1 and data.raids.wins[rules.key(id, tier)] == 1, "Raid counter")
		assert(
			data.gems == gems + pay.gems
				and data.ore == ore + pay.ore
				and data.emblemTokens == tokens + pay.tokens
				and data.scrolls[pay.scroll] == scrolls + pay.scrolls,
			"Wallet and scrolls"
		)
		assert(result.drop and result.drop.gearId == run.forced and not result.pending, "Forced item")
		assert(not prog.finish(data, run, true, 45, 0, rng) and data.raids.won == before + 1, "Double payout")
		if tier == 1 and rung < 4 then
			assert(table.find(result.opened, rules.key(defs.BOSSES[rung + 1].id, 1)), "Next boss")
		end
		if tier < 3 then
			assert(table.find(result.opened, rules.key(id, tier + 1)), "Next difficulty")
		end
		trials += 1
	end
end
data.raids.auto = true
data.raids.squad = table.clone(squad)
assert(#data.gear == 12 and #data.raids.pending == 0, "Registered raid gear")
data.raids.pending = { { gearId = "DeceptiveCube", quality = 0.82 } }
local snapshot = rules.normalize(data.raids, data.heroes)
assert(#snapshot.pending == #data.raids.pending, "Pending count")
if snapshot.pending[1] then
	assert(
		snapshot.pending[1] ~= data.raids.pending[1] and snapshot.pending[1].quality == data.raids.pending[1].quality,
		"Saved roll copy"
	)
end
snapshot.squad[1] = ""
assert(data.raids.squad[1] == "Mpaku" and snapshot.won == 12 and snapshot.auto, "Independent view")
local testId = "DeceptiveDagger"
assert(gear[testId], "Gear fixture")
local run = assert(prog.prepare(data, it, "Normal", nil), "Repeat win")
run.forced = testId
local n = #data.gear
local win = assert(prog.finish(data, run, true, 12, 0, rng), "Repeat payout")
assert(win.drop.gearId == testId and #data.gear == n + 1 and data.raids.won == 13, "Bag delivery")
assert(data.raids.wins[rules.key(it, 1)] == 2, "Second win")
progress.normalize(data)
assert(
	#data.raids.pending == 0
		and data.gear[#data.gear].gearId == "DeceptiveCube"
		and data.gear[#data.gear].quality == 0.82,
	"Recover pre-RD5 drop"
)
while #data.gear < bag do
	assert(armory.give(data, testId, 0), "Fill bag")
end
local repeatRun = assert(prog.prepare(data, it, "Normal", nil), "Auto repeat")
repeatRun.repeated = true
repeatRun.forced = testId
local delayed = prog.finish(data, repeatRun, true, 20, 0, rng)
assert(delayed.pending and delayed.soldGems == 0 and #data.raids.pending == 1, "Preserve overflow")
assert(armory.sell(data, { data.gear[1].id }), "Sell fixture")
assert(
	#data.gear == bag and #data.raids.pending == 0 and data.gear[bag].quality == delayed.pending.quality,
	"Recovered quality"
)
assert(prog.bagFull(data), "Full bag")
local manual = assert(prog.prepare(data, it, "Normal", nil), "Manual run")
manual.forced = testId
local overflow = prog.finish(data, manual, true, 10, 0, rng)
assert(overflow.soldGems > 0 and #data.gear == bag and #data.raids.pending == 0, "manual overflow")
return { tiers = trials, dropChecks = checks, wins = data.raids.won }
