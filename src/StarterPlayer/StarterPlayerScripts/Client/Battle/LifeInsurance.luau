--!strict
-- Rama Tit's Life Insurance: he raises the staff, and a glowing ankh stamps itself over every hero, one after
-- the other. It hangs there until it pays ("PolicyPaid"), or gives its bit of energy at the end ("PolicyOver").

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SceneKeeper = require(script.Parent.SceneKeeper)
local TweenService = game:GetService("TweenService")

local LifeInsurance = { noHits = true }

local RAISE, EACH = 0.32, 0.1
local POLICY = "Policy"
-- It's void by then even if the battle never says so (HeroDefinitions' insure has 8 s).
local LONGEST = 12
local FEET = Vector2.new(0.5, 1)

type Policies = { [Frame]: ImageLabel }

local sold: SceneKeeper.Keeper<Policies> = SceneKeeper.new()

local function policyOf(layer: Frame, source: number, root: Frame?): ImageLabel?
	local policies = sold.get(layer, source)
	local art = if policies and root then policies[root] else nil
	if policies and root then
		policies[root] = nil
	end
	return if art and art.Parent then art else nil
end

local function sell(policies: Policies, spot: FX.Spot, piece: FX.Piece?)
	local root = spot.root
	if piece == nil or root == nil or root.Parent == nil or not FX.standing(spot) then
		return
	end
	local old = root:FindFirstChild(POLICY)
	if old then
		old:Destroy()
	end
	local art = FX.image(POLICY, piece, 7, root)
	local size = 0.52
	art.Size = UDim2.fromScale(piece.size.X.Scale * size / spot.width, piece.size.Y.Scale * size / spot.height)
	art.Position = UDim2.fromScale(0.5, -0.5)
	FX.grow(art, 0.2, 1, 0.14, Enum.EasingStyle.Back)
	local bob = SceneClock.tweenInfo(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	TweenService:Create(art, bob, { Position = UDim2.fromScale(0.5, -0.56) }):Play()
	policies[root] = art
	SceneClock.delay(LONGEST, art.Destroy, art)
end

function LifeInsurance.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	LifeInsurance.clear(layer, source)
	local h = FX.holder(layer, "LifeInsurance", 2.4)
	local g = FX.holder(scene.groundLayer, "LifeInsuranceSeal", 2.4)
	local team = FX.living(scene)
	local close = RAISE + EACH * #team
	scene.holdPose(close + 0.4)
	local staff = scene.onHero(Vector2.new(0.36, 0.92))
	local tint = FX.shade(g, Color3.fromRGB(34, 24, 6))
	FX.tween(tint, 0.25, { BackgroundTransparency = 0.5 })
	FX.tweenLater(close + 0.2, tint, 0.4, { BackgroundTransparency = 1 })

	-- It has always been a pyramid.
	FX.rise(
		g,
		"Pyramid",
		p.charged or p.pyramid,
		scene.home(),
		0.02,
		{ rise = 0.2, hold = close + 0.05, sink = 0.25 },
		3,
		1
	)
	FX.pop(h, "Staff", p.glow, staff, 0.1, { from = 0.15, to = 0.85, time = RAISE + 0.25, zIndex = 7 })
	FX.pop(h, "Twinkle", p.twinkle, staff, 0.2, { from = 0.4, to = 1.5, time = 0.45, zIndex = 7 })
	FX.after(h, RAISE, scene.heal)

	-- Stamp, stamp, stamp.
	local policies: Policies = {}
	sold.keep(layer, source, policies)
	for i, spot in team do
		local t = RAISE + EACH * (i - 1)
		if p.beam then
			FX.after(h, t - 0.08, function()
				local art = FX.beam(h, "Sold", p.beam, staff, spot.center, 0.45, 5, 0.08)
				FX.fade(art, 0.12, 0.1)
			end)
		end
		FX.pop(h, "Stamp", p.glow, spot.center, t, { from = 1.9, to = 0.95, time = 0.42, zIndex = 8 })
		FX.pop(g, "Seal", p.ring, spot.feet, t + 0.04, { from = 0.3, to = 0.62, time = 0.5 })
		FX.pop(h, "Bits", p.twinkle, spot.center, t + 0.08, { from = 0.5, to = 1.3, time = 0.45, zIndex = 8 })
		FX.after(h, t + 0.22, function()
			if sold.get(layer, source) == policies then
				sell(policies, spot, p.ankh)
			end
		end)
	end
	FX.after(h, close - EACH * 0.5, function()
		scene.impact(FX.middle(team))
	end)
end

function LifeInsurance.update(layer: Frame, ground: Frame, context: FX.Later)
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local p = context.pieces
	local art = policyOf(layer, context.source, spot.root)
	if context.stage == "PolicyGone" then
		if art then
			FX.tween(art, 0.2, { ImageTransparency = 1 })
			SceneClock.delay(0.2, art.Destroy, art)
		end
		return
	end
	if art then
		art:Destroy()
	end
	local h = FX.riding(layer, spot, "PolicyPays", 1.1)
	local over = spot.center - UDim2.fromScale(0, spot.height)
	if context.stage == "PolicyPaid" then
		-- It comes down on the hero and breaks into light.
		local g = FX.holder(ground, "PolicyFloor", 1.1)
		if p.ankh then
			local paid = FX.image("Paid", p.ankh, 8, h)
			paid.Position = over
			FX.grow(paid, 0.6, 1.3, 0.14)
			FX.tween(paid, 0.14, { Position = spot.center }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FX.fade(paid, 0.14, 0.16)
		end
		FX.pop(g, "Light", p.burst, spot.feet, 0.12, { from = 0.3, to = 0.85, time = 0.6, zIndex = 4, anchor = FEET })
		FX.pop(h, "Glow", p.glow, spot.center, 0.13, { from = 0.4, to = 1.3, time = 0.45, zIndex = 7 })
		FX.pop(h, "Twinkle", p.twinkle, spot.center, 0.2, { from = 0.5, to = 1.7, time = 0.6, zIndex = 8 })
	else
		-- Nobody needed it: a coin back.
		FX.throw(h, "Coin", p.coin, over, spot.center, 0.2, 0, function()
			FX.pop(h, "Twinkle", p.twinkle, spot.center, 0, { from = 0.3, to = 0.9, time = 0.35, zIndex = 7 })
		end, 0)
	end
end

function LifeInsurance.release(layer: Frame, source: number?)
	for _, policies in sold.take(layer, source) do
		for _, art in policies do
			if art.Parent then
				FX.tween(art, 0.2, { ImageTransparency = 1 })
				SceneClock.delay(0.2, art.Destroy, art)
			end
		end
	end
end

function LifeInsurance.clear(layer: Frame, source: number?)
	for _, policies in sold.take(layer, source) do
		for _, art in policies do
			art:Destroy()
		end
	end
end

return LifeInsurance
