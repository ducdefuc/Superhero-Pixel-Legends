--!strict
-- The GUILD PASS, in the trophy room: its two big rewards in their glass cases, the free hero and ELITE's skin for them,
-- and the 30 tiers under them in two rows. VALOR moves it along (the "?" explains it), and the last tier takes far more.
-- ELITE is a Robux product: its button says what it would give at once, and EliteWindow the rest. Without a guild (from
-- the shop's card) the pass can be looked at, and that button leads to the guilds.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuildClaims = require(ReplicatedStorage.Features.Guild.GuildClaims)
local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local GuildRules = require(ReplicatedStorage.Features.Guild.GuildRules)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local EliteWindow = require(script.Parent.EliteWindow)
local GuildKit = require(script.Parent.GuildKit)
local GuildTheme = require(script.Parent.GuildTheme)

local C = SuperheroTheme.COLORS
local LOOK = GuildTheme.COLORS
local ART = UiIcons.Guild
local at = UDim2.fromScale
local text = GuildKit.text
local TIERS = GuildClaims.TIERS
-- How many tiers wide the shelf is (its canvas is measured by it), and the track's share of the shelf.
local SHOWN = 8
local TRACK = 0.885
-- The last tier has room for its hero's name: its width in the others' widths.
local LAST_WIDTH = 2
local COLUMNS = TIERS - 1 + LAST_WIDTH
local STEP = 1 / COLUMNS

-- Where a tier's middle is on the track (tier 0: before it).
local function middle(tier: number): number
	return if tier >= TIERS then 1 - LAST_WIDTH / 2 * STEP else (tier - 0.5) * STEP
end

local TrophyRoom = {}

function TrophyRoom.create(parent: Frame, context: GuildKit.Context): GuildKit.Page
	local frame = GuildKit.room(parent, "Trophy", "GUILD PASS", context.leavePass)
	local ends = text(frame, "Ends", "", LOOK.Words, 0.35, 0.128, 0.3, 0.034)

	-- The cases.
	local function case(x: number, row: string, color: Color3): (TextLabel, (image: string, grow: number?) -> ())
		local made = GuildTheme.card(row, at(x, 0.155), at(0.23, 0.385), frame, 6)
		GuildTheme.trim(made, false, color)
		local light = GuildTheme.picture("Light", ART.Spot, at(0.5, 0.42), at(0.96, 0.8), made, 7)
		light.AnchorPoint = Vector2.new(0.5, 0.5)
		light.ImageColor3 = color
		light.ImageTransparency = 0.66
		local show = GuildKit.prizeCase(made, at(0.03, 0.03), at(0.94, 0.735), 0.86, 8)
		local name = text(made, "Name", "", C.White, 0.04, 0.775, 0.92, 0.1)
		text(made, "Row", row, color, 0.04, 0.88, 0.92, 0.075)
		return name, show
	end
	local heroName, showHero = case(0.045, "FREE  •  TIER 30", LOOK.Gold)
	local skinName, showSkin = case(0.725, "ELITE  •  TIER 30", C.PurpleLight)

	-- Where the player is, between the cases.
	local tierLine = text(frame, "Tier", "", LOOK.Gold, 0.3, 0.172, 0.4, 0.07)
	local meter = SuperheroTheme.meter({
		name = "Valor",
		position = at(0.31, 0.253),
		size = at(0.34, 0.06),
		parent = frame,
		fillLight = LOOK.Gold,
		fillMain = C.GoldDeep,
		text = "",
		zIndex = 8,
	})
	GuildKit.help(frame, at(0.656, 0.253), at(0.034, 0.06), 10, context.showValor)
	local all = MoreKit.button("ClaimAll", "CLAIM ALL", at(0.31, 0.332), at(0.38, 0.082), frame, "Green", 10)
	local elite = MoreKit.button("Elite", "UNLOCK ELITE", at(0.31, 0.421), at(0.38, 0.082), frame, "Purple", 10)
	-- What ELITE would give at once.
	local offer = MoreKit.frame("Offer", at(0.31, 0.506), at(0.38, 0.044), frame, 8)
	offer.BackgroundTransparency = 0.2
	offer.BackgroundColor3 = LOOK.Pit
	local atOnce = text(offer, "AtOnce", "", C.PurpleLight, 0.03, 0.14, 0.94, 0.72)
	all.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		context.send("Pass")
	end)
	elite.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		local view = context.view
		if view and view.guild.elite then
			context.toast(`YOUR ELITE ADDS {GuildConfig.ELITE_VALOR}% VALOR ON THIS PASS`, true)
		elseif GuildRules.clock(context.now()).over then
			context.toast("THE SEASON HAS ENDED", false)
		elseif view and view.guild.id == "" then
			context.go("Skyline")
		else
			context.showElite()
		end
	end)

	-- The track.
	local shelf = GuildTheme.card("Track", at(0.045, 0.56), at(0.91, 0.405), frame, 6)
	local rows = MoreKit.frame("Rows", at(0.01, 0.03), at(0.09, 0.94), shelf, 8)
	text(rows, "Free", "FREE", LOOK.Gold, 0.06, 0.13, 0.88, 0.13)
	text(rows, "Elite", "ELITE", C.PurpleLight, 0.06, 0.72, 0.88, 0.13)
	local track = Instance.new("ScrollingFrame")
	track.Name = "Scroll"
	track.BackgroundTransparency = 1
	track.BorderSizePixel = 0
	track.Position = at(0.105, 0.03)
	track.Size = at(TRACK, 0.94)
	track.CanvasSize = at(COLUMNS / SHOWN, 0)
	track.ScrollingDirection = Enum.ScrollingDirection.X
	track.ScrollBarThickness = 5
	track.ScrollBarImageColor3 = LOOK.Gold
	track.ZIndex = 7
	track.Parent = shelf
	-- The next tier in the middle, or the track's end. Again whenever the shelf's size changes: a page grows a little as it
	-- opens.
	local function centre()
		local view = context.view
		local tier = if view then (GuildClaims.tier(view.guild.valor)) else 0
		local width = shelf.AbsoluteSize.X
		local whole, seen = width * COLUMNS / SHOWN, width * TRACK
		track.CanvasPosition = Vector2.new(math.clamp(middle(tier + 1) * whole - seen / 2, 0, whole - seen), 0)
	end
	shelf:GetPropertyChangedSignal("AbsoluteSize"):Connect(centre)
	-- The road between the rows, filled up to the player's tier.
	local road = MoreKit.frame("Road", at(0, 0.455), at(1, 0.05), track, 7)
	road.BackgroundTransparency = 0
	road.BackgroundColor3 = LOOK.Pit
	local walked = MoreKit.frame("Walked", at(0, 0), at(0, 1), road, 8)
	walked.BackgroundTransparency = 0
	walked.BackgroundColor3 = LOOK.Gold

	type Cell = {
		card: Frame,
		check: ImageLabel,
		lock: ImageLabel,
		ready: ImageLabel,
		row: "free" | "paid",
		tier: number,
	}
	local cells: { Cell } = {}
	local stones: { { back: Frame, label: TextLabel } } = {}
	local function cell(row: "free" | "paid", tier: number, y: number)
		local last = tier == TIERS
		local width = (if last then LAST_WIDTH else 1) * STEP - STEP * 0.1
		local card = GuildTheme.card(`{row}{tier}`, at(middle(tier) - width / 2, y), at(width, 0.36), track, 8, 0.26)
		local part = GuildKit.prizeParts(GuildClaims.tierPrize(row, tier, 1))[1]
		if part and last then
			GuildKit.icon(card, "Icon", part.icon, 0.26, 0.5, 0.88, 10)
			text(card, "Name", part.name, C.White, 0.48, 0.3, 0.47, 0.24, nil, 11)
			local color = if row == "free" then LOOK.Gold else C.PurpleLight
			text(card, "Amount", part.amount, color, 0.48, 0.58, 0.47, 0.2, nil, 11)
		elseif part then
			GuildKit.icon(card, "Icon", part.icon, 0.5, 0.38, 0.6, 10)
			text(card, "Amount", part.amount, C.White, 0.05, 0.69, 0.9, 0.24, nil, 11)
		end
		local right = if last then 0.92 else 0.84
		local check = GuildKit.icon(card, "Check", UiIcons.Check, right, 0.2, 0.36, 12)
		local lock = GuildKit.icon(card, "Lock", UiIcons.Lock, right, 0.2, 0.32, 12)
		local ready = GuildKit.dot(card, if last then 0.975 else 0.95, 0.08, 13)
		GuildKit.veil(card, 14, function()
			context.send("Tier", row, tier)
		end)
		table.insert(cells, { card = card, check = check, lock = lock, ready = ready, row = row, tier = tier })
	end
	for tier = 1, TIERS do
		cell("free", tier, 0.02)
		cell("paid", tier, 0.58)
		local stone = MoreKit.frame(`Stone{tier}`, at(middle(tier), 0.48), at(STEP * 0.42, 0.13), track, 9)
		stone.AnchorPoint = Vector2.new(0.5, 0.5)
		stone.BackgroundTransparency = 0
		SuperheroTheme.corner(stone, 4)
		SuperheroTheme.stroke(stone, C.Ink, 2)
		stones[tier] =
			{ back = stone, label = text(stone, "Tier", tostring(tier), C.White, 0.08, 0.12, 0.84, 0.72, nil, 10) }
	end

	local function clock()
		local now = context.now()
		local season = GuildRules.clock(now)
		ends.Text = `{GuildRules.season(season.season).name}  •  {if context.live()
			then `ENDS IN {GuildKit.time(season.endsAt - now)}`
			else GuildKit.closed(now)}`
	end
	local function update()
		local view = context.view
		if view == nil then
			return
		end
		local part = view.guild
		local season = GuildRules.clock(context.now())
		local rewards = GuildRules.season(season.season)
		-- What the player reached stays up after the season.
		local mine = (context.live() or season.over) and part.season == season.season
		local valor = if mine then part.valor else 0
		local tier, into, need = GuildClaims.tier(valor)

		-- What isn't drawn yet is a dark shape.
		local skin, hero = SkinDefinitions[rewards.skin], HeroDefinitions[rewards.hero]
		local skinArt = if skin then SpriteSheets.heroes[skin.art] else nil
		local heroArt = if hero then SpriteSheets.heroes[rewards.hero] else nil
		skinName.Text = if skin then string.upper(skin.name) else "SECRET SKIN"
		heroName.Text = if hero then string.upper(hero.name) else "SECRET CHARACTER"
		showSkin(if skinArt then skinArt.card.image else ART.SecretSkin, if skinArt then rewards.skinGrow else nil)
		showHero(if heroArt then heroArt.card.image else ART.SecretHero)

		local done = tier >= TIERS
		tierLine.Text = if done then "EVERY TIER REACHED" else `TIER {tier}/{TIERS}`
		meter.setValue(into / need)
		if meter.label then
			meter.label.Text = if done
				then `{into}/{need} TO +{GuildConfig.EXTRA.tokens} TOKENS`
				else `{SuperheroTheme.withCommas(into)}/{SuperheroTheme.withCommas(need)} VALOR`
		end
		local waiting = if mine then GuildClaims.passWaiting(part) else 0
		all.setText(if waiting > 0 then `CLAIM ALL  •  {waiting}` else "NOTHING TO CLAIM")
		all.setPalette(MoreKit.PALETTES[if waiting > 0 then "Green" else "Slate"])
		local owned = mine and part.elite
		local outside = part.id == ""
		elite.setText(
			if owned
				then "ELITE IS YOURS"
				elseif season.over then "SEASON HAS ENDED"
				elseif outside then "JOIN A GUILD FIRST"
				else EliteWindow.label()
		)
		offer.Visible = owned or not season.over
		atOnce.Text = if owned
			then `+{GuildConfig.ELITE_VALOR}% VALOR`
			elseif outside then "EVERY GUILD MEMBER HAS THIS PASS"
			elseif tier == 0 then `{TIERS} MORE REWARDS AND +{GuildConfig.ELITE_VALOR}% VALOR`
			else `{tier} REWARD{if tier == 1 then "" else "S"} RIGHT AWAY, +{GuildConfig.ELITE_VALOR}% VALOR`
		elite.setPalette(MoreKit.PALETTES[if owned or season.over then "Slate" else "Purple"])
		local from = middle(tier)
		walked.Size = at(if done then 1 else math.max(from + (middle(tier + 1) - from) * into / need, 0), 1)
		for index, stone in stones do
			stone.back.BackgroundColor3 = if index <= tier then C.GoldDeep else LOOK.PlateTop
		end
		for _, made in cells do
			local claimed = mine and part[made.row][tostring(made.tier)] == true
			local ready = mine and GuildClaims.tierReady(part, made.row, made.tier)
			made.check.Visible = claimed
			made.ready.Visible = ready
			made.lock.Visible = made.row == "paid" and not owned and not claimed
			-- On ELITE's row: what would be theirs at once.
			local offered = made.lock.Visible and made.tier <= tier and not season.over
			GuildTheme.trim(made.card, ready, if claimed then C.EmeraldLight elseif offered then C.PurpleLight else nil)
		end
		clock()
	end
	return {
		frame = frame,
		room = "Trophy",
		update = update,
		clock = clock,
		opened = function()
			EliteWindow.readPrice(update)
			centre()
		end,
	}
end

return TrophyRoom
