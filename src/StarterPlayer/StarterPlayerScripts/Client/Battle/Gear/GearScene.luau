--!strict
-- What the gear abilities' scenes share, like PetScene for the pets' skills. Each Mythic piece's
-- ability is a module in this folder (listed in AbilityScenes) with play(scene). The battle sends an
-- ability all at once: GearAbility, then before each of its effects an AbilityStep with the effect's
-- number in the ability (GearDefinitions), that effect's Hit, Status, Heal and Energy events, and
-- AbilityEnd. BattleView holds what it does back until the batch is in, hands it to the module as a
-- Scene, and the module lands each fighter's share (Contact.hit, Contact.land) when its animation
-- reaches that fighter. BattleView lands anything left after TIMEOUT, so nothing is lost if a scene
-- misses one.
--
-- An ability plays in 1 to 2 seconds while the fight goes on (GEAR_PLAN.md, "Abilities in battle"),
-- over a wearer that can be any hero. So it's drawn with the piece itself (its gear picture,
-- GearScene.iconOf) and effect pieces borrowed from heroes', pets' and enemies' sheets (the module's
-- `borrow`, GEAR_PLAN.md build step 4), never the wearer's own body, which only shows its attack pose
-- (and, where that's what the ability is, changes size, color or goes see-through for a moment:
-- scene.shrink, scene.tint, scene.fade). One comic word (scene.word) at the strongest beat, no zoom or
-- shake. Times are real seconds.
--
-- As with the pets, the fighters it reaches keep walking and dashing while it plays: each spot (the
-- wearer's too) follows its fighter, so read it when you place something, and use PetScene.arc and
-- PetScene.popOn, which keep up with a fighter that moves.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)
local BattleLayout = require(script.Parent.Parent.BattleLayout)
local FighterScene = require(script.Parent.Parent.FighterScene)
local FighterView = require(script.Parent.Parent.FighterView)
local PetScene = require(script.Parent.Parent.Pets.PetScene)

type Piece = FighterScene.Piece
type Spot = FighterScene.Spot

-- One fighter an effect reaches (PetScene's, with the fighter's id, to find the same fighter in
-- another step: the Bleed on the enemy a throw hit).
export type Contact = PetScene.Contact
export type Step = PetScene.Step

-- A piece borrowed from a sheet: a hero's ultimate piece (`hero`, its id in SpriteSheets.heroes), a
-- pet's skill piece (`pet`) or an enemy's (`enemy`: an ultimate piece, or its attack's "effect" or
-- "hitEffect"), by its name there, at `scale` times its size (1 if left out).
export type Borrow = { hero: string?, pet: string?, enemy: string?, piece: string, scale: number? }

-- The gear piece's picture: a square of its act's atlas, its size on the canvas.
export type Icon = { image: string, size: UDim2, offset: Vector2, rect: Vector2 }

export type Scene = {
	effectLayer: Frame,
	-- Under the fighters.
	groundLayer: Frame,
	-- The borrowed pieces, by the module's names for them (a piece whose sheet lost it is missing).
	pieces: { [string]: Piece },
	-- The module's color (its word's).
	color: Color3,
	-- The piece that fired it (GearScene.iconOf shows it).
	gearId: string,
	-- The wearer, where it is now (it follows the hero while the scene plays). Heroes face right.
	hero: Spot,
	-- Shows the wearer's attack pose for `seconds`.
	attackPose: (seconds: number) -> (),
	-- Shows the ability's comic word at `at`; only the first call does.
	word: (at: UDim2) -> (),
	-- Draws the wearer at `scale` times its size (from its feet) for `seconds`, then it's its own size
	-- again: smaller, or a giant.
	shrink: (scale: number, seconds: number) -> (),
	-- The wearer goes see-through (`clear`: 1 can't be seen) for `seconds` of the battle, then it's back.
	fade: (clear: number, seconds: number) -> (),
	-- The wearer's picture takes `color` for `seconds` (a later color takes over).
	tint: (color: Color3, seconds: number) -> (),
	-- Whether the wearer has this status effect now, for a piece that stays while it lasts.
	has: (effect: StatusEffects.Effect) -> boolean,
	-- The battle's map picture, to copy, or nil if it has none.
	map: () -> ImageLabel?,
	-- The ability's effects that acted, in order, each with its number in the ability: one that
	-- reached nobody has no contacts.
	steps: { Step },
}

