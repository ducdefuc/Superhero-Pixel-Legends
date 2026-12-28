--!strict
-- The season's skin, over the arena: it stands in its own place and now and then strikes its ultimate's pose, beside
-- what it changes and how far away it is. A tap on the skin in RANKS opens it. Its light, place and lines are its look
-- in the shop's list (Shop/OfferLooks), so a season's skin needs one.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaConfig = require(ReplicatedStorage.Features.Arena.ArenaConfig)
local ArenaRules = require(ReplicatedStorage.Features.Arena.ArenaRules)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local IdleSprite = require(script.Parent.Parent.UI.IdleSprite)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local OfferLooks = require(script.Parent.Parent.Shop.OfferLooks)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local ArenaKit = require(script.Parent.ArenaKit)
local ArenaTheme = require(script.Parent.ArenaTheme)

local C = SuperheroTheme.COLORS
local LOOK = ArenaTheme.COLORS
local at = UDim2.fromScale
-- The scene's width; the words have the rest, from RIGHT on.
local SCENE, RIGHT = 0.5, 0.525
-- How tall the hero stands, as a share of the scene's width, and where their feet are.
local HERO_HEIGHT, FEET = 0.62, 0.9
-- Seconds between two poses, and how long one is held.
local POSE_EVERY, POSE_SECONDS = 4.5, 1.1
local EMBERS = 7
local ROWS = 3

local SkinWindow = {}

-- The season's skin if it can be shown: its art is in the game and it has a look.
function SkinWindow.skinOf(season: number): string?
	local skinId = ArenaRules.skin(season)
	local skin = if skinId then SkinDefinitions[skinId] else nil
	return if skin and SpriteSheets.heroes[skin.art] and OfferLooks[skinId :: string] then skinId else nil
end

