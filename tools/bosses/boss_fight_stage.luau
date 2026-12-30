-- Plays one of the five boss fights on the player's real battle screen, act by act (docs/BOSS_FIGHTS.md), to
-- watch or film their scenes: they're in no mode yet. Run it on a Studio playtest's Server; it returns at once and
-- the fight goes on by itself. The attribute BossStage on ReplicatedStorage says which act is on.
-- First stop the player's own battle from the Client, or the two mix:
--   game.ReplicatedStorage.Remotes.BattleRequest:FireServer("SetPaused", true)
-- and afterwards bring it back with FireServer("SetPaused", false) and FireServer("Ready").
-- It's a real BattleSim battle with heroes who can't fall, moved along by hand. Nothing is saved or paid.
-- BOSS and ACTS pick what to play (no ACTS: all of his). SPEED is the battle's speed: 1 to 3, or 0.2 to look at
-- a scene frame by frame. LOOSE lets everybody fight on their own instead, until one side is down.
local BOSS = "DunphyBoss"
local ACTS = nil
local SPEED = 1
local LOOSE = false
local SQUAD = { "Mpaku", "AgentHero", "ArrowHero", "NicholasFurios" }

local replicated = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BattleSim = require(game:GetService("ServerScriptService").Server.Battle.BattleSim)
local BossFights = require(replicated.Features.Bosses.BossFights)
local KIT = BossFights.KITS[BOSS]
local remote = replicated.Remotes.BattleEvents
local player = game:GetService("Players"):GetPlayers()[1]

local ORDER = {
	DunphyBoss = { "shots", "south", "duck", "last", "quack", "end" },
	GrandgantoBoss = { "strike", "arms", "stare", "blink", "grab", "free", "end" },
	ApilfiskBoss = { "hide", "breath", "swallow", "end" },
	DwelleranBoss = { "bites", "dinner", "back", "dark", "light", "end" },
	HydraBoss = { "breath", "together", "cut", "burn", "heal", "choke", "end" },
}

local team = {}
for slot, id in SQUAD do
	team[slot] = { id = id, slot = slot, level = 60, grade = 2 }
end
local battle = BattleSim.new(team, Random.new(2026), 1, false, nil, BossFights.plan(BOSS))
local him, view = battle.raid.boss, battle.raid.view
local heroes = {}
for _, fighter in battle.fighters do
	if fighter.side == "Hero" then
		table.insert(heroes, fighter)
		if not LOOSE then
			fighter.maxHp, fighter.hp = 900000, 900000
			fighter.energyRate, fighter.chargeInterval, fighter.energy = 0, 0, 60
			fighter.dodge, fighter.critChance = 0, 0
			fighter.attack = 1000
		end
	end
end
if not LOOSE then
	him.maxHp, him.hp, him.critChance = 400000, 400000, 0
	him.attack = 9000
	him.specialTimer = 1000
	him.cooldown = 1000
end

local clock = { battle = battle, owed = 0, speed = SPEED }
-- Plays on for this many seconds of the fight (a cut-in stops its clock).
local function play(seconds)
	local till = battle.elapsed + seconds
	while battle.elapsed < till and battle.phase ~= "Over" do
		local events, interval = BattleSim.advance(clock, RunService.Heartbeat:Wait())
		if #events > 0 then
			remote:FireClient(player, "Events", events, interval)
		end
	end
end
local function quietly(seconds)
	local till = battle.elapsed + seconds
	while battle.elapsed < till do
		BattleSim.step(battle, 1 / 30)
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
local function special(seconds)
	him.specialTimer = 0
	play(0.1)
	him.specialTimer = 1000
	play(seconds)
end
-- To the line with the next hit.
local function toLine(go)
	him.hp = math.ceil(him.maxHp * him.staged.line) + 1
	him.staged.duckAt = nil
	heroes[3].cooldown = 0
	go(0.5)
	go(BossFights.SWITCH + 0.3)
	rest(true)
	him.specialTimer = 1000
end
local function part(number, go)
	while view.part < number do
		toLine(go)
	end
end

local acts = {}
-- Dunphy
function acts.shots()
	him.cooldown = 0
	play(KIT.SHOT_EVERY * 5 + 0.4)
	him.cooldown = 1000
	rest(false)
	play(KIT.RELOAD + 0.6)
	rest(true)
	him.cooldown = 1000
