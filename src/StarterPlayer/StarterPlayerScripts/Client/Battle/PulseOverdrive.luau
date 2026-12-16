--!strict
-- Shukri's Pulse Overdrive (designed by Codex, batch 6): holding her arms out, the lights in her two
-- panther gauntlets swell in turn inside thin rims that turn and tighten. The lights glide down in
-- mirrored curves and meet between her boots, where a broad purple disc opens on the floor. A low
-- scan light runs from her along the team's feet to the front, and a dim hex tile unfolds under each
-- living hero as it passes. Then every tile lights up together and a three-cell power meter rises
-- over each hero's head, a glint crossing it (the boost goes up, the impact). BattleView keeps the
-- tile and meter on each hero while the boost lasts; a meter flares as its hero deals boosted
-- damage. The scan light fades at the front, her disc shrinks back between her boots and her
-- gauntlets wink out. No damage. Pieces: light, rim, disc, tile, meter, glint, dome, shield.

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

local ASPECT = BattleLayout.ASPECT

-- Her gauntlets in her ultimate pose (her widths across, heights up): the back one, the front one.
local GAUNTLETS = { Vector2.new(-0.75, 0.5), Vector2.new(0.5, 0.5) }
local CHARGE_TIME = 0.36
-- The lights reach her feet and the disc opens; the scan light reaches the front.
local MEET_TIME = 0.63
local SCAN_DONE = 0.98
local BOOST_TIME = 1.02
local CLOSE_TIME = 1.2
local WINK_TIME = 1.62
local DONE_TIME = 1.86
-- Sizes in hero heights (across, up) of the pieces drawn squashed: the scan light, a tile.
local SCAN = Vector2.new(0.62, 0.14)
local TILE = Vector2.new(1.05, 0.23)
-- Where each hero's meter ends up (its heights over its feet; BattleView's meter takes over there),
-- and how far its glint runs either side of the middle.
local METER_UP = 1.24
local GLINT_RUN = 0.27

local PulseOverdrive = {}
PulseOverdrive.noHits = true

-- A point on `spot`, `at` its heights across (forward is plus) and up.
local function onSpot(spot: Spot, at: Vector2): UDim2
	return FighterScene.fromFeet(spot.feet, spot.height, at)
end

-- A size `heights` (across, up) of a fighter `height` tall.
local function sized(heights: Vector2, height: number): UDim2
	return UDim2.fromScale(heights.X * height / ASPECT, heights.Y * height)
end

-- Keep the shield between the moving body and its HP bar. A lighter tint
-- at face height leaves the hero readable through the hex pattern.
local function deployShield(spot: Spot, pieces: { [string]: Piece }, passed: number)
	local root = spot.root
	local dome = pieces.dome
	if not root or not root.Parent or not dome then
		return
	end
	local height = 1.14
	local width = height * spot.height / spot.width * dome.size.X.Scale / dome.size.Y.Scale
	local cover = FighterScene.image("HexDome", dome, 2, root)
	cover.AnchorPoint = Vector2.new(0.5, 1)
	cover.Position = UDim2.fromScale(0.5, 1.02)
	cover.Size = UDim2.fromScale(width, 0)
	cover.ImageTransparency = 0.12
	local glass = Instance.new("UIGradient")
	glass.Rotation = 90
	glass.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.18, 0.49),
		NumberSequenceKeypoint.new(0.49, 0.44),
		NumberSequenceKeypoint.new(0.91, 0.2),
		NumberSequenceKeypoint.new(1, 0),
	})
	glass.Parent = cover
	FighterScene.tween(cover, 0.21, { Size = UDim2.fromScale(width, height) }, Enum.EasingStyle.Back)
	-- Keep the hexes visible after the impact flash clears.
	local untilBoost = BOOST_TIME - passed
	FighterScene.fade(cover, 0.42, untilBoost + 1.15)
	SceneClock.delay(untilBoost + 1.6, cover.Destroy, cover)
	local shield = pieces.shield
	if shield then
		FighterScene.after(cover, untilBoost, function()
			local badge = FighterScene.image("HexShield", shield, 3, root)
			badge.Position = UDim2.fromScale(0.5 + 0.32 * spot.height / (spot.width * ASPECT), 0.53)
			badge.Size = UDim2.fromScale(shield.size.X.Scale / spot.width, shield.size.Y.Scale / spot.height)
			FighterScene.grow(badge, 0.3, 1, 0.18, Enum.EasingStyle.Back)
			FighterScene.fade(badge, 0.27, 0.25)
			SceneClock.delay(0.54, badge.Destroy, badge)
		end)
	end
end

