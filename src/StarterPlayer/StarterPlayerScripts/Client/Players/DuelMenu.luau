--!strict
-- The same duel plays for both viewers, with their own team on the left.
-- The underlying Infinite view stays mounted and frozen the entire time.
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local F = RS.Features
local Config = require(F.Battle.DuelConfig)
local BattleConfig = require(F.Battle.BattleConfig)
local Stats = require(F.Heroes.HeroStats)
local Heroes = require(F.Heroes.HeroDefinitions)
local PixelCanvas = require(script.Parent.Parent.UI.PixelCanvas)
local Sheets = require(F.Sprites.SpriteSheets)
local Art = require(F.Sprites.HeroArt)
local Icons = require(F.UI.UiIcons)
local Client = script.Parent.Parent
local Sound = require(Client.Audio.SoundPlayer)
local Theme = require(Client.UI.SuperheroTheme)
local Kit = require(Client.UI.MenuKit)
local Fighter = require(Client.Battle.FighterView)
local CardMeters = require(Client.Battle.CardMeters)
local Fx = require(Client.Battle.Effects)
local Remote = RS.Remotes:WaitForChild("Challenge") :: RemoteEvent
local at = UDim2.fromScale
local C, P = Theme.COLORS, Theme.PALETTES
local mint = Color3.fromRGB(102, 255, 170)
local coral = Color3.fromRGB(255, 98, 118)
local Duel = {}
local function text(
	parent: Instance,
	name: string,
	value: string,
	color: Color3,
	x: number,
	y: number,
	w: number,
	h: number
)
	return Theme.text(name, value, color, at(x, y), at(w, h), parent, { zIndex = 9, strokeThickness = 2 })
end
local function button(
	parent: Instance,
	name: string,
	value: string,
	palette: Theme.ButtonPalette,
	x: number,
	y: number,
	w: number,
	h: number,
	fn: () -> ()
)
	local b = Theme.arcadeButton({
		name = name,
		text = value,
		palette = palette,
		position = at(x, y),
		size = at(w, h),
		parent = parent,
		zIndex = 12,
	})
	b.root.Activated:Connect(fn)
	return b
end
local function plate(parent: Instance, name: string, x: number, y: number, w: number, h: number, gold: boolean)
	local frame = Kit.frame(name, C.White, at(x, y), at(w, h), parent)
	frame.ZIndex = 7
	Theme.gradient(frame, C.PlateTop, C.PlateBottom, 90)
	Theme.cardBevel(frame, if gold then Icons.Slices.Raid.Gold else Icons.Slices.Raid.Steel, 7, 0.42)
	return frame
end
local function meter(parent: Frame, color: Color3, y: number, height: number)
	return Theme.meter({
		name = "Health",
		position = at(0.04, y),
		size = at(0.92, height),
		parent = parent,
		fillLight = color,
		fillMain = color:Lerp(C.Ink, 0.36),
		zIndex = 8,
	})
end
local function portrait(parent: Frame, hero: any, x: number, y: number, w: number, h: number)
	local card = Kit.frame("Hero", C.White, at(x, y), at(w, h), parent)
	card.ZIndex = 8
	Theme.gradient(card, C.PlateTop, C.Ink, 90)
	local rim = Theme.cardBevel(card, Icons.Slices.Raid.Steel, 9, 0.32)
	Theme.rarityTrim(rim, Heroes[hero.defId].rarity)
	local image = Kit.portrait("Portrait", at(0.065, 0.055), at(0.87, 0.86), card, false)
	local art = Art.of(hero.defId, hero.ascended)
	image.Image = if art then art.icon.image else ""
	image.ZIndex = 8
	return card, image
