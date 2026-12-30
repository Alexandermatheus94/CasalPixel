-- StreetMaps.luau
-- geradores procedural de casas em voxel
local RS = game:GetService("ReplicatedStorage")
local Pixel = require(RS.PixelCore)

local StreetMaps = {}

-- casa/caixa: piso, paredes com porta e janelas, telhado em piramide de degraus
function StreetMaps.block_spec(w, d, h, wall, roof, door, glass)
	wall = wall or "a"
	roof = roof or "t"
	door = door or "q"
	glass = glass or "j"

	local roof_layers = math.floor(math.min(w, d) / 2)
	if roof_layers < 1 then roof_layers = 1 end
	local door_x = math.floor((w + 1) / 2)
	local window_y = math.max(3, h - 1)

	local spec = {
		nx = w,
		ny = h + roof_layers,
		nz = d,
		palette = Pixel.Blocks,
	}
	spec.get = function(x, y, z)
		if y <= h then
			if y == 1 then return "p" end
			local ex = (x == 1 or x == w)
			local ez = (z == 1 or z == d)
			if not (ex or ez) then return nil end
			if z == d and (x == door_x or x == door_x + 1) and (y == 2 or y == 3) then
				return door
			end
			if y == window_y then
				if ex and not ez and z % 2 == 0 then return glass end
				if ez and not ex and x % 2 == 0 then return glass end
			end
			return wall
		end
		local k = y - h - 1
		if x > k and x <= w - k and z > k and z <= d - k then
			return roof
		end
		return nil
	end
	return spec
end

function StreetMaps.tree_spec(height)
	local h = height or 4
	local spec = { nx = 5, ny = h + 3, nz = 5, palette = Pixel.World }
	spec.get = function(x, y, z)
		if y <= h then
			if x == 3 and z == 3 then return "B" end
			return nil
		end
		local k = y - h
		local dx, dz = x - 3, z - 3
		local r = 2.4 - (k - 1) * 0.6
		if dx * dx + dz * dz <= r * r then
			if ((x * 31 + z * 17 + y * 7) % 5) < 2 then return "f" end
			return "F"
		end
		return nil
	end
	return spec
end

function StreetMaps.lamp_spec()
	return {
		nx = 1, ny = 7, nz = 1, palette = Pixel.World,
		get = function(x, y, z)
			if y == 7 then return "l" end
			return "L"
		end,
	}
end

return StreetMaps