export type Module = {
	-- The pieces it borrows, by the names its scene uses.
	borrow: { [string]: Borrow },
	-- Its comic word, and the color it's drawn in.
	word: string,
	color: Color3,
	play: (scene: Scene) -> (),
}

local GearScene = {}

-- Seconds after the ability fires that BattleView lands whatever its scene hasn't.
GearScene.TIMEOUT = 3

-- Seconds the wearer takes to shrink, and to grow back (Scene.shrink).
GearScene.SHRINK_TIME = 0.14

-- Seconds the wearer takes to go see-through, and to come back (Scene.fade).
GearScene.FADE_TIME = 0.35

-- A hero's height on the canvas (displayScale 1): sizes in hero heights are times this.
GearScene.HERO_HEIGHT = PetScene.HERO_HEIGHT

-- The picture a borrow means, or nil if its sheet doesn't have it.
function GearScene.borrowed(borrow: Borrow): SpriteSheets.Image?
	if borrow.hero then
		local art = SpriteSheets.heroes[borrow.hero]
		return if art then art.ultimateEffects[borrow.piece] else nil
	elseif borrow.pet then
		local art = SpriteSheets.pets[borrow.pet]
		return if art then art.skillEffects[borrow.piece] else nil
	elseif borrow.enemy then
		local art = SpriteSheets.enemies[borrow.enemy]
		if art == nil then
			return nil
		elseif borrow.piece == "effect" then
			return art.effect
		elseif borrow.piece == "hitEffect" then
			return art.hitEffect
		end
		return art.ultimateEffects[borrow.piece]
	end
	return nil
end

-- A module's borrowed pieces, at their sizes on the canvas.
function GearScene.pieces(module: Module): { [string]: Piece }
	local pieces = {}
	for name, borrow in module.borrow do
		local image = GearScene.borrowed(borrow)
		local piece = if image then FighterView.imageArt(image, borrow.scale or 1) else nil
		if piece then
			pieces[name] = piece
		end
	end
	return pieces
end

-- The gear piece's picture, `height` canvas heights tall, or nil if it has none.
function GearScene.iconOf(gearId: string, height: number): Icon?
	local icon = SpriteSheets.gear[gearId]
	if icon == nil or icon.image == "" then
		return nil
	end
	local art = FighterView.imageArt({ image = icon.image, size = icon.size }, 1)
	if art == nil then
		return nil
	end
	local factor = height / art.size.Y.Scale
	return {
		image = icon.image,
		size = UDim2.fromScale(art.size.X.Scale * factor, height),
		offset = icon.offset,
		rect = icon.size,
	}
end

-- A label showing the gear piece's picture, anchored at its middle.
function GearScene.iconLabel(name: string, icon: Icon, zIndex: number, parent: Instance): ImageLabel
	local label = FighterScene.image(name, { image = icon.image, size = icon.size }, zIndex, parent)
	label.ImageRectOffset = icon.offset
	label.ImageRectSize = icon.rect
	-- The picture is shrunk from its sheet's size, so it's smoothed (as in the menus).
	label.ResampleMode = Enum.ResamplerMode.Default
	return label
end

