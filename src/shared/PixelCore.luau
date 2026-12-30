-- PixelCore.luau
-- tudo no jogo e feito de voxels de 2 studs (1 celula = 1 voxel)
local PixelCore = {}

PixelCore.VOXEL = 2
PixelCore.CELL = 2

-- paleta do mundo (rua, grama, arvore, poste)
PixelCore.World = {
	A = { color = Color3.fromRGB(50, 50, 58) },
	S = { color = Color3.fromRGB(62, 62, 72) },
	Y = { color = Color3.fromRGB(226, 196, 74) },
	C = { color = Color3.fromRGB(214, 210, 198) },
	c = { color = Color3.fromRGB(188, 184, 172) },
	G = { color = Color3.fromRGB(92, 142, 66) },
	g = { color = Color3.fromRGB(74, 118, 52) },
	D = { color = Color3.fromRGB(146, 138, 124) },
	B = { color = Color3.fromRGB(112, 78, 52) },
	F = { color = Color3.fromRGB(76, 132, 60) },
	f = { color = Color3.fromRGB(58, 108, 48) },
	L = { color = Color3.fromRGB(66, 66, 78) },
	l = { color = Color3.fromRGB(250, 232, 150) },
}

-- paleta de construcao (custo em R$ por celula)
PixelCore.Blocks = {
	a = { color = Color3.fromRGB(238, 236, 228), cost = 2, cat = "wall", name = "Branco" },
	b = { color = Color3.fromRGB(212, 200, 178), cost = 2, cat = "wall", name = "Creme" },
	c = { color = Color3.fromRGB(226, 150, 156), cost = 3, cat = "wall", name = "Rosa" },
	d = { color = Color3.fromRGB(150, 102, 70),  cost = 3, cat = "wall", name = "Madeira" },
	e = { color = Color3.fromRGB(104, 146, 178), cost = 3, cat = "wall", name = "Azul" },
	f = { color = Color3.fromRGB(124, 158, 106), cost = 3, cat = "wall", name = "Verde" },
	g = { color = Color3.fromRGB(150, 126, 180), cost = 4, cat = "wall", name = "Lilas" },
	o = { color = Color3.fromRGB(212, 148, 92),  cost = 4, cat = "wall", name = "Laranja" },
	x = { color = Color3.fromRGB(98, 98, 108),   cost = 3, cat = "wall", name = "Cinza" },
	k = { color = Color3.fromRGB(56, 54, 66),    cost = 5, cat = "wall", name = "Preto" },
	j = { color = Color3.fromRGB(124, 186, 220), cost = 8, cat = "glass", name = "Vidro" },
	q = { color = Color3.fromRGB(142, 88, 62),   cost = 10, cat = "door", name = "Porta" },
	p = { color = Color3.fromRGB(178, 170, 156), cost = 1, cat = "floor", name = "Piso" },
	t = { color = Color3.fromRGB(126, 88, 62),   cost = 3, cat = "roof", name = "Telha" },
	z = { color = Color3.fromRGB(184, 106, 84),  cost = 3, cat = "roof", name = "Telha 2" },
}

function PixelCore.make_part(parent, size, cf, color, collide, cast_shadow)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = collide
	p.CastShadow = cast_shadow
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Parent = parent
	return p
end

local function K(x, y, z)
	return x * 100000000 + z * 10000 + y
end

-- spec = { nx, ny, nz, palette, get = function(x,y,z) -> char | nil }
-- greedy mesh: junta voxels vizinhos do mesmo char num Part so
function PixelCore.build(spec, origin, opts)
	opts = opts or {}
	local vs = opts.voxel or PixelCore.VOXEL
	local palette = spec.palette or PixelCore.World
	local parent = opts.parent or workspace

	local folder = Instance.new("Folder")
	folder.Name = opts.name or "pixel"
	folder.Parent = parent

	local nx, ny, nz = spec.nx, spec.ny, spec.nz
	local get = spec.get
	local no_collide = opts.no_collide or {}
	local no_shadow = opts.no_shadow or {}

	local grid, used = {}, {}
	for y = 1, ny do
		for z = 1, nz do
			for x = 1, nx do
				local c = get(x, y, z)
				if c and palette[c] then
					grid[K(x, y, z)] = c
				end
			end
		end
	end

	local function free_block(c, x0, y0, z0, w, d)
		for xx = x0, x0 + w - 1 do
			for zz = z0, z0 + d - 1 do
				local k = K(xx, y0, zz)
				if grid[k] ~= c or used[k] then
					return false
				end
			end
		end
		return true
	end

	local count = 0
	for y = 1, ny do
		for z = 1, nz do
			for x = 1, nx do
				local k = K(x, y, z)
				local c = grid[k]
				if c and not used[k] then
					local w = 1
					while x + w <= nx do
						local k2 = K(x + w, y, z)
						if grid[k2] ~= c or used[k2] then break end
						w += 1
					end
					local d = 1
					while z + d <= nz and free_block(c, x, y, z + d, w, 1) do
						d += 1
					end
					local h = 1
					while y + h <= ny and free_block(c, x, y + h, z, w, d) do
						h += 1
					end
					for yy = y, y + h - 1 do
						for zz = z, z + d - 1 do
							for xx = x, x + w - 1 do
								used[K(xx, yy, zz)] = true
							end
						end
					end

					local pos = Vector3.new(
						origin.X + (x - 1 + w * 0.5) * vs,
						origin.Y + (y - 1 + h * 0.5) * vs,
						origin.Z + (z - 1 + d * 0.5) * vs
					)
					local p = PixelCore.make_part(
						folder,
						Vector3.new(w * vs, h * vs, d * vs),
						CFrame.new(pos),
						palette[c].color,
						not no_collide[c],
						not no_shadow[c]
					)
					p.Name = "px_" .. c
					if opts.on_part then opts.on_part(p, c) end
					count += 1
				end
			end
		end
	end

	folder:SetAttribute("parts", count)
	return folder
end

-- camadas: layers[y][z] = string (chars ao longo de X), y=1 embaixo
function PixelCore.from_layers(layers, palette)
	local ny, nz, nx = #layers, #layers[1], #layers[1][1]
	return {
		nx = nx, ny = ny, nz = nz, palette = palette,
		get = function(x, y, z)
			local row = layers[y] and layers[y][z]
			if not row or x > #row then return nil end
			local c = row:sub(x, x)
			if c == " " or c == "." then return nil end
			return c
		end,
	}
end

function PixelCore.world_of_cell(cx, cy, cz)
	return Vector3.new(
		(cx - 0.5) * PixelCore.CELL,
		(cy + 0.5) * PixelCore.CELL,
		(cz - 0.5) * PixelCore.CELL
	)
end

function PixelCore.cell_of_world(p)
	return math.floor(p.X / PixelCore.CELL) + 1,
		math.floor(p.Y / PixelCore.CELL),
		math.floor(p.Z / PixelCore.CELL) + 1
end

return PixelCore
