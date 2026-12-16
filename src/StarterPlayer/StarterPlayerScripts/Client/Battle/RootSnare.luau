--!strict
-- Trunk's Root Snare: he drives his hands into the ground and roots spread out under it toward the
-- enemies at the front; twisting roots burst up around each of them (each a hit, and they're held
-- there: stunned), leaves flutter and dust puffs up. He stays in his place. Pieces: roots, root,
-- root2, root3, leaves, dust (the redrawn sheet has none, so it's skipped), from his redrawn sheet
-- since T1 (2026-12-12); its root cage (`stuck`) holds each stunned enemy while the stun lasts
-- (BattleView's stun art).

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene

local SPREAD_TIME = 0.3
local ROOT_GAP = 0.05
-- How long the roots around an enemy stay up.
local ROOT_TIME = 1.2
local POSE_TIME = 1.3

local RootSnare = {}

function RootSnare.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "RootSnare", 2.5)
	local ground = FighterScene.holder(scene.groundLayer, "RootSnare", 2.5)
	scene.holdPose(POSE_TIME)
	local start = UDim2.fromScale(scene.heroFront.X.Scale, scene.hero.feet.Y.Scale)
	local roots = pieces.roots
	if roots then
		-- The roots spread out under the ground from his hands: a box that widens, showing them.
		local farX = start.X.Scale
		for _, spot in scene.targets do
			farX = math.max(farX, spot.feet.X.Scale)
		end
		local width = farX - start.X.Scale
		local box = Instance.new("Frame")
		box.Name = "Spread"
		box.BackgroundTransparency = 1
		box.ClipsDescendants = true
		box.AnchorPoint = Vector2.new(0, 0.5)
		box.Position = start
		box.Size = UDim2.fromScale(0, roots.size.Y.Scale)
		box.Parent = ground
		-- The roots inside keep their full length (sized against the box's final width), so the
		-- widening box uncovers them instead of stretching them.
		local full = FighterScene.image("Roots", roots, 1, box)
		full.AnchorPoint = Vector2.new(0, 0.5)
		full.Position = UDim2.fromScale(0, 0.5)
		local function fit()
			local now = box.Size.X.Scale
			full.Size = UDim2.fromScale(if now > 0 then width / now else 0, 1)
		end
		fit()
		box:GetPropertyChangedSignal("Size"):Connect(fit)
		FighterScene.tween(box, SPREAD_TIME, { Size = UDim2.fromScale(width, roots.size.Y.Scale) })
		FighterScene.tweenLater(SPREAD_TIME + ROOT_TIME * 0.6, full, 0.3, { ImageTransparency = 1 })
	end
	local risers = { pieces.root, pieces.root2, pieces.root3 }
	for index, spot in scene.targets do
		local at = SPREAD_TIME + (index - 1) * ROOT_GAP
		FighterScene.pop(holder, "Root", risers[(index - 1) % #risers + 1], spot.feet, at, {
			anchor = Vector2.new(0.5, 1),
			from = 0.1,
			to = 1.3,
			time = ROOT_TIME,
			zIndex = 3,
		})
		FighterScene.pop(
			holder,
			"Leaves",
			pieces.leaves,
			spot.center,
			at + 0.05,
			{ from = 0.5, to = 1.4, time = 0.6, zIndex = 4 }
		)
		FighterScene.pop(holder, "Dust", pieces.dust, spot.feet, at, { anchor = Vector2.new(0.5, 1), time = 0.5 })
		SceneClock.delay(at, function()
			if index == 1 then
				scene.impact(spot.center)
			end
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
		end)
	end
end

return RootSnare
