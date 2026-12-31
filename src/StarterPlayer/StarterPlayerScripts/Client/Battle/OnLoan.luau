--!strict
-- Canto's On Loan: the ten rings slip off his fingers, open in a circle over his head and go to the team,
-- two or three round each hero. A ring that catches a hit (the battle's "LoanRing") rings like a bell, flies
-- into whoever dealt it and comes home to his hand.

local FX = require(script.Parent.FighterScene)
local SceneKeeper = require(script.Parent.SceneKeeper)
local SkinLooks = require(script.Parent.SkinLooks)

local OnLoan = { noHits = true, impactLater = true }

local OVER = Vector2.new(0, 1.55)
local HANDS = { Vector2.new(-0.42, 0.86), Vector2.new(0.42, 0.86) }
local LEND, STEP, FLY = 0.62, 0.035, 0.24
-- As the battle's own (BattleSim's RING_FLIGHT).
local BACK = 0.3
-- How big a ring is on the way round a hero, and its turns a second.
local SMALL, TURNS = 0.66, 0.42
-- They go on in the next waves, until they're used up. (Another cast starts it all again.)
local LONGEST = 180

type Ring = { art: ImageLabel, home: number, sent: number, from: UDim2 }
type Loan = { front: Frame, back: Frame, team: { FX.Spot }, rings: { Ring } }

local loans: SceneKeeper.Keeper<Loan> = SceneKeeper.new()

-- The middle of a hero, where he is now.
local function chest(spot: FX.Spot): UDim2
	local root, feet = spot.root, spot.feet
	if root and root.Parent then
		local x = root.Position.X.Scale
		feet = UDim2.fromScale(if spot.flipped then 1 - x else x, root.Position.Y.Scale)
	end
	return feet - UDim2.fromScale(0, spot.height * 0.45)
end

local function ringOf(p: { [string]: FX.Piece }): FX.Piece?
	return p.ring or p.green
end

