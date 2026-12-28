--!strict
-- Where things go on the battle screen, as fractions of the 16:9 canvas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)

-- The pet tile's width, as a share of a hero card's (Codex: about two-thirds).
local PET_TILE_SHARE = 2 / 3

-- The hero cards bar along the bottom: a sixth of the canvas, a whole number of its grid pixels
-- (canvasPixels is a multiple of 6), so the scene above it can be moved up by that much and stay on
-- the pixel grid.
local CARD_BAR_HEIGHT = (SpriteSheets.canvasPixels // 6) / SpriteSheets.canvasPixels

-- Where a button goes on the HUD, in pixels.
export type HudBox = { x: number, y: number, w: number, h: number }

export type HudLayout = {
	viewH: number,
	topY: number,
	-- Top bar (Level/XP, Wave, Controls, BossBar, Gems)
	levelX: number,
	levelW: number,
	levelH: number,
	waveCenterX: number,
	waveW: number,
	waveH: number,
	controlsCenterX: number,
	controlsY: number,
	controlsW: number,
	controlsH: number,
	bossCenterX: number,
	bossY: number,
	bossW: number,
	bossH: number,
	gemsRightX: number,
	gemsW: number,
	gemsH: number,
	-- The square buttons right of the gems (SETTINGS, STATS): their right edge, the safe edge, and side.
	cornerRightX: number,
	cornerSize: number,
	levelPopupX: number,
	gemsPopupX: number,
	infinityPopupX: number,
	-- Left navigation rail (PLAY, HEROES, BAG, PETS)
	railX: number,
	railY: number,
	tileW: number,
	tileH: number,
	tileGap: number,
	-- Bottom row (4 Hero Cards + Summon orb)
	cardsLeftX: number,
	cardW: number,
	cardH: number,
	cardGap: number,
	-- The pet tile left of the cards (when a pet is equipped; 0 wide otherwise).
	petX: number,
	petW: number,
	summonCenterX: number,
	summonW: number,
	summonH: number,
	-- Paused banner
	pausedW: number,
	pausedH: number,
}

local BattleLayout = {
	-- The canvas is 16:9, so a width w is as long as a height w * ASPECT.
	ASPECT = 16 / 9,
	CARD_BAR_HEIGHT = CARD_BAR_HEIGHT,
	-- The background fills the exact 16:9 canvas (0..1) on every screen so stage framing and
	-- fighter-to-floor alignment never shift with screen size or aspect ratio.
	SCENE_OFFSET_Y = 0,
	-- Where fighters' feet are, on the background's walkway: the lower row (nearer the camera) first.
	-- Each team's line takes turns between the rows, from the front, as in the owner's prototype:
	-- the heroes' pet on the lower row (PetView), then slots 1 and 3 on the upper row and 2 and 4
	-- on the lower one; the enemies' first on the upper row, and so on (FighterView's rowOf). The
	-- two front slots (often both melee, so at the same spot along the battle line when they dash)
	-- then stand apart. (These rows aren't the team's FRONT and BACK: TeamSlots.)
	ROW_FEET_Y = { 0.97 - CARD_BAR_HEIGHT, 0.86 - CARD_BAR_HEIGHT },
	-- How big fighters on each row are drawn, for depth (owner, 2026-12-12: "Yes, add depth"): the
	-- upper row is farther from the camera, so its fighters are a little smaller. Same order as
	-- ROW_FEET_Y. Everything sized from the fighter (its effects, shields, auras) follows; the HP
	-- plate keeps its size.
	ROW_SCALE = { 1, 0.92 },
}

-- How to scale the battle's grid images. Without the pixel filter (the owner turned it off on
-- 2026-12-12) they're always smoothed, like the art itself. With it, on a screen with at least one
-- screen pixel per grid pixel (the canvas 1080 or more tall) they're blocky, so every grid pixel
-- stays a sharp square; on a smaller screen they have to shrink, and blocky shrinking drops whole
-- rows and columns of pixels (thin lines vanish and flicker as things move), so they're smoothed.
function BattleLayout.resampleMode(): Enum.ResamplerMode
	if not SpriteSheets.pixelFilter then
		return Enum.ResamplerMode.Default
	end
	local camera = workspace.CurrentCamera
	local screen = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	local canvas = math.min(screen.Y, screen.X / BattleLayout.ASPECT)
	return if canvas >= SpriteSheets.canvasPixels then Enum.ResamplerMode.Pixelated else Enum.ResamplerMode.Default
end

-- RECRUIT's height as a share of the screen's, and its orb's and its title's as shares of that.
local RECRUIT_HEIGHT = 0.184
BattleLayout.RECRUIT_ORB, BattleLayout.RECRUIT_TITLE = 0.62, 0.21
-- LIMITED EVENT! and FREE HERO, above it on the right, are 20% smaller than it is (owner, 2026-12-25): their
-- picture next to its orb, and their letters next to its title's. All shares of the screen's height.
BattleLayout.SIDE_SCALE = 0.8
BattleLayout.SIDE_PICTURE = RECRUIT_HEIGHT * BattleLayout.RECRUIT_ORB * BattleLayout.SIDE_SCALE
BattleLayout.SIDE_TITLE = RECRUIT_HEIGHT * BattleLayout.RECRUIT_TITLE * BattleLayout.SIDE_SCALE
BattleLayout.SIDE_WIDTH = 0.195 * BattleLayout.SIDE_SCALE

