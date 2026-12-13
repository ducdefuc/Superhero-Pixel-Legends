--!strict
-- What the pets' skill scenes share, like FighterScene for the ultimates. Each skill is a module in
-- this folder with play(scene). The battle sends a pet's skill all at once (PetSkill, then each
-- step's PetStep and what it does: Hit, Stun, Heal, Energy, PetShield, PetEffect), so BattleView
-- holds what it does back until the batch is in, hands it to the module as a Scene, and the module
-- lands each fighter's share (Contact.hit, Contact.land) when its animation reaches that fighter.
-- BattleView lands anything left after TIMEOUT, so nothing is lost if a scene misses one.
--
-- A pet's skill takes 1 to 2 seconds in four beats (Codex, docs/PET_CONCEPTS.md Part A): a tell
-- from the pet's body, the release, a contact on each one it reaches, and a quick finish. It plays
-- on the ground and effect layers while the fight goes on: no zoom, no shake, one comic word
-- (scene.word) at the strongest beat. Draw with the FighterScene helpers. Times are real seconds.
--
-- The battle doesn't stop for a pet's skill (an ultimate's does): the fighters it reaches keep
-- walking and dashing while it plays. Each contact's spot follows its fighter, so read it when you
-- place something, not ahead of time, and send flying pieces with PetScene.arc and pieces that sit
-- on a fighter with PetScene.popOn, which keep up with it.

local RunService = game:GetService("RunService")

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetView = require(script.Parent.PetView)

type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

-- One fighter a step reaches.
export type Contact = {
	-- Where it stands. BattleView keeps it up to date while the skill plays (until TIMEOUT).
	spot: Spot,
	-- How many hits the step lands on it (0 for a hero).
	hits: number,
	-- Lands its next hit (its damage number and HP), nothing once they're all in.
	hit: () -> (),
	-- Lands all it has left: the hits not in yet, then its stun, heal, energy and shield. Once.
	land: () -> (),
	-- A fallen hero the step brings back (Phoenix's revive).
	revived: boolean?,
	-- The fighter's id, to find it in another step (the gear abilities' scenes use it).
	id: number?,
}

export type Step = {
	-- Its number in the skill (PetDefinitions).
	index: number,
	-- On the heroes (heals, energy, shields, team effects), or on enemies.
	team: boolean,
	-- The fighters it reaches, in the battle's order (front to back).
	contacts: { Contact },
}

export type Scene = {
	effectLayer: Frame,
	-- Under the fighters.
	groundLayer: Frame,
	pieces: { [string]: Piece },
	-- The pet's rarity color.
	color: Color3,
	-- Where the pet is, with its body raised if it hovers.
	pet: Spot,
	-- Its front edge at muzzle height (0.6 of its height up), facing the enemies.
	front: UDim2,
	-- A point on the pet, `at` its widths across from its middle and heights up from its feet.
	onPet: (at: Vector2) -> UDim2,
	-- Shows its action pose, one of its idle poses (1 or 2), or a named pose, for `seconds`.
	act: (seconds: number) -> (),
	idlePose: (index: number, seconds: number) -> (),
	pose: (name: string, seconds: number) -> (),
	-- Makes it hop `height` hero heights, landing `duration` seconds from now.
	hop: (height: number, duration: number) -> (),
	-- Sends it across the field: its feet at canvas X `x` `duration` seconds from now (with a hop of
	-- the same duration, it leaps there). `home` is where its feet are in its place.
	moveTo: (x: number, duration: number, style: Enum.EasingStyle?) -> (),
	home: UDim2,
	-- Where its feet are now, wherever a move has it.
	feetNow: () -> UDim2,
	-- Shows the skill's comic word at `at`; only the first call does.
	word: (at: UDim2) -> (),
	-- The steps landing now: with the skill, every step without a delay; later, a delayed step on
	-- its own.
	steps: { Step },
}

-- Something drawn on a hero while the pet's shield on them holds: the piece and its height in hero
-- heights.
export type Marker = { piece: string, height: number }

export type Module = {
	play: (scene: Scene) -> (),
	-- Shows a step that lands later (it has a delay) on its own. Without it, such a step lands at once.
	step: ((scene: Scene) -> ())?,
	-- Kept at each hero's front hip while the pet's shield on them holds.
	shieldMarker: Marker?,
	-- Floats over an enemy the skill stunned until the stun ends.
	stunMarker: string?,
}

local PetScene = {}

-- Seconds after the skill starts that BattleView lands whatever its scene hasn't.
PetScene.TIMEOUT = 3

-- A hero's height on the canvas: the H Codex gives sizes in.
PetScene.HERO_HEIGHT = PetView.HERO_HEIGHT

-- The skill's first step (pets in the first batches have one), or nil if none came.
function PetScene.firstStep(scene: Scene): Step?
	return scene.steps[1]
end

-- A piece at `factor` times its size.
function PetScene.scaled(piece: Piece?, factor: number): Piece?
	if piece == nil then
		return nil
	end
	return {
		image = piece.image,
		size = UDim2.fromScale(piece.size.X.Scale * factor, piece.size.Y.Scale * factor),
	}
end

-- Calls step(t) every frame with the seconds since now, for `duration` seconds (and once at the
-- end with t = duration), while `holder` is up. For pieces that follow a path.
function PetScene.every(holder: Instance, duration: number, step: (t: number) -> ())
	local start = os.clock()
	local connection: RBXScriptConnection? = nil
	connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		if holder.Parent == nil or t >= duration then
			if connection then
				connection:Disconnect()
			end
			if holder.Parent then
				step(duration)
			end
			return
		end
		step(t)
	end)