function PulseOverdrive.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "PulseOverdrive", DONE_TIME + 0.2)
	local ground = FighterScene.holder(scene.groundLayer, "PulseOverdriveFloor", DONE_TIME + 0.2)
	local home = scene.home()
	local height = scene.hero.height
	scene.holdPose(WINK_TIME)

	-- The gauntlets: each light swells in turn inside its rim, which turns a quarter and tightens;
	-- then the lights glide down in mirrored curves to meet between her boots.
	local light, rim = pieces.light, pieces.rim
	for number, at in GAUNTLETS do
		local fist = scene.onHero(at)
		local beat = (number - 1) * 0.12
		FighterScene.pop(
			holder,
			"Rim",
			rim,
			fist,
			beat,
			{ from = 1.4, to = 0.8, time = CHARGE_TIME - beat, zIndex = 4 }
		)
		if light then
			FighterScene.after(holder, beat, function()
				-- The frame goes across; the light inside it drops, faster and faster.
				local frame = Instance.new("Frame")
				frame.Name = "GauntletLight"
				frame.BackgroundTransparency = 1
				frame.AnchorPoint = Vector2.new(0.5, 0.5)
				frame.Size = light.size
				frame.Position = fist
				frame.ZIndex = 4
				frame.Parent = holder
				local glow = FighterScene.image("Art", light, 4, frame)
				glow.Position = UDim2.fromScale(0.5, 0.5)
				glow.Size = UDim2.fromScale(1, 1)
				local scale = FighterScene.grow(glow, 0.4, 1.15, 0.14, Enum.EasingStyle.Back)
				FighterScene.tweenLater(0.14, scale, 0.1, { Scale = 0.9 })
				local glide = MEET_TIME - CHARGE_TIME
				local drop = (home.Y.Scale - fist.Y.Scale) / light.size.Y.Scale
				FighterScene.tweenLater(
					CHARGE_TIME - beat,
					frame,
					glide,
					{ Position = UDim2.fromScale(home.X.Scale, fist.Y.Scale) },
					Enum.EasingStyle.Sine
				)
				FighterScene.tweenLater(
					CHARGE_TIME - beat,
					glow,
					glide,
					{ Position = UDim2.fromScale(0.5, 0.5 + drop) },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
				FighterScene.tweenLater(MEET_TIME - beat, glow, 0.1, { ImageTransparency = 1 })
				SceneClock.delay(MEET_TIME - beat + 0.1, frame.Destroy, frame)
			end)
		end
		-- They wink out together at the end.
		FighterScene.pop(
			holder,
			"Wink",
			light,
			fist,
			WINK_TIME - 0.12,
			{ from = 0.6, to = 0.2, time = 0.2, zIndex = 4 }
		)
	end

	-- Her disc opens between her boots, holds, and shrinks back there.
	local disc = pieces.disc
	if disc then
		FighterScene.after(ground, MEET_TIME, function()
			local label = FighterScene.image("Disc", disc, 1, ground)
			label.Position = home
			local scale = FighterScene.grow(label, 0.15, 1, 0.16, Enum.EasingStyle.Back)
			FighterScene.tweenLater(
				CLOSE_TIME - MEET_TIME,
				scale,
				WINK_TIME - CLOSE_TIME,
				{ Scale = 0.1 },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			FighterScene.tweenLater(WINK_TIME - MEET_TIME - 0.1, label, 0.15, { ImageTransparency = 1 })
			SceneClock.delay(WINK_TIME - MEET_TIME + 0.1, label.Destroy, label)
		end)
	end

	-- The scan light runs from her to the front hero's feet, unfolding a dim tile under each hero.
	local team = FighterScene.living(scene)
	table.sort(team, function(a: Spot, b: Spot)
		return a.feet.X.Scale < b.feet.X.Scale
	end)
	local frontFeet = team[#team].feet
	local span = math.max(frontFeet.X.Scale - home.X.Scale, 0.001)
	if light then
		FighterScene.after(ground, MEET_TIME, function()
			local scan = FighterScene.image("Scan", light, 2, ground)
			scan.Size = sized(SCAN, height)
			scan.Position = home
			scan.ImageTransparency = 0.25
			FighterScene.tween(scan, SCAN_DONE - MEET_TIME, { Position = frontFeet }, Enum.EasingStyle.Linear)
			FighterScene.tweenLater(
				CLOSE_TIME - MEET_TIME,
				scan,
				DONE_TIME - CLOSE_TIME,
				{ ImageTransparency = 1, Size = sized(SCAN * 0.4, height) }
			)
			SceneClock.delay(DONE_TIME - MEET_TIME, scan.Destroy, scan)
		end)
	end
	local tile = pieces.tile
	for _, spot in team do
		local passed = MEET_TIME + (SCAN_DONE - MEET_TIME) * math.clamp((spot.feet.X.Scale - home.X.Scale) / span, 0, 1)
		FighterScene.after(holder, passed, function()
			deployShield(spot, pieces, passed)
		end)
		if tile then
			FighterScene.after(ground, passed, function()
				local label = FighterScene.image("Tile", tile, 2, ground)
				label.Position = spot.feet
				label.Size = UDim2.fromScale(0, sized(TILE, spot.height).Y.Scale)
				label.ImageTransparency = 0.6
				FighterScene.tween(label, 0.12, { Size = sized(TILE, spot.height) }, Enum.EasingStyle.Back)
				-- Lit at the boost (BattleView's tile takes over), then gone under it.
				FighterScene.tweenLater(BOOST_TIME - passed, label, 0.08, { ImageTransparency = 0 })
				FighterScene.tweenLater(BOOST_TIME - passed + 0.1, label, 0.2, { ImageTransparency = 1 })
				SceneClock.delay(BOOST_TIME - passed + 0.3, label.Destroy, label)
			end)
		end
	end

	-- The boost: every tile lights, the meters rise (BattleView) and a glint crosses each one.
	FighterScene.after(holder, BOOST_TIME, function()
		scene.heal()
		scene.impact(FighterScene.middle(team))
	end)
	local glint = pieces.glint
	if glint then
		for _, spot in team do
			local meter = onSpot(spot, Vector2.new(0, METER_UP))
			local run = GLINT_RUN * spot.height / ASPECT
			FighterScene.throw(
				holder,
				"MeterGlint",
				glint,
				meter + UDim2.fromScale(run, 0),
				meter - UDim2.fromScale(run, 0),
				0.18,
				BOOST_TIME + 0.12,
				function() end,
				90
			)
		end
	end
end

return PulseOverdrive
