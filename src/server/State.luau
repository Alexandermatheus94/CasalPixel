-- State.luau
-- casais (duplas), banco compartilhado, reputacao, lotes, persistencia
local State = {}

local Players = game:GetService("Players")
local Config = require(game:GetService("ReplicatedStorage").GameConfig)

local DataStoreService = game:GetService("DataStoreService")
local store = nil
pcall(function()
	store = DataStoreService:GetDataStore("CasalPixel_v1")
end)

local couples = {}
local by_user = {}

State.couples = couples

function State.get(player)
	return by_user[player.UserId]
end

function State.members(couple)
	local list = {}
	for uid in pairs(couple.members) do
		local p = Players:GetPlayerByUserId(uid)
		if p then table.insert(list, p) end
	end
	return list
end

function State.count_members(couple)
	local n = 0
	for _ in pairs(couple.members) do n += 1 end
	return n
end

function State.save(couple)
	if not store then return end
	local plots = {}
	for px in pairs(couple.plots) do table.insert(plots, px) end
	pcall(function()
		store:SetAsync("couple_" .. couple.founder, {
			money = couple.money,
			rep = couple.rep,
			plots = plots,
			cells = couple.cells,
			founder = couple.founder,
			saved_at = os.time(),
		})
	end)
end

local function load(founder_id)
	if not store then return nil end
	local ok, data = pcall(function()
		return store:GetAsync("couple_" .. founder_id)
	end)
	if ok and type(data) == "table" then return data end
	return nil
end

function State.create(player)
	local founder_id = player.UserId
	local c = {
		id = "c_" .. founder_id,
		founder = founder_id,
		members = {},
		money = Config.START_MONEY,
		rep = 0,
		plots = {},
		cells = {},
		open = true,
		dirty = false,
	}
	local saved = load(founder_id)
	if saved then
		c.money = tonumber(saved.money) or c.money
		c.rep = tonumber(saved.rep) or c.rep
		if type(saved.plots) == "table" then
			for _, px in ipairs(saved.plots) do c.plots[tonumber(px)] = true end
		end
		if type(saved.cells) == "table" then
			for k, v in pairs(saved.cells) do c.cells[k] = v end
		end
	end
	couples[c.id] = c
	State.join(c, player)
	return c
end

function State.join(couple, player)
	couple.members[player.UserId] = true
	by_user[player.UserId] = couple
	couple.open = (State.count_members(couple) < 2)
end

function State.leave(player)
	local uid = player.UserId
	local c = by_user[uid]
	by_user[uid] = nil
	if not c then return end
	c.members[uid] = nil
	if State.count_members(c) == 0 then
		State.save(c)
		couples[c.id] = nil
	else
		c.open = true
		State.save(c)
	end
end

function State.find_open()
	for _, c in pairs(couples) do
		if c.open and State.count_members(c) < 2 then return c end
	end
	return nil
end

function State.salary_of(couple)
	return math.floor(6 + couple.rep / 25)
end

function State.snapshot(couple)
	local plots = {}
	for px in pairs(couple.plots) do table.insert(plots, px) end
	table.sort(plots)
	local partner = nil
	for uid in pairs(couple.members) do
		if uid ~= couple.founder then
			local p = Players:GetPlayerByUserId(uid)
			if p then partner = p.Name end
		end
	end
	return {
		money = couple.money,
		rep = couple.rep,
		plots = plots,
		partner = partner,
		salary = State.salary_of(couple),
	}
end

function State.touch(couple)
	couple.dirty = true
end

return State
