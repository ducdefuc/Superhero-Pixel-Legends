--!strict
-- Emperor God's fight on the screen (docs/EMPEROR_GOD.md, EG6).
-- What stays on the screen follows his RaidState, so a rejoin builds it again (begin): the Tributes as
-- golden motes behind him, the ring of four seals round him, its fragments while it's broken, and Last
-- Decree's seal in the sky with its lit diamonds. A count that changes plays the moment (refresh).
-- A seal breaks and a diamond goes out as an ultimate is cast, but on the screen its hit is still on
-- its way: the count and the boss bar's label wait for it (contact, broke).
-- Everything that stays is in one frame on the ground layer, behind the fighters; what passes is in
-- holders named "Emperor..." on the effect layer. BattleView calls all of this inside SceneClock.run.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local RaidsConfig = require(ReplicatedStorage.Features.Raids.RaidsConfig)
local RaidsDefinitions = require(ReplicatedStorage.Features.Raids.RaidsDefinitions)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local EmeraldHex = require(script.Parent.Parent.EmeraldHex)
local FX = require(script.Parent.Parent.FighterScene)
local View = require(script.Parent.Parent.FighterView)
local Kit = require(script.Parent.BossKit)
local SceneClock = require(script.Parent.Parent.SceneClock)
local Sound = require(script.Parent.Parent.Parent.Audio.SoundPlayer)
local ASPECT = require(script.Parent.Parent.BattleLayout).ASPECT

type State = BattleTypes.RaidState
type Fighter = View.FighterView

local ID = "EmperorGodBoss"
local SKIN = "EmperorGod"
local KIT = RaidsConfig.KITS.EMPEROR
local BOSS = RaidsDefinitions.byId[ID]
local xy = UDim2.fromScale
local linear = Enum.EasingStyle.Linear
local back = Enum.EasingStyle.Back

local GOLD, PALE = Color3.fromRGB(255, 196, 38), Color3.fromRGB(255, 246, 205)
local SPARKS = { GOLD, PALE }
local WHITE, DIMMED = Color3.new(1, 1, 1), Color3.fromRGB(118, 108, 92)

-- The middle of a full-size frame, which is what every group below is: it moves, turns and grows round
-- its middle, and its pieces keep their sizes on the canvas.
local MIDDLE = xy(0.5, 0.5)
-- His seals all share one scale (SpriteSheets), so these sizes, in shares of their own, line them up.
local RING_SCALE = 0.86
local SKY_SCALE = 0.66
local VERDICT_SCALE = 1.05
-- Where Last Decree's seal hangs: over the field between him and the team, under the boss bar and the
-- World Boss notice below it.
local SKY = xy(0.47, 0.49)
-- The four diamonds' middles in the seal, in image pixels from its middle. The top one lights first,
-- then clockwise, and they go out the other way round.
local GEMS = { Vector2.new(0, -197), Vector2.new(203, 0), Vector2.new(0, 197), Vector2.new(-203, 0) }
-- His Tributes' places: an arc behind him, `MOTE_REACH` canvas heights from his middle.
local MOTE_ANGLES = { -28, 0, 28, -56, 56 }
local MOTE_REACH = 0.225
local MOTE_SCALE = 0.62
local MOTE_FLIGHT = 0.5
-- The Verdict's seal builds up over the 2 s its burst takes.
local STAGES = {
	{ piece = "sealSmall", at = 0 },
	{ piece = "sealForm", at = 0.5 },
	{ piece = "seal", at = 1 },
	{ piece = "sealGrand", at = 1.5 },
}
-- The ring closing, in seconds: when it shows, when the first diamond leaves, how far apart they are and
-- how long each flies. Quicker after a break, as his Verdict comes a second later.
type Closing = { ring: number, first: number, every: number, flight: number }
local SWITCH: Closing = { ring = 0.42, first = 0.55, every = 0.18, flight = 0.24 }
local AGAIN: Closing = { ring = 0.2, first = 0.26, every = 0.1, flight = 0.18 }
-- When the seal in the sky is there, in the last switch.
local RISEN = 0.85
local COMET_SCALE = 0.55
local COMET_TIME = 0.3
-- The diamonds fly together this long before the meteor leaves.
local GATHER = 0.2
-- How long his seal stays after the fight: a win until he falls (this at most), a loss a moment, or
-- until the meteor that decided it has landed.
local WON_WAIT, LOST_WAIT, METEOR_WAIT = 2.4, 0.5, 1.5

type Seal = {
	frame: Frame,
	size: UIScale,
	disc: ImageLabel,
	glow: ImageLabel?,
	gems: { ImageLabel },
	-- How many are lit, and which of them are still flying in.
	lit: number,
	coming: { [number]: boolean },
	-- Counts its dimmings (dim): only the newest brightens it again.
	dims: number,
	scale: number,
}

type Wait = {}
type Contact = { source: number, landed: boolean, after: { () -> () } }

