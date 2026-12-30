--!strict
-- Raid, Origin and World Boss ultimate scenes, indexed by enemy id. A boss
-- with a scene here plays it instead of the shared boss blast: BattleView holds its ultimate's hits
-- back, as for a Celestial's, and the scene lands them.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local FX = require(script.Parent.Parent.FighterScene)
local BossKit = require(script.Parent.BossKit)

local Raid = require(script.Parent.RaidScenes)
local Finale = require(script.Parent.RaidFinales)
local Emperor = require(script.Parent.EmperorScenes)
local SceneClock = require(script.Parent.Parent.SceneClock)
local OriginScenes = {}

export type Cast = BossKit.Cast

local SCENES: { [string]: { play: (FX.Scene, Cast) -> () } } = {
	RaidDeceptiveGod = { play = Raid.rift },
	RaidMadRobot = { play = Raid.beam },
	RaidDrDemise = { play = Finale.dominion },
	EmperorGodBoss = { play = Emperor.judgement },
	Galaxus = require(script.Parent.PlanetEater),
	Infinity = require(script.Parent.GalaxyCollapse),
	TheAboveAll = require(script.Parent.PillarsOfCreation),
	Dormama = require(script.Parent.DarkDimensionGate),
	XuWenxu = require(script.Parent.TenRingsBarrage),
	TheCreator = require(script.Parent.RealityRewrite),
	Odin = require(script.Parent.RainOfGungnir),
	MisterWicked = require(script.Parent.GenomeRewrite),
	ElevatedEvolusionary = require(script.Parent.GravitonCollapse),
	-- The boss fights (BossFightScenes). Dunphy's rockets land later, each with a cue of its own.
	GrandgantoBoss = require(script.Parent.GrandgantoScenes),
	ApilfiskBoss = require(script.Parent.ApilfiskScenes),
	DwelleranBoss = require(script.Parent.DwelleranScenes),
	HydraBoss = require(script.Parent.HydraScenes),
}
-- Bosses whose pieces load up front although their ultimate isn't one of the scenes above.
local CUED: { [string]: boolean } = { RaidGauntletTitan = true, DunphyBoss = true }

-- The comic word each scene's impact shows.
local WORDS: { [string]: string } = {
	RaidDeceptiveGod = "DECEIVED!",
	RaidMadRobot = "ZAAAP!",
	RaidDrDemise = "KRA-KOOM!",
	RaidGauntletTitan = "RUIN!",
	-- Short: it lands on the team, next to the menu column, which covers the start of a long word.
	EmperorGodBoss = "THOOOM!",
	Galaxus = "DEVOUR!",
	Infinity = "KRAKOOM!",
	TheAboveAll = "ASCEND!",
	Dormama = "SCORCH!",
	XuWenxu = "SHATTER!",
	TheCreator = "CRASH!",
	Odin = "SMITE!",
	MisterWicked = "MUTATE!",
	ElevatedEvolusionary = "CRUSH!",
	GrandgantoBoss = "GOTCHA!",
	ApilfiskBoss = "BLEEEH!",
	DwelleranBoss = "CHOMP!",
	HydraBoss = "FWOOSH!",
}

-- Another sheet's pieces a boss's scene uses: Emperor God's Doom's Judgement is his skin's.
local BORROWED: { [string]: { [string]: Sheets.Image } } = {
	EmperorGodBoss = Sheets.heroes.EmperorGod.ultimateEffects,
	DunphyBoss = { reticle = Sheets.enemies.RaidMadRobot.ultimateEffects.reticle },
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
function OriginScenes.preload(bossId: string, layer: Frame?)
	local art = Sheets.enemies[bossId]
	if (not layer and preloaded[bossId]) or not (SCENES[bossId] or CUED[bossId]) or not art then
		return
	end
	preloaded[bossId] = true
	SceneClock.spawn(function()
		local labels = {}
		-- World Boss casts swap textures faster than a cold GUI upload. Keep
		-- those textures resident until BattleView clears this arena on load.
		local cache: Frame? = nil
		if layer then
			cache = Instance.new("Frame")
			cache.Name = "BossTextures"
			cache.BackgroundTransparency = 1
			cache.Size = UDim2.fromOffset(1, 1)
			cache.Parent = layer
		end
		for _, sheet in { art.ultimateEffects, BORROWED[bossId] or {} } do
			for name, piece in sheet do
				local label = Instance.new("ImageLabel")
				label.Image = piece.image
				if cache then
					label.Name = name
					label.BackgroundTransparency = 1
					label.Size = UDim2.fromScale(1, 1)
					label.ImageTransparency = 0.999
					label.Parent = cache
				end
				table.insert(labels, label)
			end
		end
		ContentProvider:PreloadAsync(labels)
		if cache then
			return
		end
		for _, label in labels do
			label:Destroy()
		end
	end)
end

function OriginScenes.play(scene: FX.Scene, bossId: string, cast: Cast)
	SCENES[bossId].play(scene, cast)
end

return OriginScenes
