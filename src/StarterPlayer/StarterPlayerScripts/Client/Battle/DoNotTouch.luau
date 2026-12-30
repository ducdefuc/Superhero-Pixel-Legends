--!strict
-- Storm Geode's Do Not Touch: a crystal as tall as a house pushes up in front of the team. Every hit meant for
-- a hero goes into it, puts a crack in it and a bolt into the crack ("CrystalHit"). Broken it goes off
-- ("CrystalBurst"), or he takes it back ("CrystalBack").

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SceneKeeper = require(script.Parent.SceneKeeper)
local TweenService = game:GetService("TweenService")

local DoNotTouch = { noHits = true, onScreen = true, impactLater = true }

local STOMP, UP = 0.26, 0.22
local SCALE = 0.92
local MIDDLE = 0.5
local SHOT = 0.13
-- UltimateCatalog's FINALES has it too: from the burst to its hits.
local BURST = 0.12
-- It's gone by then even if the battle never says so.
local LONGEST = 9
-- A crack for every fifth of it.
local CRACK = 20
local FEET = Vector2.new(0.5, 1)

type Crystal = {
	holder: Frame,
	ground: Frame,
	box: Frame,
	art: ImageLabel,
	feet: UDim2,
	size: UDim2,
	cracks: number,
}

local crystals: SceneKeeper.Keeper<Crystal> = SceneKeeper.new()
-- The ones that aren't up yet. They never come if the battle moves on first.
local coming: SceneKeeper.Keeper<{}> = SceneKeeper.new()

