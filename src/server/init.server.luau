-- init.server.luau  (Script principal do servidor)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Net = require(RS.Net)
local Config = require(RS.GameConfig)
local World = require(script.World)
local State = require(script.State)
local Economy = require(script.Economy)
local Build = require(script.Build)

Build.bind(State)

local remotes = Net.server()

World.build()

local function push_state(couple, except_player)
	local snap = State.snapshot(couple)
	for _, p in ipairs(State.members(couple)) do
		if p ~= except_player then
			remotes.Sync:FireClient(p, snap)
		end
	end
end
State.push = push_state

local function assign_player(player)
	local couple = State.find_open()
	if couple then
		State.join(couple, player)
	else
		couple = State.create(player)
	end
	Build.rebuild(couple)
	World.refresh_signs(couple)
	return couple
end

local handlers = {}

function handlers.buy_plot(couple, payload)
	local ok, err = Build.buy_plot(couple, payload.plot)
	if not ok then return false, err end
	World.refresh_signs(couple)
	return true, State.snapshot(couple)
end

function handlers.set_cell(couple, payload)
	local ok, err = Build.set_cell(couple, tonumber(payload.cx), tonumber(payload.cy), tonumber(payload.cz), payload.block)
	if not ok then return false, err end
	return true, State.snapshot(couple)
end

function handlers.clear_cell(couple, payload)
	local ok, err = Build.clear_cell(couple, tonumber(payload.cx), tonumber(payload.cy), tonumber(payload.cz))
	if not ok then return false, err end
	return true, State.snapshot(couple)
end

function handlers.paint_walls(couple, payload)
	local ok, res = Build.paint_walls(couple, payload.block)
	if not ok then return false, res end
	return true, State.snapshot(couple)
end

function handlers.demolish(couple, payload)
	Build.demolish(couple)
	return true, State.snapshot(couple)
end

function handlers.blueprint(couple, payload)
	local ok, res = Build.blueprint(couple)
	if not ok then return false, res end
	return true, State.snapshot(couple)
end

function handlers.furniture(couple, payload)
	local ok, err = Build.place_furniture(couple, payload.item, tonumber(payload.cx), tonumber(payload.cy) or 1, tonumber(payload.cz))
	if not ok then return false, err end
	return true, State.snapshot(couple)
end

function handlers.work(couple, payload, player)
	local job = Economy.job_by_id(payload.job)
	local result, err = Economy.work(couple, job, payload.items, payload.perfect)
	if not result then return false, err end
	return true, State.snapshot(couple), result
end

function handlers.state(couple)
	return true, State.snapshot(couple)
end

remotes.Action.OnServerInvoke = function(player, action, payload)
	local couple = State.get(player)
	if not couple then return false, "sem casal" end
	payload = type(payload) == "table" and payload or {}
	local h = handlers[action]
	if not h then return false, "acao desconhecida" end
	local ok, a, b = h(couple, payload, player)
	if ok then
		push_state(couple, player)
	end
	return ok, a, b
end

Players.PlayerAdded:Connect(function(player)
	local couple = assign_player(player)
	remotes.Sync:FireClient(player, State.snapshot(couple))
	push_state(couple, player)
end)

Players.PlayerRemoving:Connect(function(player)
	State.leave(player)
end)

task.spawn(function()
	while true do
		task.wait(Config.SALARY_TICK)
		for _, couple in pairs(State.couples) do
			if State.count_members(couple) > 0 then
				couple.money += State.salary_of(couple)
				State.touch(couple)
				push_state(couple, nil)
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(60)
		for _, couple in pairs(State.couples) do
			if couple.dirty then
				State.save(couple)
				couple.dirty = false
			end
		end
	end
end)

game:BindToClose(function()
	for _, couple in pairs(State.couples) do
		State.save(couple)
	end
end)
