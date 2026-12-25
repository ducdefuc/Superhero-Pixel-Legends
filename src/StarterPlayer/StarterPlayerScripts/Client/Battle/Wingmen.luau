--!strict
-- Jade Falconer's Wingmen: three metal birds take off and circle over the enemies, and each dives at
-- its own on the battle's word ("Dive", a quarter second before its hit). At the end they fall in
-- behind him and all of them cross the line in one comet ("Flight"). The flock outlives the cast's
-- scene, so it's kept here by its hero, until Wingmen.release or Wingmen.clear.

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local RunService = game:GetService("RunService")
local SpriteSheets = require(game:GetService("ReplicatedStorage").Features.Sprites.SpriteSheets)

local Wingmen = { noHits = true }

local FEET = Vector2.new(0.5, 1)
local BIRDS = 3
-- The battle's times (BattleSim's DIVE_SECONDS and FLIGHT_SECONDS).
local DIVE = 0.25
local FLIGHT = 0.75
local CLIMB = 0.42
local ENTER = 0.55
-- Their circle over the enemies, in canvas widths and heights, and its turns a second.
local CIRCLE = Vector2.new(0.15, 0.055)
local SPIN = 0.5
-- They're gone by then even if the battle never says so.
local LONGEST = 14

type Bird = {
	art: ImageLabel,
	phase: number,
	mode: "Climb" | "Circle" | "Dive" | "Gather",
	from: UDim2,
	to: UDim2,
	clock: number,
	time: number,
	last: UDim2,
}
type Flock = {
	holder: Frame,
	birds: { Bird },
	center: UDim2,
	clock: number,
	-- Ends the flight early (its hero is shown again).
	land: (() -> ())?,
}
export type Context = FX.Later

local flocks: { [Frame]: { [number]: Flock } } = setmetatable({}, { __mode = "k" }) :: any

local ART = SpriteSheets.heroes.WingedJuan_A.ultimateEffects

-- Shows one of the bird's pictures, turned to the left if it flies that way.
local function show(art: ImageLabel, pieces: { [string]: FX.Piece }, name: string, left: boolean)
	local piece, source = pieces[name], ART[name]
	if piece == nil then
		return
	end
	art.Image = piece.image
	art.Size = piece.size
	if left and source and source.size then
		art.ImageRectOffset = Vector2.new(source.size.X, 0)
		art.ImageRectSize = Vector2.new(-source.size.X, source.size.Y)
	else
		art.ImageRectOffset = Vector2.zero
		art.ImageRectSize = Vector2.zero
	end
end

local function drop(layer: Frame, source: number)
	local list = flocks[layer]
	local flock = if list then list[source] else nil
	if flock then
		list[source] = nil
		if flock.land then
			flock.land()
		end
		flock.holder:Destroy()
	end
end

-- A new flock for the hero, coming in from behind him.
local function launch(layer: Frame, source: number, pieces: { [string]: FX.Piece }, from: UDim2, center: UDim2): Flock
	drop(layer, source)
	local holder = FX.holder(layer, "Wingmen", LONGEST)
	local flock: Flock = { holder = holder, birds = {}, center = center, clock = 0 }
	flocks[layer] = flocks[layer] or {}
	flocks[layer][source] = flock
	local fly = pieces.fly
	if fly == nil then
		return flock
	end
	for i = 1, BIRDS do
		local start = from + UDim2.fromScale(-0.09 * i, -0.1 * i)
		local art = FX.image("Bird", fly, 7, holder)
		art.Position = start
		table.insert(flock.birds, {
			art = art,
			phase = (i - 1) / BIRDS * math.pi * 2,
			mode = "Climb",
			from = start,
			to = start,
			clock = -0.07 * i,
			time = ENTER,
			last = start,
		})
	end
	local connection: RBXScriptConnection
	connection = SceneClock.connect(RunService.Heartbeat, function(delta: number)
		if holder.Parent == nil then
			connection:Disconnect()
			return
		end
		local dt = delta * SceneClock.rate()
		flock.clock += dt
		for _, bird in flock.birds do
			bird.clock += dt
			local angle = bird.phase + flock.clock * SPIN * math.pi * 2
			local round = flock.center + UDim2.fromScale(math.cos(angle) * CIRCLE.X, math.sin(angle) * CIRCLE.Y)
			local share = math.clamp(bird.clock / bird.time, 0, 1)
			local at = round
			if bird.mode == "Dive" then
				at = FX.lerp(bird.from, bird.to, share ^ 1.5)
			elseif bird.mode == "Climb" then
				at = FX.lerp(bird.from, round, 1 - (1 - share) ^ 2)
				if share >= 1 then
					bird.mode = "Circle"
				end
			elseif bird.mode == "Gather" then
				at = FX.lerp(bird.from, bird.to, 1 - (1 - share) ^ 2)
			end
			local dx, dy = at.X.Scale - bird.last.X.Scale, at.Y.Scale - bird.last.Y.Scale
			bird.last = at
			bird.art.Position = at
			-- They beat their wings, and stretch out when they dive or climb.
			local beat = (flock.clock * 5 + bird.phase) % 1 < 0.5
			local name = if bird.mode == "Dive"
				then "swoop"
				elseif bird.mode == "Climb" and dy < -0.004 then "climb"
				elseif bird.mode == "Gather" then "dash"
				elseif beat then "fly"
				else "up"
			local left = if bird.mode == "Gather" and share >= 1 then false else dx < -0.0002
			show(bird.art, pieces, name, left)
		end
	end)
	return flock
