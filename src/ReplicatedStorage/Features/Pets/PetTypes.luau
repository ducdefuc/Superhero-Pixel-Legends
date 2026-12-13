--!strict
-- What hatching gives, as the server sends it to the screen, and how hatches and sales are kept in
-- the save.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetConfig = require(ReplicatedStorage.Features.Pets.PetConfig)

-- One owned pet. Each hatch is a pet of its own, so two copies of a pet can have different grades.
export type PetSave = {
	-- The pet's number in this save, never reused: equipping, fusing and selling go by it.
	id: number,
	-- Which pet it is: its id in PetDefinitions.
	petId: string,
	-- 0 to 1, rolled when it hatched: its grade and strength (PetStats).
	quality: number,
	-- 0 to PetConfig.MAX_STARS (5), earned by fusing duplicate copies of the same pet.
	stars: number,
}

-- One pet an egg gave.
export type HatchResult = {
	-- The new pet's number in the save (PetSave.id).
	id: number,
	petId: string,
	quality: number,
	grade: PetConfig.Grade,
	-- Whether it was equipped straight away (the first pet a player hatches).
	equipped: boolean,
}

-- One hatch (x1 or x10) or sale in the save's pet log, so a support question ("my pet is gone")
-- can be checked.
export type PetLogEntry = {
	-- os.time() when it happened.
	time: number,
	-- "Hatch" or "Sell".
	kind: string,
	-- The pets' ids in PetDefinitions, and their grades in the same order.
	pets: { string },
	grades: { string },
	-- Gems a sale gave (0 for a hatch).
	gems: number,
}

return {}
