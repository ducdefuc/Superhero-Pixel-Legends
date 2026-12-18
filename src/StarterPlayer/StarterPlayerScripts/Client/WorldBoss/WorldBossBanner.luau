--!strict
-- Worldwide World Boss HUD notifications:
-- 1) Persistent top-center banner while a World Boss is alive:
--      "[BossIcon]  GALAXUS IS ALIVE FOR 3:42:10   [PLAY NOW]  (CLICK TO HIDE)"
--    Clicking PLAY NOW opens the World Boss menu; clicking the banner hides it for this boss window.
-- 2) Worldwide end-of-boss alert when the boss dies or escapes:
--      "[BagIcon]   GALAXUS DIED! / GALAXUS ESCAPED! — CHECK IF YOU RECEIVED ANY LOOT   [OPEN BAG]"

local TweenService = game:GetService("TweenService")
local Features = game:GetService("ReplicatedStorage").Features

local Theme = require(script.Parent.Parent.UI.SuperheroTheme)
local Sound = require(script.Parent.Parent.Audio.SoundPlayer)
local Icons = require(Features.UI.UiIcons)
local Bosses = require(Features.WorldBoss.WorldBossDefinitions)
local Sheets = require(Features.Sprites.SpriteSheets)

local C, P = Theme.COLORS, Theme.PALETTES
local scale = UDim2.fromScale
local left = Enum.TextXAlignment.Left

export type Payload = {
	window: number,
	boss: string,
	open: boolean,
	fell: boolean,
	escapesAt: number?,
	endsAt: number,
	now: number,
	announce: ("died" | "escaped")?,
}

export type Callbacks = {
	onPlay: () -> (),
	onBag: () -> (),
}

export type Banner = {
	update: (payload: Payload) -> (),
	setSuppressed: (suppressed: boolean) -> (),
	setBossBarVisible: (visible: boolean) -> (),
}

type BossStyle = {
	accent: Color3,
	light: Color3,
	deep: Color3,
}

local BOSS_STYLES: { [string]: BossStyle } = {
	Galaxus = {
		accent = Color3.fromRGB(208, 68, 255),
		light = Color3.fromRGB(246, 152, 255),
		deep = Color3.fromRGB(68, 18, 110),
	},
	Infinity = {
		accent = Color3.fromRGB(56, 196, 255),
		light = Color3.fromRGB(152, 240, 255),
		deep = Color3.fromRGB(16, 56, 122),
	},
	TheAboveAll = {
		accent = Color3.fromRGB(255, 206, 54),
		light = Color3.fromRGB(255, 244, 168),
		deep = Color3.fromRGB(124, 74, 12),
	},
}

local PLAY_PALETTE: Theme.ButtonPalette = {
	top = Color3.fromRGB(246, 86, 98),
	mid = C.Crimson,
	deep = C.CrimsonDeep,
	text = C.White,
}

local ALERT_DURATION = 9.0
local LIVE_Y_NORMAL = 0.212
local LIVE_Y_BELOW_BOSS = 0.296

local WorldBossBanner = {}

local function formatClock(seconds: number): string
	local n = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d:%02d", n // 3600, n // 60 % 60, n % 60)
end

local function styleFor(bossId: string): BossStyle
	return BOSS_STYLES[bossId] or BOSS_STYLES.Galaxus
end

