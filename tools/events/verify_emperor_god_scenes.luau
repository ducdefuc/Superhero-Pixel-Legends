-- Emperor God's scenes (docs/EMPEROR_GOD.md, batch EG6). Run on a Studio playtest's Client.
-- "pieces" drives the real EmperorScenes on layers of its own, off the screen, with the states and cues the
-- battle sends: the counts on the screen, what waits for a hit, a rejoin in each part, the switches, his
-- comets, Doom's Judgement thrown to the left, 2x speed, and nothing left over afterwards.
-- "screen" watches the real battle screen while tools/events/emperor_god_stage.luau (run it on the Server
-- first) plays a whole fight on it, and compares what shows with what the battle says.
local GROUPS = { "pieces" }

local replicated = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer
local features = replicated.Features
local client = player.PlayerScripts.Client.Battle
local Scenes = require(client.Bosses.EmperorScenes)
local BossScenes = require(client.Bosses.OriginScenes)
local EmeraldHex = require(client.EmeraldHex)
local FighterView = require(client.FighterView)
local SceneClock = require(client.SceneClock)
local SpriteSheets = require(features.Sprites.SpriteSheets)
local KIT = require(features.Raids.RaidsConfig).KITS.EMPEROR
local ID = "EmperorGodBoss"
local xy = UDim2.fromScale

local checks, problems = 0, {}
local function check(passed, what)
	checks += 1
	if not passed then
		table.insert(problems, what)
	end
	return passed
end
local function same(value, wanted, what)
	return check(value == wanted, `{what}: {value}, not {wanted}`)
end

-- What's on the screen: the motes behind him, the diamonds lit in the ring or in the sky, his broken ring.
local function read(ground)
	local root = ground:FindFirstChild("EmperorGod")
	local seen = { root = root, motes = 0, ring = false, wreck = false, sky = false, gems = 0, verdict = false }
	if not root then
		return seen
	end
	local body = root:FindFirstChild("Body")
	local function gems(seal)
		local count = 0
		for _, part in seal:GetChildren() do
			if part.Name == "Gem" and part.Visible then
				count += 1
			end
		end
		return count
	end
	for _, part in if body then body:GetChildren() else {} do
		if part.Name == "Mote" then
			seen.motes += 1
		end
	end
	local ring, sky = body and body:FindFirstChild("Ring"), root:FindFirstChild("Sky")
	if ring and ring.Visible then
		seen.ring, seen.gems = true, gems(ring)
	end
	if sky and sky.Visible then
		seen.sky, seen.gems = true, gems(sky)
	end
	seen.wreck = body ~= nil and body:FindFirstChild("Wreck") ~= nil
	seen.verdict = root:FindFirstChild("Verdict") ~= nil
	return seen
end

local groups = {}

