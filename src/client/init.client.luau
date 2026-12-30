-- init.client.luau  (LocalScript principal do cliente)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Net = require(RS.Net)
local UiKit = require(script.UiKit)
local JobWindow = require(script.JobWindow)
local BuildWindow = require(script.BuildWindow)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remotes = Net.client()

local state = { money = 0, rep = 0, plots = {}, salary = 0, partner = nil }

local gui = Instance.new("ScreenGui")
gui.Name = "PixelHud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local lbl_money, lbl_rep, lbl_salary, lbl_couple

local function refresh_top()
	if lbl_money then lbl_money.Text = "R$ " .. state.money end
	if lbl_rep then lbl_rep.Text = "REP " .. state.rep end
	if lbl_salary then lbl_salary.Text = "SALARIO +" .. state.salary .. "/45s" end
	if lbl_couple then
		if state.partner then
			lbl_couple.Text = player.Name .. " & " .. state.partner
		else
			lbl_couple.Text = player.Name .. " (solo)"
		end
	end
end

local function merge(snap)
	if type(snap) ~= "table" then return end
	state.money = snap.money or state.money
	state.rep = snap.rep or state.rep
	state.plots = snap.plots or state.plots
	state.salary = snap.salary or state.salary
	state.partner = snap.partner
	refresh_top()
	BuildWindow.refresh()
end

local top = UiKit.frame(gui, {
	size = UDim2.fromOffset(760, 46),
	position = UDim2.new(0.5, -380, 0, 10),
})
lbl_money = UiKit.label(top, "R$ 0", {
	size = UDim2.fromOffset(170, 46), position = UDim2.fromOffset(14, 0),
	text_size = 24, color = UiKit.accent,
})
lbl_rep = UiKit.label(top, "REP 0", {
	size = UDim2.fromOffset(120, 46), position = UDim2.fromOffset(196, 0),
	text_size = 20, color = UiKit.gold,
})
lbl_salary = UiKit.label(top, "SALARIO +0/45s", {
	size = UDim2.fromOffset(200, 46), position = UDim2.fromOffset(326, 0),
	text_size = 15, color = UiKit.text,
})
lbl_couple = UiKit.label(top, "", {
	size = UDim2.fromOffset(220, 46), position = UDim2.fromOffset(534, 0),
	text_size = 15, color = UiKit.dim, align = Enum.TextXAlignment.Right,
})

UiKit.button(gui, "EMPREGOS", {
	size = UDim2.fromOffset(150, 46),
	position = UDim2.new(0, 16, 1, -66),
	text_size = 18, color = UiKit.panel2,
}, function()
	JobWindow.open_list()
end)

UiKit.button(gui, "CONSTRUIR", {
	size = UDim2.fromOffset(150, 46),
	position = UDim2.new(0, 174, 1, -66),
	text_size = 18, color = UiKit.panel2,
}, function()
	BuildWindow.toggle_panel()
end)

UiKit.label(gui, "Siga a calcada, ache as placas dos empregos e aperte E para trabalhar.", {
	size = UDim2.fromOffset(700, 26),
	position = UDim2.new(0.5, -350, 1, -26),
	text_size = 15, color = UiKit.dim, align = Enum.TextXAlignment.Center,
})

JobWindow.init(gui, state, remotes, merge)
BuildWindow.init(gui, state, remotes, merge)

remotes.Sync.OnClientEvent:Connect(merge)

local ok, snap = remotes.Action:InvokeServer("state")
if ok then merge(snap) end

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local job_id = prompt:GetAttribute("jobId")
	if job_id then
		JobWindow.open_list()
	end
end)
