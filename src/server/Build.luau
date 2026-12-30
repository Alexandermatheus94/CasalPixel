-- Build.luau
-- lotes, colocacao de blocos, pintura, casa pronta, demoliracao e moveis
local RS = game:GetService("ReplicatedStorage")
local Pixel = require(RS.PixelCore)
local Config = require(RS.GameConfig)
local StreetMaps = require(RS.StreetMaps)

local Build = {}
local State = nil
local parts_of = {}

local function get_folder()
	local f = workspace:FindFirstChild("PixelBuild")
	if not f then
		f = Instance.new("Folder")
		f.Name = "PixelBuild"
		f.Parent = workspace
	end
	return f
end

function Build.bind(state)
	State = state
end

local function cell_key(cx, cy, cz)
	return cx .. ":" .. cy .. ":" .. cz
end
Build.cell_key = cell_key

local function spawn_part(couple, cx, cy, cz, id)
	local info = Pixel.Blocks[id]
	if not info then return nil end
	local p = Pixel.make_part(
		get_folder(),
		Vector3.new(Pixel.CELL, Pixel.CELL, Pixel.CELL),
		CFrame.new(Pixel.world_of_cell(cx, cy, cz)),
		info.color,
		true,
		true
	)
	p.Name = "px_" .. id
	p:SetAttribute("pxcell", cell_key(cx, cy, cz))
	p:SetAttribute("couple", couple.id)
	p:SetAttribute("block", id)

	local list = parts_of[couple.id]
	if not list then
		list = {}
		parts_of[couple.id] = list
	end
	list[cell_key(cx, cy, cz)] = p
	return p
end

function Build.rebuild(couple)
	-- limpa Parts antigos do casal (rejoin no mesmo servidor)
	for _, obj in ipairs(get_folder():GetChildren()) do
		if obj:GetAttribute("couple") == couple.id then
			obj:Destroy()
		end
	end
	local list = {}
	parts_of[couple.id] = list
	for k, id in pairs(couple.cells) do
		local cx, cy, cz = string.match(k, "(%-?%d+):(%-?%d+):(%-?%d+)")
		if cx then
			spawn_part(couple, tonumber(cx), tonumber(cy), tonumber(cz), id)
		end
	end
end

function Build.owns_cell(couple, cx, cz)
	local px = Config.plot_of_cell(cx, cz)
	return px ~= nil and couple.plots[px] == true
end

function Build.set_cell(couple, cx, cy, cz, id)
	if type(cx) ~= "number" or type(cy) ~= "number" or type(cz) ~= "number" then
		return false, "celula invalida"
	end
	local info = Pixel.Blocks[id]
	if not info then return false, "bloco invalido" end
	if cy < 1 or cy > Config.MAX_BUILD_Y then return false, "altura fora do limite" end
	if not Build.owns_cell(couple, cx, cz) then return false, "voce nao e dono desse lote" end
	local k = cell_key(cx, cy, cz)
	if couple.cells[k] then return false, "celula ocupada" end
	if couple.money < info.cost then return false, "sem dinheiro" end

	couple.money -= info.cost
	couple.cells[k] = id
	spawn_part(couple, cx, cy, cz, id)
	State.touch(couple)
	return true
end

function Build.clear_cell(couple, cx, cy, cz)
	if type(cx) ~= "number" or type(cy) ~= "number" or type(cz) ~= "number" then
		return false, "celula invalida"
	end
	if not Build.owns_cell(couple, cx, cz) then return false, "voce nao e dono desse lote" end
	local k = cell_key(cx, cy, cz)
	local id = couple.cells[k]
	if not id then return false, "nada aqui" end

	couple.cells[k] = nil
	local list = parts_of[couple.id]
	if list and list[k] then
		if list[k].Parent then list[k]:Destroy() end
		list[k] = nil
	end
	local info = Pixel.Blocks[id]
	couple.money += math.floor(info.cost * 0.5)
	State.touch(couple)
	return true
end