-- Shows the gear piece's picture (`height` hero heights tall) where `at` says, following it, from
-- `delay` for `time` seconds: it pops in from `from` times its size to full, holds, and fades over
-- the last third. `rotation` turns it. Returns nothing; the label goes with `holder`.
function GearScene.popIcon(
	holder: Instance,
	scene: Scene,
	at: () -> UDim2,
	height: number,
	delay: number,
	time: number,
	options: { from: number?, rotation: number?, zIndex: number? }?
)
	local icon = GearScene.iconOf(scene.gearId, height * GearScene.HERO_HEIGHT)
	if icon == nil then
		return
	end
	local settings = options or {}
	FighterScene.after(holder, delay, function()
		local label = GearScene.iconLabel("Piece", icon, settings.zIndex or 6, holder)
		label.Position = at()
		label.Rotation = settings.rotation or 0
		FighterScene.grow(label, settings.from or 0.5, 1, math.min(0.15, time / 3), Enum.EasingStyle.Back)
		FighterScene.tweenLater(time * 2 / 3, label, time / 3, { ImageTransparency = 1 })
		PetScene.every(label, time, function()
			label.Position = at()
		end)
		task.delay(time, label.Destroy, label)
	end)
end

-- A point on or around a fighter: `x` hero heights ahead of its middle and `y` up from it. The same
-- distance on the screen whatever its width and height.
function GearScene.around(spot: Spot, x: number, y: number): UDim2
	return spot.center + UDim2.fromScale(x * GearScene.HERO_HEIGHT * 9 / 16, -y * GearScene.HERO_HEIGHT)
end

-- Like PetScene.popOn, for a piece that stays: it pops in after `delay` from `from` times its size to `to`,
-- holds where `at` says, and fades over its last `fade` seconds (0.2 if left out). `spin`: the degrees it
-- turns while it shows. `color` tints it.
function GearScene.hold(
	holder: Instance,
	name: string,
	piece: Piece?,
	at: () -> UDim2,
	delay: number,
	time: number,
	options: {
		from: number?,
		to: number?,
		fade: number?,
		rotation: number?,
		spin: number?,
		zIndex: number?,
		anchor: Vector2?,
		color: Color3?,
	}?
)
	if piece == nil then
		return
	end
	local settings = options or {}
	local fade = settings.fade or 0.2
	local turned, spin = settings.rotation or 0, settings.spin or 0
	FighterScene.after(holder, delay, function()
		local label = FighterScene.image(name, piece, settings.zIndex or 6, holder)
		label.AnchorPoint = settings.anchor or Vector2.new(0.5, 0.5)
		label.ImageColor3 = settings.color or Color3.new(1, 1, 1)
		FighterScene.grow(
			label,
			settings.from or 0.4,
			settings.to or 1,
			math.min(0.16, time / 3),
			Enum.EasingStyle.Back
		)
		FighterScene.fade(label, fade, time - fade)
		label.Position = at()
		label.Rotation = turned
		PetScene.every(label, time, function(t: number)
			label.Position = at()
			label.Rotation = turned + spin * t / time
		end)
		task.delay(time, label.Destroy, label)
	end)
end

-- Throws the gear piece's picture (`height` hero heights tall) from where `from` says to where `to`
-- says, from `delay` over `duration`: turning `spin` degrees, in an arc `lift` canvas heights high,
-- easing in, and fading as it arrives. onArrive runs as it gets there.
function GearScene.throwIcon(
	holder: Instance,
	scene: Scene,
	height: number,
	from: () -> UDim2,
	to: () -> UDim2,
	delay: number,
	duration: number,
	spin: number,
	lift: number,
	onArrive: (() -> ())?
)
	local icon = GearScene.iconOf(scene.gearId, height * GearScene.HERO_HEIGHT)
	FighterScene.after(holder, delay, function()
		if icon then
			local start = from()
			local label = GearScene.iconLabel("Thrown", icon, 7, holder)
			label.Position = start
			PetScene.every(label, duration, function(t: number)
				local share = t / duration
				local point = FighterScene.lerp(start, to(), share * share)
				label.Position = point - UDim2.fromScale(0, lift * 4 * share * (1 - share))
				label.Rotation = spin * share
			end)
			FighterScene.tweenLater(duration * 0.75, label, duration * 0.25, { ImageTransparency = 1 })
			task.delay(duration, label.Destroy, label)
		end
		if onArrive then
			FighterScene.after(holder, duration, onArrive)
		end
	end)
