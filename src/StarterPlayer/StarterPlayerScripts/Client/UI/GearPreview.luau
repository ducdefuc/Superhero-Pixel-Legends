--!strict
-- The gear piece preview opened by tapping a piece in a drop list: its picture on a rarity card,
-- rarity, slot and drop chance, its name, where it drops, its Grade S stats, and its passive and
-- ability. Built for the World Boss loot bags and shared by every menu that lists drops (the Story
-- chapter drops too, owner 2026-12-15), so they all look the same.

local TweenService = game:GetService("TweenService")
local Features = game:GetService("ReplicatedStorage").Features

local Theme = require(script.Parent.SuperheroTheme)
local StatusTip = require(script.Parent.StatusTip)
local Kit = require(script.Parent.MenuKit)
local Sound = require(script.Parent.Parent.Audio.SoundPlayer)
local Gear = require(Features.Gear.GearDefinitions)
local Stats = require(Features.Gear.GearStats)
local StatusEffects = require(Features.Battle.StatusEffects)

local C = Theme.COLORS
local scale = UDim2.fromScale
local left = Enum.TextXAlignment.Left
local right = Enum.TextXAlignment.Right

-- A piece's picture on a card framed and lit in its rarity's colours.
export type RarityCard = {
	plate: Frame,
	rimGradient: UIGradient,
	plateGradient: UIGradient,
	glow: Frame,
	icon: ImageLabel,
}

-- Where the piece comes from, as the preview shows it: the source pill's icon (none for text only)
-- and text, and the chance pill's text ("5% / BAG").
export type Source = {
	icon: string?,
	text: string,
	chance: string,
}

export type Preview = {
	shade: TextButton,
	open: (gearId: string, source: Source) -> (),
	close: () -> (),
}

local CLOSE_PALETTE: Theme.ButtonPalette = {
	top = Color3.fromRGB(246, 86, 98),
	mid = C.Crimson,
	deep = C.CrimsonDeep,
	text = C.White,
}

local GearPreview = {}

local function box(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	edge: Color3,
	fill: Color3
): Frame
	local frame = Kit.frame(name, fill, scale(x, y), scale(w, h), parent)
	frame.ZIndex = 5
	Theme.corner(frame, 4)
	Theme.stroke(frame, edge, 1.5)
	return frame
end

function GearPreview.rarityCard(
	holder: GuiObject,
	zIndex: number,
	iconInset: number,
	bottomReserve: number?
): RarityCard
	holder.BackgroundColor3 = C.White
	holder.BackgroundTransparency = 0
	local rimGradient = Theme.gradient(holder, C.White, C.White, 90)
	Theme.stroke(holder, C.Ink, 2)

	local plate = Instance.new("Frame")
	plate.Name = "Plate"
	plate.BackgroundColor3 = C.White
	plate.BorderSizePixel = 0
	plate.Position = UDim2.fromOffset(3, 3)
	plate.Size = UDim2.new(1, -6, 1, -6)
	plate.ClipsDescendants = true
	plate.ZIndex = zIndex + 1
	plate.Parent = holder
	Theme.corner(plate, 3)
	local plateGradient = Theme.gradient(plate, C.PlateTop, C.Inset, 90)
	Theme.stroke(plate, C.Ink, 1.2)

	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.BorderSizePixel = 0
	glow.Size = scale(1, 1)
	glow.ZIndex = zIndex + 1
	glow.Parent = plate

	local reserve = bottomReserve or 0
	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.BackgroundTransparency = 1
	icon.Position = scale(iconInset, iconInset)
	icon.Size = scale(1 - iconInset * 2, 1 - iconInset * 2 - reserve)
	icon.ScaleType = Enum.ScaleType.Fit
	icon.ResampleMode = Enum.ResamplerMode.Pixelated
	icon.ZIndex = zIndex + 2
	icon.Parent = plate

	return {
		plate = plate,
		rimGradient = rimGradient,
		plateGradient = plateGradient,
		glow = glow,
		icon = icon,
	}
end

function GearPreview.showOnRarityCard(card: RarityCard, gearId: string)
	Kit.showGear(card.icon, gearId)
	local def = Gear[gearId]
	local rarity = if def then def.rarity else "Legendary"
	Theme.styleRarityRim(card.rimGradient, rarity)
	Theme.styleRarityPlate(card.plateGradient, rarity)
	Theme.styleRarityGlow(card.glow, rarity, true)
end

