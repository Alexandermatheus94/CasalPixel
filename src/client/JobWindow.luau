-- JobWindow.luau
-- lista de empregos + minigames (find / timing)
local JobWindow = {}

local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.GameConfig)
local UiKit = require(script.Parent.UiKit)

local gui, state, remotes, on_snapshot
local root = nil

function JobWindow.init(parent_gui, state_ref, remotes_ref, apply_snapshot)
	gui = parent_gui
	state = state_ref
	remotes = remotes_ref
	on_snapshot = apply_snapshot
end

local function close_root()
	if root then
		root:Destroy()
		root = nil
	end
end

local function resolve(f, job, hits, rounds)
	UiKit.clear(f, { title = true, close = true })
	local back = function()
		JobWindow.open_list()
	end
	if hits <= 0 then
		UiKit.label(f, "Nao rendeu nada dessa vez.", {
			size = UDim2.fromOffset(440, 40), position = UDim2.fromOffset(40, 130),
			color = UiKit.danger, text_size = 20, align = Enum.TextXAlignment.Center,
		})
		UiKit.button(f, "VOLTAR", { size = UDim2.fromOffset(180, 44), position = UDim2.fromOffset(170, 230) }, back)
		return
	end

	local ok, snap, result = remotes.Action:InvokeServer("work", { job = job.id, items = hits, perfect = hits >= rounds })
	if not ok then
		UiKit.label(f, "Nao deu: " .. tostring(snap), {
			size = UDim2.fromOffset(440, 40), position = UDim2.fromOffset(40, 130),
			color = UiKit.danger, text_size = 18, align = Enum.TextXAlignment.Center,
		})
		UiKit.button(f, "VOLTAR", { size = UDim2.fromOffset(180, 44), position = UDim2.fromOffset(170, 230) }, back)
		return
	end
	if on_snapshot then on_snapshot(snap) end

	local payout = result and result.payout or 0
	local rep = result and result.rep or 0
	UiKit.label(f, "Ganhou R$ " .. payout, {
		size = UDim2.fromOffset(440, 46), position = UDim2.fromOffset(40, 100),
		color = UiKit.accent, text_size = 30, align = Enum.TextXAlignment.Center,
	})
	UiKit.label(f, "Reputacao +" .. rep .. "   (" .. hits .. "/" .. rounds .. ")", {
		size = UDim2.fromOffset(440, 30), position = UDim2.fromOffset(40, 150),
		color = UiKit.gold, text_size = 18, align = Enum.TextXAlignment.Center,
	})
	UiKit.button(f, "VOLTAR", { size = UDim2.fromOffset(180, 44), position = UDim2.fromOffset(170, 230) }, back)
end

