--!strict
-- Opening Doom Crystals (docs/EMPEROR_GOD.md, "Doom Tokens"), over the event's screen: the crystal shakes and
-- cracks, bursts, and what was in it lands as cards. The skin has a moment of its own (`skin`), which the TOKEN
-- SHOP and the BAG's USE have too. The server has given everything by then, so closing or skipping it loses nothing. The caller
-- steps it (DoomPages).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local DoomTokens = require(ReplicatedStorage.Features.Events.DoomTokens)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local Icons = require(ReplicatedStorage.Features.UI.UiIcons)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local OfferLooks = require(script.Parent.Parent.Shop.OfferLooks)
local IdleSprite = require(script.Parent.Parent.UI.IdleSprite)
local Rainbow = require(script.Parent.Parent.UI.Rainbow)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)
local Chrome = require(script.Parent.RaidChrome)

local C = Theme.COLORS
local at = UDim2.fromScale
local CENTER = Vector2.new(0.5, 0.5)
-- Over the pages, under nothing of the window.
local LAYER = 40
-- Seconds of shaking, when in them the crystal cracks, and seconds from the burst to the cards.
local BUILD, CRACKS, FLY = 1.35, { 0.45, 0.95 }, 0.5
-- The crystal's picture is 384 x 480.
local CRYSTAL_RATIO = 0.8
local GREEN = Color3.fromRGB(104, 240, 138)

-- One opened crystal, as the server sends it (DoomProgress.Pull).
export type Pull = { index: number }

-- `step` moves it while it's up; `close` takes it away at once.
export type Scene = { step: (dt: number) -> (), close: () -> () }

local CrystalScene = {}

-- The picture of what a prize is made of (the skin shows him instead: `art`).
function CrystalScene.icon(prize: DoomTokens.Prize): string
	return if prize.skin
		then (SpriteSheets.heroes[prize.skin].icon :: any).image
		elseif prize.mythicTokens then Icons.MythicToken
		elseif prize.luckyRecruits then Icons.LuckyRecruit
		elseif prize.arenaTickets then Icons.Arena.Ticket
		elseif prize.eggs then Icons.Pets.EggIcon
		elseif prize.gems then Icons.Gem
		elseif prize.ore then Icons.Ore
		else Icons.Emblem
end

-- How rare a crystal's prize looks, by its chance.
function CrystalScene.rarity(crystal: DoomTokens.Crystal): string
	return if crystal.prize.skin
		then "Divine"
		elseif crystal.chance < 0.01 then "Secret"
		elseif crystal.prize.mythicTokens then "Mythic"
		elseif crystal.chance <= 0.05 then "Legendary"
		elseif crystal.chance <= 0.12 then "Epic"
		else "Rare"
end

local function picture(parent: Instance, name: string, image: string, x: number, y: number, size: number, z: number)
	local made = Theme.icon(name, image, at(x, y), at(size, size), parent, false)
	made.AnchorPoint = CENTER
	made.SizeConstraint = Enum.SizeConstraint.RelativeYY
	made.ZIndex = z
	return made
end

local function glow(parent: Instance, size: number, color: Color3, z: number): ImageLabel
	local made = picture(parent, "Glow", "rbxasset://textures/glow.png", 0.5, 0.46, size, z)
	made.ResampleMode = Enum.ResamplerMode.Default
	made.ImageColor3 = color
	return made
end