type Show = {
	root: Frame,
	effect: Frame,
	boss: Fighter,
	pieces: { [string]: FX.Piece },
	relabel: (text: string) -> (),
	-- The battle's speed as it last said something: a hit lands outside the scene's clock.
	rate: number,
	-- What the battle last said, and what the screen shows of it.
	real: State,
	shown: State,
	-- One for each seal or diamond whose hit is still on its way.
	waits: { Wait },
	-- The last hit on him in this batch of events.
	contact: Contact?,
	-- Tributes still on their way to him.
	flying: number,
	-- Doom's Judgement is cast and its diamonds aren't spent yet.
	judging: boolean,
	over: boolean,
	-- Moves with him.
	body: Frame,
	motes: { ImageLabel },
	ring: Seal?,
	wreck: ImageLabel?,
	sky: Seal?,
	verdict: Frame?,
}

local Emperor = {}
-- The word of his Verdict's burst. Doom's Judgement has its own (OriginScenes).
Emperor.VERDICT_WORD = "KNEEL!"

local shows: { [Frame]: Show } = setmetatable({}, { __mode = "k" }) :: any

local function current(ground: Frame): Show?
	local show = shows[ground]
	return if show and show.root.Parent then show else nil
end

local function scaled(piece: FX.Piece, scale: number): FX.Piece
	return { image = piece.image, size = xy(piece.size.X.Scale * scale, piece.size.Y.Scale * scale) }
end

-- A point `distance` canvas heights from `from`, `degrees` clockwise from the right.
local function around(from: UDim2, degrees: number, distance: number): UDim2
	local angle = math.rad(degrees)
	return from + xy(math.cos(angle) * distance / ASPECT, math.sin(angle) * distance)
end

