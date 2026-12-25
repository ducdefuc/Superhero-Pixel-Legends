--!strict
-- Riftwalker's Wrong Door: a rift tears open under the whole line. It shuts, and a thin one stays in
-- front of every enemy. That enemy's next attack goes in there, and his fist comes out behind it (the
-- battle's "WrongDoor").

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local TweenService = game:GetService("TweenService")

local WrongDoor = {}

local DOOR = "WrongDoor"
local TEAR = 0.5
-- How long a door waits after the cast (the battle's 4 s).
local OPEN = 4
-- From the attack going in to the ring opening behind it, and the fist getting there.
local ROUND, FIST = 0.1, 0.13

-- The doors still to be hung, by enemy: one used or fallen before that never gets it.
local coming: { [Frame]: {} } = setmetatable({}, { __mode = "k" }) :: any

local function shut(root: Frame, time: number)
	coming[root] = nil
	for _, child in root:GetChildren() do
		if child.Name == DOOR and child:IsA("ImageLabel") then
			child.Name = "WrongDoorShut"
			FX.tween(child, time, { Size = UDim2.fromScale(0, child.Size.Y.Scale * 1.2) })
			SceneClock.delay(time, child.Destroy, child)
		end
	end
end

-- A door in front of the enemy, on its own frame so it goes along when it dashes.
local function hang(spot: FX.Spot, piece: FX.Piece?, delay: number)
	local root = spot.root
	if root == nil or piece == nil then
		return
	end
	shut(root, 0.05)
	local token = {}
	coming[root] = token
	SceneClock.delay(delay, function()
		-- (The cast itself may have felled it: its bars are gone then.)
		if coming[root] ~= token or root.Parent == nil or (spot.overhead and not spot.overhead.Visible) then
			return
		end
		coming[root] = nil
		local art = FX.image(DOOR, piece, 4, root)
		local size = UDim2.fromScale(piece.size.X.Scale / spot.width, piece.size.Y.Scale / spot.height)
		art.Position = UDim2.fromScale(if spot.flipped then 1.08 else -0.08, 0.5)
		art.Size = UDim2.fromScale(0, size.Y.Scale)
		FX.tween(art, 0.2, { Size = size }, Enum.EasingStyle.Back)
		local sway = SceneClock.tweenInfo(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		TweenService:Create(art, sway, { Rotation = 8, ImageTransparency = 0.25 }):Play()
		SceneClock.delay(OPEN - delay, function()
			if art.Parent and art.Name == DOOR then
				shut(root, 0.15)
			end
		end)
	end)
end

function WrongDoor.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "WrongDoor", 2.4)
	local g = FX.holder(scene.groundLayer, "WrongDoorRift", 2.4)
	scene.holdPose(1.2)
	local feet = FX.middleFeet(scene)
	local middle = FX.middle(scene.targets)
	local hands = scene.onHero(Vector2.new(0, 0.62))
	FX.pop(h, "Focus", p.lock, hands, 0.05, { from = 2, to = 0.8, time = 0.4 })
	FX.pop(h, "Spin", p.spin, hands, 0.12, { from = 0.3, to = 1.3, time = 0.42, rotation = 60 })
	local tint = FX.shade(g, Color3.fromRGB(4, 30, 36))
	FX.tween(tint, 0.25, { BackgroundTransparency = 0.45 })
	FX.tweenLater(1.15, tint, 0.35, { BackgroundTransparency = 1 })

	-- The rift lies under all of them, as wide as the line.
	local rift = p.rift
	if rift then
		FX.after(g, 0.22, function()
			local art = FX.image("Rift", rift, 3, g)
			art.Position = feet
			local width, tall = rift.size.X.Scale * 3.4, rift.size.Y.Scale * 1.15
			art.Size = UDim2.fromScale(width * 0.1, tall * 0.5)
			FX.tween(art, TEAR - 0.22, { Size = UDim2.fromScale(width, tall) }, Enum.EasingStyle.Back)
			FX.tweenLater(
				0.85,
				art,
				0.18,
				{ Size = UDim2.fromScale(width * 1.1, 0) },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
		end)
	end
	FX.pop(h, "Tear", p.wide, middle, TEAR, { from = 0.4, to = 2.4, time = 0.55, zIndex = 5 })
	FX.after(h, TEAR + 0.02, function()
		scene.impact(middle)
	end)
	for index, spot in scene.targets do
		local t = TEAR + 0.035 * (index - 1)
		FX.after(h, t, function()
			for _, hit in FX.hitsOn(scene, index) do
				hit.land()
			end
		end)
		FX.pop(h, "Out", p.out, spot.center, t, { from = 0.3, to = 1.35, time = 0.4, zIndex = 6 })
		FX.pop(h, "Bits", p.bits, spot.center, t + 0.08, { from = 0.5, to = 1.7, time = 0.5, zIndex = 6 })
		FX.pop(h, "Shut", p.shut, spot.feet, 1.2 + 0.03 * index, { from = 1.2, to = 0.5, time = 0.3, zIndex = 5 })
		hang(spot, p.slit, 1.25 + 0.05 * index)
	end
end

function WrongDoor.update(layer: Frame, _ground: Frame, context: FX.Later)
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "WrongDoorFist", 1)
	local front = spot.center - UDim2.fromScale(spot.width * 0.58, 0)
	if spot.root then
		shut(spot.root, 0.12)
	end
	-- In at the front...
	FX.pop(h, "In", p.ring, front, 0, { from = 1.3, to = 0.25, time = 0.24, zIndex = 6 })
	FX.pop(h, "Gone", p.shut, front, 0.06, { from = 0.9, to = 0.3, time = 0.22, zIndex = 6 })
	-- ...and out at the back.
	local back = spot.center + UDim2.fromScale(spot.width * 0.8, -spot.height * 0.08)
	FX.pop(h, "Ring", p.halves or p.ring, back, ROUND - 0.04, { from = 0.2, to = 1.3, time = 0.5, zIndex = 5 })
	FX.throw(h, "Fist", p.fist, back, spot.center, FIST, ROUND, function()
		FX.pop(h, "Hit", p.hit, spot.center, 0, { from = 0.4, to = 1.5, time = 0.34, zIndex = 7 })
		FX.pop(h, "Bits", p.bits, spot.center, 0.04, { from = 0.4, to = 1.3, time = 0.36, zIndex = 7 })
	end)
end

-- The enemy fell: its door goes with it.
function WrongDoor.fallen(root: Frame)
	shut(root, 0.12)
end

return WrongDoor
