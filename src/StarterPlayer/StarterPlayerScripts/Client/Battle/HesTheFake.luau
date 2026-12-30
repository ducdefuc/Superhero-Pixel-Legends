--!strict
-- Morphique's He's the Fake!: she runs into the line as a blue shape, turns into the enemy with the most HP
-- and points at the real one. The others fall for it, one after the other. Then the fake one turns blue, and
-- it's her, with her foot in its face.

local BorrowedFace = require(script.Parent.BorrowedFace)
local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local TweenService = game:GetService("TweenService")

local HesTheFake = {}

local BLUE = Color3.fromRGB(70, 130, 255)
local RUN, POINT = 0.3, 0.42
-- From the first of them turning on it to the next one.
local TURN = 0.13
local WHITE = Color3.new(1, 1, 1)

-- A shape of the sheet that runs along the ground, the way it's going.
local function run(flyer: FX.Flyer, piece: FX.Piece?, to: UDim2, seconds: number)
	if piece then
		local shape = FX.whole(piece)
		FX.showPose(flyer, shape)
		flyer.frame.Size = shape.size
	end
	FX.tween(flyer.frame, seconds, { Position = to }, Enum.EasingStyle.Sine)
end

function HesTheFake.play(scene: FX.Scene)
	local p = scene.pieces
	local layer = scene.effectLayer
	BorrowedFace.stop(layer, scene.source)
	local turned: { FX.Hit }, kicks: { FX.Hit } = {}, {}
	for _, hit in scene.hits do
		table.insert(if hit.by then turned else kicks, hit)
	end
	local first = turned[1] or kicks[1]
	local real = first.spot
	local h = FX.holder(layer, "HesTheFake", 3)
	local home = scene.home()
	local beside = UDim2.fromScale(
		math.max(real.feet.X.Scale - real.width * 0.95, home.X.Scale + scene.hero.width * 0.6),
		real.feet.Y.Scale + 0.012
	)
	local up = UDim2.fromScale(0, real.height * 0.5)

	-- Over there, as a shape.
	local flyer = FX.flyer(h, scene.poses.ultimate, home)
	flyer.frame.ZIndex = 5
	scene.setHidden(true, flyer)
	FX.pop(h, "Off", p.shards, scene.hero.center, 0.02, { from = 0.4, to = 1.5, time = 0.4 })
	run(flyer, p.runner, beside, RUN)
	for i = 1, 3 do
		local at = FX.lerp(home, beside, 0.2 * i) - UDim2.fromScale(0, scene.hero.height * 0.45)
		FX.pop(h, "Trail", p.echo, at, RUN * 0.2 * i, { from = 0.8, to = 1.1, time = 0.3, rotation = 180 })
	end

	-- Its face, and the finger at the real one.
	local look = scene.look(first.target)
	FX.pop(h, "Change", p.burst, beside - up, RUN - 0.05, { from = 0.4, to = 1.05, time = 0.36, zIndex = 7 })
	FX.after(h, RUN, function()
		if look then
			local idle = FX.facing(look.idle[1], look.faces, 1)
			FX.showPose(flyer, idle)
			flyer.frame.Size = idle.size
			local flicker = SceneClock.tweenInfo(0.12, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 5, true)
			TweenService:Create(flyer.picture, flicker, { ImageColor3 = Color3.fromRGB(165, 200, 255) }):Play()
		end
	end)
	FX.after(h, POINT, function()
		if look then
			FX.showPose(flyer, FX.facing(look.attack, look.faces, 1))
		end
	end)
	local between = FX.lerp(beside, real.feet, 0.55) - UDim2.fromScale(0, real.height * 0.72)
	for i = 0, 2 do
		FX.pop(h, "Him", p.echo, between, POINT + 0.09 * i, {
			from = 0.5,
			to = 0.85 + 0.2 * i,
			time = 0.3,
			zIndex = 8,
			rotation = 180,
		})
	end

	-- They fall for it.
	local start = POINT + 0.18
	local step = math.min(TURN, 0.5 / math.max(#turned, 1))
	for i, hit in turned do
		local t = start + step * (i - 1)
		FX.turnOn(h, hit, t)
		FX.pop(h, "Hit", p.flash, hit.spot.center, t + 0.12, {
			from = 0.25,
			to = 0.62,
			time = 0.26,
			zIndex = 7,
			rotation = if i % 2 == 0 then 180 else 0,
		})
	end

	-- It was her.
	local kick = start + step * #turned + 0.24
	FX.after(h, kick - 0.17, function()
		FX.tween(flyer.picture, 0.1, { ImageColor3 = BLUE })
	end)
	FX.pop(h, "Herself", p.burst, beside - up, kick - 0.12, { from = 0.3, to = 1.15, time = 0.34, zIndex = 6 })
	local last = kicks[#kicks]
	FX.after(h, kick - 0.05, function()
		flyer.picture.ImageColor3 = WHITE
		FX.showPose(flyer, scene.poses.ultimate)
		flyer.frame.Size = scene.poses.ultimate.size
		if last then
			FX.tween(flyer.frame, 0.07, { Position = FX.strikeFeet(scene, last.spot, 0.45) })
		end
	end)
	for i, hit in kicks do
		local t = kick + 0.24 * (i - 1)
		local at = hit.spot.center
		local final = i == #kicks
		if final then
			FX.after(h, t, function()
				if p.wedge then
					local art = FX.image("Kick", p.wedge, 8, h)
					art.Position = at - UDim2.fromScale(hit.spot.width * 0.7, 0)
					FX.grow(art, 0.35, 1.15, 0.12, Enum.EasingStyle.Back)
					FX.tween(art, 0.3, { Position = at + UDim2.fromScale(hit.spot.width * 0.55, 0) })
					FX.fade(art, 0.2, 0.2)
				end
			end)
			FX.pop(h, "Shards", p.shards, at, t + 0.06, { from = 0.5, to = 2, time = 0.5, zIndex = 9 })
		else
			FX.pop(h, "Hook", p.hook, at, t, { from = 0.5, to = 1.1, time = 0.3, zIndex = 8 })
			FX.pop(h, "Flash", p.flash, at, t + 0.03, { from = 0.3, to = 0.7, time = 0.26, zIndex = 7 })
		end
		FX.after(h, t + 0.05, function()
			hit.land()
			if final then
				scene.impact(at)
				scene.knockBack(hit.target, 0.8)
			end
		end)
	end

	-- And back, before anyone asks.
	local back = kick + 0.24 * math.max(#kicks - 1, 0) + 0.34
	FX.after(h, back, function()
		if p.slide then
			local shape = FX.whole(p.slide)
			FX.showPose(flyer, shape)
			flyer.frame.Size = shape.size
		end
		FX.tween(flyer.frame, 0.2, { Position = scene.home() }, Enum.EasingStyle.Sine)
	end)
	FX.after(h, back + 0.2, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
	FX.pop(h, "Home", p.shards, scene.hero.center, back + 0.18, { from = 0.5, to = 1.3, time = 0.35 })
end

return HesTheFake
