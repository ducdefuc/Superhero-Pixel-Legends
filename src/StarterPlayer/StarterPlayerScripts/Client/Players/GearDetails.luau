--!strict
-- The inspect window's page for a piece of gear (PlayerInspect; owner, 2026-12-23): on the left its
-- picture, its roll and its stats, on the right its name, who wears it, its passive and ability, and
-- WHERE TO GET it, a poster of the map and boss that give it (GearSources).
--
-- Pieces differ a lot (one stat and a line of text, or six stats and a page of it), so `arrange`
-- measures the text and shares out the room: the text is as big as fits, the picture and the poster
-- take what's left, and the text scrolls only if it can't fit at its smallest.

local Features = game:GetService("ReplicatedStorage").Features
local TextService = game:GetService("TextService")

local GearConfig = require(Features.Gear.GearConfig)
local Gear = require(Features.Gear.GearDefinitions)
local GearSources = require(Features.Gear.GearSources)
local GearStats = require(Features.Gear.GearStats)
local GearTypes = require(Features.Gear.GearTypes)
local Heroes = require(Features.Heroes.HeroDefinitions)
local HeroStats = require(Features.Heroes.HeroStats)
local HeroArt = require(Features.Sprites.HeroArt)
local Sheets = require(Features.Sprites.SpriteSheets)
local StatusEffects = require(Features.Battle.StatusEffects)
local Data = require(Features.PlayerData.PlayerDataTypes)
local Icons = require(Features.UI.UiIcons)
local Client = script.Parent.Parent
local Kit = require(Client.UI.MenuKit)
local StatusTip = require(Client.UI.StatusTip)
local Theme = require(Client.UI.SuperheroTheme)

local C = Theme.COLORS
local at = UDim2.fromScale
local px = UDim2.fromOffset
local LEFT = Enum.TextXAlignment.Left
local CENTER = Enum.TextXAlignment.Center
local RIGHT = Enum.TextXAlignment.Right

-- The left column's width and where the right one starts, as shares of the page.
local LEFT_WIDTH = 0.325
local RIGHT_FROM = 0.35
-- The text's biggest and smallest size, as shares of the page's height, and never under MIN_TEXT pixels.
local BIG_TEXT = 0.041
local SMALL_TEXT = 0.029
local MIN_TEXT = 11
-- What a one-line label shrinks to at most (pixels).
local SMALLEST_LINE = 9
-- The least of the right column's cards the poster keeps, if its words don't need more.
local POSTER_LEAST = 0.3

local STAT_ICONS: { [string]: string } = {
	attack = Icons.Atk,
	maxHp = Icons.Hp,
	attackSpeed = Icons.Speed,
	critChance = Icons.Crit,
	critDamage = Icons.CritDmg,
	energyGain = Icons.Power,
	special = Icons.Spark,
	lifesteal = Icons.Hp,
	damageReduction = Icons.Roles.Tank,
	dodge = Icons.Speed,
}

local MODE_COLORS: { [string]: Color3 } = {
	["STORY"] = C.Cobalt,
	["CELESTIAL RUSH"] = C.Purple,
	["ORIGIN BOSS"] = C.Crimson,
	["RAIDS"] = C.AmberDeep,
	["WORLD BOSS"] = C.EmeraldDeep,
	["GUILD"] = C.Purple,
}

type Pill = { root: Frame, label: TextLabel }
type StatRow = { root: Frame, icon: ImageLabel, name: TextLabel, value: TextLabel }
type Effect = { root: Frame, tag: Pill, name: TextLabel, note: TextLabel, body: TextLabel }

export type GearDetails = {
	root: Frame,
	show: (owner: string, hero: Data.CardHero, piece: GearTypes.GearSave) -> (),
}

local GearDetails = {}

-- How wide one line of `text` is, and how tall it is wrapped to `width`.
local function measure(text: string, size: number, width: number?): Vector2
	return TextService:GetTextSize(text, size, Enum.Font.Arcade, Vector2.new(width or 1e5, 1e5))
