--!strict
-- Which pictures a fight needs, for AssetLoader: a fighter's, a team's (with what its ascended
-- forms, gear scenes and pet borrow), a snapshot's, and every battle picture in the game.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local BossRushDefinitions = require(ReplicatedStorage.Features.BossRush.BossRushDefinitions)
local HeroArt = require(ReplicatedStorage.Features.Sprites.HeroArt)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local FighterView = require(script.Parent.FighterView)
local AbilityScenes = require(script.Parent.Gear.AbilityScenes)
local GearScene = require(script.Parent.Gear.GearScene)

type FighterInfo = BattleTypes.FighterInfo
type FighterSprite = SpriteSheets.FighterSprite
type PetSprite = SpriteSheets.PetSprite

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
		addFighter(list, (FighterView.enemyArt(info.defId)))
	end
	return list
end

-- The pictures of the enemies with these ids: a wave that's about to start.
function BattleArt.enemies(ids: { string }): { string }
	local list = {}
	for _, id in ids do
		addFighter(list, (FighterView.enemyArt(id)))
	end
	return list
end

-- The fighters and pet of a battle as the server sent it.
function BattleArt.snapshot(snapshot: BattleTypes.Snapshot): { string }
	local list = {}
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

-- Every picture the old join preload loaded, in its order: every fighter sheet, the Celestials'
-- projected gear, every pet, every background and every UI icon. Now with the pets' hatch pictures
-- and the eggs, which it didn't have.
function BattleArt.everything(): { string }
	local list = {}
	for _, sheets in { SpriteSheets.heroes, SpriteSheets.enemies } do
		for _, art in sheets do
			addFighter(list, art)
		end
	end
	-- The Celestials project their drops. All four items share one atlas per boss.
	for _, boss in BossRushDefinitions.BOSSES do
		local icon = SpriteSheets.gear[boss.items[4]]
		add(list, if icon then icon.image else nil)
	end
	for _, art in SpriteSheets.pets do
		addPet(list, art)
		add(list, art.picture.image)
	end
	add(list, SpriteSheets.eggs.plain.image)
	for _, egg in SpriteSheets.eggs.rarities do
		add(list, egg.egg.image)
		for _, piece in egg.pieces do
			add(list, piece.image)
		end
	end
	for _, picture in SpriteSheets.backgrounds do
		add(list, picture.image)
	end
	BattleArt.addStrings(list, UiIcons :: any)
	return list
end

-- Every image id in a table of them, however deep (UiIcons).
function BattleArt.addStrings(list: { string }, tbl: { [any]: any })
	for _, value in tbl do
		if typeof(value) == "string" then
			add(list, value)
		elseif typeof(value) == "table" then
			BattleArt.addStrings(list, value)
		end
	end
end

return BattleArt
