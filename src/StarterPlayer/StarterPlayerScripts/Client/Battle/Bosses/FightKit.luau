--!strict
-- What the five boss fights' scenes share (BossFightScenes; docs/BOSS_FIGHTS.md). Each boss's module draws his
-- side of the fight: what stays on the screen (from his RaidState, so a rejoin builds it again), the moments the
-- battle names in a cue (StagedBosses lists them all) and his ultimate.
-- The bosses stand on the right and hit to the left; the pieces on their sheets point right.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local BossKit = require(script.Parent.BossKit)
local FX = require(script.Parent.Parent.FighterScene)
local View = require(script.Parent.Parent.FighterView)
local ASPECT = require(script.Parent.Parent.BattleLayout).ASPECT

export type Fighter = View.FighterView
export type Staged = BattleTypes.StagedState

-- What only the battle screen can do.
export type Host = {
	fighters: { [number]: Fighter },
	-- The zoom, shake, flash and comic word of something big landing.
	impact: (focus: UDim2, word: string) -> (),
	shake: (strength: number?) -> (),
	-- The name on the boss's HP bar.
	relabel: (text: string) -> (),
}

export type Show = {
	boss: Fighter,
	pieces: { [string]: FX.Piece },
	host: Host,
	-- The battle's layers, for what passes: under the fighters, and over them.
	ground: Frame,
	effect: Frame,
	-- What stays while the fight lasts, on each of them.
	back: Frame,
	front: Frame,
	part: number,
	staged: Staged,
	over: boolean,
	-- What an ultimate did to him that shows once its hit lands (BossFightScenes.wait).
	waits: { () -> () },
	-- The last state the battle told, while something waits.
	told: BattleTypes.RaidState?,
	-- The boss's own.
	keep: { [string]: any },
}

