--!strict
-- 7/11 Shield Hero's Buy One, Get One: he throws his shield at the biggest enemy and it shatters over
-- everyone. He looks at his empty arm, the spare drops into it, and he throws that one too.

local FX = require(script.Parent.FighterScene)

local BuyOneGetOne = {}

local THROWS = { 0.2, 1.24 }
local FLIGHT = 0.2
-- From the hit to the shield breaking, and to its shards reaching the others.
local CRACK = 0.12
local SHARDS = 0.1
local SPARE = 0.3

function BuyOneGetOne.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "BuyOneGetOne", 2.9)
	local height = scene.hero.height
	local body = FX.flyer(h, scene.poses.attack, scene.home())
	scene.setHidden(true, body)
	FX.follow(h, body, scene.home, 2.6)
	local function hand(): UDim2
		return FX.fromFeet(scene.home(), height, Vector2.new(0.42, 0.68))
	end

	-- Odd passes are the throws, even ones what each throw shatters over.
	local throws: { FX.Hit } = {}
	local shatters: { { FX.Hit } } = { {}, {} }
	for _, hit in scene.hits do
		local pass = hit.pass or 1
		local number = math.clamp(math.ceil(pass / 2), 1, 2)
		if pass % 2 == 1 then
			throws[number] = hit
		else
			table.insert(shatters[number], hit)
		end
	end

	local finish = 0
	for number, start in THROWS do
		local hit = throws[number]
		if hit == nil then
			continue
		end
		local to = hit.spot.center
		local last = throws[number + 1] == nil
		FX.after(h, start - 0.12, function()
			FX.showPose(body, scene.poses.attack)
			FX.tween(body.picture, 0.1, { Position = UDim2.fromScale(-0.06, 0) })
		end)
		FX.after(h, start, function()
			FX.showPose(body, scene.poses.ultimate)
			FX.tween(body.picture, 0.08, { Position = UDim2.fromScale(0.05, 0) })
			FX.pop(h, "Whoosh", p.sparks, hand(), 0, { to = 1.1, time = 0.24 })
			FX.throw(h, "Shield", p.fly, hand(), to, FLIGHT, 0, function()
				hit.land()
				scene.knockBack(hit.target, 0.3)
			end)
		end)
		local land = start + FLIGHT
		FX.pop(h, "Clang", p.hit, to, land, { from = 0.7, to = 1.05, time = CRACK * 2, zIndex = 5 })

		-- It cracks, and bursts over the whole line.
		local size = if last then 1.5 else 1.1
		local burst = land + CRACK
		FX.after(h, burst, function()
			if last then
				scene.impact(to)
			elseif scene.shake then
				scene.shake(0.5)
			end
		end)
		FX.pop(h, "Shatter", p.shatter, to, burst, { from = 0.3, to = size, time = 0.5, zIndex = 6 })
		for i, other in shatters[number] do
			local at = burst + SHARDS + 0.02 * (i - 1)
			if other.target ~= hit.target then
				FX.throw(h, "Shards", p.sparks, to, other.spot.center, SHARDS, burst + 0.02 * (i - 1), other.land, 260)
			else
				FX.after(h, burst, other.land)
			end
			FX.pop(h, "Star", p.star, other.spot.center, at, { from = 0.2, to = 0.65, time = 0.3, zIndex = 5 })
		end
		finish = burst + 0.4

		-- An empty arm. Good thing it came with a spare.
		if number == 1 then
			local drop = burst + 0.18
			FX.tweenLater(drop - 0.04, body.picture, 0.12, { Position = UDim2.fromScale(0, 0) })
			FX.after(h, drop, function()
				local spare = FX.image("Spare", p.spare or p.flat, 5, h)
				local arm = hand()
				spare.Position = arm - UDim2.fromScale(0.13, 0.85)
				spare.Rotation = -40
				FX.tween(spare, SPARE, { Position = arm, Rotation = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				FX.after(h, SPARE, function()
					spare:Destroy()
					FX.showPose(body, scene.poses.idle)
				end)
				FX.pop(h, "Catch", p.star, arm, SPARE, { from = 0.2, to = 0.55, time = 0.24, zIndex = 6 })
			end)
			finish = math.max(finish, drop + SPARE + 0.2)
		end
	end

	FX.after(h, finish, function()
		body.frame:Destroy()
		scene.setHidden(false)
	end)
end

return BuyOneGetOne
