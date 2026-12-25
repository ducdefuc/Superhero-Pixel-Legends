--!strict
-- Long-lived art is removed by fighting-time events or by the end of the wave.
local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local TankGround = {}
local feet = Vector2.new(0.5, 1)
local tag = "TankZone"
local aura = "TankAura"

function TankGround.endAura(root: Frame)
	local old = root:FindFirstChild(aura)
	if old then
		old:Destroy()
	end
end

function TankGround.aura(scene: FX.Scene, piece: FX.Piece, height: number)
	local root = scene.hero.root
	if not root or not root.Parent then
		return
	end
	TankGround.endAura(root)
	local art = FX.image(aura, piece, 1, root)
	art.Position = UDim2.fromScale(0.5, 1 - height * 0.42)
	art.Size = UDim2.fromScale(1.46, height)
	art.ImageTransparency = 0.16
	local info = SceneClock.tweenInfo(0.48, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	game:GetService("TweenService"):Create(art, info, { ImageTransparency = 0.66 }):Play()
end

function TankGround.clear(layer: Frame)
	for _, child in layer:GetChildren() do
		if child:GetAttribute(tag) then
			child:Destroy()
		end
	end
end

function TankGround.plant(scene: FX.Scene): Frame
	local layer = FX.holder(scene.groundLayer, tag, 30)
	layer:SetAttribute(tag, scene.source)
	-- A lethal cast can clear the wave in the same event batch.
	if scene.waveOver then
		SceneClock.delay(1.55, layer.Destroy, layer)
	end
	return layer
end

-- Red Protector's planted shield. It blocks from the cast on, before it has landed, so its place
-- (which counts the hits it has left) is made at the cast: a new one takes the place of his last, and
-- a cleared wave takes it away with the rest.
local shieldName = "PlantedShield"
local LEFT = "HitsLeft"
function TankGround.arm(scene: FX.Scene, hits: number): Frame
	for _, child in scene.groundLayer:GetChildren() do
		if child:GetAttribute(tag) == scene.source and child:GetAttribute(LEFT) then
			child:Destroy()
		end
	end
	local layer = FX.holder(scene.groundLayer, tag, 180)
	layer:SetAttribute(tag, scene.source)
	layer:SetAttribute(LEFT, hits)
	if scene.waveOver then
		SceneClock.delay(1.55, layer.Destroy, layer)
	end
	return layer
end

-- It lands at `spot` in the place `arm` made, with a pip over it for each hit it still blocks. One
-- that has blocked them all on its way doesn't stand up.
function TankGround.shield(layer: Frame, piece: FX.Piece, pip: FX.Piece, spot: UDim2)
	local left = layer:GetAttribute(LEFT) :: number
	if layer.Parent == nil or left <= 0 then
		layer:Destroy()
		return
	end
	local shield = FX.image(shieldName, piece, 2, layer)
	shield.AnchorPoint = feet
	shield.Position = spot
	FX.grow(shield, 1.4, 1, 0.12, Enum.EasingStyle.Back)
	for i = 1, left do
		local dot = FX.image("Pip" .. i, pip, 3, layer)
		dot.Size = UDim2.fromScale(pip.size.X.Scale * 0.34, pip.size.Y.Scale * 0.34)
		dot.Position = spot
			+ UDim2.fromScale(
				(i - (left + 1) / 2) * pip.size.X.Scale * 0.32,
				-piece.size.Y.Scale - pip.size.Y.Scale * 0.2
			)
	end
end

-- The shield of hero `source` blocked a hit and has `left` more in it.
function TankGround.block(ground: Frame, source: number, left: number)
	for _, child in ground:GetChildren() do
		if child:GetAttribute(tag) ~= source or child:GetAttribute(LEFT) == nil then
			continue
		end
		child:SetAttribute(LEFT, left)
		local shield = child:FindFirstChild(shieldName)
		if shield == nil then
			continue
		end
		local dot = child:FindFirstChild("Pip" .. (left + 1))
		if dot then
			dot:Destroy()
		end
		if left <= 0 then
			child:Destroy()
		else
			local art = shield :: ImageLabel
			art.Rotation = -14
			FX.tween(art, 0.25, { Rotation = 0 }, Enum.EasingStyle.Back)
		end
	end
end

function TankGround.spikes(h: Frame, p: { [string]: FX.Piece }, spots: { FX.Spot }, step: number)
	for i, spot in spots do
		FX.rise(
			h,
			"Crystal",
			p.spire,
			spot.feet,
			0.023 * (i - 1),
			{ rise = 0.13, hold = 0.17, sink = 0.27 },
			3,
			0.33 + step * 0.16
		)
	end
end

function TankGround.pulse(
	ground: Frame,
	layer: Frame,
	source: number,
	p: { [string]: FX.Piece },
	spots: { FX.Spot },
	step: number,
	ended: boolean,
	eruption: boolean
)
	for _, child in ground:GetChildren() do
		if child:GetAttribute(tag) ~= source then
			continue
		end
		if ended then
			child:Destroy()
		else
			local mace = child:FindFirstChild("Mace")
			if mace and mace:IsA("ImageLabel") then
				local picture = if step == 2 then p.small elseif step == 3 then p.medium else p.large
				mace.Image = picture.image
				mace.Size = picture.size
				FX.grow(mace, 0.86, 1, 0.16, Enum.EasingStyle.Back)
			end
		end
	end
	if ended and not eruption then
		return
	end
	local h = FX.holder(layer, "ZonePulse", 1.3)
	if eruption then
		for i, spot in spots do
			local t = 0.025 * (i - 1)
			FX.rise(h, "Rupture", p.crag, spot.feet, t, { rise = 0.14, hold = 0.26, sink = 0.32 }, 2)
			FX.pop(h, "Shock", p.shock, spot.feet, t, { anchor = feet, to = 1.42, time = 0.5 })
			for sign = -1, 1, 2 do
				FX.arc(
					h,
					"Shale",
					p.stone,
					spot.center,
					spot.feet + UDim2.fromScale(sign * 0.06, 0),
					0.21,
					0.73,
					t,
					sign * 280
				)
			end
		end
	else
		TankGround.spikes(h, p, spots, step)
	end
end
return TankGround
