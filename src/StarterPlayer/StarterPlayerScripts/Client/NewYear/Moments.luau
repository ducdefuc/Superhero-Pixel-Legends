--!strict
-- What a lucky firework held (docs/NEW_YEAR_EVENT.md): a hero comes in like a recruited one, a skin has its own
-- moment. Over the whole screen, one after the other. The server has given them already, so nothing is lost if the window
-- closes meanwhile.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local SummonTypes = require(ReplicatedStorage.Features.Summon.SummonTypes)
local CrystalScene = require(script.Parent.Parent.Raids.CrystalScene)

export type Special = { index: number, skin: string?, hero: SummonTypes.SummonResult? }
-- Shows a won hero and calls `onDone` after it. False if it can't right now (a recruit is running).
export type ShowHero = (result: SummonTypes.SummonResult, onDone: () -> ()) -> boolean

local Moments = {}

local SKIN_LINE = "IT'S IN YOUR BAG: WEAR IT, OR KEEP IT TO TRADE"

-- `layer`: the reveals'. `onDone` after the last one.
function Moments.play(layer: Frame, specials: { Special }, showHero: ShowHero, onDone: () -> ())
	local index = 0
	local function nextOne()
		index += 1
		local special = specials[index]
		if special == nil then
			onDone()
			return
		end
		local skinId, hero = special.skin, special.hero
		if skinId then
			local stepping: RBXScriptConnection? = nil
			local scene = CrystalScene.skin(layer, skinId, "LIMITED SKIN!", SKIN_LINE, function()
				if stepping then
					stepping:Disconnect()
				end
				nextOne()
			end, true)
			stepping = RunService.RenderStepped:Connect(scene.step)
		elseif hero == nil or not showHero(hero, nextOne) then
			nextOne()
		end
	end
	nextOne()
end

return Moments
