--!strict
-- Crafting materials: one for each story chapter, which only that chapter's wins give and which only
-- crafts that chapter's gear (owner, 2026-12-11: "each chapter should have a new crafting material
-- ... unique to each chapter"). They work as a pity: drops are luck, but every win adds material
-- toward the exact piece the player wants (Heroes > UPGRADE > GEAR > CRAFT, GearConfig.CRAFT_MATERIALS).
-- What a win pays is in StoryConfig.WIN_MATERIALS (to the owner's pace, 2026-12-14). The names and colors are Claude's
-- proposals, from each chapter's place and villains (docs/PLAN.md, "Story mode: Act 1" and "Story mode: Act 2";
-- docs/STORY_ACT3.md). Their icons are in UiIcons.Materials.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)

export type Material = {
	-- Its key in the save (SaveData.materials).
	id: string,
	name: string,
	-- The story act and chapter whose wins give it. A gear piece's `act` is its chapter, in the story
	-- act `storyAct` (GearDefinitions), so a piece's material is the one of both (gearChapter).
	act: number,
	chapter: number,
	-- What the BAG says it is.
	about: string,
	-- Its color in the menus.
	color: Color3,
}

local LIST: { Material } = {
	{
		id = "StreetScrap",
		name = "Street Scrap",
		act = 1,
		chapter = 1,
		about = "Bent pipe and bottle caps from the back alleys of Kitchen Market.",
		color = Color3.fromRGB(196, 170, 140),
	},
	{
		id = "MobCoin",
		name = "Mob Coin",
		act = 1,
		chapter = 2,
		about = "Gold coins stamped with the crime family's mark.",
		color = Color3.fromRGB(255, 206, 52),
	},
	{
		id = "ShellCasing",
		name = "Shell Casing",
		act = 1,
		chapter = 3,
		about = "Brass casings swept up after the firefights at the docks.",
		color = Color3.fromRGB(236, 148, 24),
	},
	{
		id = "HydraInsignia",
		name = "Hydra Insignia",
		act = 1,
		chapter = 4,
		about = "A red badge torn from a Hydra trooper's uniform.",
		color = Color3.fromRGB(235, 52, 68),
	},
	{
		id = "SerumVial",
		name = "Serum Vial",
		act = 1,
		chapter = 5,
		about = "A glowing vial from Hydra's serum vats.",
		color = Color3.fromRGB(58, 224, 124),
	},
	{
		id = "SlagIron",
		name = "Slag Iron",
		act = 1,
		chapter = 6,
		about = "A cooled lump of iron from the foundry's smelter.",
		color = Color3.fromRGB(255, 124, 64),
	},
	{
		id = "LiveWire",
		name = "Live Wire",
		act = 1,
		chapter = 7,
		about = "A coil of wire that still crackles with the power station's current.",
		color = Color3.fromRGB(64, 222, 255),
	},
	{
		id = "ServoCore",
		name = "Servo Core",
		act = 1,
		chapter = 8,
		about = "The humming heart of a robotics-lab servo bot.",
		color = Color3.fromRGB(168, 192, 228),
	},
	{
		id = "MaskShard",
		name = "Mask Shard",
		act = 1,
		chapter = 9,
		about = "A piece of an Inner Demon's mask. It still looks angry.",
		color = Color3.fromRGB(238, 226, 255),
	},
	{
		id = "OscorpIsotope",
		name = "Oscorp Isotope",
		act = 1,
		chapter = 10,
		about = "A sealed capsule of glowing isotope from Oscorp's lab.",
		color = Color3.fromRGB(182, 92, 255),
	},
	-- Act 2, Technological Warfare (Claude's proposals, 2026-12-24).
	{
		id = "VibraniumShard",
		name = "Vibranium Shard",
		act = 2,
		chapter = 1,
		about = "A shard of stolen vibranium. It hums when you hold it.",
		color = Color3.fromRGB(150, 120, 255),
	},
	{
		id = "IronwoodSplinter",
		name = "Ironwood Splinter",
		act = 2,
		chapter = 2,
		about = "A splinter of the mountain tribe's ironwood, harder than steel.",
		color = Color3.fromRGB(214, 150, 92),
	},
	{
		id = "KineticBead",
		name = "Kinetic Bead",
		act = 2,
		chapter = 3,
		about = "A bead that remembers every knock it takes.",
		color = Color3.fromRGB(255, 196, 84),
	},
	{
		id = "TurbineBlade",
		name = "Turbine Blade",
		act = 2,
		chapter = 4,
		about = "A blade snapped off the power plant's great turbine.",
		color = Color3.fromRGB(120, 214, 230),
	},
	{
		id = "PhasePrism",
		name = "Phase Prism",
		act = 2,
		chapter = 5,
		about = "A prism that's only half here. Hold on to it.",
		color = Color3.fromRGB(110, 140, 255),
	},
	{
		id = "PymDust",
		name = "Pym Dust",
		act = 2,
		chapter = 6,
		about = "A pinch of red particles. Don't sneeze.",
		color = Color3.fromRGB(255, 72, 88),
	},
	{
		id = "TitaniumIngot",
		name = "Titanium Ingot",
		act = 2,
		chapter = 7,
		about = "A bar of titanium from the old war's arms factory.",
		color = Color3.fromRGB(206, 214, 226),
	},
	{
		id = "TargetingChip",
		name = "Targeting Chip",
		act = 2,
		chapter = 8,
		about = "The chip that tells a combat drone where to aim.",
		color = Color3.fromRGB(96, 232, 128),
	},
	{
		id = "ExtremisEmber",
		name = "Extremis Ember",
		act = 2,
		chapter = 9,
		about = "A coal with Extremis still burning in it. Use tongs.",
		color = Color3.fromRGB(255, 104, 40),
	},
	{
		id = "RingFragment",
		name = "Ring Fragment",
		act = 2,
		chapter = 10,
		about = "A broken piece of a ring of power, still warm.",
		color = Color3.fromRGB(255, 160, 48),
	},
	{
		id = "MorphicGene",
		name = "Morphic Gene",
		act = 3,
		chapter = 1,
		about = "A living strand that never keeps the same shape for long.",
		color = Color3.fromRGB(132, 150, 255),
	},
	{
		id = "HunterAlloy",
		name = "Hunter Alloy",
		act = 3,
		chapter = 2,
		about = "Plating from a fallen hunting robot. Its red eye is still warm.",
		color = Color3.fromRGB(158, 104, 214),
	},
	{
		id = "EnhancerVial",
		name = "Enhancer Vial",
		act = 3,
		chapter = 3,
		about = "A sealed dose of the lab's strength serum.",
		color = Color3.fromRGB(255, 150, 48),
	},
	{
		id = "MagnetiteShard",
		name = "Magnetite Shard",
		act = 3,
		chapter = 4,
		about = "Dark ore that pulls every loose nail in the fortress to it.",
		color = Color3.fromRGB(186, 120, 240),
	},
	{
		id = "FalloutGlass",
		name = "Fallout Glass",
		act = 3,
		chapter = 5,
		about = "Sand from the ruins, melted to green glass by the gamma blast.",
		color = Color3.fromRGB(142, 232, 64),
	},
	{
		id = "DetonatorCore",
		name = "Detonator Core",
		act = 3,
		chapter = 6,
		about = "The heart of a gamma base charge, taken out before it went off.",
		color = Color3.fromRGB(255, 132, 44),
	},
	{
		id = "SkrollScale",
		name = "Skroll Scale",
		act = 3,
		chapter = 7,
		about = "It changes color when nobody is looking.",
		color = Color3.fromRGB(96, 206, 110),
	},
	{
		id = "CelestialTablet",
		name = "Celestial Tablet",
		act = 3,
		chapter = 8,
		about = "A tile from the temple wall, carved with the first strand of all.",
		color = Color3.fromRGB(92, 196, 255),
	},
	{
		id = "DeepEmerald",
		name = "Deep Emerald",
		act = 3,
		chapter = 9,
		about = "Cut from the rock miles under the street, where the Moloids dig.",
		color = Color3.fromRGB(48, 214, 124),
	},
	{
		id = "ChronalSand",
		name = "Chronal Sand",
		act = 3,
		chapter = 10,
		about = "Sand from the Citadel's hourglasses. Some grains fall upward.",
		color = Color3.fromRGB(110, 190, 255),
	},
}

local byId: { [string]: Material } = {}
for _, material in LIST do
	byId[material.id] = material
end

local GearMaterials = {
	-- Chapter 1 first.
	LIST = LIST,
	byId = byId,
}

-- The material the story chapter's wins give, if it has one.
function GearMaterials.forChapter(act: number, chapter: number): Material?
	for _, material in LIST do
		if material.act == act and material.chapter == chapter then
			return material
		end
	end
	return nil
end

-- The story act and chapter a gear piece belongs to (its drops and its craft), or nil. The one place
-- that says so: a piece keeps its chapter as `act`, and its story act as `storyAct` unless that's
-- Act 1 (GearDefinitions; owner, 2026-12-11: CRAFT must scale as acts are added). Boss Rush
-- pieces (`act` 0) belong to no chapter: no story stage drops them and no material crafts them.
function GearMaterials.gearChapter(gearId: string): (number?, number?)
	local definition = GearDefinitions[gearId]
	if definition == nil or definition.act < 1 then
		return nil, nil
	end
	return definition.storyAct or 1, definition.act
end

-- The material that crafts the piece, if any: its chapter's.
function GearMaterials.forGear(gearId: string): Material?
	local act, chapter = GearMaterials.gearChapter(gearId)
	if act == nil or chapter == nil then
		return nil
	end
	return GearMaterials.forChapter(act, chapter)
end

-- The acts that have materials, in order: CRAFT's act tabs.
function GearMaterials.acts(): { number }
	local acts = {}
	for _, material in LIST do
		if not table.find(acts, material.act) then
			table.insert(acts, material.act)
		end
	end
	table.sort(acts)
	return acts
end

-- The act's materials, one a chapter, in chapter order: CRAFT's chapter strip.
function GearMaterials.forAct(act: number): { Material }
	local found = {}
	for _, material in LIST do
		if material.act == act then
			table.insert(found, material)
		end
	end
	table.sort(found, function(a: Material, b: Material): boolean
		return a.chapter < b.chapter
	end)
	return found
end

return GearMaterials