function WorldBossBanner.create(hudLayer: Frame, alertLayer: Frame, callbacks: Callbacks): Banner
	-- =========================================================================
	-- 1) PERSISTENT LIVE BOSS BANNER (on hudLayer — naturally sits under menus)
	-- =========================================================================
	local liveBtn = Instance.new("TextButton")
	liveBtn.Name = "WorldBossLiveBanner"
	liveBtn.Text = ""
	liveBtn.AutoButtonColor = false
	liveBtn.AnchorPoint = Vector2.new(0.5, 0)
	liveBtn.Position = scale(0.5, LIVE_Y_NORMAL)
	liveBtn.Size = scale(0.47, 0.078)
	liveBtn.BackgroundColor3 = C.NavyBottom
	liveBtn.BorderSizePixel = 0
	liveBtn.Visible = false
	liveBtn.ZIndex = 7
	liveBtn.Parent = hudLayer
	Theme.corner(liveBtn, 5)
	local liveGrad = Theme.gradient(liveBtn, C.NavyTop, C.NavyBottom, 0)
	local liveStroke = Theme.stroke(liveBtn, C.Gold, 2.2)

	-- Subtle glowing left accent bar
	local accentBar = Instance.new("Frame")
	accentBar.Name = "Accent"
	accentBar.BackgroundColor3 = C.Gold
	accentBar.BorderSizePixel = 0
	accentBar.Position = UDim2.fromOffset(0, 0)
	accentBar.Size = scale(0.012, 1)
	accentBar.ZIndex = 8
	accentBar.Parent = liveBtn
	Theme.corner(accentBar, 4)

	-- Borderless pixel portrait icon of the active World Boss
	local bossIcon = Theme.icon("BossIcon", "", scale(0.022, 0.5), scale(0.105, 0.88), liveBtn, true)
	bossIcon.AnchorPoint = Vector2.new(0, 0.5)
	bossIcon.ZIndex = 8

	-- Main live countdown line: "(BOSS) IS ALIVE FOR (TIME)"
	local liveText = Theme.text("LiveText", "", C.White, scale(0.132, 0.08), scale(0.625, 0.54), liveBtn, {
		align = left,
		strokeThickness = 1.8,
		zIndex = 8,
	})
	-- Subtle dismiss hint: "CLICK TO HIDE"
	Theme.text("HideHint", "CLICK TO HIDE", C.Muted, scale(0.132, 0.62), scale(0.50, 0.30), liveBtn, {
		align = left,
		strokeThickness = 1.1,
		zIndex = 8,
	})

	-- Vibrant PLAY NOW CTA button on the right
	local playBtn = Theme.arcadeButton({
		name = "PlayNow",
		text = "PLAY NOW",
		position = scale(0.768, 0.14),
		size = scale(0.214, 0.72),
		parent = liveBtn,
		palette = PLAY_PALETTE,
		zIndex = 9,
	})

	-- =========================================================================
	-- 2) WORLDWIDE BOSS ENDED ALERT (on alertLayer — the HUD, so it sits under menus too)
	-- =========================================================================
	local alertBtn = Instance.new("TextButton")
	alertBtn.Name = "WorldBossEndAlert"
	alertBtn.Text = ""
	alertBtn.AutoButtonColor = false
	alertBtn.AnchorPoint = Vector2.new(0.5, 0)
	alertBtn.Position = scale(0.5, LIVE_Y_NORMAL)
	alertBtn.Size = scale(0.50, 0.096)
	alertBtn.BackgroundColor3 = C.NavyBottom
	alertBtn.BorderSizePixel = 0
	alertBtn.Visible = false
	alertBtn.ZIndex = 22
	alertBtn.Parent = alertLayer
	Theme.corner(alertBtn, 5)
	local alertGrad = Theme.gradient(alertBtn, C.PlateTop, C.NavyBottom, 0)
	local alertStroke = Theme.stroke(alertBtn, C.Gold, 2.6)

	local alertAccent = Instance.new("Frame")
	alertAccent.Name = "Accent"
	alertAccent.BackgroundColor3 = C.Gold
	alertAccent.BorderSizePixel = 0
	alertAccent.Size = scale(0.012, 1)
	alertAccent.ZIndex = 23
	alertAccent.Parent = alertBtn
	Theme.corner(alertAccent, 4)

	local alertIcon = Theme.icon("BagIcon", Icons.Bag, scale(0.025, 0.5), scale(0.13, 0.84), alertBtn, true)
	alertIcon.AnchorPoint = Vector2.new(0, 0.5)
	alertIcon.ZIndex = 23

	local alertTitle = Theme.text("Title", "", C.GoldLight, scale(0.165, 0.10), scale(0.575, 0.44), alertBtn, {
		align = left,
		strokeThickness = 2.2,
		zIndex = 23,
	})
	local alertSub = Theme.text(
		"Subtitle",
		"CHECK IF YOU RECEIVED ANY LOOT",
		C.OffWhite,
		scale(0.165, 0.54),
		scale(0.575, 0.34),
		alertBtn,
		{
			align = left,
			strokeThickness = 1.4,
			zIndex = 23,
		}
	)

	local bagBtn = Theme.arcadeButton({
		name = "OpenBag",
		text = "OPEN BAG",
		position = scale(0.755, 0.17),
		size = scale(0.225, 0.66),
		parent = alertBtn,
		palette = P.AutoOn,
		zIndex = 24,
	})

	-- =========================================================================
	-- STATE & LIVE TICKING
	-- =========================================================================
	local current: Payload? = nil
	local receivedAt = 0
	local hiddenWindow: number? = nil
	local announcedWindow: number? = nil
	local suppressed = false
	local bossBarVisible = false
	local alertSerial = 0

	local function targetLiveY(): number
		return if bossBarVisible then LIVE_Y_BELOW_BOSS else LIVE_Y_NORMAL
	end

	local function dismissAlert()
		alertSerial += 1
		alertBtn.Visible = false
	end

	local function showAlert(bossId: string, died: boolean)
		local boss = Bosses.byId[bossId]
		if not boss then
			return
		end
		alertSerial += 1
		local mySerial = alertSerial

		local bossName = string.upper(boss.name)
		local border = if died then C.Gold else C.Crimson
		local topColor = if died then Color3.fromRGB(66, 48, 16) else Color3.fromRGB(68, 22, 32)
		alertStroke.Color = border
		alertAccent.BackgroundColor3 = border
		alertGrad.Color = ColorSequence.new(topColor, C.NavyBottom)
		alertIcon.Image = Icons.WorldBossBags[boss.bag] or Icons.Bag
		alertTitle.Text = if died then `{bossName} DIED!` else `{bossName} ESCAPED!`
		alertTitle.TextColor3 = if died then C.GoldLight else C.AmberLight
		alertSub.Text = "CHECK IF YOU RECEIVED ANY LOOT"

		alertBtn.Position = scale(0.5, LIVE_Y_NORMAL - 0.05)
		alertBtn.Visible = true
		TweenService:Create(alertBtn, TweenInfo.new(0.28, Enum.EasingStyle.Back), {
			Position = scale(0.5, targetLiveY()),
		}):Play()
		Sound.play(if died then "prog_gems_clink" else "ui_click")

		task.delay(ALERT_DURATION, function()
			if alertSerial == mySerial then
				alertBtn.Visible = false
			end
		end)
	end

	local function refreshLive()
		local p = current
		if not p then
			liveBtn.Visible = false
			return
		end
		local deadline = p.escapesAt or p.endsAt
		local remaining = deadline - (p.now + (os.clock() - receivedAt))
		local alive = p.open and not p.fell and remaining > 0
		if not alive then
			if announcedWindow ~= p.window then
				announcedWindow = p.window
				showAlert(p.boss, p.fell)
			end
			liveBtn.Visible = false
			return
		end

		if suppressed or hiddenWindow == p.window then
			liveBtn.Visible = false
			return
		end

		local boss = Bosses.byId[p.boss]
		if not boss then
			liveBtn.Visible = false
			return
		end
		liveText.Text = `{string.upper(boss.name)} IS ALIVE FOR {formatClock(remaining)}`
		liveBtn.Visible = true
	end

	-- Clicking the banner body hides it for this boss window; PLAY NOW opens the World Boss menu
	liveBtn.Activated:Connect(function()
		Sound.play("ui_click")
		if current then
			hiddenWindow = current.window
		end
		liveBtn.Visible = false
	end)
	playBtn.root.Activated:Connect(function()
		Sound.play("ui_click")
		callbacks.onPlay()
	end)

	-- Clicking the end alert dismisses it; OPEN BAG opens the Bag menu and dismisses it
	alertBtn.Activated:Connect(function()
		Sound.play("ui_click")
		dismissAlert()
	end)
	bagBtn.root.Activated:Connect(function()
		Sound.play("ui_click")
		dismissAlert()
		callbacks.onBag()
	end)

	task.spawn(function()
		while liveBtn.Parent do
			if current then
				refreshLive()
			end
			task.wait(0.5)
		end
	end)

	return {
		update = function(payload: Payload)
			local prev = current
			local switched = prev == nil or prev.window ~= payload.window or prev.boss ~= payload.boss
			current = payload
			receivedAt = os.clock()

			local boss = Bosses.byId[payload.boss]
			if boss and switched then
				local st = styleFor(boss.id)
				liveStroke.Color = st.accent
				accentBar.BackgroundColor3 = st.accent
				liveGrad.Color = ColorSequence.new(st.deep:Lerp(C.NavyTop, 0.5), C.NavyBottom)
				liveText.TextColor3 = st.light:Lerp(C.White, 0.35)
				local iconInfo = Sheets.enemies[boss.id] and Sheets.enemies[boss.id].icon
				bossIcon.Image = if iconInfo then iconInfo.image else ""
			end

			if payload.announce == "died" or payload.announce == "escaped" then
				announcedWindow = payload.window
				showAlert(payload.boss, payload.announce == "died")
			elseif prev and prev.window == payload.window and prev.open and not payload.open then
				announcedWindow = payload.window
				showAlert(payload.boss, payload.fell)
			end

			refreshLive()
		end,
		setSuppressed = function(value: boolean)
			suppressed = value
			refreshLive()
		end,
		setBossBarVisible = function(visible: boolean)
			if bossBarVisible == visible then
				return
			end
			bossBarVisible = visible
			TweenService:Create(liveBtn, TweenInfo.new(0.18, Enum.EasingStyle.Quad), {
				Position = scale(0.5, targetLiveY()),
			}):Play()
		end,
	}
end

return WorldBossBanner
