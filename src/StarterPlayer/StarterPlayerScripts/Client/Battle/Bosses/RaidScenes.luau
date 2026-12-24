--!strict
-- Rift of Lies and Extinction Beam. The server supplies the targets and
-- shield breaks. The crossing of each sprite triggers its own held hit.
local FX = require(script.Parent.Parent.FighterScene)
local View = require(script.Parent.Parent.FighterView)
local Kit = require(script.Parent.BossKit)
local Frames = require(script.Parent.RaidFrames)
local Sound = require(script.Parent.Parent.Parent.Audio.SoundPlayer)
local SceneClock = require(script.Parent.Parent.SceneClock)
type Fighter = View.FighterView
type Point = Frames.Point
local Raid = {}
local xy = UDim2.fromScale
local green = Color3.fromRGB(4, 39, 26)
local red = Color3.fromRGB(12, 13, 20)

local function point(at: UDim2, h: number): Point
	return { x = at.X.Scale * 1920, y = at.Y.Scale * 1080, h = h * 1080 }
end

-- Keep the same labels for the duration of a scene, including the sparks.
-- Use a separate pool per texture to avoid reloading an image every frame.
local function animate(
	layer: Frame,
	pieces: { [string]: FX.Piece },
	idle: FX.Pose?,
	duration: number?,
	frame: (Frames.Draw, number) -> (),
	ground: Frame?
)
	local pool: { [string]: { ImageLabel } } = {}
	local used: { [string]: number } = {}
	local function draw(
		name: string,
		x: number,
		y: number,
		h: number,
		z: number,
		angle: number?,
		alpha: number?,
		width: number?
	)
		if h <= 0 or (alpha or 1) <= 0 then
			return
		end
		local piece = pieces[name]
		local pose = if name == "idle" then idle else nil
		if not piece and not pose then
			return
		end
		local source: FX.Piece = piece or (pose :: FX.Pose)
		local list = pool[name]
		if not list then
			list = {}
			pool[name] = list
		end
		local i = (used[name] or 0) + 1
		used[name] = i
		local sprite = list[i]
		if not sprite then
			sprite = FX.image(name, source, z, if ground and z <= 2 then ground else layer)
			if pose then
				sprite.ImageRectOffset = pose.rectOffset
				sprite.ImageRectSize = pose.rectSize
			end
			list[i] = sprite
		end
		sprite.Visible = true
		sprite.ZIndex = z
		sprite.Position = xy(x / 1920, y / 1080)
		sprite.Size = xy(if width then width / 1920 else h / 1080 * source.size.X.Scale / source.size.Y.Scale, h / 1080)
		sprite.Rotation = angle or 0
		sprite.ImageTransparency = 1 - math.clamp(alpha or 1, 0, 1)
	end
	local function update(t: number)
		table.clear(used)
		frame(draw, t)
		for name, list in pool do
			for i = (used[name] or 0) + 1, #list do
				list[i].Visible = false
			end
		end
	end
	if duration then
		FX.travel(layer, duration, function(u)
			update(u * duration)
		end)
	else
		-- A telegraph can outlast the nominal cast time during pauses.
		local start = SceneClock.clock()
		update(0)
		local clock = SceneClock.connect(game:GetService("RunService").Heartbeat, function()
			if layer.Parent then
				update(SceneClock.clock() - start)
			end
		end)
		layer.Destroying:Once(function()
			clock:Disconnect()
		end)
	end
end

Raid.point = point
Raid.animate = animate

