--!strict
-- Twilight Templar's Round Table: a purple disc snaps into place in front of every hero. When the time's up they
-- fly together over the enemies ("Blast"), and there it is, flat as a table and as wide as the line. He lets go.

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SceneKeeper = require(script.Parent.SceneKeeper)
local Art = require(script.Parent.FighterEffects)
local SkinLooks = require(script.Parent.SkinLooks)

local RoundTable = { noHits = true, onScreen = true, impactLater = true }

local RAISE, EACH = 0.22, 0.07
-- UltimateCatalog's FINALES has their sum: the discs fly together, the table's there, and it falls.
local GATHER, TABLE, FALL = 0.2, 0.16, 0.12
local HIGH = 0.42
-- They're gone by then even if the battle never says so (it goes on in the next wave).
local LONGEST = 24
local DISC = "RoundDisc"

type Discs = { spots: { FX.Spot } }

local tables: SceneKeeper.Keeper<Discs> = SceneKeeper.new()

local function give(discs: Discs, spot: FX.Spot, p: { [string]: FX.Piece })
	local art = FX.pin(spot, DISC, p.disc, 0.62, Vector2.new(0.44, 0.45), 7)
	if art then
		table.insert(discs.spots, spot)
		-- It stands a little turned, so it looks round.
		art.Size = UDim2.fromScale(art.Size.X.Scale * 0.62, art.Size.Y.Scale)
		art.ImageTransparency = 0.08
		FX.grow(art, 1.9, 1, 0.12)
		FX.sway(art, 0.7, { ImageTransparency = 0.35 })
	end
end

function RoundTable.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	RoundTable.release(layer, source)
	local h = FX.holder(layer, "RoundTable", 2)
	local g = FX.holder(scene.groundLayer, "RoundTableSeal", 2)
	local team = FX.living(scene)
	scene.holdPose(RAISE + EACH * #team + 0.4)
	FX.pop(g, "Table", p.table, scene.hero.center, 0, { from = 0.2, to = 1.05, time = 0.7, rotation = 45 })
	FX.pop(h, "Swirl", p.swirl, scene.hero.center, 0.05, { from = 0.3, to = 1.1, time = 0.45, zIndex = 6 })
	local discs: Discs = { spots = {} }
	tables.keep(layer, source, discs)
	for i, spot in team do
		local t = RAISE + EACH * (i - 1)
		local at = FX.on(spot, Vector2.new(0.44, 0.45))
		FX.throw(h, "Seal", p.seal, scene.hero.center, at, 0.1, t - 0.1, function() end, 180)
		FX.pop(h, "Snap", p.star, at, t, { from = 0.3, to = 0.85, time = 0.3, zIndex = 8 })
		FX.pop(g, "Under", p.rim, spot.feet, t, { from = 0.2, to = 0.4, time = 0.5 })
		FX.after(h, t, function()
			if tables.get(layer, source) == discs then
				give(discs, spot, p)
			end
		end)
	end
	FX.after(h, RAISE + EACH * #team, scene.heal)
	SceneClock.delay(LONGEST, function()
		if tables.get(layer, source) == discs then
			RoundTable.release(layer, source)
		end
	end)
end

function RoundTable.update(layer: Frame, ground: Frame, context: FX.Later)
	local p = context.pieces
	local from: { UDim2 } = {}
	for _, discs in tables.take(layer, context.source) do
		for _, spot in discs.spots do
			if FX.standing(spot) then
				table.insert(from, FX.on(spot, Vector2.new(0.44, 0.45)))
			end
			FX.unpin(spot, DISC)
		end
	end
	if #from == 0 then
		table.insert(from, context.hero.center)
	end
	local top = p.table
	if #context.spots == 0 or top == nil then
		return
	end
	local h = FX.holder(layer, "TableFalls", 2.2)
	local g = FX.holder(ground, "TableFallsFloor", 2.2)
	context.strike()
	local left, right, floor = FX.span(context.spots, context.hero)
	local x = (left + right) / 2
	local over = UDim2.fromScale(x, floor - HIGH)
	Art.wash(g, SkinLooks.wash(context, Color3.fromRGB(26, 6, 40)), 0.5, GATHER + TABLE + FALL + 0.35)
	for i, at in from do
		FX.lob(h, "Disc", p.disc, at, over, 0.1 + 0.02 * i, GATHER, 0, 0.7, function() end)
	end
	-- They're one: it opens, tips over, and it's a table.
	local wide = math.max(right - left + 0.18, 0.34)
	local land = GATHER + TABLE + FALL
	FX.after(h, GATHER - 0.02, function()
		local art = FX.image("Table", top, 8, h)
		art.Position = over
		local tall = top.size.Y.Scale * 0.62
		art.Size = UDim2.fromScale(top.size.X.Scale * 0.5, top.size.Y.Scale * 0.8)
		FX.tween(art, TABLE * 0.8, { Size = UDim2.fromScale(wide, tall) }, Enum.EasingStyle.Back)
		FX.tweenLater(TABLE + 0.02, art, FALL, {
			Position = UDim2.fromScale(x, floor - 0.05),
			Size = UDim2.fromScale(wide * 1.05, tall * 0.8),
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		FX.fade(art, 0.3, TABLE + FALL + 0.2)
	end)
	FX.pop(h, "One", p.star, over, GATHER, { from = 0.3, to = 1.3, time = 0.3, zIndex = 9 })
	FX.after(h, land, function()
		context.impact(UDim2.fromScale(x, floor - 0.08))
	end)
	FX.pop(h, "Nova", p.nova, UDim2.fromScale(x, floor - 0.1), land, { from = 0.3, to = 1.75, time = 0.6, zIndex = 7 })
	FX.pop(g, "Rim", p.rim, UDim2.fromScale(x, floor), land, { from = 0.5, to = 1.9, time = 0.7 })
	for i, spot in context.spots do
		FX.pop(h, "Hit", p.star, spot.center, land + 0.02 * i, { from = 0.3, to = 0.9, time = 0.3, zIndex = 9 })
		FX.after(h, land, function()
			if not spot.boss and FX.standing(spot) then
				-- Under it.
				FX.reshape(spot, 0.05, { wide = 1.25, tall = 0.5 })
				FX.after(h, 0.34, function()
					FX.reshape(spot, 0.25, {}, Enum.EasingStyle.Back)
				end)
			end
		end)
	end
	for i = -2, 2 do
		if i ~= 0 then
			local to = UDim2.fromScale(x + 0.09 * i, floor + 0.02)
			FX.arc(h, "Bits", p.bits, UDim2.fromScale(x, floor - 0.1), to, 0.16, 0.5, land, 90 * i)
		end
	end
end

function RoundTable.release(layer: Frame, source: number?)
	for _, discs in tables.take(layer, source) do
		for _, spot in discs.spots do
			FX.unpin(spot, DISC, 0.2)
		end
	end
end

RoundTable.clear = RoundTable.release

return RoundTable
