--!strict
-- The last two raid bosses. Dominion has held contacts like other ultimates.
-- Ruin and Retort each have a server warning and a separate impact event.
local TweenService = game:GetService("TweenService")
local FX = require(script.Parent.Parent.FighterScene)
local View = require(script.Parent.Parent.FighterView)
local Kit = require(script.Parent.BossKit)
local Raid = require(script.Parent.RaidScenes)
local F = require(script.Parent.RaidFinaleFrames)
local Frames = require(script.Parent.RaidFrames)
local Sound = require(script.Parent.Parent.Parent.Audio.SoundPlayer)
local SceneClock = require(script.Parent.Parent.SceneClock)
local stones = require(game:GetService("ReplicatedStorage").Features.Raids.RaidsConfig).KITS.STONES
type Fighter = View.FighterView
type Point = Frames.Point
local xy = UDim2.fromScale
local Finale = {}
local function center(v: Fighter): Point
	return Raid.point(View.center(v), v.height)
end
local function remove(layer: Instance, name: string)
	local old = layer:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end
local function persistent(layer: Frame, name: string): Frame
	remove(layer, name)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Size = xy(1, 1)
	frame.BackgroundTransparency = 1
	frame.Parent = layer
	return frame
end
local function spin(label: ImageLabel, seconds: number)
	TweenService:Create(
		label,
		SceneClock.tweenInfo(seconds, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
		{ Rotation = 360 }
	):Play()
end
local function ringPoint(team: { Point }): Point
	local field = F.field(team)
	return { x = math.max(256, (field.front + field.back) / 2), y = math.max(365, field.floor - 384), h = 417 }
end

-- Runs inside the cast's SceneClock (BattleView), so its times are written at 1x.
function Finale.charge(layer: Frame, boss: Fighter, fighters: { [number]: Fighter })
	local team: { Point } = {}
	for _, v in fighters do
		if v.info.side == "Hero" and v.alive and v.root.Visible then
			table.insert(team, center(v))
		end
	end
	local ring = ringPoint(team)
	local holder = persistent(layer, "StonesOfRuin")
	holder:SetAttribute("RingX", ring.x)
	holder:SetAttribute("RingY", ring.y)
	local b = center(boss)
	View.ultimatePose(boss, 1.08)
	Sound.playUltimateCast(boss.info.defId)
	Raid.animate(holder, View.ultimatePieces(boss), nil, nil, function(draw, t)
		F.charge(draw, t, b, ring, stones)
	end)
end

local function ruin(layer: Frame, boss: Fighter, group: { Fighter })
	local heroes: { Point } = {}
	for _, v in group do
		table.insert(heroes, center(v))
	end
	local ring = ringPoint(heroes)
	local warning = layer:FindFirstChild("StonesOfRuin")
	if warning then
		ring.x, ring.y = warning:GetAttribute("RingX"), warning:GetAttribute("RingY")
		warning:Destroy()
	end
	local h = FX.holder(layer, "RuinNova", 0.78)
	Raid.animate(h, View.ultimatePieces(boss), nil, 0.63, function(draw, t)
		F.ruin(draw, t, ring, heroes)
	end)
end

-- The shards use the idle atlas cell (including transparent margins), not
-- the whole atlas. Rounding both edges avoids gaps on odd-sized cells.
local function dust(layer: Frame, v: Fighter, pieces: { [string]: FX.Piece }, back: boolean)
	local name = "SnapDust" .. v.info.id
	local old = layer:FindFirstChild(name)
	local elapsed = if old and back
		then math.clamp((os.clock() - old:GetAttribute("Start")) * SceneClock.rate(), 0, 1.24)
		else 1.24
	if old then
		old:Destroy()
	end
	local pose = View.poseImage(v, "Idle")
	if not pose then
		v.root.Visible = back
		return
	end
	-- On an early return reverse from the current scatter, even if the
	-- party lost its last standing hero in the same server step.
	local duration = if back then math.max(0.06, elapsed * 0.36) else 1.24
	local h = FX.holder(layer, name, duration + 0.15)
	h:SetAttribute("Start", os.clock())
	local at = center(v)
	local b = pose.rectSize
	local scale = at.h / (if v.art then v.art.bodySize.Y else math.abs(b.Y))
	local feet = at.y + at.h / 2
	local tiles = {}
	for row = 1, F.rows do
		for col = 1, F.columns do
			local left, right = math.round((col - 1) * b.X / F.columns), math.round(col * b.X / F.columns)
			local top, bottom = math.round((row - 1) * b.Y / F.rows), math.round(row * b.Y / F.rows)
			local tile = FX.image("Fragment", pose, 5, h)
			tile.ImageRectOffset = pose.rectOffset + Vector2.new(left, top)
			tile.ImageRectSize = Vector2.new(right - left, bottom - top)
			tile.Size = xy(math.abs(right - left) * scale / 1920, (bottom - top) * scale / 1080)
			local x = at.x + (math.abs(left + right) - math.abs(b.X)) * 0.5 * scale
			local y = feet + ((top + bottom) * 0.5 - b.Y) * scale
			table.insert(tiles, { tile = tile, col = col, row = row, x = x, y = y })
		end
	end
	v.root.Visible = false
	local function restore()
		if back and v.root.Parent and v.alive and not v.dying then
			v.root.Visible = true
		end
	end
	h.Destroying:Once(restore)
	Raid.animate(h, pieces, nil, duration, function(draw, t)
		local s = if back then elapsed * (1 - t / duration) else t
		for _, part in tiles do
			local dx, dy, angle, alpha = F.tile(s, part.col, part.row)
			local tile = part.tile
			tile.Position = xy((part.x + dx) / 1920, (part.y + dy) / 1080)
			tile.Rotation = angle
			tile.ImageTransparency = 1 - alpha
		end
		F.dust(draw, s, at)
		if back and t >= duration then
			h.Visible = false
			restore()
		end
	end)
end

local function snap(layer: Frame, boss: Fighter, group: { Fighter }, back: boolean)
	local pieces = View.ultimatePieces(boss)
	if not back then
		View.ultimatePose(boss, 0.94)
		local h = FX.holder(layer, "TheSnap", 0.84)
		local white = FX.shade(h, Color3.new(1, 1, 1))
		white.ZIndex = 10
		FX.after(h, 0.22, function()
			Sound.play("ult_cosmic_snap")
			white.BackgroundTransparency = 0.11
			FX.tween(white, 0.31, { BackgroundTransparency = 1 })
		end)
		local b = center(boss)
		Raid.animate(h, pieces, nil, 0.68, function(draw, t)
			F.snap(draw, t, b)
		end)
	else
		Sound.play("ult_time_tick")
	end
	for _, v in group do
		dust(layer, v, pieces, back)
	end
end

-- Rebuilt from raid state after loading into an ongoing fight.
function Finale.stone(boss: Fighter, index: number)
	local key = stones[index]
	if not key then
		return
	end
	local name = "NextStone"
	local old = boss.body:FindFirstChild(name)
	if old and old:GetAttribute("Stone") == key then
		return
	end
	local art = View.ultimatePieces(boss)["stone" .. key]
	if not art then
		return
	end
	remove(boss.body, name)
	local jewel = FX.image(name, art, 5, boss.body)
	jewel:SetAttribute("Stone", key)
	-- The gauntlet is lowered between shots. Image and offset can each
	-- change independently as the pose crosses an atlas page boundary.
	local function follow()
		local indexShown = boss.shownFrame
		jewel.Visible = indexShown ~= 6
		jewel.Position = if indexShown == 3
			then xy(0.05, 0.4)
			elseif indexShown == 4 then xy(0.08, 0.38)
			elseif indexShown == 5 then xy(0.14, 0.46)
			elseif indexShown == 2 then xy(0.1, 0.57)
			else xy(0.086, 0.66)
	end
	follow()
	local sprite = boss.sprite
	if sprite then
		local image = sprite:GetPropertyChangedSignal("Image"):Connect(follow)
		local offset = sprite:GetPropertyChangedSignal("ImageRectOffset"):Connect(follow)
		jewel.Destroying:Once(function()
			image:Disconnect()
			offset:Disconnect()
		end)
	end
	jewel.Size = xy(0.16, 0.129)
	TweenService:Create(
		jewel,
		SceneClock.tweenInfo(0.43, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ ImageTransparency = 0.54 }
	):Play()
end
local colors = {
	Power = Color3.fromRGB(209, 91, 255),
	Space = Color3.fromRGB(75, 166, 255),
	Reality = Color3.fromRGB(255, 66, 79),
	Soul = Color3.fromRGB(255, 156, 58),
	Time = Color3.fromRGB(75, 255, 124),
	Mind = Color3.fromRGB(255, 235, 83),
}
local function throwStone(layer: Frame, boss: Fighter, target: Fighter, key: string, flight: number)
	local art = View.ultimatePieces(boss)
	local piece = art["stone" .. key]
	if not piece then
		return
	end
	local h = FX.holder(layer, "Stone" .. key, flight + 0.57)
	local at = View.center(target)
	FX.throw(h, "Stone", Kit.sized(piece, 0.055), View.front(boss), at, flight, 0, function()
		if not h.Parent then
			return
		end
		local flare = FX.image("Color", Kit.sized(art.spark, 0.148), 5, h)
		flare.Position = at
		flare.ImageColor3 = colors[key]
		FX.grow(flare, 0.45, 1.6, 0.18)
		FX.fade(flare, 0.22, 0.11)
		Kit.burst(h, at, 0.158, { colors[key], Color3.new(1, 1, 1) }, 12)
	end, 270)
end

function Finale.dominion(scene: FX.Scene, cast: Kit.Cast)
	local pieces = scene.pieces
	local stage = FX.holder(scene.effectLayer, "DoomDominion", 2.13)
	local floor = FX.holder(scene.groundLayer, "DominionField", 2.13)
	Kit.wash(floor, Color3.fromRGB(3, 29, 25), 0.8, 1.39)
	scene.holdPose(1.6)
	local b = Raid.point(scene.hero.center, scene.hero.height)
	if cast.awakened then
		b.y -= b.h * 0.25
	end
	local heroes: { Point } = {}
	for _, spot in scene.targets do
		table.insert(heroes, Raid.point(Kit.center(spot), spot.height))
	end
	local field = F.field(heroes)
	local landed: { [number]: boolean } = {}
	local played = false
	Raid.animate(stage, pieces, nil, 1.94, function(draw, t)
		-- Let returning attackers settle before the first pillar ignites.
		for i, spot in scene.targets do
			if not landed[i] then
				local now = Kit.center(spot)
				heroes[i].x, heroes[i].y = now.X.Scale * 1920, now.Y.Scale * 1080
			end
		end
		if t < 0.58 then
			field = F.field(heroes)
		end
		F.dominion(draw, t, b, heroes, field, cast.awakened)
		for i, p in heroes do
			if not landed[i] and t >= F.contact(field, p) then
				landed[i] = true
				for _, hit in scene.hits do
					if hit.target == i then
						hit.land()
					end
				end
				scene.knockBack(i, 0.19)
				if not played then
					played = true
					scene.impact(xy(p.x / 1920, p.y / 1080))
				end
			end
		end
	end, floor)
end

function Finale.crown(ground: Frame, boss: Fighter)
	if ground:FindFirstChild("DoomCrown") then
		return
	end
	local h = persistent(ground, "DoomCrown")
	local art = View.ultimatePieces(boss)
	local crown = FX.image("Crown", Kit.sized(art.crown, 0.32), 2, h)
	local rune = FX.image("Rune", Kit.sized(art.runeCircle, 0.236), 1, h)
	spin(rune, 3.8)
	local function follow()
		crown.Position = View.feet(boss) - xy(0, 0.086)
		rune.Position = View.feet(boss) - xy(0, 0.045)
	end
	follow()
	local moved = boss.root:GetPropertyChangedSignal("Position"):Connect(follow)
	h.Destroying:Once(function()
		moved:Disconnect()
	end)
	FX.grow(crown, 0.05, 1, 0.49, Enum.EasingStyle.Back)
	-- Position is reserved for lunges and knockback.
	FX.tween(boss.body, 0.51, { AnchorPoint = Vector2.new(0, 0.25) })
end

local function retort(ground: Frame, layer: Frame, boss: Fighter, v: Fighter, strike: boolean)
	local name = "DoomRetort" .. v.info.id
	local p = View.ultimatePieces(boss)
	remove(ground, name)
	if not strike then
		local h = persistent(ground, name)
		local rune = FX.image("Rune", Kit.sized(p.runeSmall, 0.154), 3, h)
		spin(rune, 1.6)
		FX.grow(rune, 0.12, 1, 0.26)
		local function follow()
			rune.Position = View.feet(v)
		end
		follow()
		local moved = v.root:GetPropertyChangedSignal("Position"):Connect(follow)
		h.Destroying:Once(function()
			moved:Disconnect()
		end)
		return
	end
	local h = FX.holder(layer, "RetortPillar", 0.72)
	local at = View.feet(v)
	FX.pop(
		h,
		"Lightning",
		Kit.sized(p.pillarA, 0.6),
		at,
		0,
		{ anchor = Vector2.new(0.5, 1), from = 1.1, to = 1, time = 0.39 }
	)
	FX.pop(h, "Seal", p.sigilBurst, View.center(v), 0, { time = 0.57, to = 1.15 })
	Sound.play("ult_thunder_bolt")
end

function Finale.cue(
	ground: Frame,
	layer: Frame,
	boss: Fighter,
	what: string,
	group: { Fighter },
	name: string?,
	flight: number
)
	if what == "Ruin" then
		ruin(layer, boss, group)
	elseif what == "Stone" and name and group[1] then
		throwStone(layer, boss, group[1], name, flight)
	elseif what == "Snap" or what == "DustBack" then
		snap(layer, boss, group, what == "DustBack")
	elseif what == "Unleashed" then
		Finale.crown(ground, boss)
		View.ultimatePose(boss, 1.2)
		Sound.play("ult_electric_chain")
		local h = FX.holder(layer, "DoomUnleashed", 1.33)
		local b = center(boss)
		Raid.animate(h, View.ultimatePieces(boss), nil, 1.17, function(draw, t)
			F.unleashed(draw, t, b)
		end)
	elseif (what == "Retort" or what == "Pillar") and group[1] then
		retort(ground, layer, boss, group[1], what == "Pillar")
	end
end

function Finale.clear(ground: Frame, layer: Frame)
	remove(layer, "StonesOfRuin")
	remove(ground, "DoomCrown")
	for _, child in ground:GetChildren() do
		if string.sub(child.Name, 1, 10) == "DoomRetort" then
			child:Destroy()
		end
	end
end
return Finale
