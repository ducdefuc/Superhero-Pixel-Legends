-- The chat line for Secret and Divine recruits in every server: who's told, and that nobody reads it twice. Run as
-- ServerStorage.UnitTest.Cases.GlobalPulls_Test with the Studio UnitTest runner. No message leaves Studio.
return function(t)
	local GlobalPulls = require(game.ServerScriptService.Server.Summon.GlobalPulls)
	local expect = t.expect

	-- Servers that hear every message any of them sends, their own too, as MessagingService does it.
	local function world(names)
		local servers = {}
		local sent = {}
		for _, name in names do
			local said = {}
			local pulls = GlobalPulls.new({
				server = name,
				say = function(player, heroId, bossId)
					table.insert(said, `{player}:{heroId}:{bossId or "-"}`)
				end,
				send = function(pull)
					table.insert(sent, pull)
				end,
			})
			servers[name] = { pulls = pulls, said = said }
		end
		local function deliver()
			for _, pull in sent do
				for _, server in servers do
					server.pulls.received(pull)
				end
			end
			table.clear(sent)
		end
		return servers, deliver
	end

	t.test("the player's own server hears it at once, the others with the message", function()
		local servers, deliver = world({ "A", "B", "C" })
		servers.A.pulls.announce("Ann", "GauntletTitan")
		expect.deepEqual(servers.A.said, { "Ann:GauntletTitan:-" })
		expect.equal(#servers.B.said, 0)
		deliver()
		expect.deepEqual(servers.B.said, { "Ann:GauntletTitan:-" })
		expect.deepEqual(servers.C.said, { "Ann:GauntletTitan:-" })
	end)

	t.test("nobody reads one twice", function()
		local servers, deliver = world({ "A", "B" })
		servers.A.pulls.announce("Ann", "GauntletTitan")
		servers.B.pulls.announce("Bob", "DrDemice")
		deliver()
		expect.deepEqual(servers.A.said, { "Ann:GauntletTitan:-", "Bob:DrDemice:-" })
		expect.deepEqual(servers.B.said, { "Bob:DrDemice:-", "Ann:GauntletTitan:-" })
	end)

	t.test("a hero won from a boss keeps the boss", function()
		local servers, deliver = world({ "A", "B" })
		servers.A.pulls.announce("Ann", "DrDemice", "EmperorGodBoss")
		deliver()
		expect.deepEqual(servers.B.said, { "Ann:DrDemice:EmperorGodBoss" })
	end)

	t.test("anything else on the topic is left alone", function()
		local servers = world({ "A" })
		for _, junk in
			{
				"hello",
				5,
				{},
				{ server = "B", name = "Ann" },
				{ server = "B", hero = "DrDemice" },
				{ server = "B", name = 1, hero = "DrDemice" },
				{ server = "B", name = "Ann", hero = "DrDemice", boss = 7 },
			} :: { any }
		do
			servers.A.pulls.received(junk)
		end
		servers.A.pulls.received(nil)
		expect.equal(#servers.A.said, 0)
	end)
end
