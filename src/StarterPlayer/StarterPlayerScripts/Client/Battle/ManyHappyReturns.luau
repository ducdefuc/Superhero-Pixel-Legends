--!strict
-- Bladetooth's Many Happy Returns: he tears through the line and out of the picture. Two eyes glint behind the
-- enemies. Then he comes back through them the other way ("Blast"): for a moment nothing happens, and then the
-- golden cross opens on every one of them.

local FX = require(script.Parent.FighterScene)
local SceneKeeper = require(script.Parent.SceneKeeper)

-- (`stays`: he's still gone when the scene ends.)
local ManyHappyReturns = { impactLater = true, stays = true }

local CROUCH, RUN = 0.2, 0.2
-- UltimateCatalog's FINALES has it too: from the blast to its hits. He's through a little earlier.
local BACK, THROUGH = 0.22, 0.15
local BLINK = 0.8
-- He's back by then even if the battle never says so.
local LONGEST = 5
local FEET = Vector2.new(0.5, 1)

type Lurker = { holder: Frame, flyer: FX.Flyer, eyes: { ImageLabel }, show: () -> () }

local lurkers: SceneKeeper.Keeper<Lurker> = SceneKeeper.new()

local function blink(lurker: Lurker, open: UDim2)
	for _, eye in lurker.eyes do
		if eye.Parent then
			FX.tween(eye, 0.05, { Size = UDim2.fromScale(open.X.Scale, 0) })
			FX.tweenLater(0.08, eye, 0.06, { Size = open })
		end
	end
	FX.after(lurker.holder, BLINK, function()
		blink(lurker, open)
	end)
end

function ManyHappyReturns.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	ManyHappyReturns.clear(layer, source)
	scene.heal()
	local home = scene.home()
	local h = FX.holder(layer, "ManyHappyReturns", LONGEST + 1)
	local g = FX.holder(scene.groundLayer, "ManyHappyReturnsFloor", 1.6)
	local _, right, floor = FX.span(scene.targets, scene.hero)
	local out = UDim2.fromScale(math.max(right + 0.14, 1.08), floor)
	local flyer = FX.flyer(h, scene.poses.ultimate, home)
	scene.setHidden(true, flyer)
	local lurker: Lurker = {
		holder = h,
		flyer = flyer,
		eyes = {},
		show = function()
			scene.setHidden(false)
		end,
	}
	lurkers.keep(layer, source, lurker)
	FX.after(h, LONGEST, function()
		if lurkers.get(layer, source) == lurker then
			ManyHappyReturns.release(layer, source)
		end
	end)
	if scene.waveOver then
		-- Nobody left to come back for.
		FX.after(h, CROUCH + RUN + 0.35, function()
			ManyHappyReturns.release(layer, source)
		end)
	end

	-- The claws come out.
	FX.pop(h, "Glint", p.glint, scene.onHero(Vector2.new(0.42, 0.4)), 0.02, { from = 0.2, to = 1.1, time = CROUCH })
	FX.pop(g, "Kick", p.rocks, home, CROUCH, { from = 0.4, to = 0.7, time = 0.4, anchor = FEET })
	FX.after(h, CROUCH, function()
		FX.showPose(flyer, scene.poses.attack)
		FX.tween(flyer.frame, RUN, { Position = out }, Enum.EasingStyle.Linear)
	end)
	local chest = UDim2.fromScale(0, scene.hero.height * 0.45)
	for i = 0, 1 do
		FX.throw(
			h,
			"Rush",
			if i == 0 then p.rush else p.dash,
			home - chest - UDim2.fromScale(0.05, 0),
			out - chest - UDim2.fromScale(0.05, 0),
			RUN,
			CROUCH + 0.03 * i,
			function() end
		)
	end
	local marks = { p.claws, p.rake, p.hook, p.arcs }
	local whole = out.X.Scale - home.X.Scale
	for i, hit in scene.hits do
		local share = math.clamp((hit.spot.feet.X.Scale - home.X.Scale) / whole, 0, 1)
		local t = CROUCH + RUN * share
		FX.after(h, t, function()
			hit.land()
			FX.carry(h, hit.spot, 0.3, function(s)
				return UDim2.fromScale(0.012 * math.sin(s * math.pi), 0), 10 * math.sin(s * math.pi * 2)
			end)
		end)
		FX.pop(h, "Mark", marks[(i - 1) % #marks + 1], hit.spot.center, t, {
			from = 0.35,
			to = 1.15,
			time = 0.45,
			zIndex = 7,
			rotation = if i % 2 == 0 then 12 else -10,
		})
		FX.pop(g, "Track", p.crack, hit.spot.feet, t, { from = 0.3, to = 0.55, time = 0.6 })
	end

	-- Gone. Almost.
	FX.after(h, CROUCH + RUN, function()
		flyer.frame.Visible = false
		if lurkers.get(layer, source) ~= lurker or p.glint == nil then
			return
		end
		local den = UDim2.fromScale(math.clamp(right + 0.085, 0.6, 0.965), floor - 0.12)
		local open = UDim2.fromScale(p.glint.size.X.Scale * 0.42, p.glint.size.Y.Scale * 0.42)
		FX.after(h, 0.3, function()
			for i = -1, 1, 2 do
				local eye = FX.image("Eye", p.glint, 3, h)
				eye.Position = den + UDim2.fromScale(0.018 * i, 0)
				eye.Size = UDim2.fromScale(open.X.Scale, 0)
				table.insert(lurker.eyes, eye)
			end
			blink(lurker, open)
		end)
	end)
end

local function gone(lurker: Lurker)
	for _, eye in lurker.eyes do
		eye:Destroy()
	end
	table.clear(lurker.eyes)
end

function ManyHappyReturns.update(layer: Frame, ground: Frame, context: FX.Later)
	local p = context.pieces
	local h = FX.holder(layer, "ManyMore", 1.6)
	local g = FX.holder(ground, "ManyMoreFloor", 1.6)
	local home = context.home()
	local line = if #context.spots > 0 then context.spots else context.line()
	local _, right, floor = FX.span(line, context.hero)
	local from = UDim2.fromScale(right + 0.13, floor)
	local chest = UDim2.fromScale(0, context.hero.height * 0.45)
	local mine = lurkers.take(layer, context.source)
	if #mine == 0 then
		context.strike()
	end
	for _, lurker in mine do
		gone(lurker)
		local flyer = lurker.flyer
		if context.pose then
			FX.showPose(flyer, FX.facing(context.pose, 1, -1))
		end
		flyer.frame.Position = from
		flyer.frame.Visible = true
		FX.tween(flyer.frame, THROUGH, { Position = home }, Enum.EasingStyle.Linear)
		FX.after(lurker.holder, BACK + 0.12, function()
			lurker.holder:Destroy()
			lurker.show()
		end)
	end
	FX.throw(h, "Rush", p.rush, from - chest, home - chest, THROUGH, 0, function() end)
	if #context.spots == 0 then
		return
	end
	FX.after(h, BACK, function()
		context.impact(FX.middle(context.spots))
	end)
	for i, spot in context.spots do
		-- A thin line where he went through, and then all of it.
		FX.pop(h, "Line", p.streaks, spot.center, 0.02 * i, { from = 0.2, to = 0.6, time = 0.16, zIndex = 7 })
		FX.pop(h, "Cross", p.cross, spot.center, BACK, {
			from = 0.3,
			to = 1.4,
			time = 0.55,
			zIndex = 9,
			rotation = if i % 2 == 0 then 8 else -6,
		})
		FX.pop(h, "Burst", p.burst, spot.feet, BACK + 0.03, {
			from = 0.3,
			to = 0.95,
			time = 0.45,
			zIndex = 6,
			anchor = FEET,
		})
		FX.pop(g, "Crack", p.crack, spot.feet, BACK, { from = 0.3, to = 0.85, time = 0.8 })
		FX.after(h, BACK, function()
			FX.carry(h, spot, 0.42, function(s)
				return UDim2.fromScale(0, -0.07 * math.sin(s * math.pi)), -22 * math.sin(s * math.pi)
			end)
		end)
	end
end

-- The wave is over, or he fell: he jumps back into his place.
function ManyHappyReturns.release(layer: Frame, source: number?)
	for _, lurker in lurkers.take(layer, source) do
		gone(lurker)
		lurker.holder:Destroy()
		lurker.show()
	end
end

ManyHappyReturns.clear = ManyHappyReturns.release

return ManyHappyReturns