end
-- Two rows leave room for both full values even on a four-hero team.
-- The front slot stays closest to the middle for each side.
local function duelCard(hud: Frame, hero: any, mine: boolean)
	local col = (hero.slot - 1) % 2
	local row = math.floor((hero.slot - 1) / 2)
	local x = if mine then 0.216 - col * 0.204 else 0.586 + col * 0.204
	local card, image = portrait(hud, hero, x, 0.819 + row * 0.088, 0.198, 0.083)
	card.Name = "Hero" .. hero.id
	image.Position = at(0.018, 0.064)
	image.Size = at(0.21, 0.872)
	local function bar(name: string, y: number, energy: boolean)
		local made = Theme.meter({
			name = name,
			parent = card,
			position = at(0.245, y),
			size = at(0.729, 0.375),
			fillLight = if energy then C.CyanLight else C.EmeraldLight,
			fillMain = if energy then C.Cyan else C.Emerald,
			text = "",
			zIndex = 10,
		})
		CardMeters.finish(made, energy)
		if made.label then
			made.label.Position = at(0.025, 0.075)
			made.label.Size = at(0.95, 0.8)
		end
		return made
	end
	local hp = bar("Hp", 0.09, false)
	local ult = bar("Energy", 0.535, true)
	CardMeters.health(hp, hero.hp, hero.maxHp)
	CardMeters.ultimate(ult, hero.energy, "Duel", true)
	return { hp = hp, ult = ult, image = image, mine = mine }
end

local function group(parent: Frame, name: string, level: number)
	local layer = Kit.frame(name, C.Ink, at(0, 0), at(1, 1), parent)
	layer.BackgroundTransparency = 1
	layer.ZIndex = level
	return layer
