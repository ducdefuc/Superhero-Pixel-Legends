--!strict
-- Xu Wenxu's Ten Rings Barrage (docs/ORIGIN_BOSS.md): his ten rings leave his arms and rise into a
-- circle over him, glow, and flare white. They fly at the squad in two rows of five, each ring
-- landing one of the ten random hits, and the blue shockwave crescents roll over the squad from
-- his side, landing the hit on every hero (and its Slow).

local FX = require(script.Parent.Parent.FighterScene)
local BossKit = require(script.Parent.BossKit)
local ASPECT = require(script.Parent.Parent.BattleLayout).ASPECT

local TenRingsBarrage = {}

local xy = UDim2.fromScale
local linear = Enum.EasingStyle.Linear

local LIFE = 2.5
local NIGHT = Color3.fromRGB(6, 16, 46)
local BLUE = Color3.fromRGB(64, 170, 255)
local ICE = Color3.fromRGB(190, 232, 255)
local WHITE = Color3.new(1, 1, 1)

-- The server's ten random hits come first, then one for every hero (BattleSim's useSpecial).
local RINGS = 10
local PER_ROW = 5
-- The circle's height, in canvas heights.
local CIRCLE = 0.2
-- When the rows leave the circle (the second one later), and how long one takes to cross.
-- Everything lands by 1.5 s, inside the server's ULTIMATE_GAP (the shockwave reached the back of
-- the squad at 1.82 s before 2026-12-16, after the next cut-in could start).
local ROWS_AT = 0.66
local ROW_GAP = 0.16
local ROW_TIME = 0.32
-- When the shockwave leaves his feet, and how long it takes to cross the squad.
local WAVE_AT = 1.12
local WAVE_TIME = 0.38

-- Moves `label` from `from` to `to` over `duration`, landing each of `stops` (a share of the way
-- and what to do there) as it gets there.
local function cross(
	layer: Frame,
	label: GuiObject,
	from: UDim2,
	to: UDim2,
	duration: number,
	stops: { { share: number, fn: () -> () } }
)
	table.sort(stops, function(a, b)
		return a.share < b.share
	end)
	local upto = 1
	FX.travel(layer, duration, function(progress)
		label.Position = FX.lerp(from, to, progress)
		while stops[upto] and stops[upto].share <= progress do
			stops[upto].fn()
			upto += 1
		end
		if progress >= 1 then
			label:Destroy()
		end
	end)
end

