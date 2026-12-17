--!strict
-- Shared controls for result screens. A receipt belongs to its parent result and
-- disappears with it, including when a new battle arrives during inspection.
local Features = game:GetService("ReplicatedStorage").Features
local Gear = require(Features.Gear.GearDefinitions)
local Stats = require(Features.Gear.GearStats)
local Theme = require(script.Parent.SuperheroTheme)
local Kit = require(script.Parent.MenuKit)
local Tween = game:GetService("TweenService")
local C, scale = Theme.COLORS, UDim2.fromScale

local ResultKit = {}
export type Piece = { gearId: string, quality: number }
-- `icon` shows a picture on the button's left (the Infinity Gem on a button that spends them).
export type Action = { label: string, palette: Theme.ButtonPalette, go: () -> (), icon: string? }

function ResultKit.button(
	parent: Instance,
	name: string,
	title: string,
	x: number,
	y: number,
	w: number,
	h: number,
	palette: Theme.ButtonPalette,
	go: (() -> ())?,
	icon: string?
)
	local b = Theme.arcadeButton({
		name = name,
		text = title,
		parent = parent,
		position = scale(x, y),
		size = scale(w, h),
		palette = palette,
		icon = icon,
		zIndex = 32,
	})
	if go then
		b.root.Activated:Connect(go)
	end
	return b
end

function ResultKit.name(piece: Piece): string
	local def = Gear[piece.gearId]
	return if def then def.name else piece.gearId
end

function ResultKit.list(
	parent: Instance,
	pieces: { Piece },
	x: number,
	y: number,
	w: number,
	h: number,
	visibleRows: number
)
	local list = Instance.new("ScrollingFrame")
	list.Name = "GearDetails"
	list.Position = scale(x, y)
	list.Size = scale(w, h)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = if #pieces > visibleRows then 5 else 0
	list.ScrollBarImageColor3 = C.Gold
	list.ZIndex = 24
	list.Parent = parent
	local rows = math.max(#pieces, visibleRows)
	-- CanvasSize scale is relative to the list's parent, including both axes.
	list.CanvasSize = scale(0, h * rows / visibleRows)
	for i, piece in pieces do
		local def = Gear[piece.gearId]
		local sale = piece :: any
		local rarity = if def then def.rarity else "Rare"
		local tint = C.Rarity[rarity] or C.Steel
		local row = Kit.frame("Piece", C.Inset, scale(0.012, (i - 0.94) / rows), scale(0.95, 0.86 / rows), list)
		row.ZIndex = 25
		Theme.stroke(row, tint, 1.3)
		Theme.gradient(row, Color3.new(1, 1, 1), tint:Lerp(Color3.new(1, 1, 1), 0.6), 0)
		local icon = Theme.icon("Gear", "", scale(0.018, 0.07), scale(0.115, 0.86), row, true)
		icon.ZIndex = 26
		Kit.showGear(icon, piece.gearId)
		Theme.text(
			"Name",
			string.upper(ResultKit.name(piece)),
			C.OffWhite,
			scale(0.15, if sale.gems then 0.04 else 0.16),
			scale(0.67, if sale.gems then 0.45 else 0.68),
			row,
			{ align = Enum.TextXAlignment.Left, zIndex = 26, strokeThickness = 1.4 }
		)
		if sale.gems then
			Theme.text(
				"Sale",
				(if sale.auto then "AUTO-SOLD" else "BAG FULL • SOLD") .. " +" .. sale.gems .. " GEMS",
				C.GoldLight,
				scale(0.15, 0.55),
				scale(0.67, 0.36),
				row,
				{ align = Enum.TextXAlignment.Left, zIndex = 26 }
			)
		end
		Theme.text(
			"Grade",
			Stats.grade(piece.quality),
			C.GoldLight,
			scale(0.85, 0.15),
			scale(0.12, 0.70),
			row,
			{ zIndex = 26 }
		)
	end
	return list
end

-- Parent is a canvas-sized layer or a result's full-screen shade.
function ResultKit.dialog(
	layer: Instance,
	title: string,
	message: string | ((Frame) -> ()),
	pieces: { Piece },
	actions: { Action },
	cancel: () -> ()
)
	local tall = #pieces > 0 or type(message) == "function"
	local m = Theme.modal({
		name = "Decision",
		parent = layer,
		title = title,
		size = scale(0.68, if tall then 0.69 else 0.46),
	})
	m.shade.ZIndex = 80
	local active = true
	local function close()
		if not active then
			return
		end
		active = false
		m.shade:Destroy()
	end
	local function choose(go: () -> ())
		if not active or not m.shade.Parent then
			return
		end
		close()
		go()
	end
	local body = m.content
	if type(message) == "function" then
		message(body)
	else
		local height = if #pieces > 0 then 0.26 else 0.52
		local copy = Theme.text(
			"Message",
			message,
			C.OffWhite,
			scale(0.04, 0.04),
			scale(0.92, height),
			body,
			{ strokeThickness = 1.5, zIndex = 21 }
		)
		copy.TextWrapped = true
	end
	if #pieces > 0 then
		ResultKit.list(body, pieces, 0.045, 0.32, 0.91, 0.425, 2)
	end
	local width = (0.94 - 0.022 * (#actions - 1)) / #actions
	for i, a in actions do
		ResultKit.button(
			body,
			"Choice" .. i,
			a.label,
			0.03 + (i - 1) * (width + 0.022),
			if tall then 0.785 else 0.64,
			width,
			if tall then 0.18 else 0.29,
			a.palette,
			function()
				choose(a.go)
			end,
			a.icon
		)
	end
	local function dismiss()
		choose(cancel)
	end
	m.shade.Activated:Connect(dismiss)
	m.closeButton.root.Activated:Connect(dismiss)
	m.shade.Visible = true
	m.panelScale.Scale = 0.91
	Tween:Create(m.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	return close, m
end

return ResultKit