end
local function clock(seconds: number)
	return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function arena(root: Frame, data: any, forfeit: () -> ())
	local fighters = group(root, "Fighters", 3)
	local effects = group(root, "Effects", 4)
	local hud = group(root, "Score", 6)
	local views: { [number]: Fighter.FighterView } = {}
	local cards = {}
	local teams = {}
	for i = 1, 2 do
		local mine = i == 1
		local color = if mine then mint else coral
		local top = plate(hud, "Team", if mine then 0.045 else 0.559, 0.052, 0.396, 0.118, false)
		local name = if mine then "YOU" else "@" .. data.name
		text(top, "Name", name, C.White, 0.035, 0.092, 0.60, 0.34)
		local count = text(top, "Survivors", "", color, 0.66, 0.12, 0.30, 0.27)
		local fill = meter(top, color, 0.525, 0.34)
		local hp = text(top, "Health", "", C.White, 0.06, 0.55, 0.88, 0.26)
		local function update(stats)
			count.Text = `{stats.alive}/{stats.count} ALIVE`
			hp.Text = Kit.withCommas(math.floor(stats.hp)) .. " / " .. Kit.withCommas(math.floor(stats.total))
			fill.setValue(stats.hp / stats.total, 0.12)
		end
		teams[i] = update
	end
	local middle = plate(hud, "Versus", 0.449, 0.04, 0.102, 0.142, true)
	text(middle, "VS", "VS", C.GoldLight, 0.08, 0.08, 0.84, 0.42)
	local time = text(middle, "Clock", clock(Config.RoundSeconds), C.White, 0.08, 0.57, 0.84, 0.27)
	local ask = button(hud, "Concede", "FORFEIT", P.Leave, 0.434, 0.901, 0.132, 0.066, forfeit)
	text(hud, "Mode", "AUTO DUEL", C.GoldLight, 0.424, 0.847, 0.152, 0.036)
	local initial = { { hp = 0, total = 0, count = 0 }, { hp = 0, total = 0, count = 0 } }
	for i, hero in data.roster do
		local mine = (i <= data.split) == data.first
		local team = initial[if mine then 1 else 2]
		team.count += 1
		team.hp += hero.hp
		team.total += hero.maxHp
		if not mine then
			hero.x = BattleConfig.ARENA_WIDTH - hero.x
		end
		local view = Fighter.create(hero, fighters, false, not mine)
		views[hero.id] = view
		cards[hero.id] = duelCard(hud, hero, mine)
	end
	for i, s in initial do
		teams[i]({ alive = s.count, count = s.count, hp = s.hp, total = s.total })
	end
	Fx.banner(effects, "DUEL", C.GoldLight, "YOU  VS  @" .. data.name, 0.34)
	local function position(id: number, x: number)
		return if cards[id].mine then x else BattleConfig.ARENA_WIDTH - x
	end
	local function hit(event: any, target: Fighter.FighterView)
		local source = views[event.source]
		local big = event.ultimate or event.crit
		local center = Fighter.center(target)
		if source and not event.status and not event.pet then
			Fighter.attack(source, 0.25)
			local shot = source.info.ranged and Heroes[source.info.defId].attackEffect == "Projectile"
			local art = Fighter.effect(source, if event.ultimate then 1.65 else 1)
			if not event.passive then
				Sound.playBasicAttack(source.info.defId, shot, 1)
			end
			if art and shot then
				Fx.imageProjectile(effects, art.image, art.size, Fighter.center(source), center, 0.12, function()
					if not effects.Parent then
						return
					end
					local impact = Fighter.hitEffect(source)
					if impact then
						Fx.strike(
							effects,
							impact.image,
							impact.size,
							center,
							if cards[event.source].mine then 1 else -1,
							0.18
						)
					end
				end)
			elseif art then
				Fx.strike(effects, art.image, art.size, center, if cards[event.source].mine then 1 else -1, 0.21)
			end
		end
		Fighter.takeHit(target, event.hp)
		Fighter.hitStop(target, 0.045, true)
		Fx.number(
			effects,
			center,
			Kit.withCommas(event.damage),
			if big then C.GoldLight elseif cards[event.target].mine then coral else C.White,
			big
		)
	end
	local function event(e: any)
		local view = views[e.id or e.target]
		if e.kind == "PetSkill" then
			Sound.playPetSkill(e.pet)
		end
		if not view then
			return
		end
		local id = view.info.id
		local card = cards[id]
		if e.kind == "Move" then
			Fighter.moveTo(view, position(id, e.x), 1 / BattleConfig.TICK_RATE, e.toward, views[e.toward], e.closeness)
		elseif e.kind == "Hit" then
			hit(e, view)
			CardMeters.health(card.hp, e.hp, view.info.maxHp, 0.10)
		elseif e.kind == "Death" then
			Fighter.die(view)
			data.roster[id].fallen = true
			card.image.ImageColor3 = Color3.fromRGB(70, 70, 80)
			CardMeters.health(card.hp, 0, view.info.maxHp)
			CardMeters.ultimate(card.ult, 0, "Duel", true)
		elseif e.kind == "Heal" then
			if e.revived then
				Fighter.revive(view, position(id, e.x), e.hp)
				data.roster[id].fallen = nil
				card.image.ImageColor3 = C.White
				CardMeters.ultimate(card.ult, view.info.energy, "Duel", true)
			else
				Fighter.heal(view, e.hp)
			end
			CardMeters.health(card.hp, e.hp, view.info.maxHp, 0.10)
		elseif e.kind == "Energy" then
			Fighter.setEnergy(view, e.energy)
			if view.alive then
				CardMeters.ultimate(card.ult, e.energy, "Duel")
			end
		elseif e.kind == "Status" then
			Fighter.setStatus(view, e.effect, e.active)
			if e.effect == "Shield" then
				Fighter.setShield(view, e.active, nil)
			end
		elseif e.kind == "Giant" then
			Fighter.setGiant(view, e.active)
		elseif e.kind == "Miss" then
			Fx.number(effects, Fighter.center(view), "MISS", C.White, false)
		elseif e.kind == "UltimateStart" then
			local ult = Stats.ultimateOf(view.info.defId, view.info.ascended)
			Fighter.ultimatePose(view, BattleConfig.ULTIMATE_PAUSE + 0.35)
			Sound.playUltimateCast(ult.kind)
			Fx.banner(
				effects,
				string.upper(ult.name),
				if card.mine then mint else coral,
				string.upper(Stats.displayName(view.info.defId, view.info.ascended)),
				0.316
			)
		elseif e.kind == "Ultimate" then
			Fx.shockwave(effects, Fighter.center(view), if card.mine then mint else coral, 0)
		end
	end
	return {
		update = function(packet)
			time.Text = clock(packet.remaining)
			teams[1](if data.first then packet.left else packet.right)
			teams[2](if data.first then packet.right else packet.left)
			for _, e in packet.events do
				event(e)
			end
		end,
		animate = function()
			local now = os.clock()
			for _, view in views do
				Fighter.animate(view, now)
			end
		end,
		finished = function()
			ask.root.Visible = false
		end,
	}
