--!strict
-- The arena's RANKS tab: the season's skin under its cloth and the Monday chest on the left; on the right the six
-- ranks as pillars, each higher than the last, with their crests on top and their rewards cut into the stone.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaConfig = require(ReplicatedStorage.Features.Arena.ArenaConfig)
local ArenaRules = require(ReplicatedStorage.Features.Arena.ArenaRules)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local ArenaKit = require(script.Parent.ArenaKit)
local ArenaTheme = require(script.Parent.ArenaTheme)

local C = SuperheroTheme.COLORS
local LOOK = ArenaTheme.COLORS
local ART = UiIcons.Arena
local at = UDim2.fromScale
local SECRET = C.Rarity.Secret

-- The left column's width; the first pillar's height and what each one after it adds.
local SIDE = 0.235
local FIRST, STEP = 0.6, 0.026
-- The most kinds of things a rank gives.
local REWARDS = 3

local RanksPage = {}

-- The season's skin on its pedestal, or a covered statue while its art isn't in the game.
local function skinCard(parent: Frame): (season: number) -> ()
	local card = ArenaTheme.card("Skin", at(0, 0), at(SIDE, 0.575), parent, 6)
	ArenaTheme.trim(card, false, SECRET:Lerp(C.White, 0.35))
	ArenaKit.text(card, "Title", "SEASON SKIN", LOOK.Gold, 0.06, 0.05, 0.88, 0.1)
	local glow = ArenaKit.icon(card, "Glow", UiIcons.Pets.Sunburst, 0.5, 0.46, 0.84, 7)
	glow.ImageColor3 = SECRET
	glow.ImageTransparency = 0.55
	local statue = ArenaTheme.picture("Statue", ART.Statue, at(0.5, 0.79), at(0.9, 0.62), card, 8)
	statue.AnchorPoint = Vector2.new(0.5, 1)
	local pedestal = ArenaTheme.picture("Pedestal", ART.Pedestal, at(0.5, 0.79), at(0.9, 0.185), card, 8)
	pedestal.AnchorPoint = Vector2.new(0.5, 1)
	local art = SuperheroTheme.icon("Art", "", at(0.5, 0.69), at(0.9, 0.54), card, false)
	art.AnchorPoint = Vector2.new(0.5, 1)
	art.ZIndex = 9
	local name = ArenaKit.text(card, "Name", "", C.White, 0.05, 0.795, 0.9, 0.085)
	ArenaKit.text(card, "How", "REACH CHALLENGER", SECRET:Lerp(C.White, 0.5), 0.05, 0.89, 0.9, 0.075)
	return function(season: number)
		local skinId = ArenaRules.skin(season)
		local skin = if skinId then SkinDefinitions[skinId] else nil
		local sprite = if skin then SpriteSheets.heroes[skin.art] else nil
		local card_ = if sprite then sprite.card else nil
		statue.Visible = card_ == nil
		pedestal.Visible, art.Visible = card_ ~= nil, card_ ~= nil
		art.Image = if card_ then card_.image else ""
		name.Text = if skin and card_ then string.upper(skin.name) else "COMING SOON"
	end
end