end

-- Sends a piece from where `from` says to where `to` says, from `delay` over `duration`, turned to
-- face the way it goes (pieces point right), fading over its last third.
function GearScene.fly(
	holder: Instance,
	name: string,
	piece: Piece?,
	from: () -> UDim2,
	to: () -> UDim2,
	delay: number,
	duration: number,
	zIndex: number?
)
	if piece == nil then
		return
	end
	FighterScene.after(holder, delay, function()
		local start = from()
		local label = FighterScene.image(name, piece, zIndex or 6, holder)
		label.Position = start
		label.Rotation = if to().X.Scale < start.X.Scale then 180 else 0
		PetScene.every(label, duration, function(t: number)
			label.Position = FighterScene.lerp(start, to(), PetScene.smooth(t / duration))
		end)
		FighterScene.tweenLater(duration * 2 / 3, label, duration / 3, { ImageTransparency = 1 })
		task.delay(duration, label.Destroy, label)
	end)
end

-- The middle of the spots' centers, read now (the wearer's front if there are none).
function GearScene.middleOf(scene: Scene, contacts: { Contact }): UDim2
	if #contacts == 0 then
		return FighterScene.on(scene.hero, Vector2.new(1.5, 0.5))
	end
	local x, y = 0, 0
	for _, contact in contacts do
		x += contact.spot.center.X.Scale
		y += contact.spot.center.Y.Scale
	end
	return UDim2.fromScale(x / #contacts, y / #contacts)
end

-- The ground in the middle of the contacts' line, read now (ahead of the wearer if there are none).
function GearScene.footOf(scene: Scene, contacts: { Contact }): UDim2
	local y = 0
	for _, contact in contacts do
		y += contact.spot.feet.Y.Scale
	end
	return UDim2.fromScale(
		GearScene.middleOf(scene, contacts).X.Scale,
		if #contacts > 0 then y / #contacts else scene.hero.feet.Y.Scale
	)
end

-- A wash of `color` behind the fighters from `at`, for `time` seconds: `clear` see-through at its
-- strongest (0 to 1), and fading over its last third.
function GearScene.wash(ground: Frame, color: Color3, clear: number, at: number, time: number)
	FighterScene.after(ground, at, function()
		local shade = FighterScene.shade(ground, color)
		FighterScene.tween(shade, math.min(0.15, time / 4), { BackgroundTransparency = clear })
		FighterScene.tweenLater(time * 2 / 3, shade, time / 3, { BackgroundTransparency = 1 })
		FighterScene.after(ground, time, function()
			shade:Destroy()
		end)
	end)
end

-- The gear piece's picture, `height` hero heights tall, for a scene that moves it itself (nil if it has
-- none). A weapon's picture points up and to the right: turned 135 degrees it points down.
function GearScene.prop(holder: Instance, scene: Scene, height: number, zIndex: number): ImageLabel?
	local icon = GearScene.iconOf(scene.gearId, height * GearScene.HERO_HEIGHT)
	return if icon then GearScene.iconLabel("Prop", icon, zIndex, holder) else nil
end

-- A piece that turns over a fighter's head from `delay` for `time` seconds, `spin` degrees in all, and
-- fades over its last third (being confused, a mark).
function GearScene.turnOver(
	holder: Instance,
	piece: Piece?,
	at: () -> UDim2,
	scale: number,
	delay: number,
	time: number,
	spin: number
)
	if piece == nil then
		return
	end
	FighterScene.after(holder, delay, function()
		local label = FighterScene.image("Turning", piece, 8, holder)
		FighterScene.grow(label, scale * 0.4, scale, 0.15, Enum.EasingStyle.Back)
		FighterScene.fade(label, time / 3, time * 2 / 3)
		PetScene.every(label, time, function(t: number)
			label.Position = at()
			label.Rotation = spin * t / time
		end)
		FighterScene.after(holder, time, function()
			label:Destroy()
		end)
	end)
