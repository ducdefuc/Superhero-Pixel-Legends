--!strict
-- Reality Severer: Cut the World (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 2
-- 2026-12-24). The sword levels, the field goes dark and still. A thin white line crosses the screen
-- from edge to edge, the world slips along it (the map's two halves slide apart) and a rift opens
-- over the enemies with the dark showing through. Then it all snaps back shut (SLIIICE!) and the cut
-- lands on every enemy at once, in shards of the space it broke (the hits, and the Armor Break).
-- Pieces: the sword's own picture; Phantom's rift, drawn for this (tools/gear/draw_pieces.py), and
-- his shards and cracks; the battle's own map.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The line crosses from LINE_AT over LINE_TIME; the world slips at SLIP_AT and is back at SNAP_AT.
local LINE_AT = 0.3
local LINE_TIME = 0.12
local SLIP_AT = 0.44
local SNAP_AT = 0.72
-- How long the halves take to slide, and to snap back.
local SLIDE = 0.07
local CUT = 1
local BREAK = 2
-- The sword in front of the wearer, in its widths across and heights up; its picture points down left.
local HELD = Vector2.new(0.55, 0.6)
local SWORD_HEIGHT = 0.75
local SWORD_TURN = -135
-- How far each half slips (canvas widths), how thick the line is (canvas heights), and how far the
-- rift reaches past the outer enemies (canvas widths).
local SLIP = 0.024
local LINE = 0.005
local MARGIN = 0.05

local CutTheWorld = {
	borrow = {
		rift = { enemy = "Phantom", piece = "rift" },
		shards = { enemy = "Phantom", piece = "hitEffect", scale = 0.95 },
		crack = { enemy = "Phantom", piece = "burst", scale = 0.8 },
	},
	word = "SLIIICE!",
	color = Color3.fromRGB(190, 122, 255),
}

-- One edge-to-edge line at `y`, growing across from the left.
local function drawLine(holder: Frame, name: string, y: number, thick: number, color: Color3, zIndex: number): Frame
	local line = Instance.new("Frame")
	line.Name = name
	line.AnchorPoint = Vector2.new(0, 0.5)
	line.BackgroundColor3 = color
	line.BorderSizePixel = 0
	-- Past both sides of the canvas, for wide screens.
	line.Position = UDim2.fromScale(-0.5, y)
	line.Size = UDim2.fromScale(0, thick)
	line.ZIndex = zIndex
	line.Parent = holder
	FighterScene.tween(line, LINE_TIME, { Size = UDim2.fromScale(2, thick) }, Enum.EasingStyle.Linear)
	return line
end

-- The map's two halves, above and below `y`, over the real one: they slip apart along the cut and
-- snap back, then they're gone.
local function slipMap(scene: Scene, ground: Frame, y: number)
	local map = scene.map()
	local stage = if map then map.Parent else nil
	if map == nil or stage == nil or not stage:IsA("Frame") then
		return
	end
	local world = Instance.new("Frame")
	world.Name = "World"
	world.AnchorPoint = stage.AnchorPoint
	world.BackgroundTransparency = 1
	world.Position = stage.Position
	world.Size = stage.Size
	world.ZIndex = 1
	world.Parent = ground
	for _, half in { { top = 0, height = y, slip = SLIP }, { top = y, height = 1 - y, slip = -SLIP } } do
		local window = Instance.new("Frame")
		window.Name = "Half"
		window.BackgroundTransparency = 1
		window.ClipsDescendants = true
		window.Position = UDim2.fromScale(0, half.top)
		window.Size = UDim2.fromScale(1, half.height)
		window.Parent = world
		local picture = Instance.new("ImageLabel")
		picture.Name = "Map"
		picture.BackgroundTransparency = 1
		picture.Image = map.Image
		picture.ImageRectOffset = map.ImageRectOffset
		picture.ImageRectSize = map.ImageRectSize
		picture.ResampleMode = map.ResampleMode
		picture.ScaleType = map.ScaleType
		picture.Position = UDim2.fromScale(0, -half.top / half.height)
		picture.Size = UDim2.fromScale(1, 1 / half.height)
		picture.Parent = window
		FighterScene.tween(window, SLIDE, { Position = UDim2.fromScale(half.slip, half.top) })
		FighterScene.tweenLater(
			SNAP_AT - SLIP_AT,
			window,
			SLIDE,
			{ Position = UDim2.fromScale(0, half.top) },
			Enum.EasingStyle.Back
		)
	end
	task.delay(SNAP_AT - SLIP_AT + SLIDE + 0.05, world.Destroy, world)
end

function CutTheWorld.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "CutTheWorld", 2)
	local ground = FighterScene.holder(scene.groundLayer, "CutTheWorldGround", 2)
	local contacts = GearScene.contacts(scene, CUT)
	local function held(): UDim2
		return FighterScene.on(scene.hero, HELD)
	end

	-- Everything goes still.
	local still = FighterScene.shade(ground, Color3.fromRGB(14, 8, 32))
	still.ZIndex = 2
	FighterScene.tween(still, 0.16, { BackgroundTransparency = 0.38 })
	FighterScene.tweenLater(SNAP_AT, still, 0.25, { BackgroundTransparency = 1 })
	GearScene.popIcon(holder, scene, held, SWORD_HEIGHT, 0, SNAP_AT + 0.2, {
		from = 0.6,
		rotation = SWORD_TURN,
		zIndex = 8,
	})

	-- The line, the slip and the rift, at the height of the enemies' chests.
	FighterScene.after(holder, LINE_AT, function()
		scene.attackPose(SNAP_AT - LINE_AT + 0.1)
		local y = GearScene.middleOf(scene, contacts).Y.Scale
		local lines = {
			drawLine(holder, "Glow", y, LINE * 2.6, Color3.fromRGB(150, 74, 240), 4),
			drawLine(holder, "Line", y, LINE, Color3.fromRGB(255, 255, 255), 6),
		}
		lines[1].BackgroundTransparency = 0.45
		for _, line in lines do
			FighterScene.tweenLater(
				SNAP_AT - LINE_AT,
				line,
				0.16,
				{ BackgroundTransparency = 1, Size = UDim2.fromScale(2, 0) }
			)
		end
		FighterScene.after(holder, SLIP_AT - LINE_AT, function()
			slipMap(scene, ground, y)
			local rift = pieces.rift
			if rift then
				local width = math.max(GearScene.lineWidth(contacts) + 2 * MARGIN, 0.2)
				local label = FighterScene.image("Rift", rift, 5, holder)
				label.Position = UDim2.fromScale(GearScene.middleOf(scene, contacts).X.Scale, y)
				label.Size = UDim2.fromScale(width, 0)
				FighterScene.tween(
					label,
					SLIDE,
					{ Size = UDim2.fromScale(width, rift.size.Y.Scale * 1.35) },
					Enum.EasingStyle.Back
				)
				FighterScene.tweenLater(SNAP_AT - SLIP_AT, label, SLIDE, { Size = UDim2.fromScale(width, 0) })
				task.delay(SNAP_AT - SLIP_AT + SLIDE, label.Destroy, label)
			end
		end)
	end)

	-- It snaps shut, and the cut lands on everyone at once.
	for index, contact in contacts do
		local spot = contact.spot
		local function chest(): UDim2
			return FighterScene.on(spot, Vector2.new(0, 0.5))
		end
		PetScene.popOn(holder, "Crack", pieces.crack, chest, SNAP_AT, {
			from = 0.5,
			to = 1.1,
			time = 0.45,
			rotation = index * 25 - 40,
			zIndex = 7,
		})
		PetScene.popOn(holder, "Shards", pieces.shards, chest, SNAP_AT + 0.02, {
			from = 0.4,
			to = 1.1,
			time = 0.38,
			zIndex = 9,
		})
		task.delay(SNAP_AT, function()
			contact.land()
			GearScene.landOn(scene, BREAK, contact.id)
		end)
	end
	FighterScene.after(holder, SNAP_AT, function()
		scene.word(GearScene.middleOf(scene, contacts) - UDim2.fromScale(0, 0.2))
	end)
end

return CutTheWorld
