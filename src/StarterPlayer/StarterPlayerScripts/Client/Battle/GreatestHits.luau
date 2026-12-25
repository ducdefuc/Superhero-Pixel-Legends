--!strict
-- Klav's Greatest Hits: three records come up over his cannon, small, middle and large. Each drops in,
-- spins and plays its hit as a beam, wider every time. Then the biggest one breaks into rings that
-- roll over the whole line.

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local TweenService = game:GetService("TweenService")

local GreatestHits = {}

local FEET = Vector2.new(0.5, 1)
local DARK = Color3.fromRGB(34, 10, 8)
local MUZZLE = Vector2.new(0.6, 0.54)
local FIRST, GAP = 0.52, 0.32
local BEAM = 0.09
-- Where the records hang over him, how big they are, and how thick what they play is.
local SHELF = { Vector2.new(1.1, 1.16), Vector2.new(0.52, 1.42), Vector2.new(-0.45, 1.52) }
local SIZES = { 0.55, 0.8, 0.95 }
local BEAMS = { 0.7, 0.95, 1.15 }
local ROLL, ROLLING = FIRST + 3 * GAP + 0.1, 0.4

type Record = { art: ImageLabel, scale: UIScale }

function GreatestHits.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "GreatestHits", 2.9)
	local g = FX.holder(scene.groundLayer, "GreatestHitsFloor", 2.9)
	scene.holdPose(ROLL + ROLLING + 0.2)
	local shade = FX.shade(g, DARK)
	FX.tween(shade, 0.4, { BackgroundTransparency = 0.5 })
	FX.tweenLater(ROLL + ROLLING, shade, 0.4, { BackgroundTransparency = 1 })
	local muzzle = scene.onHero(MUZZLE)

	local records: { [number]: Record } = {}
	for i, at in SHELF do
		local piece = if i == #SHELF then p.record or p.disc else p.disc
		if piece == nil then
			continue
		end
		FX.after(h, 0.04 + 0.09 * (i - 1), function()
			local art = FX.image("Record", piece, 6, h)
			art.Position = muzzle
			local scale = FX.grow(art, 0.1, SIZES[i], 0.2, Enum.EasingStyle.Back)
			FX.tween(art, 0.2, { Position = scene.onHero(at) })
			local spin = SceneClock.tweenInfo(0.9 - 0.15 * i, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1)
			TweenService:Create(art, spin, { Rotation = 360 }):Play()
			records[i] = { art = art, scale = scale }
		end)
	end

	local tracks: { { FX.Hit } } = { {}, {}, {}, {} }
	for _, hit in scene.hits do
		table.insert(tracks[math.clamp(hit.pass or 4, 1, 4)], hit)
	end
	local beams = { p.beam1, p.beam2, p.beam3 }
	for i = 1, 3 do
		local t = FIRST + GAP * (i - 1)
		-- It drops in...
		FX.after(h, t - 0.1, function()
			local record = records[i]
			if record then
				FX.tween(record.art, 0.1, { Position = muzzle }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end
		end)
		FX.pop(h, "Charge", p.charge or p.glow, muzzle, t - 0.03, {
			from = 0.4,
			to = 0.8 + 0.25 * i,
			time = 0.26,
			zIndex = 8,
		})
		FX.after(h, t, function()
			local record = records[i]
			if record then
				if i < 3 then
					record.art:Destroy()
				else
					record.scale.Scale = 0.6
				end
			end
			-- ...and plays.
			local hit = tracks[i][1]
			if hit == nil then
				return
			end
			local to = hit.spot.center
			local beam = beams[i] or p.beam1
			if beam then
				local art = FX.stretch(h, "Beam", beam, muzzle, to, BEAMS[i], 5)
				local whole = art.Size
				art.Size = UDim2.fromScale(whole.X.Scale * 0.15, whole.Y.Scale)
				art.Position = FX.lerp(muzzle, to, 0.1)
				FX.tween(art, BEAM, { Size = whole, Position = FX.lerp(muzzle, to, 0.5) }, Enum.EasingStyle.Linear)
				FX.fade(art, 0.12, 0.17)
			end
			FX.after(h, BEAM, function()
				for _, each in tracks[i] do
					each.land()
				end
				FX.pop(h, "Hit", p.burst, to, 0, { from = 0.4, to = 0.8 + 0.4 * i, time = 0.32, zIndex = 7 })
				FX.pop(h, "Echo", p.ring, to, 0.03, { from = 0.4, to = 0.9 + 0.4 * i, time = 0.36, zIndex = 6 })
			end)
		end)
	end

	-- Volume all the way up: the big one breaks, and its rings roll over the line.
	local left, right, floor = FX.span(scene.targets, scene.hero)
	local goal = UDim2.fromScale(math.min(right + 0.12, 1.08), floor - 0.11)
	FX.after(h, ROLL, function()
		local record = records[3]
		if record then
			FX.tween(record.scale, 0.2, { Scale = 1.7 }, Enum.EasingStyle.Back)
			FX.fade(record.art, 0.12, 0.1)
		end
		for i = 1, 6 do
			local turn = math.rad(60 * i)
			local to = muzzle + UDim2.fromScale(math.cos(turn) * 0.12, math.sin(turn) * 0.2)
			FX.throw(h, "Shard", if i % 2 == 0 then p.frag else p.bit, muzzle, to, 0.26, 0, function() end)
		end
	end)
	local struck = false
	for i = 1, 3 do
		local piece = if i == 1 then p.wave3 or p.wave2 else p.wave2 or p.rings
		FX.after(h, ROLL + 0.08 * i, function()
			local art = if piece then FX.image("Roll", piece, 7 - i, h) else nil
			local scale = Instance.new("UIScale")
			if art then
				art.ImageTransparency = 0.12 * i
				scale.Parent = art
			end
			FX.travel(h, ROLLING, function(t)
				local at = FX.lerp(muzzle, goal, t)
				if art and art.Parent then
					art.Position = at
					scale.Scale = 0.6 + 1.5 * math.min(1, t * 1.6)
					if t > 0.8 then
						art.ImageTransparency = math.max(art.ImageTransparency, (t - 0.8) / 0.2)
					end
					if t >= 1 then
						art:Destroy()
					end
				end
				if i > 1 then
					return
				end
				for _, hit in tracks[4] do
					if t >= 1 or at.X.Scale + 0.04 >= hit.spot.center.X.Scale then
						hit.land()
					end
				end
				if not struck and (t >= 1 or at.X.Scale >= (left + right) / 2) then
					struck = true
					scene.impact(UDim2.fromScale((left + right) / 2, floor - 0.1))
				end
			end)
		end)
	end
	for i, hit in tracks[4] do
		local far = math.max(goal.X.Scale - muzzle.X.Scale, 0.01)
		local share = math.clamp((hit.spot.center.X.Scale - muzzle.X.Scale) / far, 0, 1)
		local t = ROLL + 0.08 + ROLLING * share - 0.03
		FX.pop(h, "Hit", p.burst, hit.spot.center, t, { from = 0.4, to = 1.1, time = 0.36, zIndex = 8 })
		FX.pop(g, "Floor", p.rings, hit.spot.feet, t + 0.05, {
			anchor = FEET,
			from = 0.5,
			to = 1,
			time = 0.4,
			rotation = if i % 2 == 0 then 90 else -90,
		})
	end
end

return GreatestHits