function RanksPage.create(parent: Frame, context: ArenaKit.Context): ArenaKit.Page
	local frame = MoreKit.frame("Ranks", at(0, 0), at(1, 1), parent, 6)
	local showSkin = skinCard(frame)

	local chest = ArenaTheme.card("Chest", at(0, 0.6), at(SIDE, 0.4), frame, 6)
	ArenaKit.text(chest, "Title", "MONDAY CHEST", LOOK.Gold, 0.06, 0.07, 0.88, 0.13)
	local chestLine = ArenaKit.text(chest, "Line", "", LOOK.Sand, 0.06, 0.215, 0.88, 0.085)
	local box = ArenaTheme.picture("Box", ART.Chest, at(0.27, 0.68), at(0.42, 0.4), chest, 8)
	box.AnchorPoint = Vector2.new(0.5, 1)
	local chestPrize = MoreKit.frame("Holds", at(0.5, 0.315), at(0.48, 0.4), chest, 8)
	local chestShown = 0
	local meter = SuperheroTheme.meter({
		name = "Fights",
		position = at(0.07, 0.74),
		size = at(0.86, 0.16),
		parent = chest,
		fillLight = LOOK.Gold,
		fillMain = LOOK.Bronze,
		text = "",
		zIndex = 8,
	})
	local open = MoreKit.button("Open", "OPEN", at(0.07, 0.7), at(0.86, 0.24), chest, "Green", 9)
	open.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		context.send("Claim", "Chest")
	end)

	local rows: { (view: any) -> () } = {}
	local glows: { [number]: ImageLabel } = {}
	local count = #ArenaConfig.RANKS
	local width = (1 - SIDE - 0.01) / count
	for place, rank in ArenaConfig.RANKS do
		local height = FIRST + (place - 1) * STEP
		local column = MoreKit.frame(rank.id, at(SIDE + 0.01 + (place - 1) * width, 0), at(width, 1), frame, 6)
		local glow = SuperheroTheme.icon("Glow", UiIcons.Pets.Sunburst, at(0.5, 1 - height - 0.1), at(1.5, 1.5), column)
		glow.AnchorPoint = Vector2.new(0.5, 0.5)
		glow.ImageColor3 = rank.color
		glow.ImageTransparency = 0.35
		glow.ZIndex = 6
		glows[place] = glow
		local pillar = ArenaTheme.picture("Pillar", ART.Pillar, at(0.02, 1 - height), at(0.96, height), column, 7)
		pillar.ScaleType = Enum.ScaleType.Slice
		pillar.ResampleMode = Enum.ResamplerMode.Pixelated
		pillar.SliceCenter = Rect.new(39, 54, 105, 144)
		pillar.SliceScale = 0.34
		local crest, showCrest = ArenaKit.rankBadge(column, at(0.5, 1 - height + 0.022), at(1.02, 0.36), 9)
		crest.AnchorPoint = Vector2.new(0.5, 1)

		-- The words and rewards, inside the pillar's dark panel.
		local panel = MoreKit.frame("Panel", at(0.14, 0.115), at(0.72, 0.8), pillar, 8)
		local name = ArenaKit.text(panel, "Name", rank.name, C.White, -0.08, 0.02, 1.16, 0.125)
		ArenaKit.text(
			panel,
			"From",
			if rank.from > 0 then `{SuperheroTheme.withCommas(rank.from)} PTS` else "START",
			LOOK.Dust,
			0,
			0.155,
			1,
			0.095
		)
		ArenaKit.prizeColumn(panel, ArenaKit.rankReward(place), at(0, 0.28), at(1, 0.44), REWARDS, 9)
		local claim = MoreKit.button("Claim", "CLAIM", at(-0.1, 0.745), at(1.2, 0.225), panel, "Green", 10)
		claim.root.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			context.send("Claim", "Rank", rank.id)
		end)
		local check = ArenaKit.icon(panel, "Check", UiIcons.Check, 0.5, 0.855, 0.2, 10)
		local lock = ArenaKit.icon(panel, "Lock", UiIcons.Lock, 0.5, 0.855, 0.18, 10)
		local waits = ArenaKit.text(panel, "Waits", "SKIN COMING SOON", LOOK.Gold, -0.05, 0.76, 1.1, 0.18, nil, 10)
		waits.TextWrapped = true
		rows[place] = function(view: any)
			local arena = view.arena
			local reached: boolean = arena.rank >= place
			local claimed: boolean = arena.claimed[rank.id] == true
			local skinId = if place == count then ArenaRules.skin(arena.season) else nil
			local waiting = if skinId then SkinDefinitions[skinId] == nil else false
			claim.root.Visible = reached and not claimed and not waiting
			waits.Visible = reached and not claimed and waiting
			check.Visible = claimed
			lock.Visible = not reached
			showCrest(place, not reached)
			glow.Visible = arena.rank == place
			pillar.ImageColor3 = if reached then C.White:Lerp(rank.color, 0.12) else Color3.fromRGB(142, 126, 136)
			name.TextColor3 = if reached then rank.color:Lerp(C.White, 0.45) else LOOK.Dust
		end
	end

	local function clock()
		local view, state = context.view, context.state
		if view and state and view.arena.chest == 0 and view.arena.weekFights >= ArenaConfig.CHEST_FIGHTS then
			chestLine.Text = `EARNED! OPENS IN {ArenaKit.time(state.weekEndsAt - context.now())}`
		end
	end
	local function update()
		local view = context.view
		if view == nil then
			return
		end
		local arena = view.arena
		showSkin(arena.season)
		for _, set in rows do
			set(view)
		end
		local waiting = arena.chest > 0
		local place = if waiting then arena.chest else arena.rank
		if chestShown ~= place then
			chestShown = place
			chestPrize:ClearAllChildren()
			ArenaKit.prizeColumn(chestPrize, ArenaRules.rankAt(place).chest, at(0, 0), at(1, 1), REWARDS, 8)
		end
		box.Image = if waiting then ART.ChestOpen else ART.Chest
		open.root.Visible = waiting
		meter.track.Visible = not waiting
		local fights = math.min(arena.weekFights, ArenaConfig.CHEST_FIGHTS)
		meter.setValue(fights / ArenaConfig.CHEST_FIGHTS)
		if meter.label then
			meter.label.Text = `{fights} / {ArenaConfig.CHEST_FIGHTS} FIGHTS`
		end
		chestLine.Text = if waiting
			then `LAST WEEK'S, AS {ArenaRules.rankAt(place).name}`
			else `FIGHT {ArenaConfig.CHEST_FIGHTS} TIMES THIS WEEK`
		clock()
	end
	return {
		frame = frame,
		update = update,
		clock = clock,
		animate = function(elapsed: number)
			for _, glow in glows do
				glow.Rotation = elapsed * 14 % 360
			end
		end,
		opened = update,
	}
end

return RanksPage
