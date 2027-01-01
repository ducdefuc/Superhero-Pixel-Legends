--!strict
-- The first mission uses the normal summon art, battle HUD, card cut-ins and XP meters.
-- The save drives each screen. No reward or battle outcome is decided here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Features = ReplicatedStorage.Features
local Config = require(Features.Tutorial.TutorialConfig)
local PlayerDataTypes = require(Features.PlayerData.PlayerDataTypes)
local Sheets = require(Features.Sprites.SpriteSheets)
local BattleConfig = require(Features.Battle.BattleConfig)
local Client = script.Parent.Parent
local Sound = require(Client.Audio.SoundPlayer)
local Theme = require(Client.UI.SuperheroTheme)
local PixelCanvas = require(Client.UI.PixelCanvas)
local AssetLoader = require(Client.UI.AssetLoader)
local BattleArt = require(Client.Battle.BattleArt)
local BattleHud = require(Client.Battle.BattleHud)
local OpeningFilm = require(script.Parent.OpeningFilm)
local Tutorial = require(script.Parent.Tutorial)
local GearScene = require(script.Parent.GearScene)
local PickScene = require(script.Parent.PickScene)
local ReadyScene = require(script.Parent.ReadyScene)
local ButtonTips = require(script.Parent.ButtonTips)
local GemFlight = require(Client.UI.GemFlight)
local Effects = require(Client.Battle.Effects)
local C = Theme.COLORS
local at = UDim2.fromScale
local center = Vector2.new(0.5, 0.5)
type View = PlayerDataTypes.PlayerView
local FirstMission = {
	background = Config.BOSS_MAP,
	bossHero = Config.BOSS_HERO,
}

