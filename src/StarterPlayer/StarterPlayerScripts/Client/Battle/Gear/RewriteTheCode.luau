--!strict
-- Scepter of Evolution: Rewrite the Code (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 3
-- 2026-12-29). The scepter is raised and a tall helix of blue light rises under each enemy, turning round
-- it. The helix goes gray from the floor up as the code is changed, then it snaps shut on them all at once
-- (the hit and the Despair). Pieces: the scepter's own picture; the Genetic Priest's helix and ring; the
-- Conqueror's glint; ascended Morphique's spark.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The helixes rise from RISE_AT, turn gray from GRAY_AT, and snap shut at SNAP_AT.
local RISE_AT = 0.14
local RISE = 0.24
local GRAY_AT = 0.42
local SNAP_AT = 0.76
local STRIKE = 1
local DESPAIR = 2
local GRAY = Color3.fromRGB(112, 116, 128)

local RewriteTheCode = {
	borrow = {
		helix = { enemy = "GeneticPriest", piece = "effect", scale = 2.9 },
		ring = { enemy = "GeneticPriest", piece = "buff", scale = 0.95 },
		glint = { hero = "Conqueror", piece = "glint", scale = 1.6 },
		spark = { hero = "MorphiqueHero_A", piece = "spark", scale = 1.2 },
	},
	word = "REWRITTEN!",
	color = Color3.fromRGB(116, 226, 255),
}

function RewriteTheCode.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "RewriteTheCode", 2.2)
	local ground = FighterScene.holder(scene.groundLayer, "RewriteTheCodeGround", 2.2)
	local contacts = GearScene.contacts(scene, STRIKE)
	local function raised(): UDim2
		return FighterScene.on(scene.hero, Vector2.new(0.45, 1.15))
	end

	scene.attackPose(0.3)
	GearScene.wash(ground, Color3.fromRGB(8, 24, 50), 0.5, 0, SNAP_AT + 0.35)
	GearScene.popIcon(holder, scene, raised, 0.95, 0, SNAP_AT + 0.15, { from = 0.5, zIndex = 8 })
	PetScene.popOn(holder, "Order", pieces.ring, raised, 0.08, { from = 0.2, to = 1, time = 0.4, zIndex = 6 })

	local helix = pieces.helix
	for index, contact in contacts do
		local spot = contact.spot
		if helix then
			FighterScene.after(holder, RISE_AT + 0.03 * (index - 1), function()
				-- Two strands over each other: the blue one, and a gray one a rising edge lets through.
				local box = Instance.new("Frame")
				box.Name = "Helix"
				box.AnchorPoint = Vector2.new(0.5, 1)
				box.BackgroundTransparency = 1
				box.ZIndex = 7
				box.Parent = holder
				local blue = FighterScene.image("Blue", helix, 1, box)
				blue.Size = UDim2.fromScale(1, 1)
				blue.Position = UDim2.fromScale(0.5, 0.5)
				local window = Instance.new("Frame")
				window.Name = "Changed"
				window.AnchorPoint = Vector2.new(0, 1)
				window.BackgroundTransparency = 1
				window.ClipsDescendants = true
				window.Position = UDim2.fromScale(0, 1)
				window.Size = UDim2.fromScale(1, 0)
				window.ZIndex = 2
				window.Parent = box
				local gray = FighterScene.image("Gray", helix, 1, window)
				gray.AnchorPoint = Vector2.new(0.5, 1)
				gray.ImageColor3 = GRAY
				gray.Position = UDim2.fromScale(0.5, 1)

				local wait = RISE_AT + 0.03 * (index - 1)
				local ends = SNAP_AT + 0.08 - wait
				PetScene.every(box, ends, function(t: number)
					local now = wait + t
					local grown = PetScene.smooth(t / RISE)
					local shut = 1 - math.clamp((now - SNAP_AT) / 0.08, 0, 1)
					local turn = (0.45 + 0.55 * math.abs(math.cos(t * 6 + index))) * shut
					local width, height = helix.size.X.Scale * turn, helix.size.Y.Scale * grown
					box.Position = spot.feet + UDim2.fromScale(0, 0.015)
					box.Size = UDim2.fromScale(width, height)
					local changed = math.clamp((now - GRAY_AT) / (SNAP_AT - GRAY_AT - 0.04), 0.001, 1)
					-- In steps, a rung at a time.
					changed = math.max(math.floor(changed * 8) / 8, 0.001)
					window.Size = UDim2.fromScale(1, changed)
					gray.Size = UDim2.fromScale(1, 1 / changed)
				end)
				FighterScene.after(holder, ends, function()
					box:Destroy()
				end)
			end)
		end
		local function chest(): UDim2
			return FighterScene.on(spot, Vector2.new(0, 0.55))
		end
		PetScene.popOn(holder, "Snap", pieces.spark, chest, SNAP_AT + 0.05, {
			from = 0.3,
			to = 1.15,
			time = 0.34,
			rotation = 40 * index,
			zIndex = 9,
		})
		for number = -1, 1, 2 do
			PetScene.popOn(holder, "Glint", pieces.glint, function()
				return FighterScene.on(spot, Vector2.new(0.4 * number, 0.55 + 0.3 * number))
			end, SNAP_AT + 0.1 + 0.05 * number, { from = 0.3, to = 1, time = 0.3, zIndex = 9 })
		end
		FighterScene.after(holder, SNAP_AT + 0.05, function()
			GearScene.landWith(scene, contact, { DESPAIR })
		end)
	end
	FighterScene.after(holder, SNAP_AT + 0.05, function()
		scene.word(GearScene.middleOf(scene, contacts) - UDim2.fromScale(0, 0.24))
	end)
end

return RewriteTheCode
