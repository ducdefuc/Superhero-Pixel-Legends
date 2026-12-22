--!strict
-- AUTO REFORGE (owner, 2026-12-11: "there should also be a auto spin option (make it the same way we
-- have made for emblems)"): popped up by GEAR > REFORGE's AUTO button, like the emblems' AUTO ROLL
-- (Heroes/EmblemAutoModal). Pick the grade to reforge until (C or better up to S), then START, and the
-- GEAR screen rolls again and again until the piece gets there, the ore runs out or STOP is tapped.
-- Each roll costs its ore and is kept only if it's better, so the piece never gets worse and no
-- KEEP OLD / TAKE NEW waits. The emblems' second tab (an instant roll for a gamepass) isn't here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GearConfig = require(ReplicatedStorage.Features.Gear.GearConfig)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local GearUpgrade = require(ReplicatedStorage.Features.Gear.GearUpgrade)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local ForgeTheme = require(script.Parent.ForgeTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type GearSave = GearTypes.GearSave
type PlayerView = PlayerDataTypes.PlayerView

local COLORS = SuperheroTheme.COLORS
local FORGE = ForgeTheme.COLORS
local GRADE_COLORS = MenuKit.GRADE_COLORS

-- Above the GEAR screen, as the emblems' AUTO ROLL is above EMBLEMS.
local MODAL_Z = 45

-- How good a grade is, worst first.
local GRADE_RANK: { [string]: number } = { D = 1, C = 2, B = 3, A = 4, S = 5 }

type TargetButton = {
	grade: string,
	button: TextButton,
	rimGradient: UIGradient,
	rimStroke: UIStroke,
	plateGradient: UIGradient,
	label: TextLabel,
}

export type Callbacks = {
	-- START: reforge the piece (its id) until its grade is `target` or better.
	onStart: (id: number, target: string) -> (),
}

export type ReforgeAutoModal = {
	modal: SuperheroTheme.Modal,
	prompt: TextLabel,
	now: TextLabel,
	targetButtons: { TargetButton },
	costLabel: TextLabel,
	haveLabel: TextLabel,
	startButton: SuperheroTheme.ArcadeButton,
	selected: string,
	pieceId: number?,
	view: PlayerView?,
}

local ReforgeAutoModal = {}

local function findPiece(view: PlayerView?, id: number?): GearSave?
	if view == nil or id == nil then
		return nil
	end
	for _, piece in view.gear do
		if piece.id == id then
			return piece
		end
	end
	return nil
end

local function styleTarget(item: TargetButton, selected: boolean, reached: boolean)
	local color = GRADE_COLORS[item.grade] or COLORS.Steel
	if selected then
		item.rimGradient.Color = ColorSequence.new(COLORS.White, color)
		item.plateGradient.Color = ColorSequence.new(color, color:Lerp(FORGE.Soot, 0.55))
		item.rimStroke.Color = COLORS.White
		item.rimStroke.Thickness = 2.4
		item.label.TextColor3 = COLORS.White
	else
		item.rimGradient.Color = ColorSequence.new(FORGE.IronLight, FORGE.IronDeep)
		item.plateGradient.Color = ColorSequence.new(FORGE.SootLight, FORGE.Soot)
		item.rimStroke.Color = COLORS.Ink
		item.rimStroke.Thickness = 1.8
		item.label.TextColor3 = if reached then FORGE.Cinder else color
	end
end

local function refresh(popup: ReforgeAutoModal)
	local view = popup.view
	local piece = findPiece(view, popup.pieceId)
	local ore = if view then view.ore else 0
	local grade = if piece then GearStats.grade(piece.quality) else "D"
	local definition = if piece then GearDefinitions[piece.gearId] else nil
	popup.prompt.Text =
		`REFORGE {if definition then string.upper(definition.name) else "THE PIECE"} UNTIL ITS GRADE IS:`
	local gradeColor = GRADE_COLORS[grade] or COLORS.White
	popup.now.Text = `NOW: GRADE <font color="#{gradeColor:ToHex()}">{grade}</font>`
	for _, item in popup.targetButtons do
		styleTarget(item, item.grade == popup.selected, GRADE_RANK[grade] >= GRADE_RANK[item.grade])
	end
	popup.haveLabel.Text = `YOU HAVE {MenuKit.withCommas(ore)} ORE`
	local cost = if piece then GearUpgrade.reforgeCost(piece.gearId) else 0
	-- The cost goes by the piece's rarity (GearConfig.REFORGE_ORE).
	popup.costLabel.Text = `{MenuKit.withCommas(cost)} ORE A ROLL  •  A BETTER GRADE IS KEPT WITH ITS STATS`
	local reached = GRADE_RANK[grade] >= GRADE_RANK[popup.selected]
	local text, ready
	if piece == nil then
		text, ready = "NO PIECE", false
	elseif view and view.reforge then
		text, ready = "CHOOSE FIRST", false
	elseif reached then
		text, ready = `ALREADY {grade}`, false
	elseif ore < cost then
		text, ready = "NO ORE", false
	else
		text, ready = "START", true
	end
	popup.startButton.setText(text)
	popup.startButton.setPalette(if ready then ForgeTheme.EMBER else ForgeTheme.IRON)
end

function ReforgeAutoModal.create(parent: Instance, callbacks: Callbacks): ReforgeAutoModal
	local modal = SuperheroTheme.modal({
		name = "ReforgeAutoModal",
		title = "AUTO REFORGE",
		parent = parent,
		size = UDim2.fromScale(0.62, 0.74),
	})
	modal.shade.ZIndex = MODAL_Z
	ForgeTheme.dressModal(modal)
	local content = modal.content

	local flame = SuperheroTheme.icon(
		"Flame",
		UiIcons.Flame,
		UDim2.fromScale(0.5, 0.005),
		UDim2.fromScale(0.12, 0.1),
		content,
		true
	)
	flame.AnchorPoint = Vector2.new(0.5, 0)
	flame.ZIndex = 7
	TweenService:Create(
		flame,
		TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Size = UDim2.fromScale(0.13, 0.112) }
	):Play()

	local prompt = SuperheroTheme.text(
		"Prompt",
		"",
		FORGE.Ash,
		UDim2.fromScale(0.02, 0.115),
		UDim2.fromScale(0.96, 0.075),
		content,
		{ strokeThickness = 1.6, zIndex = 7 }
	)
	local now = SuperheroTheme.text(
		"Now",
		"",
		FORGE.Cinder,
		UDim2.fromScale(0.2, 0.19),
		UDim2.fromScale(0.6, 0.06),
		content,
		{ strokeThickness = 1.4, zIndex = 7 }
	)
	now.RichText = true

	local popup: ReforgeAutoModal
	local targetButtons: { TargetButton } = {}
	for index, grade in GearConfig.AUTO_REFORGE_TARGETS do
		local column = (index - 1) % 2
		local row = (index - 1) // 2
		local button = Instance.new("TextButton")
		button.Name = `Target{grade}`
		button.Text = ""
		button.AutoButtonColor = false
		button.BackgroundColor3 = COLORS.White
		button.BorderSizePixel = 0
		button.Position = UDim2.fromScale(if column == 0 then 0 else 0.515, 0.27 + row * 0.18)
		button.Size = UDim2.fromScale(0.485, 0.155)
		button.ZIndex = 7
		button.Parent = content
		SuperheroTheme.corner(button, 4)
		local rimGradient = SuperheroTheme.gradient(button, FORGE.IronLight, FORGE.IronDeep, 90)
		local rimStroke = SuperheroTheme.stroke(button, COLORS.Ink, 2)
		local plate = Instance.new("Frame")
		plate.Name = "Plate"
		plate.BackgroundColor3 = COLORS.White
		plate.BorderSizePixel = 0
		plate.Position = UDim2.fromOffset(3, 3)
		plate.Size = UDim2.new(1, -6, 1, -6)
		plate.ZIndex = 8
		plate.Parent = button
		SuperheroTheme.corner(plate, 3)
		local plateGradient = SuperheroTheme.gradient(plate, FORGE.SootLight, FORGE.Soot, 90)
		local best = grade == GearConfig.AUTO_REFORGE_TARGETS[#GearConfig.AUTO_REFORGE_TARGETS]
		local label = SuperheroTheme.text(
			"Label",
			if best then `GRADE {grade}` else `GRADE {grade} OR BETTER`,
			GRADE_COLORS[grade] or COLORS.White,
			UDim2.fromScale(0.06, 0.18),
			UDim2.fromScale(0.88, 0.64),
			plate,
			{ strokeThickness = 1.8, zIndex = 9 }
		)
		table.insert(targetButtons, {
			grade = grade,
			button = button,
			rimGradient = rimGradient,
			rimStroke = rimStroke,
			plateGradient = plateGradient,
			label = label,
		})
		button.Activated:Connect(function()
			if popup.selected ~= grade then
				SoundPlayer.play("ui_filter")
			end
			popup.selected = grade
			refresh(popup)
		end)
	end

	local costLabel = SuperheroTheme.text(
		"Cost",
		"",
		FORGE.EmberLight,
		UDim2.fromScale(0.04, 0.64),
		UDim2.fromScale(0.92, 0.06),
		content,
		{ strokeThickness = 1.4, zIndex = 7 }
	)
	local haveLabel = SuperheroTheme.text(
		"Have",
		"",
		FORGE.BrassLight,
		UDim2.fromScale(0.04, 0.71),
		UDim2.fromScale(0.92, 0.065),
		content,
		{ strokeThickness = 1.5, zIndex = 7 }
	)
	local startButton = SuperheroTheme.arcadeButton({
		name = "Start",
		text = "START",
		position = UDim2.fromScale(0.22, 0.8),
		size = UDim2.fromScale(0.56, 0.17),
		parent = content,
		palette = ForgeTheme.EMBER,
		zIndex = 7,
	})

	popup = {
		modal = modal,
		prompt = prompt,
		now = now,
		targetButtons = targetButtons,
		costLabel = costLabel,
		haveLabel = haveLabel,
		startButton = startButton,
		selected = "A",
		pieceId = nil,
		view = nil,
	}

	startButton.root.Activated:Connect(function()
		local view = popup.view
		local piece = findPiece(view, popup.pieceId)
		if view == nil or piece == nil or view.reforge then
			SoundPlayer.play("ui_error")
			return
		end
		if GRADE_RANK[GearStats.grade(piece.quality)] >= GRADE_RANK[popup.selected] then
			SoundPlayer.play("ui_error")
			return
		end
		if view.ore < GearUpgrade.reforgeCost(piece.gearId) then
			SoundPlayer.play("ui_error")
			return
		end
		SoundPlayer.play("ui_toggle_on")
		popup.modal.shade.Visible = false
		callbacks.onStart(piece.id, popup.selected)
	end)
	local function closePopup()
		ReforgeAutoModal.close(popup)
	end
	modal.closeButton.root.Activated:Connect(closePopup)
	modal.shade.Activated:Connect(closePopup)

	return popup
end

-- Opens for the piece (its id). The grade chosen last time stays chosen, unless the piece already
-- has it: then the next one up.
function ReforgeAutoModal.open(popup: ReforgeAutoModal, id: number, view: PlayerView)
	popup.pieceId = id
	popup.view = view
	local piece = findPiece(view, id)
	if piece then
		local rank = GRADE_RANK[GearStats.grade(piece.quality)]
		if rank >= GRADE_RANK[popup.selected] then
			for _, grade in GearConfig.AUTO_REFORGE_TARGETS do
				if GRADE_RANK[grade] > rank then
					popup.selected = grade
					break
				end
			end
		end
	end
	refresh(popup)
	popup.modal.shade.Visible = true
	popup.modal.panelScale.Scale = 0.92
	TweenService:Create(popup.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
end

function ReforgeAutoModal.close(popup: ReforgeAutoModal)
	if popup.modal.shade.Visible then
		SoundPlayer.play("ui_modal_close")
	end
	popup.modal.shade.Visible = false
end

function ReforgeAutoModal.setData(popup: ReforgeAutoModal, view: PlayerView)
	popup.view = view
	if popup.modal.shade.Visible then
		refresh(popup)
	end
end

return ReforgeAutoModal
