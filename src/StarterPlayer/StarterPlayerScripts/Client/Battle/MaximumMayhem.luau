--!strict
local FX = require(script.Parent.FighterScene)
local feet = Vector2.new(0.5, 1)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local m = {}
function m.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "Mayhem", 2.42)
	scene.holdPose(0.68)
	local slices = {}
	local first = scene.heroFront
	FX.pop(h, "Volley", p.pair, first, 0, { time = 0.54, from = 0.46, to = 0.83 })
	for i, hit in scene.hits do
		if hit.pass == 2 then
			table.insert(slices, hit)
			continue
		end
		local t = 0.075 * (i - 1)
		local muzzle = first + UDim2.fromScale(0.024, if i % 2 == 0 then 0.022 else -0.024)
		local pos = hit.spot.center
		FX.pop(h, "Flash", p.flash, muzzle, t, { time = 0.12, to = 0.87, rotation = 180, zIndex = 5 })
		if i == 3 or i == 5 then
			FX.after(h, t, function()
				SoundPlayer.play("atk_gun_shot", { volume = 0.64 })
			end)
		end
		FX.throw(h, "Shot", p.volley, muzzle, pos, 0.182, t, function()
			hit.land()
			FX.pop(h, "Spark", p.hit, pos, 0, { rotation = 30 * i, time = 0.24, to = 0.77 })
		end)
	end
	local middle = FX.middle(scene.targets)
	if #slices > 0 then
		FX.after(h, 0.61, function()
			local body = FX.flyer(h, scene.poses.attack, scene.home())
			scene.setHidden(true, body)
			local blade = FX.image("Whirl", p.spin, 5, h)
			local from = scene.home()
			local to = slices[#slices].spot.feet + UDim2.fromScale(0.05, 0)
			local height = UDim2.fromScale(0, scene.hero.height * 0.52)
			FX.pop(h, "Blink", p.poof, from, 0, { time = 0.31 })
			FX.travel(h, 0.58, function(t)
				local pos = FX.lerp(from, to, t) - UDim2.fromScale(0, 0.073 * math.sin(math.pi * t))
				body.frame.Position = pos
				blade.Position = pos - height
				blade.Rotation = 1080 * t
				body.picture.Rotation = 720 * t
			end)
			for _, hit in slices do
				local pos = hit.spot.center
				local t = 0.58
					* math.clamp((pos.X.Scale - from.X.Scale) / math.max(0.01, to.X.Scale - from.X.Scale), 0, 1)
				FX.after(h, t, hit.land)
				for sign = -1, 1, 2 do
					FX.pop(
						h,
						"Slash",
						p.slash,
						pos,
						t + 0.027 * sign,
						{ rotation = sign * 45 + 45, time = 0.36, to = 1.3, zIndex = 6 }
					)
				end
			end
			FX.after(h, 0.6, function()
				FX.pop(h, "Finish", p.crescent, to - height, 0, { to = 1.53, time = 0.41 })
				body.frame:Destroy()
				blade:Destroy()
				scene.setHidden(false)
			end)
		end)
	end
	FX.after(h, 1.22, function()
		scene.impact(middle)
		scene.heal()
		FX.pop(h, "Heal", p.heal, scene.hero.feet, 0, { anchor = feet, time = 0.8 })
		FX.pop(h, "Cross", p.cross, scene.hero.center, 0.11, { to = 0.91, time = 0.65 })
	end)
end
return m
