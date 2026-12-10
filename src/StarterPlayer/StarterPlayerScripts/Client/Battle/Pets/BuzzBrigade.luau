--!strict
-- Ant Tony's Buzz Brigade (designed by Codex, docs/PET_CONCEPTS.md): Tony opens his wings and tips
-- into his flying pose; four gold ants peel from behind his wing roots, overtake him and bank round
-- each enemy's shoulder in turn, front to back, with three quick stings each (a gold sparkle on
-- every sting, as its damage shows), while an amber oval skims the ground beneath them. Then the
-- ants scatter and Tony levels out. Pieces: antA, antB, antC, antD, stingSpark, swarmOval.

local BattleLayout = require(script.Parent.Parent.BattleLayout)
local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.PetScene)

type Scene = PetScene.Scene
type Piece = FighterScene.Piece

local ASPECT = BattleLayout.ASPECT
local POSE_TIME = 1.4
-- The ants leave his wings, reach the first enemy, are done with the last, and are gone. Each enemy
-- gets an even share of the stinging time, but at least MIN_TURN (many enemies take longer).
local LEAVE_AT = 0.3
local FIRST_STING = 0.5
local LAST_STING = 1.1
local MIN_TURN = 0.15
local SCATTER_TIME = 0.3
local STINGS = 3
-- Where on Tony the ants peel off (his wing roots) and where they sting an enemy (its shoulder).
local WING_ROOTS = Vector2.new(-0.1, 0.72)
local SHOULDER = Vector2.new(0, 0.74)
-- Each ant circles the swarm's middle: how wide and tall the loop is (hero heights), how fast
-- (turns a second), and how far behind the leader each ant flies (seconds).
local LOOP_WIDTH = 0.22
local LOOP_HEIGHT = 0.12
local LOOP_SPEED = 1.6
local ANT_LAG = 0.05
-- How far a sting's sparkle lands from the shoulder (hero heights), and the ants' tilt as they climb
-- or dive: degrees at CLIMB_SPEED (canvas heights a second) or faster.
local STING_SPREAD = 0.12
local MAX_TILT = 25
local CLIMB_SPEED = 0.5
-- The ground oval: how see-through it is at most.
local OVAL_TRANSPARENCY = 0.15

local BuzzBrigade = {}

