--!strict
-- The comet is rasterised in the same 576 x 322 space as the camera. Each brush
-- stamp advances at most one pixel per axis. Merge consecutive horizontal and
-- vertical stamps into runs to keep the number of UI objects down on long arcs.
local CometTrail = {}
local V = Vector2.new
local CENTER = V(288, 161)
local PIXEL = 2.25
local STEPS = 44

local function stamp(parent: Frame, z: number, name: string)
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.AnchorPoint = V(0.5, 0.5)
	f.Size = UDim2.new()
	f.ZIndex = z
	f.Parent = parent
	return f
end

-- Extend the back of the curve beyond the viewport's circumscribed circle,
-- including the part of a phone or tablet outside the game's 16:9 canvas.
-- Only the initial star is allowed to be on-screen at the back of the trail.
function CometTrail.origin(tail: Vector2, extent: Vector2, launch: number): Vector2
	local offset = tail - CENTER
	local radius = math.max(offset.Magnitude, extent.Magnitude + 48)
	local away = if offset.Magnitude > 0 then offset.Unit else V(0, -1)
	return tail:Lerp(CENTER + away * radius, launch)
end

function CometTrail.create(parent: Frame)
	local screen = parent:FindFirstAncestorWhichIsA("ScreenGui")
	-- Keep the hot filament continuous even on a frame where the raster needs
	-- more runs than the pool had in the previous frame.
	local filament = {}
	for i = 1, STEPS do
		filament[i] = stamp(parent, 4, "Filament")
	end
	local pool = {}
	local used = 0
	local last = 0
	local tint = Color3.new()
	local function emit(x: number, y: number, endX: number, endY: number, diameter: number)
		used += 1
		local item = pool[used]
		if not item then
			item = { rim = stamp(parent, 3, "Edge"), core = stamp(parent, 4, "Core") }
			pool[used] = item
		end
		local w = (math.abs(endX - x) + diameter) * PIXEL
		local h = (math.abs(endY - y) + diameter) * PIXEL
		local position = UDim2.fromScale((x + endX) * 0.5 * PIXEL / 576, (y + endY) * 0.5 * PIXEL / 322)
		item.rim.BackgroundColor3 = tint
		item.rim.Position = position
		item.core.Position = position
		item.rim.Size = UDim2.fromScale((w + 2 * PIXEL) / 576, (h + 2 * PIXEL) / 322)
		item.core.Size = UDim2.fromScale(w / 576, h / 322)
	end

	return function(tail: Vector2, a: Vector2, b: Vector2, head: Vector2, launch: number, width: number, color: Color3)
		local extent = CENTER
		local size = parent.AbsoluteSize
		if screen and size.X > 0 and size.Y > 0 then
			local viewport = screen.AbsoluteSize
			extent = V(288 * viewport.X / size.X, 161 * viewport.Y / size.Y)
		end
		local origin = CometTrail.origin(tail, extent, launch)
		tint = color
		used = 0
		local x, y, firstX, firstY, diameter = 0, 0, 0, 0, 0
		-- Always start at the star, so that the same first run stays attached to it.
		local previous = head
		for i = 1, STEPS do
			local r = i / STEPS
			local s = 1 - r
			local point = origin * r ^ 3 + a * (3 * s * r * r) + b * (3 * s * s * r) + head * s ^ 3
			local delta = point - previous
			local steps = math.max(1, math.ceil(math.max(math.abs(delta.X), math.abs(delta.Y)) / PIXEL))
			local pixels = math.max(2, math.round((2 + 2.6 * r * r) * width))
			local mid = (previous + point) * 0.5
			local beam = filament[i]
			beam.Position = UDim2.fromScale(mid.X / 576, mid.Y / 322)
			beam.Size = UDim2.fromScale((delta.Magnitude + PIXEL) / 576, (pixels - 0.8) * PIXEL / 322)
			beam.Rotation = math.deg(math.atan2(delta.Y, delta.X))
			for j = 0, steps - 1 do
				local p = previous + delta * (j / steps)
				if math.abs(p.X - 288) <= extent.X + 24 and math.abs(p.Y - 161) <= extent.Y + 24 then
					local px, py = math.round(p.X / PIXEL), math.round(p.Y / PIXEL)
					-- An axis-aligned run has a rectangular footprint. Corners need their own stamp.
					if diameter ~= pixels or not ((firstX == x and x == px) or (firstY == y and y == py)) then
						if diameter > 0 then
							emit(firstX, firstY, x, y, diameter)
						end
						firstX, firstY, diameter = px, py, pixels
					end
					x, y = px, py
				elseif diameter > 0 then
					emit(firstX, firstY, x, y, diameter)
					diameter = 0
				end
			end
			previous = point
		end
		if diameter > 0 then
			emit(firstX, firstY, x, y, diameter)
		end
		for i = used + 1, last do
			pool[i].rim.Size = UDim2.new()
			pool[i].core.Size = UDim2.new()
		end
		last = used
		return origin
	end
end

return CometTrail
