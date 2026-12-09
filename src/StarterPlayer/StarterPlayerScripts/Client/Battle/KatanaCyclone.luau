--!strict
-- Deathpool's Katana Cyclone: he leaps into the middle of the enemies and spins, a red and white
-- whirl of blades around him, slashing each enemy in turn (each a hit); back in his place, green
-- light wells up around him as he heals. Pieces: whirl, x, slash, slash2, heal, cross, ring.

local FighterScene = require(script.Parent.FighterScene)
local HeroLeap = require(script.Parent.HeroLeap)

type Scene = FighterScene.Scene

local SPIN_TIME = 0.7
local SLASH_GAP = 0.09
local HEAL_TIME = 0.7
-- How high the healing cross floats, in canvas heights.
local CROSS_RISE = 0.06

local KatanaCyclone = {}

function KatanaCyclone.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "KatanaCyclone", 3.5)
	local landing = FighterScene.middleFeet(scene)
	local slashes = { pieces.x, pieces.slash, pieces.slash2 }
	scene.setHidden(true)
	HeroLeap.play(scene.effectLayer, {
		style = "Jump",
		flyPose = scene.poses.ultimate,
		landPose = scene.poses.ultimate,
		returnPose = scene.poses.idle,
		from = scene.hero.feet,
		landing = landing,
		home = scene.home,
		stay = SPIN_TIME,
		onImpact = function()
			local middle = landing - UDim2.fromScale(0, scene.hero.height / 2)
			scene.impact(middle)
			local whirl = pieces.whirl
			if whirl then
				local spin = FighterScene.image("Whirl", whirl, 1, holder)
				spin.Position = middle
				FighterScene.grow(spin, 0.3, 1.3, 0.15, Enum.EasingStyle.Back)
				FighterScene.tween(spin, SPIN_TIME, { Rotation = 720 }, Enum.EasingStyle.Linear)
				FighterScene.fade(spin, 0.25, SPIN_TIME - 0.25)
			end
			for index, spot in scene.targets do
				local at = (index - 1) * SLASH_GAP
				local piece = slashes[(index - 1) % #slashes + 1]
				FighterScene.pop(
					holder,
					"Slash",
					piece,
					spot.center,
					at,
					{ from = 0.5, to = 1.1, time = 0.4, zIndex = 3 }
				)
				task.delay(at, function()
					for _, hit in FighterScene.hitsOn(scene, index) do
						hit.land()
					end
				end)
			end
		end,
		onDone = function()
			scene.setHidden(false)
			if holder.Parent == nil then
				scene.heal()
				return
			end
			local feet = scene.home()
			FighterScene.pop(holder, "Heal", pieces.heal, feet, 0, { anchor = Vector2.new(0.5, 1), time = HEAL_TIME })
			FighterScene.pop(holder, "Ring", pieces.ring, feet, 0, { from = 0.5, to = 1.2, time = HEAL_TIME })
			local cross = pieces.cross
			if cross then
				local plus = FighterScene.image("Cross", cross, 3, holder)
				local top = feet - UDim2.fromScale(0, scene.hero.height)
				plus.Position = top
				FighterScene.tween(plus, HEAL_TIME, { Position = top - UDim2.fromScale(0, CROSS_RISE) })
				FighterScene.fade(plus, HEAL_TIME / 2, HEAL_TIME / 2)
			end
			scene.heal()
		end,
	})
end

return KatanaCyclone