end

local function over(spots: { FX.Spot }): UDim2
	local middle = FX.middle(spots)
	return UDim2.fromScale(math.min(middle.X.Scale, 0.82), middle.Y.Scale - 0.36)
end

function Wingmen.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "WingmenCall", 1.6)
	scene.holdPose(1.1)
	local center = UDim2.fromScale(math.min(scene.enemyFront + 0.2, 0.78), scene.hero.center.Y.Scale - 0.33)
	if scene.enemyFront == math.huge then
		center = UDim2.fromScale(0.7, scene.hero.center.Y.Scale - 0.33)
	end
	-- He whistles, and they're there.
	local lips = scene.onHero(Vector2.new(0.2, 0.85))
	FX.pop(h, "Whistle", p.nick, lips, 0.04, { from = 0.2, to = 0.8, time = 0.22 })
	FX.pop(h, "Whistle", p.nick, lips + UDim2.fromScale(0.03, -0.01), 0.14, { from = 0.2, to = 1.2, time = 0.26 })
	FX.pop(h, "Feathers", p.feathers, scene.hero.center - UDim2.fromScale(0, 0.12), 0.24, { to = 1.8, time = 0.5 })
	FX.pop(h, "Wind", p.gust, scene.hero.center - UDim2.fromScale(0, 0.18), 0.2, { from = 0.4, to = 1.2, time = 0.36 })
	launch(scene.effectLayer, scene.source or 0, p, scene.hero.center - UDim2.fromScale(0.02, 0.06), center)
	FX.after(h, 0.34, function()
		scene.impact(center)
	end)
	if scene.waveOver then
		-- Nobody left to hunt.
		FX.after(h, 1.2, function()
			drop(scene.effectLayer, scene.source or 0)
		end)
	end
end

local function dive(layer: Frame, bird: Bird?, context: Context)
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	if bird then
		bird.mode = "Dive"
		bird.from = bird.last
		bird.to = spot.center - UDim2.fromScale(0, spot.height * 0.12)
		bird.clock, bird.time = 0, DIVE
	end
	local p = context.pieces
	local h = FX.holder(layer, "WingmenDive", DIVE + 0.6)
	FX.pop(
		h,
		"Nick",
		p.nick,
		spot.center,
		DIVE - 0.02,
		{ from = 0.4, to = 1.15, time = 0.24, rotation = 40, zIndex = 6 }
	)
	FX.pop(h, "Feathers", p.feathers, spot.center, DIVE + 0.04, { from = 0.5, to = 1.1, time = 0.4, zIndex = 6 })
	SceneClock.delay(DIVE, function()
		if bird and bird.mode == "Dive" then
			bird.mode = "Climb"
			bird.from = bird.last
			bird.clock, bird.time = 0, CLIMB
		end
	end)
end