end

-- Where something that sweeps the enemy line ends: `overshoot` canvas widths past the furthest of the
-- contacts, `up` its heights up from its feet, read now (well ahead of the wearer if there are none).
function GearScene.pastLine(scene: Scene, contacts: { Contact }, up: number, overshoot: number): UDim2
	local last: Spot? = nil
	for _, contact in contacts do
		if last == nil or contact.spot.feet.X.Scale > last.feet.X.Scale then
			last = contact.spot
		end
	end
	if last == nil then
		return FighterScene.on(scene.hero, Vector2.new(4, up))
	end
	return FighterScene.on(last, Vector2.new(0, up)) + UDim2.fromScale(overshoot, 0)
end

-- When something crossing from `from` to `to` at a steady speed, from `start` over `duration`,
-- passes each contact.
function GearScene.passTimes(contacts: { Contact }, from: UDim2, to: UDim2, start: number, duration: number): { number }
	local across = to.X.Scale - from.X.Scale
	local times = {}
	for index, contact in contacts do
		local share = if math.abs(across) < 1e-6 then 1 else (contact.spot.feet.X.Scale - from.X.Scale) / across
		times[index] = start + duration * math.clamp(share, 0, 1)
	end
	return times
end

-- How wide the contacts' line is, from the outer edges of the first and last, in canvas widths (0 if
-- there are none).
function GearScene.lineWidth(contacts: { Contact }): number
	local left, right = math.huge, -math.huge
	for _, contact in contacts do
		left = math.min(left, contact.spot.feet.X.Scale - contact.spot.width / 2)
		right = math.max(right, contact.spot.feet.X.Scale + contact.spot.width / 2)
	end
	return if right > left then right - left else 0
end

-- The heroes' side of the field, for a piece that belongs to the whole team rather than to one hero:
-- the middle of their places in X, and the far edge of the ground they stand on in Y.
function GearScene.teamGround(): UDim2
	local x = 0
	for _, home in BattleConfig.HERO_HOME_X do
		x += home / BattleConfig.ARENA_WIDTH
	end
	return UDim2.fromScale(x / #BattleConfig.HERO_HOME_X, BattleLayout.ROW_FEET_Y[2])
end

-- The step for effect number `index` of the ability, or nil if that effect didn't act.
function GearScene.step(scene: Scene, index: number): Step?
	for _, step in scene.steps do
		if step.index == index then
			return step
		end
	end
	return nil
end

-- The contacts of effect number `index` (none if it didn't act or reached nobody).
function GearScene.contacts(scene: Scene, index: number): { Contact }
	local step = GearScene.step(scene, index)
	return if step then step.contacts else {}
end

-- The contact of effect number `index` on fighter `id`, if it reached it.
function GearScene.contactOn(scene: Scene, index: number, id: number?): Contact?
	if id == nil then
		return nil
	end
	for _, contact in GearScene.contacts(scene, index) do
		if contact.id == id then
			return contact
		end
	end
	return nil
end

-- Lands effect number `index`'s share on fighter `id` (a status that goes with the hit), if any.
function GearScene.landOn(scene: Scene, index: number, id: number?)
	local contact = GearScene.contactOn(scene, index, id)
	if contact then
		contact.land()
	end
end

-- Lands a contact, and what the ability's effects numbered `also` do to the same fighter (the statuses
-- that go with a hit).
function GearScene.landWith(scene: Scene, contact: Contact, also: { number })
	contact.land()
	for _, index in also do
		GearScene.landOn(scene, index, contact.id)
	end
end

-- Lands every contact of effect number `index`.
function GearScene.landStep(scene: Scene, index: number)
	for _, contact in GearScene.contacts(scene, index) do
		contact.land()
	end
end

return GearScene