end
function acts.south()
	special(3)
end
function acts.duck()
	part(2, play)
	play(0.3)
	ultimate(3, 2.6)
	ultimate(4, 2.6)
end
function acts.last()
	part(3, play)
	play(4.5)
end
function acts.quack()
	part(3, play)
	special(4)
end
-- Grandganto
function acts.strike()
	him.cooldown = 0
	play(3.4)
	him.cooldown = 1000
end
function acts.arms()
	special(2.6)
end
function acts.stare()
	him.staged.turnAt = battle.elapsed + 4
	view.staged.up = true
	him.staged.changed = true
	ultimate(3, 2.6)
end
function acts.blink()
	him.staged.turnAt = battle.elapsed
	play(1)
	rest(false)
	play(2.4)
	rest(true)
end
function acts.grab()
	part(2, play)
	him.staged.grabAt = 0
	play(KIT.GRAB_SECONDS + 1)
end
function acts.free()
	part(2, play)
	him.staged.grabAt = 0
	play(0.8)
	rest(false)
	play(6)
	rest(true)
end
-- Apilfisk
function acts.hide()
	him.cooldown = 0
	heroes[3].critChance = 1
	heroes[3].cooldown = 0
	play(1)
	heroes[3].critChance = 0
	rest(false)
	play(2)
	rest(true)
	him.cooldown = 1000
end
function acts.breath()
	if BOSS == "HydraBoss" then
		him.cooldown = 0
		play(3.8)
		him.cooldown = 1000
	else
		special(2.4)
	end
end
function acts.swallow()
	part(2, play)
	him.staged.swallowAt = 0
	play(KIT.SWALLOW_SECONDS + 1.2)
end
-- Dwelleran
function acts.bites()
	him.cooldown = 0
	play(1.3 * 13)
	him.cooldown = 1000
end
function acts.dinner()
	special(2.6)
end
function acts.back()
	ultimate(3, 2.6)
end
function acts.dark()
	part(2, play)
	rest(false)
	him.cooldown = 0
	play(3)
	rest(true)
	him.cooldown = 1000
end
function acts.light()
	part(2, play)
	ultimate(3, KIT.LIGHT + 1.2)
end
-- Hydra
function acts.together()
	special(2.6)
end
local function chop()
	heroes[3].attack = him.maxHp * KIT.CUT_AT
	heroes[3].cooldown = 0
	play(0.6)
	heroes[3].attack = 1000
	heroes[3].cooldown = 1000
end
function acts.cut()
	chop()
	play(KIT.STUMP + 1)
end
function acts.burn()
	chop()
	ultimate(3, 2.8)
end
function acts.heal()
	part(2, play)
	him.staged.regrowAt = battle.elapsed + 2
	rest(false)
	play(3)
	rest(true)
end
function acts.choke()
	part(2, play)
	him.staged.window = him.maxHp
	him.staged.regrowAt = battle.elapsed + 0.4
	play(2.4)
end
acts["end"] = function()
	part(#KIT.LINES + 1, play)
	-- (In the dark an arrow can miss.)
	for _ = 1, 12 do
		if battle.phase ~= "Over" then
			him.hp = 1
			heroes[3].cooldown = 0
			play(0.8)
		end
	end
end

local list = ACTS or ORDER[BOSS]
-- Walks everybody in before the screen sees anything.
quietly(2)
him.specialTimer = if LOOSE then him.specialTimer else 1000
if not LOOSE then
	rest(true)
	him.cooldown = 1000
end

task.spawn(function()
	remote:FireClient(player, "Snapshot", BattleSim.snapshot(battle), SPEED, false, false)
	replicated:SetAttribute("BossStage", "start")
	play(0.4)
	if LOOSE then
		battle.auto = true
		while battle.phase ~= "Over" do
			play(1)
		end
	else
		for _, name in list do
			replicated:SetAttribute("BossStage", name)
			acts[name]()
		end
	end
	replicated:SetAttribute("BossStage", "done")
end)
return `playing {BOSS}: {if LOOSE then "a loose fight" else table.concat(list, ", ")} at {SPEED}x`
