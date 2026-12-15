--!strict
-- ASCEND (docs/ASCENSION.md): the popup the hero details' ASCEND button opens, over HEROES and the
-- details. It shows what ascending gives (the ascended name, x1.10 HP and ATK, the ascended ultimate
-- and passive) and its cost (HeroStats.ASCEND_COST gems), and asks the server (PlayerData "Ascend").
-- When the server's answer comes back (setData sees the hero ascended), it plays the ascending scene:
-- "THUNDER HERO ASCENDS INTO RAGNAROK THUNDERLORD" (Claude's proposal, 2026-12-15).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local HeroArt = require(ReplicatedStorage.Features.Sprites.HeroArt)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type PlayerView = PlayerDataTypes.PlayerView

local COLORS = SuperheroTheme.COLORS
local SLICES = UiIcons.Slices

-- Above LevelUpModal (45).
local MODAL_Z = 47
local SCENE_Z = 80
-- How long the scene plays before a tap can close it, and before it closes by itself.
local SCENE_LOCK = 1.6
local SCENE_TIME = 4.5

local PAL_ASCEND: SuperheroTheme.ButtonPalette = {
	top = COLORS.PurpleLight,
	mid = COLORS.Purple,
	deep = COLORS.PurpleDeep,
	text = COLORS.White,
	slice = SLICES.Buttons.Purple,
}
local PAL_DISABLED: SuperheroTheme.ButtonPalette = {
	top = COLORS.SlateLight,
	mid = COLORS.Slate,
	deep = COLORS.SlateDeep,
	text = COLORS.Muted,
	slice = SLICES.Buttons.Slate,
}

export type Callbacks = {
	onAscend: (heroId: string) -> (),
}

export type AscendModal = {
	modal: SuperheroTheme.Modal,
	callbacks: Callbacks,
	portrait: ImageLabel,
	fromLabel: TextLabel,
	toLabel: TextLabel,
	gainsLabel: TextLabel,
	costLabel: TextLabel,
	button: SuperheroTheme.ArcadeButton,
	problemLabel: TextLabel,
	scene: TextButton,
	sceneArt: ImageLabel,
	sceneGlow: Frame,
	sceneFlash: Frame,
	sceneTop: TextLabel,
	sceneName: TextLabel,
	sceneHint: TextLabel,
	sceneVersion: number,
	sceneOpenedAt: number,
	heroId: string?,
	view: PlayerView?,
	-- Sent to the server and not answered yet.
	pending: boolean,
}

local AscendModal = {}

local function refresh(popup: AscendModal)
	local heroId = popup.heroId
	local view = popup.view
	if heroId == nil or view == nil then
		return
	end
	local def = HeroDefinitions[heroId]
	local art = SpriteSheets.heroes[heroId]
	popup.portrait.Image = if art then art.card.image else ""
	popup.portrait.BackgroundTransparency = if art then 1 else 0
	popup.portrait.BackgroundColor3 = def.color
	popup.fromLabel.Text = string.upper(def.name)
	popup.toLabel.Text = string.upper(HeroStats.displayName(heroId, true))
	popup.gainsLabel.Text =
		`+{math.round((HeroStats.ASCENDED_STATS - 1) * 100)}% HP AND ATK\nASCENDED ULTIMATE AND PASSIVE\nNEW NAME AND FORM`
	popup.costLabel.Text = `{SuperheroTheme.withCommas(HeroStats.ASCEND_COST)} GEMS`
	popup.costLabel.TextColor3 = if view.gems >= HeroStats.ASCEND_COST then COLORS.CyanLight else COLORS.Muted
	local problem = HeroStats.ascendProblem(heroId, view.heroes[heroId], view.gems)
	if popup.pending then
		popup.button.setText("ASCENDING...")
		popup.button.setPalette(PAL_DISABLED)
		popup.problemLabel.Text = ""
	elseif problem then
		popup.button.setText("ASCEND")
		popup.button.setPalette(PAL_DISABLED)
		popup.problemLabel.Text = problem
	else
		popup.button.setText("ASCEND")
		popup.button.setPalette(PAL_ASCEND)
		popup.problemLabel.Text = `YOU HAVE {SuperheroTheme.withCommas(view.gems)} GEMS`
	end
end

-- The ascending scene: the screen goes dark, the hero rises in a purple glow, a flash, and its new
-- name slams in. A tap closes it once it has played (SCENE_LOCK).
local function playScene(popup: AscendModal, heroId: string)
	local def = HeroDefinitions[heroId]
	local art = SpriteSheets.heroes[heroId]
	popup.sceneVersion += 1
	local mine = popup.sceneVersion
	popup.sceneOpenedAt = os.clock()
	local scene = popup.scene
	scene.BackgroundTransparency = 1
	scene.Visible = true
	popup.sceneArt.Image = if art then art.card.image else ""
	popup.sceneArt.ImageColor3 = Color3.fromRGB(10, 12, 22)
	popup.sceneArt.Size = UDim2.fromScale(0.34, 0.5)
	popup.sceneGlow.BackgroundTransparency = 1
	popup.sceneGlow.Size = UDim2.fromScale(0.1, 0.1)
	popup.sceneFlash.BackgroundTransparency = 1
	popup.sceneTop.Text = `{string.upper(def.name)} ASCENDS INTO`
	popup.sceneTop.TextTransparency = 1
	popup.sceneName.Text = string.upper(HeroStats.displayName(heroId, true))
	popup.sceneName.TextTransparency = 1
	popup.sceneHint.Visible = false
	SoundPlayer.play("summon_charge_big", { force = true })

	TweenService:Create(scene, TweenInfo.new(0.35), { BackgroundTransparency = 0.08 }):Play()
	TweenService:Create(popup.sceneGlow, TweenInfo.new(1.1, Enum.EasingStyle.Quad), {
		BackgroundTransparency = 0.35,
		Size = UDim2.fromScale(0.5, 0.8),
	}):Play()
	TweenService:Create(popup.sceneArt, TweenInfo.new(1.1, Enum.EasingStyle.Quad), {
		Size = UDim2.fromScale(0.4, 0.6),
	}):Play()
	task.delay(1.1, function()
		if popup.sceneVersion ~= mine then
			return
		end
		SoundPlayer.play("summon_burst_mythic", { force = true })
		popup.sceneFlash.BackgroundTransparency = 0
		TweenService:Create(popup.sceneFlash, TweenInfo.new(0.5, Enum.EasingStyle.Quad), {
			BackgroundTransparency = 1,
		}):Play()
		-- The flash reveals the ascended form (its sheet, once its build batch has cut it: HeroArt).
		local ascendedArt = HeroArt.of(heroId, true)
		if ascendedArt then
			popup.sceneArt.Image = ascendedArt.card.image
		end
		popup.sceneArt.ImageColor3 = COLORS.White
		TweenService:Create(popup.sceneArt, TweenInfo.new(0.25, Enum.EasingStyle.Back), {
			Size = UDim2.fromScale(0.44, 0.66),
		}):Play()
		popup.sceneTop.TextTransparency = 0
		popup.sceneName.TextTransparency = 0
		local scale = popup.sceneName:FindFirstChildOfClass("UIScale")
		if scale then
			scale.Scale = 2.2
			TweenService:Create(scale, TweenInfo.new(0.28, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
	end)
	task.delay(SCENE_LOCK, function()
		if popup.sceneVersion == mine then
			popup.sceneHint.Visible = true
		end
	end)
	task.delay(SCENE_TIME, function()
		if popup.sceneVersion == mine and scene.Visible then
			scene.Visible = false
		end
	end)
end

function AscendModal.create(parent: Frame, callbacks: Callbacks): AscendModal
	local modal = SuperheroTheme.modal({
		name = "AscendModal",
		title = "ASCEND",
		parent = parent,
		size = UDim2.fromScale(0.56, 0.62),
	})
	modal.shade.ZIndex = MODAL_Z
	local content = modal.content

	local portrait = Instance.new("ImageLabel")
	portrait.Name = "Portrait"
	portrait.BackgroundTransparency = 1
	portrait.BorderSizePixel = 0
	portrait.ScaleType = Enum.ScaleType.Fit
	portrait.ResampleMode = Enum.ResamplerMode.Pixelated
	portrait.Position = UDim2.fromScale(0, 0.02)
	portrait.Size = UDim2.fromScale(0.34, 0.78)
	portrait.ZIndex = 7
	portrait.Parent = content

	local fromLabel = SuperheroTheme.text(
		"From",
		"",
		COLORS.White,
		UDim2.fromScale(0.37, 0.02),
		UDim2.fromScale(0.63, 0.1),
		content,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 7 }
	)
	SuperheroTheme.text(
		"Into",
		"ASCENDS INTO",
		COLORS.Muted,
		UDim2.fromScale(0.37, 0.13),
		UDim2.fromScale(0.63, 0.06),
		content,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 7 }
	)
	local toLabel = SuperheroTheme.text(
		"To",
		"",
		COLORS.PurpleLight,
		UDim2.fromScale(0.37, 0.2),
		UDim2.fromScale(0.63, 0.13),
		content,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2, zIndex = 7 }
	)
	local gainsLabel = SuperheroTheme.text(
		"Gains",
		"",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.37, 0.37),
		UDim2.fromScale(0.63, 0.24),
		content,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 7 }
	)
	gainsLabel.TextScaled = true

	local gemIcon = Instance.new("ImageLabel")
	gemIcon.Name = "GemIcon"
	gemIcon.BackgroundTransparency = 1
	gemIcon.Image = UiIcons.Gem
	gemIcon.ScaleType = Enum.ScaleType.Fit
	gemIcon.Position = UDim2.fromScale(0.37, 0.65)
	gemIcon.Size = UDim2.fromScale(0.07, 0.1)
	gemIcon.ZIndex = 7
	gemIcon.Parent = content
	local costLabel = SuperheroTheme.text(
		"Cost",
		"",
		COLORS.CyanLight,
		UDim2.fromScale(0.45, 0.65),
		UDim2.fromScale(0.55, 0.1),
		content,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 7 }
	)

	local button = SuperheroTheme.arcadeButton({
		name = "AscendConfirm",
		text = "ASCEND",
		position = UDim2.fromScale(0.5, 0.8),
		anchor = Vector2.new(0.5, 0),
		size = UDim2.fromScale(0.5, 0.14),
		parent = content,
		palette = PAL_ASCEND,
		zIndex = 7,
	})
	local problemLabel = SuperheroTheme.text(
		"Problem",
		"",
		COLORS.Muted,
		UDim2.fromScale(0, 0.95),
		UDim2.fromScale(1, 0.05),
		content,
		{ strokeThickness = 1.2, zIndex = 7 }
	)

	-- The ascending scene, over everything in the menu layer.
	local scene = Instance.new("TextButton")
	scene.Name = "AscendScene"
	scene.Text = ""
	scene.AutoButtonColor = false
	scene.BackgroundColor3 = COLORS.Ink
	scene.BackgroundTransparency = 1
	scene.BorderSizePixel = 0
	scene.AnchorPoint = Vector2.new(0.5, 0.5)
	scene.Position = UDim2.fromScale(0.5, 0.5)
	scene.Size = UDim2.fromScale(3, 3)
	scene.Visible = false
	scene.ZIndex = SCENE_Z
	scene.Parent = parent
	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.BackgroundTransparency = 1
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.Position = UDim2.fromScale(0.5, 0.5)
	stage.Size = UDim2.fromScale(1 / 3, 1 / 3)
	stage.ZIndex = SCENE_Z
	stage.Parent = scene
	local sceneGlow = Instance.new("Frame")
	sceneGlow.Name = "Glow"
	sceneGlow.AnchorPoint = Vector2.new(0.5, 0.5)
	sceneGlow.Position = UDim2.fromScale(0.5, 0.42)
	sceneGlow.BackgroundColor3 = COLORS.Purple
	sceneGlow.BackgroundTransparency = 1
	sceneGlow.BorderSizePixel = 0
	sceneGlow.ZIndex = SCENE_Z + 1
	sceneGlow.Parent = stage
	local glowCorner = Instance.new("UICorner")
	glowCorner.CornerRadius = UDim.new(0.5, 0)
	glowCorner.Parent = sceneGlow
	local glowGradient = Instance.new("UIGradient")
	glowGradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.6, 0.5),
		NumberSequenceKeypoint.new(1, 1),
	})
	glowGradient.Parent = sceneGlow
	local sceneArt = Instance.new("ImageLabel")
	sceneArt.Name = "Hero"
	sceneArt.BackgroundTransparency = 1
	sceneArt.AnchorPoint = Vector2.new(0.5, 0.5)
	sceneArt.Position = UDim2.fromScale(0.5, 0.42)
	sceneArt.ScaleType = Enum.ScaleType.Fit
	sceneArt.ResampleMode = Enum.ResamplerMode.Pixelated
	sceneArt.ZIndex = SCENE_Z + 2
	sceneArt.Parent = stage
	local sceneTop = SuperheroTheme.text(
		"Top",
		"",
		COLORS.White,
		UDim2.fromScale(0.1, 0.74),
		UDim2.fromScale(0.8, 0.06),
		stage,
		{ strokeThickness = 2, zIndex = SCENE_Z + 3 }
	)
	local sceneName = SuperheroTheme.text(
		"Name",
		"",
		COLORS.PurpleLight,
		UDim2.fromScale(0.05, 0.8),
		UDim2.fromScale(0.9, 0.11),
		stage,
		{ strokeThickness = 3, zIndex = SCENE_Z + 3 }
	)
	local nameScale = Instance.new("UIScale")
	nameScale.Parent = sceneName
	local sceneHint = SuperheroTheme.text(
		"Hint",
		"TAP TO CONTINUE",
		COLORS.Muted,
		UDim2.fromScale(0.3, 0.93),
		UDim2.fromScale(0.4, 0.04),
		stage,
		{ strokeThickness = 1.2, zIndex = SCENE_Z + 3 }
	)
	local sceneFlash = Instance.new("Frame")
	sceneFlash.Name = "Flash"
	sceneFlash.BackgroundColor3 = COLORS.White
	sceneFlash.BackgroundTransparency = 1
	sceneFlash.BorderSizePixel = 0
	sceneFlash.Size = UDim2.fromScale(1, 1)
	sceneFlash.ZIndex = SCENE_Z + 4
	sceneFlash.Parent = scene

	local popup: AscendModal = {
		modal = modal,
		callbacks = callbacks,
		portrait = portrait,
		fromLabel = fromLabel,
		toLabel = toLabel,
		gainsLabel = gainsLabel,
		costLabel = costLabel,
		button = button,
		problemLabel = problemLabel,
		scene = scene,
		sceneArt = sceneArt,
		sceneGlow = sceneGlow,
		sceneFlash = sceneFlash,
		sceneTop = sceneTop,
		sceneName = sceneName,
		sceneHint = sceneHint,
		sceneVersion = 0,
		sceneOpenedAt = 0,
		heroId = nil,
		view = nil,
		pending = false,
	}

	modal.closeButton.root.Activated:Connect(function()
		AscendModal.close(popup)
	end)
	button.root.Activated:Connect(function()
		local heroId = popup.heroId
		local view = popup.view
		if
			heroId == nil
			or view == nil
			or popup.pending
			or HeroStats.ascendProblem(heroId, view.heroes[heroId], view.gems) ~= nil
		then
			SoundPlayer.play("ui_error")
			return
		end
		popup.pending = true
		SoundPlayer.play("prog_gems_clink")
		refresh(popup)
		callbacks.onAscend(heroId)
		-- No answer (the server refused): let the player try again.
		task.delay(5, function()
			if popup.pending and popup.heroId == heroId then
				popup.pending = false
				refresh(popup)
			end
		end)
	end)
	scene.Activated:Connect(function()
		if os.clock() - popup.sceneOpenedAt >= SCENE_LOCK then
			popup.sceneVersion += 1
			scene.Visible = false
		end
	end)
	return popup
end

function AscendModal.open(popup: AscendModal, heroId: string, view: PlayerView)
	popup.heroId = heroId
	popup.view = view
	popup.pending = false
	refresh(popup)
	popup.modal.shade.Visible = true
	popup.modal.panelScale.Scale = 0.92
	TweenService:Create(popup.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
end

function AscendModal.close(popup: AscendModal)
	if popup.modal.shade.Visible then
		SoundPlayer.play("ui_modal_close")
	end
	popup.modal.shade.Visible = false
	popup.heroId = nil
	popup.pending = false
end

function AscendModal.isOpen(popup: AscendModal): boolean
	return popup.modal.shade.Visible
end

-- New numbers from the server. If the hero this popup asked about has ascended, the popup closes
-- and the ascending scene plays.
function AscendModal.setData(popup: AscendModal, view: PlayerView)
	local before = popup.view
	popup.view = view
	local heroId = popup.heroId
	if not popup.modal.shade.Visible or heroId == nil then
		return
	end
	local was = if before then before.heroes[heroId] else nil
	local now = view.heroes[heroId]
	if now and now.ascended and not (was and was.ascended) then
		AscendModal.close(popup)
		playScene(popup, heroId)
		return
	end
	refresh(popup)
end

return AscendModal
