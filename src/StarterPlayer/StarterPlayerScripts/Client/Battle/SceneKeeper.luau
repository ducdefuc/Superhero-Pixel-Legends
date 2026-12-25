--!strict
-- What an ultimate that goes on after its cast keeps on the screen (Ms. Wonder's fist, Yellowcoat
-- inside his enemy), by layer and hero. Its module takes it out again when the battle says it's
-- over, the wave ends, its hero falls or the screen closes.

local SceneKeeper = {}

export type Keeper<T> = {
	get: (layer: Frame, source: number) -> T?,
	keep: (layer: Frame, source: number, thing: T) -> (),
	-- Takes the hero's thing out (every hero's if `source` is left out) and returns what it took.
	take: (layer: Frame, source: number?) -> { T },
}

function SceneKeeper.new<T>(): Keeper<T>
	local kept: { [Frame]: { [number]: T } } = setmetatable({}, { __mode = "k" }) :: any
	return {
		get = function(layer: Frame, source: number): T?
			local list = kept[layer]
			return if list then list[source] else nil
		end,
		keep = function(layer: Frame, source: number, thing: T)
			kept[layer] = kept[layer] or {}
			kept[layer][source] = thing
		end,
		take = function(layer: Frame, source: number?): { T }
			local list = kept[layer]
			local taken = {}
			for id, thing in table.clone(list or {}) do
				if source == nil or id == source then
					list[id] = nil
					table.insert(taken, thing)
				end
			end
			return taken
		end,
	}
end

return SceneKeeper