function Build.paint_walls(couple, new_id)
	local info = Pixel.Blocks[new_id]
	if not info or info.cat ~= "wall" then return false, "cor invalida para pintura" end
	local targets = {}
	for k, id in pairs(couple.cells) do
		local old = Pixel.Blocks[id]
		if old and old.cat == "wall" and id ~= new_id then
			table.insert(targets, k)
		end
	end
	if #targets == 0 then return false, "nao ha paredes para pintar" end
	if couple.money < #targets then return false, "pintura custa R$ " .. #targets end

	couple.money -= #targets
	local list = parts_of[couple.id]
	for _, k in ipairs(targets) do
		couple.cells[k] = new_id
		local p = list and list[k]
		if p and p.Parent then
			p.Color = info.color
			p.Name = "px_" .. new_id
			p:SetAttribute("block", new_id)
		end
	end
	State.touch(couple)
	return true, #targets
end

function Build.demolish(couple)
	local list = parts_of[couple.id] or {}
	for k, p in pairs(list) do
		if p and p.Parent then p:Destroy() end
		list[k] = nil
	end
	couple.cells = {}
	State.touch(couple)
	return true
end

function Build.buy_plot(couple, px)
	px = tonumber(px)
	if not px or px ~= math.floor(px) then return false, "lote invalido" end
	if px < 1 or px > Config.PLOT_COUNT then return false, "lote invalido" end
	if couple.plots[px] then return false, "esse lote ja e seu" end
	local price = Config.plot_price(px)
	if couple.money < price then return false, "faltam R$ " .. (price - couple.money) end
	couple.money -= price
	couple.plots[px] = true
	State.touch(couple)
	return true, price
end

function Build.blueprint(couple)
	local px = nil
	for p in pairs(couple.plots) do
		if px == nil or p < px then px = p end
	end
	if not px then return false, "compre um lote primeiro" end

	local ox, oz = Config.plot_cell_origin(px)
	local c0x = ox + math.floor((Config.PLOT_W - 8) / 2)
	local c0z = oz + math.floor((Config.PLOT_W - 6) / 2)
	local spec = StreetMaps.block_spec(8, 6, 6, "a", "t")
	local total = 0
	local cells = {}
	for y = 1, spec.ny do
		for z = 1, spec.nz do
			for x = 1, spec.nx do
				local c = spec.get(x, y, z)
				if c and Pixel.Blocks[c] then
					local cx, cy, cz = c0x + x - 1, y, c0z + z - 1
					if not couple.cells[cell_key(cx, cy, cz)] then
						total += Pixel.Blocks[c].cost
						table.insert(cells, { cx, cy, cz, c })
					end
				end
			end
		end
	end
	if #cells == 0 then return false, "sem espaco livre nesse lote" end
	if couple.money < total then return false, "a casa custa R$ " .. total end

	couple.money -= total
	for _, c in ipairs(cells) do
		couple.cells[cell_key(c[1], c[2], c[3])] = c[4]
		spawn_part(couple, c[1], c[2], c[3], c[4])
	end
	State.touch(couple)
	return true, total
end

function Build.place_furniture(couple, item_id, cx, cy, cz)
	local item = Config.furniture_by_id(item_id)
	if not item then return false, "item invalido" end
	if type(cx) ~= "number" or type(cz) ~= "number" then return false, "celula invalida" end
	if not Build.owns_cell(couple, cx, cz) then return false, "voce nao e dono desse lote" end
	if couple.money < item.cost then return false, "sem dinheiro" end

	for _, b in ipairs(item.boxes) do
		local bx, bz = cx + b[1], cz + b[3]
		for ix = 0, b[4] - 1 do
			for iz = 0, b[6] - 1 do
				if not Build.owns_cell(couple, bx + ix, bz + iz) then
					return false, "a peca passa do seu terreno"
				end
			end
		end
	end

	couple.money -= item.cost
	local list = parts_of[couple.id]
	if not list then
		list = {}
		parts_of[couple.id] = list
	end
	for _, b in ipairs(item.boxes) do
		local info = Pixel.Blocks[b[7]]
		if info then
			local center = Vector3.new(
				(cx - 1 + b[1] + b[4] * 0.5) * Pixel.CELL,
				(cy + b[2] + b[5] * 0.5) * Pixel.CELL,
				(cz - 1 + b[3] + b[6] * 0.5) * Pixel.CELL
			)
			local p = Pixel.make_part(
				get_folder(),
				Vector3.new(b[4] * Pixel.CELL, b[5] * Pixel.CELL, b[6] * Pixel.CELL),
				CFrame.new(center),
				info.color,
				true,
				true
			)
			p.Name = "furn_" .. item.id
			p:SetAttribute("couple", couple.id)
			p:SetAttribute("furniture", item.id)
		end
	end
	State.touch(couple)
	return true
end

return Build
