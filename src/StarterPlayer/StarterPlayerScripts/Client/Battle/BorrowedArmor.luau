--!strict
-- Plasma Warlord's Borrowed Armor: his rocket fist flies out, clamps on to the biggest enemy and drags
-- it back in front of him ("Grab"). It takes every hit meant for him ("ArmorHit") while the plasma cells
-- light up one by one. Then the arm fires, point blank ("PointBlank").

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SceneKeeper = require(script.Parent.SceneKeeper)

local BorrowedArmor = { noHits = true, impactLater = true }

local REACH = 0.17
-- His fist, and the plasma arm, in his widths across and heights up.
local FIST, ARM = Vector2.new(0.4, 0.66), Vector2.new(0.12, 0.6)
-- When each cell lights up.
local CELLS = { 0.75, 1.2, 1.62 }
-- He lets go by then even if the battle never says so.
local LONGEST = 3.2

type Grip = { holder: Frame, arts: { ImageLabel }, let: () -> () }

local grips: SceneKeeper.Keeper<Grip> = SceneKeeper.new()

local function open(grip: Grip)
	for _, art in grip.arts do
		art:Destroy()
	end
	grip.holder:Destroy()
	grip.let()
end

-- A piece on the enemy's own picture, so it goes where that goes.
local function attach(
	spot: FX.Spot,
	name: string,
	piece: FX.Piece?,
	at: UDim2,
	size: number,
	zIndex: number
): ImageLabel?
	local root = spot.body or spot.root
	if root == nil or piece == nil then
		return nil
	end
	local art = FX.image(name, piece, zIndex, root)
	art.Position = if spot.flipped then UDim2.fromScale(1 - at.X.Scale, at.Y.Scale) else at
	art.Size = UDim2.fromScale(piece.size.X.Scale * size / spot.width, piece.size.Y.Scale * size / spot.height)
	return art
end

-- The battle's "Grab" comes with the cast and says which enemy, so it all starts there.
function BorrowedArmor.play(scene: FX.Scene)
	scene.holdPose(2.1)
end

local function grab(layer: Frame, context: FX.Later)
	BorrowedArmor.release(layer, context.source)
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "BorrowedArmor", LONGEST)
	local held = false
	local grip: Grip = {
		holder = h,
		arts = {},
		let = function()
			if held then
				held = false
				context.hold(false)
			end
		end,
	}
	grips.keep(layer, context.source, grip)
	local fist = FX.on(context.hero, FIST)
	FX.pop(h, "Launch", p.dust, fist, 0, { from = 0.4, to = 1, time = 0.3 })
	FX.throw(h, "Fist", p.rocket, fist, spot.center, REACH, 0, function()
		if grips.get(layer, context.source) ~= grip then
			return
		end
		FX.pop(h, "Clang", p.star, spot.center, 0, { from = 0.3, to = 1.1, time = 0.3, zIndex = 6 })
		-- The clamp shuts on it. A boss is too heavy to lift.
		local clamp = attach(spot, "Clamp", p.clamp, UDim2.fromScale(0.5, 0.56), 1.5, 4)
		if clamp then
			FX.grow(clamp, 1.7, 1, 0.12, Enum.EasingStyle.Back)
			table.insert(grip.arts, clamp)
		end
		local hand = attach(spot, "Hand", p.fist, UDim2.fromScale(0.02, 0.56), 0.75, 5)
		if hand then
			table.insert(grip.arts, hand)
		end
		if (context.count or 0) > 0 then
			held = true
			context.hold(true)
		end
	end)
	for i, t in CELLS do
		local at = FX.on(context.hero, ARM)
		FX.pop(h, "Cell", p.cells, at, t, { from = 0.2, to = 0.55 + 0.25 * i, time = 0.45, zIndex = 6 })
		FX.pop(h, "Charge", p.bits, at, t + 0.03, { from = 1.6, to = 0.5, time = 0.36, zIndex = 6, rotation = 40 * i })
	end
	SceneClock.delay(LONGEST - 0.1, function()
		if grips.get(layer, context.source) == grip then
			BorrowedArmor.release(layer, context.source)
		end
	end)
end

local function fire(layer: Frame, ground: Frame, context: FX.Later)
	local spot = context.spots[1]
	local grip = grips.take(layer, context.source)[1]
	if spot == nil then
		if grip then
			open(grip)
		end
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "PointBlank", 1.4)
	local g = FX.holder(ground, "PointBlankGlow", 1.4)
	local arm = FX.on(context.hero, ARM)
	local center = spot.center
	-- Through the one he holds and on down the line, off the screen.
	local far = UDim2.fromScale(1.06, FX.lerp(arm, center, 0.5).Y.Scale)
	FX.pop(h, "Muzzle", p.hit, arm, 0, { from = 0.5, to = 1.5, time = 0.3, zIndex = 8 })
	local beam = p.beam or p.plasma
	if beam then
		for i, thick in { 1.7, 1 } do
			local art = FX.stretch(if i == 1 then g else h, "Beam", beam, arm, far, thick, 7)
			art.ImageTransparency = if i == 1 then 0.45 else 0
			FX.tween(
				art,
				0.08,
				{ Size = art.Size + UDim2.fromScale(0, art.Size.Y.Scale * 0.35) },
				Enum.EasingStyle.Back
			)
			FX.fade(art, 0.24, 0.2)
			FX.tweenLater(0.2, art, 0.24, { Size = UDim2.fromScale(art.Size.X.Scale, 0) })
		end
	end
	FX.pop(h, "Hit", p.hit, center, 0.03, { from = 0.3, to = 1.7, time = 0.45, zIndex = 9 })
	FX.pop(h, "Bits", p.bits, center, 0.1, { from = 0.6, to = 2.4, time = 0.5, zIndex = 9 })
	for i = 1, 3 do
		local at = FX.lerp(center, far, 0.25 * i)
		FX.pop(
			h,
			"Spray",
			p.bits,
			at,
			0.06 + 0.04 * i,
			{ from = 0.4, to = 1.4, time = 0.4, zIndex = 8, rotation = 50 * i }
		)
	end
	context.impact(center)
	-- Blown out of his grip, back into the line.
	FX.after(h, 0.07, function()
		if grip then
			open(grip)
		end
	end)
end

function BorrowedArmor.update(layer: Frame, ground: Frame, context: FX.Later)
	if context.stage == "Grab" then
		grab(layer, context)
	elseif context.stage == "ArmorHit" then
		local spot = context.spots[1]
		if spot then
			local h = FX.holder(layer, "ArmorHit", 0.6)
			FX.pop(h, "Dent", context.pieces.star, spot.center, 0.1, { from = 0.3, to = 0.8, time = 0.26, zIndex = 6 })
			FX.pop(h, "Dust", context.pieces.dust, spot.center, 0.13, { from = 0.4, to = 0.8, time = 0.3 })
		end
	else
		fire(layer, ground, context)
	end
end

-- The wave is over, or he fell: he lets go.
function BorrowedArmor.release(layer: Frame, source: number?)
	for _, grip in grips.take(layer, source) do
		open(grip)
	end
end

BorrowedArmor.clear = BorrowedArmor.release

return BorrowedArmor
