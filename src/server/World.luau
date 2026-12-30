-- World.luau
-- constroi a rua inteira, os lotes, as lojas de emprego, arvores e postes
local RS = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local Pixel = require(RS.PixelCore)
local Config = require(RS.GameConfig)
local StreetMaps = require(RS.StreetMaps)

local World = {}
local V = Pixel.VOXEL
local signs = {}

local SHOP_WALLS = { "c", "e", "f", "g", "o", "b", "x" }
local SHOP_ROOFS = { "t", "z", "t", "z", "t", "z", "t" }

local function road_part(parent)
	local nx = math.floor(Config.ROAD_LEN / V)
	local spec = {
		nx = nx, ny = 1, nz = 14, palette = Pixel.World,
		get = function(x, y, z)
			if z <= 3 or z >= 12 then
				if z == 3 or z == 12 then return "c" end
				return "C"
			end
			if (z == 7 or z == 8) and (math.floor((x - 1) / 2) % 3 == 0) then return "Y" end
			if ((x * 7919 + z * 104729) % 97) < 3 then return "S" end
			return "A"
		end,
	}
	Pixel.build(spec, Vector3.new(0, 0, -14), { parent = parent, name = "Rua" })
end

local function make_sign(parent, px, wx)
	local price = Config.plot_price(px)

	local post = Pixel.make_part(
		parent, Vector3.new(0.5, 4, 0.5),
		CFrame.new(wx + 2, 4, 13.2),
		Color3.fromRGB(56, 56, 66), true, false
	)
	post.Name = "SignPost" .. px

	local panel = Pixel.make_part(
		parent, Vector3.new(6, 2.6, 0.4),
		CFrame.new(wx + 2, 7.4, 13.2),
		Color3.fromRGB(26, 24, 36), false, false
	)
	panel.Name = "SignPanel" .. px

	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	sg.Parent = panel

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.Code
	lbl.TextScaled = true
	lbl.TextColor3 = Color3.fromRGB(246, 208, 96)
	lbl.Text = "LOTE " .. px .. "\nR$ " .. price
	lbl.Parent = sg
	signs[px] = lbl
end

local function plots_part(parent)
	for px = 1, Config.PLOT_COUNT do
		local wx = (px - 1) * (Config.PLOT_W + Config.PLOT_GAP) * Pixel.CELL
		local spec = {
			nx = Config.PLOT_W, ny = 1, nz = Config.PLOT_W, palette = Pixel.World,
			get = function(x, y, z)
				if x == 1 or x == Config.PLOT_W or z == 1 or z == Config.PLOT_W then return "D" end
				if ((x * 37 + z * 61 + px * 13) % 29) < 3 then return "g" end
				return "G"
			end,
		}
		Pixel.build(spec, Vector3.new(wx, 0, 14), { parent = parent, name = "Lote" .. px })
		make_sign(parent, px, wx)
	end
end

local function make_prompt(parent, job, x0)
	local base = Pixel.make_part(
		parent, Vector3.new(4, 2, 1),
		CFrame.new(x0 + 10, 4.5, -12.6),
		Color3.fromRGB(246, 208, 96), false, false
	)
	base.Transparency = 0.75
	base.Name = "Station_" .. job.id

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Trabalhar"
	prompt.ObjectText = job.name
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("jobId", job.id)
	prompt.Parent = base

	local tag = Pixel.make_part(
		parent, Vector3.new(1, 1, 1),
		CFrame.new(x0 + 10, 15, -14),
		Color3.fromRGB(255, 255, 255), false, false
	)
	tag.Transparency = 1
	tag.CanQuery = false
	tag.Name = "Tag_" .. job.id

	local bg = Instance.new("BillboardGui")
	bg.Size = UDim2.fromOffset(240, 54)
	bg.StudsOffset = Vector3.new(0, 0, 0)
	bg.MaxDistance = 110
	bg.AlwaysOnTop = false
	bg.Parent = tag

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundColor3 = Color3.fromRGB(26, 24, 36)
	lbl.BackgroundTransparency = 0.15
	lbl.BorderSizePixel = 0
	lbl.Font = Enum.Font.Code
	lbl.TextScaled = true
	lbl.TextColor3 = Color3.fromRGB(236, 232, 248)
	local lock = "BLOQUEADO (rep " .. job.unlock .. ")"
	if job.unlock == 0 then
		lock = "R$ " .. job.payMin .. "-" .. job.payMax
	else
		lock = "R$ " .. job.payMin .. "-" .. job.payMax .. " | rep " .. job.unlock
	end
	lbl.Text = job.name .. "\n" .. lock
	lbl.Parent = bg
