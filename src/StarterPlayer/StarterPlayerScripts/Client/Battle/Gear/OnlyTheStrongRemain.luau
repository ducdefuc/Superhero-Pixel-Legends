--!strict
-- Crown of the First One: Only the Strong Remain (GEAR_PLAN.md, "The Mythic abilities"; built by Claude,
-- Act 3 2026-12-29). The crown rises and a core of blue light wakes behind it. Giant blue fists drop on the
-- enemies one after another (the hits). Then the core flares, everything waits, and on the weakest one more
-- fist comes down, slower and twice as big. Pieces: the crown's own picture; Crisis's core and burst;
-- the fist and hit burst of Crisis as a boss.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The first fist lands at FIRST, the others GAP apart; the last one VERDICT after them.
local FIRST = 0.38
local GAP = 0.09
local VERDICT = 0.45
local FALL = 0.14
local ALL, WEAKEST = 1, 2

local OnlyTheStrongRemain = {
	borrow = {
		core = { hero = "CrisisSecret", piece = "core", scale = 1.5 },
		burst = { hero = "CrisisSecret", piece = "burst", scale = 1 },
		fist = { enemy = "CrisisBoss", piece = "slam", scale = 0.62 },
		hit = { enemy = "CrisisBoss", piece = "hitEffect", scale = 0.9 },
	},
	word = "UNWORTHY!",
	color = Color3.fromRGB(120, 170, 255),
}

function OnlyTheStrongRemain.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "OnlyTheStrongRemain", 2.8)
	local ground = FighterScene.holder(scene.groundLayer, "OnlyTheStrongRemainGround", 2.8)
	local contacts = GearScene.contacts(scene, ALL)
	local weakest = GearScene.contacts(scene, WEAKEST)[1]
	local last = FIRST + GAP * math.max(#contacts - 1, 0)
	local verdict = last + VERDICT
	local function crown(): UDim2
		return FighterScene.on(scene.hero, Vector2.new(0, 1.65))
	end

	-- The crown, and the blue core that lights up behind it.
	scene.attackPose(0.35)
	GearScene.wash(ground, Color3.fromRGB(12, 14, 58), 0.45, 0, verdict + 0.4)
	GearScene.popIcon(holder, scene, crown, 0.85, 0, verdict + 0.3, { from = 0.4, zIndex = 8 })
	local core = pieces.core
	if core then
		FighterScene.after(holder, 0.14, function()
			local light = FighterScene.image("Core", core, 5, holder)
			light.Position = crown()
			local scale = FighterScene.grow(light, 0.2, 1, 0.16, Enum.EasingStyle.Back)
			-- It dims once the first fists are down, then flares for the verdict.
			local dims = last - 0.14
			FighterScene.tweenLater(dims, scale, VERDICT * 0.35, { Scale = 0.75 })
			FighterScene.tweenLater(dims + VERDICT * 0.4, scale, VERDICT * 0.4, { Scale = 1.4 }, Enum.EasingStyle.Back)
			FighterScene.tweenLater(verdict - 0.04, light, 0.2, { ImageTransparency = 1 })
		end)
	end

	-- One fist: it falls with its knuckles on the enemy, stays a moment and fades.
	local function drop(contact: GearScene.Contact, lands: number, fall: number, size: number, stays: number)
		local spot = contact.spot
		local fist = PetScene.scaled(pieces.fist, size)
		if fist then
			FighterScene.after(holder, lands - fall, function()
				local label = FighterScene.image("Fist", fist, 7, holder)
				label.AnchorPoint = Vector2.new(0.5, 1)
				PetScene.every(label, fall + stays, function(t: number)
					local share = math.clamp(t / fall, 0, 1)
					local to = spot.feet + UDim2.fromScale(0, 0.02)
					label.Position = UDim2.fromScale(to.X.Scale, to.Y.Scale * share * share)
				end)
				FighterScene.fade(label, stays * 0.6, fall + stays * 0.4)
				FighterScene.after(holder, fall + stays, function()
					label:Destroy()
				end)
			end)
		end
		PetScene.popOn(holder, "Hit", PetScene.scaled(pieces.hit, size), function()
			return FighterScene.on(spot, Vector2.new(0, 0.35))
		end, lands, { from = 0.3, to = 1, time = 0.3, zIndex = 9 })
		FighterScene.after(holder, lands, contact.land)
	end
	for index, contact in contacts do
		drop(contact, FIRST + GAP * (index - 1), FALL, 1, 0.3)
	end
	if weakest then
		drop(weakest, verdict, 0.24, 1.9, 0.4)
		PetScene.popOn(holder, "Burst", pieces.burst, function()
			return weakest.spot.feet + UDim2.fromScale(0, 0.02)
		end, verdict, { from = 0.3, to = 1.1, time = 0.5, zIndex = 6, anchor = Vector2.new(0.5, 1) })
	end
	FighterScene.after(holder, verdict, function()
		local at = if weakest then weakest.spot.center else GearScene.middleOf(scene, contacts)
		scene.word(at - UDim2.fromScale(0, 0.3))
	end)
end

return OnlyTheStrongRemain
