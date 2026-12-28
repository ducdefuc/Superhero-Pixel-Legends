--!strict
-- The Above All. Pillars of Creation tracks each marked hero through a dash.
-- Final Judgement is a separate, server-timed charge. It can overlap a cast.
local FX = require(script.Parent.Parent.FighterScene)
local Kit = require(script.Parent.BossKit)
local View = require(script.Parent.Parent.FighterView)
local Sound = require(script.Parent.Parent.Parent.Audio.SoundPlayer)
local ASPECT = require(script.Parent.Parent.BattleLayout).ASPECT
local Art =
	require(game:GetService("ReplicatedStorage").Features.Sprites.SpriteSheets).enemies.TheAboveAll.ultimateEffects
local Pillars = {}
local xy = UDim2.fromScale
local linear = Enum.EasingStyle.Linear
local gold =
	{ Color3.fromRGB(255, 132, 22), Color3.fromRGB(255, 202, 45), Color3.fromRGB(255, 241, 141), Color3.new(1, 1, 1) }
local LIFE = 2.24
local LOCK = 0.73
local STRIKE = 1.04
type Pieces = { [string]: FX.Piece }

-- The rings converge from opposite directions and travel with the hero.
local function aim(front: Frame, spot: FX.Spot, p: Pieces, delay: number)
	local carrier = Kit.follow(front, spot, STRIKE + 0.12)
	carrier.Name = "Lock"
	local at = xy(0.5, 0.5)
	local target = FX.image("Reticle", Kit.sized(p.target, 0.177), 3, carrier)
	target.Position = at
	target.ImageTransparency = 1
	local rune = FX.image("Rune", Kit.sized(p.runeTarget, 0.268), 2, carrier)
	rune.Position = at
	rune.ImageTransparency = 1
	FX.after(front, delay, function()
		local duration = LOCK - delay
		target.ImageTransparency = 0
		FX.grow(target, 1.48, 0.87, duration, Enum.EasingStyle.Quart)
		FX.tween(target, duration, { Rotation = 180 }, Enum.EasingStyle.Quad)
		rune.ImageTransparency = 0.24
		FX.grow(rune, 0.08, 0.95, duration)
		FX.tween(rune, duration, { Rotation = -135 }, linear)
	end)
	FX.after(front, LOCK, function()
		target.Image = p.targetRed.image
		FX.fade(target, 0.14, 0.14)
		FX.fade(rune, 0.14, 0.055)
	end)
end

