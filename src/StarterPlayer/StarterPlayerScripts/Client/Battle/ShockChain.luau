--!strict
-- Agent Hero's Shock Chain (designed by Codex, batch 4): she crosses her batons (her ultimate pose)
-- and two glints slide down them to the crossing, where current forks and flickers. She hops into
-- reach and taps the front enemy with her lead baton (its hit and stun). Then the circuit closes
-- down the line: two lines of current grow from each enemy to the next, one at the shoulders and
-- one at the hips, a bright pin riding each growing end, and each enemy's hit and stun land as both
-- pins reach it, with a flash on its body and a mark at its feet. On the last contact every link
-- flares, then they collapse back toward her, and she hops home. An electric clamp stays on each
-- stunned enemy while the stun lasts (BattleView draws `stuck`). Pieces: pin, fork, upperLink,
-- lowerLink, snap, pad, stuck.

local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

-- Where her batons cross in her ultimate pose, and their upper ends, in her heights from her feet.
local CROSSING = Vector2.new(0.08, 0.52)
local BATON_ENDS = { Vector2.new(-0.14, 0.72), Vector2.new(0.3, 0.72) }
local CHARGE_TIME = 0.35
-- She hops into reach and the baton lands at FIRST_HIT.
local HOP_HEIGHT = 0.15
local THRUST_AT = 0.6
local FIRST_HIT = 0.68
-- The time between hits down the line, smaller on a long line so it fits in LINE_TIME.
local HIT_GAP = 0.18
local LINE_TIME = 0.84
-- She stops this share of the way from touching the front enemy to standing on it.
local OVERLAP = 0.25
-- Where the two links run on each enemy, in its heights from its feet.
local SHOULDER = 0.75
local HIP = 0.35
local LINK_THICKNESS = 0.9
-- A finished link dims to this, so the next one reads clearly.
local DIM_TRANSPARENCY = 0.75
local FLARE_TIME = 0.06
local COLLAPSE_TIME = 0.23
local HOME_TIME = 0.34
local LAST_SNAP = 1.3

local ShockChain = {}

-- A line of current from `from` to `to` that grows from `from` over `duration`.
local function growLink(holder: Frame, piece: Piece, from: UDim2, to: UDim2, duration: number): ImageLabel
	local link = FighterScene.stretch(holder, "Link", piece, from, to, LINK_THICKNESS, 3)
	local full = link.Size
	link.Position = from
	link.Size = UDim2.fromScale(0, full.Y.Scale)
	FighterScene.tween(
		link,
		duration,
		{ Position = FighterScene.lerp(from, to, 0.5), Size = full },
		Enum.EasingStyle.Linear
	)
	return link
end

