--!strict
-- Right-side FREE HERO reward. A like is self-reported. Only the server can confirm
-- group membership, roll the reward and write the receipt. The login calendar's heroes open in the same gift.
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Scene = require(script.Parent.Parent.Heroes.AscendScene)
local Config = require(ReplicatedStorage.Features.Rewards.RewardsConfig)
local SummonTypes = require(ReplicatedStorage.Features.Summon.SummonTypes)
local Icons = require(ReplicatedStorage.Features.UI.UiIcons)
local BattleLayout = require(script.Parent.BattleLayout)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)
local Sound = require(script.Parent.Parent.Audio.SoundPlayer)
local Kit = require(script.Parent.Parent.More.MoreKit)

local C = Theme.COLORS
local at = UDim2.fromScale
local LoyaltyReward = {}

export type Controller = {
	close: () -> (),
	setClaim: (string?) -> (),
	-- A limited event's button is there (LimitedButton): this one goes further down with ROUTINES (RoutinesButton).
	setLowered: (boolean) -> (),
	-- The New Year event's button has this one's place (NewYearButton): this one goes left of LIMITED EVENT!.
	setBeside: (boolean) -> (),
}

local function label(parent: Instance, name: string, str: string, tint: Color3, p: UDim2, s: UDim2, left: boolean?)
	return Theme.text(name, str, tint, p, s, parent, {
		strokeThickness = 1.6,
		zIndex = 10,
		align = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center,
	})
end

local function icon(parent: Instance, name: string, src: string, x: number, y: number, w: number, h: number, z: number)
	local img = Theme.icon(name, src, at(x, y), at(w, h), parent, false)
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.ZIndex = z
	return img
end

local function meter(parent: Instance, p: UDim2, s: UDim2)
	local bar = Theme.meter({
		name = "Progress",
		parent = parent,
		position = p,
		size = s,
		text = "0/2",
		fillLight = C.GoldLight,
		fillMain = C.Amber,
		zIndex = 12,
	})
	-- A recessed, striped track with the step count on its own metal plate.
	bar.track.ClipsDescendants = false
	bar.track.BackgroundColor3 = C.White
	Theme.triGradient(bar.track, C.Ink, C.SteelDeep, C.Inset)
	local stripes = Kit.frame("Stripes", at(0, 0), at(1, 1), bar.track, 3)
	stripes.ClipsDescendants = true
	for i = 0, 16 do
		local stripe = Kit.frame("Stripe", at(i / 16, 0.5), at(0.42 / 16, 1.8), stripes)
		stripe.AnchorPoint = Vector2.new(0.5, 0.5)
		stripe.Rotation = 26
		stripe.BackgroundColor3 = C.Ink
		stripe.BackgroundTransparency = 0.8
	end
	local border = Theme.cardBevel(bar.track, Icons.Slices.Raid.Steel, 4, 0.36)
	local plate = Kit.frame("Counter", at(0.5, 0.5), at(0.205, 1.12), bar.track, 5)
	plate.AnchorPoint = Vector2.new(0.5, 0.5)
	plate.BackgroundTransparency = 0
	plate.BackgroundColor3 = C.White
	Theme.triGradient(plate, C.PlateTop, C.Inset, C.Ink)
	Theme.cardBevel(plate, Icons.Slices.Raid.Gold, 1, 0.36)
	local counter = bar.label :: TextLabel
	counter.ZIndex = 6
	counter.Size = at(plate.Size.X.Scale * 0.82, 0.7)
	counter.AnchorPoint = Vector2.new(0.5, 0.5)
	counter.Position = at(0.5, 0.5)
	local previous = -1
	return function(n: number)
		if previous == n then
			return
		end
		previous = n
		counter.Text = n .. "/2"
		counter.TextColor3 = if n == 2 then C.EmeraldLight elseif n == 1 then C.GoldLight else C.White
		border.Image = if n == 1 then Icons.Slices.Raid.Gold else Icons.Slices.Raid.Steel
		border.ImageColor3 = if n == 2 then C.EmeraldLight else C.White
		if n == 2 then
			bar.setFillColor(C.EmeraldLight, C.Emerald)
		else
			bar.setFillColor(C.GoldLight, C.Amber)
		end
		bar.setValue(n / 2, if n == 0 then nil else 0.38)
	end
