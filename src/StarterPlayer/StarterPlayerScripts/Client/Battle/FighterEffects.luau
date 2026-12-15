--!strict
-- Casts live in their own scenes. Secondary hits and passive cues can arrive
-- well after the cast, including while another hero is on screen.
local FX = require(script.Parent.FighterScene)
type Pieces = { [string]: FX.Piece }
local Art = {}
function Art.wash(h: Frame, color: Color3, opacity: number, release: number)
	local tint = FX.shade(h, color)
	FX.tween(tint, 0.21, { BackgroundTransparency = 1 - opacity })
	FX.tween(tint, 0.35, { BackgroundTransparency = 1 }, nil, nil, release)
end
function Art.spin(h: Frame, piece: FX.Piece, pos: UDim2, size: number, turn: number, duration: number): ImageLabel
	local wheel = FX.image("Wheel", piece, 2, h)
	wheel.Position = pos
	FX.grow(wheel, 0.12, size, 0.24, Enum.EasingStyle.Back)
	FX.tween(wheel, duration, { Rotation = turn }, Enum.EasingStyle.Linear)
	FX.fade(wheel, 0.2, duration - 0.2)
	return wheel
end
function Art.proc(
	layer: Frame,
	p: Pieces,
	hero: FX.Spot,
	target: FX.Spot,
	cue: string,
	count: number?,
	origin: FX.Spot?
)
	local pos = target.center
	local h = FX.holder(layer, cue, if cue == "Whisper" then 3.2 else 1)
	if cue == "Portal" or cue == "PortalReturn" then
		FX.pop(h, "Gate", p.portal, target.feet, 0, { from = 0.1, to = 1.22, time = 0.68 })
		if p.ring then
			Art.spin(h, p.ring, pos, 0.95, 220, 0.61)
		end
	elseif cue == "Mandala" then
		FX.pop(h, "Ward", p.seal, pos, 0)
	elseif cue == "Soothe" then
		FX.pop(h, "Sleep", p.sleep, pos - UDim2.fromScale(0, 0.1), 0)
	elseif cue == "ThreatLock" then
		FX.pop(h, "Reticle", p.reticle, pos, 0, { from = 1.5, to = 0.9, time = 0.9 })
	elseif cue == "DroneMark" then
		FX.pop(h, "Scan", p.target, pos, 0, { from = 1.54, to = 0.76, time = 0.65 })
		FX.throw(h, "Spy", p.drone, hero.center, pos - UDim2.fromScale(0, 0.17), 0.36, 0, function() end, 0)
	elseif cue == "Smoke" then
		FX.pop(h, "Smoke", p.smoke, pos, 0, { time = 0.73 })
	elseif cue == "Confuse" then
		FX.throw(h, "Confuse", p.orb, if origin then origin.center else hero.center, pos, 0.16, 0, function()
			FX.pop(h, "Flash", p.lock, pos, 0)
		end)
	elseif cue == "Blessing" then
		FX.pop(h, "Blessing", p.head, pos, 0, { time = 0.77 })
	elseif cue == "MirageGuard" or cue == "MirageBlock" then
		FX.pop(h, "Guard", if cue == "MirageGuard" then p.vines else p.star, pos, 0, { time = 0.58 })
	elseif cue == "Bounce" then
		FX.throw(h, "Snap", p.snap, hero.center, pos, 0.13, 0, function()
			FX.pop(h, "Bounce", p.hit, pos, 0)
		end)
	elseif cue == "MirrorSigil" then
		local from = if origin then origin.center else hero.center
		FX.pop(h, "Sigil", p.sigil, from, 0, { to = 0.62 })
		FX.throw(h, "Mirror", p.bolt, from, pos, 0.19, 0, function()
			FX.pop(h, "Return", p.burst, pos, 0)
		end)
	elseif cue == "Ashes" then
		FX.pop(h, "Rebirth", p.rise, hero.center, 0, { time = 0.92 })
	elseif cue == "Whisper" then
		FX.throw(h, "Whisper", p.whisper, hero.center, pos, 0.25, 0, function()
			if p.ring then
				Art.spin(h, p.ring, pos, 0.82, 535, 2.7).ImageTransparency = 0.28
			end
		end)
	elseif cue == "Boulder" then
		FX.throw(h, "Boulder", p.rock, pos - UDim2.fromScale(0.08, 0.56), pos, 0.16, 0, function()
			FX.pop(h, "Crush", p.crush, pos, 0)
		end, 145)
	elseif cue == "Betray" or cue == "ShadeHit" or cue == "Wildfire" or cue == "Swoop" then
		local piece = if cue == "Betray"
			then p.shard
			elseif cue == "ShadeHit" then p.shot
			elseif cue == "Swoop" then p.jet
			else p.ember
		FX.throw(h, "Strike", piece, if origin then origin.center else hero.center, pos, 0.15, 0, function() end)
	elseif cue == "Shade" then
		FX.pop(h, "Rise", p.rise, pos, 0, { time = 0.65 })
	elseif cue == "StormFront" or cue == "Lightning" then
		FX.pop(h, "Cloud", p.cloud, pos - UDim2.fromScale(0, 0.36), 0, { time = 0.4 })
		FX.pop(
			h,
			"Bolt",
			if cue == "Lightning" then p.bolt else p.branch,
			target.feet,
			0,
			{ anchor = Vector2.new(0.5, 1), from = 0.68, to = 1.3, time = 0.27 }
		)
		FX.pop(h, "Spark", p.ground, target.feet, 0.05, { time = 0.32 })
	elseif cue == "Rewind" and p.ring then
		Art.spin(h, p.ring, pos, 1.56, -360, 0.6)
		for i = 0, 3 do
			FX.pop(h, "Echo", p.core, pos, i * 0.078, { to = 0.9, time = 0.22 })
		end
	elseif cue == "Twister" then
		FX.pop(h, "Touch", p.twist, target.feet, 0, { anchor = Vector2.new(0.5, 1), time = 0.46 })
	elseif cue == "FireSweep" then
		FX.pop(h, "Burst", p.burst, pos, 0, { time = 0.46 })
	elseif cue == "Debris" then
		FX.pop(h, "Debris", p.ring, pos, 0)
	elseif cue == "LastSpark" then
		FX.pop(h, "LastSpark", p.fork, hero.center, 0)
	elseif cue == "Crown" then
		FX.pop(h, "Crown", p.crown, hero.center, 0)
	elseif cue == "Learn" then
		FX.pop(h, "Learn", p.eye, hero.center, 0)
	elseif cue == "TimeSlip" then
		FX.pop(h, "Slip", p.dial, pos, 0)
	elseif cue == "Herald" then
		FX.pop(h, "Herald", p.star, pos, 0, { to = 2.3 })
	elseif cue == "Vengeance" then
		FX.pop(h, "Vengeance", p.burst, hero.center, 0)
	elseif cue == "Foresight" then
		FX.pop(h, "Read", p.glow, pos, 0)
	elseif cue == "Echo" then
		local start = if origin then origin.center else hero.center
		FX.throw(h, "Resonate", p.pulse or p.spark, start, pos, 0.13, 0, function()
			FX.pop(h, "Ripple", p.ring or p.flash, pos, 0, { time = 0.23, to = 0.73 })
		end)
	elseif cue == "Draw" then
		FX.pop(h, "Iaido", p.crescent, pos, 0, { time = 0.3 })
	elseif cue == "Jet" then
		FX.pop(h, "Dodge", p.jet, hero.feet, 0, { time = 0.49 })
		FX.pop(h, "Exhaust", p.spark, hero.center, 0)
	elseif cue == "Rocket" then
		FX.throw(h, "BigGuns", p.missile, hero.center, pos, 0.2, 0, function()
			FX.pop(h, "Boom", p.impact, pos, 0)
		end)
	elseif cue == "Cube" then
		FX.pop(h, "Pulse", p.order, hero.center, 0)
	elseif cue == "TargetLock" then
		FX.pop(h, "Lock", p.lock, pos, 0, { from = 1.5, to = 0.83 })
	elseif cue == "Cover" then
		FX.throw(h, "Cover", p.rocket, hero.center, pos, 0.23, 0, function()
			FX.pop(h, "Flash", p.impact, pos, 0)
		end)
	elseif cue == "CardTrick" then
		FX.pop(h, "Burst", p.spin, pos, 0, { to = 0.82 })
	elseif cue == "Orders" then
		FX.pop(h, "Orders", p.ring, hero.center, 0)
	elseif cue == "Reactor" then
		FX.pop(h, "Surge", p.core, hero.center, 0)
	elseif cue == "Mark" or cue == "Unmark" then
		local root = target.root
		if not root then
			return
		end
		local old = root:FindFirstChild("BifrostMark")
		if old then
			old:Destroy()
		end
		if cue == "Mark" and p.rune then
			local mark = FX.image("BifrostMark", p.rune, 1, root)
			mark.Position = UDim2.fromScale(0.5, 0.94)
			mark.Size = UDim2.fromScale(1.25, 0.4)
			FX.pop(h, "MarkFlash", p.flash, pos, 0, { to = 0.6 })
		end
	elseif cue == "Absorb" then
		FX.pop(h, "Ripple", p.pulse, hero.center, 0, { to = 1 + 0.09 * math.min(count or 0, 6), time = 0.28 })
		FX.pop(h, "Charge", p.star, hero.center, 0, { to = 0.65 })
	elseif cue == "Rally" then
		FX.pop(h, "Rally", p.shock, hero.feet, 0, { to = 1.65 })
		FX.pop(h, "Swipe", p.claw, pos, 0.05)
	elseif cue == "Carve" then
		FX.pop(h, "Edge", p.cross, pos, 0, { to = 0.8, time = 0.24 })
	elseif cue == "Shard" then
		FX.throw(h, "Counter", p.shot, hero.center, pos, 0.16, 0, function()
			FX.pop(h, "Catch", p.glint, pos, 0)
		end)
	elseif cue == "Photon" then
		FX.pop(h, "Halo", p.halo, hero.center, 0, { to = 1.25 })
	elseif cue == "Catch" then
		FX.pop(h, "Rescue", p.guard, pos, 0, { time = 0.65 })
	elseif cue == "Seal" then
		FX.pop(h, "SoulCut", p.gate, pos, 0)
	elseif cue == "Ring" then
		FX.arc(h, "Return", p.ring, pos, hero.center, 0.18, 0.38, 0, 350)
	end
