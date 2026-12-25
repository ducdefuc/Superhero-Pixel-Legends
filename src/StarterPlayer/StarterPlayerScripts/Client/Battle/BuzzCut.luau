--!strict
-- Barber's Buzz Cut: she shrinks to a dot of light, and stings zip in from every side: two, then
-- three, then five at once. An enemy stung three times is cut open.

local FX = require(script.Parent.FighterScene)

local BuzzCut = {}

-- How many stings each swarm has, and when it strikes.
local SWARMS = { { count = 2, at = 0.5 }, { count = 3, at = 0.84 }, { count = 5, at = 1.24 } }
local STAGGER = 0.045
local FLIGHT = 0.17
local OPEN = 3
-- Canvas heights a sting starts from its target, and the turn from one side to the next (it never
-- comes from the same one twice).
local AWAY = 0.62
local TURN = 137.5

-- She shrinks away: the body closes into a star at chest height. Returns the star (the dot).
function BuzzCut.shrink(h: Frame, scene: FX.Scene, body: FX.Flyer, star: FX.Piece?): ImageLabel?
	local size = body.frame.Size
	local chest = scene.hero.center
	FX.tween(body.frame, 0.16, {
		Size = UDim2.fromScale(size.X.Scale * 0.06, size.Y.Scale * 0.06),
		Position = chest,
	}, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	if star == nil then
		return nil
	end
	FX.pop(h, "Shrink", star, chest, 0.12, { from = 1.3, to = 0.25, time = 0.22, zIndex = 6 })
	local dot = FX.image("Dot", star, 6, h)
	dot.Position = chest
	dot.Visible = false
	FX.grow(dot, 0.24, 0.24, 0.01)
	FX.after(h, 0.17, function()
		body.frame.Visible = false
		dot.Visible = true
	end)
	return dot
end

-- The dot comes home `delay` from now, and she's back at her size.
function BuzzCut.regrow(
	h: Frame,
	scene: FX.Scene,
	body: FX.Flyer,
	size: UDim2,
	dot: ImageLabel?,
	star: FX.Piece?,
	delay: number
)
	FX.after(h, delay, function()
		local home = scene.home()
		local chest = home - UDim2.fromScale(0, scene.hero.height * 0.5)
		if dot then
			FX.tween(dot, 0.2, { Position = chest })
		end
		FX.pop(h, "Back", star, chest, 0.18, { from = 0.2, to = 1.1, time = 0.26, zIndex = 6 })
		FX.after(h, 0.2, function()
			if dot then
				dot:Destroy()
			end
			FX.showPose(body, scene.poses.idle)
			body.frame.Visible = true
			body.frame.Position = home
			FX.tween(body.frame, 0.16, { Size = size }, Enum.EasingStyle.Back)
		end)
		FX.after(h, 0.4, function()
			body.frame:Destroy()
			scene.setHidden(false)
		end)
	end)
end

function BuzzCut.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "BuzzCut", 2.9)
	local body = FX.flyer(h, scene.poses.ultimate, scene.home())
	local size = body.frame.Size
	scene.setHidden(true, body)
	local dot: ImageLabel? = nil
	FX.after(h, 0.1, function()
		dot = BuzzCut.shrink(h, scene, body, p.star)
		local light = dot
		if light then
			-- Up and gone over the enemies' heads.
			FX.tweenLater(0.18, light, 0.2, {
				Position = UDim2.fromScale(scene.enemyFront, scene.hero.center.Y.Scale - 0.34),
			})
			FX.tweenLater(0.38, light, 0.9, {
				Position = UDim2.fromScale(math.min(scene.enemyFront + 0.42, 0.95), scene.hero.center.Y.Scale - 0.3),
			}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		end
	end)

	local index, side = 0, 200
	local stung: { [number]: number } = {}
	local last = #scene.hits
	for wave, swarm in SWARMS do
		for i = 1, swarm.count do
			index += 1
			local hit = scene.hits[index]
			if hit == nil then
				break
			end
			local mine = index
			local count = (stung[hit.target] or 0) + 1
			stung[hit.target] = count
			local angle = math.rad(side)
			side += TURN
			local to = hit.spot.center
			-- (A circle on the 16:9 canvas.)
			local from = to + UDim2.fromScale(math.cos(angle) * AWAY * 9 / 16, math.sin(angle) * AWAY)
			local t = swarm.at + STAGGER * (i - 1)
			FX.throw(h, "Sting", if wave == 1 then p.sting else p.dart, from, to, FLIGHT, t, function()
				hit.land()
				FX.pop(h, "Prick", p.star, to, 0, { to = 0.85, time = 0.24, rotation = math.deg(angle), zIndex = 5 })
				if count == OPEN then
					FX.pop(h, "Cut", p.cut, to, 0.02, { from = 0.3, to = 1, time = 0.5, zIndex = 6 })
					FX.pop(h, "Shards", p.shards, to, 0.06, { from = 0.5, to = 1.5, time = 0.45, zIndex = 6 })
				end
				if mine == last then
					scene.impact(to)
					FX.pop(h, "Burst", p.burst, to, 0, { from = 0.3, to = 0.95, time = 0.45, zIndex = 5 })
				end
			end)
		end
	end
	FX.after(h, 1.72, function()
		BuzzCut.regrow(h, scene, body, size, dot, p.star, 0)
	end)
end

return BuzzCut