end

local function pulse(target: Instance, seconds: number, properties: { [string]: any })
	return TweenService:Create(
		target,
		TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		properties
	)
end

local function shine(parent: Instance, x: number, y: number, diameter: number)
	local glow = icon(parent, "Glow", "rbxasset://textures/glow.png", x, y, diameter, diameter, 2)
	glow.ResampleMode = Enum.ResamplerMode.Default
	glow.ImageColor3 = C.Amber
	glow.ImageTransparency = 0.32
	local rays = icon(parent, "Rays", Icons.Pets.Sunburst, x, y, diameter * 0.78, diameter * 0.78, 3)
	rays.ImageColor3 = C.GoldLight
	rays.ImageTransparency = 0.53
	local spin = TweenService:Create(
		rays,
		TweenInfo.new(24, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
		{ Rotation = 360 }
	)
	local light = pulse(glow, 0.85, { ImageTransparency = 0 })
	local twinkle = pulse(rays, 0.85, { ImageTransparency = 0.18 })
	return function(on: boolean)
		for _, tween in { spin, light, twinkle } do
			if on then
				tween:Play()
			else
				tween:Pause()
			end
		end
	end
end

-- 20% smaller than RECRUIT (BattleLayout.SIDE_SCALE), over it and under ROUTINES (RoutinesButton). While a limited
-- event's button is there, both are further down. While NEW YEAR is under ROUTINES, it's beside the column instead.
local HEIGHT = 0.16 * BattleLayout.SIDE_SCALE
local PLACE, LOW_PLACE, BESIDE_PLACE = at(0.99, 0.487), at(0.99, 0.662), at(0.895, 0.337)
local function shortcut(hud: Frame)
	local button = Instance.new("TextButton")
	button.Name = "FreeHero"
	button.BackgroundTransparency = 1
	button.Text = ""
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.SizeConstraint = Enum.SizeConstraint.RelativeYY
	button.Size = at(BattleLayout.SIDE_WIDTH, HEIGHT)
	button.Position = PLACE
	button.ZIndex = 5
	button.Visible = false
	button.Parent = hud

	local art = Kit.frame("Art", at(0.5, 0.36), at(1, 1), button, 1)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.SizeConstraint = Enum.SizeConstraint.RelativeYY
	art.Size = at(BattleLayout.SIDE_PICTURE / HEIGHT, BattleLayout.SIDE_PICTURE / HEIGHT)
	local illuminate = shine(art, 0.5, 0.5, 2.9)
	local halo = icon(art, "Highlight", "rbxasset://textures/particles/sparkles_main.dds", 0.5, 0.5, 2.8, 2.8, 4)
	halo.ResampleMode = Enum.ResamplerMode.Default
	halo.ImageColor3 = C.Gold
	local flare = pulse(halo, 0.85, { Size = at(3.9, 3.9) })
	local glint = icon(art, "Glint", Icons.Spark, 0.96, 0, 0.17, 0.17, 7)
	local twinkle = pulse(glint, 0.71, { Size = at(0.36, 0.36) })
	-- The picture has a margin of its own, so its box is a little bigger.
	local gift = icon(art, "Gift", Icons.MoreMenu.Rewards, 0.5, 0.54, 1.1, 1.1, 6)
	local float = pulse(gift, 0.85, { Position = at(0.5, 0.45), Rotation = -6 })
	local sparkle = icon(art, "Spark", Icons.Spark, 0, 0.2, 0.3, 0.3, 7)
	icon(art, "Spark", Icons.Spark, 1.04, 0.67, 0.22, 0.22, 7)
	local blink = pulse(sparkle, 0.66, { ImageTransparency = 0.85 })
	local tall = BattleLayout.SIDE_TITLE / HEIGHT
	local title = label(button, "Caption", "FREE HERO", C.GoldLight, at(0, 1 - tall), at(1, tall))
	title.Rotation = -4
	button:GetPropertyChangedSignal("Visible"):Connect(function()
		illuminate(button.Visible)
		for _, tween in { float, blink, twinkle, flare } do
			if button.Visible then
				tween:Play()
			else
				tween:Pause()
			end
		end
	end)
	return button
end

local function rewardCard(parent: Frame)
	local panel = Theme.panel({
		name = "Legendary",
		position = at(0.607, 0.032),
		size = at(0.375, 0.715),
		parent = parent,
		bodyTop = C.PlateTop,
		bodyBottom = C.Inset,
		rimPixels = 5,
		zIndex = 6,
	})
	Theme.styleRarityRim(panel.rimGradient, "Legendary")
	local card = panel.body
	card.ClipsDescendants = false
	local glow = Kit.frame("Glow", at(0, 0), at(1, 1), card, 3)
	Theme.styleRarityGlow(glow, "Legendary", true)
	local gift = icon(card, "Gift", Icons.MoreMenu.Rewards, 0.5, 0.49, 0.66, 0.58, 6)
	Theme.styleCard(glow, gift, "Legendary", "Hero")
	local trim = card:FindFirstChild("Bevel") :: ImageLabel
	trim.SliceScale = 0.65
	local badge = Theme.rarityBadge({
		name = "Rarity",
		position = at(0.14, 0.055),
		size = at(0.72, 0.135),
		parent = card,
		zIndex = 9,
	})
	Theme.setRarityBadge(badge, "Legendary")
	local light = icon(glow, "Halo", "rbxasset://textures/glow.png", 0.5, 0.48, 1.85, 1.85, 4)
	light.ResampleMode = Enum.ResamplerMode.Default
	light.ImageColor3 = C.Gold
	light.ImageTransparency = 0.45
	local breathe = pulse(light, 0.85, { ImageTransparency = 0 })
	for i, p in { Vector2.new(0.15, 0.39), Vector2.new(0.78, 0.26), Vector2.new(0.87, 0.59), Vector2.new(0.23, 0.71) } do
		local w = if i % 2 == 0 then 0.079 else 0.12
		icon(card, "Spark", Icons.Spark, p.X, p.Y, w, w, 9)
	end
	label(card, "Caption", "RANDOM HERO", C.White, at(0.065, 0.839), at(0.87, 0.102))
	return function(on: boolean)
		if on then
			breathe:Play()
		else
			breathe:Pause()
		end
	end
end

-- Each half clips a full disk with a rotating gradient. The moving edge
-- passes through the center, leaving a continuous arc at every scale.
local function ring(box: Frame, src: string)
	local circle = Kit.frame("Ring", at(0.116, 0.5), at(0.17, 0.17), box, 8)
	circle.AnchorPoint = Vector2.new(0.5, 0.5)
	circle.SizeConstraint = Enum.SizeConstraint.RelativeXX
	local function disk(holder: Frame, x: number, y: number, w: number, h: number, z: number, color: Color3)
		local face = Kit.frame("Disk", at(x, y), at(w, h), holder, z)
		face.BackgroundTransparency = 0
		face.BackgroundColor3 = color
		Theme.corner(face, 999)
		return face
	end
	local track = disk(circle, 0, 0, 1, 1, 1, C.White)
	local shade = Theme.gradient(track, C.Steel, C.SteelDeep)
	local function half(x: number)
		local clip = Kit.frame("Half", at(x, 0), at(0.5, 1), circle, 2)
		clip.ClipsDescendants = true
		local face = disk(clip, -2 * x, 0, 2, 1, 1, C.Gold)
		local mask = Instance.new("UIGradient")
		mask.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.495, 0),
			NumberSequenceKeypoint.new(0.505, 1),
			NumberSequenceKeypoint.new(1, 1),
		})
		mask.Parent = face
		return face, mask
	end
	local right, first = half(0.5)
	local left, second = half(0)
	local center = disk(circle, 0.085, 0.085, 0.83, 0.83, 3, C.White)
	Theme.gradient(center, C.Ink, C.PlateTop)
	icon(circle, "Icon", src, 0.5, 0.5, 0.64, 0.64, 4)
	local tip = disk(circle, 0, 0, 0.105, 0.105, 5, C.GoldLight)
	tip.AnchorPoint = Vector2.new(0.5, 0.5)
	local gleam = icon(tip, "Glint", Icons.Spark, 0.5, 0.5, 2.2, 2.2, 6)
	local check = icon(circle, "Check", Icons.Check, 0.85, 0.84, 0.45, 0.45, 5)
	return function(fraction: number)
		local done = fraction >= 1
		check.Visible = done
		tip.Visible = fraction > 0 and not done
		-- Remove the feathered edges as each half finishes. A completed
		-- ring is one solid disk, even at fractional mobile scale.
		shade.Enabled = not done
		track.BackgroundColor3 = if done then C.EmeraldLight else C.White
		right.Visible = fraction > 0 and not done
		left.Visible = fraction > 0.5 and not done
		first.Enabled = fraction < 0.5
		first.Rotation = math.min(180, 360 * fraction)
		second.Rotation = math.max(180, 360 * fraction)
		if tip.Visible then
			local angle = fraction * math.pi * 2
			tip.Position = at(0.5 + math.sin(angle) * 0.4575, 0.5 - math.cos(angle) * 0.4575)
			gleam.ImageTransparency = 0.25 + 0.22 * math.cos(os.clock() * 7)
		end
	end
