--!strict
-- Which pictures a fight needs, for AssetLoader: a fighter's, a team's (with what its ascended
-- forms, gear scenes and pet borrow), a snapshot's, and those of what comes after it. The game has about 6,000 battle
-- pictures (480 MB): only these are downloaded ahead, never all of them (owner, 2027-01-01). So a scene that shows a
-- piece of a sheet that isn't in the fight needs its line here (BORROWED or SHARED).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local BossRushDefinitions = require(ReplicatedStorage.Features.BossRush.BossRushDefinitions)
local HeroArt = require(ReplicatedStorage.Features.Sprites.HeroArt)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local StoryDefinitions = require(ReplicatedStorage.Features.Story.StoryDefinitions)
local StoryRules = require(ReplicatedStorage.Features.Story.StoryRules)
local FighterView = require(script.Parent.FighterView)
local AbilityScenes = require(script.Parent.Gear.AbilityScenes)
local GearScene = require(script.Parent.Gear.GearScene)

type FighterInfo = BattleTypes.FighterInfo
type FighterSprite = SpriteSheets.FighterSprite
type PetSprite = SpriteSheets.PetSprite

local heroes, enemies = SpriteSheets.heroes, SpriteSheets.enemies

-- The sheets a boss's scenes take their pieces from besides his own.
local BORROWED: { [string]: { FighterSprite } } = {
	EmperorGodBoss = { heroes.EmperorGod },
	DunphyBoss = { enemies.RaidMadRobot },
}
-- The pieces any fight may need, and the sheets they're on: HEX's rune, the Constellation stars, THREAT LOCK,
-- CONFUSE, OPEN SOURCE, the right tool's force field, and the missiles of a hero who carries Dunphy's launcher.
local SHARED: { { sheet: FighterSprite, pieces: { string } } } = {
	{ sheet = enemies.RaidDrDemise, pieces = { "hexRune" } },
	{ sheet = enemies.Infinity, pieces = { "star", "starLine", "starTriangle", "starDiamond", "starCircle" } },
	{ sheet = enemies.RaidMadRobot, pieces = { "reticle" } },
	{ sheet = enemies.RaidDeceptiveGod, pieces = { "orb", "question" } },
	{ sheet = heroes.EzzkilStenHero, pieces = { "window" } },
	{ sheet = heroes.WonderSkrollLieutenantHero, pieces = { "dome" } },
	{ sheet = enemies.DunphyBoss, pieces = { "rocket", "flash", "smoke", "impact" } },
}

local BattleArt = {}

local function add(list: { string }, image: string?)
	if image and image ~= "" then
		table.insert(list, image)
	end
end

-- A fighter sheet's battle pictures and its menu pictures.
local function addFighter(list: { string }, art: FighterSprite?)
	if art == nil then
		return
	end
	for _, image in art.images do
		add(list, image)
	end
	add(list, art.effect.image)
	if art.hitEffect then
		add(list, art.hitEffect.image)
	end
	for _, piece in art.ultimateEffects do
		add(list, piece.image)
	end
	add(list, art.icon.image)
	add(list, art.card.image)
end

local function addPet(list: { string }, art: PetSprite?)
	if art == nil then
		return
	end
	for _, image in art.images do
		add(list, image)
	end
	for _, piece in art.skillEffects do
		add(list, piece.image)
	end
	add(list, art.portrait.image)
end

-- A hero's pictures as it fights: its skin's, or an ascended hero's form and the base ultimate pieces
-- it still borrows (FighterView.ultimatePieces).
local function addHero(list: { string }, heroId: string, ascended: boolean?, skin: string?)
	local art = HeroArt.of(heroId, ascended, skin)
	addFighter(list, art)
	local base = HeroArt.of(heroId, false, skin)
	if ascended and base and art ~= base then
		for _, piece in base.ultimateEffects do
			add(list, piece.image)
		end
	end
end

-- A worn gear piece's picture and the pieces its ability scene borrows (GearScene.pieces).
local function addGear(list: { string }, gearId: string)
	local icon = SpriteSheets.gear[gearId]
	if icon then
		add(list, icon.image)
	end
	local module = AbilityScenes[gearId]
	if module == nil then
		return
	end
	for _, borrow in module.borrow do
		local piece = GearScene.borrowed(borrow)
		add(list, if piece then piece.image else nil)
	end
end

local function addMap(list: { string }, name: string?)
	local map = if name then SpriteSheets.backgrounds[name] else nil
	add(list, if map then map.image else nil)
end

-- An enemy's pictures, with the sheets its scenes borrow from. Each Celestial brings a map of his own, and they project
-- their drops: a boss's four items share one atlas.
local function addEnemy(list: { string }, id: string)
	addFighter(list, (FighterView.enemyArt(id)))
	for _, sheet in BORROWED[id] or {} do
		for _, piece in sheet.ultimateEffects do
			add(list, piece.image)
		end
	end
	for _, boss in BossRushDefinitions.BOSSES do
		if boss.id == id then
			local icon = SpriteSheets.gear[boss.items[4]]
			add(list, if icon then icon.image else nil)
			addMap(list, boss.background)
		end
	end
