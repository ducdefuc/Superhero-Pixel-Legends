--!strict
-- Whirlgust's passive, Left Running: one of his saws, stuck in the biggest enemy and still turning. It
-- flies in ("SawStuck"), throws sparks with every cut ("SawCut") and flies on when that enemy falls.

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SceneKeeper = require(script.Parent.SceneKeeper)
local TweenService = game:GetService("TweenService")

local LeftRunning = {}

local FLIGHT = 0.2
-- Where it sticks, on the enemy's own frame, and its size against the piece's.
local AT = UDim2.fromScale(0.66, 0.4)
local SIZE = 0.85

type Saw = { art: ImageLabel?, target: FX.Spot }

local saws: SceneKeeper.Keeper<Saw> = SceneKeeper.new()

local function stick(layer: Frame, source: number, spot: FX.Spot, piece: FX.Piece?)
	LeftRunning.release(layer, source)
	local root = spot.root
	if root == nil or root.Parent == nil or piece == nil then
		return
	end
	local art = FX.image("LeftRunning", piece, 4, root)
	art.Position = if spot.flipped then UDim2.fromScale(1 - AT.X.Scale, AT.Y.Scale) else AT
	art.Size = UDim2.fromScale(piece.size.X.Scale * SIZE / spot.width, piece.size.Y.Scale * SIZE / spot.height)
	local turn = SceneClock.tweenInfo(0.32, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1)
	TweenService:Create(art, turn, { Rotation = 360 }):Play()
	saws.keep(layer, source, { art = art, target = spot })
end

function LeftRunning.update(layer: Frame, _ground: Frame, context: FX.Later)
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local p = context.pieces
	local piece = p.saw or p.teeth
	local h = FX.holder(layer, "LeftRunningCut", 0.8)
	local saw = saws.get(layer, context.source)
	if context.stage == "SawStuck" then
		local from = if context.origin then context.origin.center else context.hero.center
		LeftRunning.release(layer, context.source)
		-- (No picture while it flies.)
		local flying: Saw = { target = spot }
		saws.keep(layer, context.source, flying)
		FX.throw(h, "Saw", piece, from, spot.center, FLIGHT, 0, function()
			-- He or that enemy may have fallen meanwhile.
			if saws.get(layer, context.source) ~= flying or (spot.overhead and not spot.overhead.Visible) then
				return
			end
			stick(layer, context.source, spot, piece)
			FX.pop(h, "Stuck", p.spark or p.hit, FX.on(spot, Vector2.new(0.16, 0.6)), 0, { to = 0.8, time = 0.24 })
		end, 540)
		return
	end
	if saw == nil or saw.target.root ~= spot.root then
		-- It got there before this screen did.
		stick(layer, context.source, spot, piece)
	end
	local at = FX.on(spot, Vector2.new(0.2, 0.64))
	local turn = math.random(-35, 35)
	FX.pop(h, "Sparks", p.spark or p.hit, at, 0, { from = 0.25, to = 0.6, time = 0.22, zIndex = 5, rotation = turn })
end

-- The wave is over, he fell, or the enemy it was in.
function LeftRunning.release(layer: Frame, source: number?)
	for _, saw in saws.take(layer, source) do
		if saw.art then
			saw.art:Destroy()
		end
	end
end

LeftRunning.clear = LeftRunning.release

-- An enemy fell: the saw in it stops there (the battle says where it goes next).
function LeftRunning.fallen(root: Frame)
	local art = root:FindFirstChild("LeftRunning")
	if art then
		art:Destroy()
	end
end

return LeftRunning
