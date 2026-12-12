--!strict
-- The INDEX's COLLECTED bar, across the top of the INDEX page (owner, 2026-12-11: make it cooler).
-- - Left: a gold star on a turning sunburst, the word COLLECTED and the count.
-- - Middle: a bar of one cell per hero. The owned heroes light the cells from the left, the commonest
--   first and the rarest last, each in its rarity's color (Secret's and Divine's shimmer, as their
--   cards' rims do), with a shine running over the lit part every few seconds.
-- - Right: the share collected, in percent.
-- Opening INDEX fills it from empty, the cells popping in one after another as the count climbs. A
-- full collection says COMPLETE! and turns the rim gold.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

local COLORS = SuperheroTheme.COLORS

-- How long the fill from empty takes, however many heroes are lit.
local FILL_TIME = 0.7
-- The shine's run over the lit cells, and the pause between runs.
local SHINE_TIME = 1.1
local SHINE_PAUSE = 2.2
-- An unlit cell: dark, with a faint bevel.
local UNLIT = ColorSequence.new(COLORS.SlateDeep, COLORS.Track)

export type CollectionBar = {
	root: Frame,
	stroke: UIStroke,
	titleLabel: TextLabel,
	countLabel: TextLabel,
	percentLabel: TextLabel,
	cells: { Frame },
	cellGradients: { UIGradient },
	cellScales: { UIScale },
	-- The lit part of the bar, which the shine runs over.
	litClip: Frame,
	-- The rarities of the lit cells, from the left, and how many cells there are.
	lit: { string },
	total: number,
	-- Bumped by each change, so a fill that's still running stops.
	version: number,
}

local CollectionBar = {}

local function paint(bar: CollectionBar, index: number, rarity: string?)
	local gradient = bar.cellGradients[index]
	if rarity then
		SuperheroTheme.styleRarityRim(gradient, rarity)
	else
		SuperheroTheme.stopRarityShimmer(gradient)
		gradient.Rotation = 90
		gradient.Color = UNLIT
	end
end

local function showNumbers(bar: CollectionBar, count: number)
	local complete = bar.total > 0 and count >= bar.total
	bar.countLabel.Text = `{count} / {bar.total}`
	bar.percentLabel.Text = `{math.floor(count / math.max(bar.total, 1) * 100)}%`
	bar.titleLabel.Text = if complete then "COMPLETE!" else "COLLECTED"
	bar.titleLabel.TextColor3 = if complete then COLORS.EmeraldLight else COLORS.OffWhite
	bar.stroke.Color = if complete then COLORS.Gold else COLORS.Steel
	bar.stroke.Thickness = if complete then 2.4 else 1.8
end

