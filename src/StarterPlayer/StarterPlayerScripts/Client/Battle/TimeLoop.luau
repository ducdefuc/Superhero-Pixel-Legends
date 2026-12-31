--!strict
-- Sorcerer Hero's Time Loop: a golden portal opens behind him and a spinning mandala of time hangs
-- over his raised hand; then on each restored hero a green ring winds backwards, a
-- big golden star glows behind the hero and twinkles in front of it, and little stars rise off it,
-- as the heals and revivals show. He stays in his place. Pieces: portal, mandala, sigil, ring,
-- glow, burst, sparkle.

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SkinLooks = require(script.Parent.SkinLooks)

type Scene = FighterScene.Scene

local CAST_TIME = 0.25
-- Seconds between one hero's ring and the next.
local RING_GAP = 0.04
local POSE_TIME = 1.4
-- How see-through the star glowing behind each hero starts (0 is solid).
local GLOW_TRANSPARENCY = 0.35
-- Little stars rising off each hero: how many, and how far they rise in hero heights.
local SPARKLES = 3
local SPARKLE_RISE = 0.32
-- His raised hand in his ultimate pose.
local HAND = Vector2.new(0.3, 1.05)

local TimeLoop = {}
TimeLoop.noHits = true

function TimeLoop.play(scene: Scene)
	local pieces = scene.pieces
	local hand = scene.onHero(SkinLooks.point(scene, "hand", HAND))
	local holder = FighterScene.holder(scene.effectLayer, "TimeLoop", 2.5)
	local behind = FighterScene.holder(scene.groundLayer, "TimeLoopPortal", 2)
	local random = Random.new()
	scene.holdPose(POSE_TIME)
	FighterScene.pop(behind, "Portal", pieces.portal, scene.hero.center, 0, { from = 0.2, to = 1.1, time = 1.1 })
	local mandala = pieces.mandala
	if mandala then
		local label = FighterScene.image("Mandala", mandala, 4, holder)
		label.Position = hand
		FighterScene.grow(label, 0.3, 1.3, 0.2, Enum.EasingStyle.Back)
		FighterScene.tween(label, 0.9, { Rotation = -360 }, Enum.EasingStyle.Linear)
		FighterScene.fade(label, 0.3, 0.6)
	end
	FighterScene.pop(holder, "Sigil", pieces.sigil, hand, 0.1, { from = 0.3, to = 1, time = 0.5, zIndex = 5 })
	local team = FighterScene.living(scene)
	for index, spot in team do
		local delay = CAST_TIME + (index - 1) * RING_GAP
		local ring = pieces.ring
		if ring then
			FighterScene.after(holder, delay, function()
				-- Keep the ring on the moving hero, below its overhead while the bar refills.
				local root = spot.root
				if not root or not root.Parent then
					return
				end
				local label = FighterScene.image("Ring", ring, 3, root)
				label.ImageColor3 = SkinLooks.tint(scene, Color3.fromRGB(48, 255, 115))
				label.Position = UDim2.fromScale(0.5, 0.5)
				label.Size = UDim2.fromScale(spot.height * ring.size.X.Scale / (spot.width * ring.size.Y.Scale), 1)
				SceneClock.delay(0.77, label.Destroy, label)
				FighterScene.grow(label, 1.3, 0.86, 0.68)
				FighterScene.tween(label, 0.68, { Rotation = -360 }, Enum.EasingStyle.Linear)
				FighterScene.fade(label, 0.25, 0.47)
			end)
		end
		-- A big star glowing behind the hero, turning slowly as it fades.
		local glow = pieces.glow
		if glow then
			FighterScene.after(behind, delay + 0.1, function()
				local light = FighterScene.image("Glow", glow, 2, behind)
				light.Position = spot.center
				light.ImageTransparency = GLOW_TRANSPARENCY
				FighterScene.grow(light, 0.2, 1, 0.25, Enum.EasingStyle.Back)
				FighterScene.tween(light, 0.9, { Rotation = 45 }, Enum.EasingStyle.Linear)
				FighterScene.fade(light, 0.45, 0.45)
			end)
		end
		-- Little stars rising off the hero.
		local sparkle = pieces.sparkle
		if sparkle then
			for star = 1, SPARKLES do
				local start =
					FighterScene.on(spot, Vector2.new(random:NextNumber(-0.64, 0.64), random:NextNumber(0.12, 0.48)))
				FighterScene.after(holder, delay + 0.15 + star * 0.07, function()
					local twinkle = FighterScene.image("Sparkle", sparkle, 5, holder)
					twinkle.Position = start
					FighterScene.grow(twinkle, 0.3, 1, 0.15, Enum.EasingStyle.Back)
					FighterScene.tween(
						twinkle,
						0.6,
						{ Position = start - UDim2.fromScale(0, SPARKLE_RISE * spot.height) }
					)
					FighterScene.fade(twinkle, 0.3, 0.3)
				end)
			end
		end
		FighterScene.pop(
			holder,
			"Burst",
			pieces.burst,
			spot.center,
			delay + 0.2,
			{ from = 0.2, to = 0.9, time = 0.4, zIndex = 4 }
		)
	end
	-- Let the HP bars wind back with the rings before the impact flash.
	FighterScene.after(holder, CAST_TIME + 0.12, scene.heal)
	FighterScene.after(holder, CAST_TIME + 0.69, function()
		scene.impact(FighterScene.middle(team))
	end)
end

return TimeLoop
