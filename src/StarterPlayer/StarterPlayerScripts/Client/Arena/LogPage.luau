--!strict
-- The arena's LOG tab: the attacks on your DEFENSE team, newest first, with a whole shield where it held and a broken
-- one where it didn't, and REVENGE on whoever made them (the first one each day needs no ticket).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaConfig = require(ReplicatedStorage.Features.Arena.ArenaConfig)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local PlayerPortrait = require(script.Parent.Parent.UI.PlayerPortrait)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local ArenaKit = require(script.Parent.ArenaKit)
local ArenaTheme = require(script.Parent.ArenaTheme)

local C = SuperheroTheme.COLORS
local LOOK = ArenaTheme.COLORS
local BUTTONS = SuperheroTheme.BUTTONS
local at = UDim2.fromScale
-- Seconds without an answer before REVENGE can be pressed again.
local PATIENCE = 4

type Row = { set: (attack: PlayerDataTypes.ArenaAttack?, free: boolean) -> () }

local LogPage = {}

local function buildRow(list: MoreKit.List, order: number, context: ArenaKit.Context, revenge: (id: string) -> ()): Row
	local root = ArenaTheme.card(`Attack{order}`, UDim2.new(), UDim2.fromOffset(10, 10), list.frame, 6, 0.28)
	root.LayoutOrder = order
	local picture = MenuKit.portrait("Picture", at(0.078, 0.14), at(0.72, 0.72), root, true)
	picture.SizeConstraint = Enum.SizeConstraint.RelativeYY
	picture.ZIndex = 8
	local shield = ArenaKit.icon(root, "Shield", "", 0.04, 0.5, 0.78)
	local name = ArenaKit.text(root, "Name", "", C.White, 0.168, 0.14, 0.32, 0.38, ArenaKit.LEFT)
	local about = ArenaKit.text(root, "About", "", LOOK.Dust, 0.168, 0.56, 0.32, 0.28, ArenaKit.LEFT)
	local how = ArenaKit.text(root, "How", "", C.White, 0.5, 0.25, 0.19, 0.5)
	local token = ArenaKit.icon(root, "Token", UiIcons.Arena.Token, 0.725, 0.5, 0.55)
	local tokens = ArenaKit.text(root, "Tokens", "", LOOK.Gold, 0.75, 0.28, 0.06, 0.44, ArenaKit.LEFT)
	local button = MoreKit.button("Revenge", "REVENGE", at(0.82, 0.14), at(0.165, 0.72), root, "Red", 9)
	local shown = ""
	button.root.Activated:Connect(function()
		revenge(shown)
	end)
	return {
		set = function(attack: PlayerDataTypes.ArenaAttack?, free: boolean)
			root.Visible = attack ~= nil
			if attack == nil then
				return
			end
			shown = attack.id
			PlayerPortrait.showHero(picture, attack.icon)
			name.Text = `@{attack.name}`
			about.Text =
				`POWER {SuperheroTheme.powerText(attack.power, true)}  •  {ArenaKit.ago(context.now() - attack.at)}`
			how.Text = if attack.held then "YOU HELD" else "THEY WON"
			how.TextColor3 = if attack.held then C.EmeraldLight else C.CrimsonLight
			shield.Image = if attack.held then UiIcons.Arena.ShieldHeld else UiIcons.Arena.ShieldBroken
			ArenaTheme.trim(root, false, how.TextColor3:Lerp(C.White, 0.35))
			token.Visible = attack.tokens > 0
			tokens.Text = if attack.tokens > 0 then `+{attack.tokens}` else ""
			button.setText(if attack.revenged then "DONE" else "REVENGE")
			button.setPalette(if free and not attack.revenged then BUTTONS.Red else BUTTONS.Disabled)
		end,
	}
end

function LogPage.create(parent: Frame, context: ArenaKit.Context): ArenaKit.Page
	local frame = MoreKit.frame("Log", at(0, 0), at(1, 1), parent, 6)
	local info = ArenaTheme.card("Info", at(0, 0), at(1, 0.115), frame, 6, 0.28)
	local holds = ArenaKit.text(info, "Holds", "", LOOK.Sand, 0.02, 0.22, 0.6, 0.56, ArenaKit.LEFT)
	local free = ArenaKit.text(info, "Free", "", LOOK.Gold, 0.62, 0.22, 0.36, 0.56, ArenaKit.RIGHT)
	local list = MoreKit.list(frame, at(0, 0.135), at(1, 0.865), context.scale, 0.085, 46, 78)
	local empty = ArenaKit.text(
		frame,
		"Empty",
		"NOBODY HAS ATTACKED YOU YET. SET A STRONG DEFENSE TEAM IN TEAMS",
		LOOK.Dust,
		0.05,
		0.45,
		0.9,
		0.07
	)
	local askedAt = -math.huge
	local function revenge(id: string)
		local view = context.view
		if view == nil or os.clock() - askedAt < PATIENCE then
			return
		end
		for _, attack in view.arena.log do
			if attack.id == id then
				if attack.revenged then
					SoundPlayer.play("ui_error")
				elseif view.arena.revenges >= ArenaConfig.REVENGES_A_DAY then
					SoundPlayer.play("ui_error")
					context.toast("YOUR NEXT REVENGE IS TOMORROW", false)
				else
					askedAt = os.clock()
					SoundPlayer.play("ui_click")
					context.send("Revenge", id, context.auto)
				end
			end
		end
	end
	local rows: { Row } = {}
	for index = 1, ArenaConfig.LOG_SIZE do
		rows[index] = buildRow(list, index, context, revenge)
	end
	list.layout()

	local function update()
		local view = context.view
		if view == nil then
			return
		end
		local arena = view.arena
		local left = math.max(0, ArenaConfig.REVENGES_A_DAY - arena.revenges)
		for index, row in rows do
			row.set(arena.log[index], left > 0)
		end
		empty.Visible = #arena.log == 0
		holds.Text =
			`HOLDING AN ATTACK PAYS {ArenaConfig.HOLD_TOKENS} TOKENS: {arena.holds}/{ArenaConfig.HOLDS_A_DAY} TODAY`
		free.Text = if left > 0 then "1 FREE REVENGE TODAY" else "NEXT REVENGE TOMORROW"
	end
	return {
		frame = frame,
		update = update,
		opened = function()
			askedAt = -math.huge
			local view = context.view
			local newest = if view then view.arena.log[1] else nil
			if view and newest and newest.at > view.arena.logSeen then
				context.send("SeenLog")
			end
			update()
		end,
	}
end

return LogPage
