--!strict
-- The Origin Bosses' ultimate scenes (docs/ORIGIN_BOSS.md, O7 to O9), by the boss's enemy id. A boss
-- with a scene here plays it instead of the shared boss blast: BattleView holds its ultimate's hits
-- back, as for a Celestial's, and the scene lands them.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local FX = require(script.Parent.Parent.FighterScene)
local BossKit = require(script.Parent.BossKit)

local OriginScenes = {}

export type Cast = BossKit.Cast

local SCENES: { [string]: { play: (FX.Scene, Cast) -> () } } = {
	Dormama = require(script.Parent.DarkDimensionGate),
	XuWenxu = require(script.Parent.TenRingsBarrage),
	TheCreator = require(script.Parent.RealityRewrite),
	Odin = require(script.Parent.RainOfGungnir),
	MisterWicked = require(script.Parent.GenomeRewrite),
	ElevatedEvolusionary = require(script.Parent.GravitonCollapse),
}

-- The comic word each scene's impact shows.
local WORDS: { [string]: string } = {
	Dormama = "SCORCH!",
	XuWenxu = "SHATTER!",
	TheCreator = "CRASH!",
	Odin = "SMITE!",
	MisterWicked = "MUTATE!",
	ElevatedEvolusionary = "CRUSH!",
}

function OriginScenes.has(bossId: string): boolean
	return SCENES[bossId] ~= nil
end

function OriginScenes.word(bossId: string): string
	return WORDS[bossId] or "POW!"
end

-- Loads a boss's scene pieces as his fight loads: the battle's own preload of every image can still
-- be on its way at his first cast, 5 s in, and a piece that shows for a fifth of a second would be
-- gone before it loads. Through image labels, as BattleView's preloadArt (private uploads).
local preloaded: { [string]: boolean } = {}
function OriginScenes.preload(bossId: string)
	local art = Sheets.enemies[bossId]
	if preloaded[bossId] or not SCENES[bossId] or not art then
		return
	end
	preloaded[bossId] = true
	task.spawn(function()
		local labels = {}
		for _, piece in art.ultimateEffects do
			local label = Instance.new("ImageLabel")
			label.Image = piece.image
			table.insert(labels, label)
		end
		ContentProvider:PreloadAsync(labels)
		for _, label in labels do
			label:Destroy()
		end
	end)
end

function OriginScenes.play(scene: FX.Scene, bossId: string, cast: Cast)
	SCENES[bossId].play(scene, cast)
end

return OriginScenes
