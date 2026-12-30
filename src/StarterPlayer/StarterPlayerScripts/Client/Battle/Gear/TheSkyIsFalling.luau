--!strict
-- Quackmageddon: The Sky Is Falling (GEAR_PLAN.md, "The Mythic abilities"; Dunphy the Duck's gear, built by
-- Claude 2026-12-30). It gets dark, the launcher empties itself into the sky, and a crosshair opens on every
-- enemy. A curtain of rockets comes down across the whole screen, from the front to the back (the hit and the
-- Burn as it reaches each enemy), and the last one, the size of a car, lands on the strongest. Pieces: the
-- launcher's own picture; Dunphy's rocket, flash, boom, impact and smoke; Mad Robot's crosshair.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

local HIT, BURN, BIG = 1, 2, 3
-- Six rockets leave from FIRE, a GAP apart. The curtain falls from RAIN over SWEEP, each rocket for FALL, and
-- the big one lands at BIG_AT.
local SHOTS = 6
local FIRE, GAP, CLIMB = 0.18, 0.07, 0.3
local RAIN, SWEEP, FALL = 0.85, 0.5, 0.22
local BIG_FALL = 0.34
local BIG_AT = 1.85
-- The ones that hit nobody, across the screen between and behind the enemies.
local STRAYS = 12
local LAUNCHER = 1.25
local LEAN = 0.09

local TheSkyIsFalling = {
	borrow = {
		rocket = { enemy = "DunphyBoss", piece = "rocket", scale = 0.8 },
		big = { enemy = "DunphyBoss", piece = "rocket", scale = 3.4 },
		flash = { enemy = "DunphyBoss", piece = "flash", scale = 0.7 },
		boom = { enemy = "DunphyBoss", piece = "boom", scale = 1 },
		impact = { enemy = "DunphyBoss", piece = "impact", scale = 0.9 },
		smoke = { enemy = "DunphyBoss", piece = "smoke", scale = 0.6 },
		reticle = { enemy = "RaidMadRobot", piece = "reticle", scale = 0.5 },
	},
	word = "QUACKMAGEDDON!",
	color = Color3.fromRGB(255, 196, 40),
}