end
function Art.release(layer: Frame, p: Pieces, hero: FX.Spot, spots: { FX.Spot }, kind: string, last: boolean?)
	local h = FX.holder(layer, kind, 1.3)
	local mid = FX.middle(spots)
	if kind == "BoundlessDome" then
		for i, spot in spots do
			FX.throw(h, "Recoil", p.snap, hero.center, spot.center, 0.16, 0.032 * i, function()
				FX.pop(h, "Bounce", p.hit, spot.center, 0, { time = 0.31 })
			end)
		end
	elseif kind == "GhostIaido" then
		for i, spot in spots do
			FX.pop(h, "Cross", p.cross, spot.center, 0.018 * i, { to = 1.08, time = 0.53 })
			FX.pop(h, "Spark", p.burst, spot.center, 0.05 + 0.018 * i, { to = 0.91, time = 0.34 })
		end
	elseif kind == "Shatterweb" then
		for _, spot in spots do
			FX.pop(h, "Shatter", p.shatter, spot.center, 0, { to = 1.3 })
			FX.pop(h, "Splinter", p.shard, spot.center, 0.15, { rotation = 35, to = 0.74, time = 0.69 })
			FX.pop(h, "Glitter", p.glint, spot.center + UDim2.fromScale(0.019, -0.041), 0.34)
			for i = 1, 5 do
				local a = math.rad(i * 72)
				FX.arc(
					h,
					"Shard",
					p.shard,
					spot.center,
					spot.center + UDim2.fromScale(0.095 * math.cos(a), 0.18 * math.sin(a)),
					0.08,
					0.42,
					0,
					i * 83
				)
			end
		end
	elseif kind == "VibraniumAbsorption" then
		local wave = FX.image("KineticWave", p.shock, 3, h)
		wave.Position = hero.feet
		FX.grow(wave, 0.45, 3.8, 0.33)
		FX.tween(wave, 0.32, { Position = mid })
		FX.fade(wave, 0.27, 0.25)
		for i, spot in spots do
			FX.pop(
				h,
				"Release",
				p.eruption,
				spot.feet,
				0.035 * i,
				{ anchor = Vector2.new(0.5, 1), to = 1.75, time = 0.58 }
			)
			FX.pop(h, "Claw", p.claw, spot.center, 0.035 * i + 0.1, { rotation = if i % 2 == 0 then 85 else 0 })
		end
	elseif kind == "DevouringVortex" then
		for _, spot in spots do
			FX.pop(h, "Pulse", p.flare, spot.center, 0, { to = if last then 1.15 else 0.75 })
			FX.throw(h, "Siphon", p.drain, spot.center, hero.center, 0.29, 0, function()
				FX.pop(h, "Leech", p.swirl, hero.center, 0, { to = 0.68 })
			end)
		end
		if last then
			Art.spin(h, p.wave, mid, 1.85, 85, 0.64)
		end
	end
end
return Art