end

-- One fighter's pictures, hero or enemy (a hero fighting as an enemy uses its hero's sheet), with
-- those of the gear abilities a hero brings.
function BattleArt.fighter(info: FighterInfo): { string }
	local list = {}
	if info.side == "Hero" then
		addHero(list, info.defId, info.ascended, info.skin)
		for _, ability in info.abilities or {} do
			addGear(list, ability.gearId)
		end
	else
		addEnemy(list, info.defId)
	end
	return list
end

-- The pictures of the enemies with these ids: a wave that's about to start.
function BattleArt.enemies(ids: { string }): { string }
	local list = {}
	for _, id in ids do
		addEnemy(list, id)
	end
	return list
end

-- The fighters and pet of a battle as the server sent it, and its map (SpriteSheets.backgrounds) if it's given.
function BattleArt.snapshot(snapshot: BattleTypes.Snapshot, map: string?): { string }
	local list = {}
	addMap(list, map)
	for _, info in snapshot.fighters do
		local images = BattleArt.fighter(info)
		table.move(images, 1, #images, #list + 1, list)
	end
	local pet = snapshot.pet
	if pet then
		addPet(list, SpriteSheets.pets[pet.petId])
	end
	return list
end

-- What the player's next fight needs from their side: the team's heroes as they fight, the gear
-- they wear and its scenes, and the equipped pet.
function BattleArt.team(view: any): { string }
	local list = {}
	if typeof(view) ~= "table" or typeof(view.team) ~= "table" then
		return list
	end
	local inTeam: { [string]: boolean } = {}
	for _, heroId in view.team do
		inTeam[heroId] = true
		local save = if typeof(view.heroes) == "table" then view.heroes[heroId] else nil
		addHero(list, heroId, if save then save.ascended else nil, if save then save.skin else nil)
	end
	if typeof(view.gear) == "table" then
		for _, piece in view.gear do
			if inTeam[piece.hero] then
				addGear(list, piece.gearId)
			end
		end
	end
	if typeof(view.pets) == "table" and view.equippedPet ~= 0 then
		for _, pet in view.pets do
			if pet.id == view.equippedPet then
				addPet(list, SpriteSheets.pets[pet.petId])
			end
		end
	end
	return list
end

-- The pictures the scenes of any fight may take from a sheet that isn't in it: a status effect's mark, and the pieces
-- a gear ability or passive shows on a hero with none of its own.
function BattleArt.shared(): { string }
	local list = {}
	for _, borrowed in SHARED do
		for _, name in borrowed.pieces do
			local piece = borrowed.sheet.ultimateEffects[name]
			add(list, if piece then piece.image else nil)
		end
	end
	return list
end

-- A story stage's map and enemies.
function BattleArt.stage(key: string): { string }
	local _, chapter, stage = StoryDefinitions.find(key)
	if chapter == nil or stage == nil then
		return {}
	end
	local list = BattleArt.enemies(StoryRules.enemiesIn(stage))
	addMap(list, StoryDefinitions.background(chapter, stage))
	return list
end

-- A mode's boss and his map, for the window that offers the fight against him.
function BattleArt.boss(boss: { id: string, background: string }): { string }
	local list = BattleArt.enemies({ boss.id })
	addMap(list, boss.background)
	return list
end

-- What a fight that just started needs later on, soonest first: the enemies still to come, the gear its enemies can
-- drop, and the story stage after it, which AUTO NEXT goes on to.
function BattleArt.ahead(snapshot: BattleTypes.Snapshot): { string }
	local list = BattleArt.enemies(snapshot.coming or {})
	local stage = snapshot.stage
	local _, chapter = nil, nil
	if stage then
		_, chapter = StoryDefinitions.find(stage.key)
	end
	if stage and chapter then
		local act, number = StoryDefinitions.numbers(stage.key)
		for _, gearId in StoryRules.chapterGear(act, number) do
			local icon = SpriteSheets.gear[gearId]
			add(list, if icon then icon.image else nil)
		end
		local following = StoryRules.following(stage.key)
		if following then
			local images = BattleArt.stage(following)
			table.move(images, 1, #images, #list + 1, list)
		end
	end
	return list
end

-- Both teams of a duel or an arena fight.
function BattleArt.roster(roster: { FighterInfo }): { string }
	local list = {}
	for _, info in roster do
		addHero(list, info.defId, info.ascended, info.skin)
		for _, ability in info.abilities or {} do
			addGear(list, ability.gearId)
		end
	end
	return list
end

return BattleArt
