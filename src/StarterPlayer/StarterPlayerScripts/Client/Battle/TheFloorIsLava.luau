--!strict
-- Magma Convict's The Floor Is Lava: he stamps, and lava cracks run out under the line. It burns for four
-- seconds: geysers go up and the enemies hop from foot to foot (the pool's ticks). Then the giant ball comes
-- down on its chain in the middle of it ("Blast").

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SceneKeeper = require(script.Parent.SceneKeeper)
local TweenService = game:GetService("TweenService")

local TheFloorIsLava = { impactLater = true }

local STAMP = 0.26
-- UltimateCatalog's FINALES has it too: how long the ball falls.
local FALL = 0.2
-- It's cold by then even if the battle never says so.
local LONGEST = 7
local FEET = Vector2.new(0.5, 1)

type Lava = { ground: Frame }

local pools: SceneKeeper.Keeper<Lava> = SceneKeeper.new()

local function glow(art: ImageLabel, time: number, to: number)
	local info = SceneClock.tweenInfo(time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	TweenService:Create(art, info, { ImageTransparency = to }):Play()
end

function TheFloorIsLava.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	TheFloorIsLava.clear(layer, source)
	local h = FX.holder(layer, "TheFloorIsLava", 2)
	local g = FX.holder(scene.groundLayer, "Lava", LONGEST)
	pools.keep(layer, source, { ground = g })
	if scene.waveOver then
		-- Nothing burns any more: it cools down before the next wave comes.
		FX.after(h, 0.9, function()
			TheFloorIsLava.release(layer, source)
		end)
	end
	local home = scene.home()
	local flyer = FX.flyer(h, scene.poses.ultimate, home)
	scene.setHidden(true, flyer)
	FX.after(h, 0.03, function()
		FX.hop(flyer, home, STAMP - 0.03, 0.1)
	end)
	FX.after(h, 0.85, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
	FX.pop(
		h,
		"Stamp",
		p.flat,
		home,
		STAMP,
		{ from = 0.3, to = 1.05, time = 0.45, zIndex = 3, anchor = Vector2.new(0.5, 0.7) }
	)
	FX.pop(
		h,
		"Bits",
		p.sprout,
		scene.onHero(Vector2.new(0.5, 0)),
		STAMP,
		{ from = 0.4, to = 1.2, time = 0.4, anchor = FEET }
	)

	local left, right, floor = FX.span(scene.targets, scene.hero)
	local low, high = left - 0.05, right + 0.07
	-- A crack from him to them, and one long one under all of them.
	local start = home.X.Scale + scene.hero.width * 0.4
	local crack = p.crack
	if crack then
		local function lay(x: number, y: number, t: number, wide: number, tall: number, keep: boolean)
			FX.after(g, t, function()
				local art = FX.image("Crack", crack, 2, g)
				art.Position = UDim2.fromScale(x, y)
				art.Size = UDim2.fromScale(wide * 0.1, crack.size.Y.Scale * tall)
				FX.tween(art, 0.12, { Size = UDim2.fromScale(wide, crack.size.Y.Scale * tall) })
				if keep then
					glow(art, 0.35 + 0.1 * tall, 0.3)
				else
					FX.fade(art, 0.5, 0.5)
				end
			end)
		end
		local path = math.max(low - start, 0.05)
		for i = 1, 2 do
			lay(
				start + path * (i - 0.5) / 2,
				home.Y.Scale + (floor - home.Y.Scale) * i / 3,
				STAMP + 0.05 * i,
				path * 0.62,
				0.7,
				false
			)
		end
		local count = math.max(math.ceil((high - low) / (crack.size.X.Scale * 0.9)), 1)
		local piece = (high - low) / count
		for i = 1, count do
			local x = low + piece * (i - 0.5)
			lay(x, floor - 0.045, STAMP + 0.12 + 0.03 * i, piece * 1.15, 0.8, true)
			lay(x + piece * 0.3, floor + 0.04, STAMP + 0.15 + 0.03 * i, piece * 1.25, 1.05, true)
		end
	end
	if p.ring then
		FX.after(g, STAMP + 0.2, function()
			local art = FX.image("Edge", p.ring, 1, g)
			art.Position = UDim2.fromScale((low + high) / 2, floor)
			art.Size = UDim2.fromScale((high - low) * 1.12, 0.21)
			FX.grow(art, 0.3, 1, 0.2, Enum.EasingStyle.Back)
			glow(art, 0.5, 0.35)
		end)
	end
	for index, spot in scene.targets do
		local t = STAMP + 0.16 + 0.1 * math.clamp((spot.feet.X.Scale - low) / math.max(high - low, 0.1), 0, 1)
		FX.after(h, t, function()
			for _, hit in FX.hitsOn(scene, index) do
				hit.land()
			end
		end)
		FX.pop(h, "Burn", p.sprout, spot.feet, t, { from = 0.4, to = 1.15, time = 0.4, zIndex = 6, anchor = FEET })
	end
end

-- A second of it: ow, ow, ow.
local function burn(layer: Frame, context: FX.Later)
	local p = context.pieces
	local h = FX.holder(layer, "LavaTick", 1.2)
	local kinds = { p.spout, p.flames, p.geyser }
	for i, spot in context.spots do
		local kind = (i + (context.count or 0) + math.floor(os.clock())) % 3 + 1
		FX.rise(h, "Geyser", kinds[kind], spot.feet + UDim2.fromScale(0, 0.012), 0.02 * i, {
			rise = 0.09,
			hold = 0.16,
			sink = 0.2,
		}, 6, if kind == 3 then 0.75 else 0.62)
		FX.carry(h, spot, 0.72, function(s)
			local hops = math.abs(math.sin(s * math.pi * 3))
			return UDim2.fromScale(0, -0.045 * hops), 10 * math.sin(s * math.pi * 3)
		end)
	end
end

local function ball(layer: Frame, ground: Frame, context: FX.Later)
	local p = context.pieces
	local line = if #context.spots > 0 then context.spots else context.line()
	if #line == 0 then
		TheFloorIsLava.release(layer, context.source)
		return
	end
	local left, right, floor = FX.span(line, context.hero)
	local middle = UDim2.fromScale((left + right) / 2, floor + 0.02)
	local h = FX.holder(layer, "LavaBall", 1.8)
	local g = FX.holder(ground, "LavaCrater", 1.8)
	context.strike()
	local piece = p.chained or p.meteor
	if piece then
		local art = FX.image("Ball", piece, 8, h)
		art.AnchorPoint = FEET
		art.Size = UDim2.fromScale(piece.size.X.Scale * 1.15, piece.size.Y.Scale * 1.15)
		art.Position = middle - UDim2.fromScale(0, 0.85)
		FX.tween(art, FALL, { Position = middle }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		FX.after(h, FALL + 0.02, function()
			art:Destroy()
		end)
	end
	FX.after(h, FALL, function()
		context.impact(middle - UDim2.fromScale(0, 0.12))
		TheFloorIsLava.release(layer, context.source)
	end)
	FX.pop(g, "Crater", p.crater, middle, FALL, { from = 0.5, to = 1.7, time = 1.1 })
	FX.pop(h, "Eruption", p.eruption, middle, FALL, { from = 0.35, to = 1.08, time = 0.8, zIndex = 9, anchor = FEET })
	for i, spot in line do
		FX.rise(h, "Up", if i % 2 == 0 then p.geyser else p.flames, spot.feet, FALL + 0.03 * i, {
			rise = 0.1,
			hold = 0.25,
			sink = 0.25,
		}, 7, 0.85)
		FX.after(h, FALL, function()
			FX.carry(h, spot, 0.45, function(s)
				return UDim2.fromScale(0, -0.09 * math.sin(s * math.pi)), 18 * math.sin(s * math.pi)
			end)
		end)
	end
	for i = -3, 3 do
		if i ~= 0 then
			local to = middle + UDim2.fromScale(0.07 * i, 0.01)
			FX.arc(
				h,
				"Rock",
				p.rock,
				middle - UDim2.fromScale(0, 0.1),
				to,
				0.2 + 0.03 * math.abs(i),
				0.65,
				FALL,
				240 * i / 3
			)
		end
	end
end

function TheFloorIsLava.update(layer: Frame, ground: Frame, context: FX.Later)
	if context.stage == "Tick" then
		burn(layer, context)
	else
		ball(layer, ground, context)
	end
end

function TheFloorIsLava.release(layer: Frame, source: number?)
	for _, pool in pools.take(layer, source) do
		for _, art in pool.ground:GetChildren() do
			if art:IsA("ImageLabel") then
				-- (Its glow holds the picture's own fade.)
				FX.tween(art, 0.35, { Size = UDim2.fromScale(art.Size.X.Scale, 0) })
			end
		end
		FX.after(pool.ground, 0.35, function()
			pool.ground:Destroy()
		end)
	end
end

function TheFloorIsLava.clear(layer: Frame, source: number?)
	for _, pool in pools.take(layer, source) do
		pool.ground:Destroy()
	end
end

return TheFloorIsLava