function groups.pieces()
	local layer = Instance.new("Frame")
	layer.Name = "EmperorScenesCheck"
	layer.Size = xy(1, 1)
	layer.Position = xy(4, 4)
	layer.BackgroundTransparency = 1
	layer.Parent = player.PlayerGui.Battle.Backdrop.Canvas

	local function info(id, side, defId, slot, x)
		return {
			id = id,
			side = side,
			defId = defId,
			slot = slot,
			x = x,
			hp = 1000,
			maxHp = 1000,
			ranged = true,
			energy = 0,
			level = 60,
		}
	end
	local function state(part, fields)
		local made = {
			twisted = part > 1,
			fury = 0,
			fakes = 0,
			lock = 0,
			climb = 0,
			overheated = false,
			stone = 1,
			dust = {},
			part = part,
			tribute = 0,
			seals = 0,
			open = false,
			lit = 0,
		}
		for key, value in fields or {} do
			made[key] = value
		end
		return made
	end

	-- A fight of its own: his view, four heroes, and the two layers.
	local function fight(first)
		local arena = Instance.new("Frame")
		arena.Size = xy(1, 1)
		arena.BackgroundTransparency = 1
		arena.Parent = layer
		local function part(name)
			local frame = Instance.new("Frame")
			frame.Name = name
			frame.Size = xy(1, 1)
			frame.BackgroundTransparency = 1
			frame.Parent = arena
			return frame
		end
		local ground, effect, crowd = part("Ground"), part("Effects"), part("Fighters")
		local boss = FighterView.create(info(9, "Enemy", ID, 1, 70), crowd, false)
		local heroes = {}
		for slot, id in { "Mpaku", "AgentHero", "ArrowHero", "NicholasFurios" } do
			heroes[slot] = FighterView.create(info(slot, "Hero", id, slot, 40 - slot * 6), crowd, false)
		end
		local made = { arena = arena, ground = ground, effect = effect, boss = boss, heroes = heroes, label = "" }
		function made.begin(now)
			Scenes.begin(ground, effect, boss, now, function(text)
				made.label = text
			end)
		end
		function made.tell(now, rate)
			SceneClock.run(rate or 1, function()
				Scenes.state(ground, now)
			end)
		end
		function made.says(words, what)
			check(string.find(made.label, words, 1, true) ~= nil, `{what}: the bar says "{made.label}", not "{words}"`)
		end
		function made.quiet(what)
			check(ground:FindFirstChild("EmperorGod") == nil, `{what}: his pieces stay on the ground layer`)
			local left = {}
			for _, child in effect:GetChildren() do
				table.insert(left, child.Name)
			end
			check(#left == 0, `{what}: left over: {table.concat(left, ", ")}`)
		end
		made.begin(first or state(1))
		return made
	end

	local jobs = {}
	local function job(name, run)
		table.insert(jobs, { name = name, run = run })
	end

	job("tribute", function()
		local f = fight()
		same(read(f.ground).motes, 0, "motes at the start")
		f.says("EMPEROR GOD", "at the start")
		for count = 1, 3 do
			Scenes.tribute(f.ground, f.heroes[count], 0.18)
			f.tell(state(1, { tribute = count }))
			same(read(f.ground).motes, count - 1, `motes as hero {count} pays`)
			if count > 1 then
				f.says(`TRIBUTE {count - 1}/5`, "while the mote is on its way")
			end
			task.wait(1)
			same(read(f.ground).motes, count, `motes once hero {count}'s has landed`)
			f.says(`TRIBUTE {count}/5`, "once the mote has landed")
		end
		for count = 4, 6 do
			Scenes.tribute(f.ground, f.heroes[1], 0.18)
			f.tell(state(1, { tribute = math.min(count, 5) }))
			if count == 6 then
				same(read(f.ground).motes, 5, "motes as a sixth is paid")
			end
			task.wait(1)
		end
		same(read(f.ground).motes, 5, "motes at the cap")

		-- The motes go into the Verdict's seal, which waits for its cue however long that takes.
		Scenes.verdict(f.ground, xy(0.3, 0.6))
		check(read(f.ground).verdict, "no seal for his Verdict")
		same(read(f.ground).motes, 0, "motes behind him as he casts")
		f.says("TRIBUTE 5/5", "during the cast")
		task.wait(3)
		local seal = f.ground.EmperorGod.Verdict
		local before = seal.Rotation
		task.wait(0.3)
		check(seal.Parent ~= nil and seal.Rotation ~= before, "the seal doesn't keep turning until its cue")
		check(seal:FindFirstChild("sealGrand") ~= nil, "the seal isn't whole after 2 s")
		Scenes.burst(f.ground, xy(0.3, 0.6), f.heroes)
		check(not read(f.ground).verdict, "the seal stays after its burst")
		Scenes.kneel(f.ground, f.heroes[2])
		FighterView.setStunned(f.heroes[2], true)
		f.tell(state(1))
		same(read(f.ground).motes, 0, "motes after the burst")
		task.wait(1.2)
		check(f.ground.EmperorGod:FindFirstChild("Kneel") ~= nil, "no seal on the hero who kneels")
		FighterView.setStunned(f.heroes[2], false)
		task.wait(0.6)
		check(f.ground.EmperorGod:FindFirstChild("Kneel") == nil, "the seal stays on a hero who is free again")
		task.wait(0.6)
		same(#f.effect:GetChildren(), 0, "effects left after the Verdict")
		-- A Verdict without a seal on the screen (its cast was before a rejoin) still bursts.
		Scenes.burst(f.ground, xy(0.3, 0.6), f.heroes)
		task.wait(1.5)
		same(#f.effect:GetChildren(), 0, "effects left after a burst alone")
	end)

	job("seals", function()
		local f = fight()
		f.tell(state(2, { seals = 4 }))
		task.wait(KIT.SWITCH + 0.05)
		local seen = read(f.ground)
		check(seen.ring and seen.gems == 4, `after the switch: ring {seen.ring}, {seen.gems} diamonds`)
		f.says("SEALS 4", "after the switch")

		-- The hit is on its way: the cue comes right after it, then the state.
		local land = Scenes.contact(f.ground, 1)
		check(Scenes.broke(f.ground, 1) == nil, "a seal broken by a hit doesn't wait for it")
		f.tell(state(2, { seals = 3 }))
		same(read(f.ground).gems, 4, "diamonds before the hit lands")
		f.says("SEALS 4", "before the hit lands")
		task.wait(0.4)
		same(read(f.ground).gems, 4, "diamonds before the hit lands")
		land()
		land()
		same(read(f.ground).gems, 3, "diamonds once it has landed")
		f.says("SEALS 3", "once it has landed")

		-- Two heroes at once, landing in the other order.
		local one = Scenes.contact(f.ground, 1)
		Scenes.broke(f.ground, 1)
		f.tell(state(2, { seals = 2 }))
		local two = Scenes.contact(f.ground, 2)
		Scenes.broke(f.ground, 2)
		f.tell(state(2, { seals = 1 }))
		same(read(f.ground).gems, 3, "diamonds with two hits on the way")
		two()
		same(read(f.ground).gems, 2, "diamonds with one hit on the way")
		one()
		same(read(f.ground).gems, 1, "diamonds once both have landed")

		-- The last seal goes with an ultimate that does no damage: nobody lands it, so the caller does.
		Scenes.settle(f.ground)
		local release = Scenes.broke(f.ground, 3)
		check(release ~= nil, "a seal broken without a hit has nothing to wait for")
		f.tell(state(2, { open = true }))
		same(read(f.ground).gems, 1, "diamonds before the control lands")
		f.says("SEALS 1", "before the control lands")
		if release then
			release()
		end
		seen = read(f.ground)
		check(not seen.ring and seen.wreck, "the ring doesn't shatter with its last seal")
		f.says("OPEN", "with the ring broken")
		task.wait(1)
		f.tell(state(2))
		check(read(f.ground).wreck, "the fragments go before the ring closes")
		f.tell(state(2, { seals = 4 }))
		task.wait(1)
		seen = read(f.ground)
		check(seen.ring and seen.gems == 4 and not seen.wreck, `closed again: {seen.gems} diamonds, wreck {seen.wreck}`)
		-- A hit that had landed by the time of its cue isn't waited for.
		Scenes.contact(f.ground, 1)()
		check(Scenes.broke(f.ground, 1) == nil, "a landed hit waits for its caller")
		f.tell(state(2, { seals = 3 }))
		same(read(f.ground).gems, 3, "diamonds after a hit that landed at once")

		-- The next part drops what still waits.
		local late = Scenes.contact(f.ground, 1)
		Scenes.broke(f.ground, 1)
		f.tell(state(2, { seals = 2 }))
		Scenes.verdict(f.ground, xy(0.3, 0.6))
		check(Scenes.comet(f.ground) == nil, "a comet from the sky in part 2")
		f.tell(state(3))
		task.wait(KIT.SWITCH + 0.05)
		seen = read(f.ground)
		check(
			seen.sky and seen.gems == 0 and not seen.ring,
			`part 3: sky {seen.sky}, {seen.gems} lit, ring {seen.ring}`
		)
		check(not seen.verdict and not seen.wreck, "a seal or fragments stay in part 3")
		f.says("DIAMONDS 0/4", "in part 3")
		late()
		same(read(f.ground).gems, 0, "diamonds after a late hit from part 2")
	end)

	job("decree", function()
		local f = fight(state(3))
		for count = 1, 3 do
			f.tell(state(3, { lit = count }))
			same(read(f.ground).gems, count, "diamonds as one lights")
			f.says(`DIAMONDS {count}/4`, "as one lights")
		end
		local comet = Scenes.comet(f.ground)
		if check(comet ~= nil, "no comet from the sky in part 3") then
			local sky = f.ground.EmperorGod.Sky
			check(math.abs(comet.from.X.Scale - sky.Position.X.Scale) < 0.001, "the comet doesn't leave the seal")
			check(comet.from.Y.Scale < f.boss.root.Position.Y.Scale - f.boss.height * 0.8, "the comet starts low")
			check(comet.time > 0.1 and comet.time < 0.5, `the comet takes {comet.time} s`)
		end
		Scenes.landed(f.ground, xy(0.3, 0.6))
		local land = Scenes.contact(f.ground, 4)
		Scenes.broke(f.ground, 4)
		f.tell(state(3, { lit = 2 }))
		same(read(f.ground).gems, 3, "diamonds before the ultimate lands")
		f.says("DIAMONDS 3/4", "before the ultimate lands")
		local disc = f.ground.EmperorGod.Sky.Disc
		land()
		same(read(f.ground).gems, 2, "diamonds once it has landed")
		task.wait(0.4)
		check(disc.ImageColor3.R < 0.8, "the seal doesn't dim while the count stands still")
		task.wait(KIT.HOLD)
		check(disc.ImageColor3.R > 0.98, "the seal stays dim")
		f.tell(state(3, { lit = 3 }))
		f.tell(state(3, { lit = 4 }))
		same(read(f.ground).gems, 4, "diamonds with all of them lit")
		-- The Judgement's state comes in its cast's batch.
		Scenes.hold(f.ground)
		f.tell(state(3))
		same(read(f.ground).gems, 4, "diamonds as he casts")
		f.says("DIAMONDS 4/4", "as he casts")
		task.wait(0.2)
		same(read(f.ground).gems, 4, "diamonds before the meteor leaves")
		task.wait(0.5)
		same(read(f.ground).gems, 0, "diamonds once the meteor has left")
		f.says("DIAMONDS 0/4", "once the meteor has left")
		f.tell(state(3, { lit = 1 }))
		same(read(f.ground).gems, 1, "the next count's first diamond")
	end)

	job("slow", function()
		-- An ultimate still on its way when the count goes up again: never more lit than the battle has.
		local f = fight(state(3, { lit = 3 }))
		local land = Scenes.contact(f.ground, 1)
		Scenes.broke(f.ground, 1)
		f.tell(state(3, { lit = 2 }))
		same(read(f.ground).gems, 3, "diamonds before a slow ultimate lands")
		f.tell(state(3, { lit = 3 }))
		same(read(f.ground).gems, 3, "diamonds as the count passes a slow ultimate")
		f.says("DIAMONDS 3/4", "as the count passes a slow ultimate")
		land()
		same(read(f.ground).gems, 3, "diamonds once the slow ultimate lands")

		-- A second one goes out during the first one's stop: the seal is dull until the second stop ends.
		local disc = f.ground.EmperorGod.Sky.Disc
		for hero = 1, 2 do
			Scenes.settle(f.ground)
			local hit = Scenes.contact(f.ground, hero)
			Scenes.broke(f.ground, hero)
			f.tell(state(3, { lit = 3 - hero }))
			hit()
			task.wait(0.6)
		end
		check(disc.ImageColor3.R < 0.8, "the first stop's end brightens the seal during the second")
		task.wait(0.6)
		check(disc.ImageColor3.R > 0.98, "the seal stays dim after the second stop")
	end)

	job("rejoin", function()
		for _, case in
			{
				{ state(1, { tribute = 3 }), "TRIBUTE 3/5", motes = 3 },
				{ state(2, { seals = 2, tribute = 4 }), "SEALS 2", motes = 4, ring = true, gems = 2 },
				{ state(2, { open = true }), "OPEN", wreck = true },
				{ state(2), "THE FOUR SEALS", wreck = true },
				{ state(3, { lit = 2 }), "DIAMONDS 2/4", sky = true, gems = 2 },
			}
		do
			local f = fight(case[1])
			local seen = read(f.ground)
			local what = `a rejoin at {case[2]}`
			same(seen.motes, case.motes or 0, `{what}, motes`)
			same(seen.gems, case.gems or 0, `{what}, diamonds`)
			same(seen.ring, case.ring or false, `{what}, ring`)
			same(seen.wreck, case.wreck or false, `{what}, fragments`)
			same(seen.sky, case.sky or false, `{what}, sky`)
			f.says(case[2], what)
			same(#f.effect:GetChildren(), 0, `{what}, effects`)
			-- The screen loads again in the middle of a wait: the old hit mustn't touch the new screen.
			local land = Scenes.contact(f.ground, 1)
			Scenes.broke(f.ground, 1)
			f.effect:ClearAllChildren()
			f.ground:ClearAllChildren()
			f.begin(case[1])
			land()
			same(read(f.ground).gems, case.gems or 0, `{what}, after an older hit`)
			Scenes.clear(f.ground, f.effect)
			f.quiet(`{what}, cleared`)
		end
	end)

	job("speed", function()
		-- At 2x everything takes half the time.
		local f = fight()
		f.tell(state(2, { seals = 4 }), 2)
		task.wait(KIT.SWITCH / 2 + 0.05)
		local seen = read(f.ground)
		check(seen.ring and seen.gems == 4, `the ring's switch at 2x: {seen.gems} diamonds`)
		f.tell(state(3), 2)
		task.wait(KIT.SWITCH / 2 + 0.05)
		check(read(f.ground).sky, "the last switch at 2x")
	end)

	job("over", function()
		for _, how in { "fall", "over", "clear", "reload" } do
			local f = fight(state(3, { lit = 3 }))
			f.tell(state(3, { lit = 4 }))
			Scenes.tribute(f.ground, f.heroes[1], 0.18)
			Scenes.kneel(f.ground, f.heroes[1])
			if how == "fall" then
				Scenes.fall(f.ground)
			elseif how == "over" then
				Scenes.over(f.ground, true)
				task.wait(0.1)
				check(f.ground:FindFirstChild("EmperorGod") ~= nil, "a win takes his seal before he falls")
			elseif how == "clear" then
				Scenes.clear(f.ground, f.effect)
			else
				f.effect:ClearAllChildren()
				f.ground:ClearAllChildren()
			end
			task.wait(3.2)
			f.quiet(how)
			f.tell(state(3, { lit = 1 }))
			f.quiet(`{how}, then one more state`)
		end
		-- Losing to the Judgement itself: his seal stays for the meteor.
		local f = fight(state(3, { lit = 4 }))
		Scenes.hold(f.ground)
		f.tell(state(3))
		Scenes.over(f.ground, false)
		task.wait(0.4)
		check(read(f.ground).sky, "his seal goes before the meteor that ends the fight")
		task.wait(2.6)
		f.quiet("a loss to the Judgement")
	end)

	-- Doom's Judgement. `mine` is the boss's, thrown to the left; the others are the hero's own.
	job("judgement", function()
		check(BossScenes.has(ID), "he has no scene for Doom's Judgement")
		check(BossScenes.word(ID) ~= "KNEEL!", "Doom's Judgement says the Verdict's word")
		local function cast(mine, count)
			local f = fight(state(3, { lit = 4 }))
			local landed, impacts, started = {}, 0, os.clock()
			local caster = if mine then f.boss else f.heroes[1]
			local pieces = {}
			for name, image in SpriteSheets.heroes.DrDemice.ultimateEffects do
				pieces[name] = FighterView.imageArt(image, 1)
			end
			local function spot(view)
				return {
					center = FighterView.center(view),
					feet = FighterView.feet(view),
					root = view.root,
					body = view.body,
					overhead = view.overhead,
					width = view.root.Size.X.Scale,
					height = view.height,
				}
			end
			local scene = {
				effectLayer = f.effect,
				groundLayer = f.ground,
				pieces = if mine then FighterView.ultimatePieces(caster) else pieces,
				hero = spot(caster),
				holdPose = function() end,
				impact = function()
					impacts += 1
				end,
				heal = function() end,
				knockBack = function() end,
				targets = {},
				hits = {},
			}
			for i = 1, count do
				local target = spot(if mine then f.heroes[i] else f.boss)
				scene.targets[i] = target
				scene.hits[i] = {
					target = i,
					spot = target,
					land = function()
						if not landed[i] then
							landed[i] = os.clock() - started
						end
					end,
				}
			end
			if mine then
				Scenes.hold(f.ground)
				BossScenes.play(scene, ID, { awakened = true, count = 0 })
			else
				EmeraldHex.play(scene)
			end
			local flames, sky = {}, nil
			for _, child in f.effect.EmeraldHex:GetChildren() do
				if child.Name == "Flame" then
					table.insert(
						flames,
						(child.Position.X.Scale - scene.hero.feet.X.Scale) * 16 / 9 / scene.hero.height
					)
				end
			end
			table.sort(flames)
			task.wait(0.3)
			sky = f.ground.EmeraldHexSky:FindFirstChild("SkyRune")
			local middle = 0
			for _, target in scene.targets do
				middle += target.feet.X.Scale / count
			end
			local name = if mine then `his Judgement on {count}` else "a hero's Judgement"
			if check(#flames == 2 and sky ~= nil, `{name}: {#flames} flames, circle {sky ~= nil}`) then
				local left, right = if mine then -0.3 else -0.44, if mine then 0.44 else 0.3
				check(math.abs(flames[1] - left) < 0.01, `{name}: a flame at {flames[1]}, not {left}`)
				check(math.abs(flames[2] - right) < 0.01, `{name}: a flame at {flames[2]}, not {right}`)
				local at = sky.Position
				if mine then
					local seal = f.ground.EmperorGod.Sky.Position
					check(math.abs(at.X.Scale - seal.X.Scale) < 0.01, `{name}: the circle isn't round his seal`)
					check(math.abs(at.Y.Scale - seal.Y.Scale) < 0.02, `{name}: the circle isn't level with his seal`)
					check(
						sky.Image == SpriteSheets.heroes.EmperorGod.ultimateEffects.skyRune.image,
						`{name}: the circle isn't gold`
					)
				else
					check(math.abs(at.X.Scale - middle - 0.04) < 0.001, `{name}: the circle moved to {at.X.Scale}`)
					check(math.abs(at.Y.Scale - 0.27) < 0.001, `{name}: the circle moved to {at.Y.Scale}`)
				end
			end
			task.wait(1.6)
			for i = 1, count do
				local time = landed[i]
				check(time ~= nil and time >= 1.05 and time <= 1.85, `{name}: hit {i} landed at {time}`)
			end
			same(impacts, 1, `{name}, impacts`)
			task.wait(1.3)
			Scenes.clear(f.ground, f.effect)
			f.quiet(name)
		end
		for _, made in { { true, 4 }, { true, 1 }, { false, 1 } } do
			cast(made[1], made[2])
		end
	end)

	local running = #jobs
	for _, made in jobs do
		task.spawn(function()
			local ok, why = pcall(made.run)
			check(ok, `{made.name} stopped: {why}`)
			running -= 1
		end)
	end
	local waited = 0
	while running > 0 and waited < 60 do
		waited += task.wait(0.1)
	end
	same(running, 0, "jobs still running after a minute")
	layer:Destroy()
end

-- The real screen, while the stage plays a fight on it. The stage says what's true through attributes on
-- ReplicatedStorage; once that has stood still for a while, the screen must show the same.
function groups.screen()
	local gui = player.PlayerGui
	local world = gui.Battle.Backdrop.Canvas.World
	local ground, effects = world.Ground, world.Effects
	local bossBar = gui.BattleHud:FindFirstChild("BossBar", true)
	local waited = 0
	while replicated:GetAttribute("EmperorStage") == nil and waited < 15 do
		waited += task.wait(0.1)
	end
	if not check(replicated:GetAttribute("EmperorStage") ~= nil, "the stage isn't running") then
		return
	end
	local since, last, seenStates, settled = os.clock(), "", 0, {}
	while replicated:GetAttribute("EmperorStage") ~= nil and waited < 150 do
		waited += task.wait(0.1)
		local truth = replicated:GetAttribute("EmperorStage")
		if truth == nil then
			break
		elseif truth ~= last then
			last, since = truth, os.clock()
		elseif os.clock() - since > 1.9 and settled[truth] == nil then
			settled[truth] = true
			local part, tribute, seals, open, lit = string.match(truth, "(%d) (%d) (%d) (%a+) (%d)")
			if part == nil then
				continue
			end
			seenStates += 1
			local seen = read(ground)
			local what = `on the screen at "{truth}"`
			if seen.verdict == false then
				same(seen.motes, tonumber(tribute), `{what}, motes`)
			end
			same(seen.gems, if part == "3" then tonumber(lit) else tonumber(seals), `{what}, diamonds`)
			same(seen.ring, part == "2" and seals ~= "0", `{what}, ring`)
			same(seen.wreck, part == "2" and seals == "0", `{what}, fragments`)
			same(seen.sky, part == "3", `{what}, sky`)
			local label = bossBar:FindFirstChild("BossName", true).Text
			local words = if part == "3"
				then `DIAMONDS {lit}/4`
				elseif open == "true" then "OPEN"
				elseif seals ~= "0" then `SEALS {seals}`
				elseif tribute ~= "0" then `TRIBUTE {tribute}/5`
				else "EMPEROR GOD"
			check(string.find(label, words, 1, true) ~= nil, `{what}: the bar says "{label}"`)
			local marks = 0
			for _, child in bossBar:GetDescendants() do
				if string.sub(child.Name, 1, 6) == "HpMark" then
					marks += 1
				end
			end
			same(marks, 2, `{what}, marks on his HP bar`)
		end
	end
	check(seenStates >= 4, `only {seenStates} states stood still long enough to look at`)
	task.wait(3.5)
	check(ground:FindFirstChild("EmperorGod") == nil, "his pieces stay after the fight")
	for _, child in effects:GetChildren() do
		check(string.sub(child.Name, 1, 7) ~= "Emperor", `{child.Name} stays after the fight`)
	end
	return `{seenStates} states compared`
end

local notes = {}
for _, name in GROUPS do
	local ok, note = pcall(groups[name])
	check(ok, `{name} stopped: {note}`)
	if ok and note then
		table.insert(notes, note)
	end
end
local leftover = player.PlayerGui.Battle.Backdrop.Canvas:FindFirstChild("EmperorScenesCheck")
if leftover then
	leftover:Destroy()
end
if #problems > 0 then
	return `FAILED {#problems} of {checks} checks:\n` .. table.concat(problems, "\n")
end
return `OK: {checks} checks. ` .. table.concat(notes, "; ")