local function group(parent: Instance, name: string, at: UDim2, zIndex: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = at
	frame.Size = xy(1, 1)
	frame.ZIndex = zIndex
	frame.Parent = parent
	return frame
end

local function forever(object: Instance, seconds: number, goal: { [string]: any }, reverses: boolean?)
	local style = if reverses then Enum.EasingStyle.Sine else linear
	TweenService
		:Create(object, SceneClock.tweenInfo(seconds, style, Enum.EasingDirection.InOut, -1, reverses == true), goal)
		:Play()
end

-- A quick swell of a seal: something reached it or left it.
local function kick(size: UIScale, to: number)
	size.Scale = to
	FX.tween(size, 0.22, { Scale = 1 })
end

local function passing(show: Show, name: string, seconds: number): Frame
	return FX.holder(show.effect, "Emperor" .. name, seconds)
end

local function spark(show: Show, at: UDim2, scale: number)
	local holder = passing(show, "Spark", 0.4)
	FX.pop(holder, "Spark", scaled(show.pieces.sunburst, scale), at, 0, { from = 0.3, time = 0.3, zIndex = 5 })
end

-- ---- His seals and their diamonds ----

local function newSeal(show: Show, parent: Instance, name: string, at: UDim2, scale: number, glows: boolean): Seal
	local frame = group(parent, name, at, 2)
	local size = Instance.new("UIScale")
	size.Parent = frame
	local glow: ImageLabel? = nil
	if glows then
		local light = FX.image("Glow", scaled(show.pieces.sealGrand, scale), 1, frame)
		light.Position = MIDDLE
		light.ImageTransparency = 1
		glow = light
	end
	local disc = FX.image("Disc", scaled(show.pieces.sealDark, scale), 2, frame)
	disc.Position = MIDDLE
	local gems = {}
	for n, offset in GEMS do
		local gem = FX.image("Gem", scaled(show.pieces.sealGem, scale), 3, frame)
		local place = offset * scale / SpriteSheets.canvasPixels
		gem.Position = MIDDLE + xy(place.X / ASPECT, place.Y)
		gem.Visible = false
		gems[n] = gem
	end
	return {
		frame = frame,
		size = size,
		disc = disc,
		glow = glow,
		gems = gems,
		lit = 0,
		coming = {},
		dims = 0,
		scale = scale,
	}
end

local function showGems(seal: Seal, lit: number)
	seal.lit = lit
	for n, gem in seal.gems do
		gem.Visible = n <= lit and not seal.coming[n]
	end
	local glow = seal.glow
	if glow then
		-- The arcs round it come up as its diamonds do.
		FX.tween(glow, 0.25, { ImageTransparency = 1 - 0.24 * lit })
	end
end

local function middleOf(show: Show, seal: Seal): UDim2
	return if seal == show.sky then SKY else View.center(show.boss)
end

-- Where diamond `n` is on the canvas now: a turning ring takes it along.
local function gemSpot(show: Show, seal: Seal, n: number): UDim2
	local turn = math.rad(seal.frame.Rotation)
	local at = GEMS[n] * seal.scale / SpriteSheets.canvasPixels
	return middleOf(show, seal)
		+ xy((at.X * math.cos(turn) - at.Y * math.sin(turn)) / ASPECT, at.X * math.sin(turn) + at.Y * math.cos(turn))
end

-- Diamond `n` flies in from outside and lights as it gets there, if the seal still has it then.
local function flyIn(show: Show, seal: Seal, n: number, delay: number, flight: number)
	seal.coming[n] = true
	FX.after(seal.frame, delay, function()
		local holder = passing(show, "Diamond", flight + 0.1)
		local label = FX.image("Diamond", scaled(show.pieces.sealGem, seal.scale * 1.35), 5, holder)
		local from = around(gemSpot(show, seal, n), n * 90 - 180, 0.34)
		FX.travel(holder, flight, function(share)
			label.Position = FX.lerp(from, gemSpot(show, seal, n), share * share)
			label.Rotation = -180 * (1 - share)
		end)
	end)
	FX.after(seal.frame, delay + flight, function()
		seal.coming[n] = nil
		showGems(seal, seal.lit)
		if n <= seal.lit then
			spark(show, gemSpot(show, seal, n), seal.scale * 0.62)
			kick(seal.size, 1.05)
			Sound.play("ult_time_tick", { pitch = 0.85 + n * 0.08 })
		end
	end)
end

-- Diamond `n` breaks out of a seal.
local function pluck(show: Show, seal: Seal, n: number)
	local at = gemSpot(show, seal, n)
	local holder = passing(show, "Break", 0.7)
	FX.pop(holder, "Flash", scaled(show.pieces.sunburst, seal.scale * 0.8), at, 0, {
		from = 0.4,
		to = 1.1,
		time = 0.28,
		zIndex = 5,
	})
	local shards = FX.image("Shards", scaled(show.pieces.shards, seal.scale * 0.42), 4, holder)
	shards.Position = at
	FX.grow(shards, 0.4, 1.5, 0.45)
	FX.tween(shards, 0.45, { Rotation = 60 })
	FX.fade(shards, 0.22, 0.2)
	Kit.burst(holder, at, 0.13, SPARKS, 10)
	kick(seal.size, 0.93)
	Sound.play("atk_shield_clang", { pitch = 1.15 })
end

-- ---- The ring round him (The Four Seals) ----

local function dropWreck(show: Show)
	local wreck = show.wreck
	if wreck then
		show.wreck = nil
		wreck:Destroy()
	end
end

local function dropRing(show: Show)
	local ring = show.ring
	if ring then
		show.ring = nil
		ring.frame:Destroy()
	end
end

local function newRing(show: Show): Seal
	dropRing(show)
	local ring = newSeal(show, show.body, "Ring", MIDDLE, RING_SCALE, false)
	forever(ring.frame, 26, { Rotation = 360 })
	show.ring = ring
	return ring
end

-- The broken ring's fragments drift round him: bright while he's open, faint until it closes again.
local function newWreck(show: Show)
	dropWreck(show)
	local wreck = FX.image("Wreck", scaled(show.pieces.sealFade, RING_SCALE * 1.12), 2, show.body)
	wreck.Position = MIDDLE
	forever(wreck, 40, { Rotation = -360 })
	forever(wreck, 1.7, { Position = MIDDLE + xy(0, 0.014) }, true)
	show.wreck = wreck
end

local function shadeWreck(show: Show)
	local wreck = show.wreck
	if wreck then
		FX.tween(wreck, 0.3, { ImageTransparency = if show.shown.open then 0.1 else 0.55 })
	end
end

-- The golden crescent at his back opens into the ring (or its fragments snap back into it), and the
-- four diamonds fly in one by one.
local function closeRing(show: Show, times: Closing)
	local wreck = show.wreck
	show.wreck = nil
	if wreck then
		wreck.Name = "Closing"
		FX.grow(wreck, 1, 0.82, times.ring, Enum.EasingStyle.Quad)
		FX.tween(wreck, times.ring, { ImageTransparency = 0 })
		SceneClock.delay(times.ring, wreck.Destroy, wreck)
	else
		local form = FX.image("Closing", scaled(show.pieces.sealForm, RING_SCALE), 2, show.body)
		form.Position = MIDDLE
		form.Rotation = -200
		FX.grow(form, 0.12, 1, times.ring)
		FX.tween(form, times.ring, { Rotation = 0 })
		SceneClock.delay(times.ring, form.Destroy, form)
	end
	local ring = newRing(show)
	ring.frame.Visible = false
	Sound.play("ult_metal_charge")
	FX.after(ring.frame, times.ring, function()
		ring.frame.Visible = true
		ring.size.Scale = 1.3
		FX.tween(ring.size, 0.2, { Scale = 1 }, back)
		local holder = passing(show, "Ring", 0.6)
		local wave = FX.image("Wave", scaled(show.pieces.ringBurst, RING_SCALE), 2, holder)
		wave.Position = View.center(show.boss)
		FX.grow(wave, 0.65, 1.15, 0.4)
		FX.fade(wave, 0.25, 0.15)
		Sound.play("ult_arm_lock")
	end)
	for n = 1, KIT.SEALS do
		flyIn(show, ring, n, times.first + times.every * (n - 1), times.flight)
	end
	showGems(ring, show.shown.seals)
end

-- The last seal is gone: the ring bursts apart and leaves its fragments.
local function shatter(show: Show)
	local at = View.center(show.boss)
	dropRing(show)
	local holder = passing(show, "Shatter", 0.9)
	local wave = FX.image("Wave", scaled(show.pieces.ringBurst, RING_SCALE), 3, holder)
	wave.Position = at
	FX.grow(wave, 0.6, 1.5, 0.5)
	FX.fade(wave, 0.3, 0.2)
	local pieces = FX.image("Pieces", scaled(show.pieces.sealBreak, RING_SCALE), 4, holder)
	pieces.Position = at
	FX.grow(pieces, 0.9, 1.55, 0.5)
	FX.tween(pieces, 0.5, { Rotation = 35 })
	FX.fade(pieces, 0.25, 0.22)
	Kit.burst(holder, at, 0.36, SPARKS, 22)
	Sound.play("ult_explosion_big", { volume = 0.8 })
	newWreck(show)
end

-- ---- The seal in the sky (Last Decree) ----

local function newSky(show: Show): Seal
	local sky = newSeal(show, show.root, "Sky", SKY, SKY_SCALE, true)
	forever(sky.frame, 2.3, { Position = SKY + xy(0, 0.008) }, true)
	show.sky = sky
	return sky
end

-- The ring (or what's left of it) shatters, and its pieces rise into the seal in the sky.
local function ascend(show: Show)
	local from = View.center(show.boss)
	dropRing(show)
	dropWreck(show)
	local verdict = show.verdict
	if verdict then
		-- A Verdict still on its way is off.
		show.verdict = nil
		verdict:Destroy()
	end
	local holder = passing(show, "Rise", 1.5)
	local pieces = FX.image("Pieces", scaled(show.pieces.sealBreak, RING_SCALE), 4, holder)
	pieces.Position = from
	FX.grow(pieces, 0.9, 1.3, 0.3)
	FX.fade(pieces, 0.14, 0.16)
	Kit.burst(holder, from, 0.3, SPARKS, 18)
	Sound.play("ult_portal_rip")
	-- They gather over his head, then go up in a curve.
	local wreck = FX.image("Fragments", scaled(show.pieces.sealFade, RING_SCALE * 1.1), 3, holder)
	wreck.Position = from
	local carry = xy(0, -0.12)
	FX.travel(holder, RISEN, function(share)
		if not wreck.Parent then
			return
		end
		local s = math.clamp((share - 0.2) / 0.8, 0, 1)
		s = s * s * (3 - 2 * s)
		local lift = math.sin(s * math.pi)
		wreck.Position = FX.lerp(from, SKY, s) + xy(0, carry.Y.Scale * lift)
		wreck.Rotation = 240 * s
		wreck.Size = scaled(show.pieces.sealFade, RING_SCALE * 1.1 * (1 - s) + SKY_SCALE * 0.7 * s).size
		if share >= 1 then
			wreck:Destroy()
		end
	end)
	for k = 1, 7 do
		local start = around(from, k * 51, 0.16)
		FX.throw(
			holder,
			"Piece",
			scaled(show.pieces.mote, 0.5),
			start,
			SKY,
			0.42,
			0.12 + k * 0.045,
			function() end,
			180
		)
	end
	local sky = newSky(show)
	sky.frame.Visible = false
	FX.after(sky.frame, RISEN, function()
		sky.frame.Visible = true
		sky.size.Scale = 0.3
		FX.tween(sky.size, 0.32, { Scale = 1 }, back)
		local flash = passing(show, "Risen", 0.7)
		FX.pop(flash, "Flash", scaled(show.pieces.starburst, SKY_SCALE * 1.1), SKY, 0, {
			from = 0.3,
			to = 1.15,
			time = 0.45,
			zIndex = 4,
		})
		Kit.burst(flash, SKY, 0.3, SPARKS, 18)
		Sound.play("battle_ult_ready")
	end)
	showGems(sky, show.shown.lit)
end

-- The count stands still for a second after a diamond went out: the seal goes dull.
local function dim(sky: Seal, seconds: number)
	sky.dims += 1
	local turn = sky.dims
	for _, label in { sky.disc, table.unpack(sky.gems) } do
		if seconds > 0 then
			FX.tween(label, 0.12, { ImageColor3 = DIMMED })
			FX.after(sky.frame, seconds - 0.15, function()
				if sky.dims == turn then
					FX.tween(label, 0.15, { ImageColor3 = WHITE })
				end
			end)
		else
			FX.tween(label, 0.1, { ImageColor3 = WHITE })
		end
	end
end

local function light(show: Show, sky: Seal, n: number)
	local at = gemSpot(show, sky, n)
	spark(show, at, SKY_SCALE * 0.95)
	local gem = sky.gems[n]
	local old = gem:FindFirstChildOfClass("UIScale")
	if old then
		old:Destroy()
	end
	FX.grow(gem, 2.4, 1, 0.2, Enum.EasingStyle.Quad)
	kick(sky.size, 1.07)
	-- Higher with each one, so the count can be heard.
	Sound.play("ult_time_tick", { pitch = 0.8 + n * 0.12, volume = 1.2 })
	if n == KIT.LIGHTS then
		local holder = passing(show, "Full", 0.7)
		local wave = FX.image("Wave", scaled(show.pieces.ringBurst, SKY_SCALE), 3, holder)
		wave.Position = SKY
		FX.grow(wave, 0.6, 1.35, 0.5)
		FX.fade(wave, 0.3, 0.2)
	end
end

-- ---- His Tributes ----

local function moteSpot(show: Show, n: number): UDim2
	return around(View.center(show.boss), MOTE_ANGLES[n], MOTE_REACH)
end

local function showMotes(show: Show)
	-- They're in the Verdict's seal while it's on the screen.
	local count = if show.verdict then 0 else math.min(show.shown.tribute, #MOTE_ANGLES)
	for n = #show.motes, count + 1, -1 do
		local mote = table.remove(show.motes, n) :: ImageLabel
		mote:Destroy()
	end
	for n = #show.motes + 1, count do
		local mote = FX.image("Mote", scaled(show.pieces.mote, MOTE_SCALE), 3, show.body)
		local place = around(MIDDLE, MOTE_ANGLES[n], MOTE_REACH)
		mote.Position = place
		-- Each at its own pace, so they don't move as one.
		forever(mote, 0.9 + n * 0.13, { Position = place - xy(0, 0.016) }, true)
		show.motes[n] = mote
	end
end

-- ---- The counts ----

local function label(state: State): string
	local text = string.upper(BOSS.name)
	if state.part == 3 then
		return text .. `  •  DIAMONDS {state.lit}/{KIT.LIGHTS}`
	elseif state.open then
		return text .. "  •  OPEN"
	elseif state.seals > 0 then
		return text .. `  •  SEALS {state.seals}`
	elseif state.tribute > 0 then
		return text .. `  •  TRIBUTE {state.tribute}/{KIT.TRIBUTE_CAP}`
	elseif state.twisted then
		return text .. "  •  " .. string.upper(BOSS.twistName)
	end
	return text
end

-- What the screen should show now: the battle's state, without what's still on its way.
local function wanted(show: Show): State
	local state = table.clone(show.real)
	local waiting = #show.waits
	state.tribute = math.max(0, state.tribute - show.flying)
	if state.part == 2 and waiting > 0 then
		state.seals = math.min(KIT.SEALS, state.seals + waiting)
		state.open = false
	elseif state.part == 3 then
		state.lit = if show.judging then KIT.LIGHTS else math.min(KIT.LIGHTS, state.lit + waiting)
	end
	return state
end

-- Brings the screen to `wanted`, playing what changed.
local function refresh(show: Show)
	local before, now = show.shown, wanted(show)
	show.shown = now
	local ring, sky = show.ring, show.sky
	if now.part ~= before.part then
		if now.part == 2 then
			closeRing(show, SWITCH)
		elseif now.part == 3 then
			ascend(show)
		end
	elseif now.part == 2 then
		if now.seals > before.seals and before.seals == 0 then
			closeRing(show, AGAIN)
		elseif ring then
			for n = before.seals, now.seals + 1, -1 do
				pluck(show, ring, n)
			end
			if now.seals == 0 then
				shatter(show)
			else
				showGems(ring, now.seals)
			end
		end
		shadeWreck(show)
	elseif now.part == 3 and sky then
		showGems(sky, now.lit)
		if now.lit > before.lit then
			dim(sky, 0)
			for n = before.lit + 1, now.lit do
				light(show, sky, n)
			end
		elseif now.lit < before.lit then
			for n = before.lit, now.lit + 1, -1 do
				pluck(show, sky, n)
			end
			dim(sky, KIT.HOLD)
		end
	end
	showMotes(show)
	show.relabel(label(now))
end

-- The fight comes on the screen, at its start or in the middle (a rejoin): what stays is just there.
function Emperor.begin(ground: Frame, effect: Frame, boss: Fighter, state: State, relabel: (text: string) -> ())
	Emperor.clear(ground, effect)
	local root = Instance.new("Frame")
	root.Name = "EmperorGod"
	root.BackgroundTransparency = 1
	root.Size = xy(1, 1)
	-- Over the veil of Doom's Judgement.
	root.ZIndex = 2
	root.Parent = ground
	local show: Show = {
		root = root,
		effect = effect,
		boss = boss,
		pieces = View.ultimatePieces(boss),
		relabel = relabel,
		rate = SceneClock.rate(),
		real = state,
		shown = state,
		waits = {},
		contact = nil,
		flying = 0,
		judging = false,
		over = false,
		body = group(root, "Body", View.center(boss), 1),
		motes = {},
		ring = nil,
		wreck = nil,
		sky = nil,
		verdict = nil,
	}
	shows[ground] = show
	local moved = boss.root:GetPropertyChangedSignal("Position"):Connect(function()
		show.body.Position = View.center(boss)
	end)
	root.Destroying:Once(function()
		moved:Disconnect()
		if shows[ground] == show then
			shows[ground] = nil
		end
	end)
	if state.part == 2 and state.seals > 0 then
		showGems(newRing(show), state.seals)
	elseif state.part == 2 then
		newWreck(show)
		shadeWreck(show)
	elseif state.part == 3 then
		showGems(newSky(show), state.lit)
	end
	showMotes(show)
	relabel(label(state))
end

function Emperor.state(ground: Frame, state: State)
	local show = current(ground)
	if not show then
		return
	end
	show.rate = SceneClock.rate()
	if state.part ~= show.real.part then
		-- What was on its way belongs to the part before.
		table.clear(show.waits)
		show.contact = nil
	elseif #show.waits > 0 and (state.lit > show.real.lit or state.seals > show.real.seals) then
		-- The count goes up while a slow ultimate is still on its way: what it took goes first, or the
		-- screen would show one more than there are.
		table.clear(show.waits)
		refresh(show)
	end
	show.real = state
	refresh(show)
end

-- A hero's hit on him comes in. Returns what to run as it lands on the screen; until then the seal or
-- the diamond it takes stays (broke).
function Emperor.contact(ground: Frame, source: number): (() -> ())?
	local show = current(ground)
	if not show then
		return nil
	end
	local contact: Contact = { source = source, landed = false, after = {} }
	show.contact = contact
	return function()
		if contact.landed then
			return
		end
		contact.landed = true
		for _, fn in contact.after do
			fn()
		end
	end
end

-- The batch of events is over: a cue in the next one isn't about these hits.
function Emperor.settle(ground: Frame)
	local show = shows[ground]
	if show then
		show.contact = nil
	end
end

-- Hero `source` broke a seal or put out a diamond. The cue comes right after the hit that did it, and
-- before the new state. Returns what to run once it shows if no hit did it (an ultimate that only
-- controls), or nil if there's nothing for the caller to do.
function Emperor.broke(ground: Frame, source: number): (() -> ())?
	local show = current(ground)
	if not show then
		return nil
	end
	local contact = show.contact
	local ours = contact ~= nil and contact.source == source
	if contact and ours and contact.landed then
		return nil
	end
	local wait: Wait = {}
	table.insert(show.waits, wait)
	local function release()
		local index = table.find(show.waits, wait)
		if index and current(ground) == show then
			table.remove(show.waits, index)
			SceneClock.run(show.rate, function()
				refresh(show)
			end)
		end
	end
	if contact and ours then
		table.insert(contact.after, release)
		return nil
	end
	return release
end

-- ---- Tribute ----

-- `hero` pays: a mote leaves him as the bolt lands (`delay`) and flies to its place behind Emperor God,
-- or into his Verdict's seal.
function Emperor.tribute(ground: Frame, hero: Fighter, delay: number)
	local show = current(ground)
	if not show then
		return
	end
	-- At the cap it adds nothing, but the hero still pays.
	local counted = show.real.tribute < KIT.TRIBUTE_CAP
	local n = math.min(show.real.tribute + 1, KIT.TRIBUTE_CAP)
	if counted then
		show.flying += 1
	end
	local function goal(): UDim2
		local verdict = show.verdict
		return if verdict then verdict.Position else moteSpot(show, n)
	end
	FX.after(show.root, delay, function()
		local holder = passing(show, "Tribute", MOTE_FLIGHT + 0.4)
		local from = View.center(hero)
		FX.pop(holder, "Paid", scaled(show.pieces.sunburst, 0.4), from, 0, { from = 0.3, time = 0.26, zIndex = 5 })
		local mote = FX.image("Mote", scaled(show.pieces.mote, MOTE_SCALE * 1.15), 5, holder)
		local last = 0
		FX.travel(holder, MOTE_FLIGHT, function(share)
			local s = share * share * (3 - 2 * share)
			mote.Position = FX.lerp(from, goal(), s) - xy(0, math.sin(s * math.pi) * 0.16)
			mote.Rotation = 200 * s
			mote.Visible = share < 1
			if share - last > 0.09 then
				last = share
				local trail = Kit.pixel(holder, mote.Position, 0.011, SPARKS[math.random(#SPARKS)], 4)
				FX.tween(trail, 0.3, { BackgroundTransparency = 1, Position = trail.Position + xy(0, 0.02) }, linear)
			end
		end)
	end)
	FX.after(show.root, delay + MOTE_FLIGHT, function()
		if counted then
			show.flying -= 1
		end
		local verdict = show.verdict
		local size = if verdict then verdict:FindFirstChildOfClass("UIScale") else nil
		if size then
			kick(size, 1.06)
		end
		spark(show, goal(), 0.42)
		Sound.play("atk_mystic_cast", { volume = 0.55, pitch = 1.1 + n * 0.05 })
		refresh(show)
	end)
end

-- ---- Emperor's Verdict ----

-- His Tributes fly into a seal behind the heroes (so they stay in sight). It builds up over 2 s, then
-- keeps turning until its cue: a hero's cut-in stops the battle's clock, but not this one.
function Emperor.verdict(ground: Frame, at: UDim2)
	local show = current(ground)
	if not show then
		return
	end
	local old = show.verdict
	if old then
		old:Destroy()
	end
	local boss = show.boss
	View.ultimatePose(boss, 1.08)
	Sound.playUltimateCast(boss.info.defId)
	local frame = group(show.root, "Verdict", at, 1)
	local size = Instance.new("UIScale")
	size.Parent = frame
	forever(frame, 6, { Rotation = 360 })
	local before: ImageLabel? = nil
	for index, stage in STAGES do
		FX.after(frame, stage.at, function()
			local seal = FX.image(stage.piece, scaled(show.pieces[stage.piece], VERDICT_SCALE), 2, frame)
			seal.Position = MIDDLE
			FX.grow(seal, if index == 1 then 0.1 else 0.82, 1, 0.3, back)
			local last = before
			before = seal
			if last then
				FX.fade(last, 0.14, 0)
				SceneClock.delay(0.2, last.Destroy, last)
				kick(size, 1.05)
				Sound.play("ult_time_tick", { pitch = 0.6 + index * 0.1 })
			end
			if index == #STAGES then
				-- Whole, and about to burst.
				FX.after(frame, 0.35, function()
					forever(size, 0.22, { Scale = 1.045 }, true)
				end)
			end
		end)
	end
	local fed = #show.motes
	local places = {}
	for n = 1, fed do
		places[n] = moteSpot(show, n)
	end
	show.verdict = frame
	showMotes(show)
	if fed > 0 then
		local holder = passing(show, "Feed", 1)
		for n, from in places do
			FX.throw(holder, "Mote", scaled(show.pieces.mote, MOTE_SCALE), from, at, 0.4, 0.07 * (n - 1), function()
				if holder.Parent and frame.Parent then
					spark(show, at, 0.5)
					kick(size, 1.08)
				end
			end, 300)
		end
	end
end

-- Its cue: the seal bursts on every hero.
function Emperor.burst(ground: Frame, at: UDim2, heroes: { Fighter })
	local show = current(ground)
	if not show then
		return
	end
	local seal = show.verdict
	if seal then
		at = seal.Position
		show.verdict = nil
		seal:Destroy()
	end
	local holder = passing(show, "Burst", 1)
	local star = FX.image("Star", scaled(show.pieces.starburst, VERDICT_SCALE), 4, holder)
	star.Position = at
	FX.grow(star, 0.45, 1.2, 0.3, back)
	FX.fade(star, 0.25, 0.22)
	local wave = FX.image("Wave", scaled(show.pieces.ringBurst, VERDICT_SCALE), 3, holder)
	wave.Position = at
	FX.grow(wave, 0.5, 1.7, 0.6)
	FX.fade(wave, 0.35, 0.25)
	Kit.burst(holder, at, 0.42, SPARKS, 26)
	for index, hero in heroes do
		local middle = View.center(hero)
		local sun = Kit.sized(show.pieces.sunburst, hero.height * 1.25)
		FX.pop(holder, "Sun", sun, middle, 0.03 * index, {
			from = 0.35,
			to = 1.1,
			time = 0.42,
			zIndex = 5,
			rotation = index * 22,
		})
		Kit.embers(holder, middle, Vector2.new(0.05, 0.05), 5, SPARKS, 0.1)
	end
end

-- The hero who kneels: his seal's heart comes down on it, then turns behind it while the Stun lasts.
function Emperor.kneel(ground: Frame, hero: Fighter)
	local show = current(ground)
	if not show then
		return
	end
	local old = show.root:FindFirstChild("Kneel")
	if old then
		old:Destroy()
	end
	local core = Kit.sized(show.pieces.sealCore, hero.height * 1.2)
	local drop = passing(show, "Kneel", 0.9)
	local falling = FX.image("Core", core, 5, drop)
	FX.travel(drop, 0.34, function(share)
		falling.Position = View.center(hero) - xy(0, 0.5 * (1 - share ^ 3))
		falling.ImageTransparency = math.max(0, 0.6 - share * 2)
		falling.Visible = share < 1
	end)
	FX.after(show.root, 0.34, function()
		if not hero.alive then
			return
		end
		local at = View.center(hero)
		FX.pop(drop, "Wave", scaled(show.pieces.ringBurst, 0.42), hero.root.Position, 0, {
			from = 0.4,
			to = 1.3,
			time = 0.4,
			zIndex = 4,
		})
		Kit.burst(drop, at, 0.16, SPARKS, 12)
		Sound.play("ult_seismic_slam", { volume = 0.8 })
		local mark = group(show.root, "Kneel", at, 1)
		local seal = FX.image("Core", scaled(core, 1.3), 2, mark)
		seal.Position = MIDDLE
		seal.ImageTransparency = 0.12
		FX.grow(seal, 0.7, 1, 0.2, back)
		forever(mark, 5, { Rotation = 360 })
		-- The hero's own Stun ends it: a cut-in stops the battle's clock, and a cleanse ends it early.
		local since = SceneClock.clock()
		local watch: RBXScriptConnection
		watch = SceneClock.connect(RunService.Heartbeat, function()
			if not mark.Parent then
				watch:Disconnect()
				return
			end
			mark.Position = View.center(hero)
			if not hero.alive or (not hero.stunned and SceneClock.clock() - since > 0.15) then
				watch:Disconnect()
				mark.Name = "Risen"
				FX.fade(seal, 0.16, 0)
				SceneClock.delay(0.18, mark.Destroy, mark)
			end
		end)
	end)
end

-- ---- Last Decree's comets ----

-- One leaves the seal in the sky: where from, its picture and how long it flies. Nil in his other parts,
-- when his bolts leave his hand.
function Emperor.comet(ground: Frame): { from: UDim2, piece: FX.Piece, time: number }?
	local show = current(ground)
	local sky = if show then show.sky else nil
	if not show or not sky or not sky.frame.Visible or show.real.part ~= 3 then
		return nil
	end
	local holder = passing(show, "Comet", 0.5)
	FX.pop(holder, "Leaves", scaled(show.pieces.cometMotes, SKY_SCALE * 1.2), SKY, 0, {
		from = 0.4,
		to = 1.4,
		time = 0.36,
		zIndex = 4,
	})
	kick(sky.size, 0.94)
	return { from = SKY, piece = scaled(show.pieces.comet, COMET_SCALE), time = COMET_TIME }
end

function Emperor.landed(ground: Frame, at: UDim2)
	local show = current(ground)
	if show then
		local holder = passing(show, "Fallen", 0.55)
		FX.pop(
			holder,
			"Wave",
			scaled(show.pieces.cometMotes, 0.8),
			at,
			0,
			{ from = 0.4, to = 1.5, time = 0.36, zIndex = 4 }
		)
		Kit.burst(holder, at, 0.15, SPARKS, 10)
	end
end

-- ---- Doom's Judgement ----

-- It's cast. The count goes back to nothing in the same batch, but on the screen the diamonds fly
-- together in his seal and leave it as the meteor.
function Emperor.hold(ground: Frame)
	local show = current(ground)
	local sky = if show then show.sky else nil
	if not show or not sky then
		return
	end
	show.judging = true
	table.clear(show.waits)
	dim(sky, 0)
	refresh(show)
	FX.after(show.root, EmeraldHex.EMERGE - GATHER, function()
		local holder = passing(show, "Gather", GATHER + 0.1)
		for n in GEMS do
			local gem = scaled(show.pieces.sealGem, SKY_SCALE * 1.2)
			FX.throw(holder, "Diamond", gem, gemSpot(show, sky, n), SKY, GATHER, 0, function() end, 120)
		end
		showGems(sky, 0)
	end)
	FX.after(show.root, EmeraldHex.EMERGE, function()
		show.judging = false
		-- They're spent, not put out.
		show.shown.lit = 0
		kick(sky.size, 1.16)
		refresh(show)
	end)
end

-- His skin's Doom's Judgement, thrown from the seal in the sky at the heroes. The seal is the circle's
-- inner ring, and what burns on his hands is as big as he is.
function Emperor.judgement(scene: FX.Scene, _cast: Kit.Cast)
	local pieces: { [string]: FX.Piece } = {}
	for name, image in SpriteSheets.heroes[SKIN].ultimateEffects do
		local size = if name == "flame" or name == "handSigil" then 1.4 else 1
		local piece = View.imageArt(image, size)
		if piece and name ~= "innerRune" then
			pieces[name] = piece
		end
	end
	local gilded = table.clone(scene)
	gilded.skin = SKIN
	gilded.pieces = pieces
	EmeraldHex.play(gilded, { circle = SKY })
	FX.after(scene.effectLayer, EmeraldHex.LANDED, function()
		Sound.play("ult_explosion_big")
	end)
end

-- ---- The end ----

local function away(show: Show)
	if not show.root.Parent then
		return
	end
	for _, part in show.root:GetDescendants() do
		if part:IsA("ImageLabel") then
			FX.fade(part, 0.3, 0)
		end
	end
	SceneClock.delay(0.32, show.root.Destroy, show.root)
end

-- The fight is over. After a win he may still have to fall (the last hit is on its way): fall clears it.
function Emperor.over(ground: Frame, won: boolean)
	local show = current(ground)
	if show and not show.over then
		show.over = true
		local wait = if won then WON_WAIT elseif show.judging then METEOR_WAIT else LOST_WAIT
		FX.after(show.root, wait, function()
			away(show)
		end)
	end
end

-- He falls, and his seal with him.
function Emperor.fall(ground: Frame)
	local show = current(ground)
	if not show then
		return
	end
	local sky = show.sky
	local at = if sky then SKY else View.center(show.boss)
	local scale = if sky then SKY_SCALE else RING_SCALE
	if sky or show.ring or show.wreck then
		local holder = passing(show, "Fall", 1)
		FX.pop(
			holder,
			"Star",
			scaled(show.pieces.starburst, scale),
			at,
			0,
			{ from = 0.4, to = 1.2, time = 0.4, zIndex = 5 }
		)
		local pieces = FX.image("Pieces", scaled(show.pieces.sealFade, scale * 1.15), 4, holder)
		pieces.Position = at
		FX.tween(
			pieces,
			0.85,
			{ Position = at + xy(0, 0.2), Rotation = 50 },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		FX.fade(pieces, 0.45, 0.4)
		Kit.burst(holder, at, 0.34, SPARKS, 20)
	end
	show.root:Destroy()
end

-- Takes everything of his off the screen at once.
function Emperor.clear(ground: Frame, effect: Frame)
	local show = shows[ground]
	if show then
		shows[ground] = nil
		show.root:Destroy()
	end
	for _, child in effect:GetChildren() do
		if string.sub(child.Name, 1, #"Emperor") == "Emperor" then
			child:Destroy()
		end
	end
end

return Emperor
