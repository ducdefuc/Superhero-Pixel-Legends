--!strict
-- Dark Bolt's One Word: everything goes quiet, he opens his mouth, and one wave as high as the sky rolls over
-- everybody, with three more behind it. Then it comes back from the edge of the screen (the battle's PoolTick): half
-- as loud each time, or as loud as the word itself if another hero sang along ("EchoUp").

local FX = require(script.Parent.FighterScene)

local OneWord = { onScreen = true }

type Look = { night: Color3, flash: Color3, word: Color3 }
local LOOK: Look = {
	night = Color3.fromRGB(3, 6, 22),
	flash = Color3.fromRGB(190, 236, 255),
	word = Color3.fromRGB(150, 232, 255),
}
local SKIN_LOOKS: { [string]: Look } = {
	DarkBoltSecret = {
		night = Color3.fromRGB(4, 20, 26),
		flash = Color3.fromRGB(206, 255, 255),
		word = Color3.fromRGB(150, 255, 250),
	},
}

-- His mouth in his ultimate pose, in his widths across and heights up.
local MOUTH = Vector2.new(0.06, 0.72)
-- When he says it, how long the wave takes to the edge of the screen, and how far that is.
local SAID, CROSS, EDGE = 0.66, 0.42, 1.16
-- The four waves: how big each gets (the first stands about five of him high), and how far behind it starts.
local WAVES = { { 1.5, 0 }, { 1.2, 0.09 }, { 0.95, 0.18 }, { 0.72, 0.27 } }
local FEET = Vector2.new(0.5, 1)

-- A wave that grows as it goes. `turn`: it runs to the left.
local function wave(
	h: Frame,
	piece: FX.Piece?,
	from: UDim2,
	to: UDim2,
	size: number,
	delay: number,
	seconds: number,
	turn: boolean?
)
	if piece == nil then
		return
	end
	FX.after(h, delay, function()
		local art = FX.image("Wave", piece, 6, h)
		if turn then
			FX.swap(art, piece)
		end
		art.Position = from
		FX.grow(art, if turn then size * 0.85 else size * 0.18, size, seconds * 0.8)
		FX.tween(art, seconds, { Position = to }, Enum.EasingStyle.Linear)
		FX.fade(art, 0.14, seconds - 0.1)
		FX.after(h, seconds + 0.06, function()
			art:Destroy()
		end)
	end)
end

function OneWord.play(scene: FX.Scene)
	local p = scene.pieces
	local look = (if scene.skin then SKIN_LOOKS[scene.skin] else nil) or LOOK
	local h = FX.holder(scene.effectLayer, "OneWord", 3)
	local g = FX.holder(scene.groundLayer, "OneWordFloor", 3)
	scene.holdPose(2.1)

	-- Quiet. The sound rings on his suit close, and what's left of it goes back in.
	local night = FX.shade(g, look.night)
	FX.tween(night, 0.4, { BackgroundTransparency = 0.18 })
	FX.tweenLater(1.5, night, 0.8, { BackgroundTransparency = 1 })
	local chest = scene.hero.center
	for i = 0, 2 do
		FX.pop(h, "Hush", if i == 1 then p.ring else p.hush, chest, 0.14 * i, {
			from = 3.2 - 0.5 * i,
			to = 0.45,
			time = 0.34,
			zIndex = 3,
			rotation = 40 * i,
		})
	end
	local mouth = scene.onHero(MOUTH)
	for i = 1, 10 do
		local angle = i * 0.628 + 0.3
		local from = mouth + UDim2.fromScale(0.17 * math.cos(angle), 0.3 * math.sin(angle))
		FX.throw(h, "Breath", p.mote, from, mouth, 0.26, 0.1 + 0.024 * i, function() end, 0)
	end

	-- He says it.
	local from = UDim2.fromScale(mouth.X.Scale + 0.02, mouth.Y.Scale)
	local edge = UDim2.fromScale(EDGE, mouth.Y.Scale)
	FX.after(h, SAID, function()
		local flash = FX.shade(g, look.flash)
		flash.BackgroundTransparency = 0.25
		FX.tween(flash, 0.35, { BackgroundTransparency = 1 })
		if scene.shake then
			scene.shake(1)
		end
	end)
	FX.pop(h, "Said", p.burst, mouth, SAID - 0.03, { from = 0.2, to = 1.15, time = 0.5, zIndex = 5 })
	FX.pop(
		h,
		"Pillar",
		p.pillar,
		scene.hero.feet,
		SAID,
		{ from = 0.4, to = 1.2, time = 0.6, zIndex = 2, anchor = FEET }
	)
	FX.pop(g, "Floor", p.floor or p.ring, scene.hero.feet, SAID, { from = 0.3, to = 1.9, time = 0.5 })
	FX.after(h, SAID, function()
		local beam = p.beam
		if beam then
			local ray = FX.beam(h, "Voice", beam, from, edge, 1.15, 4, CROSS)
			FX.fade(ray, 0.3, CROSS + 0.12)
		end
	end)
	for i, each in WAVES do
		wave(
			h,
			if i < 3 then p.arc else p.wave or p.arc,
			from,
			edge,
			each[1] * (if i < 3 then 1 else 1.6),
			SAID + each[2],
			CROSS
		)
	end

	-- Everybody it goes through, when it goes through them.
	local start, length = from.X.Scale, EDGE - from.X.Scale
	local middle = FX.middle(scene.targets)
	local function reaches(x: number): number
		return SAID + CROSS * math.clamp((x - start) / length, 0, 1)
	end
	for _, hit in scene.hits do
		FX.after(h, reaches(hit.spot.center.X.Scale), hit.land)
	end
	FX.after(h, reaches(middle.X.Scale), function()
		scene.impact(middle)
	end)
	for i, spot in scene.targets do
		local t = reaches(spot.center.X.Scale)
		FX.pop(h, "Hit", p.burst, spot.center, t, {
			from = 0.3,
			to = if spot.boss then 1.3 else 0.85,
			time = 0.5,
			zIndex = 7,
			rotation = 30 * i,
		})
		FX.pop(
			h,
			"Star",
			p.star,
			spot.center,
			t + 0.09,
			{ from = 0.4, to = 1.1, time = 0.4, zIndex = 8, rotation = -20 * i }
		)
		FX.pop(g, "Dust", p.ring, spot.feet, t, { from = 0.3, to = 0.9, time = 0.4 })
		FX.after(h, t, function()
			-- They lean into it, and it still takes them along.
			FX.carry(h, spot, 0.6, function(s)
				local back = math.sin(s * math.pi)
				return UDim2.fromScale(0.05 * back + 0.006 * math.sin(s * 70) * (1 - s), -0.02 * back), 16 * back
			end)
		end)
	end
	-- And it's gone over the edge. For now.
	FX.pop(h, "Gone", p.arcs, UDim2.fromScale(0.94, mouth.Y.Scale), SAID + CROSS + 0.22, {
		from = 1.1,
		to = 0.7,
		time = 0.6,
		zIndex = 5,
	})
end

-- It comes back.
local function echo(layer: Frame, ground: Frame, context: FX.Later)
	local p = context.pieces
	local loud = math.clamp((context.count or 50) / 100, 0.1, 1)
	local line = if #context.spots > 0 then context.spots else context.line()
	local left, right, floor = FX.span(line, context.hero)
	local high = floor - context.hero.height * 0.6
	local h = FX.holder(layer, "Echo", 1.3)
	local g = FX.holder(ground, "EchoFloor", 1.3)
	local from, to = UDim2.fromScale(1.06, high), UDim2.fromScale(math.max(0.2, left - 0.2), high)
	local size = 0.35 + 1.15 * loud
	wave(h, p.arc, from, to, size, 0, 0.3, true)
	if loud > 0.4 then
		wave(h, p.arc, from, to, size * 0.75, 0.08, 0.3, true)
	end
	FX.say(
		h,
		"NO.",
		UDim2.fromScale(math.min(0.93, right + 0.05), high - 0.12 - 0.12 * loud),
		0.05 + 0.13 * loud,
		LOOK.word,
		0.02,
		0.6
	)
	if loud >= 0.95 then
		local flash = FX.shade(g, LOOK.flash)
		flash.BackgroundTransparency = 0.45
		FX.tween(flash, 0.35, { BackgroundTransparency = 1 })
		if #context.spots > 0 then
			context.impact(FX.middle(context.spots))
		end
	end
	for i, spot in context.spots do
		FX.pop(h, "Rings", if loud > 0.4 then p.burst else p.star, spot.center, 0.02, {
			from = 0.3,
			to = 0.3 + 0.6 * loud,
			time = 0.36,
			zIndex = 7,
			rotation = 25 * i,
		})
		FX.carry(h, spot, 0.3, function(s)
			return UDim2.fromScale(-0.03 * loud * math.sin(s * math.pi), 0), -10 * loud * math.sin(s * math.pi)
		end)
	end
end

function OneWord.update(layer: Frame, ground: Frame, context: FX.Later)
	if context.stage == "Tick" then
		echo(layer, ground, context)
		return
	end
	-- "EchoUp": a friend's ultimate goes along with it.
	local spot = context.spots[1]
	if spot then
		local p = context.pieces
		local h = FX.holder(layer, "EchoUp", 1.2)
		for i = 0, 1 do
			FX.pop(
				h,
				"Louder",
				p.ring,
				spot.center,
				0.12 * i,
				{ from = 0.4, to = 1.5 + 0.4 * i, time = 0.45, zIndex = 5 }
			)
		end
		FX.pop(
			h,
			"Sound",
			p.arcs,
			spot.center + UDim2.fromScale(0.07, 0),
			0.05,
			{ from = 0.3, to = 0.6, time = 0.5, zIndex = 6 }
		)
	end
end

return OneWord
