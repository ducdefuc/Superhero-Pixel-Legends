--!strict
-- The two panels that open over the recruit page (SummonMenu):
-- - LUCK: the Normal / Gold / Diamond tiers side by side, with each one's prices, pity and rarity
--   rates. Tapping a tier picks it.
-- - Odds: every hero's own chance on the open banner, best rarity first, for the picked tier's gem
--   recruits or for an INFINITY recruit. Tapping a hero opens its details.
-- Every rate is the one the server rolls with, the 2x RECRUIT LUCK pass included.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local SummonOdds = require(ReplicatedStorage.Features.Summon.SummonOdds)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local RainbowEdge = require(script.Parent.Parent.UI.RainbowEdge)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

local COLORS = SuperheroTheme.COLORS
local SLICES = UiIcons.Slices

-- An odds row's height as a share of its column's width, and the space between the two columns.
local ROW_HEIGHT = 0.108
local COLUMN_GAP = 14

local SummonPanels = {
	-- The tiers' button colors.
	TIER_PALETTES = {
		Standard = {
			top = COLORS.CyanLight,
			mid = COLORS.Cyan,
			deep = COLORS.CyanDeep,
			text = COLORS.White,
			slice = SLICES.Buttons.Cyan,
		},
		Gold = {
			top = COLORS.GoldLight,
			mid = COLORS.Gold,
			deep = COLORS.GoldDeep,
			text = COLORS.White,
			slice = SLICES.Buttons.Gold,
		},
		Diamond = {
			top = COLORS.PurpleLight,
			mid = COLORS.Purple,
			deep = COLORS.PurpleDeep,
			text = COLORS.White,
			slice = SLICES.Buttons.Purple,
		},
		-- Paid in Infinity Gems: deep blue under the rainbow label.
		Infinity = {
			top = COLORS.CobaltLight,
			mid = COLORS.Cobalt,
			deep = COLORS.CobaltDeep,
			text = COLORS.White,
			slice = SLICES.Buttons.Cobalt,
		},
	} :: { [string]: SuperheroTheme.ButtonPalette },
	-- Infinity Gems' rainbow (the HUD counter's and the shop's).
	RAINBOW = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 92, 120)),
		ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 170, 64)),
		ColorSequenceKeypoint.new(0.34, Color3.fromRGB(255, 236, 92)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(110, 240, 120)),
		ColorSequenceKeypoint.new(0.67, Color3.fromRGB(80, 220, 255)),
		ColorSequenceKeypoint.new(0.84, Color3.fromRGB(120, 140, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 92, 120)),
	}),
}

type LuckRow = {
	card: Frame,
	stroke: UIStroke,
	pity: TextLabel,
	rates: { [string]: TextLabel },
	-- Under each rate: the LIMITED heroes' share of it, or the featured Mythic's on Standard.
	notes: { [string]: TextLabel },
}

type OddsRow = {
	root: Frame,
	heroId: string,
	chance: TextLabel,
}

type OddsPanel = {
	root: Frame,
	gemTab: SuperheroTheme.ArcadeButton,
	infinityTab: SuperheroTheme.ArcadeButton,
	-- Its near-black look, while it's the chosen tab.
	infinityEdge: RainbowEdge.RainbowEdge,
	summary: TextLabel,
	list: ScrollingFrame,
	rows: { OddsRow },
	totals: TextLabel,
	split: TextLabel,
	layout: () -> (),
	-- INFINITY recruits' odds are shown instead of the gem tier's.
	infinity: boolean,
	-- What the rows were made for, and what their chances were filled in for.
	rowsKey: string,
	chancesKey: string,
}

-- What the panels show: the open banner, the picked gem tier, and the player's side of it.
export type State = {
	pool: string,
	banner: string,
	now: number,
	-- How many times the luck the player has (2x RECRUIT LUCK and its upgrades, Passes.luckTimes; 1 for none).
	luck: number,
	-- The heroes found elsewhere that are in this player's recruits (SummonOdds.openedFor).
	opened: SummonOdds.Opened?,
	-- INFINITY recruits aren't offered to the player.
	restricted: boolean,
	pity: number,
}

export type Panels = {
	-- "Luck", "Odds", or nil while neither is open.
	open: string?,
	luck: { root: Frame, rows: { [string]: LuckRow } },
	odds: OddsPanel,
	state: State?,
	onInspect: (heroId: string, tier: string) -> (),
}

