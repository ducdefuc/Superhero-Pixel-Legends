--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = { noHits = true }
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "Yggdrasil", 5.36)
	local p = scene.pieces
	scene.holdPose(1.45)
	local back = FX.holder(scene.groundLayer, "WorldTree", 5.38)
	local team = FX.living(scene)
	local center = FX.middle(team)
	local trunk = UDim2.fromScale(center.X.Scale, 0.82)
	Art.wash(h, Color3.fromRGB(0, 29, 18), 0.45, 3.98)
	for i = 1, 7 do
		local angle = i * 2 * math.pi / 7
		local src = center + UDim2.fromScale(math.cos(angle) * 0.21, math.sin(angle) * 0.34)
		FX.throw(h, "Wisp", p.wisp, src, center, 0.32, i * 0.018, function() end, 220)
	end
	FX.pop(back, "Bud", p.sapling, trunk, 0.04, { anchor = Vector2.new(0.5, 1), time = 0.74 })
	local tree = FX.image("WorldTree", p.tree, 1, back)
	tree.Position = trunk
	tree.AnchorPoint = Vector2.new(0.5, 1)
	FX.grow(tree, 0, 1.21, 0.68, Enum.EasingStyle.Back)
	FX.fade(tree, 0.71, 4.36)
	for side = -1, 1, 2 do
		local branch = FX.image("Canopy", if side < 0 then p.left else p.right, 2, back)
		branch.Position = trunk + UDim2.fromScale(side * 0.128, -0.42)
		FX.grow(branch, 0, 1.11, 1.04)
		FX.fade(branch, 0.52, 3.99)
	end
	local enemies = scene.screenEnemies or {}
	local line = FX.middle(enemies)
	FX.throw(h, "Roots", p.root, trunk, UDim2.fromScale(line.X.Scale, 0.78), 0.39, 0.38, function()
		FX.pop(h, "Rootfall", p.roots, UDim2.fromScale(line.X.Scale, 0.77), 0, { time = 1.35, to = 1.28 })
		scene.impact(line)
		scene.heal()
	end)
	for i, enemy in enemies do
		FX.pop(h, "Snare", p.vines, enemy.feet, 0.57 + i * 0.064, { anchor = Vector2.new(0.5, 1), time = 2.93 })
	end
	for i, spot in team do
		local pose = spot.attackPose
		if pose then
			FX.after(h, 0.53 + 0.08 * i, function()
				local ghost = FX.flyer(back, pose, trunk)
				ghost.picture.ImageColor3 = Color3.fromRGB(72, 255, 110)
				ghost.picture.ImageTransparency = 0.38
				local at = spot.feet + UDim2.fromScale(0.043, -0.055)
				FX.tween(ghost.frame, 0.33, { Position = at })
				for j = 1, 3 do
					FX.tweenLater(j + 0.13, ghost.frame, 0.14, { Position = at + UDim2.fromScale(0.02, -0.017) })
					FX.tweenLater(j + 0.29, ghost.frame, 0.18, { Position = at })
				end
				FX.fade(ghost.picture, 0.49, 3.63)
			end)
		end
		for j = 0, 4 do
			FX.throw(
				h,
				"Leaf",
				p.star,
				trunk + UDim2.fromScale((i % 3 - 1) * 0.08, -0.54),
				spot.center,
				0.44,
				0.47 + 0.8 * j + 0.06 * i,
				function() end,
				105
			)
		end
	end
end
return m
