--!strict
-- Invincible Dog's Hold the Line (Codex's look, docs/PET_CONCEPTS.md; built by Claude, P1
-- 2026-12-13): the dog drops into a crouch, then vaults forward in its flying pose and plants out in
-- front of the team in a burst of dust, a red ring marking its post. It barks: gold sound brackets
-- leap from its muzzle, and a white glint ticks on each hero as the Guard goes up (the game's marker
-- shows it). The ring stays as a slim mark on the ground while the Guard holds, and the dog springs
-- home. Pieces: landing, bark, glint, mark, puff.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.PetScene)

type Scene = PetScene.Scene

local CROUCH_TIME = 0.27
-- It vaults FORWARD canvas widths ahead of its place, landing at PLANT_AT.
local FORWARD = 0.07
local VAULT_HEIGHT = 0.55
local PLANT_AT = 0.65
-- The bark, and the glints reaching the heroes nearest first.
local BARK_AT = 0.72
local FIRST_GLINT = 0.8
local LAST_GLINT = 1.0
-- It springs home from HOME_FROM, landing at HOME_AT.
local HOME_FROM = 1.08
local HOME_AT = 1.42
-- The mark stays this long (the Guard's 4 s, less the time it took to plant).
local MARK_TIME = 3.4

local HoldTheLine = {}

function HoldTheLine.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "HoldTheLine", 2.2)
	local ground = FighterScene.holder(scene.groundLayer, "HoldTheLineGround", PLANT_AT + MARK_TIME + 0.5)
	local post = UDim2.fromScale(scene.home.X.Scale + FORWARD, scene.home.Y.Scale)
	scene.idlePose(2, CROUCH_TIME)

	-- The vault.
	task.delay(CROUCH_TIME, function()
		scene.act(PLANT_AT - CROUCH_TIME)
		scene.moveTo(post.X.Scale, PLANT_AT - CROUCH_TIME)
		scene.hop(VAULT_HEIGHT, PLANT_AT - CROUCH_TIME)
	end)
	-- It plants in a burst of dust, and the ring marks its post.
	FighterScene.pop(
		ground,
		"Landing",
		pieces.landing,
		post,
		PLANT_AT - 0.03,
		{ from = 0.5, to = 1.1, time = 0.55, anchor = Vector2.new(0.5, 0.9), zIndex = 2 }
	)
	local mark = pieces.mark
	if mark then
		FighterScene.after(ground, PLANT_AT, function()
			local label = FighterScene.image("Mark", mark, 1, ground)
			label.Position = post
			-- Flat on the ground: as wide as the piece, a fifth as tall.
			local flat = UDim2.fromScale(mark.size.X.Scale, mark.size.Y.Scale * 0.22)
			label.Size = UDim2.fromScale(flat.X.Scale * 0.4, flat.Y.Scale * 0.4)
			label.ImageTransparency = 0.15
			FighterScene.tween(label, 0.2, { Size = flat }, Enum.EasingStyle.Back)
			FighterScene.tweenLater(0.45, label, 0.3, { ImageTransparency = 0.55 })
			FighterScene.fade(label, 0.4, MARK_TIME - 0.4)
			task.delay(MARK_TIME, label.Destroy, label)
		end)
	end

	-- The bark.
	task.delay(BARK_AT, function()
		scene.idlePose(2, HOME_FROM - BARK_AT)
	end)
	local bark = pieces.bark
	if bark then
		FighterScene.after(holder, BARK_AT, function()
			local muzzle = scene.onPet(Vector2.new(0.5, 0.62))
			local label = FighterScene.image("Bark", bark, 5, holder)
			label.AnchorPoint = Vector2.new(0, 0.5)
			label.Position = muzzle
			FighterScene.grow(label, 0.4, 1, 0.12, Enum.EasingStyle.Back)
			FighterScene.tween(label, 0.4, { Position = muzzle + UDim2.fromScale(0.03, 0) })
			FighterScene.fade(label, 0.2, 0.2)
			task.delay(0.4, label.Destroy, label)
		end)
	end
	FighterScene.pop(
		ground,
		"Puff",
		pieces.puff,
		post,
		BARK_AT,
		{ from = 0.6, to = 1, time = 0.4, anchor = Vector2.new(0.7, 1), zIndex = 2 }
	)

	local step = PetScene.firstStep(scene)
	if step then
		local times = PetScene.byDistance(step.contacts, post, FIRST_GLINT, LAST_GLINT)
		for index, contact in step.contacts do
			PetScene.popOn(holder, "Glint", pieces.glint, function()
				return FighterScene.on(contact.spot, Vector2.new(0.15, 0.7))
			end, times[index], { from = 0.3, to = 1.2, time = 0.3, zIndex = 5 })
			task.delay(times[index], function()
				contact.land()
				if index == 1 then
					scene.word(scene.onPet(Vector2.new(0.3, 1.35)))
				end
			end)
		end
	end

	-- It springs home.
	task.delay(HOME_FROM, function()
		scene.act(HOME_AT - HOME_FROM)
		scene.moveTo(scene.home.X.Scale, HOME_AT - HOME_FROM)
		scene.hop(0.3, HOME_AT - HOME_FROM)
	end)
end

return HoldTheLine