-- A panel over the page's scene. The button under it keeps taps from reaching the page.
local function sheet(name: string, page: Frame): (Frame, Frame)
	local panel = SuperheroTheme.panel({
		name = name,
		position = UDim2.fromScale(0.011, 0.018),
		size = UDim2.fromScale(0.978, 0.685),
		parent = page,
		rimLight = COLORS.SteelLight,
		rimMid = COLORS.Steel,
		rimDeep = COLORS.SteelDeep,
		bodyTop = COLORS.Inset,
		bodyBottom = COLORS.Track,
		rimPixels = 3,
		rivets = false,
		zIndex = 26,
	})
	panel.root.Visible = false
	local catcher = Instance.new("TextButton")
	catcher.Name = "TapCatcher"
	catcher.Text = ""
	catcher.AutoButtonColor = false
	catcher.BackgroundTransparency = 1
	catcher.Size = UDim2.fromScale(1, 1)
	catcher.ZIndex = 1
	catcher.Parent = panel.root
	return panel.root, panel.body
end

local function line(parent: Frame, position: UDim2, size: UDim2)
	local made = Instance.new("Frame")
	made.Name = "Line"
	made.BackgroundColor3 = COLORS.SteelDeep
	made.BorderSizePixel = 0
	made.Position = position
	made.Size = size
	made.ZIndex = 6
	made.Parent = parent
end

local function tierRates(tier: string, state: State): { [string]: number }
	return SummonOdds.rarityOdds(tier, state.pool, state.now, state.luck, state.opened)
end

-- "2.3X LUCK ON • " before the pity, for a player who has it.
local function luckText(state: State): string
	return if state.luck > 1 then `{state.luck}X LUCK ON • ` else ""
end

local function buildLuck(page: Frame, onTier: (tier: string) -> ()): { root: Frame, rows: { [string]: LuckRow } }
	local root, body = sheet("LuckPanel", page)

	local tiers: { string } = {}
	for _, name in SummonConfig.BANNER_ORDER do
		if name ~= SummonConfig.INFINITY_BANNER then
			table.insert(tiers, name)
		end
	end

	local rows: { [string]: LuckRow } = {}
	for index, name in tiers do
		local tier = SummonConfig.BANNERS[name]
		local palette = SummonPanels.TIER_PALETTES[name]
		local card = Instance.new("Frame")
		card.Name = `{name}Row`
		card.BackgroundColor3 = COLORS.PlateBottom
		card.BorderSizePixel = 0
		card.Position = UDim2.fromScale(0.007, 0.02 + (index - 1) * 0.324)
		card.Size = UDim2.fromScale(0.986, 0.31)
		card.ZIndex = 5
		card.Parent = body
		local stroke = SuperheroTheme.stroke(card, COLORS.SteelDeep, 1.5)

		-- The whole row picks the tier, not only its button.
		local function pick()
			SoundPlayer.play("ui_tab")
			onTier(name)
		end
		local hit = Instance.new("TextButton")
		hit.Name = "Hit"
		hit.Text = ""
		hit.AutoButtonColor = false
		hit.BackgroundTransparency = 1
		hit.Size = UDim2.fromScale(1, 1)
		hit.ZIndex = 9
		hit.Parent = card
		hit.Activated:Connect(pick)

		local button = SuperheroTheme.arcadeButton({
			name = "Pick",
			text = tier.label,
			position = UDim2.fromScale(0.008, 0.08),
			size = UDim2.fromScale(0.148, 0.84),
			parent = card,
			palette = palette,
			zIndex = 10,
		})
		button.label.Position = UDim2.fromScale(0.08, 0.26)
		button.label.Size = UDim2.fromScale(0.84, 0.38)
		button.root.Activated:Connect(pick)

		local prices = {}
		for _, count in SummonConfig.COUNTS do
			table.insert(prices, `x{count} {SuperheroTheme.withCommas(tier.cost * count)}`)
		end
		SuperheroTheme.text(
			"Prices",
			`{table.concat(prices, "   ")} GEMS`,
			palette.top,
			UDim2.fromScale(0.172, 0.05),
			UDim2.fromScale(0.44, 0.23),
			card,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 7 }
		)
		local pity = SuperheroTheme.text(
			"Pity",
			"",
			COLORS.PurpleLight,
			UDim2.fromScale(0.63, 0.05),
			UDim2.fromScale(0.358, 0.23),
			card,
			{ align = Enum.TextXAlignment.Right, strokeThickness = 1.4, zIndex = 7 }
		)

		-- One column a rarity, the best first.
		local rates: { [string]: TextLabel } = {}
		local notes: { [string]: TextLabel } = {}
		local count = #SummonConfig.RARITY_ORDER
		local width = 0.828 / count
		for column = 1, count do
			local rarity = SummonConfig.RARITY_ORDER[count + 1 - column]
			local x = 0.166 + (column - 1) * width
			line(card, UDim2.fromScale(x, 0.36), UDim2.new(0, 2, 0.56, 0))
			SuperheroTheme.text(
				`{rarity}Name`,
				string.upper(rarity),
				COLORS.Rarity[rarity]:Lerp(COLORS.White, 0.25),
				UDim2.fromScale(x + width * 0.05, 0.33),
				UDim2.fromScale(width * 0.92, 0.20),
				card,
				{ strokeThickness = 1.3, zIndex = 7 }
			)
			rates[rarity] = SuperheroTheme.text(
				`{rarity}Rate`,
				"",
				COLORS.White,
				UDim2.fromScale(x + width * 0.05, 0.53),
				UDim2.fromScale(width * 0.92, 0.25),
				card,
				{ strokeThickness = 1.5, zIndex = 7 }
			)
			notes[rarity] = SuperheroTheme.text(
				`{rarity}Note`,
				"",
				COLORS.GoldLight,
				UDim2.fromScale(x + width * 0.04, 0.79),
				UDim2.fromScale(width * 0.94, 0.17),
				card,
				{ strokeThickness = 1.2, zIndex = 7 }
			)
		end

		rows[name] = {
			card = card,
			stroke = stroke,
			pity = pity,
			rates = rates,
			notes = notes,
		}
	end
	return { root = root, rows = rows }