end

local function step(parent: Frame, n: number, title: string, src: string)
	local box = Kit.plate("Step" .. n, at(0.017, if n == 1 then 0.032 else 0.403), at(0.558, 0.336), parent)
	local trim = Theme.cardBevel(box, Icons.Slices.Raid.Steel, 7, 0.55)
	local fill = ring(box, src)
	label(box, "Number", "STEP " .. n, C.GoldLight, at(0.227, 0.104), at(0.44, 0.164), true)
	label(box, "Title", title, C.White, at(0.227, 0.335), at(0.465, 0.218), true)
	local detail = label(box, "Detail", "", C.OffWhite, at(0.227, 0.627), at(0.465, 0.213), true)
	local button = Kit.button(if n == 1 then "Join" else "Verify", "", at(0.716, 0.275), at(0.25, 0.45), box, "Blue")
	local function show(done: boolean, enabled: boolean, action: string, info: string)
		trim.ImageColor3 = if done then C.EmeraldLight else C.White
		trim.Image = if enabled then Icons.Slices.Raid.Gold else Icons.Slices.Raid.Steel
		detail.Text = info
		button.setText(action)
		button.setPalette(if done then Kit.PALETTES.Green elseif enabled then Kit.PALETTES.Blue else Kit.PALETTES.Slate)
		button.root.Interactable = enabled
	end
	return button.root, show, fill