end

local function text(parent: Instance, name: string, color: Color3, align: Enum.TextXAlignment, z: number): TextLabel
	local label = Theme.text(name, "", color, at(0, 0), at(1, 1), parent, {
		align = align,
		strokeThickness = 1.4,
		zIndex = z,
	})
	label.TextScaled = false
	return label
end

-- One line as big as fits `width`, from `most` pixels down.
local function fitLine(label: TextLabel, width: number, most: number)
	local size = math.floor(most)
	while size > SMALLEST_LINE and measure(label.ContentText, size).X > width do
		size -= 1
	end
	label.TextSize = size
end

-- A line that shrinks to stay inside its box.
local function fitted(parent: Instance, name: string, color: Color3, align: Enum.TextXAlignment, z: number): TextLabel
	return Theme.text(name, "", color, at(0, 0), at(1, 1), parent, { align = align, strokeThickness = 1.6, zIndex = z })
end

local function box(parent: Instance, name: string, fill: Color3, edge: Color3, z: number): Frame
	local frame = Kit.frame(name, fill, at(0, 0), at(1, 1), parent)
	frame.ZIndex = z
	Theme.corner(frame, 4)
	Theme.stroke(frame, edge, 1.5)
	return frame
end

-- A card with a coloured bar down its left edge, like the BAG's.
local function card(parent: Instance, name: string, accent: Color3, z: number): Frame
	local frame = box(parent, name, C.White, C.Ink, z)
	Theme.gradient(frame, Color3.fromRGB(28, 40, 76), Color3.fromRGB(14, 21, 44), 90)
	Theme.cardBevel(frame, Icons.Slices.Raid.Steel, z, 0.3)
	local bar = Kit.frame("Accent", accent, px(3, 3), UDim2.new(0, 4, 1, -6), frame)
	bar.ZIndex = z + 1
	return frame
end

-- Fills the pill with `fill`, with a lighter edge.
local function tint(made: Pill, fill: Color3)
	made.root.BackgroundColor3 = fill
	local edge = made.root:FindFirstChildOfClass("UIStroke")
	if edge then
		edge.Color = fill:Lerp(C.White, 0.35)
	end
end

local function pill(parent: Instance, name: string, fill: Color3, color: Color3, z: number): Pill
	local root = box(parent, name, fill, fill, z)
	local made = { root = root, label = text(root, "Text", color, CENTER, z + 1) }
	tint(made, fill)
	return made
end

-- Sizes the pill for its text at (x, y), and returns the x after it.
local function placePill(made: Pill, x: number, y: number, height: number, size: number): number
	local width = measure(made.label.Text, size).X + size * 1.1
	made.root.Position = px(x, y)
	made.root.Size = px(width, height)
	made.label.TextSize = size
	return x + width
end

