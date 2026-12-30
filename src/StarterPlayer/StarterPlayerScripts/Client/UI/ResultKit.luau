--!strict
-- Shared controls for result screens. A receipt belongs to its parent result and
-- disappears with it, including when a new battle arrives during inspection.
local Features = game:GetService("ReplicatedStorage").Features
local Icons = require(Features.UI.UiIcons)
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
	-- Fill the tray for a single drop, and scroll only past the row limit.
	visibleRows = math.min(visibleRows, math.max(1, #pieces))
	local rows = math.max(#pieces, visibleRows)
	-- CanvasSize scale is relative to the list's parent, including both axes.
	list.CanvasSize = scale(0, h * rows / visibleRows)
	for i, piece in pieces do
		local def = Gear[piece.gearId]
		local sale = piece :: any
		local rarity = if def then def.rarity else "Rare"
		local tint = C.Rarity[rarity] or C.Steel
		local row = Kit.frame(
			"Piece",
			C.White,
			scale(0.012, (i - 0.94) / rows),
			scale(if #pieces > visibleRows then 0.95 else 0.976, 0.86 / rows),
			list
		)
		row.ZIndex = 25
		Theme.rarityStroke(Theme.stroke(row, tint, 1.6), rarity)
		Theme.gradient(row, C.Inset:Lerp(tint, 0.21), C.Track, 0)
		local icon = Theme.icon("Gear", "", scale(0.018, 0.07), scale(0.115, 0.86), row, false)
		icon.ZIndex = 26
		Kit.showGear(icon, piece.gearId)
		Theme.text(
			"Name",
			string.upper(ResultKit.name(piece)),
			C.OffWhite,
			scale(0.15, if sale.gems or #pieces == 1 then 0.08 else 0.16),
			scale(0.67, if sale.gems or #pieces == 1 then 0.42 else 0.68),
			row,
			{ align = Enum.TextXAlignment.Left, zIndex = 26, strokeThickness = 1.4 }
		)
		if sale.gems or #pieces == 1 then
			Theme.text(
				if sale.gems then "Sale" else "Rarity",
				if sale.gems
					then (if sale.auto then "AUTO-SOLD" else "BAG FULL • SOLD") .. " +" .. sale.gems .. " GEMS"
					else string.upper(rarity),
				if sale.gems then C.GoldLight else tint,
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

-- A horizontal icon tile for rewards, loot totals and the consequences of a choice.
function ResultKit.tile(
	parent: Frame,
	name: string,
	position: UDim2,
	size: UDim2,
	image: string,
	tag: string,
	value: string,
	tint: Color3
)
	local tile = Kit.frame(name, C.White, position, size, parent)
	tile.ZIndex = 22
	Theme.corner(tile, 4)
	Theme.stroke(tile, tint, 1.5)
	Theme.gradient(tile, C.Inset:Lerp(tint, 0.22), C.Track, 90)
	local icon = Theme.icon("Icon", image, scale(0.035, 0.13), scale(0.30, 0.74), tile, false)
	icon.ZIndex = 23
	Theme.text("Tag", tag, tint, scale(0.36, 0.12), scale(0.60, 0.29), tile, { strokeThickness = 1.3, zIndex = 23 })
	local amount = Theme.text(
		"Value",
		value,
		C.White,
		scale(0.36, 0.45),
		scale(0.60, 0.44),
		tile,
		{ strokeThickness = 1.7, zIndex = 23 }
	)
	return amount, icon
end

-- Match the challenge and trade requests. Keep both names visible for
-- identity checks, and leave the timer independent of long display names.
function ResultKit.invite(body: Frame, image: string, action: string, display: string, handle: string, tint: Color3)
	local panel = Kit.frame("PartnerCard", C.White, scale(0.035, 0.06), scale(0.93, 0.51), body)
	panel.ZIndex = 7
	Theme.stroke(panel, tint, 1.4)
	Theme.gradient(panel, C.PlateTop, C.Inset, 0)
	local icon = Theme.icon("Icon", image, scale(0.025, 0.12), scale(0.21, 0.76), panel, false)
	icon.ZIndex = 8
	local opts = { align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 8 }
	Theme.text("Action", action, tint, scale(0.265, 0.065), scale(0.52, 0.20), panel, opts)
	Theme.text("Partner", string.upper(display), C.White, scale(0.265, 0.29), scale(0.70, 0.37), panel, opts)
	Theme.text("Handle", "@" .. handle, C.CyanLight, scale(0.265, 0.70), scale(0.70, 0.21), panel, opts)
	return Theme.text(
		"Time",
		"",
		C.GoldLight,
		scale(0.79, 0.06),
		scale(0.19, 0.21),
		panel,
		{ zIndex = 8, strokeThickness = 1.4 }
	)
end

function ResultKit.loot(body: Frame, pieces: { Piece }, kept: number)
	ResultKit.tile(
		body,
		"Kept",
		scale(0.03, 0.04),
		scale(0.46, 0.22),
		Icons.Bag,
		"KEPT",
		tostring(kept),
		C.EmeraldLight
	)
	ResultKit.tile(
		body,
		"Sold",
		scale(0.51, 0.04),
		scale(0.46, 0.22),
		Icons.Gem,
		"SOLD",
		tostring(#pieces - kept),
		C.GoldLight
	)
	ResultKit.list(body, pieces, 0.025, 0.30, 0.97, 0.45, 2)
end

-- Custom artwork occupies the area above the action row. Keep confirmation
-- callbacks and the one-shot close guard shared by every result.
function ResultKit.dialog(
	layer: Instance,
	title: string,
	render: (Frame, Theme.Modal) -> (),
	actions: { Action },
	cancel: () -> (),
	size: UDim2?
)
	local m = Theme.modal({
		name = "Decision",
		parent = layer,
		title = title,
		size = size or scale(0.68, 0.69),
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
	render(body, m)
	local width = (0.94 - 0.022 * (#actions - 1)) / #actions
	for i, a in actions do
		ResultKit.button(
			body,
			"Choice" .. i,
			a.label,
			0.03 + (i - 1) * (width + 0.022),
			0.785,
			width,
			0.18,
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
