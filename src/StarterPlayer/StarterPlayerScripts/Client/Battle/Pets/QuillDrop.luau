--!strict
-- Morris's Quill Drop (Codex's look, docs/PET_CONCEPTS.md; built by Claude, P1 2026-12-13): Morris
-- opens its wings (its action pose) and hops up, lofting three quills, tan, blue and tan, that fly
-- over the field and hang tip-down above the back enemy while a gold oval marks the ground under
-- it. They drop one after another, each landing a hit with a gold glint; after the last, the enemy
-- Withers and is Moonless (the game's status markers show them). A loose feather flutters down as
-- Morris lands in a puff of dust. Pieces: quill, quillBlue, mark, glint, feather, dust.

local BattleLayout = require(script.Parent.Parent.BattleLayout)
local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.PetScene)

type Scene = PetScene.Scene
type Contact = PetScene.Contact

local POSE_TIME = 1.4
local HOP_HEIGHT = 0.3
-- The quills leave its back at LOFT_AT and reach their hang at HANG_AT, HANG hero heights over the
-- enemy's head, SPREAD hero heights apart; they drop at DROPS, each taking FALL_TIME.
local LOFT_AT = 0.25
local HANG_AT = 0.6
local HANG = 0.55
local SPREAD = 0.16
local DROPS = { 0.7, 0.87, 1.04 }
local FALL_TIME = 0.08
-- Tip down: the quill art leans tip up-right.
local TIP_DOWN = -45
local FEATHER_AT = 1.05
local LAND_AT = 1.4

local QuillDrop = {}

function QuillDrop.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "QuillDrop", 2.4)
	local ground = FighterScene.holder(scene.groundLayer, "QuillDropGround", 2.4)
	local hero = PetScene.HERO_HEIGHT
	scene.act(POSE_TIME)
	scene.hop(HOP_HEIGHT, LAND_AT)

	-- The loose feather, and the landing.
	local back = scene.onPet(Vector2.new(-0.1, 0.9))
	FighterScene.arc(
		holder,
		"Feather",
		pieces.feather,
		back,
		UDim2.fromScale(back.X.Scale - 0.03, scene.home.Y.Scale),
		0.04,
		0.5,
		FEATHER_AT,
		120
	)
	FighterScene.pop(
		ground,
		"Dust",
		pieces.dust,
		scene.home,
		LAND_AT - 0.05,
		{ from = 0.5, to = 1, time = 0.5, anchor = Vector2.new(0.5, 1) }
	)

	local first = PetScene.firstStep(scene)
	local target: Contact? = if first then first.contacts[1] else nil
	if target == nil then
		return
	end
	local spot = target.spot
	-- Where quill `index` hangs: in a row over the enemy's head, the middle one highest.
	local function hangAt(index: number): UDim2
		local over = FighterScene.on(spot, Vector2.new(0, 1))
		return over
			+ UDim2.fromScale(
				(index - 2) * SPREAD * hero / BattleLayout.ASPECT,
				-(HANG + (if index == 2 then 0.08 else 0)) * hero
			)
	end

	-- The gold oval marks where they'll fall.
	PetScene.popOn(ground, "Mark", pieces.mark, function()
		return spot.feet
	end, 0.45, { from = 0.3, to = 1, time = DROPS[3] - 0.45 + 0.25, zIndex = 1 })

	local quills = { pieces.quill, pieces.quillBlue, pieces.quill }
	for index, quill in quills do
		if quill == nil then
			continue
		end
		local drop = DROPS[index]
		FighterScene.after(holder, LOFT_AT + (index - 1) * 0.05, function()
			local label = FighterScene.image("Quill", quill, 4, holder)
			local from = scene.onPet(Vector2.new(0.05 * (index - 2), 0.85))
			label.Position = from
			local start = os.clock()
			local loft = HANG_AT - LOFT_AT
			-- Up and over to the hang, turning tip down; it follows the enemy while it hangs.
			PetScene.every(label, drop - LOFT_AT - (index - 1) * 0.05, function(t: number)
				local share = PetScene.smooth(t / loft)
				local lift = math.sin(math.min(t / loft, 1) * math.pi) * 0.35 * hero
				label.Position = FighterScene.lerp(from, hangAt(index), share) - UDim2.fromScale(0, lift)
				label.Rotation = TIP_DOWN * share + 30 * (1 - share)
				-- A slight sway while it hangs.
				if t > loft then
					label.Rotation = TIP_DOWN + math.sin((os.clock() - start) * 18) * 4
				end
			end)
			-- The drop.
			task.delay(drop - LOFT_AT - (index - 1) * 0.05, function()
				if label.Parent == nil then
					return
				end
				FighterScene.tween(
					label,
					FALL_TIME,
					{ Position = spot.center },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
				FighterScene.fade(label, 0.12, FALL_TIME)
				task.delay(FALL_TIME + 0.12, label.Destroy, label)
			end)
		end)
		FighterScene.after(holder, drop + FALL_TIME, function()
			target.hit()
			if index == 1 then
				scene.word(FighterScene.on(spot, Vector2.new(0, 1.3)))
			end
			if index == #quills then
				target.land()
				for _, step in scene.steps do
					for _, contact in step.contacts do
						contact.land()
					end
				end
			end
		end)
		PetScene.popOn(holder, "Glint", pieces.glint, function()
			return FighterScene.on(spot, Vector2.new(0, 0.45))
		end, drop + FALL_TIME, { from = 0.3, to = 1, time = 0.3, zIndex = 5 })
	end
end

return QuillDrop
