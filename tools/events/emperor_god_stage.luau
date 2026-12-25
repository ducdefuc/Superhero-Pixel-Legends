-- Plays Emperor God's fight on the player's real battle screen, act by act (docs/EMPEROR_GOD.md, batch EG6),
-- for tools/events/verify_emperor_god_scenes.luau's "screen" group and for filming the scenes. Run it on a
-- Studio playtest's Server; it returns at once and the fight goes on by itself.
-- First stop the player's own battle from the Client, or the two mix:
--   game.ReplicatedStorage.Remotes.BattleRequest:FireServer("SetPaused", true)
-- and afterwards bring it back with FireServer("SetPaused", false) and FireServer("Ready").
-- It's a real BattleSim battle with heroes who can't fall, moved along by hand. Nothing is saved or paid.
-- ACTS picks what to play; SPEED is the battle's speed (1 to 3); HOLD keeps the first frame that long.
local SPEED = 1
local HOLD = 0
local ACTS = { "tribute", "verdict", "ring", "seals", "open", "sky", "decree", "judgement", "end" }
local SQUAD = { "Mpaku", "AgentHero", "ArrowHero", "NicholasFurios" }

local replicated = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BattleSim = require(game:GetService("ServerScriptService").Server.Battle.BattleSim)
local Definitions = require(replicated.Features.Raids.RaidsDefinitions)
local Rules = require(replicated.Features.Raids.RaidsRules)
local KIT = require(replicated.Features.Raids.RaidsConfig).KITS.EMPEROR
local remote = replicated.Remotes.BattleEvents
local player = game:GetService("Players"):GetPlayers()[1]

local team = {}
for slot, id in SQUAD do
	team[slot] = { id = id, slot = slot, level = 60, grade = 2 }
end
local battle = BattleSim.new(team, Random.new(2026), 1, false, nil, Rules.plan(Definitions.byId.EmperorGodBoss, 1))
local him, view = battle.raid.boss, battle.raid.view
local heroes = {}
for _, fighter in battle.fighters do
	table.insert(heroes, fighter)
	fighter.maxHp, fighter.hp = 900000, 900000
	fighter.energyRate, fighter.chargeInterval, fighter.energy = 0, 0, 60
	fighter.dodge, fighter.critChance = 0, 0.1
	fighter.attack = 1000
end
him.maxHp, him.hp, him.critChance = 260000, 260000, 0
him.attack = 9000
him.specialTimer = 1000

local clock = { battle = battle, owed = 0, speed = SPEED }
local function say()
	replicated:SetAttribute(
		"EmperorStage",
		`{view.part} {view.tribute} {view.seals} {view.open} {view.lit} {battle.elapsed // 1000}`
	)
end
-- Plays on for this many seconds of the fight (a cut-in stops its clock).
local function play(seconds)
	local till = battle.elapsed + seconds
	while battle.elapsed < till and battle.phase ~= "Over" do
		local events, interval = BattleSim.advance(clock, RunService.Heartbeat:Wait())
		if #events > 0 then
			remote:FireClient(player, "Events", events, interval)
			say()
		end
	end
end
local function rest(on)
	for _, fighter in heroes do
		fighter.cooldown = if on then 1000 else 0.2 * fighter.slot
	end
end
local function ultimate(slot, seconds)
	heroes[slot].energy = 100
	BattleSim.requestUltimate(battle, heroes[slot].id)
	play(seconds)
end
-- To the line with the next hit.
local function toLine(share)
	him.hp = math.ceil(him.maxHp * share) + 1
	heroes[3].cooldown = 0
	play(0.4)
end

local acts = {}
-- Every bolt takes a Tribute.
function acts.tribute()
	for _ = 1, KIT.TRIBUTE_CAP do
		him.attacks = KIT.TRIBUTE_EVERY - 1
		him.cooldown = 0
		play(1.1)
	end
	play(1.2)
end
function acts.verdict()
	him.cooldown = 1000
	him.specialTimer = 0
	play(2.2)
	him.specialTimer = 1000
	play(2.8)
end
function acts.ring()
	toLine(KIT.LINES[1])
	him.specialTimer = 1000
	rest(true)
	play(KIT.SWITCH + 2.2)
end
function acts.seals()
	him.specialTimer = 1000
	ultimate(1, 2.6)
	ultimate(3, 2.6)
	ultimate(4, 2.6)
end
function acts.open()
	him.specialTimer = 1000
	ultimate(2, 3)
	rest(false)
	play(KIT.REFORM - 3 + 0.2)
	him.specialTimer = 1000
	rest(true)
	play(2.4)
end
function acts.sky()
	rest(true)
	toLine(KIT.LINES[2])
	play(KIT.SWITCH + 0.2)
end
function acts.decree()
	him.cooldown = 0
	play(2.2)
	ultimate(3, 1.6)
	him.cooldown = 0
	play(1)
end
function acts.judgement()
	local waited = 0
	while view.lit > 0 or waited < 3 do
		play(0.2)
		waited += 0.2
	end
	play(1.8)
end
acts["end"] = function()
	him.hp = 1
	heroes[3].cooldown = 0
	play(1.5)
end
local function quietly(seconds)
	local till = battle.elapsed + seconds
	while battle.elapsed < till do
		BattleSim.step(battle, 1 / 30)
	end
end
-- Walks the heroes in, and goes to the part the first act needs, before the screen sees anything.
quietly(2)
local first = ACTS[1]
if first ~= "tribute" and first ~= "ring" then
	if first == "verdict" then
		view.tribute = KIT.TRIBUTE_CAP
	else
		him.hp = math.ceil(him.maxHp * KIT.LINES[1]) + 1
		heroes[3].cooldown = 0
		quietly(KIT.SWITCH + 0.4)
		him.specialTimer = 1000
	end
	if first ~= "verdict" and first ~= "seals" and first ~= "open" and first ~= "sky" then
		him.hp = math.ceil(him.maxHp * KIT.LINES[2]) + 1
		heroes[3].cooldown = 0
		quietly(KIT.SWITCH + 0.4)
	elseif first == "open" then
		view.seals = 1
	end
end

task.spawn(function()
	say()
	remote:FireClient(player, "Snapshot", BattleSim.snapshot(battle), SPEED, false, false)
	task.wait(HOLD)
	play(0.6)
	for _, name in ACTS do
		acts[name]()
	end
	task.wait(1)
	replicated:SetAttribute("EmperorStage", nil)
end)
return `playing: {table.concat(ACTS, ", ")} at {SPEED}x`
