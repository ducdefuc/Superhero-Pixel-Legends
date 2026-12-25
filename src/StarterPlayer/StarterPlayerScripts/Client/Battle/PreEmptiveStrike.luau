--!strict
-- Inferno Bombardier's Pre-Emptive Strike: a red light closes on every enemy. Whenever one raises its
-- arm, a missile is already there ("FirstShot"). At the end both racks empty themselves in swarms of
-- three (the battle's blast).

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SceneKeeper = require(script.Parent.SceneKeeper)
local TweenService = game:GetService("TweenService")

local PreEmptiveStrike = { noHits = true, onScreen = true, impactLater = true }

local FEET = Vector2.new(0.5, 1)
local GLARE = Color3.fromRGB(255, 150, 60)
local LOCK = "FirstShotLock"
local RACKS = { Vector2.new(-0.24, 0.88), Vector2.new(0.2, 0.88) }
local CLOSE = 0.3
-- UltimateCatalog has these two as well (LANDS and FINALES).
local FIRST, SWARM = 0.07, 0.26

type Watch = { locks: { ImageLabel } }

local watches: SceneKeeper.Keeper<Watch> = SceneKeeper.new()

-- The light stays on the enemy, wherever it goes.
local function lock(watch: Watch, spot: FX.Spot, piece: FX.Piece?)
	local root = spot.root
	if root == nil or root.Parent == nil or piece == nil or root:FindFirstChild(LOCK) then
		return
	end
	local art = FX.image(LOCK, piece, 4, root)
	art.Position = UDim2.fromScale(0.5, 0.42)
	art.Size = UDim2.fromScale(piece.size.X.Scale * 0.8 / spot.width, piece.size.Y.Scale * 0.8 / spot.height)
	local blink = SceneClock.tweenInfo(0.22, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	TweenService:Create(art, blink, { ImageTransparency = 0.6 }):Play()
	table.insert(watch.locks, art)
end

function PreEmptiveStrike.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	PreEmptiveStrike.release(layer, source)
	scene.holdPose(1.1)
	local h = FX.holder(layer, "PreEmptiveStrike", 1.8)
	for i, rack in RACKS do
		FX.pop(h, "Loaded", p.flame, scene.onHero(rack), 0.05 * i, {
			from = 0.3,
			to = 1.1,
			time = 0.6,
			anchor = Vector2.new(0.5, 0.8),
			zIndex = 4,
		})
	end
	FX.pop(h, "Ready", p.star, scene.hero.center, 0.05, { from = 0.2, to = 1.1, time = 0.34, zIndex = 5 })
	if scene.waveOver then
		return
	end
	local watch: Watch = { locks = {} }
	watches.keep(layer, source, watch)
	for i, spot in scene.screenEnemies or {} do
		local star = p.star
		if star == nil then
			continue
		end
		local t = 0.12 + 0.05 * i
		FX.after(h, t, function()
			local art = FX.image("Closing", star, 6, h)
			art.Position = spot.center
			art.ImageTransparency = 0.25
			FX.grow(art, 2.2, 0.3, CLOSE, Enum.EasingStyle.Quad)
			FX.tween(art, CLOSE, { Rotation = 90 })
			FX.after(h, CLOSE, function()
				art:Destroy()
				-- (It may be over already, or that enemy.)
				if watches.get(layer, source) == watch and not (spot.overhead and not spot.overhead.Visible) then
					lock(watch, spot, p.glow)
				end
			end)
		end)
	end
end

local function firstShot(layer: Frame, context: FX.Later)
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "FirstShot", 0.9)
	local rack = FX.on(context.hero, RACKS[2])
	FX.pop(h, "Launch", p.spread or p.muzzle, rack, 0, { from = 0.4, to = 1, time = 0.2, rotation = -20 })
	-- It was on its way before the arm went up.
	local at = spot.center
	local from = FX.lerp(rack, at, 0.6) - UDim2.fromScale(0, 0.06)
	local on = FX.riding(layer, spot, "FirstShotHit", 0.9)
	FX.throw(h, "Missile", p.rocket, from, at, FIRST, 0, function()
		FX.pop(on, "Boom", p.boom2 or p.boom, at, 0, { from = 0.3, to = 0.7, time = 0.42, zIndex = 6 })
		FX.pop(on, "Star", p.star, at, 0, { from = 0.4, to = 1.4, time = 0.24, zIndex = 7 })
	end)
	local watch = watches.get(layer, context.source)
	if watch and not (spot.overhead and not spot.overhead.Visible) then
		lock(watch, spot, p.glow)
	end
end

local function blast(layer: Frame, ground: Frame, context: FX.Later)
	PreEmptiveStrike.release(layer, context.source)
	local p = context.pieces
	local spots = context.spots
	if #spots == 0 then
		return
	end
	local h = FX.holder(layer, "PreEmptiveBlast", 2.2)
	local g = FX.holder(ground, "PreEmptiveFloor", 2.2)
	local middle = FX.middle(spots)
	for i = 1, 4 do
		local rack = FX.on(context.hero, RACKS[i % 2 + 1])
		local spot = spots[(i - 1) % #spots + 1]
		local delay = 0.03 * (i - 1)
		FX.pop(h, "Launch", p.flame, rack, delay, { from = 0.5, to = 1.3, time = 0.3, zIndex = 4, rotation = 80 })
		FX.throw(
			h,
			"Swarm",
			if i % 2 == 0 then p.fan or p.three else p.three or p.fan,
			rack,
			spot.center,
			SWARM - delay,
			delay,
			function() end
		)
	end
	FX.after(h, SWARM, function()
		context.impact(middle)
		local glare = FX.shade(g, GLARE)
		glare.BackgroundTransparency = 0.4
		FX.tween(glare, 0.4, { BackgroundTransparency = 1 })
	end)
	FX.pop(h, "Star", p.star, middle, SWARM, { from = 0.6, to = 3.2, time = 0.3, zIndex = 9 })
	for i, spot in spots do
		local t = SWARM + 0.03 * (i - 1)
		FX.pop(h, "Boom", if i % 2 == 0 then p.boom2 or p.boom else p.boom, spot.center, t, {
			from = 0.3,
			to = if i % 2 == 0 then 1.3 else 0.95,
			time = 0.8,
			zIndex = 6 + i % 2,
		})
		FX.pop(h, "Flame", p.flame, spot.feet + UDim2.fromScale(0.02, 0.02), t + 0.1, {
			anchor = FEET,
			from = 0.4,
			to = 1.2,
			time = 0.7,
			zIndex = 8,
		})
	end
	-- One cloud over all of it.
	FX.pop(h, "Cloud", p.boom, middle - UDim2.fromScale(0, 0.05), SWARM + 0.08, {
		from = 0.5,
		to = 1.6,
		time = 0.9,
		zIndex = 5,
	})
	for i = 1, 8 do
		local turn = math.rad(45 * i)
		local to = middle + UDim2.fromScale(math.cos(turn) * 0.2, math.sin(turn) * 0.3)
		FX.throw(h, "Ember", p.ember, middle, to, 0.45, SWARM + 0.02, function() end)
	end
end

function PreEmptiveStrike.update(layer: Frame, ground: Frame, context: FX.Later)
	if context.stage == "FirstShot" then
		firstShot(layer, context)
	else
		blast(layer, ground, context)
	end
end

-- The wave is over, or he fell: the lights go out.
function PreEmptiveStrike.release(layer: Frame, source: number?)
	for _, watch in watches.take(layer, source) do
		for _, art in watch.locks do
			art:Destroy()
		end
	end
end

PreEmptiveStrike.clear = PreEmptiveStrike.release

function PreEmptiveStrike.fallen(root: Frame)
	local art = root:FindFirstChild(LOCK)
	if art then
		art:Destroy()
	end
end

return PreEmptiveStrike
