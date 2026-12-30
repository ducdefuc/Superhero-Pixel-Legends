--!strict
-- Dunphy the Duck on the screen (docs/BOSS_FIGHTS.md): the six shells over his head and the reload, his rockets
-- that go up and come down later, how he ducks an ultimate, and in his last part the crosshair and Quackmageddon.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossFights = require(ReplicatedStorage.Features.Bosses.BossFights)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local BossKit = require(script.Parent.BossKit)
local FightKit = require(script.Parent.FightKit)
local FX = require(script.Parent.Parent.FighterScene)
local View = require(script.Parent.Parent.FighterView)
local Sound = require(script.Parent.Parent.Parent.Audio.SoundPlayer)

type Show = FightKit.Show
type Fighter = FightKit.Fighter

local KIT = BossFights.KITS.DunphyBoss
local xy = UDim2.fromScale
local linear = Enum.EasingStyle.Linear

local YELLOW, WHITE, RED = Color3.fromRGB(255, 214, 70), Color3.new(1, 1, 1), Color3.fromRGB(255, 74, 60)
local FIRE = { Color3.fromRGB(255, 196, 60), Color3.fromRGB(255, 120, 30), WHITE }
local SPENT = Color3.fromRGB(40, 40, 52)
-- Seconds a rocket takes: straight down out of the sky, and from him to the hero in the crosshair.
local FALL, FLIGHT = 0.26, 0.3
-- The launchers on his shoulders, in his widths across and heights up.
local PODS = { Vector2.new(-0.27, 0.93), Vector2.new(0.27, 0.93) }
local SHELL, SHELL_GAP = 0.44, 0.0145
-- How flat he gets, and how long he stays down (an ultimate's hits come one after the other).
local DUCKED, DOWN = { wide = 1.2, tall = 0.46 }, 1.3

-- Mad Robot's crosshair: the duck's sheet has none.
local RETICLE = SpriteSheets.enemies.RaidMadRobot.ultimateEffects.reticle

local Dunphy = {}
Dunphy.lands = { Drop = FALL, Wave = FALL, Rocket = FLIGHT }

local function reticle(scale: number): FX.Piece?
	return View.imageArt(RETICLE, scale)
end

-- ---- The six shells ----

local function showShells(show: Show, count: number)
	show.keep.filling = nil
	for n, shell in show.keep.shells do
		shell.ImageColor3 = if n <= count then WHITE else SPENT
		shell.ImageTransparency = if n <= count then 0 else 0.35
	end
end

local function reload(show: Show)
	-- They go back in one by one; the battle says when he's done.
	local turn = {}
	show.keep.filling = turn
	for n, shell in show.keep.shells do
		FX.after(shell, KIT.RELOAD * n / (KIT.SHOTS + 0.6), function()
			if show.keep.filling ~= turn then
				return
			end
			shell.ImageColor3 = WHITE
			shell.ImageTransparency = 0
			FightKit.kick(shell, 1.8, 0.16)
			Sound.play("atk_shield_clang", { volume = 0.3, pitch = 1.5 + n * 0.08 })
		end)
	end
end

function Dunphy.begin(show: Show)
	local row = FightKit.rider(show.front, "Shells", 6, show.boss)
	local shells = {}
	for n = 1, KIT.SHOTS do
		local shell = FX.image("Shell", FightKit.scaled(show.pieces.casing, SHELL), 6, row)
		shell.Rotation = -90
		shell.Position = FightKit.inside(show.boss, Vector2.new(0, 1.22)) + xy((n - (KIT.SHOTS + 1) / 2) * SHELL_GAP, 0)
		shells[n] = shell
	end
	show.keep.row = row
	show.keep.shells = shells
	showShells(show, show.staged.count)
	if show.part == 3 then
		Dunphy.last(show)
	end
end

-- His last part: the shells are gone, and the armor smokes.
function Dunphy.last(show: Show)
	show.keep.row.Visible = false
	local smoke = show.pieces.smoke
	FightKit.every(show.front, 0.42, function()
		if show.over or not smoke then
			return
		end
		local h = FightKit.over(show, "Smoke", 1)
		local puff = FX.image("Puff", FightKit.scaled(smoke, 0.2), 2, h)
		puff.Position = FightKit.on(show.boss, PODS[math.random(#PODS)])
		puff.ImageTransparency = 0.3
		FX.grow(puff, 0.5, 1.2, 0.8)
		FX.tween(puff, 0.85, { Position = puff.Position - xy(-0.012, 0.09), ImageTransparency = 1 }, linear)
	end)
	local held = show.host.fighters[show.staged.held[1]]
	if held then
		Dunphy.mark(held)
	end
end

-- ---- His gun ----

-- One shot leaves: the flash at the barrel, and the empty shell.
function Dunphy.shot(show: Show)
	local at = View.front(show.boss)
	local h = FightKit.over(show, "Shot", 0.6)
	local flash = FightKit.left("Flash", show.pieces.flash, 0.3, 4, h)
	flash.Position = at - xy(0.012, 0)
	FX.fade(flash, 0.06, 0.05)
	FX.arc(
		h,
		"Casing",
		FightKit.scaled(show.pieces.casing, 0.36),
		at + xy(0.03, 0),
		at + xy(0.075, 0.12),
		0.07,
		0.42,
		0,
		420
	)
end

-- ---- Rockets ----

-- The salvo leaves his shoulders and goes up out of sight.
local function launch(show: Show, volleys: number)
	local h = FightKit.over(show, "Launch", 1.4)
	for volley = 1, volleys do
		for n, pod in PODS do
			for k = 1, 2 do
				local delay = 0.16 * (volley - 1) + 0.07 * (n - 1) + 0.12 * (k - 1)
				FX.after(h, delay, function()
					local from = FightKit.on(show.boss, pod)
					FX.pop(h, "Smoke", FightKit.scaled(show.pieces.smoke, 0.24), from, 0, { time = 0.5, to = 1.3 })
					local rocket = FX.image("Rocket", FightKit.scaled(show.pieces.rocket, 0.34), 5, h)
					rocket.Position = from
					rocket.Rotation = -90
					FX.tween(
						rocket,
						0.36,
						{ Position = xy(from.X.Scale - 0.02 * k, -0.25) },
						Enum.EasingStyle.Quad,
						Enum.EasingDirection.In
					)
					Sound.play("atk_throw_heavy", { volume = 0.6, pitch = 1.1 + k * 0.1 })
				end)
			end
		end
	end
end

-- Where they're going to land: a crosshair on the ground under every hero, until they do.
local function warn(show: Show)
	local old = show.keep.warning
	if old then
		old:Destroy()
	end
	local floor = FightKit.floor(show, "Warning", 6)
	show.keep.warning = floor
	for _, hero in show.host.fighters do
		local art = reticle(1)
		if hero.info.side == "Hero" and hero.alive and hero.root.Visible and art then
			local tall = hero.height * 0.42
			local mark = FX.image("Target", art, 3, floor)
			mark.Size = xy(tall * 2.3 / (16 / 9), tall)
			mark.Position = View.feet(hero)
			mark.ImageTransparency = 0.15
			FX.grow(mark, 2, 1, 0.3, Enum.EasingStyle.Back)
			FX.sway(mark, 0.16, { ImageTransparency = 0.6 })
			local follow = hero.root:GetPropertyChangedSignal("Position"):Connect(function()
				mark.Position = View.feet(hero)
			end)
			mark.Destroying:Once(function()
				follow:Disconnect()
			end)
		end
	end
end

local function middle(group: { Fighter }): UDim2
	local spots = {}
	for _, hero in group do
		table.insert(spots, FightKit.spot(hero))
	end
	return FX.middle(spots)
end

-- One rocket on every hero. `lean`: how far to the right of it the rocket comes from.
local function rain(show: Show, group: { Fighter }, lean: number, size: number)
	local h = FightKit.over(show, "Rain", FALL + 1)
	local floor = FightKit.floor(show, "RainFloor", FALL + 1)
	for _, hero in group do
		local center = View.center(hero)
		local from = xy(center.X.Scale + lean, -0.2)
		local rocket = FX.image("Rocket", FightKit.scaled(show.pieces.rocket, 0.4), 6, h)
		rocket.Rotation = FX.angle(h, from, center)
		FX.travel(h, FALL, function(t)
			if rocket.Parent then
				rocket.Position = FX.lerp(from, View.center(hero), t)
			end
		end)
		FX.after(h, FALL, function()
			rocket:Destroy()
			local at, feet = View.center(hero), View.feet(hero)
			FX.pop(h, "Impact", FightKit.scaled(show.pieces.impact, size), at, 0, {
				from = 0.35,
				to = 1.15,
				time = 0.4,
				zIndex = 6,
			})
			FX.pop(floor, "Smoke", FightKit.scaled(show.pieces.smoke, size * 0.7), feet, 0.06, { time = 0.8, to = 1.2 })
			BossKit.burst(h, at, 0.17, FIRE, 12)
			BossKit.embers(h, at, Vector2.new(0.06, 0.06), 6, FIRE, 0.05)
		end)
	end
end

-- Flying South, or Quackmageddon in his last part. The hits come with their own cues.
function Dunphy.cast(show: Show)
	View.ultimatePose(show.boss, 1.1)
	Sound.playUltimateCast(show.boss.info.defId)
	launch(show, if show.part == 3 then 3 else 1)
	warn(show)
end

-- ---- The crosshair ----

function Dunphy.mark(hero: Fighter)
	local art = reticle(1)
	if not art then
		return
	end
	local spot = FightKit.spot(hero)
	local mark = FX.pin(spot, "Crosshair", art, hero.height * 0.95 / art.size.Y.Scale, Vector2.new(0, 0.5), 8)
	if not mark then
		return
	end
	FX.grow(mark, 2.6, 1, 0.3, Enum.EasingStyle.Back)
	FX.tween(mark, KIT.MARK_DELAY, { Rotation = 180 }, linear)
	FightKit.every(mark, 0.4, function()
		Sound.play("ult_bomb_beep", { volume = 0.7 })
		mark.ImageColor3 = WHITE
		FX.tween(mark, 0.3, { ImageColor3 = RED })
	end)
end

local function rocket(show: Show, group: { Fighter })
	local hero = group[1]
	local h = FightKit.over(show, "Rocket", FLIGHT + 1)
	local from = FightKit.on(show.boss, PODS[1])
	local art = FightKit.left("Rocket", show.pieces.rocket, 0.44, 6, h)
	FX.travel(h, FLIGHT, function(t)
		if art.Parent then
			local goal = View.center(hero)
			local at = FX.lerp(from, goal, t) - xy(0, 0.16 * math.sin(math.pi * t))
			local ahead = FX.lerp(from, goal, t + 0.03) - xy(0, 0.16 * math.sin(math.pi * math.min(1, t + 0.03)))
			art.Position = at
			art.Rotation = FX.angle(h, at, ahead) - 180
		end
	end)
	FX.after(h, FLIGHT, function()
		art:Destroy()
		FX.unpin(FightKit.spot(hero), "Crosshair")
		local at = View.center(hero)
		FX.pop(h, "Boom", FightKit.scaled(show.pieces.impact, 0.95), at, 0, {
			from = 0.3,
			to = 1.2,
			time = 0.42,
			zIndex = 6,
		})
		BossKit.burst(h, at, 0.24, FIRE, 18)
		for index = 2, #group do
			FX.pop(h, "Splash", FightKit.scaled(show.pieces.fan, 0.55), View.center(group[index]), 0.05, {
				time = 0.34,
				zIndex = 5,
			})
		end
		show.host.shake(0.8)
		Sound.play("ult_explosion_big", { volume = 0.75, pitch = 1.1 })
	end)
end

-- ---- What the battle says ----

local function duck(show: Show)
	local turn = {}
	show.keep.duck = turn
	local spot = FightKit.spot(show.boss)
	FX.reshape(spot, 0.08, DUCKED)
	FightKit.shout(show, "DUCK!", YELLOW)
	Sound.play("ult_elastic_boing", { pitch = 1.25 })
	FX.after(show.front, DOWN, function()
		if show.keep.duck == turn and show.boss.alive then
			FX.reshape(spot, 0.2, {}, Enum.EasingStyle.Back)
		end
	end)
end

function Dunphy.cue(show: Show, what: string, group: { Fighter }, name: string?)
	if what == "Part" then
		FightKit.roar(show, show.pieces.fan, FIRE)
		Sound.play("ult_metal_charge", { force = true })
		local warning = show.keep.warning
		if warning then
			-- The rockets on their way are off.
			warning:Destroy()
		end
	elseif what == "Reload" then
		FightKit.shout(show, "RELOADING!", YELLOW, 1.2)
		Sound.play("ult_arm_lock", { volume = 0.7 })
	elseif what == "Drop" or what == "Wave" then
		local warning = show.keep.warning
		local last = what == "Drop" or name == tostring(#KIT.WAVES)
		if warning and last then
			show.keep.warning = nil
			FX.after(warning, FALL, function()
				warning:Destroy()
			end)
		end
		rain(
			show,
			group,
			if what == "Drop" then 0.03 elseif name == "2" then -0.12 else 0.14,
			if last then 0.8 else 0.6
		)
		FX.after(show.front, FALL, function()
			if last then
				local at = middle(group)
				if what == "Wave" then
					local h = FightKit.over(show, "Boom", 0.9)
					FX.pop(h, "Boom", FightKit.scaled(show.pieces.boom, 0.9), at, 0, {
						from = 0.25,
						to = 1.1,
						time = 0.6,
						zIndex = 7,
					})
				end
				show.host.impact(at, if what == "Wave" then "QUACK!" else "KABOOM!")
			else
				show.host.shake(1)
				Sound.play("ult_explosion_big", { volume = 0.8 })
			end
		end)
	elseif what == "Ducked" then
		duck(show)
	elseif what == "DuckReady" then
		FX.reshape(FightKit.spot(show.boss), 0.1, { wide = 1.05, tall = 0.9 })
		FX.after(show.front, 0.12, function()
			if show.keep.duck == nil or show.staged.up then
				FX.reshape(FightKit.spot(show.boss), 0.16, {}, Enum.EasingStyle.Back)
			end
		end)
	elseif what == "Mark" and group[1] then
		Dunphy.mark(group[1])
	elseif what == "Unmark" and group[1] then
		FX.unpin(FightKit.spot(group[1]), "Crosshair", 0.15)
	elseif what == "Rocket" and group[1] then
		rocket(show, group)
	end
end

function Dunphy.state(show: Show, before: FightKit.Staged, partBefore: number)
	if show.part ~= partBefore then
		show.keep.duck = nil
		showShells(show, show.staged.count)
		if show.part == 3 then
			Dunphy.last(show)
		end
	elseif show.staged.count ~= before.count then
		showShells(show, show.staged.count)
		if show.staged.count == 0 then
			reload(show)
		end
	end
end

function Dunphy.label(show: Show): string
	if show.part == 3 then
		return "OUT OF BULLETS"
	elseif show.staged.count == 0 then
		return "RELOADING"
	elseif show.staged.up then
		return "READY TO DUCK"
	end
	return if show.staged.count == 1 then "1 SHOT" else `{show.staged.count} SHOTS`
end

function Dunphy.clear(show: Show)
	for _, hero in show.host.fighters do
		if hero.info.side == "Hero" and hero.root.Parent then
			FX.unpin(FightKit.spot(hero), "Crosshair")
		end
	end
	local warning = show.keep.warning
	if warning then
		warning:Destroy()
	end
end

return Dunphy
