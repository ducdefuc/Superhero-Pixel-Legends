--!strict
-- Living Catastrophe's Table Flip: he digs in and heaves. The slab with the whole line on it goes up, stands on its
-- edge and turns over, and there are enemies and rocks all over the sky. Then everything lands ("Blast").

local FX = require(script.Parent.FighterScene)
local SceneKeeper = require(script.Parent.SceneKeeper)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

local TableFlip = {}

local JUMP, HEAVE = 0.22, 0.2
-- From the heave to the slab on its edge, and from there to its top.
local EDGE, TOP = 0.17, 0.3
-- UltimateCatalog's FINALES has it too: how long it falls.
local FALL = 0.12
-- The battle's word on it comes this long after the cast (HeroDefinitions' delayedBlast), so that's when the
-- enemies come down too.
local LANDS = 1.2
local LONGEST = 5
local FEET = Vector2.new(0.5, 1)

type Slab = { holder: Frame, art: ImageLabel, wide: number }

local slabs: SceneKeeper.Keeper<Slab> = SceneKeeper.new()

function TableFlip.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	TableFlip.clear(layer, source)
	local h = FX.holder(layer, "TableFlip", 3)
	local g = FX.holder(scene.groundLayer, "TableFlipFloor", 3)
	local home = scene.home()
	local left, right, floor = FX.span(scene.targets, scene.hero)
	local middle = UDim2.fromScale((left + right) / 2, floor)
	local wide = math.max(right - left + 0.18, 0.32)

	-- Over to the edge of it.
	local flyer = FX.flyer(h, scene.poses.ultimate, home)
	scene.setHidden(true, flyer)
	local edge = UDim2.fromScale(math.max(left - wide * 0.08 - scene.hero.width * 0.55, home.X.Scale), floor)
	FX.hop(flyer, edge, JUMP - 0.02, 0.12)
	FX.pop(g, "Dig", p.ring, edge, JUMP, { from = 0.2, to = 0.6, time = 0.4 })
	FX.pop(h, "Claws", p.spikes, edge + UDim2.fromScale(0.05, 0.01), JUMP, {
		from = 0.3,
		to = 0.6,
		time = 0.4,
		zIndex = 7,
		anchor = FEET,
	})
	FX.pop(g, "Veins", p.veins, middle, JUMP + 0.02, { from = 0.4, to = 1.5, time = HEAVE + 0.2 })

	-- The ground they stand on.
	local lift = JUMP + HEAVE
	local slab = p.slab
	if slab then
		local holder = FX.holder(scene.groundLayer, "Slab", LONGEST)
		local art = FX.image("Slab", slab, 5, holder)
		art.Size = UDim2.fromScale(wide, slab.size.Y.Scale * 1.15)
		art.Position = middle + UDim2.fromScale(0, 0.03)
		art.ImageTransparency = 1
		slabs.keep(layer, source, { holder = holder, art = art, wide = wide })
		FX.tweenLater(JUMP, art, 0.08, { ImageTransparency = 0 })
		-- It gives a little, and then all at once.
		FX.tweenLater(JUMP + 0.08, art, HEAVE - 0.08, {
			Rotation = 6,
			Position = middle + UDim2.fromScale(0, 0.01),
		}, Enum.EasingStyle.Sine)
		FX.tweenLater(lift, art, EDGE, {
			Rotation = 90,
			Position = middle + UDim2.fromScale(0.04, -0.24),
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		FX.tweenLater(lift + EDGE, art, TOP, {
			Rotation = 180,
			Position = middle + UDim2.fromScale(0, -0.52),
		})
	end
	FX.after(h, lift, function()
		FX.showPose(flyer, scene.poses.attack)
	end)
	FX.pop(g, "Under", p.eruption, middle + UDim2.fromScale(0, 0.03), lift + 0.02, {
		from = 0.3,
		to = 1.35,
		time = 0.7,
		anchor = FEET,
	})
	FX.pop(h, "Heave", p.geyser, edge + UDim2.fromScale(0.07, 0.01), lift, {
		from = 0.3,
		to = 0.95,
		time = 0.5,
		zIndex = 7,
		anchor = FEET,
	})
	local flip = lift + EDGE * 0.6
	FX.after(h, flip, function()
		scene.impact(middle - UDim2.fromScale(0, 0.15))
	end)
	local down = math.max(LANDS + FALL - lift, 0.5)
	for i, hit in scene.hits do
		local spot = hit.spot
		local side = if i % 2 == 0 then -1 else 1
		FX.after(h, lift, function()
			-- Up over his head, turning, and down again with everything else.
			FX.carry(h, spot, down, function(s)
				local up = math.sin(math.min(s * 1.04, 1) * math.pi)
				local high = 0.3 + 0.045 * ((i * 2) % 5)
				return UDim2.fromScale(0.05 * side * up, -high * up), 360 * s * side
			end)
		end)
		FX.after(h, flip + 0.02 * (i - 1), hit.land)
		FX.pop(h, "Star", p.star, spot.center - UDim2.fromScale(0, 0.06), flip + 0.02 * (i - 1), {
			from = 0.3,
			to = 1,
			time = 0.3,
			zIndex = 8,
		})
	end
	for i = -3, 3 do
		if i ~= 0 then
			local from = middle + UDim2.fromScale(wide * i / 8, 0)
			local to = middle + UDim2.fromScale(wide * i / 5, 0.02)
			local height = 0.34 + 0.05 * math.abs(i)
			FX.arc(h, "Chunk", if i % 2 == 0 then p.chunks else p.stone, from, to, height, 0.85, lift + 0.04, 120 * i)
		end
	end
	-- He steps back and watches.
	FX.after(h, lift + EDGE + 0.12, function()
		FX.showPose(flyer, scene.poses.idle)
		FX.hop(flyer, scene.home(), 0.26, 0.08)
	end)
	FX.after(h, lift + EDGE + 0.4, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
	if scene.waveOver then
		FX.after(h, lift + EDGE + TOP, function()
			TableFlip.release(layer, source)
		end)
	end
end

function TableFlip.update(layer: Frame, ground: Frame, context: FX.Later)
	local p = context.pieces
	local line = if #context.spots > 0 then context.spots else context.line()
	local h = FX.holder(layer, "TableLands", 1.8)
	local g = FX.holder(ground, "TableLandsFloor", 1.8)
	local mine = slabs.take(layer, context.source)
	if #line == 0 then
		for _, slab in mine do
			slab.holder:Destroy()
		end
		return
	end
	local left, right, floor = FX.span(line, context.hero)
	local middle = UDim2.fromScale((left + right) / 2, floor)
	local wide = right - left + 0.18
	for _, slab in mine do
		-- (Up there too long, and it's gone already.)
		if slab.holder.Parent == nil then
			continue
		end
		local art = slab.art
		wide = slab.wide
		-- In front of them now: it comes down on top.
		slab.holder.Parent = h
		art.ZIndex = 8
		local on = middle - UDim2.fromScale(0, 0.03)
		FX.tween(art, FALL, { Position = on, Rotation = 184 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		FX.fade(art, 0.25, FALL + 0.12)
	end
	FX.after(h, FALL, function()
		SoundPlayer.play("ult_explosion_big")
	end)
	FX.pop(h, "Dust", p.dust, middle + UDim2.fromScale(0, 0.03), FALL, {
		from = 0.4,
		to = 1.7,
		time = 0.8,
		zIndex = 9,
		anchor = FEET,
	})
	FX.pop(g, "Surge", p.surge, middle + UDim2.fromScale(0, 0.03), FALL, {
		from = 0.4,
		to = 1.5,
		time = 0.6,
		anchor = FEET,
	})
	FX.pop(g, "Ring", p.ring, middle, FALL, { from = 0.4, to = 1.5, time = 0.6 })
	for i = -2, 2 do
		if i ~= 0 then
			local to = middle + UDim2.fromScale(wide * i / 3.4, 0.02)
			FX.arc(h, "Bounce", p.chunks, middle - UDim2.fromScale(0, 0.04), to, 0.14, 0.5, FALL, 130 * i)
		end
	end
end

function TableFlip.release(layer: Frame, source: number?)
	for _, slab in slabs.take(layer, source) do
		if slab.art.Parent then
			FX.tween(slab.art, 0.2, { ImageTransparency = 1 })
			FX.after(slab.holder, 0.2, function()
				slab.holder:Destroy()
			end)
		end
	end
end

function TableFlip.clear(layer: Frame, source: number?)
	for _, slab in slabs.take(layer, source) do
		slab.holder:Destroy()
	end
end

return TableFlip
