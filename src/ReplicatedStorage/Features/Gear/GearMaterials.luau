--!strict
-- Crafting materials: one for each story chapter, which only that chapter's wins give and which only
-- crafts that chapter's gear (owner, 2026-12-11: "each chapter should have a new crafting material
-- ... unique to each chapter"). They work as a pity: drops are luck, but every win adds material
-- toward the exact piece the player wants (Heroes > UPGRADE > GEAR > CRAFT, GearConfig.CRAFT_MATERIALS).
-- What a win pays is in StoryConfig.WIN_MATERIALS (to the owner's pace, 2026-12-14). The names and colors are Claude's
-- proposals, from each chapter's place and villains (docs/PLAN.md, "Story mode: Act 1"). Their icons are in UiIcons.Materials.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)

export type Material = {
	-- Its key in the save (SaveData.materials).
	id: string,
	name: string,
	-- The story act and chapter whose wins give it. A gear piece's `act` is its chapter in Act 1
	-- (GearDefinitions), so a piece's material is the one whose `chapter` is its `act`.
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
		id = "OscorpIsotope",
		name = "Oscorp Isotope",
		act = 1,
		chapter = 9,
		about = "A sealed capsule of glowing isotope from Oscorp's lab.",
		color = Color3.fromRGB(182, 92, 255),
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
-- that says so: Act 1's gear keeps only its chapter (GearDefinitions' `act`), so this is where a
-- later act's gear gets its act (owner, 2026-12-11: CRAFT must scale as acts are added). Boss Rush
-- pieces (`act` 0) belong to no chapter: no story stage drops them and no material crafts them.
function GearMaterials.gearChapter(gearId: string): (number?, number?)
	local definition = GearDefinitions[gearId]
	if definition == nil or definition.act < 1 then
		return nil, nil
	end
	return 1, definition.act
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
