--!strict
-- Green Imp's Glider: Buzzsaw Flyby (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, G3
-- 2026-12-13). The glider shows under the wearer's feet with a jet of exhaust, then screams off low
-- across the enemy line, front to back, a spinning buzzsaw blade on its nose and green speed lines
-- streaming behind. As it passes each enemy in place, a crescent cut flashes on it (its hit); past
-- the last it shrieks (VRRREEE!), climbs and swings back to the wearer in a green streak, and the
-- wearer rides the slipstream (the Haste). Pieces: the glider's own picture; Toofs' wheel (the
-- saw); Green Imp's jet; Corve Glavius's crescent; Empathy Alien's sparkle.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- It revs until GO_AT, crosses the line until PAST_AT, and is back at the wearer at HOME_AT.
local GO_AT = 0.25
local PAST_AT = 0.8
local HOME_AT = 1.2
local SWEEP = 1
local HASTE = 2
-- Where the glider rides (the wearer's feet, and enemies' waists), in widths across and heights up.
local DECK = Vector2.new(0.1, 0.08)
local WAIST = Vector2.new(0, 0.45)
local GLIDER_HEIGHT = 0.5
-- How far past the last enemy it goes, and how high it climbs on the way back (canvas heights).
local OVERSHOOT = 0.06
local RETURN_LIFT = 0.22

local BuzzsawFlyby = {
	borrow = {
		saw = { pet = "Toofs", piece = "wheelC", scale = 0.7 },
		jet = { hero = "GreenImp", piece = "jet", scale = 0.6 },
		cut = { hero = "CorveGlavius", piece = "crescent", scale = 0.4 },
		sparkle = { hero = "EmpathyAlien", piece = "sparkle", scale = 0.6 },
	},
	word = "VRRREEE!",
	color = Color3.fromRGB(130, 235, 60),
}

function BuzzsawFlyby.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "BuzzsawFlyby", 2)
	local hero = scene.hero
	local function deck(): UDim2
		return FighterScene.on(hero, DECK)
	end
	local sweep = GearScene.contacts(scene, SWEEP)
	local start = deck()
	local times = PetScene.byDistance(sweep, start, GO_AT + 0.12, PAST_AT - 0.08)

	-- Where it is along the way: low through the enemies' waists, past the furthest one, then up
	-- and back.
	local lastSpot: FighterScene.Spot? = nil
	for _, contact in sweep do
		if lastSpot == nil or contact.spot.feet.X.Scale > lastSpot.feet.X.Scale then
			lastSpot = contact.spot
		end
	end
	local function far(): UDim2
		if lastSpot == nil then
			return FighterScene.on(hero, Vector2.new(3, WAIST.Y))
		end
		return FighterScene.on(lastSpot, WAIST) + UDim2.fromScale(OVERSHOOT, 0)
	end
	local function lane(): UDim2
		local low = FighterScene.on(hero, WAIST)
		return UDim2.fromScale(low.X.Scale, (low.Y.Scale + far().Y.Scale) / 2)
	end
	local function where(t: number): UDim2
		if t < GO_AT then
			return deck()
		elseif t < PAST_AT then
			local share = (t - GO_AT) / (PAST_AT - GO_AT)
			local from = FighterScene.lerp(deck(), lane(), math.min(1, share * 4))
			return FighterScene.lerp(from, far(), share)
		end
		local share = math.min(1, (t - PAST_AT) / (HOME_AT - PAST_AT))
		local point = FighterScene.lerp(far(), deck(), PetScene.smooth(share))
		return point - UDim2.fromScale(0, RETURN_LIFT * 4 * share * (1 - share))
	end

	-- The glider, its saw and its exhaust, all riding the same path.
	local icon = GearScene.iconOf(scene.gearId, GLIDER_HEIGHT * GearScene.HERO_HEIGHT)
	local glider = if icon then GearScene.iconLabel("Glider", icon, 7, holder) else nil
	local saw = if pieces.saw then FighterScene.image("Saw", pieces.saw, 8, holder) else nil
	local jet = if pieces.jet then FighterScene.image("Jet", pieces.jet, 6, holder) else nil
	if glider then
		FighterScene.grow(glider, 0.4, 1, 0.15, Enum.EasingStyle.Back)
	end
	if jet then
		jet.AnchorPoint = Vector2.new(1, 0.5)
		jet.ImageTransparency = 0.2
	end
	local clock = os.clock()
	local previous = where(0)
	PetScene.every(holder, HOME_AT + 0.1, function(t: number)
		local now = where(t)
		local backward = now.X.Scale < previous.X.Scale - 1e-4
		if glider then
			glider.Position = now
			glider.Rotation = if t < GO_AT then math.sin(os.clock() * 50) * 4 else 0
			glider.ImageTransparency = if t > HOME_AT then 1 else 0
		end
		if saw then
			local nose = (if backward then -1 else 1) * (if icon then icon.size.X.Scale * 0.45 else 0.03)
			saw.Position = now + UDim2.fromScale(nose, 0.01)
			saw.Rotation = (os.clock() - clock) * 1800
			saw.ImageTransparency = if t < GO_AT - 0.05 or t > PAST_AT + 0.1 then 1 else 0
		end
		if jet then
			jet.Position = now - UDim2.fromScale((if backward then -1 else 1) * 0.02, 0)
			jet.Rotation = if backward then 180 else 0
			jet.ImageTransparency = if t > HOME_AT then 1 else 0.2
		end
		previous = now
	end)

	-- A cut on each enemy as it passes.
	for index, contact in sweep do
		local spot = contact.spot
		PetScene.popOn(holder, "Cut", pieces.cut, function()
			return FighterScene.on(spot, WAIST)
		end, times[index], { from = 0.5, to = 1.1, time = 0.35, rotation = 20, zIndex = 9 })
		task.delay(times[index], contact.land)
	end
	FighterScene.after(holder, PAST_AT, function()
		scene.word(far() + UDim2.fromScale(0, -0.12))
	end)

	-- Back home: the wearer rides the slipstream.
	FighterScene.after(holder, HOME_AT, function()
		scene.attackPose(0.25)
		GearScene.landStep(scene, HASTE)
	end)
	PetScene.popOn(holder, "Sparkle", pieces.sparkle, function()
		return FighterScene.on(hero, Vector2.new(0, 0.6))
	end, HOME_AT, { from = 0.4, to = 1.2, time = 0.4, zIndex = 8 })
end

return BuzzsawFlyby