local function lend(loan: Loan, piece: FX.Piece)
	FX.travel(loan.front, LONGEST, function(share)
		local t = share * LONGEST
		local standing = {}
		for i, spot in loan.team do
			if FX.standing(spot) then
				table.insert(standing, i)
			end
		end
		if #standing == 0 then
			return
		end
		-- Who has how many, so that they keep the same distance.
		local has: { [number]: number } = {}
		for i, ring in loan.rings do
			if not table.find(standing, ring.home) then
				ring.home = standing[(i - 1) % #standing + 1]
			end
			has[ring.home] = (has[ring.home] or 0) + 1
		end
		local nth: { [number]: number } = {}
		for _, ring in loan.rings do
			local spot = loan.team[ring.home]
			nth[ring.home] = (nth[ring.home] or 0) + 1
			local angle = math.pi * 2 * (nth[ring.home] / has[ring.home] + t * TURNS)
			local round = chest(spot)
				+ UDim2.fromScale(math.cos(angle) * spot.width * 0.62, math.sin(angle) * spot.height * 0.13)
			local gone = math.clamp((t - ring.sent) / FLY, 0, 1)
			local behind = gone >= 1 and math.sin(angle) < 0
			local art = ring.art
			art.Position = FX.lerp(ring.from, round, gone * gone * (3 - 2 * gone))
			art.Parent = if behind then loan.back else loan.front
			local size = if behind then SMALL * 0.86 else SMALL + (1 - gone) * 0.3
			art.Size = UDim2.fromScale(piece.size.X.Scale * size, piece.size.Y.Scale * size)
			art.ImageColor3 = if behind then Color3.fromRGB(190, 190, 190) else Color3.new(1, 1, 1)
		end
	end)
end

function OnLoan.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	scene.holdPose(1.25)
	OnLoan.clear(layer, source)
	local h = FX.holder(layer, "OnLoan", 1.8)
	local over = scene.onHero(OVER)
	for i, name in { "backHand", "frontHand" } do
		local hand = scene.onHero(SkinLooks.point(scene, name, HANDS[i]))
		FX.pop(h, "Off", p.flash, hand, 0.04 * i, { from = 0.3, to = 0.95, time = 0.32, zIndex = 6 })
	end
	local circle = p.circle
	if circle then
		local art = FX.image("Circle", circle, 5, h)
		art.Position = scene.hero.center
		FX.grow(art, 0.15, 1.05, 0.26, Enum.EasingStyle.Back)
		FX.tween(art, 0.26, { Position = over })
		FX.tween(art, LEND, { Rotation = 36 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		FX.fade(art, 0.16, LEND - 0.02)
	end
	FX.pop(h, "Bits", p.shards, over, 0.24, { from = 0.6, to = 1.5, time = 0.5, zIndex = 4 })

	local piece = ringOf(p)
	if piece then
		local front = FX.holder(layer, "Loan", LONGEST)
		local loan: Loan = {
			front = front,
			back = FX.holder(scene.groundLayer, "LoanBehind", LONGEST),
			team = scene.team,
			rings = {},
		}
		loans.keep(layer, source, loan)
		local radius = if circle then circle.size.Y.Scale * 0.42 else 0.08
		for i = 1, 10 do
			local angle = math.pi * 2 * i / 10
			local from = UDim2.fromScale(
				over.X.Scale + math.cos(angle) * radius * 9 / 16,
				over.Y.Scale + math.sin(angle) * radius
			)
			local art = FX.image("Ring", piece, 6, front)
			art.Position = from
			-- (Till then they're still in the circle.)
			art.ImageTransparency = 1
			FX.tweenLater(LEND - 0.04, art, 0.06, { ImageTransparency = 0 })
			table.insert(loan.rings, {
				art = art,
				home = (i - 1) % math.max(#scene.team, 1) + 1,
				sent = LEND + STEP * (i - 1),
				from = from,
			})
		end
		lend(loan, piece)
	end
	FX.after(h, LEND, function()
		scene.heal()
		scene.impact(over)
	end)
	for i, spot in FX.living(scene) do
		FX.pop(h, "Lent", p.whirl, spot.center, LEND + FLY + 0.05 * i, {
			from = 0.5,
			to = 1.35,
			time = 0.42,
			zIndex = 5,
			rotation = 30 * i,
		})
	end
end

function OnLoan.update(layer: Frame, _ground: Frame, context: FX.Later)
	if context.stage == "LoanOver" then
		OnLoan.release(layer, context.source)
		return
	end
	local spot, enemy = context.spots[1], context.origin
	if spot == nil then
		return
	end
	local p = context.pieces
	-- One of his own, or of whoever has one left. (More can be left than the battle says: a cast that
	-- comes with a hit starts with ten again.)
	local loan = loans.get(layer, context.source)
	if loan then
		local taken = nil
		for i, ring in loan.rings do
			local here = loan.team[ring.home]
			if here.root == spot.root then
				taken = i
				break
			end
		end
		local ring = table.remove(loan.rings, taken or #loan.rings)
		if ring then
			ring.art:Destroy()
		end
	end
	local h = FX.holder(layer, "LoanRing", 1.4)
	local at = FX.on(spot, Vector2.new(0.42, 0.55))
	FX.pop(h, "Bell", p.whirl or p.cross, at, 0, { from = 0.5, to = 1.25, time = 0.3, zIndex = 7, rotation = 25 })
	FX.pop(h, "Rung", p.bits or p.twinkle, at, 0.02, { from = 0.6, to = 1.8, time = 0.3, zIndex = 6 })
	if enemy == nil then
		return
	end
	local home = context.hero
	local hand = SkinLooks.point(context, "frontHand", HANDS[2])
	FX.throw(h, "Return", p.dart or p.shot, at, enemy.center, BACK - 0.08, 0.08, function()
		FX.pop(h, "Hit", p.burst or p.cross, enemy.center, 0, { from = 0.3, to = 0.9, time = 0.36, zIndex = 8 })
		if FX.standing(home) then
			FX.throw(h, "Home", ringOf(p), enemy.center, FX.on(home, hand), 0.26, 0.06, function()
				FX.pop(h, "Caught", p.flash or p.twinkle, FX.on(home, hand), 0, {
					from = 0.3,
					to = 0.6,
					time = 0.24,
					zIndex = 6,
				})
			end, -540)
		end
	end)
end

-- They're used up, or he fell: what's left drops.
function OnLoan.release(layer: Frame, source: number?)
	for _, loan in loans.take(layer, source) do
		loan.back:Destroy()
		if loan.front.Parent then
			local h = FX.holder(layer, "LoanDropped", 0.6)
			for _, ring in loan.rings do
				local art = ring.art:Clone()
				art.Parent = h
				FX.tween(
					art,
					0.4,
					{ Position = art.Position + UDim2.fromScale(0, 0.09), ImageTransparency = 1 },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
			end
			loan.front:Destroy()
		end
	end
end

function OnLoan.clear(layer: Frame, source: number?)
	for _, loan in loans.take(layer, source) do
		loan.front:Destroy()
		loan.back:Destroy()
	end
end

return OnLoan
