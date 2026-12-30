--!strict
-- Opening a guild's loot bag (docs/GUILDS.md, "The bag"), a full screen in the dark. The Silent King draws every sound in:
-- rings close on the bag, there's one beat of nothing, then it all comes out at once, and the cards with it. The hero
-- walks out first when he's in one. The rings and the burst are his own (SpriteSheets). It only shows what the server
-- gave: a tap skips to the cards, closing changes nothing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local GuildBag = require(ReplicatedStorage.Features.Guild.GuildBag)
local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local GuildKit = require(script.Parent.GuildKit)
local GuildTheme = require(script.Parent.GuildTheme)

type Drop = GuildConfig.Drop

-- As GuildBags.Opened sends it.
export type Got = { drop: number, quality: number?, soldGems: number? }
export type Opened = { bag: string, got: { Got }, left: number, stopped: string }

local C = SuperheroTheme.COLORS
local LOOK = GuildTheme.COLORS
local at = UDim2.fromScale
local text = GuildKit.text
local MIDDLE = Vector2.new(0.5, 0.5)
local SOUND = Color3.fromRGB(150, 226, 255)
-- Worst first: the sound and the light of an opening are its best drop's.
local RANKS = { "Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine" }
local BURSTS = {
	Legendary = "summon_burst_legendary",
	Mythic = "summon_burst_mythic",
	Secret = "summon_burst_secret",
	Divine = "summon_burst_divine",
} :: { [string]: string }
-- The rings that close: how many, seconds between two, and how long one takes.
local RINGS, RING_GAP, RING_TIME = 5, 0.17, 0.44
-- The beat of nothing.
local SILENCE = 0.55
-- How long the hero stands alone.
local ALONE = 3.2
-- Most cards in a row, a card's width in the screen's, and its height by its width.
local ACROSS, CARD_WIDTH, CARD_SHAPE = 5, 0.165, 1.28

local BagScene = {}

-- What a drop is called, and what kind of thing it is.
function BagScene.nameOf(drop: Drop): string
	if drop.hero then
		return string.upper(HeroDefinitions[drop.hero].name)
	elseif drop.gear then
		return string.upper(GearDefinitions[drop.gear].name)
	elseif drop.mythicTokens then
		return if drop.mythicTokens == 1 then "MYTHIC TOKEN" else `{drop.mythicTokens} MYTHIC TOKENS`
	elseif drop.emblemTokens then
		return `{SuperheroTheme.withCommas(drop.emblemTokens)} EMBLEM TOKENS`
	end
	return `{SuperheroTheme.withCommas(drop.ore or 0)} ORE`
end

function BagScene.kindOf(drop: Drop): string
	if drop.hero then
		return `{string.upper(HeroDefinitions[drop.hero].rarity)} HERO`
	elseif drop.gear then
		local gear = GearDefinitions[drop.gear]
		return `{string.upper(gear.rarity)} {string.upper(gear.slot)}`
	end
	return if drop.mythicTokens then "MYTHIC" else "SUPPLIES"
end

function BagScene.picture(label: ImageLabel, drop: Drop)
	if drop.gear then
		MenuKit.showGear(label, drop.gear)
		return
	end
	local sheet = if drop.hero then SpriteSheets.heroes[drop.hero] else nil
	label.ImageRectOffset, label.ImageRectSize = Vector2.zero, Vector2.zero
	label.ScaleType, label.ResampleMode = Enum.ScaleType.Fit, Enum.ResamplerMode.Pixelated
	label.Image = if sheet
		then sheet.icon.image
		elseif drop.mythicTokens then UiIcons.MythicToken
		elseif drop.emblemTokens then UiIcons.Emblem
		else UiIcons.Ore
end

