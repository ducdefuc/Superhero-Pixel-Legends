--!strict
-- Arkangel's passive: every shot leaves a feather in its target ("Feather"). When that enemy falls its feathers
-- fly on to the next one, all at once ("NextOfKin"), and stay in that one.

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

local NextOfKin = {}

local STUCK = "KinFeathers"
-- HeroDefinitions' Feather count.
local MOST = 10
-- How long his shot is on its way, and the feathers from one enemy to the next (UltimateCatalog's LANDS).
local SHOT, FLIGHT = 0.24, 0.24
-- Where they stick, in sizes of the body, and how they stand.
local PLACES = {
	Vector3.new(0.1, 0.42, 8),
	Vector3.new(0.02, 0.6, -14),
	Vector3.new(0.16, 0.26, 28),
	Vector3.new(0.24, 0.74, -24),
	Vector3.new(0.3, 0.12, 48),
	Vector3.new(0.06, 0.5, 2),
	Vector3.new(0.14, 0.34, 18),
	Vector3.new(0.12, 0.68, -20),
	Vector3.new(0.4, 0.04, 66),
	Vector3.new(0.2, 0.86, -36),
}

local function stick(spot: FX.Spot, piece: FX.Piece?, count: number)
	local root = spot.root
	if piece == nil or root == nil or root.Parent == nil or not FX.standing(spot) then
		return
	end
	local box = root:FindFirstChild(STUCK)
	if box == nil then
		local made = Instance.new("Frame")
		made.Name = STUCK
		made.BackgroundTransparency = 1
		made.Size = UDim2.fromScale(1, 1)
		made.ZIndex = 5
		made.Parent = root
		box = made
	end
	local size = UDim2.fromScale(piece.size.X.Scale * 0.52 / spot.width, piece.size.Y.Scale * 0.52 / spot.height)
	for i = #(box :: Instance):GetChildren() + 1, math.min(count, MOST) do
		local at = PLACES[i]
		local art = FX.image("Feather", piece, 5, box :: Instance)
		-- (On the rival's side of a duel they come from the right.)
		local side = if spot.flipped then -1 else 1
		art.Rotation = if spot.flipped then 180 - at.Z else at.Z
		art.Size = size
		local goal = UDim2.fromScale(0.5 + side * (at.X - 0.5), at.Y)
		art.Position = goal - UDim2.fromScale(0.12 * side, 0)
		FX.tween(art, 0.08, { Position = goal })
	end
end

function NextOfKin.update(layer: Frame, _ground: Frame, context: FX.Later)
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local feather = context.pieces.feather
	local count = context.count or 1
	if context.stage == "Feather" then
		local root = spot.root
		local old = if root then root:FindFirstChild(STUCK) else nil
		-- (Two at once as a wave starts come from him by themselves.)
		if count - (if old then #old:GetChildren() else 0) > 1 then
			local h = FX.holder(layer, "EarlyBird", 0.8)
			for i = 1, 2 do
				local from = FX.on(context.hero, Vector2.new(0.3, 0.5 + 0.2 * i))
				FX.throw(h, "Feather", feather, from, spot.center, FLIGHT, 0.04 * (i - 1), function() end)
			end
		end
		SceneClock.delay(SHOT, function()
			stick(spot, feather, count)
		end)
		return
	end
	-- To the next of kin.
	local from = if context.origin then context.origin.center else FX.on(context.hero, Vector2.new(0.3, 0.7))
	local h = FX.holder(layer, "NextOfKin", 1)
	local shown = math.min(count, MOST)
	for i = 1, shown do
		local off = (i - (shown + 1) / 2) / shown
		local rise = from - UDim2.fromScale(0, 0.09 + 0.05 * math.abs(off))
		if feather then
			local art = FX.image("Feather", feather, 7, h)
			art.Size = UDim2.fromScale(feather.size.X.Scale * 0.62, feather.size.Y.Scale * 0.62)
			art.Position = from
			local up = rise + UDim2.fromScale(0.07 * off, 0)
			art.Rotation = FX.angle(h, up, spot.center)
			FX.tween(art, FLIGHT * 0.5, { Position = up })
			FX.tweenLater(
				FLIGHT * 0.5,
				art,
				FLIGHT * 0.5,
				{ Position = spot.center },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			FX.after(h, FLIGHT, function()
				art:Destroy()
			end)
		end
	end
	FX.pop(h, "Hit", context.pieces.star or context.pieces.bits, spot.center, FLIGHT - 0.02, {
		from = 0.4,
		to = 0.9 + 0.06 * shown,
		time = 0.34,
		zIndex = 7,
	})
	local root = spot.root
	local old = if root then root:FindFirstChild(STUCK) else nil
	local whole = (if old then #old:GetChildren() else 0) + count
	SceneClock.delay(FLIGHT, function()
		stick(spot, feather, whole)
	end)
end

-- They leave with it (and fly on, if the battle says so).
function NextOfKin.fallen(root: Frame)
	local box = root:FindFirstChild(STUCK)
	if box then
		box.Name = "KinFeathersGone"
		SceneClock.delay(0.1, box.Destroy, box)
	end
end

return NextOfKin
