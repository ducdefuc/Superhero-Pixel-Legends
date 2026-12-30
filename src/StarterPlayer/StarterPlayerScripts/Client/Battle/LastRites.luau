--!strict
-- Arkangel's Last Rites: his wings open and a volley of steel feathers goes through the whole line. One stays
-- over each enemy's head and turns, point down. Four turns, and it drops ("Blast").

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SceneKeeper = require(script.Parent.SceneKeeper)

local LastRites = {}

local OPEN, CROSS = 0.28, 0.4
local QUILL = "LastRitesQuill"
-- UltimateCatalog's FINALES has it too: how long a feather takes to come down.
local DROP = 0.14
local TURNS, TURN = 4, 1
local FEET = Vector2.new(0.5, 1)
-- Over the head and its bars, in heights of the fighter.
local OVER = 0.62

-- Who has one over its head, by hero.
local hung: SceneKeeper.Keeper<{ ImageLabel }> = SceneKeeper.new()

local function hang(list: { ImageLabel }, spot: FX.Spot, piece: FX.Piece?)
	local root = spot.root
	if piece == nil or root == nil or root.Parent == nil or not FX.standing(spot) then
		return
	end
	LastRites.fallen(root)
	local art = FX.image(QUILL, piece, 7, root)
	local size = UDim2.fromScale(piece.size.X.Scale / spot.width, piece.size.Y.Scale / spot.height)
	art.Position = UDim2.fromScale(0.5, -OVER - 0.5)
	art.Size = size
	art.ImageTransparency = 1
	FX.tween(art, 0.22, { Position = UDim2.fromScale(0.5, -OVER), ImageTransparency = 0 }, Enum.EasingStyle.Back)
	table.insert(list, art)
	-- It turns about its own point: thin, and wide again.
	for i = 0, TURNS * 2 - 1 do
		local thin = UDim2.fromScale(size.X.Scale * 0.12, size.Y.Scale)
		SceneClock.delay(0.25 + TURN / 2 * i, function()
			if art.Parent and art.Name == QUILL then
				FX.tween(art, TURN / 4, { Size = thin }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
				FX.tweenLater(TURN / 4, art, TURN / 4, { Size = size }, Enum.EasingStyle.Sine)
			end
		end)
	end
end

function LastRites.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	LastRites.clear(layer, source)
	local h = FX.holder(layer, "LastRites", 2.4)
	local g = FX.holder(scene.groundLayer, "LastRitesWings", 2.4)
	scene.holdPose(0.95)
	local chest = scene.hero.center - UDim2.fromScale(0, scene.hero.height * 0.15)
	local tint = FX.shade(g, Color3.fromRGB(8, 14, 30))
	FX.tween(tint, 0.25, { BackgroundTransparency = 0.5 })
	FX.tweenLater(0.8, tint, 0.35, { BackgroundTransparency = 1 })

	-- Both wings, all their feathers out.
	FX.pop(g, "Wing", p.fan, chest, 0.02, { from = 0.2, to = 1.35, time = 0.75, zIndex = 2 })
	FX.pop(g, "Glint", p.star, chest, 0.1, { from = 0.4, to = 2.2, time = 0.4, zIndex = 1 })
	FX.pop(h, "Down", p.down, chest, 0.12, { from = 0.5, to = 1.7, time = 0.7, zIndex = 3 })

	-- Through all of them.
	local left, right = FX.span(scene.targets, scene.hero)
	local from = scene.heroFront
	local middle = FX.middle(scene.targets)
	local ends = right + 0.2
	local far = math.max(ends - from.X.Scale, 0.1)
	for i, off in { 0, -0.075, 0.06, -0.02 } do
		local start = UDim2.fromScale(from.X.Scale, from.Y.Scale + off * 0.4)
		FX.throw(
			h,
			"Volley",
			p.volley,
			start,
			UDim2.fromScale(ends, middle.Y.Scale + off),
			CROSS,
			OPEN + 0.06 * (i - 1),
			function() end
		)
	end
	FX.pop(h, "Swing", p.sweep, from, OPEN - 0.05, { from = 0.4, to = 1, time = 0.3, zIndex = 6 })
	local quills = {}
	hung.keep(layer, source, quills)
	local first = math.huge
	for index, spot in scene.targets do
		local t = OPEN + CROSS * math.clamp((spot.center.X.Scale - from.X.Scale) / far, 0, 1)
		first = math.min(first, t)
		FX.after(h, t, function()
			for _, hit in FX.hitsOn(scene, index) do
				hit.land()
			end
		end)
		FX.pop(
			h,
			"Cut",
			p.cross,
			spot.center,
			t,
			{ from = 0.3, to = 0.95, time = 0.32, zIndex = 6, rotation = 20 * index }
		)
		FX.pop(h, "Down", p.down, spot.center, t + 0.06, { from = 0.5, to = 1.2, time = 0.5, zIndex = 7 })
		FX.after(h, t + 0.3, function()
			if hung.get(layer, source) == quills then
				hang(quills, spot, p.quill)
			end
		end)
	end
	FX.after(h, OPEN + CROSS * math.clamp(((left + right) / 2 - from.X.Scale) / far, 0, 1), function()
		scene.impact(middle)
	end)
end

-- The sentence is carried out.
function LastRites.update(layer: Frame, _ground: Frame, context: FX.Later)
	LastRites.clear(layer, context.source)
	if #context.spots == 0 then
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "LastRitesDrop", 1.3)
	for i, spot in context.spots do
		local over = spot.center - UDim2.fromScale(0, spot.height * (0.5 + OVER))
		if p.quill then
			local art = FX.image("Quill", p.quill, 8, h)
			art.Position = over
			FX.tween(art, 0.05, { Position = over - UDim2.fromScale(0, 0.02) })
			FX.tweenLater(
				0.05,
				art,
				DROP - 0.05,
				{ Position = spot.center },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			FX.fade(art, 0.12, DROP + 0.05)
		end
		FX.pop(
			h,
			"Star",
			p.star,
			spot.center,
			DROP,
			{ from = 0.5, to = 1.7, time = 0.32, zIndex = 7, rotation = 20 * i }
		)
		FX.pop(h, "Bloom", if i % 2 == 1 then p.bloom else p.thorn, spot.feet, DROP + 0.02, {
			from = 0.35,
			to = if i % 2 == 1 then 0.75 else 0.9,
			time = 0.5,
			zIndex = 8,
			anchor = FEET,
		})
	end
	FX.after(h, DROP, function()
		context.impact(FX.middle(context.spots))
	end)
end

function LastRites.fallen(root: Frame)
	local art = root:FindFirstChild(QUILL)
	if art then
		art:Destroy()
	end
end

function LastRites.release(layer: Frame, source: number?)
	for _, quills in hung.take(layer, source) do
		for _, art in quills do
			if art.Parent then
				art.Name = "LastRitesOver"
				FX.tween(art, 0.2, { ImageTransparency = 1 })
				SceneClock.delay(0.2, art.Destroy, art)
			end
		end
	end
end

function LastRites.clear(layer: Frame, source: number?)
	for _, quills in hung.take(layer, source) do
		for _, art in quills do
			art:Destroy()
		end
	end
end

return LastRites