local function run_find(f, job)
	local rng = Random.new()
	local rounds = job.items
	local done, hits = 0, 0
	local buttons = {}
	local target = ""
	local active = false
	local round_id = 0

	local lbl_target = UiKit.label(f, "Ache o item pedido.", {
		size = UDim2.fromOffset(380, 30), position = UDim2.fromOffset(24, 54),
		text_size = 20, color = UiKit.gold,
	})
	local lbl_info = UiKit.label(f, "0/" .. rounds, {
		size = UDim2.fromOffset(90, 30), position = UDim2.fromOffset(400, 54),
		text_size = 16, align = Enum.TextXAlignment.Right,
	})

	local function finish()
		if root == f then resolve(f, job, hits, rounds) end
	end

	local function next_round()
		if root ~= f then return end
		if done >= rounds then return finish() end
		round_id += 1
		local my = round_id

		local opts = {}
		for _, w in ipairs(job.words) do table.insert(opts, w) end
		for i = #opts, 2, -1 do
			local j = rng:NextInteger(1, i)
			opts[i], opts[j] = opts[j], opts[i]
		end
		target = opts[rng:NextInteger(1, #opts)]
		lbl_target.Text = "Ache: " .. target

		for i, b in ipairs(buttons) do
			local w = opts[i] or "---"
			b.Text = w
			b:SetAttribute("word", w)
			b.BackgroundColor3 = UiKit.panel2
		end
		active = true

		task.delay(2.5, function()
			if my ~= round_id or not active then return end
			active = false
			done += 1
			for _, b in ipairs(buttons) do
				if b:GetAttribute("word") == target then
					b.BackgroundColor3 = UiKit.danger
				end
			end
			lbl_info.Text = hits .. "/" .. rounds
			task.wait(0.35)
			if root == f then next_round() end
		end)
	end

	local function guess(b)
		if not active then return end
		active = false
		round_id += 1
		done += 1
		if b:GetAttribute("word") == target then
			hits += 1
			b.BackgroundColor3 = UiKit.accent
		else
			b.BackgroundColor3 = UiKit.danger
		end
		lbl_info.Text = hits .. "/" .. rounds
		task.delay(0.25, function()
			if root == f then next_round() end
		end)
	end

	for i = 1, 6 do
		local col = (i - 1) % 3
		local row = math.floor((i - 1) / 3)
		local b
		b = UiKit.button(f, "---", {
			size = UDim2.fromOffset(146, 74),
			position = UDim2.fromOffset(24 + col * 158, 100 + row * 86),
			text_size = 18,
		}, function() guess(b) end)
		buttons[i] = b
	end

	next_round()
end

local function run_timing(f, job)
	local rng = Random.new()
	local rounds = job.items
	local done, hits = 0, 0
	local running = false
	local t0 = 0
	local zone_lo, zone_hi = 0.2, 0.42
	local begin_round

	UiKit.label(f, "Pare o ponteiro na area verde.", {
		size = UDim2.fromOffset(380, 30), position = UDim2.fromOffset(24, 54),
		text_size = 18, color = UiKit.gold,
	})
	local lbl_info = UiKit.label(f, "0/" .. rounds, {
		size = UDim2.fromOffset(90, 30), position = UDim2.fromOffset(400, 54),
		text_size = 16, align = Enum.TextXAlignment.Right,
	})

	local bar = UiKit.frame(f, {
		size = UDim2.fromOffset(440, 46), position = UDim2.fromOffset(40, 120),
		color = UiKit.panel2, border = true, thickness = 2,
	})
	local zone = UiKit.frame(bar, {
		size = UDim2.new(0.22, 0, 1, 0), position = UDim2.new(0.2, 0, 0, 0),
		color = UiKit.accent, border = false,
	})
	local marker = UiKit.frame(bar, {
		size = UDim2.fromOffset(8, 46), position = UDim2.fromOffset(0, 0),
		color = UiKit.gold, border = false,
	})

	local function pos_of(t)
		local phase = (t / 1.1) % 2
		if phase <= 1 then return phase end
		return 2 - phase
	end

	local function end_round()
		done += 1
		lbl_info.Text = hits .. "/" .. rounds
		task.wait(0.3)
		marker.BackgroundColor3 = UiKit.gold
		if root ~= f then return end
		if done >= rounds then
			resolve(f, job, hits, rounds)
		else
			begin_round()
		end
	end

	local function press()
		if not running then return end
		running = false
		local p = pos_of(os.clock() - t0)
		marker.Position = UDim2.new(p, -4, 0, 0)
		if p >= zone_lo and p <= zone_hi then
			hits += 1
			marker.BackgroundColor3 = UiKit.accent
		else
			marker.BackgroundColor3 = UiKit.danger
		end
		task.spawn(end_round)
	end

	begin_round = function()
		if root ~= f then return end
		if done >= rounds then return resolve(f, job, hits, rounds) end
		zone_lo = rng:NextNumber(0.05, 0.70)
		zone_hi = zone_lo + 0.22
		zone.Position = UDim2.new(zone_lo, 0, 0, 0)
		zone.Size = UDim2.new(0.22, 0, 1, 0)
		t0 = os.clock()
		running = true
	end

	UiKit.button(f, "PARAR", {
		size = UDim2.fromOffset(200, 52), position = UDim2.fromOffset(160, 230),
		text_size = 22, color = UiKit.gold, text_color = UiKit.panel,
	}, press)

	local conn = RunService.RenderStepped:Connect(function()
		if root ~= f then
			conn:Disconnect()
			return
		end
		if not running then return end
		local dt = os.clock() - t0
		marker.Position = UDim2.new(pos_of(dt), -4, 0, 0)
		if dt > 4.5 then
			running = false
			marker.BackgroundColor3 = UiKit.danger
			task.spawn(end_round)
		end
	end)

	local input_conn = UIS.InputBegan:Connect(function(input, gpe)
		if gpe then return end
		if input.KeyCode == Enum.KeyCode.Space then press() end
	end)

	f.Destroying:Connect(function()
		conn:Disconnect()
		input_conn:Disconnect()
	end)

	begin_round()
end

function JobWindow.start(job)
	close_root()
	local f = UiKit.frame(gui, {
		size = UDim2.fromOffset(520, 380),
		position = UDim2.new(0.5, -260, 0.5, -190),
	})
	root = f
	local title = UiKit.label(f, job.name, {
		size = UDim2.fromOffset(420, 36), position = UDim2.fromOffset(20, 12),
		text_size = 22, color = UiKit.gold,
	})
	title.Name = "title"
	local close = UiKit.button(f, "X", {
		size = UDim2.fromOffset(36, 36), position = UDim2.new(1, -48, 0, 10),
		color = UiKit.danger, text_color = UiKit.text,
	}, function() close_root() end)
	close.Name = "close"

	if job.mode == "find" then
		run_find(f, job)
	else
		run_timing(f, job)
	end
end

function JobWindow.open_list()
	close_root()
	local f = UiKit.frame(gui, {
		size = UDim2.fromOffset(540, 540),
		position = UDim2.new(0.5, -270, 0.5, -270),
	})
	root = f
	local title = UiKit.label(f, "EMPREGOS DO CASAL", {
		size = UDim2.fromOffset(420, 34), position = UDim2.fromOffset(18, 12),
		text_size = 22, color = UiKit.gold,
	})
	title.Name = "title"
	local close = UiKit.button(f, "X", {
		size = UDim2.fromOffset(36, 36), position = UDim2.new(1, -48, 0, 10),
		color = UiKit.danger, text_color = UiKit.text,
	}, function() close_root() end)
	close.Name = "close"

	local y = 54
	for _, job in ipairs(Config.Jobs) do
		local unlocked = state.rep >= job.unlock
		local row = UiKit.frame(f, {
			size = UDim2.new(1, -32, 0, 58), position = UDim2.fromOffset(16, y),
			color = UiKit.panel2, border = true, thickness = 2,
		})
		local txt = job.name .. "  R$ " .. job.payMin .. "-" .. job.payMax .. "  +" .. job.rep .. " rep"
		if not unlocked then
			txt = txt .. "  (rep " .. job.unlock .. ")"
		end
		UiKit.label(row, txt, {
			size = UDim2.new(1, -150, 0, 28), position = UDim2.fromOffset(10, 4),
			text_size = 14, color = unlocked and UiKit.text or UiKit.dim,
		})
		UiKit.label(row, job.desc, {
			size = UDim2.new(1, -150, 0, 20), position = UDim2.fromOffset(10, 32),
			text_size = 12, color = UiKit.dim,
		})
		UiKit.button(row, unlocked and "JOGAR" or "BLOQUEADO", {
			size = UDim2.fromOffset(116, 38),
			position = UDim2.new(1, -126, 0.5, -19),
			color = unlocked and UiKit.accent or UiKit.panel,
			text_color = unlocked and UiKit.panel or UiKit.dim,
			text_size = 14,
		}, function()
			if state.rep >= job.unlock then
				JobWindow.start(job)
			end
		end)
		y += 62
	end
end

return JobWindow