function TenRingsBarrage.play(scene: FX.Scene, _cast: BossKit.Cast)
	local pieces = scene.pieces
	local hits = scene.hits
	local sky = FX.holder(scene.groundLayer, "TenRingsSky", LIFE)
	local front = FX.holder(scene.effectLayer, "TenRingsBarrage", LIFE)
	scene.holdPose(1.4)
	BossKit.wash(sky, NIGHT, 0.6, 1.6)

	local y, _frontX, backX = BossKit.line(scene)
	-- Over his head: his frame reaches about 1.1 of these heights, and the circle is 0.2 tall.
	local crown = scene.onHero(Vector2.new(-0.1, 1.5))
	crown = xy(crown.X.Scale, math.max(crown.Y.Scale, CIRCLE * 0.62))
	local opening = math.min(RINGS, #hits)
	local landed = 0

	-- The impact comes with the last hit to land (the shockwave lands them by place, not in order).
	local function land(index: number)
		local hit = hits[index]
		hit.land()
		landed += 1
		FX.pop(front, "RingHit", BossKit.sized(pieces.slam, hit.spot.height * 0.5), hit.spot.center, 0, {
			from = 0.5,
			time = 0.3,
			zIndex = 6,
		})
		if landed == #hits then
			BossKit.burst(front, hit.spot.center, 0.18, { BLUE, ICE, WHITE }, 12)
			scene.impact(FX.middle(scene.targets))
		end
	end

	-- The ten rings leave his arms for their places on the circle.
	local ring = BossKit.sized(pieces.ring, 0.045)
	local arms = { scene.onHero(Vector2.new(-0.28, 0.55)), scene.onHero(Vector2.new(0.18, 0.55)) }
	local radius = CIRCLE * 0.4
	for j = 1, RINGS do
		local angle = math.rad(j * 36 - 90)
		local place = crown + xy(math.cos(angle) * radius / ASPECT, math.sin(angle) * radius)
		FX.throw(front, "Ring", ring, arms[j % 2 + 1], place, 0.2, j * 0.018, function() end, 300)
	end
	BossKit.hold(front, "RingCircle", BossKit.sized(pieces.ringCircle, CIRCLE), crown, 0.36, 0.2, {
		from = 0.9,
		spin = 20,
		out = 0.05,
	})
	BossKit.hold(front, "GlowCircle", BossKit.sized(pieces.glowCircle, CIRCLE * 1.08), crown, 0.52, 0.16, {
		from = 0.95,
		spin = 15,
		out = 0.05,
	})
	BossKit.hold(front, "BurstCircle", BossKit.sized(pieces.burstCircle, CIRCLE * 1.18), crown, 0.64, 0.18, {
		from = 0.9,
		spin = 10,
		out = 0.08,
	})
	FX.after(front, 0.66, function()
		BossKit.burst(front, crown, 0.2, { WHITE, ICE, BLUE }, 16)
	end)

	-- Two rows of five fly from the circle down through the squad. A ring lands its hit as the row
	-- passes its hero (a hero picked twice takes the second a moment later).
	local row = BossKit.sized(pieces.ringRow, 0.06)
	for number = 1, 2 do
		local first = (number - 1) * PER_ROW + 1
		if first > opening then
			break
		end
		local height = y + (if number == 1 then -0.04 else 0.04)
		local to = xy(backX - 0.14, height)
		local stops = {}
		local seen: { [number]: number } = {}
		for index = first, math.min(first + PER_ROW - 1, opening) do
			local target = hits[index].target
			seen[target] = (seen[target] or 0) + 1
			local share = BossKit.share(crown, to, hits[index].spot.center.X.Scale) + (seen[target] - 1) * 0.06
			table.insert(stops, {
				share = math.min(share, 1),
				fn = function()
					land(index)
				end,
			})
		end
		FX.after(front, ROWS_AT + (number - 1) * ROW_GAP, function()
			local label = FX.image("RingRow", row, 5, front)
			label.Rotation = FX.angle(front, crown, to)
			cross(front, label, crown, to, ROW_TIME, stops)
		end)
	end

	-- The shockwave rolls from his feet over the squad, landing the hit on every hero.
	local feet = scene.home()
	local ground = xy(feet.X.Scale - 0.04, y + 0.02)
	local away = xy(backX - 0.16, y + 0.02)
	local stops = {}
	local height = 0.15
	for index = opening + 1, #hits do
		height = math.max(height, hits[index].spot.height * 0.85)
		table.insert(stops, {
			share = BossKit.share(ground, away, hits[index].spot.center.X.Scale),
			fn = function()
				land(index)
			end,
		})
	end
	local wave = BossKit.sized(pieces.shockwave, height)
	for copy = 1, 2 do
		FX.after(front, WAVE_AT + (copy - 1) * 0.08, function()
			local label = FX.image("Shockwave", wave, 4, front)
			-- The crescents bulge to the right on the sheet: turned round, they roll left.
			label.Rotation = 180
			label.ImageTransparency = if copy == 1 then 0 else 0.4
			if copy == 2 then
				FX.grow(label, 0.8, 0.8, 0)
			end
			FX.tweenLater(WAVE_TIME * 0.7, label, WAVE_TIME * 0.3, { ImageTransparency = 1 }, linear)
			cross(front, label, ground, away, WAVE_TIME, if copy == 1 then stops else {})
		end)
	end
	BossKit.embers(front, FX.lerp(ground, away, 0.5), Vector2.new(0.3, 0.05), 14, { BLUE, ICE }, WAVE_AT)

	-- Lands anything still waiting.
	FX.after(front, WAVE_AT + WAVE_TIME + 0.15, function()
		FX.landAll(scene)
	end)
	FX.after(front, 1.5, scene.heal)
end

return TenRingsBarrage
