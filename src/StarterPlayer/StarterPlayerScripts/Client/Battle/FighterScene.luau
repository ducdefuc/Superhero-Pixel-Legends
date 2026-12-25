--!strict
-- What the Fighters' and Supports' ultimates share. Each is a module with play(scene): BattleView
-- holds back the ultimate's hits until it has them all, then hands them to the module as a Scene,
-- and the module shows each hit (hit.land) when its animation gets there. The module calls
-- scene.impact once, when the ultimate lands hardest (the zoom, shake and comic word). BattleView
-- lands anything a module hasn't by SCENE_TIMEOUT, so a missed hit still shows.
--
-- The helpers below draw the hero's ultimate pieces (its sheet's ultimateEffects, at their grid
-- size) on a holder frame, so every piece of one ultimate stays in its own stack. Times are real
-- seconds: an ultimate looks the same at every battle speed.
--
-- Roblox gotcha: a second tween on a property cancels the first one at once, even when the second
-- has a delay. So a piece that changes the same property twice (fades in, then out; rises, then
-- falls) starts the second tween with tweenLater, not with a delayed tween.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BattleLayout = require(script.Parent.BattleLayout)
local HeroLeap = require(script.Parent.HeroLeap)
local SceneClock = require(script.Parent.SceneClock)

export type Piece = { image: string, size: UDim2 }
export type Pose = HeroLeap.Pose
-- A fighter on the screen: its middle (where hits land), its feet, and its size, in canvas scale.
-- A live root lets effects that last through a dash stay attached to the fighter.
export type Spot = {
	shieldBurned: boolean?,
	attackPose: Pose?,
	center: UDim2,
	feet: UDim2,
	width: number,
	height: number,
	root: Frame?,
	boss: boolean?,
	body: Frame?,
	overhead: Frame?,
}
-- One hit of the ultimate, in the order the battle dealt them. land shows it (damage number, HP,
-- stun) and does nothing the second time. `suit`: the suit it drew, for an ultimate whose hits draw
-- one (Gamble's cards: "Hearts", "Diamonds", "Clubs" or "Spades").
export type ReturnHeal = { spot: Spot, show: () -> () }
export type Hit = { restore: ReturnHeal?, spot: Spot, target: number, suit: string?, pass: number?, land: () -> () }

export type Flyer = { frame: Frame, picture: ImageLabel }

export type Scene = {
	hand: string?,
	-- The skin the hero wears, for a scene with colors of its own (its pieces are the skin's already).
	skin: string?,
	mirrorIcon: Piece?,
	mirrorColor: Color3?,
	source: number?,
	waveOver: boolean?,
	shake: ((number) -> ())?,
	effectLayer: Frame,
	-- Under the fighters: cracks and rings on the ground.
	groundLayer: Frame,
	pieces: { [string]: Piece },
	color: Color3,
	hero: Spot,
	-- The hero's front edge at chest height (projectiles start here).
	heroFront: UDim2,
	-- A point on the hero in his ultimate pose, `at` his widths across and heights up from his feet.
	onHero: (at: Vector2) -> UDim2,
	poses: { idle: Pose, attack: Pose, ultimate: Pose },
	hits: { Hit },
	-- The enemies the hits go to, each once, in the order of their first hit (Hit.target is the
	-- index here).
	targets: { Spot },
	-- Left edge of the enemy formation, including enemies the ultimate skips.
	enemyFront: number,
	-- Enemies reached by a screen effect without a direct hit.
	screenEnemies: { Spot }?,
	-- Hits before the burst or final strike of a combo.
	openingHits: number,
	-- The other living heroes.
	allies: { Spot },
	-- Every hero, the hero himself and fallen ones too, where each is now.
	team: { Spot },
	-- The hero's feet now (his place can change while the ultimate plays).
	home: () -> UDim2,
	-- Hides the hero (for an ultimate that flies a copy of him), or shows him again.
	-- Pass the moving copy to have the live overhead follow it.
	setHidden: (hidden: boolean, flyer: Flyer?) -> (),
	-- Fades the hero to `transparency` (1 is invisible) over `duration`.
	fade: (transparency: number, duration: number) -> (),
	-- Holds his ultimate pose for `seconds` from now.
	holdPose: (seconds: number) -> (),
	-- Shows what the ultimate does for the heroes: their heals and revivals (Katana Cyclone's own
	-- heal too), the team shield or boost going up. Once; calling it again does nothing.
	heal: () -> (),
	impact: (focus: UDim2) -> (),
	-- Glitches target number `index` for `duration` seconds, as if it's being erased, and brings it
	-- back whole at the end (FighterView.glitch).
	glitch: (index: number, duration: number) -> (),
	-- Throws target number `index`'s picture back along the line, `distance` of its widths (Shield
	-- Charge's knockback if left out), and slides it back to its place (FighterView.knockBack).
	knockBack: (index: number, distance: number?) -> (),
}

local FighterScene = {}

-- Lands every hit still waiting, in order.
function FighterScene.landAll(scene: Scene)
	for _, hit in scene.hits do
		hit.land()
	end
end

-- The hits that go to target number `index`.
function FighterScene.hitsOn(scene: Scene, index: number): { Hit }
	local list = {}
	for _, hit in scene.hits do
		if hit.target == index then
			table.insert(list, hit)
		end
	end
	return list
end

-- The middle of the targets' feet: where an ultimate aimed at all of them lands.
function FighterScene.middleFeet(scene: Scene): UDim2
	local x, y = 0, 0
	for _, spot in scene.targets do
		x += spot.feet.X.Scale
		y += spot.feet.Y.Scale
	end
	local count = math.max(#scene.targets, 1)
	return UDim2.fromScale(x / count, y / count)
end

-- The middle of the spots' centers (the screen's middle if there are none).
function FighterScene.middle(spots: { Spot }): UDim2
	if #spots == 0 then
		return UDim2.fromScale(0.5, 0.5)
	end
	local x, y = 0, 0
	for _, spot in spots do
		x += spot.center.X.Scale
		y += spot.center.Y.Scale
	end
	return UDim2.fromScale(x / #spots, y / #spots)
end

-- The hero and the other living heroes: who a team heal, shield or boost reaches.
function FighterScene.living(scene: Scene): { Spot }
	local list = { scene.hero }
	for _, spot in scene.allies do
		table.insert(list, spot)
	end
	return list
end

-- A point on a spot, `at` its widths across and heights up from its feet.
function FighterScene.on(spot: Spot, at: Vector2): UDim2
	return UDim2.fromScale(spot.feet.X.Scale + spot.width * at.X, spot.feet.Y.Scale - spot.height * at.Y)
end

-- A frame over the whole layer that holds one ultimate's pieces, gone after `lifetime`.
function FighterScene.holder(layer: Frame, name: string, lifetime: number): Frame
	local holder = Instance.new("Frame")
	holder.Name = name
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = 1
	holder.Parent = layer
	SceneClock.delay(lifetime, holder.Destroy, holder)
	return holder
end

-- A wash behind the fighters, extending beyond the sides of the canvas on wide screens.
function FighterScene.shade(holder: Frame, color: Color3): Frame
	local shade = Instance.new("Frame")
	shade.Name = "Shade"
	shade.BackgroundColor3 = color
	shade.BackgroundTransparency = 1
	shade.BorderSizePixel = 0
	shade.Size = UDim2.fromScale(2, 1)
	shade.Position = UDim2.fromScale(-0.5, 0)
	shade.Parent = holder
	return shade
end

function FighterScene.image(name: string, piece: Piece, zIndex: number, parent: Instance): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Image = piece.image
	label.ResampleMode = BattleLayout.resampleMode()
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Size = piece.size
	label.ZIndex = zIndex
	label.Parent = parent
	return label
end

function FighterScene.tween(
	object: Instance,
	duration: number,
	goal: { [string]: any },
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?,
	delay: number?
)
	local info = SceneClock.tweenInfo(
		duration,
		style or Enum.EasingStyle.Quad,
		direction or Enum.EasingDirection.Out,
		0,
		false,
		delay or 0
	)
	TweenService:Create(object, info, goal):Play()
end

-- A tween that starts `delay` from now (see the gotcha at the top).
function FighterScene.tweenLater(
	delay: number,
	object: Instance,
	duration: number,
	goal: { [string]: any },
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?
)
	SceneClock.delay(delay, function()
		if object.Parent then
			FighterScene.tween(object, duration, goal, style, direction)
		end
	end)
end

-- Runs fn after `delay` if `holder` is still up (the battle can reload meanwhile).
function FighterScene.after(holder: Instance, delay: number, fn: () -> ())
	SceneClock.delay(delay, function()
		if holder.Parent then
			fn()
		end
	end)
end

function FighterScene.grow(
	object: GuiObject,
	from: number,
	to: number,
	duration: number,
	style: Enum.EasingStyle?
): UIScale
	local scale = Instance.new("UIScale")
	scale.Scale = from
	scale.Parent = object
	FighterScene.tween(scale, duration, { Scale = to }, style)
	return scale
end

function FighterScene.fade(object: ImageLabel, duration: number, delay: number)
	FighterScene.tween(
		object,
		duration,
		{ ImageTransparency = 1 },
		Enum.EasingStyle.Linear,
		Enum.EasingDirection.In,
		delay
	)
end

export type PopOptions = {
	-- Scale it pops in from, and settles at (1 if left out).
	from: number?,
	to: number?,
	-- Seconds it shows in all, the last half fading (0.45 if left out).
	time: number?,
	zIndex: number?,
	rotation: number?,
	anchor: Vector2?,
}

-- The most common piece: it shows at `position` after `delay`, pops in, holds and fades away.
function FighterScene.pop(
	holder: Instance,
	name: string,
	piece: Piece?,
	position: UDim2,
	delay: number,
	options: PopOptions?
)
	if piece == nil then
		return
	end
	local settings: PopOptions = options or {}
	FighterScene.after(holder, delay, function()
		local label = FighterScene.image(name, piece, settings.zIndex or 2, holder)
		label.Position = position
		label.Rotation = settings.rotation or 0
		label.AnchorPoint = settings.anchor or Vector2.new(0.5, 0.5)
		local time = settings.time or 0.45
		FighterScene.grow(
			label,
			settings.from or 0.4,
			settings.to or 1,
			math.min(0.15, time / 2),
			Enum.EasingStyle.Back
		)
		FighterScene.fade(label, time / 2, time / 2)
	end)
end

-- A piece that rises out of the ground at `feet` (its bottom middle) after `delay`, holds and sinks
-- back: a clipping box whose bottom is the ground, with the piece sliding up into it from below.
-- `scale` sizes it (1 if left out).
function FighterScene.rise(
	holder: Instance,
	name: string,
	piece: Piece?,
	feet: UDim2,
	delay: number,
	times: { rise: number, hold: number, sink: number },
	zIndex: number?,
	scale: number?
)
	if piece == nil then
		return
	end
	FighterScene.after(holder, delay, function()
		local size = scale or 1
		local box = Instance.new("Frame")
		box.Name = name
		box.BackgroundTransparency = 1
		box.ClipsDescendants = true
		box.AnchorPoint = Vector2.new(0.5, 1)
		box.Position = feet
		box.Size = UDim2.fromScale(piece.size.X.Scale * size, piece.size.Y.Scale * size)
		box.ZIndex = zIndex or 2
		box.Parent = holder
		local art = FighterScene.image("Art", piece, 1, box)
		art.AnchorPoint = Vector2.zero
		art.Size = UDim2.fromScale(1, 1)
		art.Position = UDim2.fromScale(0, 1)
		FighterScene.tween(art, times.rise, { Position = UDim2.fromScale(0, 0) }, Enum.EasingStyle.Back)
		FighterScene.tweenLater(
			times.rise + times.hold,
			art,
			times.sink,
			{ Position = UDim2.fromScale(0, 1) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		SceneClock.delay(times.rise + times.hold + times.sink, box.Destroy, box)
	end)
end

-- Throws a piece from `from` to `to` after `delay` in an arc `height` canvas heights high (up fast,
-- slowing at the top, then down faster and faster), turning `spin` degrees on the way, and fading
-- as it comes down.
function FighterScene.arc(
	holder: Instance,
	name: string,
	piece: Piece?,
	from: UDim2,
	to: UDim2,
	height: number,
	duration: number,
	delay: number,
	spin: number
)
	if piece == nil then
		return
	end
	FighterScene.after(holder, delay, function()
		-- The frame moves across; the picture inside it goes up and down.
		local frame = Instance.new("Frame")
		frame.Name = name
		frame.BackgroundTransparency = 1
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Size = piece.size
		frame.Position = from
		frame.ZIndex = 3
		frame.Parent = holder
		local art = FighterScene.image("Art", piece, 3, frame)
		art.Position = UDim2.fromScale(0.5, 0.5)
		art.Size = UDim2.fromScale(1, 1)
		FighterScene.tween(frame, duration, { Position = to }, Enum.EasingStyle.Linear)
		local half = duration / 2
		local up = UDim2.fromScale(0.5, 0.5 - height / piece.size.Y.Scale)
		FighterScene.tween(art, half, { Position = up })
		FighterScene.tweenLater(
			half,
			art,
			half,
			{ Position = UDim2.fromScale(0.5, 0.5) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		FighterScene.tween(art, duration, { Rotation = spin }, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)
		FighterScene.tween(
			art,
			duration * 0.4,
			{ ImageTransparency = 1 },
			Enum.EasingStyle.Linear,
			Enum.EasingDirection.In,
			duration * 0.6
		)
		SceneClock.delay(duration, frame.Destroy, frame)
	end)
end

-- Degrees to turn something pointing right so it points from `from` to `to` on `layer`.
function FighterScene.angle(layer: GuiObject, from: UDim2, to: UDim2): number
	local size = layer.AbsoluteSize
	local dx = (to.X.Scale - from.X.Scale) * size.X
	local dy = (to.Y.Scale - from.Y.Scale) * size.Y
	return math.deg(math.atan2(dy, dx))
end

-- How long the line from `from` to `to` is, in widths of `layer`.
function FighterScene.length(layer: GuiObject, from: UDim2, to: UDim2): number
	local size = layer.AbsoluteSize
	if size.X == 0 then
		return math.abs(to.X.Scale - from.X.Scale)
	end
	local dx = (to.X.Scale - from.X.Scale) * size.X
	local dy = (to.Y.Scale - from.Y.Scale) * size.Y
	return math.sqrt(dx * dx + dy * dy) / size.X
end

-- The point `share` of the way from `from` to `to`.
function FighterScene.lerp(from: UDim2, to: UDim2, share: number): UDim2
	return UDim2.fromScale(
		from.X.Scale + (to.X.Scale - from.X.Scale) * share,
		from.Y.Scale + (to.Y.Scale - from.Y.Scale) * share
	)
end

-- A piece stretched along the line from `from` to `to` (a bolt, a beam): its width is the line's
-- length and its height its own times `thickness`.
function FighterScene.stretch(
	holder: GuiObject,
	name: string,
	piece: Piece,
	from: UDim2,
	to: UDim2,
	thickness: number,
	zIndex: number
): ImageLabel
	local label = FighterScene.image(name, piece, zIndex, holder)
	label.Position = FighterScene.lerp(from, to, 0.5)
	label.Size = UDim2.fromScale(FighterScene.length(holder, from, to), piece.size.Y.Scale * thickness)
	label.Rotation = FighterScene.angle(holder, from, to)
	return label
end

-- Sends a piece from `from` to `to` after `delay`, turned toward where it's going; onArrive runs as
-- it gets there and it's gone.
function FighterScene.throw(
	holder: Instance,
	name: string,
	piece: Piece?,
	from: UDim2,
	to: UDim2,
	duration: number,
	delay: number,
	onArrive: () -> (),
	spin: number?
)
	SceneClock.delay(delay, function()
		if holder.Parent == nil then
			onArrive()
			return
		end
		if piece == nil then
			SceneClock.delay(duration, onArrive)
			return
		end
		local label = FighterScene.image(name, piece, 3, holder)
		label.Position = from
		label.Rotation = if spin then 0 else FighterScene.angle(holder :: GuiObject, from, to)
		FighterScene.tween(label, duration, { Position = to }, Enum.EasingStyle.Linear)
		if spin then
			FighterScene.tween(label, duration, { Rotation = spin }, Enum.EasingStyle.Linear)
		end
		SceneClock.delay(duration, function()
			label:Destroy()
			onArrive()
		end)
	end)
end

-- Drive a moving piece and its contacts from the same progress value. If a frame
-- skips several contacts, the scene lands them in order before moving on.
function FighterScene.travel(layer: GuiObject, duration: number, update: (number) -> ())
	local start = os.clock()
	-- On the scene's clock (SceneClock): `duration` scene seconds, and update keeps the rate.
	local seconds = SceneClock.seconds(duration)
	update(0)
	local connection: RBXScriptConnection
	connection = SceneClock.connect(RunService.Heartbeat, function()
		local t = math.min(1, (os.clock() - start) / seconds)
		if not layer.Parent or t >= 1 then
			connection:Disconnect()
		end
		if layer.Parent then
			update(t)
		end
	end)
end

-- A copy of the hero that moves about on its own (the hero himself is hidden meanwhile). Its feet
-- are at the bottom middle, like every frame of the sheet.
function FighterScene.flyer(layer: Instance, pose: Pose, feet: UDim2): Flyer
	local frame = Instance.new("Frame")
	frame.Name = "Flyer"
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = Vector2.new(0.5, 1)
	frame.Size = pose.size
	frame.Position = feet
	frame.ZIndex = 4
	frame.Parent = layer
	local picture = Instance.new("ImageLabel")
	picture.Name = "Pose"
	picture.BackgroundTransparency = 1
	picture.ResampleMode = BattleLayout.resampleMode()
	picture.Size = UDim2.fromScale(1, 1)
	picture.ZIndex = 4
	picture.Parent = frame
	FighterScene.showPose({ frame = frame, picture = picture }, pose)
	return { frame = frame, picture = picture }
end

function FighterScene.showPose(flyer: Flyer, pose: Pose)
	flyer.picture.Image = pose.image
	flyer.picture.ImageRectOffset = pose.rectOffset
	flyer.picture.ImageRectSize = pose.rectSize
end

-- Moves the flyer to `feet` over `duration` in a jump `height` canvas heights high.
function FighterScene.hop(flyer: Flyer, feet: UDim2, duration: number, height: number)
	FighterScene.tween(flyer.frame, duration, { Position = feet }, Enum.EasingStyle.Linear)
	local half = duration / 2
	local rise = height / flyer.frame.Size.Y.Scale
	FighterScene.tween(flyer.picture, half, { Position = UDim2.fromScale(0, -rise) })
	FighterScene.tweenLater(
		half,
		flyer.picture,
		half,
		{ Position = UDim2.fromScale(0, 0) },
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.In
	)
end

-- Where the hero stands to strike `spot`: just in front of it, `overlap` of the way from touching
-- it to standing on it.
function FighterScene.strikeFeet(scene: Scene, spot: Spot, overlap: number): UDim2
	local gap = (scene.hero.width + spot.width) / 2 * (1 - overlap)
	return UDim2.fromScale(spot.feet.X.Scale - gap, spot.feet.Y.Scale)
end

-- A point on a pose drawn standing at `feet`, `at` hero heights from its feet: at.X across (forward
-- is plus), at.Y up. `height` is the hero's height on the canvas (Spot.height).
function FighterScene.fromFeet(feet: UDim2, height: number, at: Vector2): UDim2
	return UDim2.fromScale(feet.X.Scale + at.X * height / BattleLayout.ASPECT, feet.Y.Scale - at.Y * height)
end

return FighterScene
