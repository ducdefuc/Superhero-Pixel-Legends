-- The secret boss of Infinite (docs/BOSS_FIGHTS.md, "The secret boss"): when he waits and leaves, what a win pays
-- and drops, and what a loss costs. Run in Studio's UnitTest runner, in the Edit view or on a playtest server;
-- everything runs on plain saves.
return function(t)
	local server = game.ServerScriptService.Server
	local F = game.ReplicatedStorage.Features
	local GearDefinitions = require(F.Gear.GearDefinitions)
	local Passes = require(F.Shop.Passes)
	local Progress = require(server.PlayerData.Progress)
	local SecretBoss = require(F.SecretBoss.SecretBoss)
	local SecretBossOffer = require(server.SecretBoss.SecretBossOffer)
	local SecretBossProgress = require(server.SecretBoss.SecretBossProgress)
	local SettingsConfig = require(F.Settings.SettingsConfig)
	local Armory = require(server.Gear.Armory)

	local function save(wave)
		local d = Progress.template()
		Progress.normalize(d)
		d.checkpoint = wave or 1
		d.bestWave = math.max(d.bestWave, wave or 1)
		return d
	end
	local function same(what, got, want)
		if got ~= want then
			error(`{what}: got {got}, want {want}`, 2)
		end
	end
	-- Steps the clock until it says something, for at most `most` seconds.
	local function wait(offer, most)
		local seconds = 0
		while seconds < most do
			local said = SecretBossOffer.step(offer, 0.1)
			seconds += 0.1
			if said then
				return said, seconds
			end
		end
		return nil, seconds
	end
	local function near(what, got, want)
		if math.abs(got - want) > 0.25 then
			error(`{what}: got {got}, want {want}`, 2)
		end
	end

	t.test("his eight pieces are real and as rare as the owner asked", function()
		local count = {}
		for _, item in SecretBoss.BOSS.items do
			local gear = GearDefinitions[item.id]
			t.expect.truthy(gear ~= nil)
			same(item.id, gear.rarity, item.rarity)
			t.expect.truthy(SecretBoss.byPiece[item.id])
			count[gear.rarity] = (count[gear.rarity] or 0) + 1
		end
		same("Legendary", count.Legendary, 3)
		same("Mythic", count.Mythic, 2)
		same("Secret", count.Secret, 2)
		same("Divine", count.Divine, 1)
	end)

	t.test("the roll keeps to its odds, one piece at most", function()
		-- Every 1/200,000 of the roll once, as a fake Random.
		local steps, counts = 200000, {}
		for i = 0, steps - 1 do
			local rng = {
				NextNumber = function()
					return (i + 0.5) / steps
				end,
			}
			local piece = SecretBoss.rollDrop(rng :: any)
			if piece then
				counts[piece] = (counts[piece] or 0) + 1
			end
			if i % 50000 == 0 then
				task.wait()
			end
		end
		for _, item in SecretBoss.BOSS.items do
			local want = SecretBoss.ODDS[item.rarity] * steps
			if math.abs((counts[item.id] or 0) - want) > 1.01 then
				error(`{item.id}: {counts[item.id]} of {steps}, want {want}`)
			end
		end
		-- Doubled, the shown chance is what the roll gives.
		local owner = save()
		same("no pass", Passes.dropTimes(owner), 1)
		local last = SecretBoss.rarer("Legendary")
		near("rarer than Legendary", last * 1e5, (1 / 1e5 + 2 / 2e4 + 2 * 0.00033) * 1e5)
	end)

	t.test("he shows up, waits for the menu, then gives his seconds to choose", function()
		local offer = SecretBossOffer.new()
		t.expect.falsy(SecretBossOffer.up(offer))
		local said, seconds = wait(offer, 5)
		same("first", said, "Appear")
		near("delay", seconds, SecretBoss.DELAY)
		t.expect.truthy(SecretBossOffer.up(offer))
		wait(offer, 10)
		SecretBossOffer.seen(offer)
		said, seconds = wait(offer, 60)
		same("then", said, "Leave")
		near("choose", seconds, SecretBoss.CHOOSE)
		-- Never seen: he still leaves.
		offer = SecretBossOffer.new()
		wait(offer, 5)
		said, seconds = wait(offer, 120)
		same("menu open", said, "Leave")
		near("hold", seconds, SecretBoss.HOLD)
	end)

	t.test("MORE INFO stops the clock once", function()
		local offer = SecretBossOffer.new()
		SecretBossOffer.info(offer, true)
		t.expect.falsy(offer.read)
		wait(offer, 5)
		SecretBossOffer.seen(offer)
		SecretBossOffer.info(offer, true)
		same("reading", (wait(offer, SecretBoss.READ - 5)), nil)
		near("clock stands", offer.left, SecretBoss.CHOOSE)
		SecretBossOffer.info(offer, false)
		wait(offer, 5)
		SecretBossOffer.info(offer, true)
		local said, seconds = wait(offer, 60)
		same("second time", said, "Leave")
		near("no second stop", seconds, SecretBoss.CHOOSE - 5)
		-- Left open: it runs again after READ.
		offer = SecretBossOffer.new()
		wait(offer, 5)
		SecretBossOffer.seen(offer)
		SecretBossOffer.info(offer, true)
		said, seconds = wait(offer, 300)
		same("left open", said, "Leave")
		near("read and choose", seconds, SecretBoss.READ + SecretBoss.CHOOSE)
	end)

	t.test("he grows with the team's power, his attack only up to STRONGEST", function()
		local low, high = SecretBoss.plan(SecretBoss.STRONGEST / 2), SecretBoss.plan(SecretBoss.STRONGEST)
		local past = SecretBoss.plan(SecretBoss.STRONGEST * 4)
		t.expect.truthy(high.attackScale > low.attackScale and high.hpScale > low.hpScale)
		same("attack past it", past.attackScale, high.attackScale)
		t.expect.truthy(past.hpScale > high.hpScale)
	end)

	t.test("a win pays once and keeps the wave", function()
		local d = save(37)
		local kind = SecretBoss.PAY.scroll
		local gems, scrolls = d.gems, d.scrolls[kind]
		local run = SecretBossProgress.new(d, 36)
		local result = SecretBossProgress.finish(run, true, 40, 1, Random.new(1), nil, "Quackmageddon")
		t.expect.truthy(result ~= nil and result.won)
		same("gems", d.gems - gems, result.gems)
		same("no pass, no boost", result.gems, SecretBoss.PAY.gems)
		same("scrolls", d.scrolls[kind] - scrolls, SecretBoss.PAY.scrolls)
		same("piece", result.drop.gearId, "Quackmageddon")
		same("in the bag", d.gear[#d.gear].gearId, "Quackmageddon")
		same("wave", d.checkpoint, 37)
		same("told", result.wave, 37)
		same("twice", SecretBossProgress.finish(run, true, 40, 1, Random.new(1)), nil)
		-- Leaving the result after a win costs nothing.
		SecretBossProgress.lose(run)
		same("still", d.checkpoint, 37)
	end)

	t.test("a loss sends Infinite back to wave 1 and pays nothing", function()
		local d = save(37)
		local gems, best = d.gems, d.bestWave
		local run = SecretBossProgress.new(d, 36)
		local result = SecretBossProgress.finish(run, false, 20, 4, Random.new(1), { hp = 41, maxHp = 1000 })
		same("wave", d.checkpoint, 1)
		same("told", result.wave, 1)
		same("best", d.bestWave, best)
		same("gems", d.gems, gems)
		same("his HP", result.bossLeft, 5)
		same("drop", result.drop, nil)
		-- Running away is losing.
		d = save(37)
		run = SecretBossProgress.new(d, 36)
		SecretBossProgress.lose(run)
		same("left", d.checkpoint, 1)
	end)

	t.test("a full bag keeps his piece until there's room", function()
		local d = save(5)
		for _ = 1, 5000 do
			if not Armory.give(d, "Quackshot", 0.5) then
				break
			end
		end
		local before = #d.gear
		local run = SecretBossProgress.new(d, 4)
		local result = SecretBossProgress.finish(run, true, 40, 0, Random.new(2), nil, "NestEgg")
		t.expect.truthy(result.kept)
		same("not sold", result.soldGems, 0)
		same("bag", #d.gear, before)
		-- It's still there after a save and a load.
		Progress.normalize(d)
		same("waiting", #d.raids.pending, 1)
		same("which", d.raids.pending[1].gearId, "NestEgg")
		for _ = 1, 3 do
			table.remove(d.gear)
		end
		Armory.claimRaidDrops(d)
		same("claimed", #d.raids.pending, 0)
		same("in the bag", d.gear[#d.gear].gearId, "NestEgg")
	end)

	t.test("both settings start off, and one switches the other off", function()
		local d = save()
		for _, key in { "secretFight", "secretIgnore" } do
			same(key, d.settings[key], false)
		end
		for _, pair in { { "secretFight", "secretIgnore" }, { "secretIgnore", "secretFight" } } do
			t.expect.truthy(SettingsConfig.set(d.settings, pair[1], true))
			same(pair[1], d.settings[pair[1]], true)
			same(pair[2], d.settings[pair[2]], false)
		end
	end)
end