-- The preview, hidden, filling `parent` with its shade (tap outside the card to close).
function GearPreview.create(parent: Frame): Preview
	local shade = Instance.new("TextButton")
	shade.Name = "ItemShade"
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BackgroundColor3 = C.Ink
	shade.BackgroundTransparency = 0.28
	shade.BorderSizePixel = 0
	shade.Size = scale(1, 1)
	shade.Visible = false
	shade.ZIndex = 30
	shade.Parent = parent

	local card = Instance.new("TextButton")
	card.Name = "ItemCard"
	card.Text = ""
	card.AutoButtonColor = false
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = scale(0.5, 0.5)
	card.Size = scale(0.68, 0.84)
	card.BackgroundColor3 = C.NavyBottom
	card.BorderSizePixel = 0
	card.ZIndex = 31
	card.Parent = shade
	Theme.corner(card, 5)
	Theme.gradient(card, C.NavyTop, C.NavyBottom, 90)
	local cardStroke = Theme.stroke(card, C.Gold, 2.6)

	local panelScale = Instance.new("UIScale")
	panelScale.Scale = 1
	panelScale.Parent = card

	local closeBtn = Theme.arcadeButton({
		name = "Close",
		text = "X",
		position = scale(0.896, 0.036),
		size = scale(0.069, 0.080),
		parent = card,
		palette = CLOSE_PALETTE,
		zIndex = 35,
	})

	local iconHolder = Instance.new("Frame")
	iconHolder.Name = "IconHolder"
	iconHolder.BackgroundTransparency = 1
	iconHolder.Position = scale(0.035, 0.042)
	iconHolder.Size = scale(0.215, 0.290)
	iconHolder.BorderSizePixel = 0
	iconHolder.ZIndex = 32
	iconHolder.Parent = card
	local iconAspect = Instance.new("UIAspectRatioConstraint")
	iconAspect.AspectRatio = 1
	iconAspect.DominantAxis = Enum.DominantAxis.Height
	iconAspect.AspectType = Enum.AspectType.FitWithinMaxSize
	iconAspect.Parent = iconHolder
	local rarityCard = GearPreview.rarityCard(iconHolder, 32, 0.08)

	-- Header row 1: rarity badge, slot pill, drop chance pill, close [X]
	local badge = Theme.rarityBadge({
		name = "RarityBadge",
		position = scale(0.268, 0.042),
		size = scale(0.215, 0.072),
		parent = card,
		zIndex = 33,
	})

	local slotChip = box(card, "SlotChip", 0.495, 0.042, 0.175, 0.072, C.SteelDeep, C.Track)
	slotChip.ZIndex = 33
	local slotLabel = Theme.text("Slot", "", C.OffWhite, scale(0.08, 0.14), scale(0.84, 0.72), slotChip, {
		strokeThickness = 1.4,
		zIndex = 34,
	})

	local chanceChip = box(card, "ChanceChip", 0.682, 0.042, 0.200, 0.072, C.GoldDeep, C.Track)
	chanceChip.ZIndex = 33
	local chanceStroke = chanceChip:FindFirstChildOfClass("UIStroke") :: UIStroke
	local chanceLabel = Theme.text("Chance", "", C.GoldLight, scale(0.06, 0.14), scale(0.88, 0.72), chanceChip, {
		strokeThickness = 1.4,
		zIndex = 34,
	})

	-- Header row 2: the piece's name
	local nameLabel = Theme.text("Name", "", C.White, scale(0.268, 0.130), scale(0.697, 0.105), card, {
		align = left,
		strokeThickness = 2.2,
		zIndex = 33,
	})

	-- Header row 3: where it drops (bottom aligned with the picture at 0.332)
	local sourcePill = box(card, "BagPill", 0.268, 0.250, 0.697, 0.082, C.GoldDeep, C.Track)
	sourcePill.ZIndex = 33
	local sourceIcon = Theme.icon("BagIcon", "", scale(0.018, 0.5), scale(0.08, 0.78), sourcePill, true)
	sourceIcon.AnchorPoint = Vector2.new(0, 0.5)
	sourceIcon.ZIndex = 34
	local sourceLabel = Theme.text("BagName", "", C.GoldLight, scale(0.108, 0.12), scale(0.872, 0.76), sourcePill, {
		align = left,
		strokeThickness = 1.4,
		zIndex = 34,
	})

	-- Row 4: Grade S base stats
	local statsBar = box(card, "StatsBar", 0.035, 0.354, 0.930, 0.102, C.SteelDeep, C.Inset)
	statsBar.ZIndex = 32
	local gradePill = box(statsBar, "GradePill", 0.012, 0.14, 0.138, 0.72, C.GoldDeep, C.Track)
	gradePill.ZIndex = 33
	Theme.text("GradeTag", "GRADE S", C.GoldLight, scale(0.06, 0.12), scale(0.88, 0.76), gradePill, {
		strokeThickness = 1.4,
		zIndex = 34,
	})

	local statsRow = Instance.new("Frame")
	statsRow.Name = "StatsRow"
	statsRow.BackgroundTransparency = 1
	statsRow.Position = scale(0.164, 0.14)
	statsRow.Size = scale(0.824, 0.72)
	statsRow.ZIndex = 33
	statsRow.Parent = statsBar

	-- Row 5: the passive and ability, scrolling
	local descBox = box(card, "DescBox", 0.035, 0.476, 0.930, 0.440, C.SteelDeep, C.Inset)
	descBox.ZIndex = 32

	local descScroll = Instance.new("ScrollingFrame")
	descScroll.Name = "DescScroll"
	descScroll.BackgroundTransparency = 1
	descScroll.BorderSizePixel = 0
	descScroll.Position = UDim2.fromOffset(6, 6)
	descScroll.Size = UDim2.new(1, -12, 1, -12)
	descScroll.CanvasSize = UDim2.new()
	descScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	descScroll.ScrollingDirection = Enum.ScrollingDirection.Y
	descScroll.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
	descScroll.ScrollBarThickness = 5
	descScroll.ScrollBarImageColor3 = C.Gold
	descScroll.ZIndex = 33
	descScroll.Parent = descBox

	local scrollPad = Instance.new("UIPadding")
	scrollPad.PaddingLeft = UDim.new(0, 3)
	scrollPad.PaddingRight = UDim.new(0, 4)
	scrollPad.PaddingTop = UDim.new(0, 3)
	scrollPad.PaddingBottom = UDim.new(0, 3)
	scrollPad.Parent = descScroll

	local descLayout = Instance.new("UIListLayout")
	descLayout.FillDirection = Enum.FillDirection.Vertical
	descLayout.SortOrder = Enum.SortOrder.LayoutOrder
	descLayout.Padding = UDim.new(0, 8)
	descLayout.Parent = descScroll

	local function arcadeLabel(
		name: string,
		color: Color3,
		size: number,
		align: Enum.TextXAlignment,
		stroke: number,
		parentOf: Instance
	): TextLabel
		local label = Instance.new("TextLabel")
		label.Name = name
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.Arcade
		label.Text = ""
		label.TextColor3 = color
		label.TextSize = size
		label.TextXAlignment = align
		label.AutomaticSize = Enum.AutomaticSize.Y
		label.ZIndex = 35
		label.Parent = parentOf
		local labelStroke = Instance.new("UIStroke")
		labelStroke.Color = C.Ink
		labelStroke.Thickness = stroke
		labelStroke.Parent = label
		return label
	end

	local function buildEffectCard(
		name: string,
		accent: Color3,
		titleColor: Color3,
		order: number
	): (Frame, TextLabel, TextLabel, TextLabel)
		local holder = Instance.new("Frame")
		holder.Name = name
		holder.BackgroundColor3 = C.Track
		holder.BorderSizePixel = 0
		holder.AutomaticSize = Enum.AutomaticSize.Y
		holder.Size = scale(1, 0)
		holder.LayoutOrder = order
		holder.ZIndex = 34
		holder.Parent = descScroll
		Theme.corner(holder, 4)
		Theme.stroke(holder, accent, 1.5)

		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 12)
		pad.PaddingRight = UDim.new(0, 12)
		pad.PaddingTop = UDim.new(0, 8)
		pad.PaddingBottom = UDim.new(0, 10)
		pad.Parent = holder

		local inner = Instance.new("UIListLayout")
		inner.FillDirection = Enum.FillDirection.Vertical
		inner.SortOrder = Enum.SortOrder.LayoutOrder
		inner.Padding = UDim.new(0, 5)
		inner.Parent = holder

		local headerRow = Instance.new("Frame")
		headerRow.Name = "Header"
		headerRow.BackgroundTransparency = 1
		headerRow.AutomaticSize = Enum.AutomaticSize.Y
		headerRow.Size = scale(1, 0)
		headerRow.LayoutOrder = 1
		headerRow.ZIndex = 35
		headerRow.Parent = holder

		local title = arcadeLabel("Title", titleColor, 16, left, 1.6, headerRow)
		title.Size = scale(0.76, 0)

		local meta = arcadeLabel("Meta", accent:Lerp(C.White, 0.35), 13, right, 1.3, headerRow)
		meta.AnchorPoint = Vector2.new(1, 0)
		meta.Position = scale(1, 0)
		meta.Size = scale(0.24, 0)

		local body = arcadeLabel("Body", C.OffWhite, 15, left, 1.2, holder)
		body.TextWrapped = true
		body.TextYAlignment = Enum.TextYAlignment.Top
		body.Size = scale(1, 0)
		body.LayoutOrder = 2

		return holder, title, meta, body
	end

	local passiveBox, passiveTitle, passiveMeta, passiveBody =
		buildEffectCard("PassiveCard", C.GoldDeep, C.GoldLight, 1)
	local abilityBox, abilityTitle, abilityMeta, abilityBody =
		buildEffectCard("AbilityCard", C.CyanDeep, C.CyanLight, 2)

	Theme.text("CloseHint", "TAP OUTSIDE TO CLOSE", C.Muted, scale(0.035, 0.928), scale(0.930, 0.050), card, {
		strokeThickness = 1.3,
		zIndex = 33,
	})

	local function syncPopupSizes()
		local abs = parent.AbsoluteSize
		if abs.Y <= 0 then
			return
		end
		local bodyPx = math.clamp(math.floor(abs.Y * 0.030), 12, 19)
		for _, label in { passiveTitle, abilityTitle } do
			label.TextSize = bodyPx + 2
		end
		for _, label in { passiveMeta, abilityMeta } do
			label.TextSize = math.max(11, bodyPx - 2)
		end
		for _, label in { passiveBody, abilityBody } do
			label.TextSize = bodyPx
		end
	end
	parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(syncPopupSizes)
	syncPopupSizes()

	local function close()
		shade.Visible = false
	end

	shade.Activated:Connect(function()
		Sound.play("ui_click")
		close()
	end)
	closeBtn.root.Activated:Connect(function()
		Sound.play("ui_click")
		close()
	end)

	local function open(gearId: string, source: Source)
		local def = Gear[gearId]
		if not def then
			return
		end
		-- Visible before the AutomaticSize text is filled, so it's measured at its full width.
		shade.Visible = true
		syncPopupSizes()

		local rarity = def.rarity
		local rarityColor = C.Rarity[rarity] or C.Steel
		GearPreview.showOnRarityCard(rarityCard, gearId)
		Theme.setRarityBadge(badge, rarity)
		Theme.rarityStroke(cardStroke, rarity)
		slotLabel.Text = string.upper(def.slot)
		nameLabel.Text = string.upper(def.name)
		nameLabel.TextColor3 = rarityColor
		chanceLabel.Text = source.chance
		chanceLabel.TextColor3 = rarityColor:Lerp(C.White, 0.25)
		Theme.rarityStroke(chanceStroke, rarity)

		local icon = source.icon or ""
		sourceIcon.Image = icon
		sourceIcon.Visible = icon ~= ""
		sourceLabel.Position = if icon ~= "" then scale(0.108, 0.12) else scale(0.03, 0.12)
		sourceLabel.Size = if icon ~= "" then scale(0.872, 0.76) else scale(0.95, 0.76)
		sourceLabel.Text = string.upper(source.text)

		for _, child in statsRow:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local statLines = Stats.preview(gearId)
		local count = math.max(#statLines, 1)
		local gap = 0.016
		local slotW = (1 - gap * (count - 1)) / count
		for i, statText in statLines do
			local chip = box(statsRow, `Stat{i}`, (i - 1) * (slotW + gap), 0, slotW, 1, C.SteelDeep, C.Track)
			chip.ZIndex = 33
			Theme.text("Text", statText, C.EmeraldLight, scale(0.05, 0.12), scale(0.90, 0.76), chip, {
				strokeThickness = 1.4,
				zIndex = 34,
			})
		end

		local pName, pDesc = Stats.describePassive(gearId, 1)
		passiveBox.Visible = pName ~= nil
		if pName then
			passiveTitle.Text = string.upper(pName)
			passiveMeta.Text = "PASSIVE"
			passiveBody.RichText = true
			StatusTip.attach(passiveBody)
			passiveBody.Text = StatusEffects.richText(pDesc or "")
		end

		local aName, aDesc, cd = Stats.describeAbility(gearId, 1)
		abilityBox.Visible = aName ~= nil
		if aName then
			abilityTitle.Text = string.upper(aName)
			abilityMeta.Text = `CD {cd}S`
			abilityBody.RichText = true
			StatusTip.attach(abilityBody)
			abilityBody.Text = StatusEffects.richText(aDesc or "")
		end

		descScroll.CanvasPosition = Vector2.zero
		panelScale.Scale = 0.94
		TweenService:Create(panelScale, TweenInfo.new(0.14, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end

	return { shade = shade, open = open, close = close }
end

return GearPreview
