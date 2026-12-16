--!strict
-- Galaxus. The current runs from Earth to the palms, then reverses direction.
-- Land the entire returning wave inside the 1.5 s gap before another cut-in.
local FX = require(script.Parent.Parent.FighterScene)
local Kit = require(script.Parent.BossKit)
local ASPECT = require(script.Parent.Parent.BattleLayout).ASPECT
local Config = require(game:GetService("ReplicatedStorage").Features.WorldBoss.WorldBossConfig)
local Sound = require(script.Parent.Parent.Parent.Audio.SoundPlayer)
local SceneClock = require(script.Parent.Parent.SceneClock)

local PlanetEater = {}
local xy = UDim2.fromScale
local colors = { Color3.fromRGB(126, 81, 255), Color3.fromRGB(249, 100, 255), Color3.fromRGB(255, 235, 255) }
local LIFE = 2.26
local DRAIN = 0.32
local BREAK = 0.92
local THROW = 1.07
local TRAVEL = 0.34

-- Without another cut-in the 40-second transformation can begin during the
-- siphon. Keep the palms in place until the return wave has crossed the team.
function PlanetEater.afterCast(layer: Frame, show: () -> ())
	local cast = layer:FindFirstChild("PlanetEater")
	local release = if cast then cast:GetAttribute("ReleaseAt") else nil
	if cast and typeof(release) == "number" and release > os.clock() then
		FX.after(cast, (release - os.clock()) * SceneClock.rate(), show)
	else
		show()
	end
end

