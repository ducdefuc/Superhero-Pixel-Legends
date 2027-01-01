--!strict
-- An arena fight on screen (docs/ARENA.md): the challenge's stage (DuelMenu) in the colosseum, FORFEIT's question,
-- a new rank's scene (ArenaRankUp), and the result with the points, tokens and rank it changed. The server fights it (ArenaSession).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ArenaConfig = require(ReplicatedStorage.Features.Arena.ArenaConfig)
local ArenaRules = require(ReplicatedStorage.Features.Arena.ArenaRules)
local ArenaWeeks = require(ReplicatedStorage.Features.Arena.ArenaWeeks)
local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local DuelMenu = require(script.Parent.Parent.Players.DuelMenu)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local PixelCanvas = require(script.Parent.Parent.UI.PixelCanvas)
local ResultKit = require(script.Parent.Parent.UI.ResultKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local ArenaKit = require(script.Parent.ArenaKit)
local ArenaRankUp = require(script.Parent.ArenaRankUp)
local ArenaTheme = require(script.Parent.ArenaTheme)

local C = SuperheroTheme.COLORS
local LOOK = ArenaTheme.COLORS
-- The teams' plates in the fight and on its result.
local PLATES = { top = LOOK.StoneTop, bottom = LOOK.StoneBottom, slice = UiIcons.Arena.FrameStone }
local BUTTONS = SuperheroTheme.BUTTONS
local at = UDim2.fromScale

local WIN = C.EmeraldLight
local LOSS = C.CrimsonLight

export type ArenaFight = {
	-- A message of the Arena remote. Returns whether it belonged to a fight.
	event: (kind: string, value: any) -> boolean,
	active: () -> boolean,
}

local ArenaFight = {}

local function clock(seconds: number): string
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function modal(parent: Frame, name: string, title: string, size: UDim2): SuperheroTheme.Modal
	local made = SuperheroTheme.modal({ parent = parent, name = name, title = title, size = size })
	made.shade.ZIndex = 70
	ArenaTheme.dress(made)
	return made
end

-- `send` asks the server; `onStart` runs as a fight comes up, `onEnd` once it's gone, with a message if the server
-- broke it off. `setAuto` keeps AUTO for the next fight. `needsPass`: 3X was tapped without its pass.
function ArenaFight.create(
	parent: Frame,
	send: (action: string, value: any?) -> (),
	onStart: () -> (),
	onEnd: (message: string?) -> (),
	setAuto: (on: boolean) -> (),
	needsPass: () -> ()
): ArenaFight
	local prompt = modal(parent, "ArenaForfeit", "FORFEIT?", at(0.52, 0.46))
	local result = modal(parent, "ArenaResult", "ARENA", at(0.62, 0.74))
	local shade = MenuKit.blankButton("ArenaBackdrop", C.Ink, at(-1, -1), at(3, 3), parent)
	shade.ZIndex = 65
	shade.Visible = false
	local stage = MenuKit.frame("ArenaStage", C.Ink, at(1 / 3, 1 / 3), at(1 / 3, 1 / 3), shade)
	stage.BackgroundTransparency = 1
	stage.ZIndex = 2
	stage.ClipsDescendants = false

	local viewportScale = Vector2.new(1, 1)
	local data: any = nil
	local scene: any = nil
	local speed = 1
	-- Ends the rank up scene, while there's one.
	local endRankUp: (() -> ())? = nil
	PixelCanvas.onViewportScaleChanged(parent.Parent :: Frame, function(x: number, y: number)
		viewportScale = Vector2.new(x, y)
		if scene then
			scene.resize(x, y)
		end
	end)

	local function clear()
		if scene then
			scene.cleanup()
		end
		stage:ClearAllChildren()
		scene = nil
	end
	local function stay()
		SoundPlayer.play("ui_click")
		prompt.shade.Visible = false
	end
	local function leave()
		SoundPlayer.play("ui_click")
		send("Return")
	end
	prompt.closeButton.root.Activated:Connect(stay)
	result.closeButton.root.Activated:Connect(leave)

	ResultKit.tile(
		prompt.content,
		"Warning",
		at(0.042, 0.07),
		at(0.916, 0.45),
		UiIcons.Arena.Ticket,
		"LEAVING COUNTS AS",
		"DEFEAT",
		LOSS
	)
	ResultKit.button(prompt.content, "Forfeit", "FORFEIT", 0.042, 0.62, 0.43, 0.236, BUTTONS.Red, function()
		SoundPlayer.play("ui_click")
		send("Forfeit")
	end)
	ResultKit.button(prompt.content, "Stay", "STAY", 0.528, 0.62, 0.43, 0.236, BUTTONS.Cyan, stay)

	-- The points on the way to the next rank, from where they were to where they are.
	local function rankPlate(body: Frame, changed: any)
		local up = changed.rank > changed.rankBefore
		local rank = ArenaRules.rankAt(changed.rank)
		local card = ArenaTheme.card("Rank", at(0.018, 0.69), at(0.964, 0.15), body, 22, 0.28)
		ArenaTheme.trim(card, up, rank.color:Lerp(C.White, 0.3))
		-- The crest stands out of its plate.
		local crest, showCrest = ArenaKit.rankBadge(card, at(0.064, 0.48), at(0.13, 1.45), 26)
		crest.AnchorPoint = Vector2.new(0.5, 0.5)
		showCrest(changed.rank)
		ArenaKit.text(
			card,
			"Name",
			if up then `RANK UP! {rank.name}` else rank.name,
			if up then LOOK.Gold else rank.color:Lerp(C.White, 0.4),
			0.135,
			0.13,
			0.42,
			0.38,
			ArenaKit.LEFT,
			24
		)
		local following, now = ArenaRules.nextRank(changed.after, changed.rank)
		local _, before = ArenaRules.nextRank(changed.before, changed.rank)
		ArenaKit.text(
			card,
			"Next",
			if following then `{changed.after} / {following.from} POINTS` else `{changed.after} POINTS`,
			LOOK.Sand,
			0.56,
			0.15,
			0.42,
			0.32,
			ArenaKit.RIGHT,
			24
		)
		local meter = SuperheroTheme.meter({
			name = "Points",
			position = at(0.135, 0.57),
			size = at(0.845, 0.28),
			parent = card,
			fillLight = rank.color:Lerp(C.White, 0.3),
			fillMain = rank.color,
			zIndex = 24,
		})
		meter.setValue(before)
		meter.setValue(now, 0.8)
	end

	local function summary(value: any)
		local body = result.content
		body:ClearAllChildren()
		local won = value.outcome == "VICTORY"
		local changed = value.changed
		result.titleLabel.Text = if value.about.revenge then "REVENGE" else "ARENA"
		ArenaKit.text(body, "Outcome", value.outcome, if won then WIN else LOSS, 0.065, 0.03, 0.87, 0.125, nil, 22)
		ArenaKit.text(
			body,
			"Reason",
			`{value.reason}   •   {clock(value.seconds)}`,
			LOOK.Gold,
			0.05,
			0.165,
			0.9,
			0.05,
			nil,
			22
		)
		DuelMenu.teamPanels(body, data, value, value.about.name, 0.235, 0.3, PLATES)
		if changed then
			local points = if changed.points >= 0 then `+{changed.points}` else `{changed.points}`
			ResultKit.tile(
				body,
				"Points",
				at(0.018, 0.555),
				at(0.47, 0.12),
				UiIcons.Arena.Ranks[changed.rank],
				"POINTS",
				points,
				if won then WIN elseif changed.points < 0 then LOSS else C.SteelLight
			)
			ResultKit.tile(
				body,
				"Tokens",
				at(0.512, 0.555),
				at(0.47, 0.12),
				UiIcons.Arena.Token,
				"ARENA TOKENS",
				`+{changed.tokens}`,
				C.GoldLight
			)
			rankPlate(body, changed)
		end
		ResultKit.button(body, "Continue", "CONTINUE", 0.205, 0.86, 0.59, 0.125, BUTTONS.Green, leave)
		SoundPlayer.play(if won then "battle_boss_defeat" else "battle_defeat")
		result.shade.Visible = true
		if won then
			for _, x in { 0.24, 0.76 } do
				ArenaTheme.laurel(body, x, 0.09, 0.17, LOOK.Gold, 22)
			end
			ArenaTheme.petals(body, 30)
		end
	end

	local function start(value: any)
		onStart()
		data = value
		prompt.shade.Visible = false
		result.shade.Visible = false
		shade.Visible = true
		clear()
		local about = value.about
		local rule = ArenaWeeks.byId[about.week]
		-- The stage names the other side from the challenge's data.
		data.name = about.name
		speed = value.speed
		scene = DuelMenu.stage(
			stage,
			data,
			function()
				if scene and not result.shade.Visible then
					SoundPlayer.play("ui_click")
					prompt.shade.Visible = true
				end
			end,
			viewportScale,
			{
				rival = about.name,
				banner = if about.revenge then "REVENGE" else "ARENA",
				bannerLine = if rule then `{rule.name}: {string.upper(rule.text)}` else `YOU  VS  {about.name}`,
				seconds = ArenaConfig.FIGHT_SECONDS,
				map = "ArenaColosseum",
				plates = PLATES,
				auto = value.auto,
				onAuto = function(on: boolean)
					setAuto(on)
					send("Auto", on)
				end,
				speed = speed,
				onSpeed = function()
					local index = table.find(BattleConfig.SPEEDS, speed) or 0
					send("Speed", BattleConfig.SPEEDS[index % #BattleConfig.SPEEDS + 1])
				end,
				onUltimate = function(fighterId: number)
					send("Ultimate", fighterId)
				end,
			}
		)
		DuelMenu.whenLoaded(value.roster, function()
			send("Loaded", value.id)
		end)
	end

	local frames = RunService.RenderStepped:Connect(function()
		if scene then
			scene.animate()
		end
	end)
	parent.Destroying:Connect(function()
		frames:Disconnect()
		clear()
	end)

	return {
		active = function(): boolean
			return data ~= nil
		end,
		event = function(kind: string, value: any): boolean
			if kind == "Start" then
				start(value)
			elseif kind ~= "Step" and kind ~= "Speed" and kind ~= "Result" and kind ~= "Close" then
				return false
			elseif data == nil or value.id ~= data.id then
				return true
			elseif kind == "Step" and scene then
				scene.update(value)
			elseif kind == "Speed" and scene then
				speed = value.speed
				scene.setSpeed(speed)
				if value.locked then
					needsPass()
				end
			elseif kind == "Result" and scene then
				scene.finished()
				prompt.shade.Visible = false
				local changed = value.changed
				if changed and changed.rank > changed.rankBefore then
					endRankUp = ArenaRankUp.play(parent, changed.rankBefore, changed.rank, function()
						endRankUp = nil
						summary(value)
					end)
				else
					summary(value)
				end
			elseif kind == "Close" then
				if endRankUp then
					endRankUp()
					endRankUp = nil
				end
				prompt.shade.Visible = false
				result.shade.Visible = false
				shade.Visible = false
				clear()
				data = nil
				onEnd(value.message)
			end
			return true
		end,
	}
end

return ArenaFight