-- What the first mission shows whoever fights in it: Dr Demise, his entrance, his map and the first gear.
function FirstMission.images(): { string }
	local images = BattleArt.enemies({ BattleConfig.HERO_BOSS_PREFIX .. Config.BOSS_HERO })
	table.insert(images, Sheets.backgrounds[Config.BOSS_MAP].image)
	for _, extra in { OpeningFilm.images({}), GearScene.images() } do
		table.move(extra, 1, #extra, #images + 1, images)
	end
	return images
end

local function label(
	parent: Instance,
	name: string,
	value: string,
	color: Color3,
	x: number,
	y: number,
	w: number,
	h: number
)
	local l = Theme.text(name, value, color, at(x, y), at(w, h), parent, { zIndex = 8 })
	l.AnchorPoint = center
	return l
end

local function hit(parent: Instance, name: string)
	local target = Instance.new("TextButton")
	target.Name = name
	target.BackgroundTransparency = 1
	target.Text = ""
	target.ZIndex = 10
	target.Size = at(1, 1)
	target.Parent = parent
	return target
end

local function pop(item: GuiObject)
	local scale = Instance.new("UIScale")
	scale.Scale = 0.76
	scale.Parent = item
	TweenService:Create(scale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
end

-- The HUD the opening fight keeps; the rest (menus, currencies, events) waits until Infinite.
local FIGHT_HUD = { BossBar = true, HeroCard1 = true, HeroCard2 = true, HeroCard3 = true, HeroCard4 = true }

-- Hides everything else on the HUD, also what shows itself meanwhile. Returns what brings it back.
local function focusHud(hudLayer: Frame): () -> ()
	local wanted: { [GuiObject]: boolean } = {}
	local connections: { RBXScriptConnection } = {}
	local hiding = false
	local function watch(item: Instance)
		if not item:IsA("GuiObject") or FIGHT_HUD[item.Name] or wanted[item] ~= nil then
			return
		end
		local function hide()
			if not hiding then
				hiding = true
				wanted[item] = item.Visible
				item.Visible = false
				hiding = false
			end
		end
		hide()
		table.insert(
			connections,
			item:GetPropertyChangedSignal("Visible"):Connect(function()
				if item.Visible then
					hide()
				end
			end)
		)
	end
	for _, item in hudLayer:GetChildren() do
		watch(item)
	end
	table.insert(connections, hudLayer.ChildAdded:Connect(watch))
	return function()
		for _, connection in connections do
			connection:Disconnect()
		end
		for item, visible in wanted do
			if visible and item.Parent then
				item.Visible = true
			end
		end
	end
end

-- Seconds from his fall to the results, and at least this long after the last ultimate's cut-in began.
local VICTORY_AFTER = 1.15
local ULTIMATE_SHOWN = 3.8
local GOAL_SHOWN = 2.6
-- After the goal's boss falls, MISSION COMPLETE! and its gems have this long. Then the next step
-- waits until the screen has been clear of menus for a moment.
local READY_AFTER = 3
local READY_CLEAR = 0.6

export type Callbacks = {
	-- Whether a menu, a reveal or another mode is over the Infinite battle.
	isCovered: () -> boolean,
	-- Where the player chose to go next.
	onExplore: (ReadyScene.Choice) -> (),
}

function FirstMission.create(hud: BattleHud.Hud, request: RemoteEvent, hudLayer: Frame, callbacks: Callbacks)
	local screen: ScreenGui? = nil
	local shown: string? = nil
	local castAt = 0
	local gearing: GearScene.Scene? = nil
	local picking: PickScene.Scene? = nil
	-- Ends the tips about 2x and AUTO, while they're up.
	local tips: (() -> ())? = nil
	local prompt: Frame? = nil
	local tracking: { RBXScriptConnection } = {}
	local function clearPrompt()
		for _, connection in tracking do
			connection:Disconnect()
		end
		table.clear(tracking)
		if prompt then
			prompt:Destroy()
			prompt = nil
		end
	end
	local self = {}
	local showHud: (() -> ())? = nil
	-- The menus are away from the first fight until its rewards are taken.
	local function setFocus(on: boolean)
		if on and not showHud then
			showHud = focusHud(hudLayer)
		elseif not on and showHud then
			showHud()
			showHud = nil
		end
	end
	local function clear()
		clearPrompt()
		if screen then
			screen:Destroy()
			screen = nil
		end
	end
	local function layer(name: string)
		clear()
		local gui, root = PixelCanvas.createSafeHud("FirstMission", 3)
		screen = gui
		root.Name = name
		local block = hit(root, "Backdrop")
		block.ZIndex = 1
		block.Size = at(3, 3)
		block.Position = at(-1, -1)
		return root
	end
	local function goal()
		setFocus(false)
		local root = layer("Infinite")
		local block = root:FindFirstChild("Backdrop")
		if block then
			block:Destroy()
		end
		GearScene.goal(screen :: ScreenGui, GOAL_SHOWN, function()
			clear()
			if shown == Config.GOAL and not tips then
				tips = ButtonTips.play(hud, hudLayer)
			end
		end)
	end
	-- The goal is won: where to go next, once nothing else is on screen.
	local function ready(view: View, wait: number)
		task.spawn(function()
			task.wait(wait)
			local open = 0
			while shown == Config.READY and open < READY_CLEAR do
				local waited = task.wait(0.1)
				open = if callbacks.isCovered() then 0 else open + waited
			end
			if shown ~= Config.READY then
				return
			end
			layer("Ready")
			ReadyScene.play(screen :: ScreenGui, view, function(choice)
				request:FireServer("TutorialReady")
				clear()
				callbacks.onExplore(choice)
			end)
		end)
	end
	function self.data(view: View, revealing: boolean, refused: boolean?)
		local state = view.firstMission
		if state == Config.PICK and revealing then
			-- Their sheets load while they're revealed one by one.
			AssetLoader.want(PickScene.images(view), AssetLoader.NEXT_FIGHT)
			return
		end
		if state == shown and not refused then
			return
		end
		local previous = shown
		shown = state
		if state ~= Config.GOAL and tips then
			tips()
			tips = nil
		end
		if state ~= Config.GEAR and state ~= Config.GOAL then
			gearing = nil
		end
		setFocus(state == Config.BOSS or state == Config.GEAR or gearing ~= nil)
		if state == Config.PICK then
			if refused and picking then
				picking.refused()
				return
			end
			layer("Pick")
			local gui = screen :: ScreenGui
			AssetLoader.rush(PickScene.images(view))
			-- How the heroes look in the fight loads as they're picked, ahead of the menus' pictures.
			local function joined(heroId: string)
				task.spawn(AssetLoader.need, BattleArt.team({ heroes = view.heroes, team = { heroId } }), 4)
			end
			local function send(chosen: { string })
				local images = BattleArt.team({ heroes = view.heroes, team = chosen })
				local mission = FirstMission.images()
				table.move(mission, 1, #mission, #images + 1, images)
				AssetLoader.need(images, 4)
				if gui.Parent then
					request:FireServer("PickStarters", chosen)
				end
			end
			local settings = view.settings
			picking = PickScene.play(gui, view, settings.screenShake, settings.flashes, joined, send)
		elseif state == Config.GEAR then
			if refused and gearing then
				gearing.refused()
				return
			end
			local root = layer("Gear")
			-- The first ultimate often fells him: its scene plays out before the results cover it.
			local wait = if previous == Config.BOSS
				then math.max(VICTORY_AFTER, castAt + ULTIMATE_SHOWN - os.clock())
				else 0
			task.delay(wait, function()
				local gui = screen
				if not root.Parent or not gui then
					return
				end
				local settings = view.settings
				gearing = GearScene.play(gui, view, settings.screenShake, settings.flashes, function(id)
					request:FireServer("EquipStarter", id)
				end, function()
					gearing = nil
					request:FireServer("EntranceDone")
					goal()
				end)
			end)
		elseif state == Config.GOAL then
			-- The server holds Infinite until the gear is on.
			if gearing then
				gearing.worn()
			else
				goal()
			end
		elseif state == Config.READY then
			clear()
			ready(view, if previous == Config.GOAL then READY_AFTER else 0)
		elseif state == nil then
			clear()
		end
	end
	-- The first fight is on screen: his entrance plays over it, and the server holds it meanwhile.
	function self.boss(view: View?)
		setFocus(true)
		layer("Boss")
		local gui = screen :: ScreenGui
		-- Over the whole screen, notches included.
		gui.ScreenInsets = Enum.ScreenInsets.None
		local settings = if view then view.settings else nil
		OpeningFilm.play(
			gui,
			if view then view.team else {},
			settings == nil or settings.screenShake,
			settings == nil or settings.flashes,
			function()
				gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
				request:FireServer("EntranceDone")
			end
		)
	end

	-- The fight holds for hero `id`'s ultimate: all goes dark but their card.
	function self.prompt(id: number)
		clearPrompt()
		local gui = screen
		local root = if gui then gui:FindFirstChild("Boss") else nil
		local card: GuiObject? = nil
		for _, each in hud.cards do
			if each.fighterId == id and each.root.Visible then
				card = each.root
			end
		end
		if not root or not root:IsA("Frame") or not card then
			return
		end
		local tip = Instance.new("Frame")
		tip.Name = "Ultimate"
		tip.Size = at(1, 1)
		tip.BackgroundTransparency = 1
		tip.ZIndex = 4
		tip.Parent = root
		prompt = tip
		-- Four dark pieces around the card, so it stays lit.
		local shades: { Frame } = {}
		for index = 1, 4 do
			local shade = Instance.new("Frame")
			shade.Name = "Shade" .. index
			shade.BorderSizePixel = 0
			shade.BackgroundColor3 = C.Ink
			shade.BackgroundTransparency = 1
			shade.Parent = tip
			TweenService:Create(shade, TweenInfo.new(0.25), { BackgroundTransparency = 0.38 }):Play()
			shades[index] = shade
		end
		local target = hit(tip, "Cast")
		local edge = Theme.stroke(target, C.GoldLight, 4)
		TweenService:Create(edge, TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
			Thickness = 9,
			Color = C.White,
		}):Play()
		-- "TAP!" and its arrow bounce over the card.
		local call = Instance.new("Frame")
		call.Name = "Call"
		call.AnchorPoint = Vector2.new(0.5, 1)
		call.BackgroundTransparency = 1
		call.ZIndex = 9
		call.Parent = tip
		local tap = label(call, "Tap", "TAP!", C.GoldLight, 0.5, 0.27, 1, 0.52)
		Theme.gradient(tap, C.White, C.Gold)
		local arrow = Tutorial.buildArrow(call)
		arrow.Position = at(0.5, 0.79)
		local line = label(tip, "Line", "UNLEASH YOUR ULTIMATE!", C.White, 0.5, 0.375, 0.62, 0.085)
		pop(line)
		local lift = Instance.new("NumberValue")
		lift.Parent = tip
		local function layout()
			local from = card.AbsolutePosition - root.AbsolutePosition
			local size, whole = card.AbsoluteSize, root.AbsoluteSize
			local far = 600
			target.Position = UDim2.fromOffset(from.X, from.Y)
			target.Size = UDim2.fromOffset(size.X, size.Y)
			local boxes = {
				{ -far, -far, whole.X + far * 2, from.Y + far },
				{ -far, from.Y + size.Y, whole.X + far * 2, far },
				{ -far, from.Y, from.X + far, size.Y },
				{ from.X + size.X, from.Y, whole.X + far, size.Y },
			}
			for index, box in boxes do
				shades[index].Position = UDim2.fromOffset(box[1], box[2])
				shades[index].Size = UDim2.fromOffset(box[3], box[4])
			end
			call.Position = UDim2.fromOffset(from.X + size.X / 2, from.Y - size.Y * (0.12 + lift.Value))
			call.Size = UDim2.fromOffset(size.X, size.Y * 1.3)
			-- A whole number of pixels per grid pixel, so the arrow's rows meet.
			local side = math.max(math.round(size.Y * 0.5 / 11), 2) * 11
			arrow.Size = UDim2.fromOffset(side, side)
		end
		layout()
		table.insert(tracking, card:GetPropertyChangedSignal("AbsolutePosition"):Connect(layout))
		table.insert(tracking, card:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))
		table.insert(tracking, root:GetPropertyChangedSignal("AbsolutePosition"):Connect(layout))
		table.insert(tracking, lift.Changed:Connect(layout))
		TweenService
			:Create(
				lift,
				TweenInfo.new(0.36, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1, true),
				{ Value = 0.22 }
			)
			:Play()
		Sound.play("ult_time_tick")
		target.Activated:Connect(function()
			Sound.play("battle_ult_tap")
			request:FireServer("Ultimate", id)
		end)
	end

	-- An ultimate goes off: the lesson is over and the cards take taps themselves from here.
	function self.cast()
		castAt = os.clock()
		clearPrompt()
		local root = if screen then screen:FindFirstChild("Boss") else nil
		local block = if root then root:FindFirstChild("Backdrop") else nil
		if block and block:IsA("GuiObject") then
			block.Visible = false
		end
	end

	function self.awaitingChoice(view: View): boolean
		return view.firstMission == Config.PICK or view.firstMission == Config.GEAR
	end

	function self.inOpener(): boolean
		return shown == Config.BOSS or shown == Config.GEAR
	end

	function self.complete(wave: number, gems: GuiObject, effectLayer: Frame): boolean
		if not hud.firstGoal or wave ~= Config.WAVE then
			return false
		end
		Effects.banner(effectLayer, "MISSION COMPLETE!", C.Gold, `+{Theme.withCommas(Config.REWARD_GEMS)} GEMS`)
		local icon = gems:FindFirstChild("GemIcon", true)
		if icon and icon:IsA("GuiObject") then
			GemFlight.play(
				hudLayer,
				hudLayer.AbsolutePosition + hudLayer.AbsoluteSize * Vector2.new(0.5, 0.62),
				icon,
				50
			)
		end
		return true
	end

	return self
end

return FirstMission