local function flicker(art: ImageLabel, time: number, to: number)
	local info = SceneClock.tweenInfo(time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	TweenService:Create(art, info, { ImageTransparency = to }):Play()
end

local function raise(layer: Frame, ground: Frame, source: number, p: { [string]: FX.Piece }, feet: UDim2)
	DoNotTouch.clear(layer, source)
	local giant = p.giant
	if giant == nil then
		return
	end
	local h = FX.holder(layer, "DoNotTouch", LONGEST)
	local g = FX.holder(ground, "DoNotTouchFloor", LONGEST)
	local size = UDim2.fromScale(giant.size.X.Scale * SCALE, giant.size.Y.Scale * SCALE)
	local box = Instance.new("Frame")
	box.Name = "Crystal"
	box.BackgroundTransparency = 1
	box.ClipsDescendants = true
	box.AnchorPoint = FEET
	box.Position = feet
	box.Size = size
	box.ZIndex = 4
	box.Parent = h
	local art = FX.image("Art", giant, 1, box)
	art.AnchorPoint = Vector2.zero
	art.Size = UDim2.fromScale(1, 1)
	art.Position = UDim2.fromScale(0, 1)
	FX.tween(art, UP, { Position = UDim2.fromScale(0, 0) }, Enum.EasingStyle.Back)
	if p.web then
		-- Flat on the floor, all round its foot.
		local crack = FX.image("Split", p.web, 1, g)
		crack.Position = feet - UDim2.fromScale(0, 0.012)
		crack.Size = UDim2.fromScale(size.X.Scale * 1.35, size.Y.Scale * 0.3)
		FX.grow(crack, 0.4, 1, UP)
		flicker(crack, 0.3, 0.5)
	end
	-- Lightning keeps running round it.
	for i, at in { Vector2.new(-0.34, -0.5), Vector2.new(0.36, -0.66), Vector2.new(-0.1, -0.86) } do
		local piece = if i == 2 then p.branch else p.fork
		if piece then
			FX.after(h, UP + 0.1 * i, function()
				local bolt = FX.image("Bolt", piece, 5, h)
				bolt.Position = feet + UDim2.fromScale(size.X.Scale * at.X, size.Y.Scale * at.Y)
				bolt.Rotation = 80 * i
				FX.grow(bolt, 0.4, 0.62, 0.1)
				flicker(bolt, 0.13 + 0.05 * i, 0.9)
			end)
		end
	end
	crystals.keep(layer, source, {
		holder = h,
		ground = g,
		box = box,
		art = art,
		feet = feet,
		size = size,
		cracks = 0,
	})
end

function DoNotTouch.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	local h = FX.holder(layer, "DoNotTouchStart", 1.8)
	local home = scene.home()
	local flyer = FX.flyer(h, scene.poses.ultimate, home)
	scene.setHidden(true, flyer)
	FX.after(h, 0.03, function()
		FX.hop(flyer, home, STOMP - 0.03, 0.1)
	end)
	FX.after(h, 0.9, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
	FX.pop(h, "Stomp", p.spark, home, STOMP, { from = 0.4, to = 1.6, time = 0.3, zIndex = 5, anchor = FEET })
	scene.heal()
	if scene.waveOver then
		return
	end
	-- Between the front hero and the first enemy, nearer the heroes. A hero can be over at the enemies just
	-- now: never past the middle.
	local left, _, floor = FX.span(scene.screenEnemies or {}, scene.hero)
	local front = 0
	for _, spot in FX.living(scene) do
		front = math.max(front, spot.feet.X.Scale + spot.width / 2)
	end
	local feet = UDim2.fromScale(math.min(front + math.max(left - front, 0) * 0.42, MIDDLE), floor + 0.015)
	-- The ground splits all the way there.
	for i = 1, 4 do
		local at = FX.lerp(home, feet, i / 5)
		FX.rise(h, "Path", p.sprout, at, STOMP + 0.03 * i, { rise = 0.07, hold = 0.16, sink = 0.16 }, 4, 0.4 + 0.1 * i)
	end
	local token = {}
	coming.keep(layer, source, token)
	FX.after(h, STOMP + 0.15, function()
		if coming.get(layer, source) == token then
			coming.take(layer, source)
			raise(layer, scene.groundLayer, source, p, feet)
		end
	end)
	FX.pop(
		h,
		"Out",
		p.shards,
		feet - UDim2.fromScale(0, 0.1),
		STOMP + 0.2,
		{ from = 0.6, to = 2, time = 0.5, zIndex = 6 }
	)
end

-- A hit goes into it: a new crack for every fifth that's gone.
local function struck(layer: Frame, context: FX.Later, crystal: Crystal?)
	local origin = context.origin
	if origin == nil or crystal == nil or crystal.holder.Parent == nil then
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "CrystalStruck", 0.8)
	local size = crystal.size
	local high = 0.3 + 0.12 * ((context.count or 0) % 3)
	local at = crystal.feet + UDim2.fromScale(size.X.Scale * 0.12, -size.Y.Scale * high)
	local function land()
		FX.pop(h, "Hit", p.flash, at, 0, { from = 0.2, to = 0.75, time = 0.26, zIndex = 8 })
		FX.pop(h, "Chips", p.shards, at, 0.02, { from = 0.3, to = 0.9, time = 0.36, zIndex = 8 })
		if crystal.box.Parent == nil then
			return
		end
		for i, x in { 0.008, -0.006, 0 } do
			FX.tweenLater(0.04 * (i - 1), crystal.box, 0.04, { Position = crystal.feet + UDim2.fromScale(x, 0) })
		end
		local wanted = math.floor((100 - (context.count or 100)) / CRACK)
		while crystal.cracks < math.min(wanted, 5) do
			crystal.cracks += 1
			local n = crystal.cracks
			if p.web then
				local crack = FX.image("Crack", p.web, 2, crystal.art)
				crack.Position = UDim2.fromScale(0.5 + 0.09 * ((n % 3) - 1), 0.88 - 0.14 * n)
				crack.Size =
					UDim2.fromScale(p.web.size.X.Scale * 0.8 / size.X.Scale, p.web.size.Y.Scale * 0.8 / size.Y.Scale)
				crack.Rotation = 75 * n
				flicker(crack, 0.2, 0.45)
			end
		end
	end
	local shot = context.shot
	local from = FX.on(origin, Vector2.new(-0.5, 0.6))
	if shot and math.abs(from.X.Scale - at.X.Scale) > 0.12 then
		FX.throw(h, "Shot", shot, from, at, SHOT, 0, land)
	else
		FX.after(h, 0.1, land)
	end
end

-- In their faces.
local function burst(layer: Frame, context: FX.Later, crystal: Crystal?)
	local p = context.pieces
	local line = context.line()
	local left, right, floor = FX.span(line, context.hero)
	local feet = if crystal then crystal.feet else UDim2.fromScale(left - 0.12, floor)
	local tall = if crystal then crystal.size.Y.Scale else 0.3
	local core = feet - UDim2.fromScale(0, tall * 0.45)
	DoNotTouch.clear(layer, context.source)
	local h = FX.holder(layer, "CrystalBurst", 1.5)
	FX.pop(h, "White", p.flash, core, 0, { from = 0.5, to = 2.2, time = 0.34, zIndex = 8 })
	FX.pop(h, "Star", p.star, core, 0.03, { from = 0.4, to = 2.1, time = 0.6, zIndex = 9 })
	FX.after(h, BURST, function()
		context.impact(UDim2.fromScale((left + right) / 2, floor - 0.1))
	end)
	for i, spot in line do
		local t = BURST - 0.06
		if p.bolt then
			FX.after(h, t, function()
				local art = FX.stretch(h, "Bolt", p.bolt, core, spot.center, 1.3, 7)
				FX.fade(art, 0.2, 0.16)
			end)
		end
		FX.throw(h, "Lance", p.lance, core, spot.center, 0.1, 0.02, function()
			FX.pop(h, "Hit", p.flash, spot.center, 0, { from = 0.3, to = 1.1, time = 0.34, zIndex = 8 })
			FX.pop(
				h,
				"Web",
				p.web,
				spot.center,
				0.05,
				{ from = 0.5, to = 1.1, time = 0.36, zIndex = 9, rotation = 50 * i }
			)
		end)
		FX.after(h, BURST, function()
			FX.carry(h, spot, 0.36, function(s)
				return UDim2.fromScale(0.03 * math.sin(s * math.pi), -0.03 * math.sin(s * math.pi)),
					12 * math.sin(s * math.pi)
			end)
		end)
	end
	for i = 1, 6 do
		local to = UDim2.fromScale(feet.X.Scale - 0.12 + 0.07 * i, floor + 0.02)
		FX.arc(h, "Piece", p.splinter, core, to, 0.12 + 0.03 * (i % 3), 0.55, 0.05, 200)
	end
end

-- Down again; `into`: the light runs back into him.
local function sink(layer: Frame, crystal: Crystal, context: FX.Later?)
	FX.tween(crystal.art, 0.3, { Position = UDim2.fromScale(0, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	for _, child in crystal.holder:GetChildren() do
		if child.Name == "Bolt" then
			child:Destroy()
		end
	end
	for _, holder in { crystal.holder, crystal.ground } do
		FX.after(holder, 0.32, function()
			holder:Destroy()
		end)
	end
	if context == nil then
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "CrystalBack", 1.2)
	for i = 0, 2 do
		if p.bolt then
			FX.after(h, 0.12 + 0.08 * i, function()
				local from = crystal.feet - UDim2.fromScale(0, 0.05 * i)
				local art = FX.beam(h, "Back", p.bolt, from, context.hero.center, 1, 6, 0.08)
				FX.fade(art, 0.14, 0.12)
			end)
		end
	end
	FX.pop(h, "Light", p.flash, context.hero.center, 0.26, { from = 0.3, to = 1.3, time = 0.45, zIndex = 6 })
	FX.pop(h, "Spark", p.spark, context.hero.feet, 0.3, { from = 0.5, to = 1.4, time = 0.4, zIndex = 6, anchor = FEET })
end

function DoNotTouch.update(layer: Frame, _ground: Frame, context: FX.Later)
	local crystal = crystals.get(layer, context.source)
	if context.stage == "CrystalHit" then
		struck(layer, context, crystal)
	elseif context.stage == "CrystalBurst" then
		burst(layer, context, crystal)
	else
		coming.take(layer, context.source)
		for _, gone in crystals.take(layer, context.source) do
			sink(layer, gone, if context.stage == "CrystalBack" and context.alive then context else nil)
		end
	end
end

function DoNotTouch.release(layer: Frame, source: number?)
	coming.take(layer, source)
	for _, crystal in crystals.take(layer, source) do
		sink(layer, crystal, nil)
	end
end

function DoNotTouch.clear(layer: Frame, source: number?)
	coming.take(layer, source)
	for _, crystal in crystals.take(layer, source) do
		crystal.holder:Destroy()
		crystal.ground:Destroy()
	end
end

return DoNotTouch