function SkinWindow.create(layer: Frame, context: ArenaKit.Context): ArenaKit.Window
	local window = ArenaKit.window(layer, "ArenaSkin", "SEASON SKIN", at(0.76, 0.78))
	local content = window.content

	local card = ArenaTheme.card("Scene", at(0, 0), at(SCENE, 1), content, 6)
	local scene = MoreKit.frame("Place", at(0.015, 0.015), at(0.97, 0.97), card, 6)
	scene.ClipsDescendants = true
	local map = ArenaTheme.picture("Map", "", at(0, 0), at(1, 1), scene, 1, Enum.ScaleType.Crop)
	local seal = ArenaKit.icon(scene, "Seal", "", 0.5, 0.52, 0.8, 3)
	local burst = ArenaKit.icon(scene, "Burst", "", 0.5, 0.55, 0.8, 4)
	burst.ImageTransparency = 1
	local sprite = IdleSprite.make("Hero", scene, at(0.5, FEET), at(0, 0), 6, false, 0, 0, 0, C.White)
	sprite.holder.AnchorPoint = Vector2.new(0.5, 1)
	sprite.holder.SizeConstraint = Enum.SizeConstraint.RelativeXX
	local embers: { ImageLabel } = {}
	for index = 1, EMBERS do
		embers[index] = ArenaKit.icon(scene, `Ember{index}`, "", 0.5, 1, 0.08, 9)
	end

	local name = ArenaKit.text(content, "Name", "", C.White, RIGHT, 0.01, 1 - RIGHT, 0.11, ArenaKit.LEFT)
	local whose = ArenaKit.text(content, "Hero", "", LOOK.Sand, RIGHT, 0.13, 1 - RIGHT, 0.06, ArenaKit.LEFT)
	local rows: { { icon: ImageLabel, title: TextLabel, line: TextLabel } } = {}
	for index = 1, ROWS do
		local row =
			ArenaTheme.plate(`Row{index}`, at(RIGHT, 0.225 + (index - 1) * 0.165), at(1 - RIGHT, 0.15), content, 7)
		SuperheroTheme.stroke(row, LOOK.Bronze, 1.5)
		rows[index] = {
			icon = ArenaKit.icon(row, "Icon", "", 0.09, 0.5, 0.72),
			title = ArenaKit.text(row, "Title", "", LOOK.Gold, 0.185, 0.14, 0.79, 0.38, ArenaKit.LEFT),
			line = ArenaKit.text(row, "Line", "", LOOK.Sand, 0.185, 0.56, 0.79, 0.28, ArenaKit.LEFT),
		}
	end
	local how = ArenaKit.text(content, "How", "", LOOK.Gold, RIGHT, 0.775, 1 - RIGHT, 0.07)
	local meter = SuperheroTheme.meter({
		name = "Points",
		position = at(RIGHT, 0.87),
		size = at(1 - RIGHT, 0.11),
		parent = content,
		fillLight = LOOK.Gold,
		fillMain = LOOK.Bronze,
		text = "",
		zIndex = 8,
	})

	local pose: number? = nil
	-- When the window opened, so the first pose comes at once.
	local since = 0
	local function update()
		local view = context.view
		local skinId = if view then SkinWindow.skinOf(view.arena.season) else nil
		if view == nil or skinId == nil then
			return
		end
		local skin, look = SkinDefinitions[skinId], OfferLooks[skinId]
		local art = SpriteSheets.heroes[skin.art]
		local place = SpriteSheets.backgrounds[look.map]
		map.Image = if place then place.image else ""
		map.ImageColor3 = look.light
		seal.Image = look.seal.image
		seal.ImageColor3 = look.sealLight or C.White
		burst.Image = look.burst.image
		for _, ember in embers do
			ember.Image = look.ember.image
		end
		local grow = HERO_HEIGHT / art.bodySize.Y
		sprite.holder.Size = at(art.cellSize.X * grow, art.cellSize.Y * grow)
		IdleSprite.setHero(sprite, skin.art, look.rim)
		pose = art.ultimate

		name.Text = string.upper(skin.name)
		name.TextColor3 = skin.color:Lerp(C.White, 0.45)
		local hero = string.upper(HeroStats.displayName(skin.hero))
		whose.Text = `A SKIN FOR {hero}`
		for index, row in rows do
			local words = look.rows[index]
			row.icon.Image = words.icon
			row.title.Text = words.title
			-- The first row is what the skin adds, which arena fights leave out.
			row.line.Text = if index == 1 then "IN EVERY MODE BUT THE ARENA" else words.line
		end

		local arena = view.arena
		local last = #ArenaConfig.RANKS
		local rank = ArenaConfig.RANKS[last]
		how.Text = if arena.claimed[rank.id]
			then "YOU EARNED IT THIS SEASON"
			elseif arena.rank >= last then `REACHED! CLAIM IT UNDER {rank.name}`
			else `REACH {rank.name} THIS SEASON`
		meter.setValue(math.clamp(arena.points / rank.from, 0, 1))
		if meter.label then
			meter.label.Text = if arena.rank >= last
				then `{SuperheroTheme.withCommas(arena.points)} POINTS`
				else `{SuperheroTheme.withCommas(arena.points)} / {SuperheroTheme.withCommas(rank.from)} POINTS`
		end
	end
	window.update = update
	window.animate = function(elapsed: number)
		if since == 0 then
			since = elapsed
		end
		local time = (elapsed - since) % POSE_EVERY
		local posing = time < POSE_SECONDS
		IdleSprite.tick(sprite, elapsed, if posing then pose else nil)
		local spread = math.min(1, time / POSE_SECONDS)
		local size = 0.5 + 0.8 * (1 - (1 - spread) ^ 3)
		burst.Size = at(size, size)
		burst.ImageTransparency = if posing then 0.1 + 0.9 * spread else 1
		seal.Rotation = elapsed * 12 % 360
		seal.ImageTransparency = 0.3 + 0.12 * math.sin(elapsed * 1.6)
		for index, ember in embers do
			local seed = index * 0.618 % 1
			local life = (elapsed * (0.11 + 0.08 * seed) + index * 0.37) % 1
			ember.Position = at(0.08 + 0.84 * seed + math.sin(elapsed * 1.3 + index) * 0.02, 1.04 - life * 1.1)
			ember.ImageTransparency = 1 - 0.9 * math.sin(life * math.pi)
			ember.Rotation = elapsed * 40 + index * 50
			local wide = 0.035 + 0.05 * seed
			ember.Size = at(wide, wide)
		end
	end
	local show = window.show
	window.show = function()
		since = 0
		show()
	end
	return window
end

return SkinWindow
