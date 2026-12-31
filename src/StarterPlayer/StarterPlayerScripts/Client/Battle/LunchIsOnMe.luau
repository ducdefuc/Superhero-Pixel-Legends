--!strict
-- Happy Homan's Lunch Is on Me (`HappyHogan`): a box slams down in front of him and a burger flies out to every hero.
-- Then he throws, four times: arm up, and one at every enemy in line. The box stays, in the next waves too: a burger
-- out of it for whoever needs one ("BoxFeed"), or at an enemy ("BoxThrow"). His New Year skin has rockets in a black
-- and gold box, and throws fireworks and strings of firecrackers (`crackers`) in turn.

local FX = require(script.Parent.FighterScene)
local SceneKeeper = require(script.Parent.SceneKeeper)
local SkinLooks = require(script.Parent.SkinLooks)

local LunchIsOnMe = { noHits = true }

local SLAM = 0.3
local SERVE, EACH, FLY = 0.46, 0.06, 0.32
-- The first throw, the time to the next, how long his arm is up before each, and how long one flies.
local THROW, GAP, UP, OVER = 0.96, 0.38, 0.17, 0.3
-- From one enemy's to the next one's, in the same throw.
local NEXT = 0.025
-- He throws at least this many at once, whoever is left.
local HANDFUL = 3
-- UltimateCatalog's LANDS has it too.
local SHOT = 0.2
local FEET = Vector2.new(0.5, 1)
-- Where the things in the box stand, as shares of its front, from the back to the front one.
local PLACES = {
	Vector2.new(0.36, 0.14),
	Vector2.new(0.62, 0.1),
	Vector2.new(0.8, 0.26),
	Vector2.new(0.24, 0.36),
	Vector2.new(0.52, 0.46),
}
-- The box's back against its front: its place and size.
local BACK_AT, BACK_SIZE = UDim2.fromScale(0.0083, -0.2817), UDim2.fromScale(0.9833, 0.662)

type Box = { frame: Frame, items: { ImageLabel }, from: UDim2 }

local boxes: SceneKeeper.Keeper<Box> = SceneKeeper.new()

local function place(object: ImageLabel, at: UDim2, size: UDim2)
	object.AnchorPoint = Vector2.zero
	object.Position = at
	object.Size = size
end

-- The box with everything in it, its bottom at `feet`. Nil without the art.
local function build(layer: Frame, p: { [string]: FX.Piece }, feet: UDim2): Box?
	local front, back = p.boxFront, p.boxBack
	local thing = p.stock or p.treat
	if front == nil or back == nil or thing == nil then
		return nil
	end
	local frame = Instance.new("Frame")
	frame.Name = "LunchBox"
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = FEET
	frame.Size = front.size
	frame.Position = feet
	frame.ZIndex = 5
	frame.Parent = layer
	place(FX.image("Back", back, 1, frame), BACK_AT, BACK_SIZE)
	local items = {}
	local size = UDim2.fromScale(thing.size.X.Scale / front.size.X.Scale, thing.size.Y.Scale / front.size.Y.Scale)
	for i, at in PLACES do
		local art = FX.image("Item", thing, 1 + i, frame)
		-- (A burger lies on the others; a rocket stands on the bottom.)
		art.AnchorPoint = Vector2.new(0.5, if p.stock then 0.8 else 0.62)
		art.Position = UDim2.fromScale(at.X, at.Y)
		art.Size = size
		items[i] = art
	end
	place(FX.image("Front", front, 9, frame), UDim2.fromScale(0, 0), UDim2.fromScale(1, 1))
	return { frame = frame, items = items, from = feet - UDim2.fromScale(0, front.size.Y.Scale * 0.95) }
end

-- It fades away, and everything in it.
local function close(box: Box, seconds: number)
	for _, art in box.frame:GetChildren() do
		if art:IsA("ImageLabel") then
			FX.tween(art, seconds, { ImageTransparency = 1 })
		end
	end
	FX.after(box.frame, seconds, function()
		box.frame:Destroy()
	end)
end

-- What it does for the hero who gets one.
local function eat(layer: Frame, ground: Frame, spot: FX.Spot, p: { [string]: FX.Piece }, big: boolean)
	local on = FX.riding(layer, spot, "LunchEaten", 1)
	local g = FX.holder(ground, "LunchLight", 1)
	-- (In front of the chest, so the face stays free.)
	local up = spot.center + UDim2.fromScale(spot.width * 0.12, 0)
	FX.pop(on, "Bite", p.bite, up, 0, { from = 0.4, to = if big then 0.62 else 0.5, time = 0.5, zIndex = 8 })
	FX.pop(
		on,
		"Spark",
		p.spark,
		up + UDim2.fromScale(0.02, -0.04),
		0.08,
		{ from = 0.4, to = 1, time = 0.4, zIndex = 8 }
	)
	FX.pop(
		g,
		"Light",
		p.fountain,
		spot.feet,
		0,
		{ from = 0.3, to = if big then 0.85 else 0.5, time = 0.55, anchor = FEET }
	)
	if big then
		FX.pop(on, "Crown", p.crown, spot.feet, 0.04, { from = 0.4, to = 0.95, time = 0.5, zIndex = 7, anchor = FEET })
	end
