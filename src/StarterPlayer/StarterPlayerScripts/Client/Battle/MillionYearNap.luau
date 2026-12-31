--!strict
-- Kings of the Underworld's Million-Year Nap: rocks with amber in them grow up the line, and golden light runs
-- together round every enemy until they stand there like flies in a museum. Mole Guy points. Gaginto comes down on
-- it ("Blast"), and the whole mountain blows apart.

local FX = require(script.Parent.FighterScene)
local SceneKeeper = require(script.Parent.SceneKeeper)
local Art = require(script.Parent.FighterEffects)
local SkinLooks = require(script.Parent.SkinLooks)

local MillionYearNap = { impactLater = true }

local POINT, GROW, EACH = 0.14, 0.2, 0.06
-- UltimateCatalog's FINALES has it too: from the battle's word to Gaginto's paws.
local JUMP = 0.24
-- It has melted by then even if the battle never says so.
local LONGEST = 5
local FEET = Vector2.new(0.5, 1)
local GOLD = Color3.fromRGB(255, 206, 84)
local BLOCK = "Amber"

type Museum = { holder: Frame, spots: { FX.Spot } }

local museums: SceneKeeper.Keeper<Museum> = SceneKeeper.new()

function MillionYearNap.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	MillionYearNap.clear(layer, source)
	local h = FX.holder(layer, "MillionYearNap", 2.4)
	local g = FX.holder(scene.groundLayer, "MillionYearNapVeins", 2.4)
	local home = scene.home()
	local left, right, floor = FX.span(scene.targets, scene.hero)
	scene.holdPose(POINT + GROW + EACH * #scene.hits + 0.25)
	local staff = scene.onHero(SkinLooks.point(scene, "staff", Vector2.new(0.18, 0.95)))
	FX.pop(h, "Staff", p.twinkle, staff, 0, { from = 0.2, to = 1.1, time = 0.4, zIndex = 7 })
	FX.pop(g, "Stamp", p.crack, home + UDim2.fromScale(0.05, 0.01), 0.04, { from = 0.3, to = 0.7, time = 0.7 })

	-- The rocks behind them stay until it's over.
	local museum: Museum = { holder = FX.holder(scene.groundLayer, "Museum", LONGEST), spots = {} }
	museums.keep(layer, source, museum)
	FX.pop(g, "Veins", p.veins, UDim2.fromScale((left + right) / 2, floor), POINT, { from = 0.3, to = 1.6, time = 1 })
	local rocks = { p.shard, p.spire, p.twin, p.crown }
	local count = #scene.hits
	for i, hit in scene.hits do
		local spot = hit.spot
		local t = POINT + EACH * (i - 1)
		local piece = rocks[math.clamp(4 - count + i, 1, 4)]
		if piece then
			FX.after(museum.holder, t, function()
				local art = FX.image("Rock", piece, 3, museum.holder)
				art.AnchorPoint = FEET
				local x = math.min(spot.feet.X.Scale + 0.03, 0.97)
				art.Position = UDim2.fromScale(x, floor - 0.015)
				local scale = 0.8 + 0.12 * i
				local size = UDim2.fromScale(piece.size.X.Scale * scale, piece.size.Y.Scale * scale)
				art.Size = UDim2.fromScale(size.X.Scale, 0)
				FX.tween(art, GROW, { Size = size }, Enum.EasingStyle.Back)
			end)
		end
		FX.pop(h, "Ridge", p.ridge, spot.feet, t, { from = 0.3, to = 0.5, time = 0.4, zIndex = 6, anchor = FEET })
		-- The light runs together round it, and it's shut.
		local shut = t + GROW + 0.04
		for k = -1, 1, 2 do
			local from = spot.center + UDim2.fromScale(0.05 * k, 0.08)
			FX.throw(h, "Light", p.amber, from, spot.center, 0.12, shut - 0.12, function() end, 90 * k)
		end
		FX.after(h, shut, function()
			hit.land()
			if museums.get(layer, source) ~= museum or p.block == nil or scene.waveOver then
				return
			end
			local block = p.block
			-- (As big as whoever is in it.)
			local scale = math.max(spot.width / block.size.X.Scale, spot.height / block.size.Y.Scale) * 1.12
			local art = FX.pin(spot, BLOCK, block, scale, Vector2.new(0, 0.5), 5)
			if art then
				art.ImageTransparency = 0.38
				FX.grow(art, 0.3, 1, 0.12, Enum.EasingStyle.Back)
				FX.sway(art, 0.5, { ImageTransparency = 0.5 })
				table.insert(museum.spots, spot)
			end
		end)
		FX.pop(h, "Shut", p.twinkle, spot.center, shut, { from = 0.4, to = 1.2, time = 0.35, zIndex = 9 })
	end
	-- That one. All of it.
	local done = POINT + EACH * count + GROW + 0.12
	FX.say(h, "THERE!", staff - UDim2.fromScale(0, 0.07), 0.08, GOLD, done, 0.5)
	if scene.waveOver then
		FX.after(h, done + 0.3, function()
			MillionYearNap.release(layer, source)
		end)
	end
end

local function open(museum: Museum, seconds: number?)
	for _, spot in museum.spots do
		FX.unpin(spot, BLOCK, seconds)
	end
end

function MillionYearNap.update(layer: Frame, ground: Frame, context: FX.Later)
	local p = context.pieces
	local h = FX.holder(layer, "NapOver", 2.2)
	local g = FX.holder(ground, "NapOverFloor", 2.2)
	local mine = museums.take(layer, context.source)
	local line = if #context.spots > 0 then context.spots else context.line()
	if #line == 0 then
		for _, museum in mine do
			open(museum)
			museum.holder:Destroy()
		end
		return
	end
	local left, right, floor = FX.span(line, context.hero)
	local middle = UDim2.fromScale((left + right) / 2, floor + 0.02)
	local home = context.home()

	-- Forty tons, in the air.
	if context.alive and context.pose then
		local flyer = FX.flyer(h, context.pose, home)
		context.setHidden(true, flyer)
		local on = UDim2.fromScale(math.max(left - 0.02, home.X.Scale), floor)
		FX.hop(flyer, on, JUMP, 0.34)
		FX.after(h, JUMP + 0.4, function()
			FX.hop(flyer, context.home(), 0.28, 0.16)
		end)
		FX.after(h, JUMP + 0.68, function()
			flyer.frame:Destroy()
			context.setHidden(false)
		end)
	end
	FX.after(h, JUMP, function()
		for _, museum in mine do
			open(museum)
			museum.holder:Destroy()
		end
		context.impact(middle - UDim2.fromScale(0, 0.16))
	end)
	Art.wash(g, Color3.fromRGB(46, 28, 4), 0.5, JUMP + 0.45)
	FX.pop(h, "Mountain", p.mountain, middle, JUMP, { from = 0.25, to = 1.7, time = 0.9, zIndex = 6, anchor = FEET })
	FX.pop(h, "Burst", p.burst, middle - UDim2.fromScale(0, 0.1), JUMP, { from = 0.4, to = 2, time = 0.4, zIndex = 9 })
	FX.pop(g, "Veins", p.veins, middle, JUMP, { from = 0.5, to = 1.9, time = 0.9 })
	for i, spot in line do
		FX.pop(h, "Free", p.burst, spot.center, JUMP + 0.02 * i, { from = 0.3, to = 0.85, time = 0.35, zIndex = 8 })
		for k = -1, 1, 2 do
			local to = spot.feet + UDim2.fromScale(0.06 * k, 0.01)
			FX.arc(h, "Amber", if k > 0 then p.amber else p.boulder, spot.center, to, 0.2, 0.6, JUMP, 200 * k)
		end
		FX.after(h, JUMP, function()
			FX.carry(h, spot, 0.5, function(s)
				return UDim2.fromScale(0, -0.13 * math.sin(s * math.pi)), 26 * math.sin(s * math.pi)
			end)
		end)
	end
end

function MillionYearNap.release(layer: Frame, source: number?)
	for _, museum in museums.take(layer, source) do
		open(museum, 0.2)
		for _, art in museum.holder:GetChildren() do
			if art:IsA("ImageLabel") then
				FX.tween(art, 0.25, { ImageTransparency = 1 })
			end
		end
		FX.after(museum.holder, 0.25, function()
			museum.holder:Destroy()
		end)
	end
end

function MillionYearNap.clear(layer: Frame, source: number?)
	for _, museum in museums.take(layer, source) do
		open(museum)
		museum.holder:Destroy()
	end
end

return MillionYearNap
