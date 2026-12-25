-- every Random.new() with no seed follows mode.seed
do
	local base = Random.new
	local n = 0
	Random.new = function(seed) if seed == nil then n += 1 seed = 7919 * n + 104729 * (mode.seed or 1) end return base(seed) end
end
