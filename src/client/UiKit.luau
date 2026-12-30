-- UiKit.luau
local UiKit = {}

UiKit.panel = Color3.fromRGB(26, 24, 36)
UiKit.panel2 = Color3.fromRGB(42, 38, 58)
UiKit.border = Color3.fromRGB(96, 84, 136)
UiKit.text = Color3.fromRGB(236, 232, 248)
UiKit.dim = Color3.fromRGB(150, 144, 176)
UiKit.accent = Color3.fromRGB(126, 224, 132)
UiKit.gold = Color3.fromRGB(246, 208, 96)
UiKit.danger = Color3.fromRGB(232, 122, 132)
UiKit.font = Enum.Font.Code

function UiKit.frame(parent, props)
	props = props or {}
	local f = Instance.new("Frame")
	f.Name = props.name or "frame"
	f.BackgroundColor3 = props.color or UiKit.panel
	f.BorderSizePixel = 0
	f.Size = props.size or UDim2.fromOffset(100, 100)
	f.Position = props.position or UDim2.fromOffset(0, 0)
	f.AnchorPoint = props.anchor or Vector2.new(0, 0)
	f.ClipsDescendants = props.clip or false
	if props.border ~= false then
		local s = Instance.new("UIStroke")
		s.Color = props.stroke or UiKit.border
		s.Thickness = props.thickness or 3
		s.Parent = f
	end
	f.Parent = parent
	return f
end

function UiKit.label(parent, text, props)
	props = props or {}
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = props.size or UDim2.new(1, -16, 0, 24)
	l.Position = props.position or UDim2.fromOffset(8, 0)
	l.Font = props.font or UiKit.font
	l.TextSize = props.text_size or 16
	l.TextColor3 = props.color or UiKit.text
	l.TextXAlignment = props.align or Enum.TextXAlignment.Left
	l.Text = text
	l.Parent = parent
	return l
end

function UiKit.button(parent, text, props, onclick)
	props = props or {}
	local b = Instance.new("TextButton")
	b.AutoButtonColor = false
	b.BackgroundColor3 = props.color or UiKit.panel2
	b.BorderSizePixel = 0
	b.Font = UiKit.font
	b.TextSize = props.text_size or 15
	b.TextColor3 = props.text_color or UiKit.text
	b.Text = text
	b.Size = props.size or UDim2.fromOffset(120, 36)
	b.Position = props.position or UDim2.fromOffset(0, 0)
	b.AnchorPoint = props.anchor or Vector2.new(0, 0)
	local s = Instance.new("UIStroke")
	s.Color = props.stroke or UiKit.border
	s.Thickness = 2
	s.Parent = b
	local base = props.color or UiKit.panel2
	b.MouseEnter:Connect(function() b.BackgroundColor3 = props.hover or UiKit.border end)
	b.MouseLeave:Connect(function() b.BackgroundColor3 = base end)
	if onclick then b.Activated:Connect(onclick) end
	b.Parent = parent
	return b
end

function UiKit.clear(frame, keep_names)
	keep_names = keep_names or {}
	for _, c in ipairs(frame:GetChildren()) do
		if not keep_names[c.Name] then c:Destroy() end
	end
end

return UiKit