end

-- Like FighterScene.arc, but it flies to wherever `to` says each frame, so it reaches a fighter that
-- moved while it was on its way.
function PetScene.arc(
	holder: Instance,
	name: string,
	piece: Piece?,
	from: UDim2,
	to: () -> UDim2,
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
		PetScene.every(frame, duration, function(t: number)
			frame.Position = FighterScene.lerp(from, to(), t / duration)
		end)
		local half = duration / 2
		FighterScene.tween(art, half, { Position = UDim2.fromScale(0.5, 0.5 - height / piece.size.Y.Scale) })
		FighterScene.tweenLater(
			half,
			art,
			half,
			{ Position = UDim2.fromScale(0.5, 0.5) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		FighterScene.tween(art, duration, { Rotation = spin }, Enum.EasingStyle.Linear)
		FighterScene.tween(
			art,
			duration * 0.4,
			{ ImageTransparency = 1 },
			Enum.EasingStyle.Linear,
			Enum.EasingDirection.In,
			duration * 0.6
		)
		task.delay(duration, frame.Destroy, frame)
	end)
end

-- Like FighterScene.pop, but where `at` says when it pops, and it stays there while it shows (on a
-- fighter that's moving, say).
function PetScene.popOn(
	holder: Instance,
	name: string,
	piece: Piece?,
	at: () -> UDim2,
	delay: number,
	options: FighterScene.PopOptions?
)
	if piece == nil then
		return
	end
	local settings: FighterScene.PopOptions = options or {}
	FighterScene.after(holder, delay, function()
		local label = FighterScene.image(name, piece, settings.zIndex or 2, holder)
		label.Position = at()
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
		PetScene.every(label, time, function()
			label.Position = at()
		end)
	end)
end

-- Eases a share of the way (0 to 1) in and out.
function PetScene.smooth(share: number): number
	local x = math.clamp(share, 0, 1)
	return x * x * (3 - 2 * x)
end

-- The time each contact lands, spread from `first` to `last` by how far along the line from `from`
-- each one is (nearest first). One contact lands at `first`.
function PetScene.byDistance(contacts: { Contact }, from: UDim2, first: number, last: number): { number }
	local near, far = math.huge, -math.huge
	for _, contact in contacts do
		local distance = math.abs(contact.spot.feet.X.Scale - from.X.Scale)
		near = math.min(near, distance)
		far = math.max(far, distance)
	end
	local times = {}
	for index, contact in contacts do
		local distance = math.abs(contact.spot.feet.X.Scale - from.X.Scale)
		times[index] = if far - near < 1e-6 then first else first + (last - first) * (distance - near) / (far - near)
	end
	return times
end

return PetScene