end

type Action = "Prompt" | "Group" | "Like" | "Claim"

function LoyaltyReward.create(hud: Frame, menuLayer: Frame, revealLayer: Frame, onOpen: () -> ()): Controller
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Rewards") :: RemoteEvent
	local button = shortcut(hud)
	local modal =
		Theme.modal({ name = "Loyalty", title = "LOYALTY REWARDS", parent = menuLayer, size = at(0.79, 0.78) })
	Theme.cardBevel(modal.panel.root, Icons.Slices.Raid.Gold, 8, 0.92)
	local scene = Scene.create(revealLayer)
	scene.Name = "GiftReward"
	local parent = modal.content
	local shineCard = rewardCard(parent)
	local claim = Kit.button("Claim", "CLAIM", at(0.603, 0.795), at(0.383, 0.185), parent, "Slate")
	local join, showJoin, groupRing = step(parent, 1, "JOIN THE GROUP", Icons.Players)
	local verify, showLike, likeRing = step(parent, 2, "LIKE THE GAME", Icons.Hp)
	local status = label(parent, "Status", "", C.GoldLight, at(0.017, 0.775), at(0.558, 0.073))
	local progress = meter(parent, at(0.019, 0.877), at(0.554, 0.090))
	local claimed: string? = nil
	local completed = 0
	local busy: Action? = nil
	local request = 0
	local message = ""

	local function refresh()
		local joined = completed >= 1
		local done = completed == 2
		local ready = done and not busy and not claimed
		progress(completed)
		groupRing(if joined then 1 else 0)
		likeRing(if done then 1 else 0)
		showJoin(
			joined,
			not joined and not busy,
			if joined then "JOINED" elseif busy then "..." else "JOIN",
			Config.LOYALTY_GROUP_NAME
		)
		showLike(
			done,
			joined and not done and not busy,
			if done then "DONE" elseif busy == "Like" then "..." else "VERIFY",
			if done or busy == "Like" then "THANKS FOR THE LIKE!" else "LIKE ON THE GAME PAGE"
		)
		claim.root.Interactable = ready
		claim.setText(if busy == "Claim" then "CLAIMING..." else "CLAIM")
		claim.setPalette(if ready then Kit.PALETTES.Green else Kit.PALETTES.Slate)
		status.TextColor3 = if message ~= "" then C.CrimsonLight elseif ready then C.EmeraldLight else C.GoldLight
		status.Text = if message ~= ""
			then message
			elseif busy == "Claim" or busy == "Group" then "CHECKING MEMBERSHIP..."
			elseif busy == "Like" then "PREPARING YOUR REWARD..."
			elseif done then "YOUR HERO IS READY!"
			elseif joined then "TAP VERIFY TO CONFIRM YOUR LIKE"
			else "JOIN TO START"
	end

	local function close()
		if modal.shade.Visible then
			modal.shade.Visible = false
			shineCard(false)
		end
	end
	local function setClaim(id: string?)
		if id ~= claimed then
			claimed = id
			request += 1
			busy = nil
			message = ""
			completed = 0
			if id and modal.shade.Visible then
				-- Keep the panel behind the fade if the save arrives before the result.
				claim.setText("CLAIMED")
				status.Text = "REWARD CLAIMED!"
				task.delay(0.8, function()
					if claimed == id then
						close()
					end
				end)
			else
				close()
				refresh()
			end
		end
		button.Visible = id == nil
	end
	button.Activated:Connect(function()
		if claimed or scene.Visible or modal.shade.Visible then
			return
		end
		onOpen()
		Sound.play("ui_modal_open")
		modal.shade.Visible = true
		shineCard(true)
		modal.panelScale.Scale = 0.86
		TweenService:Create(modal.panelScale, TweenInfo.new(0.23, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end)
	modal.closeButton.root.Activated:Connect(close)
	modal.shade.Activated:Connect(close)

	local function fail(reason: string)
		request += 1
		busy = nil
		message = reason
		if modal.shade.Visible then
			Sound.play("ui_error")
		end
		refresh()
	end
	local function send(action: Action, command: string, confirmed: boolean?)
		request += 1
		local this = request
		busy = action
		message = ""
		refresh()
		remote:FireServer(command, confirmed)
		task.delay(12, function()
			if request == this and busy == action then
				fail("CHECK TIMED OUT. PLEASE RETRY.")
			end
		end)
	end
	join.Activated:Connect(function()
		if claimed or busy or completed ~= 0 then
			return
		end
		busy = "Prompt"
		message = ""
		refresh()
		local this = request
		local ok, result = pcall(function()
			if Players.LocalPlayer:IsInGroupAsync(Config.LOYALTY_GROUP_ID) then
				return Enum.GroupMembershipStatus.AlreadyMember
			end
			return GroupService:PromptJoinAsync(Config.LOYALTY_GROUP_ID)
		end)
		if this ~= request or claimed then
			return
		end
		if ok and result == Enum.GroupMembershipStatus.JoinRequestPending then
			fail("WAITING FOR GROUP APPROVAL")
		elseif ok and result == Enum.GroupMembershipStatus.None then
			busy = nil
			refresh()
		else
			-- A player can also join on Roblox directly. Let the server check
			-- membership even when the local prompt is unavailable.
			send("Group", "CheckLoyaltyGroup")
		end
	end)
	verify.Activated:Connect(function()
		if claimed or busy or completed ~= 1 then
			return
		end
		send("Like", "VerifyLoyaltyLike", true)
	end)
	claim.root.Activated:Connect(function()
		if claimed or busy or completed ~= 2 then
			return
		end
		send("Claim", "ClaimLoyalty")
	end)

	-- Each loader starts only after the server acknowledges that step.
	-- Leave a small constant velocity through the slow stretch. Smoothstep
	-- adds speed at either end without a jump at the two transitions.
	local function animate(group: boolean)
		request += 1
		local this = request
		local started = os.clock()
		local fill = if group then groupRing else likeRing
		local fillTime = if group then 1 else Config.LOYALTY_FILL
		local finishAt = fillTime + Config.LOYALTY_SLOW
		local duration = if group then fillTime else finishAt + Config.LOYALTY_FINISH
		local function smooth(t: number)
			local u = math.clamp(t, 0, 1)
			return u * u * (3 - 2 * u)
		end
		if group then
			status.Text = "MEMBERSHIP CONFIRMED"
		end
		while request == this and parent.Parent do
			local elapsed = os.clock() - started
			if elapsed >= duration then
				break
			elseif group then
				fill(smooth(elapsed / fillTime))
			else
				local start = smooth(elapsed / fillTime)
				local finish = smooth((elapsed - finishAt) / Config.LOYALTY_FINISH)
				fill(0.72 * start + 0.20 * elapsed / duration + 0.08 * finish)
			end
			RunService.RenderStepped:Wait()
		end
		if request ~= this or not parent.Parent then
			return
		end
		completed = if group then 1 else 2
		busy = nil
		refresh()
		if modal.shade.Visible then
			Sound.play("ui_click")
		end
	end
	local function reveal(reward: SummonTypes.SummonResult)
		Scene.preload(reward.heroId, true)
		Scene.play(scene, reward.heroId, reward.grade)
	end
	remote.OnClientEvent:Connect(function(kind: string, value: any, reason: string?)
		if kind == "DailyHero" then
			reveal(value)
		elseif kind == "LoyaltyStep" then
			if value == busy and not claimed then
				animate(value == "Group")
			end
		elseif kind == "LoyaltyResult" then
			local reward: SummonTypes.SummonResult? = value
			if reward then
				setClaim(reward.heroId)
				reveal(reward)
			elseif not claimed then
				if reason == "NotMember" or reason == "CheckGroup" then
					completed = 0
					fail(if reason == "NotMember" then "JOIN THE GROUP FIRST" else "CHECK YOUR MEMBERSHIP AGAIN")
				else
					fail(reason or "PLEASE RETRY")
				end
			end
		end
	end)
	refresh()
	local lowered, beside = false, false
	local function place()
		button.Position = if beside then BESIDE_PLACE elseif lowered then LOW_PLACE else PLACE
	end
	local function setLowered(low: boolean)
		lowered = low
		place()
	end
	local function setBeside(on: boolean)
		beside = on
		place()
	end
	return { close = close, setClaim = setClaim, setLowered = setLowered, setBeside = setBeside }
end

return LoyaltyReward