end

local function heroNames(ids: { string }, joiner: string): string
	local names = {}
	for _, heroId in ids do
		table.insert(names, string.upper(HeroDefinitions[heroId].name))
	end
	return table.concat(names, joiner)
end

local function refreshLuck(panels: Panels, state: State)
	local limited = state.pool == "Event"
	local only = SummonOdds.eventBanner(state.now).only
	local featured = SummonOdds.featuredState(state.now).current
	for name, row in panels.luck.rows do
		local picked = name == state.banner
		row.card.BackgroundColor3 = if picked then COLORS.PlateTop else COLORS.PlateBottom
		row.stroke.Color = if picked then COLORS.Gold else COLORS.SteelDeep
		row.stroke.Thickness = if picked then 2.4 else 1.5
		row.pity.Text = `{luckText(state)}PITY x{SummonConfig.BANNERS[name].pity} PER PULL`
		row.pity.TextColor3 = if state.luck > 1 then COLORS.EmeraldLight else COLORS.PurpleLight

		local odds = tierRates(name, state)
		for rarity, label in row.rates do
			label.Text = MenuKit.percent(odds[rarity] or 0)
		end
		local chances = SummonOdds.heroOdds(name, state.pool, state.now, state.luck, state.opened)
		for rarity, label in row.notes do
			local text = ""
			local heroes = only[rarity]
			if limited and heroes then
				-- The banner's own heroes share the rarity evenly.
				text = if #heroes > 1
					then `({MenuKit.percent(chances[heroes[1]])} EACH)`
					else `({heroNames(heroes, "")})`
			elseif not limited and featured and rarity == SummonConfig.PITY_RARITY then
				text = `({MenuKit.percent(chances[featured])} FEATURED)`
			end
			label.Text = text
		end
	end
end

