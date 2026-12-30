--!strict
-- Eternal Pharaoh's They Were Never Tombs: the golden gate rises behind the team, and three pyramids fly out of
-- it. They hang over the heroes and fire, one after the other ("ShipShot"), and leave again ("ShipsLeave").

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SceneKeeper = require(script.Parent.SceneKeeper)
local TweenService = game:GetService("TweenService")

local TheyWereNeverTombs = { noHits = true, onScreen = true }

local OPEN, OUT, EACH = 0.24, 0.42, 0.1
-- UltimateCatalog's LANDS has it too.
local SHOT = 0.13
local SHIP = 0.68
-- They're gone by then even if the battle never says so.
local LONGEST = 9
local FEET = Vector2.new(0.5, 1)

type Ship = { frame: Frame, art: ImageLabel, at: UDim2 }
type Fleet = { holder: Frame, ships: { Ship }, plain: string, fire: string? }

local fleets: SceneKeeper.Keeper<Fleet> = SceneKeeper.new()

function TheyWereNeverTombs.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	TheyWereNeverTombs.clear(layer, source)
	local h = FX.holder(layer, "NeverTombs", 2.6)
	local g = FX.holder(scene.groundLayer, "NeverTombsGate", 2.6)
	scene.holdPose(1.2)
	local team = FX.living(scene)
	local left, right, floor = FX.span(team, scene.hero)
	local tint = FX.shade(g, Color3.fromRGB(4, 28, 30))
	FX.tween(tint, 0.25, { BackgroundTransparency = 0.45 })
	FX.tweenLater(1.2, tint, 0.4, { BackgroundTransparency = 1 })
	local staff = scene.onHero(Vector2.new(0.36, 0.9))
	FX.pop(h, "Staff", p.glow, staff, 0, { from = 0.2, to = 0.8, time = 0.4, zIndex = 7 })

	-- The gate, behind all of them.
	local gate = UDim2.fromScale(math.max((left + right) / 2, 0.2), floor - 0.03)
	FX.rise(g, "Gate", p.gate, gate, 0.04, { rise = OPEN - 0.04, hold = OUT - OPEN, sink = 0.01 }, 3, 1)
	FX.pop(g, "Light", p.eruption, gate, OUT - 0.08, { from = 0.4, to = 1.1, time = 0.5, zIndex = 2, anchor = FEET })
	-- (The first of them is already in the door.)
	FX.rise(g, "Launch", p.launch, gate, OUT, { rise = 0.01, hold = 0.55, sink = 0.25 }, 4, 1)
	FX.after(h, OUT, function()
		scene.heal()
		scene.impact(gate - UDim2.fromScale(0, 0.16))
	end)

	local ship = p.ship or p.plain
	-- (With the wave over there's nobody to fire at, and nothing would send them away.)
	if ship == nil or scene.waveOver then
		return
	end
	local fly = FX.holder(layer, "PyramidShips", LONGEST)
	local fleet: Fleet = {
		holder = fly,
		ships = {},
		plain = ship.image,
		fire = if p.fire then p.fire.image else nil,
	}
	fleets.keep(layer, source, fleet)
	local wide = math.max(right - left, 0.2)
	for i = 1, 3 do
		local at = UDim2.fromScale(
			left + wide * (i - 0.5) / 3 + (if i == 2 then 0.01 else 0),
			floor - scene.hero.height * (if i == 2 then 2.35 else 1.95)
		)
		local frame = Instance.new("Frame")
		frame.Name = `Ship{i}`
		frame.BackgroundTransparency = 1
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Size = UDim2.fromScale(ship.size.X.Scale * SHIP, ship.size.Y.Scale * SHIP)
		frame.Position = gate - UDim2.fromScale(0, 0.1)
		frame.ZIndex = 6
		frame.Visible = false
		frame.Parent = fly
		local art = FX.image("Art", ship, 6, frame)
		art.Position = UDim2.fromScale(0.5, 0.5)
		art.Size = UDim2.fromScale(1, 1)
		fleet.ships[i] = { frame = frame, art = art, at = at }
		FX.after(fly, OUT + EACH * (i - 1), function()
			frame.Visible = true
			FX.grow(frame, 0.35, 1, 0.3)
			FX.tween(frame, 0.32, { Position = at }, Enum.EasingStyle.Back)
			local bob = SceneClock.tweenInfo(0.6 + 0.1 * i, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
			TweenService:Create(art, bob, { Position = UDim2.fromScale(0.5, 0.62) }):Play()
		end)
		FX.pop(h, "Trail", p.twinkle, at, OUT + EACH * (i - 1) + 0.24, { from = 0.4, to = 1.2, time = 0.4, zIndex = 5 })
	end
end

local function shoot(layer: Frame, context: FX.Later)
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "ShipShot", 1.1)
	local fleet = fleets.get(layer, context.source)
	local ship = if fleet then fleet.ships[context.count or 1] else nil
	local from = if ship then ship.at else FX.on(context.hero, Vector2.new(0, 2))
	if ship and fleet and ship.frame.Parent then
		if fleet.fire then
			ship.art.Image = fleet.fire
			FX.after(ship.frame, 0.22, function()
				ship.art.Image = fleet.plain
			end)
		end
		-- It kicks back.
		FX.tween(ship.frame, 0.05, { Position = ship.at - UDim2.fromScale(0.012, 0.012) })
		FX.tweenLater(0.06, ship.frame, 0.16, { Position = ship.at })
	end
	local muzzle = from + UDim2.fromScale(0.004, 0.035)
	local bolt = p.bolt
	if bolt then
		-- (The bolt is drawn pointing down.)
		local art = FX.image("Bolt", bolt, 7, h)
		art.Rotation = FX.angle(h, muzzle, spot.center) - 90
		art.Position = FX.lerp(muzzle, spot.center, 0.12)
		art.Size = UDim2.fromScale(bolt.size.X.Scale * 0.72, bolt.size.Y.Scale * 0.72)
		FX.tween(art, SHOT, { Position = FX.lerp(muzzle, spot.center, 0.92) }, Enum.EasingStyle.Linear)
		FX.after(h, SHOT, function()
			art:Destroy()
		end)
	end
	FX.pop(h, "Hit", p.glow, spot.center, SHOT, { from = 0.25, to = 0.75, time = 0.32, zIndex = 8 })
	FX.pop(h, "Bits", p.bits, spot.center, SHOT + 0.03, { from = 0.5, to = 1.4, time = 0.36, zIndex = 8 })
	-- And a little light for whoever needs it.
	local healed = context.origin
	if healed then
		FX.throw(h, "Light", p.twinkle, from, healed.center, 0.2, 0.04, function()
			FX.pop(h, "Mended", p.twinkle, healed.center, 0, { from = 0.4, to = 1, time = 0.4, zIndex = 7 })
		end, 40)
	end
end

function TheyWereNeverTombs.update(layer: Frame, _ground: Frame, context: FX.Later)
	if context.stage == "ShipShot" then
		shoot(layer, context)
	else
		TheyWereNeverTombs.release(layer, context.source)
	end
end

-- They leave the way they fly: up.
function TheyWereNeverTombs.release(layer: Frame, source: number?)
	for _, fleet in fleets.take(layer, source) do
		for i, ship in fleet.ships do
			FX.tweenLater(
				0.3 + 0.07 * i,
				ship.frame,
				0.4,
				{ Position = ship.at + UDim2.fromScale(-0.12, -0.75) },
				Enum.EasingStyle.Back,
				Enum.EasingDirection.In
			)
		end
		FX.after(fleet.holder, 1, function()
			fleet.holder:Destroy()
		end)
	end
end

function TheyWereNeverTombs.clear(layer: Frame, source: number?)
	for _, fleet in fleets.take(layer, source) do
		fleet.holder:Destroy()
	end
end

return TheyWereNeverTombs