local function flight(layer: Frame, ground: Frame, flock: Flock, context: Context)
	local p = context.pieces
	local h = FX.holder(layer, "WingmenFlight", 2.2)
	local g = FX.holder(ground, "WingmenGround", 2.2)
	local home = context.home()
	local height = context.hero.height
	local chest = UDim2.fromScale(0, -height * 0.5)
	-- They fall in behind him, one over the other.
	for i, bird in flock.birds do
		bird.mode = "Gather"
		bird.from = bird.last
		bird.to = home + chest + UDim2.fromScale(-0.05 - 0.02 * (i % 2), 0.1 * (i - 2))
		bird.clock, bird.time = 0, 0.27
	end
	local body = if context.pose then FX.flyer(h, context.pose, home) else nil
	context.setHidden(true, body)
	local landed = false
	local function land()
		if landed then
			return
		end
		landed = true
		flock.land = nil
		h:Destroy()
		context.setHidden(false)
	end
	flock.land = land
	FX.pop(h, "Call", p.nick, home + chest + UDim2.fromScale(0.02, -height * 0.35), 0.02, { to = 1.1, time = 0.24 })

	local right = context.spots[1]
	for _, spot in context.spots do
		if right == nil or spot.feet.X.Scale > right.feet.X.Scale then
			right = spot
		end
	end
	local far = UDim2.fromScale(if right then math.min(right.feet.X.Scale + right.width, 1.04) else 1, home.Y.Scale)
	local start, time = 0.32, 0.42
	FX.after(h, start, function()
		-- One comet, with a wingman on each side of it.
		local wings: { { art: ImageLabel, at: UDim2 } } = {}
		local comet = p.comet and FX.image("Comet", p.comet, 6, h)
		if comet then
			FX.grow(comet, 0.5, 1.15, 0.14)
			table.insert(wings, { art = comet, at = UDim2.fromScale(0.02, 0) })
		end
		for side = -1, 1, 2 do
			local streak = p.streak and FX.image("Streak", p.streak, 5, h)
			if streak then
				table.insert(wings, { art = streak, at = UDim2.fromScale(-0.07, 0.13 * side) })
			end
		end
		for _, bird in flock.birds do
			bird.art.Visible = false
		end
		local puff = 0
		FX.travel(h, time, function(t)
			local feet = FX.lerp(home, far, t ^ 1.25) - UDim2.fromScale(0, 0.05 * math.sin(t * math.pi))
			if body then
				body.frame.Position = feet
			end
			for _, wing in wings do
				wing.art.Position = feet + chest + wing.at
			end
			if t >= puff then
				puff = t + 0.22
				FX.pop(
					h,
					"Wind",
					p.gust,
					feet + chest - UDim2.fromScale(0.08, 0),
					0,
					{ to = 1.3, time = 0.3, zIndex = 3 }
				)
			end
			if t >= 1 then
				for _, wing in wings do
					FX.fade(wing.art, 0.16, 0)
				end
			end
		end)
	end)
	FX.after(h, FLIGHT, function()
		context.impact(FX.middle(context.spots))
	end)
	local x, y = 0, 0
	for i, spot in context.spots do
		x += spot.feet.X.Scale / #context.spots
		y += spot.feet.Y.Scale / #context.spots
		FX.pop(
			h,
			"Cut",
			p.cut,
			spot.center,
			FLIGHT - 0.06 + 0.02 * i,
			{ from = 0.3, to = 1.05, time = 0.4, zIndex = 7 }
		)
		FX.pop(
			h,
			"Star",
			p.star,
			spot.center,
			FLIGHT + 0.04 + 0.02 * i,
			{ from = 0.3, to = 0.95, time = 0.34, zIndex = 6 }
		)
		FX.pop(h, "Feathers", p.feathers, spot.center, FLIGHT + 0.1, { from = 0.6, to = 1.8, time = 0.6, zIndex = 7 })
	end
	FX.pop(g, "Ground", p.ground, UDim2.fromScale(x, y + 0.02), FLIGHT, {
		anchor = FEET,
		from = 0.3,
		to = 1.3,
		time = 0.65,
	})
	FX.after(h, FLIGHT + 0.35, function()
		if body then
			FX.hop(body, context.home(), 0.36, 0.2)
		end
	end)
	SceneClock.delay(FLIGHT + 0.74, function()
		land()
		flock.holder:Destroy()
		local list = flocks[layer]
		if list and list[context.source] == flock then
			list[context.source] = nil
		end
	end)
end

-- The birds fly off, and the hero is back if he was with them.
local function leave(layer: Frame, source: number, flock: Flock)
	if flock.land then
		flock.land()
	end
	flocks[layer][source] = nil
	for i, bird in flock.birds do
		bird.mode = "Gather"
		bird.from = bird.last
		bird.to = UDim2.fromScale(1.15 + 0.05 * i, -0.2)
		bird.clock, bird.time = 0, 0.9
	end
	SceneClock.delay(0.9, flock.holder.Destroy, flock.holder)
end

-- The battle's word on a flock (its Wingmen events).
function Wingmen.update(layer: Frame, ground: Frame, context: Context)
	local list = flocks[layer]
	local flock = if list then list[context.source] else nil
	if context.stage == "Leave" then
		if flock then
			leave(layer, context.source, flock)
		end
		return
	end
	if flock == nil or flock.holder.Parent == nil then
		-- The cast wasn't on this screen.
		flock = launch(layer, context.source, context.pieces, context.hero.center, over(context.spots))
	end
	local birds = flock :: Flock
	if context.stage == "Dive" then
		dive(layer, birds.birds[context.bird or 1], context)
	elseif context.stage == "Flight" then
		flight(layer, ground, birds, context)
	end
end

-- The wave is over: every flock flies off, but one on its last flight finishes it (its hits may be
-- what won the wave).
function Wingmen.release(layer: Frame)
	for source, flock in table.clone(flocks[layer] or {}) do
		if flock.land == nil then
			leave(layer, source, flock)
		end
	end
end

-- Takes every flock on the layer away at once (the screen closes).
function Wingmen.clear(layer: Frame)
	local sources = {}
	for source in flocks[layer] or {} do
		table.insert(sources, source)
	end
	for _, source in sources do
		drop(layer, source)
	end
end

return Wingmen
