--!strict
-- Dragonfire Fists: Twin Dragon Dance (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, 2026-12-24).
-- The fists roar over the wearer and two molten dragons fly out of them. The first sweeps low through the
-- enemy line (the first hits). The second climbs off the top of the screen, dives in from the far side and
-- comes back through the line to the fists (the second hits). Then the ground they crossed goes up: a
-- column of fire under every enemy (GRRROOOAR!, the Burn). Pieces: the fists' own picture; the dragon, the
-- fire burst and the column, drawn for this (Ability_Scenes/twin_dragon_dance.png, on Aldich Kian's sheet).
--
-- A dragon is one long picture cut into STRIPS upright strips, each a little higher or lower than the one
-- before, so its body swims behind its head.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene
type Contact = GearScene.Contact

-- The first dragon's flight, the second's climb and its way back, and when the columns rise.
local FIRST_AT = 0.12
local FIRST_TIME = 0.8
local CLIMB_TIME = 0.42
local BACK_AT = 0.62
local BACK_TIME = 0.66
local COLUMNS_AT = 1.16
local COLUMN_TIME = 0.6
-- Effect numbers.
local FIRST = 1
local SECOND = 2
local BURN = 3
-- Over the wearer's hands, in its widths across and heights up.
local HANDS = Vector2.new(0.35, 0.55)
local FISTS_HEIGHT = 0.62
-- The heights up the enemies the dragons fly at.
local CHEST = 0.5
-- The dragon's picture: its size on the sheet, and how far from its middle its head is (shares of its
-- length). Its last HEAD_SHARE is the head and doesn't swim.
local SHEET = Vector2.new(1006, 201)
local HEAD = 0.27
local HEAD_SHARE = 0.32
local STRIPS = 30
-- The swim: how far the tail swings (shares of the dragon's height), waves along the body, and turns a second.
local SWING = 0.34
local WAVES = 1.4
local TURNS = 2.6
-- How long a dragon takes to grow out of the fists, or to go back into them.
local GROW_TIME = 0.16
local EMBER_EVERY = 0.05
-- The canvas is this many times as wide as it's tall.
local ASPECT = 16 / 9

local TwinDragonDance = {
	borrow = {
		dragon = { enemy = "AldichKian", piece = "dragon" },
		burst = { enemy = "AldichKian", piece = "dragonBurst" },
		ember = { enemy = "AldichKian", piece = "dragonBurst", scale = 0.3 },
		column = { enemy = "AldichKian", piece = "dragonPillar" },
	},
	word = "GRRROOOAR!",
	color = Color3.fromRGB(255, 138, 40),
}

-- A point `share` of the way along the curve from `a` to `c` that bends toward `b`.
local function curve(a: UDim2, b: UDim2, c: UDim2, share: number): UDim2
	return FighterScene.lerp(FighterScene.lerp(a, b, share), FighterScene.lerp(b, c, share), share)
end

-- Flies a dragon for `duration` with its head where `path` says (0 at the start, 1 at the end), turned
-- the way it goes. `left`: it flies to the left, mirrored. `out` and `home`: it grows out of the fists at
-- the start, or shrinks back into them at the end.
local function fly(
	holder: Frame,
	pieces: { [string]: FighterScene.Piece },
	duration: number,
	path: (share: number) -> UDim2,
	options: { left: boolean?, out: boolean?, home: boolean? }
)
	local dragon = pieces.dragon
	if dragon == nil then
		return
	end
	local side = if options.left then -1 else 1
	local body = Instance.new("Frame")
	body.Name = "Dragon"
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.BackgroundTransparency = 1
	body.ZIndex = 7
	body.Parent = holder
	local strips: { ImageLabel } = {}
	local wide = SHEET.X / STRIPS
	for index = 1, STRIPS do
		-- Counted from the tail. Each is a pixel wider than its place, so no gap shows between two.
		local strip = FighterScene.image("Strip", dragon, 7, body)
		local from = (index - 1) * wide
		local width = math.min(wide + 1, SHEET.X - from)
		strip.ImageRectOffset = Vector2.new(if options.left then from + width else from, 0)
		strip.ImageRectSize = Vector2.new(width * side, SHEET.Y)
		strip.Size = UDim2.fromScale(width / SHEET.X, 1)
		strips[index] = strip
	end
	local previous = path(0)
	local ahead = path(0.02)
	local turn = FighterScene.angle(holder, previous, ahead)
	local nextEmber = 0
	PetScene.every(body, duration, function(t: number)
		local share = t / duration
		local head = path(share)
		if FighterScene.length(holder, previous, head) > 0.0004 then
			turn = FighterScene.angle(holder, previous, head)
		end
		local size = 1
		if options.out then
			size = math.min(size, 0.15 + 0.85 * t / GROW_TIME)
		end
		if options.home then
			size = math.min(size, 0.15 + 0.85 * (duration - t) / GROW_TIME)
		end
		body.Size = UDim2.fromScale(dragon.size.X.Scale * size, dragon.size.Y.Scale * size)
		-- A label turns about its middle, so the middle is put where the head comes out on the path.
		local reach = dragon.size.X.Scale * size * HEAD * ASPECT
		local radians = math.rad(turn)
		body.Rotation = if options.left then turn - 180 else turn
		body.Position = head - UDim2.fromScale(math.cos(radians) * reach / ASPECT, math.sin(radians) * reach)
		for index, strip in strips do
			local along = (index - 0.5) / STRIPS
			-- The swing dies out toward the neck.
			local loose = math.clamp(1 - along / (1 - HEAD_SHARE), 0, 1)
			local swing = SWING * loose * math.sin((along * WAVES - t * TURNS) * 2 * math.pi)
			strip.Position = UDim2.fromScale(if options.left then 1 - along else along, 0.5 + swing)
		end
		if t >= nextEmber and share < 0.92 then
			nextEmber = t + EMBER_EVERY
			FighterScene.pop(holder, "Ember", pieces.ember, body.Position, 0, {
				from = 0.9,
				to = 0.35,
				time = 0.3,
				rotation = t * 900,
				zIndex = 5,
			})
		end
		previous = head
	end)
	task.delay(duration, body.Destroy, body)
end

-- When a head on `path` (`duration` long, from `start`) passes each contact, going right or left.
local function passes(
	contacts: { Contact },
	path: (share: number) -> UDim2,
	start: number,
	duration: number,
	left: boolean
): { number }
	local times = {}
	for index, contact in contacts do
		local x = contact.spot.feet.X.Scale
		local found = 1
		for step = 0, 40 do
			local at = path(step / 40).X.Scale
			if (left and at <= x) or (not left and at >= x) then
				found = step / 40
				break
			end
		end
		times[index] = start + duration * found
	end
	return times
end

function TwinDragonDance.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "TwinDragonDance", 2.4)
	local ground = FighterScene.holder(scene.groundLayer, "TwinDragonDanceGround", 2.4)
	local first, second = GearScene.contacts(scene, FIRST), GearScene.contacts(scene, SECOND)
	local burning = GearScene.contacts(scene, BURN)
	local function hands(): UDim2
		return FighterScene.on(scene.hero, HANDS)
	end
	-- Where the line is: the middle of the enemies, at the height the dragons fly.
	local reached = if #first > 0 then first else second
	local line = GearScene.middleOf(scene, reached)

	-- The fists, and the roar.
	scene.attackPose(0.5)
	GearScene.popIcon(holder, scene, hands, FISTS_HEIGHT, 0, 0.7, { from = 0.4, zIndex = 6 })
	PetScene.popOn(holder, "Roar", pieces.burst, hands, FIRST_AT - 0.04, { from = 0.3, to = 1, time = 0.3, zIndex = 5 })
	local dusk = FighterScene.shade(ground, Color3.fromRGB(70, 16, 0))
	FighterScene.tween(dusk, 0.2, { BackgroundTransparency = 0.6 })
	FighterScene.tweenLater(COLUMNS_AT + 0.25, dusk, 0.35, { BackgroundTransparency = 1 })

	-- The first dragon: low through the line, and out past the edge of the screen.
	local start = hands()
	local beyond = GearScene.pastLine(scene, reached, CHEST, 0.75)
	local function sweep(share: number): UDim2
		return curve(start, UDim2.fromScale((start.X.Scale + line.X.Scale) / 2, line.Y.Scale + 0.05), beyond, share)
	end
	FighterScene.after(holder, FIRST_AT, function()
		fly(holder, pieces, FIRST_TIME, sweep, { out = true })
	end)
	-- The second: up and away over the top...
	local over = UDim2.fromScale(start.X.Scale + 0.42, -0.5)
	local function climb(share: number): UDim2
		return curve(start, UDim2.fromScale(start.X.Scale + 0.16, start.Y.Scale - 0.12), over, share)
	end
	FighterScene.after(holder, FIRST_AT, function()
		fly(holder, pieces, CLIMB_TIME, climb, { out = true })
	end)
	-- ...then down from the far side, back through the line and into the fists.
	local far = UDim2.fromScale(1.3, -0.35)
	local bend = UDim2.fromScale(math.max(line.X.Scale + 0.12, 0.8), line.Y.Scale + 0.2)
	local function dive(share: number): UDim2
		return curve(far, bend, hands(), PetScene.smooth(share) * 0.35 + share * 0.65)
	end
	FighterScene.after(holder, BACK_AT, function()
		fly(holder, pieces, BACK_TIME, dive, { left = true, home = true })
	end)
	-- Each pass hits as the head goes by.
	local function strike(contacts: { Contact }, times: { number }, turned: number)
		for index, contact in contacts do
			local spot = contact.spot
			PetScene.popOn(holder, "Bite", pieces.burst, function()
				return FighterScene.on(spot, Vector2.new(0, CHEST))
			end, times[index], { from = 0.3, to = 0.95, time = 0.3, rotation = turned + index * 40, zIndex = 8 })
			task.delay(times[index], contact.land)
		end
	end
	strike(first, passes(first, sweep, FIRST_AT, FIRST_TIME, false), 0)
	strike(second, passes(second, dive, BACK_AT, BACK_TIME, true), 20)

	-- The columns, from the first enemy to the last.
	FighterScene.after(holder, COLUMNS_AT, function()
		scene.word(GearScene.middleOf(scene, burning) - UDim2.fromScale(0, 0.3))
	end)
	local column = pieces.column
	for index, at in PetScene.byDistance(burning, start, COLUMNS_AT, COLUMNS_AT + 0.12) do
		local contact = burning[index]
		local spot = contact.spot
		task.delay(at, contact.land)
		if column == nil then
			continue
		end
		FighterScene.after(holder, at, function()
			local label = FighterScene.image("Column", column, 9, holder)
			label.AnchorPoint = Vector2.new(0.5, 1)
			-- Wide enough to stand around the enemy, whatever its size.
			local size = math.max(spot.width * 1.25 / column.size.X.Scale, 0.75)
			PetScene.every(label, COLUMN_TIME, function(t: number)
				-- Up fast and a little too high, then it burns out from the top.
				local up = math.min(t / 0.12, 1)
				local tall = up * (1 + 0.14 * math.max(0, 1 - t / 0.24))
				local left = math.clamp((COLUMN_TIME - t) / (COLUMN_TIME * 0.4), 0, 1)
				label.Position = spot.feet + UDim2.fromScale(0, 0.015)
				label.Size = UDim2.fromScale(
					column.size.X.Scale * size * (0.7 + 0.3 * up),
					column.size.Y.Scale * size * tall * (0.6 + 0.4 * left)
				)
				label.ImageTransparency = 1 - left
			end)
			task.delay(COLUMN_TIME, label.Destroy, label)
		end)
	end
end

return TwinDragonDance
