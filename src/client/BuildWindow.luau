-- BuildWindow.luau
-- painel de construcao + raycaster de blocos (modo construcao)
local BuildWindow = {}

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.GameConfig)
local Pixel = require(RS.PixelCore)
local StreetMaps = require(RS.StreetMaps)
local UiKit = require(script.Parent.UiKit)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui, state, remotes, on_snapshot
local panel = nil
local building = false
local erase = false
local block = "a"
local furniture = nil
local ghost = nil
local render_conn = nil
local input_conn = nil
local hint_label = nil
local hint_token = 0
local last_demolish = 0

local BLOCK_ORDER = { "a", "b", "c", "d", "e", "f", "g", "o", "x", "k", "j", "q", "t", "z", "p" }

function BuildWindow.init(parent_gui, state_ref, remotes_ref, apply_snapshot)
	gui = parent_gui
	state = state_ref
	remotes = remotes_ref
	on_snapshot = apply_snapshot

	hint_label = UiKit.label(gui, "", {
		size = UDim2.fromOffset(720, 30),
		position = UDim2.new(0.5, -360, 1, -70),
		text_size = 18,
		align = Enum.TextXAlignment.Center,
	})
end

function BuildWindow.hint(text, bad)
	if not hint_label then return end
	hint_token += 1
	local my = hint_token
	hint_label.Text = text
	hint_label.TextColor3 = bad and UiKit.danger or UiKit.accent
	task.delay(2.6, function()
		if my == hint_token then hint_label.Text = "" end
	end)
end

local function has_plot(px)
	return table.find(state.plots, px) ~= nil
end

local function owns_cell(cx, cz)
	local px = Config.plot_of_cell(cx, cz)
	return px ~= nil and table.find(state.plots, px) ~= nil
end

local function next_plot()
	for px = 1, Config.PLOT_COUNT do
		if not has_plot(px) then return px end
	end
	return nil
end

local function blueprint_cost()
	local spec = StreetMaps.block_spec(8, 6, 6, "a", "t")
	local total = 0
	for y = 1, spec.ny do
		for z = 1, spec.nz do
			for x = 1, spec.nx do
				local c = spec.get(x, y, z)
				if c and Pixel.Blocks[c] then
					total += Pixel.Blocks[c].cost
				end
			end
		end
	end
	return total
end

local function is_light(c)
	return (0.299 * c.R + 0.587 * c.G + 0.114 * c.B) > 0.5
end

local function pick_cell()
	local cam = workspace.CurrentCamera
	if not cam then return nil end
	local m = UIS:GetMouseLocation()
	local ray = cam:ViewportPointToRay(m.X, m.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local filter = {}
	if ghost then table.insert(filter, ghost) end
	if player.Character then table.insert(filter, player.Character) end
	params.FilterDescendantsInstances = filter
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 400, params)
	if not hit then return nil end

	local attr = hit.Instance:GetAttribute("pxcell")
	if attr then
		local cx, cy, cz = string.match(attr, "(%-?%d+):(%-?%d+):(%-?%d+)")
		cx, cy, cz = tonumber(cx), tonumber(cy), tonumber(cz)
		if not cx then return nil end
		local n = hit.Normal
		if math.abs(n.Y) >= math.abs(n.X) and math.abs(n.Y) >= math.abs(n.Z) then
			cy += (n.Y > 0) and 1 or -1
		elseif math.abs(n.X) >= math.abs(n.Z) then
			cx += (n.X > 0) and 1 or -1
		else
			cz += (n.Z > 0) and 1 or -1
		end
		return cx, cy, cz, attr, hit.Instance
	end

	local p = hit.Position + hit.Normal * 0.5
	local cx, _, cz = Pixel.cell_of_world(p)
	return cx, 1, cz, nil, hit.Instance
end

local function far_from_character(cx, cz)
	local char = player.Character
	if not char then return false end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local p = root.Position
	local dx = (cx - 0.5) * Pixel.CELL - p.X
	local dz = (cz - 0.5) * Pixel.CELL - p.Z
	return (dx * dx + dz * dz) > 90 * 90
end

local refresh_panel

local function do_action(action, payload, ok_text)
	local ok, data = remotes.Action:InvokeServer(action, payload)
	if ok then
		if on_snapshot and type(data) == "table" then on_snapshot(data) end
		if ok_text then BuildWindow.hint(ok_text) end
	else
		BuildWindow.hint(tostring(data), true)
	end
	refresh_panel()
	return ok, data
end

local function close_panel()
	if panel then
		panel:Destroy()
		panel = nil
	end
end