function GearDetails.create(parent: Instance): GearDetails
	local root = Kit.frame("Gear", C.Ink, at(0.022, 0.035), at(0.956, 0.93), parent)
	root.BackgroundTransparency = 1
	root.ZIndex = 6
	root.Visible = false

	-- Left: the picture, the roll and the stats.
	local owner = fitted(root, "Owner", C.Muted, CENTER, 8)
	local stage = Kit.frame("Portrait", C.White, at(0, 0), at(1, 1), root)
	stage.ZIndex = 6
	Theme.gradient(stage, C.PlateTop, C.PlateBottom, 90)
	Theme.cardBevel(stage, Icons.Slices.Raid.Steel, 7, 0.36)
	local glow = Kit.frame("Glow", C.Steel, at(0, 0), at(1, 1), stage)
	glow.ZIndex = 3
	local art = Kit.portrait("Art", at(0.5, 0.54), at(0.9, 0.8), stage, false)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.ZIndex = 5
	local rarity = Theme.rarityBadge({
		name = "Rarity",
		position = at(0, 0),
		size = at(0.5, 0.1),
		parent = stage,
		zIndex = 8,
	})

	local roll = card(root, "Roll", C.Gold, 6)
	local grade = box(roll, "Grade", C.Gold, C.Ink, 8)
	local gradeLetter = fitted(grade, "Letter", C.White, CENTER, 9)
	gradeLetter.Position = at(0.08, 0.06)
	gradeLetter.Size = at(0.84, 0.86)
	local rollName = text(roll, "Name", C.OffWhite, LEFT, 8)
	local rollValue = text(roll, "Value", C.GoldLight, RIGHT, 8)
	local track = box(roll, "Track", C.Track, C.Ink, 8)
	local fill = Kit.frame("Fill", C.White, px(1, 1), at(1, 1), track)
	fill.ZIndex = 9
	Theme.corner(fill, 3)
	local fillGradient = Theme.gradient(fill, C.GoldLight, C.Gold, 90)

	local most = 1
	for _, count in GearConfig.STAT_COUNT do
		most = math.max(most, count)
	end
	local statRows: { StatRow } = {}
	for index = 1, most do
		local main = index == 1
		local row = box(root, `Stat{index}`, C.Track, if main then C.EmeraldDeep else C.SteelDeep, 6)
		table.insert(statRows, {
			root = row,
			icon = Theme.icon("Icon", "", at(0, 0), at(1, 1), row, false),
			name = text(row, "Name", if main then C.White else C.OffWhite, LEFT, 8),
			value = text(row, "Value", if main then C.EmeraldLight else C.CyanLight, RIGHT, 8),
		})
		statRows[index].icon.ZIndex = 8
	end

	-- Right: the name, the pills, the passive and ability, and the poster.
	local title = fitted(root, "Name", C.White, LEFT, 8)
	local slot = pill(root, "Slot", C.SteelDeep, C.OffWhite, 7)
	local level = pill(root, "Level", C.CobaltDeep, C.CyanLight, 7)
	local bonus = pill(root, "OriginBonus", C.GoldDeep, C.GoldLight, 7)
	bonus.label.Text = "ORIGIN BONUS"
	local wearer = box(root, "Wearer", C.Track, C.Steel, 7)
	local wearerArt = Kit.portrait("Hero", px(0, 0), at(1, 1), wearer, false)
	wearerArt.ZIndex = 9
	local wearerName = text(wearer, "Text", C.White, LEFT, 9)
	wearerName.RichText = true
	wearerName.TextTruncate = Enum.TextTruncate.AtEnd

	local area = Instance.new("ScrollingFrame")
	area.Name = "Effects"
	area.BackgroundTransparency = 1
	area.BorderSizePixel = 0
	area.ScrollingDirection = Enum.ScrollingDirection.Y
	area.ScrollBarThickness = 5
	area.ScrollBarImageColor3 = C.Gold
	area.CanvasSize = UDim2.new()
	area.ZIndex = 6
	area.Parent = root
	local function effect(name: string, accent: Color3, tag: Color3): Effect
		local holder = card(area, name, accent, 6)
		local made = {
			root = holder,
			tag = pill(holder, "Tag", tag, C.White, 8),
			name = text(holder, "Name", C.GoldLight, LEFT, 8),
			note = text(holder, "Note", C.CyanLight, RIGHT, 8),
			body = text(holder, "Body", C.White, LEFT, 8),
		}
		made.tag.label.Text = string.upper(name)
		made.body.TextWrapped = true
		made.body.TextYAlignment = Enum.TextYAlignment.Top
		made.body.RichText = true
		StatusTip.attach(made.body)
		return made
	end
	-- Says there's more below, until the bottom is reached (a phone hides the scroll bar).
	local more = pill(root, "More", C.GoldDeep, C.GoldLight, 10)
	more.label.Text = "SCROLL"
	local function showMore()
		local hidden = area.CanvasSize.Y.Offset - area.AbsoluteSize.Y
		more.root.Visible = area.Visible and hidden > 2 and area.CanvasPosition.Y < hidden - 2
	end
	area:GetPropertyChangedSignal("CanvasPosition"):Connect(showMore)
	area:GetPropertyChangedSignal("AbsoluteSize"):Connect(showMore)
	area:GetPropertyChangedSignal("CanvasSize"):Connect(showMore)
	local passive = effect("Passive", C.Gold, C.Cobalt)
	local ability = effect("Ability", C.Cyan, C.CyanDeep)

	local poster = Kit.frame("WhereToGet", C.Ink, at(0, 0), at(1, 1), root)
	poster.ZIndex = 6
	Theme.cardBevel(poster, Icons.Slices.Raid.Gold, 12, 0.36)
	local scene = Kit.frame("Scene", C.NavyBottom, px(2, 2), UDim2.new(1, -4, 1, -4), poster)
	scene.ClipsDescendants = true
	scene.ZIndex = 6
	local map = Theme.icon("Map", "", at(0, 0), at(1, 1), scene, false)
	map.ScaleType = Enum.ScaleType.Crop
	map.ZIndex = 1
	-- Dark behind the words, clear behind the boss.
	local shade = Kit.frame("Shade", C.Ink, at(0, 0), at(1, 1), scene)
	shade.ZIndex = 2
	local shadeGradient = Instance.new("UIGradient")
	shadeGradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.55, 0.22),
		NumberSequenceKeypoint.new(1, 0.72),
	})
	shadeGradient.Parent = shade
	local boss = Theme.icon("Boss", "", at(0.985, 1.02), at(0.34, 0.98), scene, false)
	boss.AnchorPoint = Vector2.new(1, 1)
	boss.ZIndex = 3
	local posterTag = pill(scene, "Tag", C.GoldDeep, C.GoldLight, 5)
	posterTag.label.Text = "WHERE TO GET"
	local mode = pill(scene, "Mode", C.Cobalt, C.White, 5)
	local place = text(scene, "Place", C.White, LEFT, 5)
	local how = text(scene, "How", C.OffWhite, LEFT, 5)
	how.TextWrapped = true
	how.TextYAlignment = Enum.TextYAlignment.Top
	local craft = box(scene, "Craft", C.Track, C.EmeraldDeep, 5)
	local craftIcon = Theme.icon("Icon", "", px(0, 0), at(1, 1), craft, false)
	craftIcon.ZIndex = 6
	local craftText = text(craft, "Text", C.EmeraldLight, LEFT, 6)

	local stats = 1
	-- The wearer's name.
	local heroName = ""

	-- Shares out the page for the piece shown.
	local function arrange()
		local width, height = root.AbsoluteSize.X, root.AbsoluteSize.Y
		if width < 1 or height < 1 then
			return
		end
		local gap = math.max(math.floor(height * 0.021), 4)
		local small = math.max(math.floor(height * SMALL_TEXT), MIN_TEXT)
		local big = math.max(math.floor(height * BIG_TEXT), small)

		-- The left column, from the bottom up; the picture takes what's left.
		local column = math.floor(width * LEFT_WIDTH)
		local size = math.clamp(math.floor(height * 0.036), MIN_TEXT, math.max(math.floor(column / 14), MIN_TEXT))
		local rowHeight = math.floor(size * (if stats > 4 then 1.75 else 2.05))
		local rowGap = math.max(math.floor(gap * 0.6), 3)
		local y = height
		for index = stats, 1, -1 do
			local row = statRows[index]
			y -= rowHeight
			row.root.Position = px(0, y)
			row.root.Size = px(column, rowHeight)
			local icon = math.floor(rowHeight * 0.72)
			row.icon.Position = px(size * 0.45, (rowHeight - icon) / 2)
			row.icon.Size = px(icon, icon)
			row.value.TextSize = size
			local nameWidth = column - size * 2.1 - icon - measure(row.value.Text, size).X
			fitLine(row.name, nameWidth, size)
			row.name.Position = px(size * 0.9 + icon, 0)
			row.name.Size = px(nameWidth, rowHeight)
			row.value.Size = px(column - size * 0.6, rowHeight)
			y -= if index > 1 then rowGap else gap
		end
		local rollHeight = math.floor(size * 3)
		y -= rollHeight
		roll.Position = px(0, y)
		roll.Size = px(column, rollHeight)
		local letter = math.floor(rollHeight * 0.68)
		local inset = math.floor((rollHeight - letter) / 2)
		grade.Position = px(inset + 5, inset)
		grade.Size = px(letter, letter)
		local barFrom = inset * 2 + letter + 5
		local barWidth = column - barFrom - inset - 2
		rollName.TextSize = size
		rollValue.TextSize = size
		rollName.Position = px(barFrom, inset)
		rollName.Size = px(barWidth, letter * 0.5)
		rollValue.Position = rollName.Position
		rollValue.Size = rollName.Size
		track.Position = px(barFrom, inset + letter * 0.64)
		track.Size = px(barWidth, letter * 0.34)
		y -= gap
		local ownerHeight = math.floor(size * 1.25)
		owner.Position = px(0, 0)
		owner.Size = px(column, ownerHeight)
		local artTop = ownerHeight + math.floor(gap * 0.6)
		stage.Position = px(0, artTop)
		stage.Size = px(column, math.max(y - artTop, 1))
		rarity.root.Position = px(size * 0.6, size * 0.6)
		rarity.root.Size = px(math.min(size * 6.4, column * 0.5), size * 1.6)

		-- The right column: the name and the pills.
		local from = math.floor(width * RIGHT_FROM)
		local room = width - from
		local titleHeight = math.floor(height * 0.092)
		title.Position = px(from, 0)
		title.Size = px(room, titleHeight)
		local pillTop = titleHeight + math.floor(gap * 0.7)
		local pillHeight = math.floor(size * 1.95)
		local x = placePill(slot, from, pillTop, pillHeight, size) + gap
		x = placePill(level, x, pillTop, pillHeight, size) + gap
		if bonus.root.Visible then
			x = placePill(bonus, x, pillTop, pillHeight, size) + gap
		end
		-- Just the wearer's picture and name if the rest doesn't fit.
		local wearerRoom = width - x - pillHeight - size * 0.9
		wearerName.Text = `<font color="#{C.Muted:ToHex()}">EQUIPPED BY</font> {heroName}`
		if measure(wearerName.ContentText, size - 2).X > wearerRoom then
			wearerName.Text = heroName
		end
		fitLine(wearerName, wearerRoom, size)
		local wearerWidth =
			math.min(measure(wearerName.ContentText, wearerName.TextSize).X + pillHeight + size * 0.9, width - x)
		wearer.Position = px(width - wearerWidth, pillTop)
		wearer.Size = px(wearerWidth, pillHeight)
		wearerArt.Position = px(2, 2)
		wearerArt.Size = px(pillHeight - 4, pillHeight - 4)
		wearerName.Position = px(pillHeight + size * 0.3, 0)
		wearerName.Size = px(wearerWidth - pillHeight - size * 0.4, pillHeight)

		-- The passive and ability at the biggest text that leaves the poster its least.
		local top = pillTop + pillHeight + gap
		local left = height - top
		-- What the poster's words need.
		local edge = math.floor(size * 0.75)
		local tagHeight = math.floor(size * 1.6)
		local tagSize = math.max(math.floor(size * 0.85), MIN_TEXT - 1)
		local craftHeight = math.floor(size * 1.75)
		local lineWidth = math.floor((room - 4) * 0.68) - edge
		local needs = edge * 2 + tagHeight + gap * 2 + size + measure(how.Text, size, lineWidth).Y + 4
		if craft.Visible then
			needs += craftHeight + gap
		end
		local least = math.max(math.floor(left * POSTER_LEAST), needs)
		local shown: { Effect } = {}
		for _, block in { passive, ability } do
			if block.root.Visible then
				table.insert(shown, block)
			end
		end
		local function heightAt(textSize: number, wide: number): (number, { number })
			local pad = math.floor(textSize * 0.7)
			local total, each = 0, {}
			for index, block in shown do
				local words = measure(block.body.ContentText, textSize, wide - pad * 2 - 6).Y
				local tall = math.ceil(pad * 2 + textSize * 2.1 + words)
				each[index] = tall
				total += tall + gap
			end
			return total, each
		end
		local bodySize = big
		while bodySize > small and heightAt(bodySize, room) > left - least do
			bodySize -= 1
		end
		local total, each = heightAt(bodySize, room)
		local wide = room
		if total > left - least then
			wide = room - 9
			total, each = heightAt(bodySize, wide)
		end
		local seen = math.min(total, left - least)
		area.Visible = #shown > 0
		area.Position = px(from, top)
		area.Size = px(room, math.max(seen - gap, 0))
		area.CanvasSize = px(0, total - gap)
		area.ScrollingEnabled = total > seen
		area.ScrollBarThickness = if total > seen then 5 else 0
		local moreHeight = math.floor(tagSize * 1.5)
		local moreWidth = placePill(more, 0, 0, moreHeight, tagSize)
		more.root.Position = px(from + wide - moreWidth - 4, top + seen - gap - moreHeight)
		showMore()
		local pad = math.floor(bodySize * 0.7)
		local blockTop = 0
		for index, block in shown do
			block.root.Position = px(0, blockTop)
			block.root.Size = px(wide, each[index])
			blockTop += each[index] + gap
			local noteSize = math.max(math.floor(bodySize * 0.82), MIN_TEXT - 1)
			local lineHeight = math.floor(bodySize * 1.55)
			local after = placePill(block.tag, pad + 6, pad, lineHeight, noteSize) + bodySize * 0.6
			local noteWidth = if block.note.Text == "" then 0 else measure(block.note.Text, noteSize).X + bodySize * 0.6
			block.note.TextSize = noteSize
			block.note.Position = px(0, pad)
			block.note.Size = px(wide - pad - 2, lineHeight)
			local nameRoom = wide - after - noteWidth - pad
			fitLine(block.name, nameRoom, bodySize)
			block.name.Position = px(after, pad)
			block.name.Size = px(nameRoom, lineHeight)
			block.body.TextSize = bodySize
			block.body.Position = px(pad + 6, pad + bodySize * 2.1)
			block.body.Size = px(wide - pad * 2 - 6, each[index] - pad * 2 - bodySize * 2.1 + 2)
		end

		-- The poster: its tags at the top, its words at the bottom.
		local posterTop = top + seen
		local posterHeight = height - posterTop
		poster.Position = px(from, posterTop)
		poster.Size = px(room, posterHeight)
		local inner = posterHeight - 4
		placePill(mode, placePill(posterTag, edge, edge, tagHeight, tagSize) + gap, edge, tagHeight, tagSize)
		local bottom = inner - edge
		if craft.Visible then
			local icon = craftHeight - 4
			bottom -= craftHeight
			craft.Position = px(edge, bottom)
			craftIcon.Position = px(3, 2)
			craftIcon.Size = px(icon, icon)
			craftText.TextSize = tagSize
			craftText.Position = px(icon + size * 0.6, 0)
			craftText.Size = px(lineWidth, craftHeight)
			craft.Size = px(icon + size * 1.3 + measure(craftText.Text, tagSize).X, craftHeight)
			bottom -= gap
		end
		local howSize = if posterHeight > left * 0.5 then big else size
		local howHeight = measure(how.Text, howSize, lineWidth).Y
		bottom -= howHeight
		how.TextSize = howSize
		how.Position = px(edge, bottom)
		how.Size = px(lineWidth, howHeight + 2)
		-- The place's name takes the room between, up to about twice the text.
		local placeHeight = math.clamp(bottom - edge - tagHeight - gap, size, math.floor(size * 2))
		place.Position = px(edge, bottom - placeHeight - gap * 0.4)
		place.Size = px(lineWidth, placeHeight)
		fitLine(place, lineWidth * 0.93, placeHeight)
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)

	local function show(ownerName: string, hero: Data.CardHero, piece: GearTypes.GearSave)
		local id, quality = piece.gearId, piece.quality
		local def = Gear[id]
		local origin = Heroes[hero.heroId].origin
		local color = C.Rarity[def.rarity] or C.Steel

		owner.Text = ownerName
		Kit.showGear(art, id)
		Theme.setRarityBadge(rarity, def.rarity)
		Theme.styleRarityGlow(glow, def.rarity, true)
		Theme.styleCard(glow, art, def.rarity, "Preview")

		local letter = GearStats.grade(quality)
		local gradeColor = Kit.GRADE_COLORS[letter] or C.Gold
		grade.BackgroundColor3 = gradeColor
		gradeLetter.Text = letter
		rollName.Text = `GRADE {letter}`
		rollValue.Text = `{math.round(quality * 1000) / 10}%`
		rollValue.TextColor3 = gradeColor:Lerp(C.White, 0.35)
		fill.Size = UDim2.new(math.clamp(quality, 0.03, 1), -2, 1, -2)
		fillGradient.Color = ColorSequence.new(gradeColor:Lerp(C.White, 0.45), gradeColor)

		local values = GearStats.stats(id, quality, piece.level, piece.rolls)
		local order = GearStats.order(id, values)
		stats = math.min(#order, #statRows)
		for index, row in statRows do
			local stat = order[index]
			row.root.Visible = stat ~= nil
			if stat then
				local value, name = string.match(GearStats.describeStat(stat, values[stat]), "^(%S+) (.+)$")
				row.icon.Image = STAT_ICONS[stat] or ""
				row.name.Text = name or ""
				row.value.Text = value or ""
			end
		end

		title.Text = string.upper(def.name)
		title.TextColor3 = color:Lerp(C.White, 0.3)
		slot.label.Text = string.upper(def.slot)
		level.label.Text = `LV +{piece.level or 0}/{GearConfig.MAX_LEVEL}`
		bonus.root.Visible = GearStats.originBonus(id, origin)
		local sprite = HeroArt.of(hero.heroId, hero.ascended, hero.skin)
		wearerArt.Image = if sprite then sprite.icon.image else ""
		heroName = string.upper(HeroStats.displayName(hero.heroId, hero.ascended))

		local passiveName, passiveText = GearStats.describePassive(id, quality, origin)
		passive.root.Visible = passiveName ~= nil and passiveText ~= nil
		passive.name.Text = string.upper(passiveName or "")
		passive.note.Text = ""
		passive.body.Text = StatusEffects.richText(passiveText or "", true)
		local abilityName, abilityText, cooldown = GearStats.describeAbility(id, quality)
		ability.root.Visible = abilityName ~= nil and abilityText ~= nil
		ability.name.Text = string.upper(abilityName or "")
		ability.note.Text = if cooldown then `{cooldown}S COOLDOWN` else ""
		ability.body.Text = StatusEffects.richText(abilityText or "", true)
		area.CanvasPosition = Vector2.zero

		local source = GearSources.of(id)
		poster.Visible = source ~= nil
		if source then
			local background = if source.background then Sheets.backgrounds[source.background] else nil
			local enemy = if source.boss then Sheets.enemies[source.boss] else nil
			map.Image = if background then background.image else source.room or ""
			boss.Image = if enemy then enemy.card.image else source.bag or ""
			mode.label.Text = source.mode
			tint(mode, MODE_COLORS[source.mode] or C.Cobalt)
			place.Text = source.place
			how.Text = source.how
			local made = source.craft
			craft.Visible = made ~= nil
			if made then
				craftIcon.Image = if made.material then Icons.Materials[made.material] else Icons.CelestialSeed
				craftText.Text = `OR CRAFT IT: {made.cost} {made.name}`
			end
		end
		arrange()
	end

	return { root = root, show = show }
end

return GearDetails
