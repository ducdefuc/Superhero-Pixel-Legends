--!strict
-- Absorbing Guy's Hit the Floor: he slaps the ground and becomes it. Cracks run out under the enemies, and only
-- his scalp looks out. Then the floor gets up, with all of them on it, and he climbs out of the hole ("Blast").

local FX = require(script.Parent.FighterScene)
local SceneKeeper = require(script.Parent.SceneKeeper)

-- (`stays`: he's still the floor when the scene ends.)
local HitTheFloor = { noHits = true, onScreen = true, impactLater = true, stays = true }

local SLAP, SINK = 0.2, 0.24
-- UltimateCatalog's FINALES has it too: from the blast to its hits.
local UP = 0.12
-- He's back by then even if the battle never says so.
local LONGEST = 5
-- How much of his height still looks out.
local SCALP = 0.17
local FEET = Vector2.new(0.5, 1)

type Floor = { holder: Frame, ground: Frame, flyer: FX.Flyer, show: () -> () }

local floors: SceneKeeper.Keeper<Floor> = SceneKeeper.new()

-- He climbs out again.
local function climb(floor: Floor)
	if floor.flyer.frame.Parent == nil then
		floor.show()
		return
	end
	FX.tween(floor.flyer.picture, 0.22, { Position = UDim2.fromScale(0, 0) }, Enum.EasingStyle.Back)
	for _, art in floor.ground:GetChildren() do
		if art:IsA("ImageLabel") then
			FX.tween(art, 0.4, { ImageTransparency = 1 })
		end
	end
	FX.after(floor.holder, 0.24, function()
		floor.flyer.frame:Destroy()
		floor.holder:Destroy()
		floor.show()
	end)
	FX.after(floor.ground, 0.4, function()
		floor.ground:Destroy()
	end)
end

function HitTheFloor.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	HitTheFloor.clear(layer, source)
	scene.heal()
	local home = scene.home()
	local h = FX.holder(layer, "HitTheFloor", LONGEST + 1)
	local g = FX.holder(scene.groundLayer, "HitTheFloorCracks", LONGEST + 1)
	local flyer = FX.flyer(h, scene.poses.ultimate, home)
	flyer.frame.ClipsDescendants = true
	local floor: Floor = {
		holder = h,
		ground = g,
		flyer = flyer,
		show = function()
			scene.setHidden(false)
		end,
	}
	scene.setHidden(true, flyer)
	floors.keep(layer, source, floor)
	FX.after(h, LONGEST, function()
		if floors.get(layer, source) == floor then
			HitTheFloor.release(layer, source)
		end
	end)

	-- One slap, and down he goes.
	FX.pop(h, "Slap", p.star, scene.onHero(Vector2.new(0.35, 0.04)), SLAP - 0.03, {
		from = 0.3,
		to = 1.1,
		time = 0.26,
		zIndex = 6,
	})
	FX.pop(g, "Ring", p.ring, home, SLAP, { from = 0.2, to = 1.05, time = 0.5 })
	FX.after(h, SLAP, function()
		FX.showPose(flyer, scene.poses.idle)
		flyer.frame.Size = scene.poses.idle.size
		local down = 1 - SCALP * scene.hero.height / scene.poses.idle.size.Y.Scale
		FX.tween(
			flyer.picture,
			SINK,
			{ Position = UDim2.fromScale(0, down) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
	end)
	FX.pop(h, "Bits", p.bits, home, SLAP + 0.1, { from = 0.5, to = 1.5, time = 0.45, zIndex = 6, anchor = FEET })

	-- The cracks run out under them.
	local function crack(at: UDim2, t: number, scale: number)
		if p.crack then
			FX.after(g, t, function()
				local art = FX.image("Crack", p.crack, 2, g)
				art.Position = at
				art.Size = UDim2.fromScale(p.crack.size.X.Scale * scale, p.crack.size.Y.Scale * scale * 0.6)
				FX.grow(art, 0.15, 1, 0.16)
			end)
		end
	end
	crack(home, SLAP + 0.04, 0.9)
	local spots = scene.screenEnemies or {}
	local left, right, line = FX.span(spots, scene.hero)
	local reach = math.max(right - home.X.Scale, 0.1)
	for i = 1, 3 do
		local share = i / 4
		crack(FX.lerp(home, UDim2.fromScale(left, line), share), SLAP + 0.06 + 0.1 * share, 0.55)
	end
	for _, spot in spots do
		crack(spot.feet, SLAP + 0.16 + 0.2 * (spot.feet.X.Scale - home.X.Scale) / reach, 0.8)
	end
end

function HitTheFloor.update(layer: Frame, ground: Frame, context: FX.Later)
	local p = context.pieces
	local h = FX.holder(layer, "FloorUp", 1.6)
	local g = FX.holder(ground, "FloorUpRing", 1.6)
	local mine = floors.take(layer, context.source)
	if #mine == 0 then
		context.strike()
	end
	for _, floor in mine do
		FX.after(h, UP + 0.16, function()
			climb(floor)
		end)
		FX.pop(
			h,
			"Out",
			p.rocks,
			context.home(),
			UP + 0.18,
			{ from = 0.4, to = 0.9, time = 0.4, zIndex = 6, anchor = FEET }
		)
	end
	if #context.spots == 0 then
		return
	end
	local left, right, line = FX.span(context.spots, context.hero)
	local middle = UDim2.fromScale((left + right) / 2, line)
	FX.pop(g, "Ring", p.ring, middle, UP, { from = 0.4, to = 2, time = 0.55 })
	FX.after(h, UP, function()
		context.impact(middle - UDim2.fromScale(0, 0.1))
	end)
	for i, spot in context.spots do
		local t = UP - 0.06 + 0.02 * (i - 1)
		FX.rise(h, "Up", if i % 2 == 1 then p.spikes else p.rocks, spot.feet + UDim2.fromScale(0, 0.015), t, {
			rise = 0.09,
			hold = 0.4,
			sink = 0.24,
		}, 6, if i % 2 == 1 then 0.75 else 0.95)
		FX.pop(h, "Star", p.star, spot.center, UP + 0.02 * i, { from = 0.4, to = 1.1, time = 0.28, zIndex = 8 })
		for k = 1, 2 do
			local side = if k == 1 then -1 else 1
			local to = spot.feet + UDim2.fromScale(0.05 * side, 0.01)
			FX.arc(h, "Rock", p.bits, spot.feet, to, 0.16 + 0.03 * k, 0.55, t + 0.03, 160 * side)
		end
		-- Everybody on it goes up.
		FX.after(h, UP, function()
			FX.carry(h, spot, 0.5, function(s)
				return UDim2.fromScale(0, -0.12 * math.sin(s * math.pi)), 20 * math.sin(s * math.pi)
			end)
		end)
	end
	-- And the ball comes down after them.
	FX.after(h, UP + 0.14, function()
		if p.drop then
			local art = FX.image("Ball", p.drop, 8, h)
			art.AnchorPoint = FEET
			art.Position = middle - UDim2.fromScale(0, 0.6)
			FX.tween(art, 0.14, { Position = middle }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FX.after(h, 0.14, function()
				art:Destroy()
			end)
		end
	end)
	FX.pop(h, "Slam", p.slam, middle + UDim2.fromScale(0, 0.02), UP + 0.28, {
		from = 0.4,
		to = 0.95,
		time = 0.6,
		zIndex = 9,
		anchor = FEET,
	})
end

-- The wave is over, or he fell: he's himself again.
function HitTheFloor.release(layer: Frame, source: number?)
	for _, floor in floors.take(layer, source) do
		climb(floor)
	end
end

function HitTheFloor.clear(layer: Frame, source: number?)
	for _, floor in floors.take(layer, source) do
		floor.holder:Destroy()
		floor.ground:Destroy()
		floor.show()
	end
end

return HitTheFloor