export type Module = {
	-- The fight comes on the screen, at its start or in the middle.
	begin: (show: Show) -> (),
	-- The battle said something new about him; `before` is what the screen showed.
	state: (show: Show, before: Staged, partBefore: number) -> (),
	cue: (show: Show, what: string, group: { Fighter }, name: string?) -> (),
	-- What the boss bar says after his name.
	label: (show: Show) -> string,
	-- The heroes a cue's hits go to, and how long the hits take to get there (scene seconds).
	lands: { [string]: number },
	-- An ultimate whose hits come later, each with a cue of its own (Dunphy's rockets).
	cast: ((show: Show) -> ())?,
	-- One whose hits come with it (OriginScenes): the scene lands them.
	play: ((scene: FX.Scene, cast: BossKit.Cast) -> ())?,
	-- The fight is over, or he fell: whoever he holds is free, and nothing stays.
	clear: ((show: Show) -> ())?,
}

local FightKit = {}
local xy = UDim2.fromScale
local linear = Enum.EasingStyle.Linear

FightKit.MIDDLE = xy(0.5, 0.5)

function FightKit.spot(view: Fighter): FX.Spot
	local held = view.held ~= nil
	return {
		center = View.center(view),
		feet = View.feet(view),
		root = view.root,
		boss = view.boss,
		body = if held then nil else view.body,
		overhead = if held then nil else view.overhead,
		width = view.root.Size.X.Scale,
		height = view.height,
	}
end

function FightKit.pieces(view: Fighter): { [string]: FX.Piece }
	return View.ultimatePieces(view)
end

function FightKit.scaled(piece: FX.Piece, scale: number): FX.Piece
	return { image = piece.image, size = xy(piece.size.X.Scale * scale, piece.size.Y.Scale * scale) }
end

-- A point on a fighter, `at` its widths across and heights up from its feet.
function FightKit.on(view: Fighter, at: Vector2): UDim2
	return View.feet(view) + xy(view.root.Size.X.Scale * at.X, -view.height * at.Y)
end

-- What passes: a holder over the fighters, or on the ground under them.
function FightKit.over(show: Show, name: string, seconds: number): Frame
	return FX.holder(show.effect, "BossFight" .. name, seconds)
end
function FightKit.floor(show: Show, name: string, seconds: number): Frame
	return FX.holder(show.ground, "BossFight" .. name, seconds)
end

-- A piece turned round to face left, `scale` times its size.
function FightKit.left(name: string, piece: FX.Piece, scale: number, zIndex: number, parent: Instance): ImageLabel
	local label = FX.image(name, piece, zIndex, parent)
	FX.swap(label, piece)
	label.Size = xy(piece.size.X.Scale * scale, piece.size.Y.Scale * scale)
	return label
end

-- Sends a piece that faces left from `from` to `to`, its front ahead; onArrive runs as it gets there.
function FightKit.throwLeft(
	holder: Frame,
	name: string,
	piece: FX.Piece?,
	scale: number,
	from: UDim2,
	to: UDim2,
	seconds: number,
	onArrive: () -> ()
)
	if piece == nil then
		FX.after(holder, seconds, onArrive)
		return
	end
	local label = FightKit.left(name, piece, scale, 5, holder)
	label.Position = from
	label.Rotation = FX.angle(holder, from, to) - 180
	FX.tween(label, seconds, { Position = to }, linear)
	FX.after(holder, seconds, function()
		label:Destroy()
		onArrive()
	end)
end

-- Runs fn every `seconds` for as long as `object` is there.
function FightKit.every(object: Instance, seconds: number, fn: () -> ())
	local function again()
		FX.after(object, seconds, function()
			fn()
			again()
		end)
	end
	again()
end

-- A frame over the whole layer that stays, and one that goes wherever the fighter goes (its middle is the
-- fighter's middle, and what's in it keeps its size on the canvas).
function FightKit.group(parent: Instance, name: string, zIndex: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = FightKit.MIDDLE
	frame.Size = xy(1, 1)
	frame.ZIndex = zIndex
	frame.Parent = parent
	return frame
end
function FightKit.rider(parent: Instance, name: string, zIndex: number, view: Fighter): Frame
	local frame = FightKit.group(parent, name, zIndex)
	local function follow()
		frame.Position = View.center(view)
	end
	follow()
	local moved = view.root:GetPropertyChangedSignal("Position"):Connect(follow)
	frame.Destroying:Once(function()
		moved:Disconnect()
	end)
	return frame
end

-- A place in a rider: `at` as FightKit.on's.
function FightKit.inside(view: Fighter, at: Vector2): UDim2
	return FightKit.MIDDLE + xy(view.root.Size.X.Scale * at.X, view.height * (0.5 - at.Y))
end

-- Pops something that stays from `from` times its size back to it: a count that changed, a shell that's back.
function FightKit.kick(object: GuiObject, from: number, seconds: number)
	local size = object:FindFirstChildOfClass("UIScale")
	if size == nil then
		FX.grow(object, from, 1, seconds, Enum.EasingStyle.Back)
		return
	end
	size.Scale = from
	FX.tween(size, seconds, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- Holds a fighter `shift` away from its place, its bars with it, until it's let go. Its hits and numbers go there.
function FightKit.hold(view: Fighter, shift: UDim2, seconds: number, style: Enum.EasingStyle?)
	local held = view.held
	local home = if held then held.barHome else view.overhead.Position
	view.held = { shift = shift, barHome = home, z = view.root.ZIndex }
	local offset = xy(shift.X.Scale / view.root.Size.X.Scale, shift.Y.Scale / view.height)
	FX.tween(view.body, seconds, { Position = offset }, style)
	FX.tween(view.overhead, seconds, { Position = home + offset }, style)
end
function FightKit.letGo(view: Fighter, seconds: number, style: Enum.EasingStyle?, direction: Enum.EasingDirection?)
	local held = view.held
	if held then
		view.held = nil
		FX.tween(view.body, seconds, { Position = xy(0, 0) }, style, direction)
		FX.tween(view.overhead, seconds, { Position = held.barHome }, style, direction)
	end
end

-- Words that stay, in the comic letters, `tall` canvas heights tall.
function FightKit.words(parent: Instance, name: string, at: UDim2, tall: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = at
	label.Size = xy(0.3, tall)
	label.Font = Enum.Font.Arcade
	label.Text = ""
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeColor3 = Color3.new(0, 0, 0)
	label.TextStrokeTransparency = 0
	label.ZIndex = 12
	label.Parent = parent
	return label
end

-- A word over the boss's head.
function FightKit.shout(show: Show, text: string, color: Color3, seconds: number?)
	local time = seconds or 0.9
	FX.say(
		FightKit.over(show, "Shout", time + 0.1),
		text,
		FightKit.on(show.boss, Vector2.new(0, 1.36)),
		0.05,
		color,
		0,
		time
	)
end

-- The start of one of his next parts: a wave of his color rolls off him.
function FightKit.roar(show: Show, piece: FX.Piece?, colors: { Color3 })
	local at = View.center(show.boss)
	local h = FightKit.over(show, "Roar", 1)
	View.ultimatePose(show.boss, 1)
	if piece then
		FX.pop(h, "Burst", piece, at, 0, { from = 0.3, to = 1.7, time = 0.5, zIndex = 3 })
	end
	BossKit.burst(h, at, 0.4, colors, 24)
	BossKit.embers(h, at, Vector2.new(0.24, 0.16), 18, colors, 0.1)
	show.host.shake(1.4)
end

-- What stayed goes, a moment after the end. (`stands`: the boss won.)
function FightKit.leave(show: Show, stands: boolean)
	show.back.Name, show.front.Name = "BossFightOver", "BossFightOver"
	for _, child in show.front:GetChildren() do
		if child:IsA("Frame") and child.Name ~= "Shade" then
			child:Destroy()
		end
	end
	-- Hydra keeps the heads it grew if it won: the next battle clears the layer.
	local heads = if stands then show.back:FindFirstChild("Heads") else nil
	for _, child in show.back:GetChildren() do
		if child:IsA("Frame") and child.Name ~= "Shade" and child ~= heads then
			child:Destroy()
		end
	end
	FX.after(show.back, 1, function()
		show.front:Destroy()
		if heads == nil then
			show.back:Destroy()
		end
	end)
end

export type Sweep = {
	-- When it leaves his mouth, how long it takes over the team, and how tall it is at first and in the end.
	delay: number,
	seconds: number,
	small: number,
	tall: number,
	zIndex: number,
	-- How far ahead of a hero's middle its front counts as there, in canvas widths.
	reach: number,
}

-- A wave of breath that rolls from `from` to the left over the whole team. `onReach` runs for each hero (by its
-- number in scene.targets) as the front gets there.
function FightKit.sweep(
	scene: FX.Scene,
	layer: Frame,
	piece: FX.Piece?,
	from: UDim2,
	sweep: Sweep,
	onReach: ((index: number, at: UDim2) -> ())?
)
	if piece == nil then
		return
	end
	local y, _, back = BossKit.line(scene)
	local goal = back - 0.18
	local ratio = piece.size.X.Scale / piece.size.Y.Scale
	local reached: { [number]: boolean } = {}
	FX.after(layer, sweep.delay, function()
		local label = FightKit.left("Breath", piece, 1, sweep.zIndex, layer)
		FX.travel(layer, sweep.seconds, function(t)
			if not label.Parent then
				return
			end
			local head = from.X.Scale + (goal - from.X.Scale) * t
			local tall = sweep.small + (sweep.tall - sweep.small) * math.min(1, t * 1.7)
			local wide = tall * ratio
			label.Size = xy(wide, tall)
			label.Position = xy(head + wide / 2, from.Y.Scale + (y - from.Y.Scale) * math.min(1, t * 1.5))
			label.ImageTransparency = math.clamp((t - 0.82) / 0.18, 0, 1)
			if onReach then
				for index, spot in scene.targets do
					local center = BossKit.center(spot)
					if not reached[index] and (t >= 1 or head <= center.X.Scale + sweep.reach) then
						reached[index] = true
						onReach(index, center)
					end
				end
			end
			if t >= 1 then
				label:Destroy()
			end
		end)
	end)
end

-- Lands every hit on target number `index`.
function FightKit.land(scene: FX.Scene, index: number)
	for _, hit in FX.hitsOn(scene, index) do
		hit.land()
	end
end

-- How far apart two pieces of the canvas are across, for `heights` canvas heights.
function FightKit.across(heights: number): number
	return heights / ASPECT
end

return FightKit