end

-- A string of firecrackers goes off, one after another.
local function crackle(h: Frame, p: { [string]: FX.Piece }, at: UDim2, size: number, random: Random)
	for i = 1, 5 do
		local spot = at
			+ UDim2.fromScale(random:NextNumber(-0.028, 0.028) * size, random:NextNumber(-0.07, 0.05) * size)
		local t = 0.045 * (i - 1)
		FX.pop(h, "Crack", if i % 2 == 0 then p.bite else p.star, spot, t, {
			from = 0.15,
			to = random:NextNumber(0.3, 0.46) * size,
			time = 0.2,
			zIndex = 7,
			rotation = random:NextInteger(0, 90),
		})
	end
	FX.pop(h, "Paper", p.scatter, at, 0.1, { from = 0.2, to = 0.45 * size, time = 0.45, zIndex = 6 })
end

-- One of the things he throws goes over, turning, or its front ahead (`spin` 0).
local function toss(
	h: Frame,
	piece: FX.Piece?,
	from: UDim2,
	to: UDim2,
	height: number,
	delay: number,
	spin: number,
	onArrive: () -> ()
)
	if piece == nil or spin == 0 then
		FX.lob(h, "Throw", piece, from, to, height, OVER, delay, 0.85, onArrive)
		return
	end
	FX.after(h, delay, function()
		local art = FX.image("Throw", piece, 7, h)
		FX.travel(h, OVER, function(t)
			if not art.Parent then
				return
			end
			art.Position = FX.lerp(from, to, t) - UDim2.fromScale(0, height * 4 * t * (1 - t))
			art.Rotation = spin * t
			if t >= 1 then
				art:Destroy()
				onArrive()
			end
		end)
	end)
end

