--!strict
-- Titanium Guy's Belly Flop: he points both cannons at the ground and fires. Up he goes, out of the top of
-- the screen. His shadow slides over to the enemies and grows, and then he comes down on all of them, flat
-- (the battle's "FlopLand"). He gets up as if nothing happened.

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SceneKeeper = require(script.Parent.SceneKeeper)

local BellyFlop = { noHits = true, onScreen = true, impactLater = true }

local AIM, RISE = 0.1, 0.3
-- UltimateCatalog's FINALES has it too.
local FALL = 0.12
local LIE, HOP = 0.45, 0.3
local ROWS = 9
-- He's back by then even if the battle never says so (a scene can hide him no longer than that).
local LONGEST = 2.7

type Jump = {
	holder: Frame,
	ground: Frame,
	flyer: FX.Flyer,
	shadow: CanvasGroup,
	poses: { idle: FX.Pose, ultimate: FX.Pose, down: FX.Pose? },
	home: () -> UDim2,
	-- Shows the hero again.
	show: () -> (),
}

local jumps: SceneKeeper.Keeper<Jump> = SceneKeeper.new()

local function finish(jump: Jump)
	jump.show()
	jump.holder:Destroy()
	jump.ground:Destroy()
end

-- A piece under the flyer, pointing down, `at` of his height below his middle.
local function under(flyer: FX.Flyer, name: string, piece: FX.Piece?, at: number, scale: number): ImageLabel?
	if piece == nil then
		return nil
	end
	local art = FX.image(name, piece, 3, flyer.frame)
	local frame = flyer.frame.Size
	art.Size = UDim2.fromScale(piece.size.X.Scale * scale / frame.X.Scale, piece.size.Y.Scale * scale / frame.Y.Scale)
	art.Position = UDim2.fromScale(0.5, 0.5 + at)
	art.Rotation = 90
	return art
end

-- His shadow at `feet`: rows of pixels, widest in the middle.
local function shade(feet: UDim2): CanvasGroup
	local shadow = Instance.new("CanvasGroup")
	shadow.Name = "Shadow"
	shadow.AnchorPoint = Vector2.new(0.5, 0.5)
	shadow.BackgroundTransparency = 1
	shadow.GroupTransparency = 0.6
	shadow.Position = feet
	shadow.ZIndex = 4
	for i = 1, ROWS do
		local across = math.sqrt(1 - ((i - 0.5) / ROWS * 2 - 1) ^ 2)
		local row = Instance.new("Frame")
		row.Name = "Row"
		row.AnchorPoint = Vector2.new(0.5, 0)
		row.BackgroundColor3 = Color3.new(0, 0, 0)
		row.BorderSizePixel = 0
		row.Position = UDim2.fromScale(0.5, (i - 1) / ROWS)
		row.Size = UDim2.new(across, 0, 1 / ROWS, 1)
		row.Parent = shadow
	end
	return shadow
end

function BellyFlop.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	BellyFlop.release(layer, source)
	if scene.waveOver then
		return
	end
	local h = FX.holder(layer, "BellyFlop", LONGEST + 0.6)
	local g = FX.holder(scene.groundLayer, "BellyFlopFloor", LONGEST + 0.6)
	local flyer = FX.flyer(h, scene.poses.ultimate, scene.home())
	local shown = false
	local shadow = shade(scene.home())
	shadow.Size = UDim2.fromScale(scene.hero.width * 0.9, 0.028)
	shadow.Parent = g
	local jump: Jump = {
		holder = h,
		ground = g,
		flyer = flyer,
		shadow = shadow,
		poses = { idle = scene.poses.idle, ultimate = scene.poses.ultimate, down = scene.poses.down },
		home = scene.home,
		show = function()
			if not shown then
				shown = true
				scene.setHidden(false)
			end
		end,
	}
	jumps.keep(layer, source, jump)
	scene.setHidden(true, flyer)
	SceneClock.delay(LONGEST, function()
		if jumps.get(layer, source) == jump then
			BellyFlop.release(layer, source)
		end
	end)

	-- He leans over until the cannons point down, and lifts off on them.
	local feet = scene.home()
	FX.tween(flyer.picture, AIM + 0.06, { Rotation = 80 }, Enum.EasingStyle.Back)
	FX.tween(flyer.frame, AIM, { Position = feet - UDim2.fromScale(0, 0.03) })
	FX.after(h, AIM, function()
		local beam = under(flyer, "Thrust", p.beamA, 0.62, 1.1)
		under(flyer, "Thrust2", p.beamC, 1.25, 1)
		if beam then
			beam.ZIndex = 5
		end
		FX.pop(h, "Blast", p.star, feet, 0, { from = 0.4, to = 1.5, time = 0.32, zIndex = 5 })
		FX.pop(g, "Ring", p.ring, feet, 0, { from = 0.3, to = 0.95, time = 0.4, zIndex = 5 })
		for i = -1, 1, 2 do
			FX.throw(
				h,
				"Dust",
				p.shards,
				feet,
				feet + UDim2.fromScale(0.09 * i, -0.02),
				0.3,
				0.02,
				function() end,
				90 * i
			)
		end
		FX.tween(
			flyer.frame,
			RISE,
			{ Position = UDim2.fromScale(feet.X.Scale + 0.05, -0.3) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
	end)

	-- The shadow gets there before he does.
	local left, right, floor = FX.span(scene.screenEnemies or {}, scene.hero)
	FX.tween(shadow, AIM + RISE, { Size = UDim2.fromScale(0.02, 0.012), GroupTransparency = 0.75 })
	FX.after(h, AIM + RISE, function()
		if jumps.get(layer, source) ~= jump then
			return
		end
		flyer.frame.Visible = false
		FX.tween(shadow, 0.3, {
			Position = UDim2.fromScale((left + right) / 2, floor),
			Size = UDim2.fromScale(right - left + 0.13, 0.075),
			GroupTransparency = 0.4,
		})
	end)
end

-- He falls onto `feet`, flat.
local function drop(jump: Jump, feet: UDim2)
	local flyer = jump.flyer
	for _, child in flyer.frame:GetChildren() do
		if child.Name == "Thrust" or child.Name == "Thrust2" then
			child:Destroy()
		end
	end
	FX.showPose(flyer, jump.poses.ultimate)
	flyer.picture.Rotation = 90
	flyer.frame.Position = UDim2.fromScale(feet.X.Scale, -0.1)
	flyer.frame.Visible = true
	FX.tween(flyer.frame, FALL, { Position = feet }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
end

local function land(layer: Frame, context: FX.Later)
	local jump = jumps.get(layer, context.source)
	if jump == nil or jump.holder.Parent == nil then
		-- The cast wasn't on this screen.
		return
	end
	jumps.take(layer, context.source)
	local p = context.pieces
	local h, g, flyer = jump.holder, jump.ground, jump.flyer
	if context.stage == "FlopBack" then
		-- Nobody left to land on: he comes down where he was.
		drop(jump, jump.home())
		jump.shadow.Visible = false
		FX.after(h, FALL, function()
			FX.pop(h, "Dust", p.star, jump.home(), 0, { from = 0.4, to = 1.2, time = 0.3 })
			finish(jump)
		end)
		return
	end
	local line = context.line()
	local left, right, floor = FX.span(line, context.hero)
	local at = UDim2.fromScale((left + right) / 2, floor + 0.01)
	local body = at - UDim2.fromScale(0, 0.05)
	drop(jump, at)
	FX.after(h, FALL, function()
		jump.shadow.Visible = false
		local down = jump.poses.down
		if down then
			FX.showPose(flyer, down)
			flyer.picture.Rotation = 0
		end
		-- He bounces once himself.
		local rise = 0.035 / flyer.frame.Size.Y.Scale
		FX.tween(flyer.picture, 0.07, { Position = UDim2.fromScale(0, -rise) })
		FX.tweenLater(0.07, flyer.picture, 0.09, { Position = UDim2.fromScale(0, 0) }, nil, Enum.EasingDirection.In)
		context.impact(body)
		FX.pop(
			h,
			"Rocks",
			p.rocks,
			at - UDim2.fromScale(0, 0.02),
			0,
			{ from = 0.4, to = 1.45, time = 0.75, zIndex = 3 }
		)
		FX.pop(h, "Star", p.star, body, 0, { from = 0.5, to = 2, time = 0.3, zIndex = 2 })
		for i = 0, 1 do
			FX.pop(g, "Ring", p.ring, at, 0.09 * i, { from = 0.4, to = 1.7 - 0.4 * i, time = 0.5, zIndex = 5 })
		end
		for i = -2, 2 do
			if i ~= 0 then
				FX.arc(
					h,
					"Rock",
					p.shards,
					at,
					at + UDim2.fromScale(0.075 * i, 0.03),
					0.2 - 0.04 * math.abs(i),
					0.55,
					0.02,
					140 * i
				)
			end
		end
	end)
	-- Whoever isn't under him leaves the ground.
	FX.after(h, FALL, function()
		for i, spot in line do
			FX.carry(h, spot, 0.34, function(t)
				return UDim2.fromScale(0, -0.09 * math.sin(t * math.pi)),
					(if i % 2 == 0 then 12 else -12) * math.sin(t * math.pi)
			end)
			FX.pop(h, "Bits", p.bits, spot.center, 0.02 * i, { from = 0.4, to = 1.2, time = 0.4, zIndex = 7 })
		end
	end)
	FX.after(h, FALL + LIE, function()
		FX.showPose(flyer, jump.poses.idle)
		FX.hop(flyer, jump.home(), HOP, 0.16)
	end)
	FX.after(h, FALL + LIE + HOP, function()
		FX.pop(g, "Step", p.ring, jump.home(), 0, { from = 0.2, to = 0.5, time = 0.3, zIndex = 5 })
		jump.show()
		flyer.frame.Visible = false
		FX.after(h, 0.4, function()
			finish(jump)
		end)
	end)
end

function BellyFlop.update(layer: Frame, _ground: Frame, context: FX.Later)
	land(layer, context)
end

-- The screen moved on: he's on his feet again.
function BellyFlop.release(layer: Frame, source: number?)
	for _, jump in jumps.take(layer, source) do
		finish(jump)
	end
end

BellyFlop.clear = BellyFlop.release

return BellyFlop