-- Between the top-right corner's buttons, on a screen `viewH` tall.
local function cornerGap(viewH: number): number
	return math.max(4, math.round(viewH * 0.012))
end

-- Computes a responsive, height-proportional HUD layout inside the full DeviceSafeInsets viewport:
-- - Left rail (PLAY, HEROES, BAG, PETS) pins to the left safe edge below Roblox's topbar icon.
-- - SETTINGS and Summon pin to the right safe edge, with the gems left of SETTINGS (topRight).
-- - Level/XP sits immediately right of Roblox's topbar pill (compact on PC, shifted right on mobile).
-- - Wave, Controls, and BossBar stay dead-center whenever they fit (PC), and nudge right only as
--   much as needed to stay clear of Level/XP on narrower mobile viewports.
-- - withPet: the equipped pet's tile goes just left of the hero cards, two-thirds of a card wide
--   (Codex's pet HUD); the cards narrow if the row wouldn't fit otherwise.
function BattleLayout.adaptiveHudLayout(
	viewW: number,
	viewH: number,
	topbarRightPx: number,
	topbarBottomPx: number,
	withPet: boolean?
): HudLayout
	local w = math.max(viewW, 320)
	local h = math.max(viewH, 180)
	local pad = math.max(6, math.round(h * 0.015))
	local gap = math.max(6, math.round(h * 0.014))
	local topY = math.max(4, math.round(h * 0.014))

	-- Left navigation rail pinned to the left safe edge (sized cleanly to fit up to 6 tiles:
	-- PLAY, HEROES, BAG, PETS, MORE, SHOP above the bottom hero cards)
	local tileW = math.round(h * 0.098)
	local tileH = math.round(h * 0.104)
	-- Phones (under 480 high) get tighter gaps: with 5 the rail ran down into the pet's tile at the
	-- bottom (owner, 2026-12-13).
	local tileGap = if h < 480 then math.max(2, math.round(h * 0.006)) else math.max(5, math.round(h * 0.010))
	local railY = math.max(math.round(h * 0.115), math.round(topbarBottomPx) + math.max(5, math.round(h * 0.012)))

	-- Top bar elements sized proportional to screen height so they never stretch on wide screens
	local levelW = math.round(h * 0.345)
	local levelH = math.round(h * 0.072)
	local waveW = math.round(h * 0.515)
	local waveH = math.round(h * 0.118)
	-- The currency panel: Infinity Gems with the shop's +, then gems (docs/MONETIZATION.md).
	local gemsW = math.round(h * 0.43)
	local gemsH = math.round(h * 0.072)

	local fallbackTopbar = math.round(h * 0.175)
	local leftStart = math.max(pad, (if topbarRightPx > 0 then math.round(topbarRightPx) else fallbackTopbar) + gap)
	local rightEnd = w - pad
	-- The square SETTINGS button right of the gems, as tall as they are.
	local cornerSize = gemsH
	local cornerSpace = cornerSize + cornerGap(h)
	local avail = math.max(120, rightEnd - leftStart - cornerSpace)
	local totalDesired = levelW + waveW + gemsW
	if totalDesired + gap * 2 > avail then
		local shrink = math.max(0.45, (avail - gap * 2) / totalDesired)
		levelW = math.round(levelW * shrink)
		waveW = math.round(waveW * shrink)
		gemsW = math.round(gemsW * shrink)
	end

	local levelX = leftStart
	local gemsRightX = rightEnd - cornerSpace
	local gemsLeftX = gemsRightX - gemsW

	local minWaveCenter = levelX + levelW + gap + waveW * 0.5
	local maxWaveCenter = gemsLeftX - gap - waveW * 0.5
	local waveCenterX = math.round(math.clamp(w * 0.5, minWaveCenter, math.max(minWaveCenter, maxWaveCenter)))

	local controlsW = math.min(math.round(h * 0.62), math.round(waveW * 1.22), rightEnd - pad)
	local controlsH = math.round(h * 0.056)
	local controlsY = topY + waveH + math.max(4, math.round(h * 0.011))
	local controlsCenterX = math.round(math.clamp(waveCenterX, pad + controlsW * 0.5, rightEnd - controlsW * 0.5))

	local bossW = math.min(math.round(h * 0.74), rightEnd - pad)
	local bossH = math.round(h * 0.072)
	local bossY = controlsY + controlsH + math.max(4, math.round(h * 0.015))
	local bossCenterX = math.round(math.clamp(waveCenterX, pad + bossW * 0.5, rightEnd - bossW * 0.5))

	-- Bottom dock: 4 hero cards centered cleanly + Summon portal pinned to bottom-right safe corner
	local summonW = math.round(h * 0.31)
	local summonH = math.round(h * RECRUIT_HEIGHT)
	local summonCenterX = math.round(rightEnd - summonW * 0.5)

	local cardGap = math.max(6, math.round(h * 0.016))
	local cardH = math.round(h * 0.136)
	local cardW = math.round(h * 0.332)
	local cardsAreaRight = rightEnd - summonW - cardGap
	local cardsAreaW = math.max(160, cardsAreaRight - pad)
	-- The pet tile counts as PET_TILE_SHARE of a card, plus a gap.
	local petCards = if withPet then PET_TILE_SHARE else 0
	local gaps = if withPet then 4 else 3
	if cardW * (4 + petCards) + cardGap * gaps > cardsAreaW then
		cardW = math.max(40, math.floor((cardsAreaW - cardGap * gaps) / (4 + petCards)))
	end
	local petW = if withPet then math.round(cardW * PET_TILE_SHARE) else 0
	local petSpace = if withPet then petW + cardGap else 0
	local totalCardsW = petSpace + cardW * 4 + cardGap * 3
	local petX = pad + math.round((cardsAreaW - totalCardsW) * 0.5)
	local cardsLeftX = petX + petSpace

	return {
		viewH = h,
		topY = topY,
		levelX = levelX,
		levelW = levelW,
		levelH = levelH,
		waveCenterX = waveCenterX,
		waveW = waveW,
		waveH = waveH,
		controlsCenterX = controlsCenterX,
		controlsY = controlsY,
		controlsW = controlsW,
		controlsH = controlsH,
		bossCenterX = bossCenterX,
		bossY = bossY,
		bossW = bossW,
		bossH = bossH,
		gemsRightX = gemsRightX,
		gemsW = gemsW,
		gemsH = gemsH,
		cornerRightX = rightEnd,
		cornerSize = cornerSize,
		levelPopupX = math.round(levelX + levelW * 0.5),
		gemsPopupX = math.round(gemsRightX - gemsW * 0.25),
		infinityPopupX = math.round(gemsRightX - gemsW * 0.78),
		railX = pad,
		railY = railY,
		tileW = tileW,
		tileH = tileH,
		tileGap = tileGap,
		cardsLeftX = cardsLeftX,
		cardW = cardW,
		cardH = cardH,
		cardGap = cardGap,
		petX = petX,
		petW = petW,
		summonCenterX = summonCenterX,
		summonW = summonW,
		summonH = summonH,
		pausedW = math.round(h * 0.46),
		pausedH = math.round(h * 0.088),
	}
end

-- The top-right corner (owner, 2026-12-23, after the reference game's): SETTINGS beside the gems, and
-- under them PLAYERS with STATS beside it. ADMIN, for those who have it, is under STATS. `below` is
-- where the PLAYERS and STATS drop-downs start.
function BattleLayout.topRight(layout: HudLayout): {
	settings: HudBox,
	players: HudBox,
	stats: HudBox,
	admin: HudBox,
	below: number,
}
	local gap = cornerGap(layout.viewH)
	local size = layout.cornerSize
	local cornerX = layout.cornerRightX - size
	local gemsY = layout.topY + math.round(layout.viewH * 0.004)
	local rowY = gemsY + layout.gemsH + gap
	local below = rowY + size + gap
	-- Clear of the battle's controls on a narrow screen, where they reach out under the gems.
	local controlsRight = layout.controlsCenterX + layout.controlsW * 0.5
	local free = math.floor(layout.gemsRightX - gap - controlsRight)
	local playersW =
		math.min(layout.gemsW, math.round(layout.viewH * 0.36), math.max(free, math.round(layout.gemsW * 0.6)))
	local adminW = math.round(layout.viewH * 0.17)
	return {
		settings = { x = cornerX, y = gemsY, w = size, h = size },
		players = { x = layout.gemsRightX - playersW, y = rowY, w = playersW, h = size },
		stats = { x = cornerX, y = rowY, w = size, h = size },
		admin = { x = layout.cornerRightX - adminW, y = below, w = adminW, h = math.round(layout.viewH * 0.048) },
		below = below,
	}
end

-- The row under the level box, right of the rail and always short of PAUSE, at most `most` wide: the LEAVE
-- row (BattleHud) in the modes, the playtime bar (PlaytimeBar) in Infinite. On phones and tablets that's
-- narrower than the level box (owner, 2026-12-24: the LEAVE row ran over PAUSE on their phone).
function BattleLayout.underLevel(layout: HudLayout, most: number): HudBox
	local gap = math.max(6, math.round(layout.viewH * 0.012))
	local left = math.max(layout.levelX, layout.railX + layout.tileW + gap)
	local right = layout.controlsCenterX - layout.controlsW * 0.5 - gap
	return {
		x = left,
		y = layout.topY + layout.levelH + gap,
		w = math.clamp(math.floor(right - left), 0, math.round(most)),
		h = layout.controlsH,
	}
end

-- Puts `button` at `box`.
function BattleLayout.put(button: GuiObject, box: HudBox)
	button.Position = UDim2.fromOffset(box.x, box.y)
	button.Size = UDim2.fromOffset(box.w, box.h)
end

return BattleLayout
