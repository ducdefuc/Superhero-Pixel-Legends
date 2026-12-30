--!strict
-- B-Bomb's passive, Duck and Cover: he curls up round a hero that's in trouble ("Shelter"): a blue shell turns round
-- it, and what's meant for it goes to him instead ("Sheltered"), until he lets go ("ShelterOver").

local FX = require(script.Parent.FighterScene)

local DuckAndCover = {}

local SHELL = "DuckShell"
-- Who he covers now, by layer, for when the wave ends or he falls.
type Covered = { source: number, spot: FX.Spot }
local covered: { [Frame]: { Covered } } = setmetatable({}, { __mode = "k" }) :: any

local function letGo(layer: Frame, seconds: number?, only: (Covered) -> boolean)
	local list = covered[layer] or {}
	for i = #list, 1, -1 do
		if only(list[i]) then
			FX.unpin(list[i].spot, SHELL, seconds)
			table.remove(list, i)
		end
	end
end

function DuckAndCover.update(layer: Frame, _ground: Frame, context: FX.Later)
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local p = context.pieces
	if context.stage == "Shelter" then
		letGo(layer, nil, function(one)
			return one.spot.root == spot.root
		end)
		local h = FX.riding(layer, spot, "Shelter", 0.8)
		FX.throw(h, "Over", p.ball, context.hero.center, spot.center, 0.16, 0, function()
			FX.pop(h, "Curl", p.star, spot.center, 0, { from = 0.4, to = 1.1, time = 0.3, zIndex = 6 })
			local size = math.max(spot.height, 0.16)
			local piece = p.swirl
			local shell = if piece
				then FX.pin(spot, SHELL, piece, size * 1.25 / piece.size.Y.Scale, Vector2.new(0, 0.5), 5)
				else nil
			if shell then
				shell.ImageTransparency = 0.2
				FX.tween(shell, 4, { Rotation = 1080 }, Enum.EasingStyle.Linear)
				covered[layer] = covered[layer] or {}
				table.insert(covered[layer], { source = context.source, spot = spot })
			end
		end, 200)
		return
	elseif context.stage == "ShelterOver" then
		letGo(layer, 0.2, function(one)
			return one.spot.root == spot.root
		end)
		return
	end
	-- Not that one: him.
	local h = FX.holder(layer, "Sheltered", 0.6)
	local from = if context.origin then FX.on(context.origin, Vector2.new(-0.4, 0.55)) else spot.center
	FX.pop(h, "Stop", p.ring, spot.center, 0, { from = 0.3, to = 0.55, time = 0.25, zIndex = 6, rotation = 90 })
	FX.throw(h, "Mine", p.arcs or p.star, from, context.hero.center, 0.12, 0, function()
		FX.pop(h, "Hit", p.star, context.hero.center, 0, { from = 0.3, to = 0.7, time = 0.26, zIndex = 6 })
	end)
end

function DuckAndCover.release(layer: Frame, source: number?)
	letGo(layer, 0.2, function(one)
		return source == nil or one.source == source
	end)
end

function DuckAndCover.clear(layer: Frame)
	letGo(layer, nil, function()
		return true
	end)
end

return DuckAndCover
