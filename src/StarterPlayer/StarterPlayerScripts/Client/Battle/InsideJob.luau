--!strict
-- Yellowcoat's Inside Job: he shrinks and slips into the biggest enemy ("InsideIn"). It lights up
-- from within, a sting breaks out of another side of it each time ("InsideSting"), and then he does,
-- at full size ("InsideOut").

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SceneKeeper = require(script.Parent.SceneKeeper)
local TweenService = game:GetService("TweenService")

local InsideJob = { noHits = true, impactLater = true }

local GLOW = "InsideJobGlow"
-- The side each sting comes out of, in degrees clockwise from forward.
local SIDES = { -28, 152, -118, 40 }
local ENTER = 0.34
-- He's out by then even if the battle never says so.
local LONGEST = 8

type Job = {
	holder: Frame,
	body: FX.Flyer?,
	size: UDim2,
	glow: ImageLabel?,
	target: FX.Spot,
	out: boolean,
	-- Shows the hero again.
	show: () -> (),
}

local jobs: SceneKeeper.Keeper<Job> = SceneKeeper.new()

local function finish(job: Job)
	if job.glow then
		job.glow:Destroy()
	end
	job.holder:Destroy()
	job.show()
end

local function enter(layer: Frame, context: FX.Later)
	for _, old in jobs.take(layer, context.source) do
		finish(old)
	end
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "InsideJob", LONGEST)
	local home = context.home()
	local body = if context.pose then FX.flyer(h, context.pose, home) else nil
	context.setHidden(true, body)
	local shown = false
	local job: Job = {
		holder = h,
		body = body,
		size = if body then body.frame.Size else UDim2.fromScale(0.1, 0.17),
		glow = nil,
		target = spot,
		out = false,
		show = function()
			if not shown then
				shown = true
				context.setHidden(false)
			end
		end,
	}
	jobs.keep(layer, context.source, job)
	SceneClock.delay(LONGEST - 0.1, function()
		if jobs.get(layer, context.source) == job then
			InsideJob.release(layer, context.source)
		end
	end)

	-- Down to a spark, and in.
	local chest = home - UDim2.fromScale(0, context.hero.height * 0.5)
	if body then
		FX.tween(body.frame, 0.16, {
			Size = UDim2.fromScale(job.size.X.Scale * 0.06, job.size.Y.Scale * 0.06),
			Position = chest,
		}, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		FX.after(h, 0.17, function()
			body.frame.Visible = false
		end)
	end
	FX.pop(h, "Shrink", p.prick, chest, 0.1, { from = 1.2, to = 0.4, time = 0.24, zIndex = 6 })
	FX.throw(h, "In", p.small, chest, spot.center, 0.15, 0.18, function()
		FX.pop(h, "Slip", p.prick, spot.center, 0, { from = 0.9, to = 0.4, time = 0.26, zIndex = 6 })
	end)
	local root, light = spot.root, p.prick
	FX.after(h, ENTER, function()
		if light == nil or job.out then
			return
		end
		-- It glows from inside, on and off, wherever it goes.
		local glow = FX.image(GLOW, light, 3, if root and root.Parent then root else h)
		if root and root.Parent then
			glow.Position = UDim2.fromScale(0.5, 0.52)
			glow.Size = UDim2.fromScale(light.size.X.Scale * 0.75 / spot.width, light.size.Y.Scale * 0.75 / spot.height)
		else
			glow.Position = spot.center
		end
		glow.ImageTransparency = 0.55
		local pulse = SceneClock.tweenInfo(0.16, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		TweenService:Create(glow, pulse, { ImageTransparency = 0.15, Rotation = 22 }):Play()
		job.glow = glow
	end)
end

-- A sting: out of the enemy from inside, or from him to `spot` once he's out.
local function sting(layer: Frame, context: FX.Later, job: Job?)
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "InsideSting", 0.8)
	local count = context.count or 1
	if job == nil or job.out then
		local from = if job then job.target.center else context.hero.center
		FX.throw(h, "Sting", p.dart, from, spot.center, 0.12, 0.04 * count, function()
			FX.pop(h, "Prick", p.prick, spot.center, 0, { to = 0.9, time = 0.26, zIndex = 6 })
		end)
		return
	end
	local side = SIDES[(count - 1) % #SIDES + 1]
	local turn = math.rad(side)
	local middle = spot.center
	local out = middle + UDim2.fromScale(math.cos(turn) * 0.075, math.sin(turn) * 0.13)
	local beam = p.beam or p.dart
	if beam then
		local art = FX.image("Beam", beam, 7, h)
		art.Position = middle
		art.Rotation = side
		FX.grow(art, 0.25, 1, 0.1)
		FX.tween(art, 0.12, { Position = out })
		FX.tweenLater(0.12, art, 0.24, { Position = out + (out - middle) })
		FX.fade(art, 0.16, 0.2)
	end
	FX.pop(h, "Flash", p.prick, middle, 0, { from = 0.5, to = 1.15, time = 0.24, zIndex = 6, rotation = side })
	FX.pop(h, "Bits", p.bits, out, 0.05, { from = 0.3, to = 0.8, time = 0.34, zIndex = 8, rotation = side })
end

local function burst(layer: Frame, context: FX.Later, job: Job)
	local spot = context.spots[1] or job.target
	local p = context.pieces
	local h = job.holder
	job.out = true
	job.target = spot
	if job.glow then
		job.glow:Destroy()
		job.glow = nil
	end
	local middle = spot.center
	context.impact(middle)
	FX.pop(h, "Burst", p.burst, middle, 0, { from = 0.2, to = 0.95, time = 0.5, zIndex = 6 })
	for i = 1, 6 do
		local turn = math.rad(60 * i - 30)
		local to = middle + UDim2.fromScale(math.cos(turn) * 0.17, math.sin(turn) * 0.3)
		FX.throw(h, "Out", p.dart, middle, to, 0.2, 0.03, function() end)
	end
	FX.pop(h, "Bits", p.bits, middle, 0.08, { from = 0.5, to = 1.7, time = 0.5, zIndex = 7 })
	local body = job.body
	if body then
		-- Full size again, out of the middle of it, and home in one jump.
		body.frame.Visible = true
		body.frame.ZIndex = 9
		body.frame.Position = middle
		FX.tween(body.frame, 0.16, {
			Size = job.size,
			Position = UDim2.fromScale(spot.feet.X.Scale - spot.width * 0.35, spot.feet.Y.Scale),
		}, Enum.EasingStyle.Back)
		FX.after(h, 0.34, function()
			FX.hop(body, context.home(), 0.34, 0.2)
		end)
	end
	FX.after(h, 0.72, function()
		if jobs.get(layer, context.source) == job then
			jobs.take(layer, context.source)
		end
		finish(job)
	end)
end

-- The battle's "InsideIn" comes with the cast and says which enemy, so it all starts there.
function InsideJob.play(_scene: FX.Scene) end

function InsideJob.update(layer: Frame, _ground: Frame, context: FX.Later)
	if context.stage == "InsideIn" then
		enter(layer, context)
		return
	end
	local job = jobs.get(layer, context.source)
	if context.stage == "InsideSting" then
		sting(layer, context, job)
	elseif job then
		if (context.count or 0) > 0 then
			burst(layer, context, job)
		else
			-- He fell in there.
			InsideJob.release(layer, context.source)
		end
	end
end

-- The wave is over, or he fell: he's back in his place (but a burst that won the wave plays out).
function InsideJob.release(layer: Frame, source: number?)
	for _, job in jobs.take(layer, source) do
		if source ~= nil or not job.out then
			finish(job)
		end
	end
end

function InsideJob.clear(layer: Frame)
	for _, job in jobs.take(layer) do
		finish(job)
	end
end

return InsideJob
