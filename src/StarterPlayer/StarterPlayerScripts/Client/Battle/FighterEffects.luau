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
	elseif cue == "Betray" or cue == "Wildfire" or cue == "Swoop" then
		local piece = if cue == "Betray" then p.shard elseif cue == "Swoop" then p.jet else p.ember
		FX.throw(h, "Strike", piece, if origin then origin.center else hero.center, pos, 0.15, 0, function() end)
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
	-- The new heroes (docs/NEW_HEROES.md).
	elseif cue == "Flashbang" then
		FX.pop(h, "Smoke", p.smoke, pos, 0, { from = 0.4, to = 1.2, time = 0.6 })
		FX.pop(h, "Bang", p.flash, pos, 0, { from = 0.3, to = 1.1, time = 0.34, zIndex = 4 })
	elseif cue == "ShockDisc" then
		FX.throw(h, "Disc", p.spark, hero.center, pos, 0.16, 0, function()
			FX.pop(h, "Shock", p.flash, pos, 0, { to = 0.75, time = 0.3 })
			FX.pop(h, "Arc", p.zap, pos, 0.08, { to = 1.2, time = 0.34, rotation = 60 })
		end, 540)
	elseif cue == "Discharge" then
		local from = if origin then origin.center else hero.center
		FX.pop(h, "Release", p.burst, from, 0, { from = 0.4, to = 1.1, time = 0.34 })
		if p.wire then
			FX.fade(FX.stretch(h, "Arc", p.wire, from, pos, 1.5, 4), 0.18, 0.16)
		end
		FX.pop(h, "Caught", p.flash, pos, 0.05, { to = 0.85, time = 0.36, zIndex = 5 })
	elseif cue == "ShockArrow" then
		FX.throw(h, "Shock", p.shock or p.shot, hero.center, pos, 0.17, 0, function()
			FX.pop(h, "Volt", p.volt or p.strike, pos, 0, { to = 0.8, time = 0.4 })
		end)
	elseif cue == "BombArrow" then
		FX.throw(h, "Bomb", p.bomb or p.shot, hero.center, pos, 0.17, 0, function()
			FX.pop(h, "Boom", p.boom or p.stuck, pos, 0, { to = 1, time = 0.42 })
		end)
	elseif cue == "TripleArrow" then
		FX.throw(h, "Triple", p.triple or p.shot, hero.center, pos, 0.17, 0, function()
			FX.pop(h, "Hit", p.glint or p.strike, pos, 0, { to = 0.9, time = 0.26 })
		end)
		if p.triple == nil then
			for side = -1, 1, 2 do
				local aim = pos + UDim2.fromScale(0, 0.05 * side)
				FX.throw(h, "Triple", p.shot, hero.center, aim, 0.17, 0.04, function() end)
			end
		end
	elseif cue == "PlantBlock" then
		FX.pop(h, "Block", p.block, FX.lerp(hero.center, pos, 0.5), 0, { from = 0.6, to = 0.95, time = 0.32 })
		FX.pop(h, "Safe", p.spark, pos, 0, { to = 0.7, time = 0.24 })
	elseif cue == "FatherFigure" then
		-- It comes with every hit on his team, so it stays small.
		local spark = p.spark or p.burst
		if spark then
			local size = UDim2.fromScale(spark.size.X.Scale * 0.35, spark.size.Y.Scale * 0.35)
			FX.throw(h, "Take", { image = spark.image, size = size }, pos, hero.center, 0.16, 0, function() end, 200)
		end
	elseif cue == "Objection" then
		FX.throw(h, "Fist", p.fist, hero.center, pos, 0.15, 0, function()
			FX.pop(h, "Overruled", p.hit or p.burst, pos, 0, { to = 0.95, time = 0.36 })
		end)
	elseif cue == "Link" then
		local light = p.streak or p.comet
		if light then
			-- Teammates stand close together: half its size.
			local size = UDim2.fromScale(light.size.X.Scale * 0.5, light.size.Y.Scale * 0.5)
			light = { image = light.image, size = size }
		end
		FX.throw(h, "Link", light, hero.center, pos, 0.24, 0, function()
			FX.pop(h, "Linked", p.burst, pos, 0, { from = 0.2, to = 0.8, time = 0.5 })
			FX.pop(h, "Star", p.glint, pos - UDim2.fromScale(0, target.height * 0.62), 0.06, { to = 1.6, time = 0.6 })
		end)
	elseif cue == "LinkHeal" then
		FX.pop(h, "Shine", p.bloom or p.star, pos, 0, { from = 0.1, to = 0.45, time = 0.5 })
		for i = 0, 2 do
			local at = FX.on(target, Vector2.new(0.32 * (i - 1), 0.3 + 0.25 * i))
			FX.pop(h, "Mote", p.glint, at, 0.07 * i, { to = 1.1, time = 0.42 })
		end
	elseif cue == "Trim" then
		-- With every shot, so just a few snippets flying off.
		FX.pop(h, "Snip", p.shards, pos - UDim2.fromScale(0, target.height * 0.12), 0, {
			from = 0.3,
			to = 0.75,
			time = 0.3,
			rotation = 60 * (count or 0),
		})
	elseif cue == "Stings" then
		for side = -1, 1, 2 do
			local from = pos + UDim2.fromScale(-0.14, 0.16 * side)
			FX.throw(h, "Sting", p.small or p.sting, from, pos, 0.12, 0.05 + 0.05 * side, function()
				FX.pop(h, "Prick", p.prick or p.star, pos, 0, { to = 0.8, time = 0.24, rotation = 45 * side })
			end)
		end
	elseif cue == "Chill" then
		-- A flake over its head that grows until it freezes.
		local flake = p.flake or p.glint
		local size = 0.35 + 0.13 * (count or 1)
		FX.pop(h, "Chill", flake, pos - UDim2.fromScale(0, target.height * 0.62), 0, {
			from = 0.6 * size,
			to = size,
			time = 0.42,
			rotation = 12 * (count or 1),
		})
	elseif cue == "Crack" then
		FX.pop(h, "Crack", p.crack or p.shatter, pos, 0, { from = 0.3, to = 1, time = 0.3, zIndex = 4 })
		FX.pop(h, "Shatter", p.shatter, pos, 0.07, { from = 0.4, to = 0.95, time = 0.4, zIndex = 5 })
	elseif cue == "Tug" then
		FX.pop(h, "Tug", p.spark, pos, 0, { to = 0.6, time = 0.22 })
	elseif cue == "Lash" then
		FX.pop(h, "Lash", p.twin or p.lash, pos - UDim2.fromScale(0.02, 0), 0.05, { to = 0.8, time = 0.26 })
		FX.pop(h, "Flash", p.flash or p.spark, pos, 0.1, { to = 0.7, time = 0.24, zIndex = 4 })
	elseif cue == "Wired" then
		local from = if origin then origin.center else hero.center
		if p.cable then
			FX.fade(FX.stretch(h, "Jump", p.cable, from, pos, 2, 4), 0.16, 0.06)
		end
		FX.pop(h, "Jolt", p.spark, pos, 0.04, { from = 0.3, to = 0.85, time = 0.26, zIndex = 5 })
	elseif cue == "AirSupport" then
		FX.throw(h, "Bird", p.dash or p.fly, hero.center - UDim2.fromScale(0.06, 0.3), pos, 0.26, 0, function()
			FX.pop(h, "Feathers", p.feathers, pos, 0, { to = 1.6, time = 0.5 })
			FX.pop(h, "Cover", p.star, pos, 0, { from = 0.2, to = 0.9, time = 0.4 })
		end)
	elseif cue == "RedMist" then
		FX.pop(h, "Mist", p.ring, hero.center, 0, { from = 1.3, to = 0.6, time = 0.5, rotation = 40 })
		FX.pop(h, "Gone", p.petal, hero.center, 0.04, { to = 0.8, time = 0.36, rotation = 200 })
	elseif cue == "Ring" then
		FX.arc(h, "Return", p.ring, pos, hero.center, 0.18, 0.38, 0, 350)
	elseif cue == "Cheer" then
		-- Someone landed a crit: a little fist in the air over her head, and her next punch is a big one.
		local over = hero.center - UDim2.fromScale(0, hero.height * 0.78)
		FX.pop(h, "Cheer", p.tiny or p.fist, over, 0, { from = 0.2, to = 0.75, time = 0.6, rotation = -12, zIndex = 5 })
		FX.pop(h, "Sparkle", p.star, over, 0.02, { from = 0.1, to = 0.5, time = 0.36 })
	elseif cue == "PriceMatch" then
		-- From the hero whose attack he matches, to his shield.
		FX.pop(h, "Best", p.spark, pos, 0, { from = 0.3, to = 0.9, time = 0.3 })
		FX.throw(h, "Match", p.spark, pos, hero.center, 0.2, 0.06, function()
			FX.pop(h, "Matched", p.spark, hero.center, 0, { from = 0.4, to = 1.3, time = 0.34, zIndex = 5 })
		end, 220)
	elseif cue == "Stamp" then
		-- One stamp on his loyalty card, over his head; the seventh is the free one.
		local full = (count or 0) % 7 == 0
		local over = hero.center - UDim2.fromScale(0, hero.height * 0.8)
		FX.pop(h, "Stamp", p.shield or p.front, over, 0, {
			from = if full then 1.4 else 0.8,
			to = if full then 0.7 else 0.32,
			time = if full then 0.8 else 0.45,
			zIndex = 5,
		})
		FX.pop(h, "Ink", p.spark, over, 0.06, { to = if full then 1.1 else 0.45, time = 0.3 })
	elseif cue == "Payout" then
		-- What he put into the one that fell goes to the next.
		local from = if origin then origin.center else hero.center
		FX.pop(h, "Cash", p.prick, from, 0, { from = 0.3, to = 0.7, time = 0.26 })
		FX.throw(h, "Payout", p.core or p.small, from, pos, 0.18, 0.04, function()
			FX.pop(h, "Paid", p.prick, pos, 0, { from = 0.3, to = 1, time = 0.34, zIndex = 5 })
			FX.pop(h, "Change", p.bits, pos, 0.04, { from = 0.3, to = 0.8, time = 0.36, zIndex = 5 })
		end)
	elseif cue == "Parachute" then
		FX.pop(h, "Seal", p.seal or p.burst, hero.center, 0, { from = 0.2, to = 0.65, time = 0.6 })
		FX.pop(h, "Ring", p.ring, hero.center, 0.08, { from = 0.5, to = 1.6, time = 0.8, zIndex = 5 })
	elseif cue == "TakeIn" or cue == "LetOut" then
		-- A dart of her tailoring: one size down, or one up.
		local up = cue == "LetOut"
		local dart = if up then p.gold or p.dart else p.dart
		FX.throw(h, "Dart", dart, hero.center, pos, 0.12, 0, function() end)
		FX.pop(h, "Pop", p.pop, pos, 0.1, {
			from = if up then 0.25 else 0.95,
			to = if up then 0.8 else 0.35,
			time = 0.34,
			zIndex = 4,
		})
	elseif cue == "Downbeat" then
		-- The next one is on the beat: a pink note over the hero it's for.
		local over = pos - UDim2.fromScale(0, target.height * 0.74)
		FX.pop(h, "Note", p.star or p.wings, over, 0.05, { from = 0.2, to = 0.55, time = 0.6, zIndex = 5 })
		FX.pop(h, "Beat", p.spark, over, 0, { from = 0.3, to = 1, time = 0.34, zIndex = 5, rotation = 45 })
	elseif cue == "Reload" then
		local belt = hero.center - UDim2.fromScale(0, hero.height * 0.02)
		if (count or 0) > 0 then
			-- Empty: the shells rain out of his gun.
			for i = 1, 5 do
				local to = hero.feet + UDim2.fromScale(-0.012 * i - 0.01, 0.01 * (i % 2))
				FX.arc(h, "Shell", p.shell or p.fist, belt, to, 0.07, 0.42, 0.07 * (i - 1), 420)
			end
			FX.pop(h, "Smoke", p.puff or p.dust, hero.center, 0.05, { from = 0.4, to = 0.9, time = 0.6 })
		else
			FX.pop(h, "Loaded", p.flash or p.star, belt, 0, { from = 0.4, to = 1.1, time = 0.3, zIndex = 5 })
		end
	elseif cue == "SpareHand" then
		FX.throw(h, "Hand", p.fist or p.rocket, hero.center, pos, 0.16, 0, function()
			FX.pop(h, "Punch", p.star or p.flash, pos, 0, { from = 0.4, to = 1, time = 0.3, zIndex = 5 })
		end)
	elseif cue == "LateGone" then
		-- It never happened: what was coming at him closes behind him.
		FX.pop(h, "Shut", p.shut or p.close, hero.center, 0, { from = 1.7, to = 0.4, time = 0.5, zIndex = 5 })
		FX.pop(h, "Gone", p.bits, hero.center, 0.12, { from = 0.4, to = 1.5, time = 0.55, zIndex = 5 })
	elseif cue == "SentBack" then
		FX.pop(h, "Out", p.ring or p.open, hero.center, 0, { from = 0.4, to = 1.2, time = 0.34 })
		FX.throw(h, "Back", p.streak or p.shards, hero.center, pos, 0.2, 0, function()
			FX.pop(h, "Returned", p.hit or p.cross, pos, 0, { from = 0.4, to = 1.3, time = 0.36, zIndex = 5 })
		end)
	elseif cue == "FireOut" then
		-- It goes out: the last of it blows off him, and he smokes.
		for i = 0, 2 do
			local at = FX.on(hero, Vector2.new(0.24 * (i - 1), 0.45 + 0.2 * (i % 2)))
			FX.pop(h, "Last", p.lick or p.puff, at, 0.05 * i, { from = 1, to = 0.3, time = 0.4, zIndex = 4 })
		end
		FX.pop(h, "Embers", p.bits, hero.center, 0.05, { from = 0.5, to = 1.6, time = 0.7, zIndex = 5 })
	elseif cue == "FireOn" then
		FX.pop(h, "Lit", p.pillar, hero.feet, 0, {
			anchor = Vector2.new(0.5, 1),
			from = 0.3,
			to = 0.85,
			time = 0.6,
			zIndex = 4,
		})
		FX.pop(h, "Flash", p.star, hero.center, 0, { from = 0.2, to = 0.9, time = 0.34, zIndex = 5 })
	elseif cue == "LetItOut" then
		-- (Once for each enemy in place, all at the same moment.)
		FX.throw(h, "Out", p.stream or p.comet, hero.center, pos, 0.12, 0, function()
			FX.pop(h, "Caught", p.puff or p.star, pos, 0, { from = 0.4, to = 1.3, time = 0.34, zIndex = 5 })
		end)
		FX.pop(h, "Low", p.low or p.floor, target.feet, 0.1, {
			anchor = Vector2.new(0.5, 1),
			from = 0.3,
			to = 0.75,
			time = 0.6,
			zIndex = 4,
		})
	elseif cue == "Playback" then
		-- The hit he recorded: the record turns over his cannon and plays it.
		local cannon = FX.on(hero, Vector2.new(0.4, 0.5))
		FX.pop(h, "Record", p.disc, cannon, 0, { from = 0.2, to = 0.6, time = 0.4, rotation = 60, zIndex = 5 })
		FX.throw(h, "Play", p.wave3 or p.w3 or p.disc, cannon, pos, 0.2, 0, function()
			FX.pop(h, "Hit", p.burst or p.star, pos, 0, { from = 0.4, to = 1.3, time = 0.34, zIndex = 6 })
			FX.pop(h, "Echo", p.ring, pos, 0.03, { from = 0.3, to = 0.8, time = 0.34, zIndex = 5 })
		end)
	elseif cue == "BSide" then
		FX.throw(h, "BSide", p.chirp or p.ring, FX.on(hero, Vector2.new(0.4, 0.5)), pos, 0.2, 0.06, function()
			FX.pop(h, "Hit", p.small or p.star, pos, 0, { from = 0.3, to = 0.9, time = 0.3, zIndex = 5 })
		end)
	elseif cue == "CarriedAway" then
		-- What he put into the one that fell too much blows on to the next.
		local from = if origin then origin.center else hero.center
		FX.throw(h, "Gust", p.run or p.swirl, from, pos, 0.2, 0, function()
			FX.pop(h, "Cut", p.hit or p.burst, pos, 0, { from = 0.3, to = 1, time = 0.34, zIndex = 5 })
		end)
	elseif cue == "OpenSource" then
		-- A crit from someone else's file: it opens over the one who used it.
		FX.pop(
			h,
			"File",
			p.window,
			FX.on(hero, Vector2.new(0.3, 1.02)),
			0,
			{ from = 0.2, to = 0.55, time = 0.42, zIndex = 5 }
		)
	elseif cue == "BugBounty" then
		-- Every tenth crit is paid out.
		FX.pop(
			h,
			"Paid",
			p.window,
			FX.on(hero, Vector2.new(0.2, 1.05)),
			0,
			{ from = 0.3, to = 1, time = 0.4, zIndex = 5 }
		)
		FX.throw(h, "Bounty", p.twin or p.dart, FX.on(hero, Vector2.new(0.5, 0.6)), pos, 0.16, 0, function()
			FX.pop(h, "Hit", p.star, pos, 0, { from = 0.4, to = 1.3, time = 0.34, zIndex = 6 })
			FX.pop(h, "Crack", p.crack2 or p.zap, pos, 0.04, { from = 0.4, to = 1, time = 0.42, zIndex = 5 })
		end)
	elseif cue == "DynamoTurn" and (count or 0) > 0 then
		-- He takes the hits in: the coils turn round his reactor, wider the fuller he is.
		local full = (count or 1) / 6
		local coils = p.coils or p.ball
		if coils then
			local art = Art.spin(h, coils, FX.on(hero, Vector2.new(0.05, 0.6)), 0.45 + 0.6 * full, 200, 0.42)
			art.ZIndex = 5
		end
	elseif cue == "DynamoBlast" then
		-- And all of it goes out again.
		local chest = FX.on(hero, Vector2.new(0.05, 0.6))
		FX.pop(h, "Core", p.star or p.flare, chest, 0, { from = 0.4, to = 1.7, time = 0.32, zIndex = 6 })
		FX.pop(h, "Wave", p.hoop or p.boom, chest, 0, { from = 0.2, to = 1.25, time = 0.4, zIndex = 5 })
		FX.throw(h, "Out", p.fan or p.beam, chest, chest + UDim2.fromScale(0.34, 0), 0.14, 0.02, function() end)
	elseif cue == "BackupPower" then
		local chest = FX.on(hero, Vector2.new(0.05, 0.62))
		FX.pop(h, "Off", p.ball or p.spark, chest, 0, { from = 1.6, to = 0.2, time = 0.24, zIndex = 6 })
		FX.pop(h, "On", p.flash or p.flare, chest, 0.2, { from = 0.2, to = 1.4, time = 0.5, zIndex = 6 })
		for i = 0, 2 do
			FX.pop(h, "Up", p.ring or p.star, hero.feet - UDim2.fromScale(0, 0.06 * i), 0.24 + 0.08 * i, {
				from = 0.4,
				to = 1.3,
				time = 0.34,
				zIndex = 5,
			})
		end
	elseif cue == "BuiltDifferent" then
		-- It should have hurt more than that.
		local front = FX.on(hero, Vector2.new(0.35, 0.55))
		FX.pop(h, "Off", p.push or p.star, front, 0, { from = 0.3, to = 0.9, time = 0.34, zIndex = 5 })
		FX.pop(
			h,
			"Twinkle",
			p.twinkle,
			FX.on(hero, Vector2.new(0.2, 0.9)),
			0.08,
			{ from = 0.3, to = 0.9, time = 0.4, zIndex = 6 }
		)
	elseif cue == "PayRespects" then
		-- What the enemy that bowed leaves for the hero who needs it most.
		FX.pop(h, "Respects", p.dawn or p.green, FX.on(target, Vector2.new(0, 1.05)), 0, {
			from = 0.3,
			to = 0.8,
			time = 0.6,
			zIndex = 6,
		})
		for i = -1, 1 do
			local at = FX.on(target, Vector2.new(0.3 * i, 0.3 + 0.2 * (i + 1)))
			FX.pop(h, "Up", p.leaves, at, 0.06 * (i + 1), {
				from = 0.2,
				to = 0.62,
				time = 0.4,
				zIndex = 5,
				rotation = 50 * i,
			})
		end
	elseif cue == "Focus" then
		-- The fewer enemies there are, the narrower and brighter his light. With one left he only sees that one.
		local alone = (count or 0) == 0
		local power = 1 - 0.22 * math.min(count or 0, 4)
		if power > 0.2 then
			local hand = FX.on(hero, Vector2.new(0.42, 0.6))
			FX.pop(h, "Focus", p.sight or p.spark, hand, 0, {
				from = if alone then 2.4 else 1.5,
				to = 0.35 + 0.45 * power,
				time = if alone then 0.7 else 0.45,
				zIndex = 5,
			})
			if alone then
				FX.pop(h, "Bright", p.spark or p.star, hand, 0.16, { from = 0.2, to = 1.35, time = 0.4, zIndex = 6 })
			end
		end
	elseif cue == "Prism" then
		-- His crit splits, onto the two nearest.
		local from = if origin then origin.center else hero.center
		FX.pop(h, "Split", p.spark or p.star, from, 0, { from = 0.4, to = 1.2, time = 0.26, zIndex = 6 })
		FX.throw(h, "Ray", p.comet or p.shard, from, pos, 0.14, 0, function()
			FX.pop(h, "Hit", p.star or p.burst, pos, 0, { from = 0.3, to = 0.85, time = 0.32, zIndex = 6 })
		end)
	elseif cue == "Toy" then
		-- One claw. He has time.
		local side = if math.floor(os.clock() * 4) % 2 == 0 then 1 else -1
		FX.pop(h, "Toy", p.hook or p.claws, FX.on(target, Vector2.new(0.15 * side, 0.6)), 0.04, {
			from = 0.2,
			to = 0.45,
			time = 0.35,
			zIndex = 6,
			rotation = 40 * side,
		})
		FX.pop(
			h,
			"Mm",
			p.glint or p.bits,
			FX.on(hero, Vector2.new(0.2, 0.85)),
			0.1,
			{ from = 0.2, to = 0.4, time = 0.3 }
		)
	elseif cue == "Promoted" then
		-- On the spot.
		local ranks = { "CORPORAL!", "SERGEANT!", "CAPTAIN!" }
		FX.pop(h, "Medal", p.shield, FX.on(target, Vector2.new(0, 0.6)), 0, {
			from = 1.8,
			to = 0.6,
			time = 0.5,
			zIndex = 6,
		})
		FX.pop(h, "Ring", p.ring, target.feet, 0.06, { from = 0.2, to = 0.45, time = 0.4, zIndex = 1 })
		FX.say(
			h,
			ranks[math.clamp(count or 1, 1, #ranks)],
			FX.on(target, Vector2.new(0, 1.34)),
			0.065,
			Color3.fromRGB(126, 246, 255),
			0.04,
			0.9
		)
	elseif cue == "Exfoliate" then
		-- Good as new.
		FX.throw(h, "Down", p.drops, FX.on(target, Vector2.new(0, 1.7)), pos, 0.2, 0, function()
			FX.pop(h, "Clean", p.burst, pos, 0, { from = 0.3, to = 0.75, time = 0.35, zIndex = 5 })
			FX.pop(h, "Twinkle", p.twinkle, FX.on(target, Vector2.new(0.25, 0.85)), 0.08, {
				from = 0.3,
				to = 1.1,
				time = 0.45,
				zIndex = 7,
			})
		end, 30)
	elseif cue == "FaithGiven" then
		-- A bit of everybody goes to the one who fell.
		local to = if origin then origin.center else hero.center
		FX.pop(h, "Give", p.star, pos, 0, { from = 0.2, to = 0.55, time = 0.3, zIndex = 5 })
		FX.throw(h, "Faith", p.eye or p.star, pos, to, 0.24, 0.06, function() end)
	elseif cue == "Faith" then
		FX.pop(h, "Pillar", p.pillar or p.swirl, pos, 0.24, { from = 0.4, to = 1.15, time = 0.6, zIndex = 2 })
		FX.pop(h, "Halo", p.halo or p.shield, pos, 0.26, { from = 1.7, to = 0.8, time = 0.5, zIndex = 6 })
		FX.pop(h, "Star", p.star, pos, 0.3, { from = 0.3, to = 1.3, time = 0.45, zIndex = 7 })
		FX.say(
			h,
			"KEEP THE FAITH!",
			FX.on(target, Vector2.new(0, 1.34)),
			0.07,
			Color3.fromRGB(230, 160, 255),
			0.28,
			0.7
		)
	elseif cue == "Ducked" then
		-- Right over Mole Guy's head.
		local over = FX.on(target, Vector2.new(0, 0.98))
		FX.pop(h, "Over", p.wave or p.crack, over, 0, { from = 0.2, to = 0.4, time = 0.3, zIndex = 6 })
		FX.pop(h, "Dust", p.dust or p.rocks, target.feet, 0, {
			from = 0.3,
			to = 0.65,
			time = 0.4,
			zIndex = 5,
			anchor = Vector2.new(0.5, 1),
		})
	elseif cue == "Bite" then
		-- Two rows of teeth.
		for side = -1, 1, 2 do
			local from = pos + UDim2.fromScale(0, 0.09 * side)
			FX.pop(h, "Teeth", p.shard or p.gem, pos + UDim2.fromScale(0, 0.035 * side), 0, {
				from = 0.9,
				to = 0.45,
				time = 0.26,
				zIndex = 6,
				rotation = if side < 0 then 180 else 0,
			})
			FX.throw(h, "Snap", p.jewel or p.amber, from, pos, 0.08, 0, function() end)
		end
		FX.pop(h, "Star", p.star or p.burst, pos, 0.07, { from = 0.3, to = 0.95, time = 0.3, zIndex = 7 })
	elseif cue == "Stomp" then
		local foot = Vector2.new(0.5, 1)
		FX.pop(h, "Ring", p.ring or p.crack, target.feet, 0, { from = 0.2, to = 0.55, time = 0.35, zIndex = 1 })
		FX.pop(h, "Dust", p.dust or p.ridge, target.feet, 0.03, {
			from = 0.3,
			to = if p.dust then 0.6 else 0.35,
			time = 0.35,
			zIndex = 5,
			anchor = foot,
		})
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