function LunchIsOnMe.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, ground, source = scene.effectLayer, scene.groundLayer, scene.source or 0
	LunchIsOnMe.clear(layer, source)
	local h = FX.holder(layer, "LunchIsOnMe", 3.4)
	local g = FX.holder(ground, "LunchFloor", 3.4)
	local home, hero = scene.home(), scene.hero
	local random = Random.new()

	-- The hits of each throw.
	local throws: { { FX.Hit } } = {}
	local last = 0
	for _, hit in scene.hits do
		local throw = hit.pass or 1
		throws[throw] = throws[throw] or {}
		table.insert(throws[throw], hit)
		last = math.max(last, throw)
	end
	-- (With nobody in place it's lunch for the team, and that's it.)
	local ends = if last > 0 then THROW + GAP * (last - 1) + OVER else SERVE + FLY + 0.3
	local tint = FX.shade(g, SkinLooks.wash(scene, Color3.fromRGB(34, 18, 6)))
	FX.tween(tint, 0.25, { BackgroundTransparency = 0.45 })
	FX.tweenLater(ends + 0.25, tint, 0.4, { BackgroundTransparency = 1 })
	FX.pop(g, "Emblem", p.emblem, hero.center, 0, { from = 0.2, to = 0.72, time = 1.5, zIndex = 3 })

	-- The box.
	-- (In front of him and a step nearer, so it isn't in the way of his arm.)
	local feet = home + UDim2.fromScale(hero.width * 0.95, 0.055)
	local box = build(layer, p, feet)
	if box then
		boxes.keep(layer, source, box)
		local frame = box.frame
		frame.Position = feet - UDim2.fromScale(0, 0.75)
		FX.tweenLater(SLAM - 0.16, frame, 0.16, { Position = feet }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local whole = frame.Size
		FX.tweenLater(SLAM, frame, 0.05, { Size = UDim2.fromScale(whole.X.Scale * 1.12, whole.Y.Scale * 0.8) })
		FX.tweenLater(SLAM + 0.05, frame, 0.2, { Size = whole }, Enum.EasingStyle.Back)
	end
	FX.pop(h, "Dust", p.dust, feet, SLAM, { from = 0.5, to = 1.25, time = 0.45, zIndex = 6 })
	FX.pop(g, "Floor", p.crown, feet, SLAM, { from = 0.4, to = 1.3, time = 0.45 })
	local from = if box then box.from else hero.center

	-- One for everybody.
	for i, spot in FX.living(scene) do
		FX.lob(h, "Burger", p.treat, from, spot.center, 0.14, FLY, SERVE + EACH * (i - 1), 1, function()
			eat(layer, ground, spot, p, true)
		end)
	end
	FX.after(h, SERVE + FLY + EACH, scene.heal)
	if last == 0 then
		scene.holdPose(ends)
		return
	end

	-- And for everybody over there: he does the throwing himself.
	local flyer = FX.flyer(h, scene.poses.ultimate, home)
	scene.setHidden(true, flyer)
	local reach = scene.poses.attack.size
	local hand = home + UDim2.fromScale(reach.X.Scale * 0.44, -reach.Y.Scale * 0.52)
	for throw = 1, last do
		local hits = throws[throw]
		if hits == nil then
			continue
		end
		local t = THROW + GAP * (throw - 1)
		FX.after(h, t - UP, function()
			FX.showPose(flyer, scene.poses.ultimate)
			FX.tween(flyer.frame, UP, { Position = home - UDim2.fromScale(0.012, 0.018) })
		end)
		FX.after(h, t, function()
			FX.showPose(flyer, scene.poses.attack)
			FX.tween(flyer.frame, 0.06, { Position = home + UDim2.fromScale(0.014, 0) })
		end)
		FX.pop(h, "Swing", p.sweep, hand, t, { from = 0.25, to = 0.5, time = 0.2, zIndex = 5 })
		local strings = p.crackers ~= nil and throw % 2 == 0
		for i = 1, math.max(#hits, HANDFUL) do
			local hit = hits[(i - 1) % #hits + 1]
			local spot = hit.spot
			local own = i <= #hits
			local size = if spot.boss then 1.6 else 1
			-- (Everybody gets it in the chest; the ones too many land around that.)
			local off = if own then 0.25 else 1
			local to = spot.center
				+ UDim2.fromScale(
					random:NextNumber(-0.5, 0.5) * spot.width * off,
					random:NextNumber(-0.5, 0.35) * spot.height * off
				)
			if strings then
				to = UDim2.fromScale(to.X.Scale, spot.feet.Y.Scale - spot.height * (if own then 0.22 else 0.1))
			end
			toss(
				h,
				if strings then p.crackers else p.shot,
				hand,
				to,
				0.1 + 0.05 * ((throw + i) % 3),
				t + NEXT * (i - 1),
				if strings then 420 else 0,
				function()
					if strings then
						crackle(h, p, to, size, random)
					else
						FX.pop(h, "Boom", p.boom, to, 0, {
							from = 0.2,
							to = (if own then 0.55 else 0.42) * size,
							time = 0.34,
							zIndex = 6,
							rotation = 31 * (throw + i),
						})
						FX.pop(h, "Star", p.star, to, 0, { from = 0.2, to = 0.42 * size, time = 0.2, zIndex = 7 })
					end
					if own then
						hit.land()
						FX.carry(h, spot, 0.2, function(s)
							local back = math.sin(s * math.pi)
							return UDim2.fromScale(0.008 * back, -0.012 * back), 6 * back
						end)
					end
				end
			)
		end
		FX.after(h, t + OVER, function()
			if throw == last then
				scene.impact(FX.middle(scene.targets))
				FX.landAll(scene)
			elseif scene.shake then
				scene.shake(0.2)
			end
		end)
	end
	FX.after(h, ends + 0.2, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
	-- What's left of it comes down.
	local left, right, floor = FX.span(scene.targets, hero)
	for i = 1, 5 do
		local x = left + (right - left) * (i - 1) / 4
		local to = UDim2.fromScale(x + 0.02 * (if i % 2 == 0 then 1 else -1), floor)
		local bit = if i % 2 == 0 then p.rain else p.scatter
		FX.arc(h, "Bits", bit, to - UDim2.fromScale(0, 0.16), to, 0.16, 0.7, ends + 0.03 * i, 40 * (i - 3))
	end
end

-- The next one leaves the box. Returns where from.
local function take(layer: Frame, context: FX.Later): UDim2
	local left = context.count or 0
	local box = boxes.get(layer, context.source)
	if box == nil then
		return context.hero.center
	end
	for i, art in box.items do
		art.Visible = i <= left
	end
	if left <= 0 then
		-- The last one: the box goes too.
		for _, empty in boxes.take(layer, context.source) do
			FX.after(empty.frame, 0.3, function()
				close(empty, 0.35)
			end)
		end
	end
	return box.from
end

function LunchIsOnMe.update(layer: Frame, ground: Frame, context: FX.Later)
	if context.stage == "BoxGone" then
		LunchIsOnMe.release(layer, context.source)
		return
	end
	local from = take(layer, context)
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "FromTheBox", 1.2)
	FX.pop(h, "Out", p.spark, from, 0, { from = 0.4, to = 1.2, time = 0.25, zIndex = 6 })
	if context.stage == "BoxFeed" then
		FX.lob(h, "Burger", p.treat, from, spot.center, 0.12, 0.3, 0, 0.9, function()
			eat(layer, ground, spot, p, false)
		end)
	else
		FX.lob(h, "Throw", p.shot, from, spot.center, 0.07, SHOT, 0, 0.85, function()
			FX.pop(h, "Boom", p.boom, spot.center, 0, { from = 0.25, to = 0.6, time = 0.35, zIndex = 7 })
			FX.pop(h, "Star", p.star, spot.center, 0, { from = 0.2, to = 0.45, time = 0.22, zIndex = 8 })
		end)
	end
end

-- He fell, or the battle is over: the box goes.
function LunchIsOnMe.release(layer: Frame, source: number?)
	for _, box in boxes.take(layer, source) do
		close(box, 0.3)
	end
end

function LunchIsOnMe.clear(layer: Frame, source: number?)
	for _, box in boxes.take(layer, source) do
		box.frame:Destroy()
	end
end

return LunchIsOnMe