local function send_clear(instance)
	local attr = instance and instance:GetAttribute("pxcell")
	if not attr then
		BuildWindow.hint("clique num bloco seu para apagar", true)
		return
	end
	local cx, cy, cz = string.match(attr, "(%-?%d+):(%-?%d+):(%-?%d+)")
	cx, cy, cz = tonumber(cx), tonumber(cy), tonumber(cz)
	if not cx then return end
	if far_from_character(cx, cz) then
		BuildWindow.hint("longe demais", true)
		return
	end
	local ok, data = remotes.Action:InvokeServer("clear_cell", { cx = cx, cy = cy, cz = cz })
	if ok then
		if on_snapshot and type(data) == "table" then on_snapshot(data) end
	else
		BuildWindow.hint(tostring(data), true)
	end
	refresh_panel()
end

local function on_click()
	local m = UIS:GetMouseLocation()
	local objs = playerGui:GetGuiObjectsAtPosition(m.X, m.Y)
	if objs and #objs > 0 then return end

	local cx, cy, cz, attr, inst = pick_cell()
	if not cx then return end

	if erase then
		send_clear(inst)
		return
	end
	if not owns_cell(cx, cz) then
		BuildWindow.hint("esse terreno nao e seu", true)
		return
	end
	if far_from_character(cx, cz) then
		BuildWindow.hint("longe demais", true)
		return
	end

	if furniture then
		do_action("furniture", { item = furniture, cx = cx, cy = cy, cz = cz }, "movel colocado")
	else
		do_action("set_cell", { cx = cx, cy = cy, cz = cz, block = block }, "bloco colocado")
	end
end

function BuildWindow.set_building(on)
	building = on
	if on then
		if not ghost then
			ghost = Instance.new("Part")
			ghost.Name = "GhostBlock"
			ghost.Anchored = true
			ghost.CanCollide = false
			ghost.CanQuery = false
			ghost.CanTouch = false
			ghost.Material = Enum.Material.SmoothPlastic
			ghost.Size = Vector3.new(Pixel.CELL, Pixel.CELL, Pixel.CELL)
			ghost.Transparency = 0.55
			ghost.Parent = workspace
		end
		if not render_conn then
			render_conn = RunService.RenderStepped:Connect(function()
				if not building or not ghost then return end
				local cx, cy, cz = pick_cell()
				if not cx then
					ghost.Transparency = 1
					return
				end
				ghost.Transparency = 0.55
				ghost.CFrame = CFrame.new(Pixel.world_of_cell(cx, cy, cz))
				if erase then
					ghost.Color = UiKit.danger
				elseif furniture then
					local item = Config.furniture_by_id(furniture)
					ghost.Size = Vector3.new(
						(item and item.boxes[1][4] or 1) * Pixel.CELL,
						Pixel.CELL,
						(item and item.boxes[1][6] or 1) * Pixel.CELL
					)
					ghost.Color = UiKit.gold
				else
					ghost.Size = Vector3.new(Pixel.CELL, Pixel.CELL, Pixel.CELL)
					local info = Pixel.Blocks[block]
					ghost.Color = info and info.color or Color3.new(1, 1, 1)
				end
			end)
		end
		if not input_conn then
			input_conn = UIS.InputBegan:Connect(function(input, gpe)
				if gpe or not building then return end
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					on_click()
				elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
					local _, _, _, _, inst = pick_cell()
					send_clear(inst)
				end
			end)
		end
		BuildWindow.hint("clique para colocar, botao direito apaga")
	else
		if render_conn then
			render_conn:Disconnect()
			render_conn = nil
		end
		if input_conn then
			input_conn:Disconnect()
			input_conn = nil
		end
		if ghost then
			ghost:Destroy()
			ghost = nil
		end
	end
	refresh_panel()
end