-- The three original column paintings build up from the floor. Lock the
-- position only at contact, so the hero can keep moving during the wind-up.
local function rise(scene: FX.Scene, front: Frame, sky: Frame, index: number, spot: FX.Spot, delay: number)
	local p = scene.pieces
	local base = FX.image("Seal", Kit.sized(p.halo, 0.105), 3, sky)
	FX.travel(sky, delay, function(u)
		base.Position = Kit.center(spot) + xy(0, spot.height * 0.5)
		base.ImageTransparency = 1 - u
	end)
	FX.fade(base, 0.3, delay + 0.36)
	FX.after(front, delay, function()
		local center = Kit.center(spot)
		local feet = center + xy(0, spot.height * 0.5)
		local column = FX.image("Creation", Kit.sized(p.pillarSmall, 0.19), 4, front)
		column.AnchorPoint = Vector2.new(0.5, 1)
		column.Position = feet
		local height = math.min(0.62, feet.Y.Scale - 0.125)
		FX.travel(column, 0.235, function(u)
			local part = if u < 0.24 then p.pillarSmall elseif u < 0.54 then p.pillarMid else p.pillarLarge
			column.Image = part.image
			local width = (0.045 + 0.078 * math.sin(math.pi * u * 0.75)) / ASPECT
			column.Size = xy(width, 0.042 + height * (1 - (1 - u) ^ 2))
		end)
		FX.fade(column, 0.35, 0.29)
		FX.tweenLater(
			0.3,
			column,
			0.33,
			{ Size = xy(0.004, height * 1.12) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		FX.pop(sky, "Floor", Kit.sized(p.halo, 0.171), feet, 0, { from = 0.11, time = 0.68 })
		Kit.burst(front, feet, 0.176, gold, 13)
		Kit.embers(front, feet - xy(0, 0.125), Vector2.new(0.136, 0.17), 10, gold, 0)
		FX.after(front, 0.052, function()
			for _, hit in FX.hitsOn(scene, index) do
				hit.land()
			end
			scene.knockBack(index, 0.21)
		end)
	end)
end

function Pillars.play(scene: FX.Scene, cast: Kit.Cast)
	local sky = FX.holder(scene.groundLayer, "Firmament", LIFE)
	local front = FX.holder(scene.effectLayer, "PillarsOfCreation", LIFE)
	local p = scene.pieces
	scene.holdPose(1.43)
	Kit.wash(sky, Color3.fromRGB(26, 7, 30), 0.84, 1.57)
	-- The light builds in the palms, then the seals race across the team.
	local feet = scene.home()
	local crown = feet - xy(0, scene.hero.height * 0.73)
	Kit.hold(
		sky,
		"Corona",
		Kit.sized(p.sunBurst, if cast.awakened then 0.525 else 0.437),
		crown,
		0,
		1.55,
		{ from = 0.05, spin = 72, out = 0.42 }
	)
	for _, sign in { -1, 1 } do
		local palm = scene.onHero(Vector2.new(0.58 * sign, 0.61))
		Kit.hold(front, "Light", Kit.sized(p.target, 0.092), palm, 0, 1.17, { from = 0.05, spin = sign * 175 })
		Kit.embers(sky, palm, Vector2.new(0.12, 0.115), 12, gold, 0)
	end
	local _, near, far = Kit.line(scene)
	for i, spot in scene.targets do
		local share = if near - far < 0.001 then 0 else (near - spot.center.X.Scale) / (near - far)
		aim(front, spot, p, 0.06 + 0.175 * share)
		rise(scene, front, sky, i, spot, STRIKE + 0.162 * share)
	end
	FX.after(front, LOCK, function()
		Sound.play("ult_arm_lock", { pitch = 1.22, volume = 0.77 })
		Kit.burst(front, crown, 0.245, gold, 19)
	end)
	FX.after(front, 1.303, function()
		scene.impact(FX.middle(scene.targets))
		scene.heal()
	end)
end

-- One arrow reaches its primary target first. Fan the painted triple bolt
-- out from the contact point, using a row of that image for each split ray.
function Pillars.split(layer: Frame, from: UDim2, art: FX.Piece, flight: number)
	local front = FX.holder(layer, "PrismLight", flight + 0.37)
	FX.after(front, flight, function()
		local flash = FX.image("Split", Kit.sized(art, 0.115), 4, front)
		flash.Position = from
		flash.Rotation = 180
		FX.grow(flash, 0.17, 1, 0.09)
		FX.fade(flash, 0.14, 0.062)
		Kit.burst(front, from, 0.113, gold, 8)
	end)
end

function Pillars.ray(
	layer: Frame,
	from: UDim2,
	target: View.FighterView,
	art: FX.Piece,
	flight: number,
	index: number,
	land: () -> ()
)
	local duration = math.max(0.09, flight * 0.88)
	local front = FX.holder(layer, "PrismRay", flight + duration + 0.31)
	FX.after(front, flight, function()
		local bolt = FX.image("Bolt", art, 4, front)
		local source = Art.split
		local row = source.size.Y / 3
		bolt.ImageRectSize = Vector2.new(source.size.X, row)
		bolt.ImageRectOffset = Vector2.new(0, (index - 1) * row)
		bolt.Size = xy(art.size.X.Scale * 1.7, art.size.Y.Scale * 1.7 / 3)
		local side = if index == 1 then -1 else 1
		FX.travel(bolt, duration, function(u)
			local dest = View.center(target)
			local offset = 0.07 * side * math.sin(math.pi * u)
			local pos = FX.lerp(from, dest, u) + xy(0, offset)
			bolt.Position = pos
			bolt.Rotation = FX.angle(front, from, dest + xy(0, side * 0.22 * math.cos(math.pi * u)))
			if u >= 1 then
				bolt.Visible = false
				Kit.burst(front, dest, 0.117, gold, 9)
				land()
			end
		end)
	end)
end

-- The charge persists until the server closes the meter, including while
-- paused or during another cut-in. It can also start from a mid-fight snapshot.
function Pillars.charge(layer: Frame, boss: View.FighterView, fill: number)
	local sky = layer:FindFirstChild("FinalJudgement") :: Frame?
	if sky then
		local dial = sky:FindFirstChild("Dial") :: ImageLabel
		dial.ImageTransparency = 0.66 - 0.52 * fill
		return
	end
	local p = View.ultimatePieces(boss)
	local feet = View.feet(boss)
	local raised = feet - xy(0, 0.073)
	local at = raised - xy(0, boss.height * 0.52)
	local holder = Instance.new("Frame")
	holder.Name = "FinalJudgement"
	holder.Size = xy(1, 1)
	holder.BackgroundTransparency = 1
	holder:SetAttribute("Rest", feet)
	holder.Parent = layer
	FX.tween(boss.root, 0.58, { Position = raised }, Enum.EasingStyle.Sine)
	local shade = FX.shade(holder, Color3.fromRGB(20, 20, 30))
	shade.Size = xy(4, 1)
	shade.Position = xy(-1.5, 0)
	FX.tween(shade, 0.4, { BackgroundTransparency = 0.55 })
	local sun = FX.image("Sun", Kit.sized(p.sunBurst, 0.488), 3, holder)
	sun.Position = at
	FX.grow(sun, 0.03, 1, 0.64, Enum.EasingStyle.Back)
	FX.tween(sun, 12, { Rotation = 260 }, linear)
	local dial = FX.image("Dial", Kit.sized(p.runeTarget, 0.34), 4, holder)
	dial.Position = at
	dial.ImageTransparency = 0.66 - 0.52 * fill
	FX.tween(dial, 12, { Rotation = -305 }, linear)
	local light = FX.image("Hover", Kit.sized(p.halo, 0.112), 2, holder)
	light.Position = feet
	FX.grow(light, 0.1, 1, 0.51)
	Kit.embers(holder, at, Vector2.new(0.246, 0.204), 26, gold, 0)
end

-- Keep the source artwork intact until the break. Then separate its cells
-- along radial paths with a downward acceleration and individual spins.
local function shatter(front: Frame, p: Pieces, at: UDim2)
	local piece = Kit.sized(p.crackedSphere, 0.332)
	local sphere = FX.image("Sphere", piece, 4, front)
	sphere.Position = at
	FX.grow(sphere, 0.25, 1, 0.19, Enum.EasingStyle.Back)
	FX.after(front, 0.24, function()
		sphere:Destroy()
		Sound.play("ult_cosmic_snap", { pitch = 1.16 })
		Kit.burst(front, at, 0.33, gold, 25)
		local size = Art.crackedSphere.size
		local cols, rows = 5, 4
		for i = 0, cols * rows - 1 do
			local col, row = i % cols, i // cols
			local x, y = (col + 0.5) / cols - 0.5, (row + 0.5) / rows - 0.5
			local tile = FX.image("Shard", piece, 4, front)
			local offset = Vector2.new(math.floor(col * size.X / cols), math.floor(row * size.Y / rows))
			tile.ImageRectOffset = offset
			tile.ImageRectSize = Vector2.new(
				math.floor((col + 1) * size.X / cols),
				math.floor((row + 1) * size.Y / rows)
			) - offset
			tile.Size = xy(piece.size.X.Scale / cols, piece.size.Y.Scale / rows)
			local start = at + xy(x * piece.size.X.Scale, y * piece.size.Y.Scale)
			local angle = math.atan2(y, x) + 0.13 * math.cos(i * 3)
			local distance = 0.17 + 0.113 * ((i * 0.618) % 1)
			FX.travel(tile, 0.62, function(u)
				local r = distance * (1 - (1 - u) ^ 2)
				tile.Position = start + xy(r * math.cos(angle) / ASPECT, r * math.sin(angle) + 0.27 * u * u)
				tile.Rotation = (if i % 2 == 0 then 1 else -1) * (85 + 13 * (i % 9)) * u
				tile.ImageTransparency = u * u
			end)
		end
	end)
end

function Pillars.close(layer: Frame, front: Frame, boss: View.FighterView, broken: boolean)
	local charge = layer:FindFirstChild("FinalJudgement")
	if not charge then
		return
	end
	local rest = charge:GetAttribute("Rest")
	charge:Destroy()
	if broken then
		shatter(FX.holder(front, "JudgementBroken", 1.14), View.ultimatePieces(boss), View.center(boss))
	end
	FX.tween(boss.root, 0.36, { Position = rest }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
end

-- An unbroken judgement strikes from above, the reverse of the regular
-- ultimate. The server supplies contacts for each actual victim or shield.
function Pillars.fall(scene: FX.Scene)
	local front = FX.holder(scene.effectLayer, "JudgementFalls", 1.48)
	local sky = FX.holder(scene.groundLayer, "JudgementSky", 1.48)
	local p = scene.pieces
	Kit.wash(sky, Color3.fromRGB(58, 34, 10), 0.79, 0.85)
	scene.holdPose(0.71)
	for i, spot in scene.targets do
		local column = FX.image("FallingLight", Kit.sized(p.pillarLarge, 0.765), 3, front)
		column.AnchorPoint = Vector2.new(0.5, 1)
		column.Size = xy(0.093, 0.83)
		FX.travel(column, 0.335, function(u)
			local at = Kit.center(spot)
			local feet = at + xy(0, spot.height * 0.5)
			column.Position = xy(feet.X.Scale, feet.Y.Scale * u * u)
			if u >= 1 then
				for _, hit in FX.hitsOn(scene, i) do
					hit.land()
				end
				FX.pop(
					front,
					"Silhouette",
					Kit.sized(p.figure, spot.height * 1.25),
					feet,
					0,
					{ anchor = Vector2.new(0.5, 1), from = 0.85, time = 0.51, zIndex = 7 }
				)
				FX.pop(sky, "Floor", Kit.sized(p.halo, 0.198), feet, 0, { from = 0.14, time = 0.68 })
				Kit.burst(front, feet, 0.24, gold, 16)
				FX.fade(column, 0.32, 0.09)
				FX.tweenLater(0.09, column, 0.32, { Size = xy(0.002, 0.88) })
			end
		end)
	end
	FX.after(front, 0.395, function()
		scene.heal()
		scene.impact(FX.middle(scene.targets))
	end)
end

return Pillars
