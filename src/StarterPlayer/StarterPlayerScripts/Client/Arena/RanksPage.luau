--!strict
-- The arena's RANKS tab: the season's skin and the Monday chest on the left, each card a button to a closer look; on the
-- right the six ranks as pillars, each higher than the last, with their crests on top and their rewards cut into the
-- stone.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ArenaConfig = require(ReplicatedStorage.Features.Arena.ArenaConfig)
local ArenaRules = require(ReplicatedStorage.Features.Arena.ArenaRules)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local ArenaKit = require(script.Parent.ArenaKit)
local ArenaTheme = require(script.Parent.ArenaTheme)
local SkinWindow = require(script.Parent.SkinWindow)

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
local HOVER = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local RanksPage = {}

-- Makes a whole card a button that opens its window. Its picture grows a little under the mouse.
local function tappable(card: Frame, picture: GuiObject, onTap: () -> ()): GuiObject
	local grow = Instance.new("UIScale")
	grow.Parent = picture
	local tap = MenuKit.blankButton("Tap", C.Ink, at(0, 0), at(1, 1), card)
	tap.BackgroundTransparency = 1
	tap.ZIndex = 10
	tap.MouseEnter:Connect(function()
		TweenService:Create(grow, HOVER, { Scale = 1.06 }):Play()
	end)
	tap.MouseLeave:Connect(function()
		TweenService:Create(grow, HOVER, { Scale = 1 }):Play()
	end)
	tap.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		onTap()
	end)
	return tap
end

-- The season's skin on its pedestal, or a covered statue while its art isn't in the game. A tap opens SkinWindow.
local function skinCard(parent: Frame, onTap: () -> ()): (season: number) -> ()
	local card = ArenaTheme.card("Skin", at(0, 0), at(SIDE, 0.545), parent, 6)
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
	local tap = tappable(card, art, onTap)
	return function(season: number)
		local skinId = ArenaRules.skin(season)
		local skin = if skinId then SkinDefinitions[skinId] else nil
		local sprite = if skin then SpriteSheets.heroes[skin.art] else nil
		local card_ = if sprite then sprite.card else nil
		statue.Visible = card_ == nil
		pedestal.Visible, art.Visible = card_ ~= nil, card_ ~= nil
		art.Image = if card_ then card_.image else ""
		name.Text = if skin and card_ then string.upper(skin.name) else "COMING SOON"
		tap.Visible = SkinWindow.skinOf(season) ~= nil
	end
end

function RanksPage.create(parent: Frame, context: ArenaKit.Context): ArenaKit.Page
	local frame = MoreKit.frame("Ranks", at(0, 0), at(1, 1), parent, 6)
	local showSkin = skinCard(frame, context.showSkin)

	-- The Monday chest: how far along it is, or OPEN. What it holds is a tap away (ChestWindow).
	local chest = ArenaTheme.card("Chest", at(0, 0.565), at(SIDE, 0.435), frame, 6)
	ArenaKit.text(chest, "Title", "MONDAY CHEST", LOOK.Gold, 0.06, 0.06, 0.88, 0.12)
	local shine = ArenaKit.icon(chest, "Shine", UiIcons.Pets.Sunburst, 0.5, 0.45, 0.8, 7)
	shine.ImageColor3 = LOOK.Gold
	shine.ImageTransparency = 0.45
	local box = ArenaKit.icon(chest, "Box", ART.Chest, 0.5, 0.75, 0.68, 8)
	box.AnchorPoint = Vector2.new(0.5, 1)
	tappable(chest, box, context.showChest)
	local meter = SuperheroTheme.meter({
		name = "Fights",
		position = at(0.07, 0.785),
		size = at(0.86, 0.15),
		parent = chest,
		fillLight = LOOK.Gold,
		fillMain = LOOK.Bronze,
		text = "",
		zIndex = 8,
	})
	local open = MoreKit.button("Open", "OPEN", at(0.07, 0.755), at(0.86, 0.21), chest, "Green", 11)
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

	-- The fights this week, or when the chest they earned opens.
	local function clock()
		local view, state = context.view, context.state
		if view == nil or meter.label == nil then
			return
		end
		local fights = math.min(view.arena.weekFights, ArenaConfig.CHEST_FIGHTS)
		meter.label.Text = if state and fights >= ArenaConfig.CHEST_FIGHTS
			then `OPENS IN {ArenaKit.time(state.weekEndsAt - context.now())}`
			else `{fights} / {ArenaConfig.CHEST_FIGHTS} FIGHTS`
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
		box.Image = if waiting then ART.ChestOpen else ART.Chest
		-- Its open lid needs the room over it.
		local tall = if waiting then 0.55 else 0.68
		box.Size = at(tall, tall)
		shine.Visible = waiting
		open.root.Visible = waiting
		meter.track.Visible = not waiting
		meter.setValue(math.min(arena.weekFights / ArenaConfig.CHEST_FIGHTS, 1))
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
			shine.Rotation = elapsed * 14 % 360
		end,
		opened = update,
	}
end

return RanksPage