-- The dark hall behind it all (`place`, or the Emperor God's), over the whole window (its content is a little smaller), and the content-sized
-- stage on it. It takes every tap, so nothing under it can be pressed. With `wide`, `parent` is a layer in the
-- middle of the screen and not a window: the hall goes on past its edges, over screens of any shape.
local function hall(parent: Instance, name: string, wide: boolean?, place: string?): (TextButton, Frame)
	local root = Instance.new("TextButton")
	root.Name = name
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundColor3 = C.Ink
	root.BorderSizePixel = 0
	root.Position = if wide then at(-1, -0.5) else at(-0.0208, -0.0714)
	root.Size = if wide then at(3, 2) else at(1.0417, 1.0989)
	root.ClipsDescendants = true
	root.ZIndex = LAYER
	root.Parent = parent
	local art = SpriteSheets.backgrounds[place or "EmperorGodMap"]
	local map = Theme.icon("Map", art.image, at(0, 0), at(1, 1), root, false)
	map.ScaleType = Enum.ScaleType.Crop
	map.ImageColor3 = Color3.fromRGB(92, 108, 112)
	map.ImageTransparency = 0.35
	map.ZIndex = LAYER
	if wide then
		-- Wide enough for a phone's 2.4 to 1.
		map.AnchorPoint = CENTER
		map.Position = at(0.5, 0.5)
		map.Size = at(0.48, 0.52)
		return root, MoreKit.frame("Stage", at(1 / 3, 0.25), at(1 / 3, 0.5), root, LAYER + 1)
	end
	return root, MoreKit.frame("Stage", at(0.02, 0.065), at(0.96, 0.91), root, LAYER + 1)
end

local function pop(object: GuiObject, from: number, seconds: number)
	local size = Instance.new("UIScale")
	size.Scale = from
	size.Parent = object
	TweenService:Create(size, TweenInfo.new(seconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
end

local function action(stage: Instance, name: string, text: string, x: number, w: number, color: MoreKit.ButtonColor)
	return MoreKit.button(name, text, at(x, 0.845), at(w, 0.13), stage, color, LAYER + 12)
end

-- A skin just won or unlocked, in its own place, light and ring (OfferLooks): `title` over its name, and under it what it does and
-- `line`. `wide`: see `hall`.
function CrystalScene.skin(
	parent: Instance,
	skinId: string,
	title: string,
	line: string,
	onDone: () -> (),
	wide: boolean?
): Scene
	local skin = SkinDefinitions[skinId]
	local look = OfferLooks[skinId] or OfferLooks.EmperorGod
	local root, stage = hall(parent, "SkinMoment", wide, look.map)
	local halo = glow(stage, 1.7, look.rowLine, LAYER + 1)
	halo.Position = at(0.3, 0.5)
	local rays = picture(stage, "Rays", Icons.Pets.Sunburst, 0.3, 0.5, 1.9, LAYER + 1)
	rays.ImageColor3 = look.rowLine
	rays.ImageTransparency = 0.45
	local seal = picture(stage, "Seal", look.seal.image, 0.3, 0.5, 0.94, LAYER + 2)
	seal.ImageColor3 = look.sealLight or C.White
	seal.ImageTransparency = 0.3
	local sprite =
		IdleSprite.make("Hero", stage, at(0.3, 0.5), at(0.6, 0.96), LAYER + 3, false, 0.012, 2.1, 0, look.rim)
	IdleSprite.setHero(sprite, skin.art)
	pop(sprite.holder, 0.2, 0.6)
	local function words(name: string, text: string, color: Color3, y: number, h: number, stroke: number): TextLabel
		return Theme.text(name, text, color, at(0.55, y), at(0.44, h), stage, {
			strokeThickness = stroke,
			zIndex = LAYER + 6,
		})
	end
	local top = words("New", title, C.White, 0.16, 0.09, 2.2)
	local name = words("Name", string.upper(skin.name), C.White, 0.28, 0.17, 3)
	pop(name, 1.8, 0.45)
	local wearer = string.upper(HeroDefinitions[skin.hero].name)
	local bonus = `{wearer} IS {math.round(skin.bonus * 100)}% STRONGER IN IT`
	words("Bonus", bonus, C.GoldLight, 0.49, 0.07, 1.8)
	words("Line", line, C.OffWhite, 0.575, 0.06, 1.5)
	local flash = MoreKit.frame("Flash", at(0, 0), at(1, 1), root, LAYER + 10)
	flash.BackgroundColor3 = C.White
	flash.BackgroundTransparency = 0
	TweenService:Create(flash, TweenInfo.new(0.7), { BackgroundTransparency = 1 }):Play()
	SoundPlayer.play("summon_burst_divine", { force = true })

	local rainbows = { Rainbow.paint(top), Rainbow.paint(name) }
	local elapsed = 0
	local ok = action(stage, "Done", "GREAT!", 0.63, 0.28, "Gold")
	ok.root.Position = at(0.63, 0.7)
	-- A tap meant to skip the crystal doesn't take him away too.
	ok.root.Visible = false
	ok.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		root:Destroy()
		onDone()
	end)

	return {
		step = function(dt: number)
			elapsed += dt
			ok.root.Visible = elapsed > 1
			local flow = Rainbow.flow(elapsed * 0.28)
			for _, gradient in rainbows do
				gradient.Color = flow
			end
			rays.Rotation = elapsed * 18 % 360
			seal.Rotation = -elapsed * 10 % 360
			halo.ImageTransparency = 0.35 + 0.15 * math.sin(elapsed * 2.4)
			IdleSprite.tick(sprite, elapsed, if elapsed < 1.1 then SpriteSheets.heroes[skin.art].ultimate else nil)
		end,
		close = function()
			root:Destroy()
		end,
	}
end

local function card(parent: Instance, pull: Pull, x: number, y: number, w: number, h: number)
	local crystal = DoomTokens.CRYSTALS[pull.index]
	local rarity = CrystalScene.rarity(crystal)
	local tile = Chrome.rarityTile(parent, "Prize", x + w / 2, y + h / 2, w, h, LAYER + 5, rarity, false)
	tile.root.AnchorPoint = CENTER
	local art = Theme.icon("Icon", CrystalScene.icon(crystal.prize), at(0.5, 0.38), at(0.8, 0.58), tile.plate, true)
	art.AnchorPoint = CENTER
	art.ZIndex = LAYER + 9
	local label = Theme.text(
		"Name",
		crystal.name,
		(C.Rarity[rarity] or C.OffWhite):Lerp(C.White, 0.45),
		at(0.04, 0.7),
		at(0.92, 0.26),
		tile.plate,
		{ strokeThickness = 1.6, zIndex = LAYER + 10 }
	)
	label.TextWrapped = true
	pop(tile.root, 0, 0.32)
end

-- Opens `pulls` (one, or CRYSTAL_MANY). `again`: the button that opens as many once more, its text and what it
-- does, or nil for none. `skinLine`: the skin's moment's `line`. `onDone` when the player closes it.
function CrystalScene.open(
	parent: Instance,
	pulls: { Pull },
	again: { text: string, go: () -> () }?,
	skinLine: string,
	onDone: () -> ()
): Scene
	local root, stage = hall(parent, "Opening")
	local best = pulls[1].index
	local skinId: string? = nil
	for _, pull in pulls do
		-- They're listed rarest first.
		best = math.min(best, pull.index)
		skinId = skinId or DoomTokens.CRYSTALS[pull.index].prize.skin
	end
	local rarity = CrystalScene.rarity(DoomTokens.CRYSTALS[best])
	local color = C.Rarity[rarity] or GREEN

	local halo = glow(stage, 0.8, GREEN, LAYER + 1)
	local rays = picture(stage, "Rays", Icons.Pets.Sunburst, 0.5, 0.46, 0.2, LAYER + 1)
	rays.ImageColor3 = GREEN
	rays.ImageTransparency = 0.5
	local crystal = picture(stage, "Crystal", Icons.Doom.Crystal[1], 0.5, 0.47, 0.66, LAYER + 3)
	crystal.Size = at(0.66 * CRYSTAL_RATIO, 0.66)
	-- The cracked pictures lie over the whole one from the start, all but invisible so that they load, and the
	-- crystal never blinks out.
	local cracks: { ImageLabel } = {}
	for index = 1, #CRACKS do
		local label = Theme.icon(`Cracks{index}`, Icons.Doom.Crystal[index + 1], at(0, 0), at(1, 1), crystal, false)
		label.ImageTransparency = 0.99
		label.ZIndex = LAYER + 3 + index
		cracks[index] = label
	end
	local punch = Instance.new("UIScale")
	punch.Parent = crystal
	local flash = MoreKit.frame("Flash", at(0, 0), at(1, 1), root, LAYER + 11)
	flash.BackgroundColor3 = C.White
	Theme.text("Skip", "TAP TO SKIP", C.Muted, at(0.35, 0.915), at(0.3, 0.05), stage, {
		strokeThickness = 1.4,
		zIndex = LAYER + 6,
	})

	local phase, elapsed, cracked = "Build", 0, 0
	local pieces: { { image: ImageLabel, x: number, y: number, vx: number, vy: number, spin: number } } = {}
	local moment: Scene? = nil
	local closed = false

	local function close()
		closed = true
		if moment then
			moment.close()
		end
		root:Destroy()
	end

	local function cards()
		phase, elapsed = "Cards", 0
		crystal.Visible = false
		local skip = stage:FindFirstChild("Skip")
		if skip then
			skip:Destroy()
		end
		local title = if #pulls == 1 then "DOOM CRYSTAL OPENED" else `{#pulls} DOOM CRYSTALS OPENED`
		Theme.text("Title", title, C.White, at(0.15, 0.02), at(0.7, 0.075), stage, {
			strokeThickness = 2.2,
			zIndex = LAYER + 6,
		})
		local every = if #pulls == 1 then 0 else 0.07
		for index, pull in pulls do
			task.delay((index - 1) * every, function()
				if closed then
					return
				end
				if #pulls == 1 then
					card(stage, pull, 0.375, 0.14, 0.25, 0.66)
				else
					local column, row = (index - 1) % 5, (index - 1) // 5
					card(stage, pull, 0.04 + column * 0.1865, 0.12 + row * 0.355, 0.174, 0.335)
				end
				SoundPlayer.play("hatch_egg_poke", { pitch = 0.9 + index * 0.05, force = true })
			end)
		end
		task.delay(#pulls * every + 0.35, function()
			if closed then
				return
			end
			local done = action(stage, "Done", "DONE", if again then 0.2 else 0.36, 0.28, "Blue")
			done.root.Activated:Connect(function()
				SoundPlayer.play("ui_click")
				close()
				onDone()
			end)
			if again then
				local more = Theme.arcadeButton({
					name = "Again",
					text = again.text,
					position = at(0.52, 0.845),
					size = at(0.28, 0.13),
					parent = stage,
					palette = MoreKit.PALETTES.Green,
					icon = Icons.Doom.Token,
					zIndex = LAYER + 12,
				})
				more.root.Activated:Connect(function()
					SoundPlayer.play("ui_click")
					again.go()
				end)
			end
		end)
	end

	local function reveal()
		if skinId then
			phase = "Skin"
			crystal.Visible = false
			moment = CrystalScene.skin(parent, skinId, "NEW SKIN!", skinLine, function()
				moment = nil
				cards()
			end)
		else
			cards()
		end
	end

	local function burst()
		phase, elapsed = "Burst", 0
		crystal.Visible = false
		flash.BackgroundTransparency = 0.1
		TweenService:Create(flash, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
		rays.ImageColor3, halo.ImageColor3 = color, color
		SoundPlayer.playSummonBurst(rarity)
		for index = 1, 16 do
			local image = Icons.Doom.Shards[(index - 1) % #Icons.Doom.Shards + 1]
			local angle = index / 16 * math.pi * 2 + math.random() * 0.4
			local speed = 0.7 + math.random() * 0.8
			table.insert(pieces, {
				image = picture(stage, "Shard", image, 0.5, 0.45, 0.07 + math.random() * 0.06, LAYER + 4),
				x = 0.5,
				y = 0.45,
				vx = math.cos(angle) * speed * 0.6,
				vy = math.sin(angle) * speed - 0.35,
				spin = math.random(-500, 500),
			})
		end
	end

	-- A tap goes straight to what was in it.
	root.Activated:Connect(function()
		if phase == "Build" or phase == "Burst" then
			if phase == "Build" then
				burst()
			end
			reveal()
		end
	end)

	SoundPlayer.play("summon_charge_big", { force = true })

	return {
		step = function(dt: number)
			if closed then
				return
			end
			if moment then
				moment.step(dt)
				return
			end
			elapsed += dt
			rays.Rotation = (rays.Rotation + dt * 40) % 360
			for _, piece in pieces do
				piece.vy += dt * 1.9
				piece.x += piece.vx * dt
				piece.y += piece.vy * dt
				piece.image.Position = at(piece.x, piece.y)
				piece.image.Rotation += piece.spin * dt
				piece.image.Visible = piece.y < 1.15
			end
			if phase == "Build" then
				local along = math.min(1, elapsed / BUILD)
				local shake = 0.002 + 0.012 * along * along
				crystal.Position = at(0.5 + (math.random() - 0.5) * shake, 0.47 + (math.random() - 0.5) * shake)
				crystal.Rotation = math.sin(elapsed * 46) * 3.2 * along
				halo.Size = at(0.8 + along * 0.9, 0.8 + along * 0.9)
				rays.Size = at(0.2 + along * 1.2, 0.2 + along * 1.2)
				if cracked < #CRACKS and elapsed >= CRACKS[cracked + 1] then
					cracked += 1
					cracks[cracked].ImageTransparency = 0
					punch.Scale = 1.14
					TweenService:Create(punch, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
					SoundPlayer.play("hatch_crack_rumble", { pitch = 0.9 + cracked * 0.15, force = true })
					-- What's coming shows through the last cracks.
					if cracked == #CRACKS then
						halo.ImageColor3, rays.ImageColor3 = color, color
					end
				end
				if elapsed >= BUILD then
					burst()
				end
			elseif phase == "Burst" and elapsed >= FLY then
				reveal()
			end
		end,
		close = close,
	}
end

return CrystalScene