end

local function modal(parent: Frame, name: string, title: string, size: UDim2)
	local m = Theme.modal({ parent = parent, name = name, title = title, size = size })
	m.shade.ZIndex = 70
	Theme.cardBevel(m.panel.root, Icons.Slices.Raid.Gold, 8, 0.8)
	return m
end
local function summary(body: Frame, data: any, result: any, back: () -> ())
	local win = result.outcome == "VICTORY"
	local color = if win then mint elseif result.outcome == "DRAW" then C.GoldLight else coral
	text(body, "Outcome", result.outcome, color, 0.065, 0.065, 0.87, 0.157)
	text(body, "Reason", result.reason .. "   •   " .. clock(result.seconds), C.GoldLight, 0.05, 0.255, 0.9, 0.061)
	for i, stats in { result.mine, result.theirs } do
		local mine = i == 1
		local panel = plate(body, "Team", if mine then 0.018 else 0.512, 0.365, 0.47, 0.384, false)
		local teamColor = if mine then mint else coral
		text(panel, "Player", if mine then "YOU" else "@" .. data.name, teamColor, 0.045, 0.065, 0.91, 0.184)
		local j = 0
		for index, hero in data.roster do
			if ((index <= data.split) == data.first) == mine then
				local x = 0.5 - 0.11 * stats.count + 0.22 * j
				local _, img = portrait(panel, hero, x, 0.292, 0.205, 0.455)
				if hero.fallen then
					img.ImageColor3 = Color3.fromRGB(78, 78, 94)
				end
				j += 1
			end
		end
		local fill = meter(panel, teamColor, 0.79, 0.14)
		fill.setValue(stats.hp / stats.total)
		text(panel, "HP", string.format("%.1f%% HP", 100 * stats.hp / stats.total), C.White, 0.14, 0.787, 0.72, 0.135)
	end
	button(body, "Continue", "BACK TO INFINITE", P.Summon, 0.205, 0.812, 0.59, 0.146, back)
	Sound.play(
		if win then "battle_boss_defeat" elseif result.outcome == "DRAW" then "ui_modal_open" else "battle_defeat"
	)
end

function Duel.request(userId: number)
	Sound.play("ui_click")
	Remote:FireServer("Request", userId)