-- The two crescents close on the target just as the third bolt lands.
function PlanetEater.bite(layer: Frame, p: { [string]: FX.Piece }, at: UDim2, delay: number)
	local front = FX.holder(layer, "Hunger", delay + 0.38)
	for i, part in { p.crescent, p.crescentSmall } do
		local side = if i == 1 then -1 else 1
		local jaw = FX.image("Crescent", Kit.sized(part, 0.135), 3, front)
		jaw.Position = at + xy(side * 0.058, 0)
		jaw.Rotation = if side < 0 then 180 else 0
		FX.tween(jaw, delay, { Position = at + xy(side * 0.009, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		FX.fade(jaw, 0.16, delay)
	end
	FX.after(front, delay, function()
		Kit.burst(front, at, 0.105, colors, 8)
	end)
end

function PlanetEater.splash(layer: Frame, p: { [string]: FX.Piece }, feet: UDim2)
	local ground = FX.holder(layer, "TitanSplash", 0.48)
	FX.pop(ground, "GroundRing", Kit.sized(p.groundRing, 0.085), feet, 0, { from = 0.16, time = 0.42 })
end

function PlanetEater.titan(layer: Frame, p: { [string]: FX.Piece }, feet: UDim2)
	local sky = FX.holder(layer, "TitanForm", 1.94)
	Kit.wash(sky, Color3.fromRGB(29, 7, 60), 0.52, 1.15)
	for i, part in { p.pillarSmall, p.pillarMid, p.pillarLarge } do
		local x = ({ -0.085, 0.08, 0 })[i]
		FX.rise(
			sky,
			"Pillar" .. i,
			Kit.sized(part, 0.27 + i * 0.085),
			feet + xy(x, 0),
			0.085 * (i - 1),
			{ rise = 0.32, hold = 0.64, sink = 0.42 },
			2
		)
	end
	Kit.embers(sky, feet - xy(0, 0.18), Vector2.new(0.24, 0.18), 26, colors, 0.08)
	FX.pop(sky, "TitanRing", Kit.sized(p.rings, 0.19), feet, 0.25, { time = 0.85, from = 0.15 })
end

local function consume(front: Frame, sky: Frame, p: { [string]: FX.Piece }, globe: UDim2, palm: UDim2, other: UDim2)
	local earth = FX.image("Earth", Kit.sized(p.earth, 0.283), 5, front)
	earth.Position = globe + xy(0, 0.26)
	earth.Rotation = -24
	FX.tween(earth, DRAIN, { Position = globe, Rotation = 0 }, Enum.EasingStyle.Quart)
	FX.grow(earth, 0.09, 1, DRAIN, Enum.EasingStyle.Back)
	local halo = FX.image("Orbit", Kit.sized(p.swirl, 0.425), 2, sky)
	halo.Position = globe
	FX.grow(halo, 0.05, 1, 0.38)
	FX.tween(halo, BREAK, { Rotation = 155 }, Enum.EasingStyle.Linear)
	FX.fade(halo, 0.25, BREAK - 0.23)
	Kit.embers(sky, globe, Vector2.new(0.19, 0.13), 18, colors, 0)

	-- Prepare each painted phase before the transition. A late texture
	-- must never turn the planet invisible halfway through the siphon.
	local current = earth
	for i, part in { p.earthCracked, p.earthSmall, p.earthBurst } do
		local at = ({ 0.52, 0.745, BREAK })[i]
		local nextImage = FX.image("Phase" .. i, Kit.sized(part, ({ 0.23, 0.154, 0.182 })[i]), 5, front)
		nextImage.Position = globe
		nextImage.ImageTransparency = 0.999
		FX.after(front, at, function()
			if nextImage.IsLoaded then
				current.Visible = false
				current = nextImage
				current.ImageTransparency = 0
			else
				current.Size = nextImage.Size
			end
			Kit.burst(front, globe, if i == 3 then 0.245 else 0.145, colors, if i == 3 then 20 else 9)
			if i == 3 then
				FX.fade(current, 0.145, 0.015)
			else
				FX.tween(current, 0.165, { Rotation = 12 * i })
			end
		end)
	end
	FX.after(front, DRAIN, function()
		local ray = FX.stretch(front, "Siphon", Kit.sized(p.beam, 0.084), globe, palm, 1, 3)
		local core = FX.image("Core", Kit.sized(p.earthBurst, 0.154), 6, front)
		core.Position = palm
		FX.grow(core, 0.08, 1, THROW - DRAIN)
		FX.fade(core, 0.115, THROW - DRAIN)
		Kit.hold(front, "FarPalm", Kit.sized(p.earthBurst, 0.092), other, 0.07, 0.74, { spin = -95 })
		local motes = {}
		for i = 1, 23 do
			motes[i] = Kit.pixel(front, globe, if i % 3 == 0 then 0.012 else 0.006, colors[i % 3 + 1], 4)
		end
		local size = ray.Size
		FX.travel(front, THROW - DRAIN, function(u)
			local width = math.min(1, u * 7)
			local shrink = math.clamp((u - 0.77) / 0.23, 0, 1)
			ray.Position = FX.lerp(globe, palm, (width + shrink) * 0.5)
			ray.Size = xy(size.X.Scale * (width - shrink), size.Y.Scale * (0.62 + u * 0.52 + 0.12 * math.sin(26 * u)))
			for i, mote in motes do
				local t = (u * 2.35 + i * 0.618) % 1
				local angle = 12 * t + i * 2.4
				local radius = (1 - t) * 0.134
				mote.Position = FX.lerp(globe, palm, t)
					+ xy(math.cos(angle) * radius / ASPECT, math.sin(angle) * radius)
				mote.BackgroundTransparency = math.max(shrink, 1 - width)
			end
		end)
	end)
end

local function returnWave(scene: FX.Scene, front: Frame, sky: Frame, palm: UDim2, titan: boolean)
	local p = scene.pieces
	local y, near, far = 0, -math.huge, math.huge
	for _, spot in scene.targets do
		local center = Kit.center(spot)
		near = math.max(near, center.X.Scale)
		far = math.min(far, center.X.Scale)
		y += center.Y.Scale
	end
	y /= #scene.targets
	local finish = xy(math.min(far, near - 0.07) - 0.055, y + 0.016)
	local focus = xy((near + far) / 2, y)
	local charge = if titan then 1.23 else 1
	local ray = FX.stretch(front, "Reversal", Kit.sized(p.beam, 0.157 * charge), palm, finish, 1, 3)
	local orb = FX.image("Wave", Kit.sized(p.earthBurst, 0.204 * charge), 5, front)
	local length = ray.Size.X.Scale
	Kit.burst(front, palm, 0.176, colors, 17)
	Sound.play("atk_laser_zip", { pitch = 0.78 })
	FX.travel(front, TRAVEL, function(u)
		local tip = FX.lerp(palm, finish, u)
		orb.Position = tip
		orb.Rotation = 120 * u
		ray.Position = FX.lerp(palm, tip, 0.5)
		ray.Size = xy(length * u, ray.Size.Y.Scale)
	end)
	FX.fade(ray, 0.18, TRAVEL)
	FX.fade(orb, 0.14, TRAVEL)
	for i, spot in scene.targets do
		local t = TRAVEL * Kit.share(palm, finish, Kit.center(spot).X.Scale)
		FX.after(front, t, function()
			local at = Kit.center(spot)
			local feet = at + xy(0, spot.height * 0.5)
			for j, ring in { p.ringsSmall, p.rings } do
				FX.pop(
					sky,
					"Ripple" .. j,
					Kit.sized(ring, (0.062 + 0.054 * j) * charge),
					feet,
					(j - 1) * 0.118,
					{ from = 0.12, time = 0.69 }
				)
			end
			FX.pop(front, "Nova", Kit.sized(p.earthBurst, 0.19 * charge), at, 0, { time = 0.34, from = 0.25 })
			Kit.burst(front, at, 0.17, colors, 10)
			for _, hit in FX.hitsOn(scene, i) do
				hit.land()
			end
			scene.knockBack(i, 0.34)
		end)
	end
	FX.after(front, TRAVEL * 0.91, function()
		scene.impact(focus)
		scene.heal()
	end)
end

function PlanetEater.play(scene: FX.Scene, cast: Kit.Cast)
	local sky = FX.holder(scene.groundLayer, "Eclipse", LIFE)
	local front = FX.holder(scene.effectLayer, "PlanetEater", LIFE)
	front:SetAttribute("ReleaseAt", os.clock() + SceneClock.seconds(THROW + TRAVEL + 0.32))
	scene.holdPose(THROW + TRAVEL)
	Kit.wash(sky, Color3.fromRGB(9, 3, 33), 0.84, 1.55)
	local size = if cast.awakened then Config.TITAN_SCALE else 1
	local palm = scene.onHero(Vector2.new(-0.61, 0.78) * size)
	local other = scene.onHero(Vector2.new(0.61, 0.78) * size)
	-- Leave the middle of the sky clear for the shared HP and charge meters.
	local globe = xy(math.clamp(FX.middle(scene.targets).X.Scale - 0.12, 0.167, 0.199), 0.345)
	consume(front, sky, scene.pieces, globe, palm, other)
	FX.after(front, THROW, function()
		returnWave(scene, front, sky, palm, cast.awakened)
	end)
end

return PlanetEater
