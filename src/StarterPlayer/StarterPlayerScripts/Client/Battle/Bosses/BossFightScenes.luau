--!strict
-- The five boss fights on the screen (docs/BOSS_FIGHTS.md): Dunphy the Duck, Grandganto, Apilfisk, Dwelleran and
-- Hydra. BattleView tells this module when their fight comes on the screen (begin), when the battle says something
-- new about the boss (state) and what just happened (cue; StagedBosses lists them); each boss's own module draws it.
-- What stays on the screen is in one frame on the ground layer and one on the effect layer, and is built from the
-- state alone, so a rejoin shows it again. BattleView calls all of this inside SceneClock.run.
local BattleTypes = require(game:GetService("ReplicatedStorage").Features.Battle.BattleTypes)
local BossFights = require(game:GetService("ReplicatedStorage").Features.Bosses.BossFights)
local FightKit = require(script.Parent.FightKit)
local Grandganto = require(script.Parent.GrandgantoScenes)
local Apilfisk = require(script.Parent.ApilfiskScenes)
local Dunphy = require(script.Parent.DunphyScenes)

type State = BattleTypes.RaidState
type Fighter = FightKit.Fighter
type Show = FightKit.Show

local MODULES: { [string]: FightKit.Module } = {
	DunphyBoss = Dunphy,
	GrandgantoBoss = Grandganto,
	ApilfiskBoss = Apilfisk,
	DwelleranBoss = require(script.Parent.DwelleranScenes),
	HydraBoss = require(script.Parent.HydraScenes),
} :: any
local LINES: { [string]: { number } } = {}
for id, kit in BossFights.KITS :: { [string]: any } do
	LINES[id] = kit.LINES
end

-- What an ultimate's hit does to him: it shows as the hit lands, not as the battle deals it (wait).
local BY_HIT: { [string]: boolean } = { SoulsBack = true, Burned = true, Loose = true, Cut = true }

local BossFightScenes = {}
-- When the hit of Grandganto's arm lands.
BossFightScenes.STRIKE = Grandganto.STRIKE

local shows: { [Frame]: Show } = setmetatable({}, { __mode = "k" }) :: any

local function current(ground: Frame): Show?
	local show = shows[ground]
	return if show and show.back.Parent and show.front.Parent then show else nil
end

local function relabel(show: Show)
	show.host.relabel(
		`{string.upper(BossFights.byId[show.boss.info.defId].name)}  •  {MODULES[show.boss.info.defId].label(show)}`
	)
end

function BossFightScenes.has(bossId: string?): boolean
	return bossId ~= nil and MODULES[bossId] ~= nil
end

-- The shares of his HP his next parts start at.
function BossFightScenes.lines(bossId: string): { number }
	return LINES[bossId] or {}
end

local function layer(parent: Frame, name: string, zIndex: number): Frame
	local old = parent:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromScale(1, 1)
	frame.ZIndex = zIndex
	frame.Parent = parent
	return frame
end

-- The fight comes on the screen, at its start or in the middle (a rejoin): what stays is just there.
function BossFightScenes.begin(ground: Frame, effect: Frame, boss: Fighter, state: State, host: FightKit.Host)
	local module, staged = MODULES[boss.info.defId], state.staged
	if module == nil or staged == nil then
		return
	end
	local show: Show = {
		boss = boss,
		pieces = FightKit.pieces(boss),
		host = host,
		ground = ground,
		effect = effect,
		back = layer(ground, "BossFight", 1),
		front = layer(effect, "BossFight", 0),
		part = state.part,
		staged = staged,
		over = false,
		waits = {},
		told = nil,
		keep = {},
	}
	shows[ground] = show
	module.begin(show)
	relabel(show)
end

local function tell(show: Show, state: State)
	local staged = state.staged
	if staged == nil or show.over then
		return
	end
	local before, partBefore = show.staged, show.part
	show.staged, show.part = staged, state.part
	MODULES[show.boss.info.defId].state(show, before, partBefore)
	relabel(show)
end

-- Shows what waited, oldest first, and then his state.
local function flush(show: Show)
	local waits, told = show.waits, show.told
	show.waits, show.told = {}, nil
	for _, fn in waits do
		fn()
	end
	if told then
		tell(show, told)
	end
end

function BossFightScenes.state(ground: Frame, state: State)
	local show = current(ground)
	if show == nil then
		return
	end
	if #show.waits == 0 then
		tell(show, state)
		return
	end
	show.told = state
	if state.part ~= show.part then
		-- The next part doesn't wait for anything.
		flush(show)
	end
end

function BossFightScenes.byHit(what: string): boolean
	return BY_HIT[what] == true
end

-- `fn` (a cue) waits for the hit that brought it, and his state with it. Returns what to run as the hit lands.
function BossFightScenes.wait(ground: Frame, fn: () -> ()): () -> ()
	local show = current(ground)
	if show == nil then
		return function() end
	end
	table.insert(show.waits, fn)
	return function()
		if current(ground) == show and table.find(show.waits, fn) then
			flush(show)
		end
	end
end

function BossFightScenes.cue(ground: Frame, what: string, group: { Fighter }, name: string?)
	local show = current(ground)
	if show and not (show.over and what ~= "Spit" and what ~= "Loose" and what ~= "SoulsBack") then
		MODULES[show.boss.info.defId].cue(show, what, group, name)
	end
end

-- How long the hits that come with a cue take to reach their heroes (scene seconds), or nil if it has none.
function BossFightScenes.lands(bossId: string, what: string): number?
	local module = MODULES[bossId]
	return if module then module.lands[what] else nil
end

-- His ultimate is cast. Returns whether that's all there is to show for now: its hits have cues of their own.
function BossFightScenes.cast(ground: Frame): boolean
	local show = current(ground)
	local cast = if show then MODULES[show.boss.info.defId].cast else nil
	if show and cast then
		cast(show)
		return true
	end
	return false
end

-- He attacks. Returns whether his attack has a scene of its own, which hits after STRIKE seconds, instead of a
-- shot that flies.
function BossFightScenes.attack(ground: Frame, hero: Fighter): boolean
	local show = current(ground)
	if show == nil or show.over then
		return false
	end
	if show.boss.info.defId == "GrandgantoBoss" then
		Grandganto.strike(show, hero)
		return true
	elseif show.boss.info.defId == "DunphyBoss" then
		Dunphy.shot(show)
	end
	return false
end

-- A hero's hit on him comes from the inside (Swallowed Whole): draws it, and returns whether it did.
function BossFightScenes.fromInside(ground: Frame, hero: Fighter): boolean
	local show = current(ground)
	if show and show.boss.info.defId == "ApilfiskBoss" and Apilfisk.inside(show, hero) then
		Apilfisk.kick(show)
		return true
	end
	return false
end

-- He fell, or the fight is over: nobody is held any more, and nothing stays. `stands`: he won it.
function BossFightScenes.over(ground: Frame, stands: boolean?)
	local show = current(ground)
	if show == nil or show.over then
		return
	end
	flush(show)
	show.over = true
	local clear = MODULES[show.boss.info.defId].clear
	if clear then
		clear(show)
	end
	FightKit.leave(show, stands == true)
end

return BossFightScenes
