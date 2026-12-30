-- Plays gear abilities on the player's real battle screen, one after another, to watch or film their scenes
-- (docs/GEAR_PLAN.md, "The Mythic abilities"). Run it on a Studio playtest's Server; it returns at once and the show
-- goes on by itself. The attribute AbilityStage on ReplicatedStorage says which piece is on ("done" at the end).
-- First stop the player's own battle from the Client, or the two mix:
--   game.ReplicatedStorage.Remotes.BattleRequest:FireServer("SetPaused", true)
-- and afterwards bring it back with FireServer("SetPaused", false) and FireServer("Ready").
-- It's a real BattleSim battle where only the wearer's abilities do something. Nothing is saved or paid.
-- PIECES pick what to play, ENEMIES how many stand there (4 and 1 are worth a look), GAP the seconds for each.
local PIECES = { "Shoutbreaker", "VowOfSilence", "TheUnspoken", "TheLastWord" }
local ENEMIES = 4
local GAP = 3.6
local WEARER, ENEMY = "ColdSoldier", "VibraniumSmuggler"

local replicated = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BattleSim = require(game:GetService("ServerScriptService").Server.Battle.BattleSim)
local remote = replicated.Remotes.BattleEvents
local player = game:GetService("Players"):GetPlayers()[1]

local function show(id: string)
	local battle = BattleSim.new(
		{
			{ id = WEARER, slot = 1, level = 80, grade = 0, pieces = { { gearId = id, quality = 1 } } },
			{ id = "Magika", slot = 2, level = 80, grade = 0 },
		} :: any,
		Random.new(771),
		1,
		false,
		nil,
		{
			key = "STAGE",
			difficulty = "Normal",
			rounds = { table.create(ENEMIES, ENEMY) },
			hpScale = 1000,
			attackScale = 1,
		} :: any
	)
	battle.auto = false
	-- Everybody walks in before the screen sees anything, and then only stands there.
	for _ = 1, 60 do
		BattleSim.step(battle, 1 / 30)
	end
	for _, fighter in battle.fighters :: { any } do
		fighter.cooldown, fighter.specialTimer = 1000, 1000
	end
	local clock = { battle = battle, owed = 0, speed = 1 }
	local function play(seconds: number)
		local till = battle.elapsed + seconds
		while battle.elapsed < till and battle.phase ~= "Over" do
			local events, interval = BattleSim.advance(clock :: any, RunService.Heartbeat:Wait())
			if #events > 0 then
				remote:FireClient(player, "Events", events, interval)
			end
		end
	end
	remote:FireClient(player, "Snapshot", BattleSim.snapshot(battle), 1, false, false)
	play(0.8)
	replicated:SetAttribute("AbilityStage", id)
	local hero: any = battle.fighters[1]
	local ability = hero.abilities[1]
	ability.timer = 0
	BattleSim.requestAbility(battle, hero.id, ability.slot)
	play(GAP - 0.8)
end

task.spawn(function()
	for _, id in PIECES do
		show(id)
	end
	replicated:SetAttribute("AbilityStage", "done")
end)
return `playing {table.concat(PIECES, ", ")} against {ENEMIES}`