end
function Duel.create(parent: Frame, onStart: () -> ())
	local prompt = modal(parent, "ChallengePrompt", "CHALLENGE", at(0.49, 0.39))
	local result = modal(parent, "DuelResult", "DUEL RESULT", at(0.588, 0.62))
	local note = text(parent, "DuelNotice", "", C.GoldLight, 0.135, 0.12, 0.73, 0.065)
	note.ZIndex = 75
	note.BackgroundColor3 = C.Ink
	note.BackgroundTransparency = 0.04
	note.Visible = false
	local stamp = 0
	local function notify(message: string)
		stamp += 1
		local n = stamp
		note.Visible = true
		note.Text = message
		task.delay(3, function()
			if n == stamp then
				note.Visible = false
			end
		end)
	end
	local shade = Kit.blankButton("DuelBackdrop", C.Ink, at(-1, -1), at(3, 3), parent)
	shade.ZIndex = 65
	shade.Visible = false
	local stage = Kit.frame("InfiniteDuel", C.Ink, at(1 / 3, 1 / 3), at(1 / 3, 1 / 3), shade)
	stage.BackgroundTransparency = 1
	stage.ZIndex = 2
	stage.ClipsDescendants = true
	local bg = Kit.portrait("Infinite", at(0.5, 0.5), at(1 / 3, 1 / 3), shade, false)
	bg.AnchorPoint = Vector2.new(0.5, 0.5)
	bg.Image = Sheets.backgrounds.Infinite.image
	bg.ScaleType = Enum.ScaleType.Stretch
	PixelCanvas.onViewportScaleChanged(parent.Parent :: Frame, function(x, y)
		bg.Size = at(x / 3, y / 3)
	end)
	local data: any = nil
	local scene: any = nil
	local remaining: TextLabel? = nil
	local function send(action: string)
		if data then
			Remote:FireServer(action, data.id)
		end
	end
	local function back()
		send("Return")
	end
	local function cancel()
		if scene then
			prompt.shade.Visible = false
		else
			send("Cancel")
		end
	end
	local function ask()
		if not scene or result.shade.Visible then
			return
		end
		local body = prompt.content
		body:ClearAllChildren()
		prompt.titleLabel.Text = "FORFEIT?"
		text(body, "Warning", "LEAVING COUNTS AS A DEFEAT", coral, 0.06, 0.24, 0.88, 0.14)
		button(body, "Forfeit", "FORFEIT", P.Leave, 0.042, 0.62, 0.43, 0.236, function()
			send("Forfeit")
		end)
		button(body, "Stay", "STAY", P.AutoOn, 0.528, 0.62, 0.43, 0.236, cancel)
		prompt.shade.Visible = true
	end
	local function invite()
		local body = prompt.content
		body:ClearAllChildren()
		prompt.titleLabel.Text = "CHALLENGE"
		text(
			body,
			"Action",
			if data.sent then "WAITING FOR" else "DUEL REQUEST FROM",
			C.GoldLight,
			0.055,
			0.10,
			0.89,
			0.103
		)
		text(body, "Player", string.upper(data.display), C.White, 0.04, 0.235, 0.92, 0.16)
		text(body, "Handle", "@" .. data.name, C.CyanLight, 0.045, 0.43, 0.91, 0.09)
		text(body, "Rule", "INFINITE MAP  •  AUTO BATTLE", C.White, 0.05, 0.563, 0.90, 0.079)
		remaining = text(body, "Time", "", C.White, 0.825, 0.105, 0.15, 0.082)
		if data.sent then
			button(body, "Cancel", "CANCEL", P.Leave, 0.26, 0.735, 0.48, 0.2, cancel)
		else
			button(body, "Decline", "DECLINE", P.Leave, 0.035, 0.735, 0.435, 0.2, cancel)
			button(body, "Accept", "ACCEPT", P.AutoOn, 0.53, 0.735, 0.435, 0.2, function()
				send("Accept")
			end)
		end
		Sound.play("ui_modal_open")
		prompt.shade.Visible = true
	end
	prompt.closeButton.root.Activated:Connect(cancel)
	result.closeButton.root.Activated:Connect(back)
	local frames = Run.RenderStepped:Connect(function()
		if scene then
			scene.animate()
		elseif remaining and data then
			remaining.Text = clock(math.max(0, math.ceil(data.expires - workspace:GetServerTimeNow())))
		end
	end)
	local events = Remote.OnClientEvent:Connect(function(kind: string, value: any)
		if kind == "Notice" then
			notify(value)
		elseif kind == "Invite" then
			note.Visible = false
			data = value
			invite()
		elseif kind == "Start" then
			onStart()
			remaining = nil
			data = value
			prompt.shade.Visible = false
			shade.Visible = true
			scene = arena(stage, data, ask)
		elseif data and value.id == data.id then
			if kind == "Step" and scene then
				scene.update(value)
			elseif kind == "Result" and scene then
				scene.finished()
				prompt.shade.Visible = false
				result.content:ClearAllChildren()
				summary(result.content, data, value, back)
				result.shade.Visible = true
			elseif kind == "Close" then
				prompt.shade.Visible = false
				result.shade.Visible = false
				shade.Visible = false
				stage:ClearAllChildren()
				scene, data, remaining = nil, nil, nil
				if value.message then
					notify(value.message)
				end
			end
		end
	end)
	parent.Destroying:Connect(function()
		events:Disconnect()
		frames:Disconnect()
	end)
end
return Duel