-- The swarm's middle at time t: from his wings to each enemy's shoulder in turn (lingering there
-- for its stings), keyframes eased between. Each keyframe says where it is when asked, since the
-- enemies may walk while the ants fly.
type Key = { t: number, at: () -> UDim2 }
local function pathAt(keys: { Key }, t: number): UDim2
	if t <= keys[1].t then
		return keys[1].at()
	end
	for index = 2, #keys do
		local key = keys[index]
		if t <= key.t then
			local before = keys[index - 1]
			local share = PetScene.smooth((t - before.t) / math.max(key.t - before.t, 1e-6))
			return FighterScene.lerp(before.at(), key.at(), share)
		end
	end
	return keys[#keys].at()
end

function BuzzBrigade.play(scene: Scene)
	local pieces = scene.pieces
	local hero = PetScene.HERO_HEIGHT
	local step = PetScene.firstStep(scene)
	if step == nil or #step.contacts == 0 then
		scene.act(POSE_TIME)
		return
	end
	local contacts = step.contacts
	-- Each enemy's turn, front to back.
	local turn = math.max((LAST_STING - FIRST_STING) / #contacts, MIN_TURN)
	local scatterAt = FIRST_STING + turn * #contacts
	local lifetime = scatterAt + SCATTER_TIME + 0.2
	local holder = FighterScene.holder(scene.effectLayer, "BuzzBrigade", lifetime)
	local ground = FighterScene.holder(scene.groundLayer, "BuzzBrigadeGround", lifetime)
	scene.act(math.max(POSE_TIME, scatterAt))
	local wings = scene.onPet(WING_ROOTS)
	local keys: { Key } = {
		{
			t = LEAVE_AT,
			at = function(): UDim2
				return wings
			end,
		},
	}
	for index, contact in contacts do
		local function shoulder(): UDim2
			return FighterScene.on(contact.spot, SHOULDER)
		end
		local start = FIRST_STING + (index - 1) * turn
		table.insert(keys, { t = start, at = shoulder })
		table.insert(keys, { t = start + turn * 0.7, at = shoulder })

		-- Three stings in its turn; the last lands all it has left.
		for sting = 1, STINGS do
			local at = start + turn * (sting - 0.5) / STINGS
			task.delay(at, function()
				if sting == STINGS then
					contact.land()
				else
					contact.hit()
				end
				if index == 1 and sting == 1 then
					scene.word(FighterScene.on(contact.spot, Vector2.new(0, 1.35)))
				end
			end)
			local offset = UDim2.fromScale(
				(math.random() * 2 - 1) * STING_SPREAD * hero / ASPECT,
				(math.random() * 2 - 1) * STING_SPREAD * hero
			)
			PetScene.popOn(holder, "StingSpark", pieces.stingSpark, function(): UDim2
				return shoulder() + offset
			end, at, { from = 0.3, to = 1, time = 0.3, zIndex = 5, rotation = math.random(-20, 20) })
		end
	end

	-- The ants, each on its own loop round the swarm's middle, a little behind the one before.
	local ants: { Piece } = {}
	for _, name in { "antA", "antB", "antC", "antD" } do
		local piece = pieces[name]
		if piece then
			table.insert(ants, piece)
		end
	end
	local duration = scatterAt + SCATTER_TIME - LEAVE_AT
	-- Which way each ant flies off when they scatter (degrees from straight up, to the right).
	local scatter = { -50, -15, 20, 60 }
	-- Where ant number `index` (of `count`) is at time t.
	local function antAt(index: number, count: number, t: number): UDim2
		local lagged = math.max(t - (index - 1) * ANT_LAG, LEAVE_AT)
		-- They spread out into their loops as they leave his wings.
		local spread = PetScene.smooth((lagged - LEAVE_AT) / 0.15)
		local angle = (lagged * LOOP_SPEED + (index - 1) / count) * math.pi * 2
		local at = pathAt(keys, lagged)
			+ UDim2.fromScale(
				math.cos(angle) * LOOP_WIDTH * hero / ASPECT * spread,
				math.sin(angle) * LOOP_HEIGHT * hero * spread
			)
		if t > scatterAt then
			local share = (t - scatterAt) / SCATTER_TIME
			local direction = math.rad(scatter[(index - 1) % #scatter + 1])
			at += UDim2.fromScale(math.sin(direction) * share * 0.08, -math.cos(direction) * share * 0.12)
		end
		return at
	end
	FighterScene.after(holder, LEAVE_AT, function()
		local labels: { ImageLabel } = {}
		for index, piece in ants do
			local label = FighterScene.image(`Ant{index}`, piece, 4, holder)
			label.Position = wings
			label.ImageTransparency = 1
			labels[index] = label
		end
		PetScene.every(holder, duration, function(elapsed: number)
			local t = elapsed + LEAVE_AT
			for index, label in labels do
				local at = antAt(index, #labels, t)
				label.Position = at
				label.ImageTransparency = if t > scatterAt
					then (t - scatterAt) / SCATTER_TIME
					else 1 - PetScene.smooth((t - LEAVE_AT) / 0.08)
				-- Nose up as it climbs and down as it dives.
				local climb = (at.Y.Scale - antAt(index, #labels, t + 0.03).Y.Scale) / 0.03
				label.Rotation = -math.clamp(climb / CLIMB_SPEED, -1, 1) * MAX_TILT
			end
		end)
	end)

	-- The amber oval skims the ground beneath the swarm.
	local oval = pieces.swarmOval
	if oval then
		FighterScene.after(ground, LEAVE_AT, function()
			local label = FighterScene.image("SwarmOval", oval, 1, ground)
			label.ImageTransparency = 1
			PetScene.every(ground, duration, function(elapsed: number)
				local t = elapsed + LEAVE_AT
				local middle = pathAt(keys, t)
				-- On the ground under the enemy it's over (or under Tony at first).
				local feetY = scene.pet.feet.Y.Scale
				for index, contact in contacts do
					if t >= FIRST_STING + (index - 1) * turn - turn * 0.3 then
						feetY = contact.spot.feet.Y.Scale
					end
				end
				label.Position = UDim2.fromScale(middle.X.Scale, feetY)
				local fadeIn = PetScene.smooth((t - LEAVE_AT) / 0.15)
				local fadeOut = 1 - PetScene.smooth((t - scatterAt) / SCATTER_TIME)
				label.ImageTransparency = 1 - (1 - OVAL_TRANSPARENCY) * fadeIn * fadeOut
			end)
		end)
	end
end

return BuzzBrigade
