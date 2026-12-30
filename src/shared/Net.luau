-- Net.luau
local RS = game:GetService("ReplicatedStorage")
local Net = {}

Net.ACTION = "PixelAction"
Net.SYNC = "PixelSync"

function Net.server()
	local fn = RS:FindFirstChild(Net.ACTION)
	if not fn then
		fn = Instance.new("RemoteFunction")
		fn.Name = Net.ACTION
		fn.Parent = RS
	end
	local ev = RS:FindFirstChild(Net.SYNC)
	if not ev then
		ev = Instance.new("RemoteEvent")
		ev.Name = Net.SYNC
		ev.Parent = RS
	end
	return { Action = fn, Sync = ev }
end

function Net.client()
	local fn = RS:WaitForChild(Net.ACTION, 30)
	local ev = RS:WaitForChild(Net.SYNC, 30)
	return { Action = fn, Sync = ev }
end

return Net