end

local function shops_part(parent)
	for i, job in ipairs(Config.Jobs) do
		local x0 = 14 + (i - 1) * 34
		local spec = StreetMaps.block_spec(10, 12, 7, SHOP_WALLS[i] or "a", SHOP_ROOFS[i] or "t")
		Pixel.build(spec, Vector3.new(x0, 0, -38), { parent = parent, name = "Loja" .. job.id })
		make_prompt(parent, job, x0)
	end
end

local function props_part(parent)
	local function tree(pos)
		Pixel.build(StreetMaps.tree_spec(4), Vector3.new(pos.X - 5, 0, pos.Z - 5), {
			parent = parent, name = "Arvore",
			no_collide = { F = true, f = true },
		})
	end

	local function lamp(pos)
		Pixel.build(StreetMaps.lamp_spec(), Vector3.new(pos.X - 1, 0, pos.Z - 1), {
			parent = parent, name = "Poste",
			on_part = function(part, c)
				if c == "l" then
					local light = Instance.new("PointLight")
					light.Color = Color3.fromRGB(255, 232, 170)
					light.Range = 22
					light.Brightness = 2
					light.Parent = part
				end
			end,
		})
	end

	for i = 0, 9 do
		local tx = 14 + i * 26
		tree(Vector3.new(tx, 0, 12.5))
		lamp(Vector3.new(tx + 13, 0, 12.5))
		tree(Vector3.new(tx + 4, 0, -12.0))
		lamp(Vector3.new(tx + 17, 0, -12.0))
	end
end

local function spawn_part(parent)
	local sp = Instance.new("SpawnLocation")
	sp.Name = "SpawnInicio"
	sp.Anchored = true
	sp.Size = Vector3.new(6, 1, 6)
	sp.Position = Vector3.new(6, 2.5, -11)
	sp.Neutral = true
	sp.Transparency = 0.35
	sp.Color = Color3.fromRGB(46, 44, 60)
	sp.TopSurface = Enum.SurfaceType.Smooth
	sp.BottomSurface = Enum.SurfaceType.Smooth
	sp.Parent = parent
end

function World.build()
	Lighting.ClockTime = 14.5
	Lighting.Brightness = 2
	Lighting.Ambient = Color3.fromRGB(96, 96, 116)
	Lighting.OutdoorAmbient = Color3.fromRGB(126, 126, 146)
	Lighting.FogEnd = 400

	local root = Instance.new("Folder")
	root.Name = "Neighborhood"
	root.Parent = workspace

	local build = Instance.new("Folder")
	build.Name = "PixelBuild"
	build.Parent = workspace

	road_part(root)
	plots_part(root)
	shops_part(root)
	props_part(root)
	spawn_part(root)
end

function World.refresh_signs(couple)
	local names = {}
	for uid in pairs(couple.members) do
		local p = game:GetService("Players"):GetPlayerByUserId(uid)
		if p then table.insert(names, p.Name) end
	end
	local label = #names > 0 and table.concat(names, " & ") or "Casal"
	for px in pairs(couple.plots) do
		local lbl = signs[px]
		if lbl then
			lbl.TextColor3 = Color3.fromRGB(126, 224, 132)
			lbl.Text = "LOTE " .. px .. "\n" .. label
		end
	end
end

return World