local function play(scene: FX.Scene, cast: Kit.Cast, beam: boolean)
	local duration = if beam then 1.94 else 1.76
	local layer = FX.holder(scene.effectLayer, if beam then "ExtinctionBeam" else "RiftOfLies", duration + 0.13)
	Kit.wash(FX.holder(scene.groundLayer, "RaidSky", 2.13), if beam then red else green, 0.81, 1.39)
	scene.holdPose(1.48)
	local b = point(scene.hero.center, scene.hero.height)
	local hand = point(scene.onHero(Vector2.new(-0.48, 0.503)), 0)
	local targets: { Point } = {}
	local landed: { [number]: boolean } = {}
	for _, s in scene.targets do
		local p = point(Kit.center(s), s.height)
		p.burned = s.shieldBurned
		table.insert(targets, p)
	end
	local lo, hi = Frames.beamAngles(hand, targets)
	local played = false
	animate(layer, scene.pieces, nil, duration, function(draw, t)
		for i, s in scene.targets do
			local p = targets[i]
			if not landed[i] then
				local center = Kit.center(s)
				p.x, p.y = center.X.Scale * 1920, center.Y.Scale * 1080
			end
		end
		if beam then
			-- A hero can still be returning from a dash when the cut-in ends.
			if t < 1.055 then
				lo, hi = Frames.beamAngles(hand, targets)
			end
			Frames.beam(draw, t, b, hand, targets, lo, hi, cast.awakened)
		else
			Frames.rift(draw, t, b, targets, cast.awakened)
		end
		for i, p in targets do
			local contact = if beam then Frames.beamTime(hand, p, lo, hi) else Frames.riftTime(i)
			if not landed[i] and t >= contact then
				landed[i] = true
				for _, hit in scene.hits do
					if hit.target == i then
						hit.land()
					end
				end
				if p.burned then
					Sound.play("bubble_pop", { volume = 0.72 })
				end
				scene.knockBack(i, if beam then 0.28 else 0.17)
				if not played then
					played = true
					scene.impact(xy(p.x / 1920, p.y / 1080))
				end
			end
		end
	end)
end

function Raid.rift(scene: FX.Scene, cast: Kit.Cast)
	play(scene, cast, false)
end
function Raid.beam(scene: FX.Scene, cast: Kit.Cast)
	play(scene, cast, true)
end

-- Split and swap show the bodies without temporarily changing the server's
-- positions. A body broken during the movement must not reappear.
local function split(layer: Frame, boss: Fighter, group: { Fighter })
	local at = point(View.center(boss), boss.height)
	local p = View.ultimatePieces(boss)
	local targets: { Point } = {}
	local idle = View.poseImage(boss, "Idle")
	if not idle then
		return
	end
	for _, v in group do
		local feet = View.reviveFeet(v, v.info.x)
		local dest = point(feet, v.height)
		dest.y -= dest.h / 2
		table.insert(targets, dest)
		v.body.Visible = false
	end
	local holder = FX.holder(layer, "WhichOneIsReal", 1.42)
	-- A suspended client can miss the entire animation before the holder expires.
	holder.Destroying:Once(function()
		for i, v in group do
			if not targets[i].restored and v.alive and not v.dying and v.body.Parent then
				v.body.Visible = true
			end
		end
	end)
	Sound.play("ult_portal_rip")
	animate(holder, p, idle, 1.26, function(draw, t)
		for i, v in group do
			local target = targets[i]
			if not v.alive or v.dying then
				target.h = 0
			elseif t >= 0.73 and not target.restored then
				v.body.Visible = true
				target.restored = true
			end
		end
		Frames.split(draw, t, at, targets)
	end)
end

function Raid.dissolve(layer: Frame, v: Fighter)
	local pieces = View.ultimatePieces(v)
	local at = View.center(v)
	local fade = FX.holder(layer, "BrokenIllusion", 0.67)
	v.body.Visible = false
	for i, key in { "copyFade", "copyFade2" } do
		local art = pieces[key]
		if art then
			local label = FX.image(key, Kit.sized(art, v.height), 4, fade)
			label.Position = at
			label.Visible = i == 1
			if i == 2 then
				FX.after(fade, 0.13, function()
					label.Visible = true
				end)
			end
			FX.fade(label, if i == 1 then 0.09 else 0.23, if i == 1 then 0.1 else 0.27)
		end
	end
	Kit.burst(fade, at, 0.16, { Color3.fromRGB(136, 255, 86), Color3.fromRGB(29, 205, 103) }, 14)
end

