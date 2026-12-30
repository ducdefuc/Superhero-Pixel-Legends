--!strict
-- Bokpai's passive: each hit he takes breaks a splinter off him. It flies at an enemy and stays in the ground
-- ("Splinter"). His ultimate lets them all grow ("Garden"), and ascended lightning runs through them
-- ("Conductor").

local CrystalGarden = require(script.Parent.CrystalGarden)
local FX = require(script.Parent.FighterScene)
local SceneKeeper = require(script.Parent.SceneKeeper)

local RoughEdges = {}

-- UltimateCatalog's LANDS has them too.
local FLIGHT, JUMP = 0.16, 0.14
local FEET = Vector2.new(0.5, 1)
-- How long they lie there at most.
local LONGEST = 600

type Splinters = { holder: Frame, stubs: { ImageLabel } }

local kept: SceneKeeper.Keeper<Splinters> = SceneKeeper.new()

local function fly(layer: Frame, ground: Frame, context: FX.Later)
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "Splinter", 0.8)
	FX.throw(h, "Splinter", p.splinter, context.hero.center, spot.center, FLIGHT, 0, function()
		FX.pop(h, "Chip", p.shards, spot.center, 0, { from = 0.25, to = 0.6, time = 0.28, zIndex = 6 })
	end)
	local count, stub = context.count or 0, p.stub or p.sprout
	if stub == nil then
		return
	end
	local mine = kept.get(layer, context.source)
	if mine == nil or mine.holder.Parent == nil then
		mine = { holder = FX.holder(ground, "Splinters", LONGEST), stubs = {} }
		kept.keep(layer, context.source, mine)
	end
	-- (Six at most: the ones after that only cut.)
	while #mine.stubs < count do
		local n = #mine.stubs + 1
		local art = FX.image("Stub", stub, 2, mine.holder)
		art.AnchorPoint = FEET
		art.Position = spot.feet + UDim2.fromScale(((n * 0.37) % 1 - 0.5) * 0.1, 0.004 + 0.012 * (n % 3))
		local size = if p.stub then 0.6 else 0.42
		art.Size = UDim2.fromScale(stub.size.X.Scale * size, 0)
		FX.tweenLater(FLIGHT, art, 0.12, {
			Size = UDim2.fromScale(stub.size.X.Scale * size, stub.size.Y.Scale * size),
		}, Enum.EasingStyle.Back)
		table.insert(mine.stubs, art)
	end
end

local function grow(layer: Frame, context: FX.Later)
	local p = context.pieces
	local h = FX.holder(layer, "SplintersUp", 2.4)
	for _, mine in kept.take(layer, context.source) do
		for i, stub in mine.stubs do
			local t = CrystalGarden.SLAM + 0.05 * i
			FX.rise(
				h,
				"Grown",
				if i % 2 == 0 then p.twin else p.spike,
				stub.Position,
				t,
				{ rise = 0.09, hold = 0.65, sink = 0.2 },
				5,
				0.65 + 0.04 * i
			)
			FX.pop(h, "Tip", p.flash, stub.Position - UDim2.fromScale(0, 0.1), t + 0.05, {
				from = 0.2,
				to = 0.6,
				time = 0.24,
				zIndex = 8,
			})
		end
		FX.after(h, CrystalGarden.SLAM + 0.3, function()
			mine.holder:Destroy()
		end)
	end
end

-- From one splinter to the next, and out of the last one into the enemy.
local function conduct(layer: Frame, context: FX.Later)
	local spot = context.spots[1]
	local mine = kept.get(layer, context.source)
	if spot == nil then
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "Conductor", 0.8)
	local tip = UDim2.fromScale(0, 0.02)
	local from = context.hero.center
	local points = {}
	for _, stub in if mine then mine.stubs else {} do
		table.insert(points, stub.Position - tip)
	end
	table.insert(points, spot.center)
	for i, point in points do
		if p.bolt then
			local start = from
			FX.after(h, (JUMP - 0.04) * (i - 1) / #points, function()
				local art = FX.stretch(h, "Bolt", p.bolt, start, point, 0.8, 7)
				FX.fade(art, 0.16, 0.12)
			end)
		end
		from = point
	end
	FX.pop(h, "Web", p.web, spot.center, JUMP - 0.02, { from = 0.4, to = 1.1, time = 0.26, zIndex = 8 })
	FX.pop(h, "Flash", p.flash, spot.center, JUMP, { from = 0.2, to = 0.8, time = 0.3, zIndex = 7 })
end

function RoughEdges.update(layer: Frame, ground: Frame, context: FX.Later)
	if context.stage == "Splinter" then
		fly(layer, ground, context)
	elseif context.stage == "Garden" then
		grow(layer, context)
	else
		conduct(layer, context)
	end
end

-- He fell, or the fight is over. (They wait for the next wave with him.)
function RoughEdges.release(layer: Frame, source: number?)
	for _, mine in kept.take(layer, source) do
		for _, stub in mine.stubs do
			FX.tween(stub, 0.3, { Size = UDim2.fromScale(stub.Size.X.Scale, 0) })
		end
		FX.after(mine.holder, 0.3, function()
			mine.holder:Destroy()
		end)
	end
end

function RoughEdges.clear(layer: Frame)
	for _, mine in kept.take(layer) do
		mine.holder:Destroy()
	end
end

return RoughEdges