function ShockChain.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "ShockChain", 3.5)
	local ground = FighterScene.holder(scene.groundLayer, "ShockChainPads", 3.5)
	local home = scene.home()
	local height = scene.hero.height
	local count = #scene.targets
	if count == 0 then
		return
	end
	-- Front to back.
	local order: { number } = {}
	for index in scene.targets do
		table.insert(order, index)
	end
	table.sort(order, function(a: number, b: number)
		return scene.targets[a].feet.X.Scale < scene.targets[b].feet.X.Scale
	end)
	local gap = math.min(HIT_GAP, LINE_TIME / math.max(1, count - 1))
	local function hitTime(number: number): number
		return FIRST_HIT + (number - 1) * gap
	end
	local last = hitTime(count)
	local pad: Piece? = nil
	if pieces.pad then
		-- Flattened to half its height: a mark on the floor.
		local size = pieces.pad.size
		pad = { image = pieces.pad.image, size = UDim2.fromScale(size.X.Scale, size.Y.Scale * 0.5) }
	end

	-- The charge: glints slide down the crossed batons and current forks where they meet.
	scene.holdPose(CHARGE_TIME + 0.05)
	local crossing = FighterScene.fromFeet(home, height, CROSSING)
	for _, batonEnd in BATON_ENDS do
		FighterScene.throw(
			holder,
			"Glint",
			pieces.pin,
			FighterScene.fromFeet(home, height, batonEnd),
			crossing,
			0.22,
			0,
			function() end,
			180
		)
	end
	for flicker = 0, 1 do
		FighterScene.pop(
			holder,
			"Fork",
			pieces.fork,
			crossing,
			0.22 + flicker * 0.08,
			{ from = 0.6, to = 1.1, time = 0.12, rotation = flicker * 40, zIndex = 5 }
		)
	end

	-- She hops into reach and drives the lead baton in.
	local first: Spot = scene.targets[order[1]]
	local reach = FighterScene.strikeFeet(scene, first, OVERLAP)
	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	flyer.frame.Visible = false
	FighterScene.after(holder, CHARGE_TIME, function()
		scene.setHidden(true)
		flyer.frame.Visible = true
		FighterScene.hop(flyer, reach, FIRST_HIT - CHARGE_TIME, height * HOP_HEIGHT)
	end)
	FighterScene.after(holder, THRUST_AT, function()
		FighterScene.showPose(flyer, scene.poses.attack)
	end)

	-- Each contact: the hit and stun, a flash on the body and a mark at the feet.
	local function contact(index: number, at: number, final: boolean)
		local spot: Spot = scene.targets[index]
		FighterScene.after(holder, at, function()
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
			if final then
				scene.impact(spot.center)
			end
		end)
		FighterScene.pop(
			holder,
			"Snap",
			pieces.snap,
			spot.center,
			at,
			{ from = 0.4, to = if final then LAST_SNAP else 1, time = 0.3, zIndex = 5 }
		)
		FighterScene.pop(ground, "Pad", pad, spot.feet, at, { from = 0.5, to = 1.1, time = 1.2 })
	end
	contact(order[1], FIRST_HIT, count == 1)

	-- The circuit closes down the line, one gap at a time.
	local links: { ImageLabel } = {}
	for number = 2, count do
		local index = order[number]
		local fromSpot: Spot = scene.targets[order[number - 1]]
		local toSpot: Spot = scene.targets[index]
		local start = hitTime(number - 1)
		local duration = hitTime(number) - start
		FighterScene.after(holder, start, function()
			for _, link in links do
				FighterScene.tween(link, 0.08, { ImageTransparency = DIM_TRANSPARENCY })
			end
			for _, level in { SHOULDER, HIP } do
				local piece = if level == SHOULDER then pieces.upperLink else pieces.lowerLink
				local from = FighterScene.on(fromSpot, Vector2.new(0, level))
				local to = FighterScene.on(toSpot, Vector2.new(0, level))
				if piece then
					table.insert(links, growLink(holder, piece, from, to, duration))
				end
				FighterScene.throw(holder, "Pin", pieces.pin, from, to, duration, 0, function() end, 360)
			end
		end)
		contact(index, hitTime(number), number == count)
	end

	-- On the last contact every link flares, then they collapse back toward her.
	FighterScene.after(holder, last, function()
		for _, link in links do
			FighterScene.tween(link, FLARE_TIME, { ImageTransparency = 0 }, Enum.EasingStyle.Linear)
		end
		for number = #links, 1, -1 do
			local link = links[number]
			local share = (#links - number) / math.max(1, #links)
			FighterScene.tweenLater(
				FLARE_TIME + share * COLLAPSE_TIME * 0.5,
				link,
				COLLAPSE_TIME * 0.5,
				{ Size = UDim2.fromScale(0, link.Size.Y.Scale), ImageTransparency = 1 },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
		end
		FighterScene.showPose(flyer, scene.poses.ultimate)
	end)

	-- She hops home.
	local back = math.max(1.08, last + 0.12)
	FighterScene.after(holder, back, function()
		FighterScene.hop(flyer, home, HOME_TIME, height * HOP_HEIGHT)
	end)
	FighterScene.after(holder, back + HOME_TIME, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
		scene.holdPose(0.3)
		FighterScene.pop(holder, "Wink", pieces.pin, crossing, 0, { from = 1, to = 0.2, time = 0.25, zIndex = 5 })
	end)
	-- If the scene is cut short, she still shows again.
	task.delay(back + HOME_TIME + 0.05, function()
		if holder.Parent == nil then
			scene.setHidden(false)
		end
	end)
end

return ShockChain