local function buildOdds(page: Frame, panelScale: UIScale): OddsPanel
	local root, body = sheet("OddsPanel", page)

	local gemTab = SuperheroTheme.arcadeButton({
		name = "GemRecruit",
		text = "GEM RECRUIT",
		position = UDim2.fromScale(0.008, 0.022),
		size = UDim2.fromScale(0.18, 0.13),
		parent = body,
		palette = SuperheroTheme.BUTTONS.Cobalt,
		zIndex = 7,
	})
	local infinityTab = SuperheroTheme.arcadeButton({
		name = "InfinityRecruit",
		text = "INFINITY RECRUIT",
		position = UDim2.fromScale(0.194, 0.022),
		size = UDim2.fromScale(0.20, 0.13),
		parent = body,
		palette = SuperheroTheme.BUTTONS.Cobalt,
		zIndex = 7,
	})
	local rainbow = Instance.new("UIGradient")
	rainbow.Color = SummonPanels.RAINBOW
	rainbow.Parent = infinityTab.label
	local infinityEdge = RainbowEdge.create(infinityTab.face)
	for _, gradient in infinityEdge.gradients do
		gradient.Color = SummonPanels.RAINBOW
	end

	local summary = SuperheroTheme.text(
		"Summary",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.405, 0.052),
		UDim2.fromScale(0.585, 0.070),
		body,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.4, zIndex = 7 }
	)
	line(body, UDim2.fromScale(0.008, 0.166), UDim2.new(0.984, 0, 0, 2))

	local list = Instance.new("ScrollingFrame")
	list.Name = "Odds"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromScale(0.010, 0.182)
	list.Size = UDim2.fromScale(0.980, 0.606)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 7
	list.ScrollBarImageColor3 = COLORS.Gold
	list.CanvasSize = UDim2.new()
	list.ZIndex = 6
	list.Parent = body

	line(body, UDim2.fromScale(0.008, 0.800), UDim2.new(0.984, 0, 0, 2))
	local function footer(name: string, text: string, color: Color3, y: number): TextLabel
		return SuperheroTheme.text(
			name,
			text,
			color,
			UDim2.fromScale(0.010, y),
			UDim2.fromScale(0.980, 0.058),
			body,
			{ strokeThickness = 1.2, zIndex = 7 }
		)
	end
	local totals = footer("Totals", "", COLORS.White, 0.811)
	totals.RichText = true
	local split = footer("Split", "", COLORS.OffWhite, 0.871)
	footer(
		"Duplicates",
		`DUPES: +1 GRADE, UP TO +{SummonConfig.MAX_GRADE} • MAXED: +{SummonConfig.MAXED_GEMS.Rare} TO +{SummonConfig.MAXED_GEMS.Mythic} GEMS, MYTHIC ALSO +1 TOKEN • SECRET & DIVINE GO TO THE BAG`,
		COLORS.Muted,
		0.931
	)

	local rows: { OddsRow } = {}
	-- The rows are laid out in pixels, so they keep their shape at every screen size. The panel's
	-- own scale is taken back out of AbsoluteSize.
	local function layout()
		local scale = math.max(panelScale.Scale, 0.01)
		local width = (list.AbsoluteSize.X - list.ScrollBarThickness - 4) / scale
		if width <= 0 then
			return
		end
		local column = (width - COLUMN_GAP) / 2
		local height = math.max(24, math.floor(column * ROW_HEIGHT))
		local stride = height + 4
		for index, row in rows do
			local at = index - 1
			row.root.Position = UDim2.fromOffset((at % 2) * (column + COLUMN_GAP), at // 2 * stride)
			row.root.Size = UDim2.fromOffset(column, height)
		end
		list.CanvasSize = UDim2.fromOffset(0, math.ceil(#rows / 2) * stride)
	end
	list:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

	return {
		root = root,
		gemTab = gemTab,
		infinityTab = infinityTab,
		infinityEdge = infinityEdge,
		summary = summary,
		list = list,
		rows = rows,
		totals = totals,
		split = split,
		layout = layout,
		infinity = false,
		rowsKey = "",
		chancesKey = "",
	}
end

-- `special`: FEATURED or LIMITED, for the heroes this banner is about.
local function buildRow(odds: OddsPanel, heroId: string, special: string?, onTap: () -> ()): OddsRow
	local definition = HeroDefinitions[heroId]
	local color = COLORS.Rarity[definition.rarity] or COLORS.White
	local root = Instance.new("Frame")
	root.Name = heroId
	root.BackgroundColor3 = if special then Color3.fromRGB(58, 42, 24) else COLORS.PlateBottom
	root.BackgroundTransparency = 0.25
	root.BorderSizePixel = 0
	root.ZIndex = 7
	root.Parent = odds.list

	local frame = Instance.new("Frame")
	frame.Name = "Portrait"
	frame.BackgroundColor3 = COLORS.Ink
	frame.BorderSizePixel = 0
	frame.AnchorPoint = Vector2.new(0, 0.5)
	frame.Position = UDim2.fromScale(0.008, 0.5)
	frame.SizeConstraint = Enum.SizeConstraint.RelativeYY
	frame.Size = UDim2.fromScale(0.86, 0.86)
	frame.ZIndex = 8
	frame.Parent = root
	SuperheroTheme.rarityStroke(
		SuperheroTheme.stroke(frame, color, 1.6),
		definition.rarity,
		if special then COLORS.Gold else nil
	)
	local icon = MenuKit.portrait("Icon", UDim2.fromScale(0.04, 0.04), UDim2.fromScale(0.92, 0.92), frame, true)
	icon.ZIndex = 9
	MenuKit.showArt(icon, heroId, true, false)

	SuperheroTheme.text(
		"HeroName",
		string.upper(definition.name),
		if special then COLORS.GoldLight else COLORS.White,
		UDim2.fromScale(0.135, 0.10),
		UDim2.fromScale(0.60, 0.40),
		root,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 8 }
	)
	local rarity = string.upper(definition.rarity)
	SuperheroTheme.text(
		"Rarity",
		if special then `{rarity} • {special}` else rarity,
		color:Lerp(COLORS.White, 0.25),
		UDim2.fromScale(0.135, 0.56),
		UDim2.fromScale(0.52, 0.32),
		root,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 8 }
	)
	local chance = SuperheroTheme.text(
		"Chance",
		"",
		if special then COLORS.GoldLight else COLORS.White,
		UDim2.fromScale(0.70, 0.28),
		UDim2.fromScale(0.285, 0.44),
		root,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.5, zIndex = 8 }
	)

	local hit = Instance.new("TextButton")
	hit.Name = "InspectHit"
	hit.Text = ""
	hit.AutoButtonColor = false
	hit.BackgroundTransparency = 1
	hit.Size = UDim2.fromScale(1, 1)
	hit.ZIndex = 10
	hit.Parent = root
	hit.MouseEnter:Connect(function()
		root.BackgroundTransparency = 0.05
	end)
	hit.MouseLeave:Connect(function()
		root.BackgroundTransparency = 0.25
	end)
	hit.Activated:Connect(onTap)

	return { root = root, heroId = heroId, chance = chance }
