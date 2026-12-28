--!strict
-- Studio only: test spenders for TOP SPENDERS' stand-in store, so a playtest has a ladder without anyone else around.
-- They're called TEST 1, TEST 2, ... and never reach the real stores (docs/VIP_SEASONS.md).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local VipSeason = require(ReplicatedStorage.Features.Shop.VipSeason)
local VipSeasonStore = require(script.Parent.VipSeasonStore)

export type Sample = { name: string, look: PlayerDataTypes.CardLook?, hidden: boolean? }

local VipSeasonSamples = {}

local FIRST_ID = 8e12
-- What each spent, their VIP level (0: hidden) and their picture.
local SPENT = { 9000, 7400, 5200, 4100, 3300, 2600, 2200, 1900, 1700, 1600, 900, 450 }
local LEVELS = { 13, 12, 11, 9, 8, 8, 0, 7, 6, 6, 4, 3 }
local HEROES = { "GodKiller", "Oracle", "Saber", "RedWitch", "Crisis", "InvisibleHero" }

VipSeasonSamples.rows = {} :: { [number]: Sample }

local filled: { [number]: boolean } = {}

function VipSeasonSamples.fill(store: VipSeasonStore.Store, season: number)
	if filled[season] then
		return
	end
	filled[season] = true
	for index, robux in SPENT do
		local userId = FIRST_ID + index
		local level = LEVELS[index]
		store.backend.setValue(season, userId, VipSeason.valueOf(robux, 0, season))
		VipSeasonSamples.rows[userId] = if level == 0
			then { name = "", hidden = true }
			else {
				name = `TEST {index}`,
				look = {
					icon = { heroId = HEROES[(index - 1) % #HEROES + 1] },
					vipBorder = level,
					vipCrown = level,
				},
			}
	end
end

return VipSeasonSamples
