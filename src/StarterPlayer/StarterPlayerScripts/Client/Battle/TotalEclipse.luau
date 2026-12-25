--!strict
-- Sentri's Total Eclipse: the sun goes black over the whole battlefield: only its ring of fire is left, and in
-- front of it stands a shadow of him, nearly three times his size, with two eyes open. Whoever hits a hero gets hit by it
-- (the battle's "ShadowStrike"). One bright point comes back on the ring's edge, and then all of the sun at
-- once (the battle's blast).

local FX = require(script.Parent.FighterScene)
local GoodMorning = require(script.Parent.GoodMorning)
local SceneKeeper = require(script.Parent.SceneKeeper)

local TotalEclipse = { noHits = true, onScreen = true, impactLater = true }

local NIGHT = Color3.fromRGB(7, 5, 20)
local SHADOW = Color3.fromRGB(4, 2, 12)
local DAWN = Color3.fromRGB(255, 236, 170)
-- What the black sun glows in once the shadow stands in front of it.
local EMBER = Color3.fromRGB(122, 54, 10)
local SKY = UDim2.fromScale(0.5, 0.4)
-- The ring's size, and how much of it is the black in its middle.
local RING, HOLE = 1.75, 0.66
-- How many times his size the shadow is, where it stands (its eyes are in the middle of the ring), and how far
-- it leans out when it strikes.
local TALL = 2.8
local FEET = UDim2.fromScale(0.49, 0.86)
local LEAN = UDim2.fromScale(0.05, 0)
-- His eyes on the idle pose, in its widths across (from the middle) and heights up.
local EYES = { Vector2.new(0.105, 0.735), Vector2.new(0.2, 0.735) }
-- One bright point, just before HeroDefinitions' `delayedBlast.seconds`.
local DIAMOND = 2.62
-- UltimateCatalog's FINALES has it too.
local BOOM = 0.16
-- It stays dark if the wave ends first: the sun comes back over the next one.
local LONGEST = 14

type Night = {
	ground: Frame,
	shade: Frame,
	ring: ImageLabel?,
	disc: Frame,
	shadow: FX.Flyer,
	idle: FX.Pose,
	attack: FX.Pose,
	strikes: number,
}

local nights: SceneKeeper.Keeper<Night> = SceneKeeper.new()

local function disc(parent: Frame, height: number): Frame
	local circle = Instance.new("Frame")
	circle.Name = "Moon"
	circle.AnchorPoint = Vector2.new(0.5, 0.5)
	circle.BackgroundColor3 = SHADOW
	circle.BorderSizePixel = 0
	circle.Size = UDim2.fromScale(height * 9 / 16, height)
	circle.ZIndex = 2
	circle.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = circle
	return circle
end

local function pose(shadow: FX.Flyer, now: FX.Pose)
	FX.showPose(shadow, now)
	shadow.frame.Size = UDim2.fromScale(now.size.X.Scale * TALL, now.size.Y.Scale * TALL)
end

local function lean(night: Night, now: FX.Pose, by: UDim2, seconds: number)
	pose(night.shadow, now)
	FX.tween(night.shadow.frame, seconds, { Position = FEET + by })
end

function TotalEclipse.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	scene.holdPose(1.1)
	TotalEclipse.clear(layer, source)
	local step = GoodMorning.step(layer, source)
	local h = FX.holder(layer, "TotalEclipse", 1.6)
	local g = FX.holder(scene.groundLayer, "Eclipse", LONGEST)
	local shade = FX.shade(g, NIGHT)
	FX.tween(shade, 0.4, { BackgroundTransparency = 0.16 }, nil, nil, 0.08)
	local corona = p.corona
	local height = if corona then corona.size.Y.Scale * RING * HOLE else 0.4

	-- The sun goes up to its place, and the dark slides in front of it.
	local sun = p["sun" .. math.max(step, 1)]
	if sun then
		local art = FX.image("Sun", sun, 1, g)
		art.Position = GoodMorning.at(math.max(step, 1))
		FX.tween(art, 0.26, { Position = SKY })
		FX.grow(art, 1, height / sun.size.Y.Scale * 0.95, 0.26)
		FX.after(g, 0.5, function()
			art:Destroy()
		end)
	end
	local moon = disc(g, height)
	moon.Position = SKY + UDim2.fromScale(0.3, -0.12)
	moon.BackgroundTransparency = 1
	FX.tween(moon, 0.12, { BackgroundTransparency = 0 }, nil, nil, 0.1)
	FX.tween(moon, 0.42, { Position = SKY }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
	GoodMorning.hide(layer, source, g)

	local idle, attack = scene.poses.idle, scene.poses.attack
	local shadow = FX.flyer(g, idle, FEET)
	shadow.frame.Name = "Shadow"
	shadow.frame.ZIndex = 5
	shadow.picture.ImageColor3 = SHADOW
	shadow.picture.ImageTransparency = 1
	pose(shadow, idle)
	FX.tween(shadow.picture, 0.4, { ImageTransparency = 0 }, nil, nil, 0.45)
	FX.tween(moon, 0.5, { BackgroundColor3 = EMBER }, nil, nil, 0.5)

	local night: Night = {
		ground = g,
		shade = shade,
		ring = nil,
		disc = moon,
		shadow = shadow,
		idle = idle,
		attack = attack,
		strikes = 0,
	}
	nights.keep(layer, source, night)
	FX.after(g, 0.4, function()
		if corona then
			local art = FX.image("Corona", corona, 3, g)
			art.Position = SKY
			night.ring = art
			FX.grow(art, RING * 0.8, RING, 0.2, Enum.EasingStyle.Back)
			FX.tween(art, LONGEST, { Rotation = 70 }, Enum.EasingStyle.Linear)
		end
		FX.pop(g, "Flash", p.glints, SKY, 0, { from = 1, to = 3.4, time = 0.4, zIndex = 3 })
		scene.heal()
	end)
	for i, at in EYES do
		FX.after(g, 0.78 + 0.04 * i, function()
			local eye = p.sun1 or p.flare
			if eye then
				local art = FX.image("Eye", eye, 6, shadow.frame)
				art.Size = UDim2.fromScale(0.075, 0.05)
				art.Position = UDim2.fromScale(0.5 + at.X, 1 - at.Y)
				FX.grow(art, 0.1, 1, 0.12, Enum.EasingStyle.Back)
			end
		end)
	end
	FX.pop(h, "Step", p.flare, scene.hero.center, 0, { from = 0.4, to = 1.3, time = 0.4, zIndex = 5 })
	FX.after(g, DIAMOND, function()
		if nights.get(layer, source) == night and not scene.waveOver then
			-- The first bright point on the edge.
			local edge = SKY + UDim2.fromScale(height * 0.5 * 0.72 * 9 / 16 * 1.12, -height * 0.5 * 0.72 * 1.12)
			FX.pop(g, "Diamond", p.flare, edge, 0, { from = 0.2, to = 2, time = 0.8, zIndex = 5 })
			FX.pop(g, "Glint", p.glints, edge, 0.08, { from = 0.4, to = 1.6, time = 0.5, zIndex = 5 })
		end
	end)
end

local function strike(layer: Frame, context: FX.Later)
	local spot = context.spots[1]
	local night = nights.get(layer, context.source)
	if spot == nil or night == nil or night.ground.Parent == nil then
		return
	end
	local p = context.pieces
	night.strikes += 1
	local mine = night.strikes
	-- It leans out of the dark.
	lean(night, night.attack, LEAN, 0.07)
	FX.after(night.ground, 0.22, function()
		if night.strikes == mine then
			lean(night, night.idle, UDim2.new(), 0.12)
		end
	end)
	local h = FX.holder(layer, "ShadowStrike", 0.8)
	local fist = p.fist
	if fist then
		local from = FEET + UDim2.fromScale(0.13, -context.hero.height * 1.9)
		local art = FX.image("Fist", fist, 7, h)
		art.ImageColor3 = Color3.fromRGB(46, 30, 84)
		art.Position = from
		art.Rotation = FX.angle(h, from, spot.center)
		FX.grow(art, 1.4, 0.9, 0.1)
		FX.tween(art, 0.1, { Position = spot.center }, Enum.EasingStyle.Linear)
		FX.fade(art, 0.08, 0.1)
	end
	FX.pop(h, "Struck", p.arcs, spot.center, 0.09, { from = 0.4, to = 0.95, time = 0.32, zIndex = 8 })
end

local function blast(layer: Frame, ground: Frame, context: FX.Later)
	local p, spots = context.pieces, context.spots
	local g = FX.holder(ground, "EclipseEnds", 2)
	local source = context.source
	for _, night in nights.take(layer, source) do
		FX.tween(night.shadow.picture, BOOM, { ImageTransparency = 1 })
		FX.after(g, BOOM, function()
			night.ground:Destroy()
		end)
	end
	GoodMorning.hide(layer, source, g)
	FX.after(g, BOOM, function()
		GoodMorning.hide(layer, source, nil)
	end)
	local h = FX.holder(layer, "EclipseEndsHits", 2)
	FX.pop(g, "Point", p.flare, SKY, 0, { from = 0.5, to = 3.4, time = 0.4, zIndex = 6 })
	FX.after(g, BOOM, function()
		local glare = FX.shade(g, DAWN)
		glare.ZIndex = 0
		glare.BackgroundTransparency = 0.2
		FX.tween(glare, 0.8, { BackgroundTransparency = 1 })
	end)
	local boom = p.boom
	if boom then
		FX.after(g, BOOM, function()
			local art = FX.image("Boom", boom, 5, g)
			art.Position = SKY
			FX.grow(art, 0.7, 1.7, 0.2, Enum.EasingStyle.Back)
			FX.tween(art, 0.7, { Rotation = 14 })
			FX.fade(art, 0.35, 0.42)
		end)
	end
	FX.pop(g, "Shell", p.shell, SKY, BOOM + 0.04, { from = 1.4, to = 4.4, time = 0.6, zIndex = 6 })
	if #spots == 0 then
		return
	end
	local left, right, floor = FX.span(spots, context.hero)
	local middle = UDim2.fromScale((left + right) / 2, floor - 0.1)
	FX.after(h, BOOM, function()
		context.impact(middle)
	end)
	for i, spot in spots do
		-- It comes down on each of them.
		FX.throw(h, "Fall", p.comet, SKY, spot.center, 0.13, BOOM - 0.1, function()
			FX.pop(h, "Hit", p.rays, spot.center, 0, {
				from = 0.4,
				to = if spot.boss then 2 else 1.4,
				time = 0.6,
				zIndex = 8,
				rotation = 25 * i,
			})
			FX.pop(h, "Star", p.flare, spot.center, 0.04, { from = 0.4, to = 1.2, time = 0.4, zIndex = 9 })
			FX.carry(h, spot, 0.4, function(t)
				return UDim2.fromScale(0.04 * math.sin(t * math.pi), 0), 15 * math.sin(t * math.pi)
			end)
		end)
		FX.arc(h, "Ember", p.bits, spot.center, spot.feet + UDim2.fromScale(0.03, 0), 0.12, 0.55, BOOM + 0.12, 90)
	end
end

function TotalEclipse.update(layer: Frame, ground: Frame, context: FX.Later)
	if context.stage == "ShadowStrike" then
		strike(layer, context)
	else
		blast(layer, ground, context)
	end
end

-- It's over without the sun coming back (the battle ended).
function TotalEclipse.release(layer: Frame, source: number?)
	for _, night in nights.take(layer, source) do
		if night.ground.Parent then
			for _, thing in night.ground:GetDescendants() do
				if thing:IsA("ImageLabel") then
					FX.tween(thing, 0.3, { ImageTransparency = 1 })
				end
			end
			FX.tween(night.shade, 0.3, { BackgroundTransparency = 1 })
			FX.tween(night.disc, 0.3, { BackgroundTransparency = 1 })
			FX.after(night.ground, 0.35, function()
				night.ground:Destroy()
			end)
		end
	end
end

function TotalEclipse.clear(layer: Frame, source: number?)
	for _, night in nights.take(layer, source) do
		night.ground:Destroy()
	end
end

return TotalEclipse