local function open_panel()
	close_panel()
	panel = UiKit.frame(gui, {
		size = UDim2.fromOffset(336, 560),
		position = UDim2.new(1, -350, 0.5, -280),
	})
	UiKit.label(panel, "CONSTRUIR", {
		size = UDim2.fromOffset(200, 30), position = UDim2.fromOffset(14, 10),
		text_size = 22, color = UiKit.gold,
	})
	UiKit.button(panel, "X", {
		size = UDim2.fromOffset(32, 32), position = UDim2.new(1, -42, 0, 8),
		color = UiKit.danger, text_color = UiKit.text,
	}, close_panel)

	local sf = Instance.new("ScrollingFrame")
	sf.Size = UDim2.new(1, -16, 1, -54)
	sf.Position = UDim2.fromOffset(8, 46)
	sf.BackgroundTransparency = 1
	sf.BorderSizePixel = 0
	sf.ScrollBarThickness = 6
	sf.ScrollBarImageColor3 = UiKit.border
	sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sf.CanvasSize = UDim2.new(0, 0, 0, 0)
	sf.Parent = panel

	local y = 0
	local function full(text, color, text_color, onclick)
		local b = UiKit.button(sf, text, {
			size = UDim2.fromOffset(296, 36), position = UDim2.fromOffset(2, y),
			color = color, text_color = text_color, text_size = 14,
		}, onclick)
		y += 42
		return b
	end

	local owned = #state.plots
	local np = next_plot()
	if np then
		full("COMPRAR LOTE " .. np .. "  R$ " .. Config.plot_price(np), UiKit.panel2, UiKit.text, function()
			do_action("buy_plot", { plot = np }, "lote " .. np .. " agora e do casal")
		end)
	else
		full("TODOS OS LOTES SAO SEUS", UiKit.panel, UiKit.dim, function()
			BuildWindow.hint("voce ja tem todos os lotes")
		end)
	end

	full("CASA PRONTA  R$ " .. blueprint_cost(), UiKit.panel2, UiKit.text, function()
		do_action("blueprint", {}, "casa construida")
	end)

	local pinfo = Pixel.Blocks[block]
	full("PINTAR PAREDES (" .. pinfo.name .. ")", UiKit.panel2, UiKit.text, function()
		if pinfo.cat ~= "wall" then
			BuildWindow.hint("escolha uma cor de parede para pintar", true)
			return
		end
		do_action("paint_walls", { block = block }, "paredes pintadas")
	end)

	full("APAGAR TUDO (2 cliques)", UiKit.panel2, UiKit.danger, function()
		if os.clock() - last_demolish < 3 then
			last_demolish = 0
			do_action("demolish", {}, "terreno limpo")
		else
			last_demolish = os.clock()
			BuildWindow.hint("clique de novo em ate 3s para apagar tudo", true)
		end
	end)

	full(building and "MODO CONSTRUCAO: ON" or "MODO CONSTRUCAO: OFF", building and UiKit.accent or UiKit.panel2, building and UiKit.panel or UiKit.text, function()
		BuildWindow.set_building(not building)
	end)

	full(erase and "BORRACHA: ON" or "BORRACHA: OFF", erase and UiKit.danger or UiKit.panel2, UiKit.text, function()
		erase = not erase
		refresh_panel()
	end)

	y += 6
	UiKit.label(sf, "BLOCOS  (lote " .. owned .. "/" .. Config.PLOT_COUNT .. ")", {
		size = UDim2.fromOffset(290, 24), position = UDim2.fromOffset(4, y), text_size = 14, color = UiKit.gold,
	})
	y += 26

	for i, id in ipairs(BLOCK_ORDER) do
		local info = Pixel.Blocks[id]
		local col = (i - 1) % 3
		local row = math.floor((i - 1) / 3)
		local selected = (block == id and not furniture)
		local b = UiKit.button(sf, info.name .. " " .. info.cost, {
			size = UDim2.fromOffset(94, 40),
			position = UDim2.fromOffset(2 + col * 98, y + row * 44),
			color = info.color,
			text_color = is_light(info.color) and UiKit.panel or UiKit.text,
			text_size = 12,
			hover = selected and UiKit.gold or UiKit.border,
		}, function()
			block = id
			furniture = nil
			refresh_panel()
		end)
		if selected then
			b.BackgroundColor3 = info.color
		end
	end
	y += math.ceil(#BLOCK_ORDER / 3) * 44 + 8

	UiKit.label(sf, "MOVEIS", {
		size = UDim2.fromOffset(290, 24), position = UDim2.fromOffset(4, y), text_size = 14, color = UiKit.gold,
	})
	y += 26

	for i, item in ipairs(Config.Furniture) do
		local col = (i - 1) % 2
		local row = math.floor((i - 1) / 2)
		local selected = (furniture == item.id)
		UiKit.button(sf, item.name .. "  R$ " .. item.cost, {
			size = UDim2.fromOffset(146, 36),
			position = UDim2.fromOffset(2 + col * 150, y + row * 40),
			color = selected and UiKit.gold or UiKit.panel2,
			text_color = selected and UiKit.panel or UiKit.text,
			text_size = 13,
		}, function()
			furniture = item.id
			refresh_panel()
		end)
	end
	y += math.ceil(#Config.Furniture / 2) * 40 + 10
	sf.CanvasSize = UDim2.new(0, 0, 0, y)
end

refresh_panel = function()
	if panel then
		open_panel()
	end
end

function BuildWindow.toggle_panel()
	if panel then
		close_panel()
	else
		open_panel()
	end
end

function BuildWindow.refresh()
	refresh_panel()
end

return BuildWindow