function TheSkyIsFalling.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "TheSkyIsFalling", 2.9)
	local ground = FighterScene.holder(scene.groundLayer, "TheSkyIsFallingGround", 2.9)
	local contacts = GearScene.contacts(scene, HIT)
	local strongest = GearScene.contacts(scene, BIG)[1]

	-- One rocket down on wherever `goal` says, and what it does there.
	local function drop(piece: FighterScene.Piece?, goal: () -> UDim2, lean: number, time: number, done: () -> ())
		local from = UDim2.fromScale(goal().X.Scale - lean, -0.3)
		if piece then
			local rocket = FighterScene.image("Down", piece, 8, holder)
			PetScene.every(rocket, time, function(t: number)
				rocket.Position = FighterScene.lerp(from, goal(), t / time)
				rocket.Rotation = FighterScene.angle(holder, from, goal())
			end)
			FighterScene.after(holder, time, function()
				rocket:Destroy()
			end)
		end
		FighterScene.after(holder, time, done)
	end

	-- The launcher, over the wearer's shoulder, kicking back with every shot.
	scene.attackPose(0.6)
	GearScene.wash(ground, Color3.fromRGB(44, 14, 10), 0.35, 0, BIG_AT + 0.45)
	local kick = 0
	local launcher = GearScene.prop(holder, scene, LAUNCHER, 8)
	local function muzzle(): UDim2
		return GearScene.around(scene.hero, 0.5, 1)
	end
	if launcher then
		FighterScene.grow(launcher, 0.4, 1, 0.14, Enum.EasingStyle.Back)
		PetScene.every(launcher, FIRE + GAP * SHOTS + 0.3, function()
			kick *= 0.82
			launcher.Position = GearScene.around(scene.hero, 0.1 - 0.1 * kick, 0.62 - 0.12 * kick)
			launcher.Rotation = -34 - 12 * kick
		end)
		FighterScene.tweenLater(FIRE + GAP * SHOTS + 0.1, launcher, 0.2, { ImageTransparency = 1 })
		FighterScene.after(holder, FIRE + GAP * SHOTS + 0.3, function()
			launcher:Destroy()
		end)
	end
	for shot = 1, SHOTS do
		FighterScene.after(holder, FIRE + GAP * (shot - 1), function()
			kick = 1
			local from = muzzle()
			FighterScene.pop(holder, "Flash", pieces.flash, from, 0, { time = 0.14, rotation = -60, zIndex = 9 })
			local piece = pieces.rocket
			if piece == nil then
				return
			end
			local rocket = FighterScene.image("Up", piece, 7, holder)
			local to = UDim2.fromScale(from.X.Scale + 0.05 + 0.035 * shot, -0.25)
			rocket.Position = from
			rocket.Rotation = FighterScene.angle(holder, from, to)
			FighterScene.tween(rocket, CLIMB, { Position = to }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FighterScene.after(holder, CLIMB, function()
				rocket:Destroy()
			end)
		end)
	end

	-- The crosshairs.
	for index, contact in contacts do
		local spot = contact.spot
		GearScene.hold(holder, "Crosshair", pieces.reticle, function()
			return FighterScene.on(spot, Vector2.new(0, 0.5))
		end, 0.4 + 0.04 * index, RAIN - 0.1, { from = 2.4, to = 1, spin = 90, zIndex = 7 })
	end

	-- The curtain goes from the wearer's side of the line to the far end.
	local left, right = scene.hero.feet.X.Scale + 0.16, 1.02
	local function when(x: number): number
		return RAIN + SWEEP * math.clamp((x - left) / math.max(right - left, 0.01), 0, 1)
	end
	local floor = GearScene.footOf(scene, contacts).Y.Scale
	for stray = 1, STRAYS do
		local x = left + (right - left) * (stray - 0.5) / STRAYS
		-- (Some fall in front of the line and some behind it.)
		local y = floor + ({ -0.045, 0.05, 0.015 })[stray % 3 + 1]
		FighterScene.after(holder, when(x) + 0.05 * (stray % 2), function()
			drop(
				PetScene.scaled(pieces.rocket, 0.75),
				function()
					return UDim2.fromScale(x, y)
				end,
				LEAN,
				FALL,
				function()
					FighterScene.pop(holder, "Stray", PetScene.scaled(pieces.impact, 0.6), UDim2.fromScale(x, y), 0, {
						from = 0.3,
						to = 1,
						time = 0.3,
						rotation = 50 * stray,
						zIndex = 5,
					})
					FighterScene.pop(ground, "Smoke", PetScene.scaled(pieces.smoke, 0.7), UDim2.fromScale(x, y), 0.04, {
						from = 0.5,
						to = 1.4,
						time = 0.8,
					})
				end
			)
		end)
	end
	for index, contact in contacts do
		local spot = contact.spot
		local function chest(): UDim2
			return FighterScene.on(spot, Vector2.new(0, 0.5))
		end
		FighterScene.after(holder, when(spot.feet.X.Scale), function()
			drop(pieces.rocket, chest, LEAN, FALL, function()
				GearScene.landWith(scene, contact, { BURN })
				PetScene.popOn(holder, "Impact", pieces.impact, chest, 0, {
					from = 0.3,
					to = 1.1,
					time = 0.36,
					rotation = 40 * index,
					zIndex = 9,
				})
			end)
		end)
	end

	-- And the last one.
	if strongest then
		local spot = strongest.spot
		local function goal(): UDim2
			return FighterScene.on(spot, Vector2.new(0, 0.35))
		end
		GearScene.hold(holder, "Last", PetScene.scaled(pieces.reticle, 1.9), function()
			return FighterScene.on(spot, Vector2.new(0, 0.5))
		end, BIG_AT - BIG_FALL - 0.3, BIG_FALL + 0.3, { from = 2, to = 1, spin = -120, zIndex = 7 })
		FighterScene.after(holder, BIG_AT - BIG_FALL, function()
			drop(pieces.big, goal, 0.16, BIG_FALL, function()
				strongest.land()
				scene.word(goal() - UDim2.fromScale(0, 0.4))
				FighterScene.pop(holder, "Boom", pieces.boom, spot.feet + UDim2.fromScale(0, 0.05), 0, {
					from = 0.25,
					to = 1.05,
					time = 0.75,
					zIndex = 10,
					anchor = Vector2.new(0.5, 1),
				})
				FighterScene.pop(ground, "Smoke", pieces.smoke, spot.feet, 0.15, { from = 0.6, to = 2.2, time = 0.8 })
			end)
		end)
	end
end

return TheSkyIsFalling