-- Rebuild the lock from the state too, so reconnecting does not lose it.
function Raid.lock(layer: Frame, boss: Fighter, target: Fighter?)
	local old = layer:FindFirstChild("ThreatAssessment")
	local name = if target then target.root.Name else ""
	if old and old:GetAttribute("Target") == name then
		return
	end
	if old then
		old:Destroy()
	end
	if not target then
		return
	end
	local art = View.ultimatePieces(boss).reticle
	if not art then
		return
	end
	local badge = FX.image("ThreatAssessment", Kit.sized(art, 0.067), 4, layer)
	badge:SetAttribute("Target", name)
	local root = target.root
	local function follow()
		badge.Position = root.Position - xy(0, target.height + 0.084)
		badge.Visible = target.alive and boss.alive
	end
	follow()
	local moved = root:GetPropertyChangedSignal("Position"):Connect(follow)
	badge.Destroying:Once(function()
		moved:Disconnect()
	end)
	FX.grow(badge, 2.4, 1, 0.28, Enum.EasingStyle.Back)
end

function Raid.cue(layer: Frame, boss: Fighter, what: string, targets: { Fighter }, previous: Fighter?)
	if boss.info.defId ~= "RaidDeceptiveGod" and boss.info.defId ~= "RaidMadRobot" then
		return
	end
	local p = View.ultimatePieces(boss)
	local at = View.center(boss)
	if what == "Fakes" or what == "Swap" then
		if what == "Fakes" then
			table.insert(targets, 1, boss)
		end
		split(layer, boss, targets)
	elseif what == "Snapback" then
		local h = FX.holder(layer, "Snapback", 0.73)
		for i, key in { "rippleLeft", "rippleRight" } do
			local wave = FX.image(key, p[key], 3, h)
			wave.Position = at + xy(if i == 1 then -0.19 else 0.19, 0)
			FX.tween(wave, 0.33, { Position = at })
			FX.fade(wave, 0.14, 0.29)
		end
		FX.pop(h, "Snap", p.rippleStar, at, 0.26, { to = 2.2 })
		Sound.play("ult_cosmic_snap")
	elseif what == "Overload" then
		local h = FX.holder(layer, "Overload", 1.38)
		local center = point(at, boss.height)
		Sound.play("ult_reactor_dome")
		animate(h, p, nil, 1.24, function(draw, t)
			Frames.overload(draw, t, center)
		end)
	elseif what == "Lock" and targets[1] then
		local h = FX.holder(layer, "Scan", 0.63)
		local goal = View.center(targets[1])
		FX.pop(h, "Brackets", p.brackets, goal, 0, { from = 1.6, to = 0.9, time = 0.52 })
		if previous and previous ~= targets[1] then
			local arc = FX.stretch(h, "Reacquire", p.forkBeam, View.center(previous), goal, 0.66, 4)
			FX.fade(arc, 0.15, 0.12)
		end
	elseif what == "Overheat" then
		local h = FX.holder(layer, "Venting", 2.65)
		for i = 0, 7 do
			for _, side in { -1, 1 } do
				FX.after(h, i * 0.285, function()
					local jet = FX.image("Vent", p.vent, 3, h)
					jet.Position = View.center(boss) + xy(side * 0.035, 0)
					jet.Rotation = if side == 1 then 160 else 20
					FX.tween(jet, 0.36, { Position = jet.Position + xy(0.109 * side, -0.068) })
					FX.fade(jet, 0.21, 0.15)
				end)
			end
		end
	elseif what == "Cooled" then
		local h = layer:FindFirstChild("Venting")
		if h then
			h:Destroy()
		end
	end
end
function Raid.bolt(layer: Frame, attacker: Fighter, speed: number, hot: boolean): FX.Piece?
	local id = attacker.info.defId
	if id == "RaidMadRobot" and hot then
		return View.ultimatePieces(attacker).twinBeams
	elseif id == "RaidDeceptiveGod" or id == "RaidDeceptiveFake" then
		local p = View.ultimatePieces(attacker)
		local h = FX.holder(layer, "Scepter", 0.42 / speed)
		local at = View.front(attacker)
		FX.pop(h, "Charge", p.swirl, at, 0, { time = 0.33 / speed, to = 0.7 })
		FX.pop(h, "Orb", p.orb, at, 0, { time = 0.19 / speed, rotation = 180 })
	end
	return nil
end
return Raid