-- `open`: asks for that many more. `left`: bags still held.
function BagScene.create(
	layer: Frame,
	open: (amount: number) -> (),
	left: () -> number
): { play: (opened: Opened) -> (), hide: () -> () }
	local current: Instance? = nil
	local function hide()
		if current then
			current:Destroy()
			current = nil
		end
	end

	local function play(opened: Opened)
		local bag = GuildBag.byId[opened.bag]
		if bag == nil or #opened.got == 0 then
			return
		end
		hide()
		-- Wider than the canvas, as the guild's screen; `stage` is the canvas again.
		local root = Instance.new("TextButton")
		root.Name = "GuildBagScene"
		root.Text = ""
		root.AutoButtonColor = false
		root.BackgroundColor3 = Color3.fromRGB(3, 5, 14)
		root.BackgroundTransparency = 1
		root.BorderSizePixel = 0
		root.AnchorPoint = MIDDLE
		root.Position = at(0.5, 0.5)
		root.Size = at(3, 3)
		root.ZIndex = 60
		root.Parent = layer
		current = root
		local stage = MoreKit.frame("Stage", at(0.5, 0.5), at(1 / 3, 1 / 3), root, 61)
		stage.AnchorPoint = MIDDLE

		local best, hero = "Rare", nil :: string?
		for _, got in opened.got do
			local drop = bag.drops[got.drop]
			local rarity = GuildBag.rarity(drop)
			if (table.find(RANKS, rarity) or 0) > (table.find(RANKS, best) or 0) then
				best = rarity
			end
			hero = hero or drop.hero
		end
		local light = C.Rarity[best]

		local function tween(object: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?)
			TweenService:Create(object, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad), goal):Play()
		end
		-- The bag's own hero's effect pieces.
		local owner = bag.drops[1].hero
		local sheet = if owner then SpriteSheets.heroes[owner] else nil
		local function effect(name: string, size: number, z: number, color: Color3?): ImageLabel
			local art = if sheet then sheet.ultimateEffects[name] else nil
			local made =
				GuildTheme.picture(name, if art then art.image else "", at(0.5, 0.46), at(size, size), stage, z)
			made.AnchorPoint = MIDDLE
			made.SizeConstraint = Enum.SizeConstraint.RelativeYY
			made.ImageColor3 = color or C.White
			return made
		end

		tween(root, 0.2, { BackgroundTransparency = 0 })
		local sack = GuildTheme.picture("Bag", UiIcons.Guild.Bags[bag.id] or "", at(0.5, 0.36), at(0.4, 0.4), stage, 66)
		sack.AnchorPoint = MIDDLE
		sack.SizeConstraint = Enum.SizeConstraint.RelativeYY
		tween(sack, 0.26, { Position = at(0.5, 0.46) }, Enum.EasingStyle.Back)

		-- 1: into the bag. 2: he stands alone. 3: the cards.
		local step = 1
		local cards: () -> ()

		local function spread()
			if step >= 2 or root.Parent == nil then
				return
			end
			step = 2
			sack.Visible = false
			SoundPlayer.play(BURSTS[best] or "summon_burst_normal")
			local flash = Instance.new("Frame")
			flash.Name = "Flash"
			flash.BackgroundColor3 = light:Lerp(C.White, 0.6)
			flash.BorderSizePixel = 0
			flash.Size = at(1, 1)
			flash.ZIndex = 70
			flash.Parent = root
			tween(flash, 0.4, { BackgroundTransparency = 1 })
			for index, name in { "ring", "burst", "arcs" } do
				local wave = effect(name, 0.2, 62 + index, if name == "burst" then nil else light:Lerp(C.White, 0.35))
				tween(
					wave,
					0.45 + index * 0.13,
					{ Size = at(1.5 + index * 0.35, 1.5 + index * 0.35), ImageTransparency = 1 }
				)
			end
			tween(root, 0.5, { BackgroundColor3 = light:Lerp(Color3.fromRGB(5, 7, 18), 0.86) })
			local walker = hero
			if walker == nil then
				cards()
				return
			end
			-- He was in there.
			local king = MoreKit.frame("King", at(0, 0), at(1, 1), stage, 64)
			for index, size in { 1.25, 0.86 } do
				local halo = effect("ring", size * 0.4, 62, SOUND)
				halo.Parent = king
				halo.ImageTransparency = 0.35 + index * 0.1
				tween(halo, 0.7, { Size = at(size, size) }, Enum.EasingStyle.Back)
			end
			local figure = GuildKit.figure(king, 0.5, 0.79, 0.3, 65, false, 0)
			figure.showHero({ heroId = walker })
			local title =
				text(king, "Name", string.upper(HeroDefinitions[walker].name), LOOK.Gold, 0.15, 0.8, 0.7, 0.11, nil, 68)
			local rarity = HeroDefinitions[walker].rarity
			text(king, "Kind", `{string.upper(rarity)} HERO`, C.Rarity[rarity], 0.3, 0.915, 0.4, 0.05, nil, 68)
			title.Size, title.Position = at(1.2, 0.2), at(-0.1, 0.75)
			tween(title, 0.3, { Size = at(0.7, 0.11), Position = at(0.15, 0.8) }, Enum.EasingStyle.Back)
			SoundPlayer.play("battle_drop_special")
			task.spawn(function()
				local began = os.clock()
				while step == 2 and root.Parent and os.clock() - began < ALONE do
					figure.animate(os.clock() - began)
					task.wait(0.1)
				end
				king:Destroy()
				cards()
			end)
		end

		cards = function()
			if step >= 3 or root.Parent == nil then
				return
			end
			step = 3
			local alone = stage:FindFirstChild("King")
			if alone then
				alone:Destroy()
			end
			local total = #opened.got
			local rows = math.ceil(total / ACROSS)
			-- One alone stands large.
			local width = if total == 1 then 0.27 elseif rows == 1 then 0.18 else CARD_WIDTH
			text(stage, "Title", string.upper(bag.name), LOOK.Gold, 0.2, 0.035, 0.6, 0.075, nil, 68)
			for index, got in opened.got do
				local drop = bag.drops[got.drop]
				local rarity = GuildBag.rarity(drop)
				local color = C.Rarity[rarity]
				local row, column = (index - 1) // ACROSS, (index - 1) % ACROSS
				local inRow = math.min(total - row * ACROSS, ACROSS)
				local x = 0.5 + (column - (inRow - 1) / 2) * (width + 0.013)
				local y = if rows == 1 then 0.47 else 0.3 + row * 0.365
				local holder = MoreKit.frame(`Card{index}`, at(0.5, 0.46), at(width, 1), stage, 66)
				holder.AnchorPoint = MIDDLE
				local shape = Instance.new("UIAspectRatioConstraint")
				shape.AspectRatio = 1 / (if rows == 1 then CARD_SHAPE else 1.13)
				shape.Parent = holder
				local card = GuildTheme.card("Plate", at(0, 0), at(1, 1), holder, 66)
				GuildTheme.trim(card, false, color, rarity)
				local spot = GuildTheme.picture("Spot", UiIcons.Guild.Spot, at(0.5, 0.36), at(0.98, 0.66), card, 67)
				spot.AnchorPoint = MIDDLE
				spot.ImageColor3 = color
				spot.ImageTransparency = if (table.find(RANKS, rarity) or 0) >= 4 then 0.3 else 0.6
				local picture = GuildTheme.picture("Picture", "", at(0.5, 0.35), at(0.72, 0.54), card, 68)
				picture.AnchorPoint = MIDDLE
				BagScene.picture(picture, drop)
				text(card, "Name", BagScene.nameOf(drop), C.White, 0.06, 0.64, 0.88, 0.1, nil, 69)
				text(card, "Kind", BagScene.kindOf(drop), color, 0.06, 0.75, 0.88, 0.075, nil, 69)
				local quality, sold = got.quality, got.soldGems or 0
				if sold > 0 then
					local words = `AUTO SOLD: +{SuperheroTheme.withCommas(sold)} GEMS`
					text(card, "Sold", words, LOOK.Gold, 0.06, 0.85, 0.88, 0.07, nil, 69)
				elseif quality then
					local grade = GearStats.grade(quality)
					text(card, "Grade", `GRADE {grade}`, MenuKit.GRADE_COLORS[grade], 0.06, 0.85, 0.88, 0.075, nil, 69)
				end
				local zoom = Instance.new("UIScale")
				zoom.Scale = 0.1
				zoom.Parent = holder
				task.delay((index - 1) * 0.055, function()
					if holder.Parent then
						tween(zoom, 0.26, { Scale = 1 }, Enum.EasingStyle.Back)
						tween(holder, 0.26, { Position = at(x, y) }, Enum.EasingStyle.Quad)
						if index > 1 then
							SoundPlayer.play("reveal_summary_pop")
						end
					end
				end)
			end
			local note = if opened.stopped ~= ""
				then opened.stopped
				elseif hero then `{string.upper(HeroDefinitions[hero].name)} WAITS IN YOUR BAG, UNDER HEROES`
				else ""
			local foot = 0.9
			if note ~= "" then
				text(stage, "Note", note, LOOK.Words, 0.2, 0.812, 0.6, 0.045, nil, 68)
			end
			local more = math.min(left(), GuildConfig.BAG_OPEN_MOST, math.max(total, 1))
			local again = more > 0 and opened.stopped == ""
			local done = MoreKit.button(
				"Done",
				"DONE",
				at(if again then 0.29 else 0.4, foot - 0.025),
				at(0.2, 0.095),
				stage,
				if again then "Blue" else "Green",
				70
			)
			done.root.Activated:Connect(function()
				SoundPlayer.play("ui_modal_close")
				if current == root then
					hide()
				end
			end)
			if again then
				local anew = MoreKit.button(
					"Again",
					if more == 1 then "OPEN 1 MORE" else `OPEN {more} MORE`,
					at(0.51, foot - 0.025),
					at(0.2, 0.095),
					stage,
					"Green",
					70
				)
				anew.root.Activated:Connect(function()
					open(more)
				end)
			end
		end

		root.Activated:Connect(function()
			if step == 1 then
				spread()
			elseif step == 2 then
				cards()
			end
		end)

		task.spawn(function()
			task.wait(0.28)
			for index = 1, RINGS do
				if step > 1 or root.Parent == nil then
					return
				end
				if index % 2 == 1 then
					SoundPlayer.play("summon_charge_big")
				end
				local ring = effect("ring", 1.7, 64, SOUND)
				ring.ImageTransparency = 1
				tween(ring, RING_TIME, { Size = at(0.12, 0.12), ImageTransparency = 0.05 }, Enum.EasingStyle.Sine)
				task.delay(RING_TIME, function()
					ring:Destroy()
				end)
				sack.Rotation = if index % 2 == 0 then -index else index
				tween(sack, RING_GAP, { Rotation = 0, Size = at(0.4 - index * 0.012, 0.4 - index * 0.012) })
				task.wait(RING_GAP)
			end
			task.wait(RING_TIME)
			if step > 1 or root.Parent == nil then
				return
			end
			-- Nothing at all.
			sack.ImageColor3 = Color3.fromRGB(26, 34, 54)
			task.wait(SILENCE)
			spread()
		end)
	end

	return { play = play, hide = hide }
end

return BagScene
