--!strict
-- The Helheim Empress's Army of Hel after its cast (ArmyOfHel): an enemy that falls gets up again as a
-- green shade of itself and fights its own side. The battle says when one rises ("Shade", as it falls),
-- each time it strikes ("ShadeHit", from the shade to the enemy it hits) and when it's spent
-- ("ShadeGone").
--
-- A shade is drawn from the fallen fighter's own sheet and moves frame by frame on its own clock. It
-- hovers in its idle poses where it fell. To strike it crouches back, then a melee one dashes to its
-- enemy and lands its attack pose there, and a ranged one lunges and shoots from its place; then it
-- glides home. The hit's number waits for the blow (FallenShades.hold), so the two always land together.
-- Shades that would strike at once go one after the other.

local RunService = game:GetService("RunService")

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

local FallenShades = {}

local GREEN = Color3.fromRGB(104, 255, 156)
local CLEAR = 0.2
local CENTER = Vector2.new(0.5, 0.5)

-- Scene seconds. A shade is up RISE after the body falls, but may start on its first strike READY after.
local RISE = 0.26
local READY = 0.12
local LEAVE = 0.4
-- A strike: the crouch, the way there (a dash, or the shot's flight), the blow and the way home.
local WIND = 0.13
local REACH = 0.11
local BLOW = 0.18
local BACK = 0.28
local CONTACT = WIND + REACH
-- Two shades' strikes start at least this far apart.
local TURN = 0.11
-- A body that hasn't fallen on the screen by then, and a shade the battle never took back.
local FALL_LIMIT = 2.5
local LONGEST = 20
local IDLE_FPS = 5

-- Shares of the fighter's own size: how high it hovers and bobs, how far it leans back, and how far a
-- shot throws it forward. Degrees it tips back and into the blow.
local HOVER = 0.07
local BOB = 0.025
local LEAN = 0.2
local JAB = 0.16
local TIP_BACK = 10
local TIP_IN = 9
-- How close a melee shade gets: this share of both widths between the two.
local CLOSE = 0.34

type Strike = {
	target: FX.Spot,
	-- When it began, on the shade's clock, and whether its shot has left and its blow has landed.
	start: number?,
	shot: boolean,
	landed: boolean,
	land: (() -> ())?,
	echoes: number,
	-- Where it stood when the blow landed. It stays there while the enemy runs on.
	at: UDim2?,
}

type Shade = {
	holder: Frame,
	look: FX.Look,
	pieces: { [string]: FX.Piece },
	-- Where its feet hover, and the way it looks (1 right, -1 left).
	home: UDim2,
	dir: number,
	body: FX.Flyer,
	flame: ImageLabel?,
	size: UDim2,
	-- Its clock, in scene seconds, and how fast that runs (the battle's speed).
	now: number,
	rate: number,
	risen: number?,
	leaving: boolean,
	gone: number?,
	strikes: { Strike },
	connection: RBXScriptConnection?,
}

-- By layer and by the fallen fighter's root (which stays the key after it's taken off the screen).
local shades: { [Frame]: { [Frame]: Shade } } = setmetatable({}, { __mode = "k" }) :: any
-- When the next strike on a layer may start (os.clock).
local turns: { [Frame]: number } = setmetatable({}, { __mode = "k" }) :: any

local function turned(pose: FX.Pose): FX.Pose
	local copy = table.clone(pose)
	copy.rectOffset = pose.rectOffset + Vector2.new(pose.rectSize.X, 0)
	copy.rectSize = Vector2.new(-pose.rectSize.X, pose.rectSize.Y)
	return copy
end

local function show(shade: Shade, pose: FX.Pose)
	FX.showPose(shade.body, if shade.dir == shade.look.faces then pose else turned(pose))
end

local function idle(shade: Shade)
	local poses = shade.look.idle
	show(shade, poses[math.floor(shade.now * IDLE_FPS) % #poses + 1])
end

local function strikeLand(strike: Strike)
	strike.landed = true
	local land = strike.land
	strike.land = nil
	if land then
		land()
	end
end

-- Takes it off the screen. Whatever it still had to land lands now.
local function drop(layer: Frame, root: Frame, shade: Shade)
	local connection = shade.connection
	if connection then
		connection:Disconnect()
	end
	local list = shades[layer]
	if list and list[root] == shade then
		list[root] = nil
	end
	shade.holder:Destroy()
	for _, strike in shade.strikes do
		strikeLand(strike)
	end
	table.clear(shade.strikes)
end

-- Where the enemy's feet are now: it may be on its way to a hero, or back.
local function feetOf(spot: FX.Spot): UDim2
	local root = spot.root
	if root == nil or root.Parent == nil then
		return spot.feet
	end
	local at = root.Position
	return if spot.flipped then UDim2.fromScale(1 - at.X.Scale, at.Y.Scale) else at
end

local function chest(spot: FX.Spot): UDim2
	return feetOf(spot) - UDim2.fromScale(0, spot.height * 0.52)
end

-- Looks toward the enemy.
local function face(shade: Shade, spot: FX.Spot)
	local side = feetOf(spot).X.Scale - shade.home.X.Scale
	if side ~= 0 then
		shade.dir = math.sign(side)
	end
end

local function place(shade: Shade, at: UDim2, tilt: number)
	shade.body.frame.Position = at
	shade.body.frame.Rotation = tilt
	local flame = shade.flame
	if flame then
		local flicker = 0.62 + 0.1 * math.sin(shade.now * 17) + 0.05 * math.sin(shade.now * 41)
		flame.Position = at + UDim2.fromScale(0, shade.look.height * 0.02)
		flame.Size = UDim2.fromScale(shade.size.X.Scale * flicker, shade.size.Y.Scale * flicker)
	end
end

-- The sword goes into the body, and the shade climbs out of the fire it leaves.
local function rise(shade: Shade)
	shade.risen = shade.now
	local h, p, look = shade.holder, shade.pieces, shade.look
	local feet = shade.home + UDim2.fromScale(0, look.height * HOVER)
	FX.pop(h, "Rise", p.rise, feet - UDim2.fromScale(0, look.height * 0.45), 0, { time = 0.42, zIndex = 6 })
	FX.pop(h, "Hellfire", p.fire, feet, 0.03, { from = 0.3, to = 1.15, time = 0.5, zIndex = 5 })
	shade.body.frame.Visible = true
	if shade.flame then
		shade.flame.Visible = true
	end
end

-- A copy of it that stays behind on the dash.
local function echo(shade: Shade)
	local body = shade.body
	local copy = body.frame:Clone()
	copy.Name = "Echo"
	copy.ZIndex = 3
	copy.Parent = shade.holder
	local picture = copy:FindFirstChildWhichIsA("ImageLabel")
	if picture then
		picture.ImageTransparency = 0.5
		FX.fade(picture, 0.2, 0)
	end
	SceneClock.delay(0.22, copy.Destroy, copy)
end

-- The blow: its own attack's picture in Helheim's green, and the green fire it leaves.
local function burst(shade: Shade, at: UDim2)
	local look = shade.look
	local effect = look.effect
	if effect and look.style == "Melee" then
		local slash = FX.image("Slash", effect, 6, shade.holder)
		slash.ImageColor3 = GREEN
		slash.Position = at
		-- (The art points right.)
		local straight = if shade.dir > 0 then 0 else 180
		slash.Rotation = straight - 24 * shade.dir
		FX.grow(slash, 0.55, 1.1, 0.1, Enum.EasingStyle.Back)
		FX.tween(slash, 0.14, { Rotation = straight + 10 * shade.dir }, Enum.EasingStyle.Quart)
		FX.fade(slash, 0.14, 0.13)
		SceneClock.delay(0.3, slash.Destroy, slash)
	end
	FX.pop(shade.holder, "Hit", shade.pieces.fire, at, 0, { from = 0.35, to = 0.85, time = 0.32, zIndex = 5 })
end

-- What a ranged one attacks with: its own shot in green, or its bolt down onto the enemy. Without a
-- picture of its own it throws one of her blades.
local function shoot(shade: Shade, strike: Strike)
	local look = shade.look
	local h = shade.holder
	local effect = look.effect
	if look.style == "Bolt" and effect then
		local bolt = FX.image("Bolt", effect, 6, h)
		bolt.AnchorPoint = Vector2.new(0.5, 1)
		bolt.ImageColor3 = GREEN
		bolt.ImageTransparency = 1
		bolt.Position = feetOf(strike.target)
		FX.tweenLater(REACH * 0.6, bolt, REACH * 0.4, { ImageTransparency = 0 })
		FX.tweenLater(REACH + 0.12, bolt, 0.16, { ImageTransparency = 1 })
		SceneClock.delay(REACH + 0.3, bolt.Destroy, bolt)
		return
	end
	local piece = effect or shade.pieces.shot
	if piece == nil then
		return
	end
	local from = shade.home + UDim2.fromScale(look.width * 0.45 * shade.dir, -look.height * 0.6)
	local to = chest(strike.target)
	local shot = FX.image("Shot", piece, 6, h)
	if effect then
		shot.ImageColor3 = GREEN
	end
	shot.Position = from
	shot.Rotation = FX.angle(h, from, to)
	FX.tween(shot, REACH, { Position = to }, Enum.EasingStyle.Linear)
	SceneClock.delay(REACH, shot.Destroy, shot)
	FX.pop(h, "Flash", shade.pieces.fire, from, 0, { from = 0.2, to = 0.4, time = 0.18, zIndex = 5 })
end

-- One frame of a strike, `t` after it began. Returns whether it's over.
local function strikeAt(shade: Shade, strike: Strike, t: number): boolean
	local look = shade.look
	local home = shade.home
	local melee = look.style == "Melee"
	if t < CONTACT then
		-- The enemy may run past it meanwhile, to a hero or back.
		face(shade, strike.target)
	end
	local back = home - UDim2.fromScale(look.width * LEAN * shade.dir, -look.height * 0.02)
	-- Where the blow lands: by the enemy, or a step out of its own place.
	local out = strike.at or home + UDim2.fromScale(look.width * JAB * shade.dir, 0)
	if melee and strike.at == nil then
		local feet = feetOf(strike.target)
		local gap = (look.width + strike.target.width) * CLOSE
		out = UDim2.fromScale(feet.X.Scale - gap * shade.dir, feet.Y.Scale - look.height * HOVER * 0.5)
	end
	if t < WIND then
		local share = 1 - (1 - t / WIND) ^ 2
		show(shade, look.idle[#look.idle])
		place(shade, home:Lerp(back, share), -TIP_BACK * share * shade.dir)
		return false
	end
	if not strike.shot then
		strike.shot = true
		if not melee then
			shoot(shade, strike)
		end
	end
	if t < CONTACT then
		local share = (t - WIND) / REACH
		show(shade, look.attack)
		-- A melee one speeds up into its enemy; a ranged one is thrown forward by its shot at once.
		local eased = if melee then share ^ 1.6 else 1 - (1 - share) ^ 3
		place(shade, back:Lerp(out, eased), (-TIP_BACK + (TIP_BACK + TIP_IN) * eased) * shade.dir)
		if melee and share * 3 >= strike.echoes then
			strike.echoes += 1
			echo(shade)
		end
		return false
	end
	if not strike.landed then
		strike.at = out
		show(shade, look.attack)
		place(shade, out, TIP_IN * shade.dir)
		burst(shade, chest(strike.target))
		strikeLand(strike)
	end
	local after = t - CONTACT
	if after < BLOW then
		-- The blow pushes on a little, then lets go.
		local push = math.sin(after / BLOW * math.pi) * 0.07
		show(shade, look.attack)
		place(shade, out + UDim2.fromScale(look.width * push * shade.dir, 0), TIP_IN * (1 - after / BLOW) * shade.dir)
		return false
	end
	local share = math.min((after - BLOW) / BACK, 1)
	idle(shade)
	place(shade, out:Lerp(home, share * share * (3 - 2 * share)), 0)
	return share >= 1
end

local function step(layer: Frame, root: Frame, shade: Shade, dt: number)
	shade.now += dt * shade.rate
	local now = shade.now
	if shade.holder.Parent == nil or now > LONGEST then
		drop(layer, root, shade)
		return
	end
	local risen = shade.risen
	if risen == nil then
		if shade.look.standing() and now < FALL_LIMIT then
			return
		end
		rise(shade)
		risen = now
	end
	local up = math.min((now - (risen :: number)) / RISE, 1)
	local clear = 1 + (CLEAR - 1) * up

	local strike = shade.strikes[1]
	if strike and strike.start == nil and now >= (risen :: number) + READY then
		local clock = os.clock()
		if clock >= (turns[layer] or 0) then
			turns[layer] = clock + TURN / shade.rate
			strike.start = now
		end
	end
	local start = if strike then strike.start else nil
	if strike and start then
		if strikeAt(shade, strike, now - start) then
			table.remove(shade.strikes, 1)
		end
	else
		idle(shade)
		local bob = math.sin(now * 5.2) * BOB - (1 - up) ^ 2 * 0.3
		local lift = 0
		if shade.leaving and #shade.strikes == 0 then
			-- Spent: it drifts up and is gone.
			local gone = shade.gone or now
			shade.gone = gone
			local share = math.min((now - gone) / LEAVE, 1)
			lift = 0.18 * share * share
			clear += (1 - clear) * share
			if share >= 1 then
				drop(layer, root, shade)
				return
			end
		end
		place(shade, shade.home - UDim2.fromScale(0, shade.look.height * (bob + lift)), 0)
	end
	shade.body.picture.ImageTransparency = clear
	if shade.flame then
		shade.flame.ImageTransparency = 1 - (1 - clear) * 0.7
	end
end

local function raise(layer: Frame, context: FX.Later)
	local spot = context.spots[1]
	local look = if context.look then context.look() else nil
	local root = if spot then spot.root else nil
	if spot == nil or look == nil or root == nil then
		return
	end
	local list = shades[layer] or {}
	shades[layer] = list
	local old = list[root]
	if old then
		drop(layer, root, old)
	end
	-- It turns on its own side: toward the nearest of them.
	local dir, nearest = -look.faces, math.huge
	for _, other in context.line() do
		local side = other.feet.X.Scale - spot.feet.X.Scale
		if other.root ~= root and side ~= 0 and math.abs(side) < nearest then
			dir, nearest = math.sign(side), math.abs(side)
		end
	end
	local holder = FX.holder(layer, "Shade", LONGEST + 1)
	local home = spot.feet - UDim2.fromScale(0, look.height * HOVER)
	local body = FX.flyer(holder, look.idle[1], home)
	body.frame.Visible = false
	body.picture.ImageColor3 = GREEN
	body.picture.ImageTransparency = 1
	local fire = context.pieces.fire
	local flame: ImageLabel? = nil
	if fire then
		local art = FX.image("Flame", fire, 3, holder)
		art.AnchorPoint = CENTER
		art.ImageTransparency = 1
		art.Visible = false
		flame = art
	end
	local shade: Shade = {
		holder = holder,
		look = look,
		pieces = context.pieces,
		home = home,
		dir = dir,
		body = body,
		flame = flame,
		size = if fire then fire.size else UDim2.new(),
		now = 0,
		rate = SceneClock.rate(),
		risen = nil,
		leaving = false,
		gone = nil,
		strikes = {},
		connection = nil,
	}
	list[root] = shade
	shade.connection = RunService.Heartbeat:Connect(function(dt)
		SceneClock.run(shade.rate, function()
			step(layer, root, shade, dt)
		end)
	end)
end

function FallenShades.update(layer: Frame, _ground: Frame, context: FX.Later)
	if context.stage == "Shade" then
		raise(layer, context)
		return
	end
	local spot = context.spots[1]
	local from = if context.stage == "ShadeHit" then context.origin else spot
	local list = shades[layer]
	local shade = if list and from and from.root then list[from.root] else nil
	if shade then
		-- The player may have changed the speed.
		shade.rate = SceneClock.rate()
	end
	if context.stage == "ShadeGone" then
		if shade then
			shade.leaving = true
		end
	elseif spot and shade then
		table.insert(shade.strikes, { target = spot, shot = false, landed = false, echoes = 0, at = nil })
	elseif spot then
		-- One this screen has no picture of: one of her blades, from where it fell.
		local h = FX.holder(layer, "ShadeBlade", 0.4)
		local start = if from then from.center else context.hero.center
		FX.throw(h, "Strike", context.pieces.shot, start, spot.center, 0.15, 0, function() end)
	end
end

-- For the hit that comes right after a ShadeHit: takes what shows it, and runs that as the shade's blow
-- lands. Nil for a shade that isn't on the screen (the hit shows after UltimateCatalog.LANDS).
function FallenShades.hold(layer: Frame, root: Frame): ((land: () -> ()) -> ())?
	local list = shades[layer]
	local shade = if list then list[root] else nil
	local strike = if shade then shade.strikes[#shade.strikes] else nil
	if strike == nil or strike.landed then
		return nil
	end
	return function(land: () -> ())
		if strike.landed then
			land()
		else
			strike.land = land
		end
	end
end

-- The wave is over: they land what they had begun, and go.
function FallenShades.release(layer: Frame)
	for _, shade in shades[layer] or {} do
		shade.leaving = true
	end
end

-- The screen closes.
function FallenShades.clear(layer: Frame)
	for root, shade in table.clone(shades[layer] or {}) do
		drop(layer, root, shade)
	end
end

return FallenShades