-- Builds the bar (empty) in `parent`, with a cell for each of `total` heroes.
function CollectionBar.create(parent: Instance, position: UDim2, size: UDim2, total: number): CollectionBar
	local root = Instance.new("Frame")
	root.Name = "IndexHeader"
	root.BackgroundColor3 = COLORS.White
	root.BorderSizePixel = 0
	root.Position = position
	root.Size = size
	root.ZIndex = 5
	root.Parent = parent
	SuperheroTheme.corner(root, 4)
	SuperheroTheme.gradient(root, Color3.fromRGB(34, 46, 96), COLORS.Inset, 90)
	local stroke = SuperheroTheme.stroke(root, COLORS.Steel, 1.8)
	SuperheroTheme.addHalftoneStrip(root, 48, true, 0.88)

	-- The star on its sunburst. The sunburst turns; the star breathes.
	local burst = Instance.new("ImageLabel")
	burst.Name = "Sunburst"
	burst.AnchorPoint = Vector2.new(0.5, 0.5)
	burst.Position = UDim2.fromScale(0.04, 0.5)
	burst.Size = UDim2.fromScale(1.05, 1.05)
	burst.SizeConstraint = Enum.SizeConstraint.RelativeYY
	burst.BackgroundTransparency = 1
	burst.Image = UiIcons.Pets.Sunburst
	burst.ImageColor3 = COLORS.Gold
	burst.ImageTransparency = 0.15
	burst.ResampleMode = Enum.ResamplerMode.Pixelated
	burst.ScaleType = Enum.ScaleType.Fit
	burst.ZIndex = 6
	burst.Parent = root
	TweenService:Create(burst, TweenInfo.new(14, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), {
		Rotation = 360,
	}):Play()

	local star = Instance.new("ImageLabel")
	star.Name = "Star"
	star.AnchorPoint = Vector2.new(0.5, 0.5)
	star.Position = UDim2.fromScale(0.04, 0.5)
	star.Size = UDim2.fromScale(0.72, 0.72)
	star.SizeConstraint = Enum.SizeConstraint.RelativeYY
	star.BackgroundTransparency = 1
	star.Image = UiIcons.Star
	star.ResampleMode = Enum.ResamplerMode.Pixelated
	star.ScaleType = Enum.ScaleType.Fit
	star.ZIndex = 7
	star.Parent = root
	local starScale = Instance.new("UIScale")
	starScale.Parent = star
	TweenService:Create(
		starScale,
		TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Scale = 1.12 }
	):Play()

	local titleLabel = SuperheroTheme.text(
		"Title",
		"COLLECTED",
		COLORS.OffWhite,
		UDim2.fromScale(0.08, 0.1),
		UDim2.fromScale(0.13, 0.34),
		root,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 7 }
	)
	local countLabel = SuperheroTheme.text(
		"Count",
		`0 / {total}`,
		COLORS.GoldLight,
		UDim2.fromScale(0.08, 0.42),
		UDim2.fromScale(0.14, 0.5),
		root,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.8, zIndex = 7 }
	)

	-- The bar: a dark track, and in it a cell for each hero.
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.BackgroundColor3 = COLORS.Track
	track.BorderSizePixel = 0
	track.Position = UDim2.fromScale(0.235, 0.22)
	track.Size = UDim2.fromScale(0.645, 0.56)
	track.ZIndex = 6
	track.Parent = root
	SuperheroTheme.corner(track, 3)
	SuperheroTheme.stroke(track, COLORS.Ink, 2)

	local holder = Instance.new("Frame")
	holder.Name = "Cells"
	holder.BackgroundTransparency = 1
	holder.Position = UDim2.fromOffset(3, 3)
	holder.Size = UDim2.new(1, -6, 1, -6)
	holder.ZIndex = 7
	holder.Parent = track

	local cells: { Frame } = {}
	local cellGradients: { UIGradient } = {}
	local cellScales: { UIScale } = {}
	local count = math.max(total, 1)
	for index = 1, total do
		local cell = Instance.new("Frame")
		cell.Name = `Cell{index}`
		cell.AnchorPoint = Vector2.new(0.5, 0.5)
		cell.BackgroundColor3 = COLORS.White
		cell.BorderSizePixel = 0
		cell.Position = UDim2.fromScale((index - 0.5) / count, 0.5)
		cell.Size = UDim2.new(1 / count, -2, 1, 0)
		cell.ZIndex = 7
		cell.Parent = holder
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = 90
		gradient.Color = UNLIT
		gradient.Parent = cell
		local scale = Instance.new("UIScale")
		scale.Parent = cell
		table.insert(cells, cell)
		table.insert(cellGradients, gradient)
		table.insert(cellScales, scale)
	end

	-- The shine: a slanted white band running over the lit cells.
	local litClip = Instance.new("Frame")
	litClip.Name = "Lit"
	litClip.BackgroundTransparency = 1
	litClip.ClipsDescendants = true
	litClip.Size = UDim2.fromScale(0, 1)
	litClip.ZIndex = 8
	litClip.Parent = holder
	local shine = Instance.new("Frame")
	shine.Name = "Shine"
	shine.BackgroundColor3 = COLORS.White
	shine.BorderSizePixel = 0
	shine.Size = UDim2.fromScale(1, 1)
	shine.ZIndex = 8
	shine.Parent = litClip
	local shineGradient = Instance.new("UIGradient")
	shineGradient.Rotation = 20
	shineGradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.4, 1),
		NumberSequenceKeypoint.new(0.5, 0.35),
		NumberSequenceKeypoint.new(0.6, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	shineGradient.Offset = Vector2.new(-1, 0)
	shineGradient.Parent = shine
	TweenService:Create(
		shineGradient,
		TweenInfo.new(SHINE_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, false, SHINE_PAUSE),
		{ Offset = Vector2.new(1, 0) }
	):Play()

	local percentLabel = SuperheroTheme.text(
		"Percent",
		"0%",
		COLORS.GoldLight,
		UDim2.fromScale(0.89, 0.14),
		UDim2.fromScale(0.1, 0.72),
		root,
		{ strokeThickness = 1.8, zIndex = 7 }
	)

	local bar: CollectionBar = {
		root = root,
		stroke = stroke,
		titleLabel = titleLabel,
		countLabel = countLabel,
		percentLabel = percentLabel,
		cells = cells,
		cellGradients = cellGradients,
		cellScales = cellScales,
		litClip = litClip,
		lit = {},
		total = total,
		version = 0,
	}
	showNumbers(bar, 0)
	return bar
end

-- Shows the owned heroes' rarities (any order). Nothing changes when they're the same as before.
function CollectionBar.set(bar: CollectionBar, rarities: { string })
	local lit = table.clone(rarities)
	table.sort(lit, function(a: string, b: string): boolean
		return (MenuKit.RARITY_RANK[a] or 0) < (MenuKit.RARITY_RANK[b] or 0)
	end)
	local same = #lit == #bar.lit
	for index, rarity in lit do
		if bar.lit[index] ~= rarity then
			same = false
		end
	end
	if same then
		return
	end
	bar.lit = lit
	bar.version += 1
	for index in bar.cells do
		paint(bar, index, lit[index])
		bar.cellScales[index].Scale = 1
	end
	bar.litClip.Size = UDim2.fromScale(math.min(#lit, #bar.cells) / math.max(#bar.cells, 1), 1)
	showNumbers(bar, #lit)
end

-- Fills the bar again from empty: the cells pop in from the left as the count climbs.
function CollectionBar.play(bar: CollectionBar)
	bar.version += 1
	local mine = bar.version
	local count = math.min(#bar.lit, #bar.cells)
	for index in bar.cells do
		paint(bar, index, nil)
	end
	bar.litClip.Size = UDim2.fromScale(0, 1)
	showNumbers(bar, 0)
	if count == 0 then
		return
	end
	local ratio = count / math.max(#bar.cells, 1)
	TweenService:Create(bar.litClip, TweenInfo.new(FILL_TIME, Enum.EasingStyle.Linear), {
		Size = UDim2.fromScale(ratio, 1),
	}):Play()
	task.spawn(function()
		local start = os.clock()
		local shown = 0
		while shown < count do
			task.wait()
			if bar.version ~= mine then
				return
			end
			local due = math.min(count, math.ceil((os.clock() - start) / FILL_TIME * count))
			for index = shown + 1, due do
				paint(bar, index, bar.lit[index])
				local scale = bar.cellScales[index]
				scale.Scale = 1.7
				TweenService:Create(scale, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			end
			shown = due
			showNumbers(bar, shown)
		end
	end)
end

return CollectionBar