end

-- The tier the odds panel shows.
local function shownTier(odds: OddsPanel, state: State): string
	return if odds.infinity and not state.restricted then SummonConfig.INFINITY_BANNER else state.banner
end

local function refreshOdds(panels: Panels, state: State)
	local odds = panels.odds
	local tier = shownTier(odds, state)
	local infinity = tier == SummonConfig.INFINITY_BANNER
	odds.infinityTab.root.Visible = not state.restricted
	odds.gemTab.setPalette(if infinity then SuperheroTheme.BUTTONS.Cobalt else SuperheroTheme.BUTTONS.Gold)
	odds.infinityTab.setPalette(if infinity then SuperheroTheme.BUTTONS.Black else SuperheroTheme.BUTTONS.Cobalt)
	odds.infinityEdge.root.Visible = infinity

	local limited = state.pool == "Event"
	local event = SummonOdds.eventState(state.now)
	local featured = if limited then nil else SummonOdds.featuredState(state.now).current

	-- The rows stay while only the tier changes.
	local openedKey = SummonOdds.openedKey(state.opened)
	local rowsKey = `{state.pool}:{event.banner.id}:{event.active}:{featured}:{openedKey}`
	if odds.rowsKey ~= rowsKey then
		odds.rowsKey = rowsKey
		odds.chancesKey = ""
		for _, row in odds.rows do
			row.root:Destroy()
		end
		table.clear(odds.rows)
		-- An event hero that Standard has too isn't LIMITED.
		local eventTag = if event.banner.exclusive then "LIMITED" else "FEATURED"
		local byRarity = SummonOdds.heroesByRarity(state.pool, state.now, state.opened)
		for index = #SummonConfig.RARITY_ORDER, 1, -1 do
			local rarity = SummonConfig.RARITY_ORDER[index]
			local heroes = table.clone(byRarity[rarity])
			table.sort(heroes, function(a: string, b: string): boolean
				if (a == featured) ~= (b == featured) then
					return a == featured
				end
				return HeroDefinitions[a].name < HeroDefinitions[b].name
			end)
			for _, heroId in heroes do
				local special = if heroId == featured
					then "FEATURED"
					elseif limited and table.find(event.heroes, heroId) then eventTag
					else nil
				local row = buildRow(odds, heroId, special, function()
					local latest = panels.state
					if latest then
						panels.onInspect(heroId, shownTier(odds, latest))
					end
				end)
				table.insert(odds.rows, row)
			end
		end
		odds.list.CanvasPosition = Vector2.zero
		odds.layout()
	end

	local chancesKey = `{tier}:{state.luck}`
	if odds.chancesKey ~= chancesKey then
		odds.chancesKey = chancesKey
		local chances = SummonOdds.heroOdds(tier, state.pool, state.now, state.luck, state.opened)
		for _, row in odds.rows do
			row.chance.Text = MenuKit.percent(chances[row.heroId] or 0)
		end
		local rates = tierRates(tier, state)
		local totals = {}
		for index = #SummonConfig.RARITY_ORDER, 1, -1 do
			local rarity = SummonConfig.RARITY_ORDER[index]
			local color = COLORS.Rarity[rarity]:Lerp(COLORS.White, 0.25):ToHex()
			table.insert(
				totals,
				`<font color="#{color}">{string.upper(rarity)}</font> {MenuKit.percent(rates[rarity] or 0)}`
			)
		end
		odds.totals.Text = table.concat(totals, "   ")
	end

	local pity = `{SuperheroTheme.withCommas(state.pity)} / {SuperheroTheme.withCommas(SummonConfig.PITY_SUMMONS)}`
	odds.summary.Text = `{luckText(state)}PITY x{SummonConfig.BANNERS[tier].pity} PER PULL • {pity}`

	if limited then
		local parts = {}
		for rarity, heroes in event.banner.only do
			local even = if #heroes > 1 then ", WITH EVEN ODDS" else ""
			table.insert(parts, `EVERY {string.upper(rarity)} HERE IS {heroNames(heroes, " OR ")}{even}`)
		end
		for rarity, times in event.banner.boost do
			table.insert(parts, `{string.upper(rarity)} IS {times}X AS LIKELY AS ON STANDARD`)
		end
		odds.split.Text = table.concat(parts, " • ")
	else
		local rateUp = math.round(SummonConfig.FEATURED.RATE_UP_CHANCE * 100)
		local exclusive = event.active and event.banner.exclusive
		odds.split.Text = `{rateUp}% OF MYTHICS ARE THE FEATURED ONE`
			.. (if exclusive then ` • {heroNames(event.heroes, " & ")}: LIMITED BANNER ONLY` else "")
	end
