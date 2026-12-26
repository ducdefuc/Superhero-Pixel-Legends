-- Run in Studio on Client and Server (throwaway data, no clock or profile changes).
local features = game:GetService("ReplicatedStorage").Features
local config = require(features.Events.DoomTokens)
local window = require(features.Events.LimitedEvents)[config.EVENT]
local start = window.startsAt
if game:GetService("RunService"):IsClient() then
	local ui = game:GetService("Players").LocalPlayer.PlayerScripts.Client.UI
	local intro = require(ui.EmperorIntro)
	local view = { doom = { introSeen = false }, freeRecruits = false, tutorial = false }
	assert(intro.eligible(view, nil, start), "first return")
	assert(not intro.eligible(view, nil, start - 1), "before event")
	assert(not intro.eligible(view, nil, window.endsAt), "event over")
	assert(not intro.eligible(view, { idleRejoin = {} }, start), "idle rejoin")
	view.freeRecruits = true
	assert(not intro.eligible(view, nil, start), "a new player gets the welcome, not the film")
	view.doom.introSeen = true
	assert(not intro.eligible(view, nil, start), "no replay if still awaiting recruits")
	view.doom.introSeen = false
	view.freeRecruits, view.tutorial = false, true
	assert(intro.eligible(view, nil, start), "unseen intro precedes pending tips")
	view.tutorial, view.doom.introSeen = false, true
	assert(not intro.eligible(view, nil, start), "already seen")
	view.doom = nil
	assert(not intro.eligible(view, nil, start), "no event view")
	local film = require(ui.EmperorFilm)
	local root = Instance.new("Frame")
	root.Size = UDim2.fromOffset(844, 390)
	local main = workspace.CurrentCamera
	local sheets = require(features.Sprites.SpriteSheets)
	local fresh = { freeRecruits = true, team = {}, heroes = {} }
	local cast = intro.teamArt(fresh)
	local images = intro.imagesFor(cast)
	local demo = Instance.new("Frame")
	demo.Size = UDim2.fromOffset(960, 540)
	local drawDemo = film.build(demo, false, false, cast)
	for _, t in { 0.4, 9.32 } do
		drawDemo(t)
		local board = demo.Courtyard.Lens.Board
		assert(board.Visible, "new player formation on screen")
		for i, id in { "ThunderHero", "StretchyHero", "ShieldHero", "WingedHero" } do
			local asset = sheets.heroes[id].images[1]
			assert(cast[i] == id and table.find(images, asset), "preload " .. id)
			assert(board["Slot" .. i].Image == asset, "show " .. id)
		end
	end
	demo:Destroy()
	assert(not next(fresh.team) and not next(fresh.heroes), "cast is cosmetic only")
	local roster = {
		team = { "ArrowHero", "AngryHero", "", "DrDemice" },
		heroes = { ArrowHero = {}, AngryHero = { ascended = true }, DrDemice = { skin = "EmperorGod" }, RockHero = {} },
	}
	local team = intro.teamArt(roster)
	assert(team[1] == "ArrowHero" and team[2] == "AngryHero_A", "selected team and ascension")
	assert(team[3] == nil and team[4] == "EmperorGod", "empty place and equipped skin")
	assert(next(intro.teamArt({ team = { "", "RockHero" }, heroes = {} })) == nil, "no unowned substitutes")
	local draw = film.build(root, false, false, team)
	local lens = root.Courtyard.Lens
	local n = #root:GetDescendants()
	draw(0.33)
	assert(not lens:FindFirstChild("Emperor") and not lens:FindFirstChild("Orbit"), "seated cast only")
	assert(lens.Board.Visible and not lens.Board.Pillar1.Visible, "open on formation")
	assert(
		lens.Board.Slot1.Image == sheets.heroes.ArrowHero.images[1]
			and lens.Board.Slot2.Image == sheets.heroes.AngryHero_A.images[1],
		"opening uses equipped art"
	)
	assert(
		not lens.Board:FindFirstChild("Slot3") and lens.Board.Slot4.Image == sheets.heroes.EmperorGod.images[1],
		"opening preserves gaps and skin"
	)
	local throne = lens.Throne
	assert(throne.Image == "rbxassetid://110694276651960" and table.find(film.images, throne.Image), "preload throne")
	draw(1.48)
	assert(throne.Visible and not lens.Eyes.Visible and not lens.Board.Visible, "dark visor")
	local close = throne.Size.X.Offset
	draw(1.86)
	assert(lens.Eyes.Visible, "eyes open")
	draw(3.65)
	assert(
		throne.Visible and throne.Size.X.Offset < 560 and not lens.Star.Visible,
		"hold the seated portrait before the charge"
	)
	local wide = throne.Size.X.Offset
	assert(wide * 0.92 < 460, "throne fits between the bars")
	draw(4.82)
	assert(throne.Visible and throne.Size.X.Offset > wide, "move back toward the charging hand")
	local seed = lens.Star.Size.X.Offset
	draw(5.31)
	assert(lens.Star.Size.X.Offset > seed, "energy builds over the palm")
	assert(throne.Size.X.Offset < close / 3 and lens.Star.Visible, "pull back to seated charge")
	local court = lens.MarbleCourt
	assert(
		court.Visible and court.Image == "rbxassetid://97785242316552" and table.find(film.images, court.Image),
		"marble court behind throne"
	)
	assert(not root:FindFirstChildWhichIsA("ViewportFrame", true) and main == workspace.CurrentCamera, "2D only")
	assert(intro.score == "rbxassetid://128572146307770" and film.beat.logo == 10.73, "orchestral downbeat")
	for _, t in { 5.37, 5.9, 6.32, 6.81, 6.97, 7.03 } do
		draw(t)
		assert(
			throne.Visible and court.Visible and not lens.Flight.Visible and lens.Star.Visible,
			"stay seated through release"
		)
	end
	draw(6.26)
	assert(lens.Verdict.Visible and court.ImageColor3.B < 1, "court dims during charge")
	assert(
		throne.ZIndex < lens.Verdict.ZIndex and lens.Verdict.ZIndex < lens.Star.ZIndex,
		"seal between throne and star"
	)
	local arcs = 0
	for _, layer in lens:GetChildren() do
		if layer.Name == "Arc" then
			assert(layer.ZIndex > throne.ZIndex and layer.ZIndex < lens.Star.ZIndex, "lightning in front of throne")
			arcs += 1
		end
	end
	assert(arcs == 2 and lens.Verdict.Position == lens.Star.Position, "charge centered on star")
	local peak = lens.Star.Size.X.Offset
	draw(6.79)
	assert(lens.Star.Size.X.Offset < peak, "compress before launch")
	draw(film.beat.release)
	local hand = lens.Star.Position
	assert(
		math.abs(hand.X.Offset - (throne.Position.X.Offset - 204 * throne.Size.X.Offset / 1254)) < 2,
		"launch from palm"
	)
	draw(6.98)
	assert(lens.LaunchTrail.Visible and lens.Star.Position.X.Offset < hand.X.Offset - 120, "launch across the court")
	assert(lens.Shock.Visible and not lens.Flight.Visible, "recoil on throne")
	draw(film.beat.release)
	assert(lens.Star.Position == hand, "deterministic release")
	draw(7.33)
	assert(not throne.Visible and not court.Visible and not lens.LaunchTrail.Visible, "leave court after launch")
	local flight = lens.Flight
	assert(flight.Visible and not lens.Board.Visible and flight.Comet.Visible, "chase cut")
	assert(
		flight.World.Image == "rbxassetid://133271341750650" and table.find(film.images, flight.World.Image),
		"dedicated Earth preloaded"
	)
	assert(flight.World.Size.X == flight.World.Size.Y, "round planet")
	assert(flight.World.ImageColor3 == Color3.new(1, 1, 1), "preserve natural Earth colors")
	local from = flight.Comet.Position.X.Offset
	local far = flight.World.Size.X.Offset
	assert(flight.Beam.Size.X.Offset > 0 and flight.Beam.Position.Y.Offset < 270, "wake inside film")
	assert(far < 960, "planet starts in the distance")
	draw(8.03)
	assert(flight.Comet.Position.X.Offset < from and flight.World.Size.X.Offset > far, "approach world")
	assert(not flight.Fracture.Visible and not flight.Wave.Visible, "no early fracture")
	local travel = lens.BeamTravel
	assert(flight.Visible and travel.Visible and travel.ZIndex < flight.ZIndex, "prime travel behind Earth")
	local comet = travel.TravelComet
	local function checkComet(t)
		draw(t)
		assert(travel.Visible and comet.Visible and comet.Image == flight.Comet.Image, "same comet through landing")
		assert(
			not lens.Star.Visible and not lens.LaunchTrail.Visible and not lens.LaunchCore.Visible,
			"no diamond or second beam"
		)
		local head, tail = travel.TravelCore.Position, travel.TravelBeam.Position
		assert(tail.X.Offset > head.X.Offset and tail.Y.Offset < head.Y.Offset, "wake trails toward upper right")
		assert(
			comet.Rotation > 90 and comet.Rotation < 180 and comet.Rotation == travel.TravelBeam.Rotation,
			"head points down-left"
		)
		assert(
			travel.TravelBeam.Size.Y.Offset >= 5
				and travel.TravelBeam.Size.Y.Offset < travel.TravelTail.Size.Y.Offset
				and travel.TravelTail.Size.Y.Offset < travel.TravelBloom.Size.Y.Offset,
			"three layered widths"
		)
		return head
	end
	for _, viewport in { Vector2.new(960, 540), Vector2.new(1914, 823), Vector2.new(844, 390) } do
		root.Size = UDim2.fromOffset(viewport.X, viewport.Y)
		local first = checkComet(film.beat.pierce)
		assert(not flight.Visible and first.X.Offset > 0 and first.Y.Offset < 0, "upper right on Earth cut")
		assert(travel.Position == UDim2.fromOffset(480, 270), "centered on lens")
		for _, t in { film.beat.pierce, 8.76, film.beat.landing - 0.001 } do
			local head = checkComet(t)
			local sky = travel.Nebula
			local halfWidth = 270 * viewport.X / viewport.Y
			assert(
				sky.Visible
					and sky.Size.X.Offset / 2 >= halfWidth + math.abs(sky.Position.X.Offset) + 16
					and sky.Size.Y.Offset / 2 >= 270 + math.abs(sky.Position.Y.Offset) + 16,
				"sky covers pan and shake"
			)
			assert(
				math.abs(head.X.Offset) < halfWidth - 80 and math.abs(head.Y.Offset) < 160,
				"head stays inside picture"
			)
			if t > film.beat.pierce then
				assert(head.X.Offset < first.X.Offset and head.Y.Offset > first.Y.Offset, "moves down and left")
			end
			if t > 9 then
				assert(head.X.Offset < 0 and head.Y.Offset > 0, "finishes lower left")
			end
		end
	end
	local entry = checkComet(film.beat.landing)
	assert(lens.Board.Visible and not travel.Nebula.Visible and not travel.Night.Visible, "return to formation")
	assert(not lens.Board:FindFirstChild("SkySeal"), "no overhead seal")
	local hit = checkComet(film.beat.slam - 0.001)
	assert(hit.X.Offset < entry.X.Offset and hit.Y.Offset > entry.Y.Offset, "same descent over formation")
	draw(film.beat.slam)
	assert(not travel.Visible and lens.Shock.Visible, "cut to ground impact")
	draw(9.24)
	local shakeRoot = Instance.new("Frame")
	shakeRoot.Size = UDim2.fromOffset(844, 390)
	local shakeDraw = film.build(shakeRoot, true, false, team)
	shakeDraw(film.beat.pierce)
	local shakeStart = shakeRoot.Courtyard.Lens.Position
	shakeDraw(film.beat.landing - 0.02)
	assert(shakeRoot.Courtyard.Lens.Position ~= shakeStart, "approach shake builds")
	shakeRoot:Destroy()
	assert(lens.Board.Slot1.Image == sheets.heroes.ArrowHero.images[1], "equipped team")
	assert(not throne.Visible and not lens.Crown.Visible, "no boss in the landing shot")
	assert(lens.Board.Position.X.Offset > 0, "formation reframed to center")
	local ready = lens.Board.Slot1.Position
	assert(lens.Board.Target1.Visible and not lens.Board.Pillar1.Visible, "targets precede damage")
	draw(9.78)
	assert(lens.Board.Pillar1.Visible and lens.Board.Pillar4.Visible, "full board strike")
	assert(lens.Board.Slot1.Position ~= ready and lens.Board.Quake.Visible, "team reacts to the hit")
	assert(not lens.Title.Visible, "no early title")
	assert(not throne.Visible and not court.Visible, "impact stays on team")
	draw(9.64)
	assert(lens.Impact.BackgroundColor3.R < 0.1, "flashes disabled")
	draw(10.65)
	assert(lens.Title.Visible and not lens.Title.DOOMSDAY.Visible, "event leads the headline")
	draw(11.06)
	assert(lens.Title.DOOMSDAY.Visible and lens.Title.Edition.TextTransparency == 1, "headline precedes edition")
	draw(11.87)
	assert(throne.Visible, "seated title pose")
	assert(not lens.Board.Visible, "board clears")

	assert(lens.Title.Visible, "title appears")
	local title = lens.Title
	assert(title.Event.Text == "LIMITED EVENT" and title:FindFirstChild("DOOMSDAY"), "Doomsday heading")
	assert(title.Edition.Text == "- EMPEROR GOD EDITION", "edition subtitle")
	assert(court.Visible and not lens.Flight.Visible, "end card reuses court")
	assert(title.Edition.TextTransparency == 0 and title.Event.TextTransparency == 0, "title resolves")
	draw(13.96)
	assert(
		title.Visible and title.Edition.TextTransparency == 0 and root.Fade.BackgroundTransparency == 1,
		"hold the finished title"
	)
	draw(14.45)
	assert(
		root.Fade.BackgroundTransparency < 0.5 and root.Courtyard.Visible,
		"fade the title before returning to the game"
	)
	assert(film.duration == 15, "full running time")
	draw(film.beat.black)
	assert(not root.Courtyard.Visible and root.Fade.BackgroundTransparency == 0, "cut to black")
	assert(#root:GetDescendants() == n, "no extra instances during playback")
	draw(film.duration)
	assert(not root.Courtyard.Visible and root.Fade.BackgroundTransparency == 1, "fade clears")
	root:Destroy()
	return "OK: Emperor intro client checks including new and returning players, impact and title fade"
end
local events = game:GetService("ServerScriptService").Server.Events
local progress = require(events.DoomProgress)
local data = { doom = progress.normalize({}) }
assert(progress.view(data, start - 1) == nil, "before event")
assert(progress.view(data, start).introSeen == false, "returning player must get the reveal")
data.doom.tokens = 120
progress.seeIntro(data, start - 1)
assert(not data.doom.introSeen, "early acknowledgement")
progress.seeIntro(data, start)
progress.seeIntro(data, start + 1)
data.doom = progress.normalize(data.doom)
assert(progress.view(data, start + 1).introSeen, "rejoin")
assert(progress.view(data, start + 86400).introSeen, "daily reset")
assert(data.doom.tokens == 120, "unchanged balance")
assert(progress.view(data, window.endsAt) == nil, "event over")
data.doom.run = config.RUN - 1
assert(not progress.view(data, start).introSeen, "new run")
progress.seeIntro(data, window.endsAt)
assert(not data.doom.introSeen, "late acknowledgement")
assert(not progress.normalize({ introSeen = "true" }).introSeen, "mistyped flag")
return "OK: Emperor intro save and window checks"