end

-- Fills in the open panel; the other one waits until it's opened.
function SummonPanels.refresh(panels: Panels, state: State)
	panels.state = state
	if panels.open == "Luck" then
		refreshLuck(panels, state)
	elseif panels.open == "Odds" then
		refreshOdds(panels, state)
	end
end

-- Opens "Luck" or "Odds" (closing the other), or closes both with nil. SummonPanels.refresh fills
-- the opened one in.
function SummonPanels.show(panels: Panels, name: string?)
	panels.open = name
	panels.luck.root.Visible = name == "Luck"
	panels.odds.root.Visible = name == "Odds"
end

-- `panelScale`: the window's own scale, for the odds list's layout. `onTier` picks a gem tier;
-- `onInspect` opens a hero's details with its chance on `tier`.
function SummonPanels.create(
	page: Frame,
	panelScale: UIScale,
	onTier: (tier: string) -> (),
	onInspect: (heroId: string, tier: string) -> ()
): Panels
	local panels: Panels = {
		open = nil,
		luck = buildLuck(page, onTier),
		odds = buildOdds(page, panelScale),
		state = nil,
		onInspect = onInspect,
	}
	local function switch(infinity: boolean)
		return function()
			SoundPlayer.play("ui_tab")
			panels.odds.infinity = infinity
			if panels.state then
				SummonPanels.refresh(panels, panels.state)
			end
		end
	end
	panels.odds.gemTab.root.Activated:Connect(switch(false))
	panels.odds.infinityTab.root.Activated:Connect(switch(true))
	return panels
end

return SummonPanels
