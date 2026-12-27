local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("GunColoringMenu")
if old then old:Destroy() end

local selectedColor, isRainbow = nil, false
local gray = Color3.fromRGB(90, 90, 105)

local function make(class, props, parent)
	local obj = Instance.new(class)
	for key, value in pairs(props) do obj[key] = value end
	obj.Parent = parent
	return obj
end

local function round(obj, radius)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, obj)
end

local function label(text, size, pos, textSize, parent)
	return make("TextLabel", {
		Text = text, Size = size, Position = pos, TextSize = textSize,
		BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
		TextColor3 = Color3.fromRGB(255, 255, 255),
	}, parent)
end

local function button(text, size, pos, color, parent)
	local b = make("TextButton", {
		Text = text, Size = size, Position = pos, BackgroundColor3 = color,
		BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 13,
		TextColor3 = Color3.fromRGB(255, 255, 255),
	}, parent)
	round(b, 5)
	return b
end

local gui = make("ScreenGui", { Name = "GunColoringMenu", ResetOnSpawn = false }, playerGui)
local main = make("Frame", {
	Size = UDim2.new(0, 258, 0, 352), Position = UDim2.new(0, 16, 0.08, 0),
	BackgroundColor3 = Color3.fromRGB(22, 22, 28), Active = true,
}, gui)
round(main, 10)
main.ClipsDescendants = true

-- slide-down animation when you execute
main.Size = UDim2.new(0, 258, 0, 0)
TweenService:Create(main, TweenInfo.new(0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = UDim2.new(0, 258, 0, 352) }):Play()
local stroke = make("UIStroke", { Color = gray, Thickness = 2 }, main)

local title = label("Gun coloring script", UDim2.new(1, -80, 0, 32), UDim2.new(0, 10, 0, 0), 12, main)
title.Active = true
local minBtn = button("-", UDim2.new(0, 28, 0, 26), UDim2.new(1, -64, 0, 3), gray, main)
local closeBtn = button("X", UDim2.new(0, 28, 0, 26), UDim2.new(1, -32, 0, 3), Color3.fromRGB(200, 55, 55), main)

local content = make("Frame", {
	Size = UDim2.new(1, 0, 1, -32), Position = UDim2.new(0, 0, 0, 32), BackgroundTransparency = 1,
}, main)

local function pick(color)
	isRainbow, selectedColor = false, color
	stroke.Color = color
end

-- 10 columns of colors, lightest to darkest, then a gray row
local rows = { { 0.25, 1 }, { 0.55, 1 }, { 1, 1 }, { 1, 0.7 }, { 1, 0.4 } }
for c = 0, 9 do
	for r = 0, 5 do
		local color
		if r < 5 then
			color = Color3.fromHSV(c / 10, rows[r + 1][1], rows[r + 1][2])
		else
			local v = 1 - c / 9
			color = Color3.new(v, v, v)
		end
		local tile = button("", UDim2.new(0, 23, 0, 23), UDim2.new(0, 5 + c * 25, 0, 4 + r * 25), color, content)
		tile.Activated:Connect(function() pick(color) end)
	end
end

local rainbowBtn = button("", UDim2.new(1, -16, 0, 28), UDim2.new(0, 8, 0, 158), Color3.fromRGB(255, 80, 160), content)
rainbowBtn.Activated:Connect(function() isRainbow = true end)

-- texture button: Smooth, Glass, Neon, ForceField
local looks = { "Smooth", "Glass", "Neon", "ForceField" }
local names = { "Smooth", "Invi", "Glowy", "Icy" } -- button text
local look = 1
local originals = {}
local lookBtn = button(names[look], UDim2.new(1, -16, 0, 28), UDim2.new(0, 8, 0, 190), gray, content)
lookBtn.Activated:Connect(function()
	look = look % #looks + 1
	lookBtn.Text = names[look]
end)

-- picture ID box (leave it empty to remove the picture)
local picture = nil
local pictureBox = make("TextBox", {
	Size = UDim2.new(1, -16, 0, 26), Position = UDim2.new(0, 8, 0, 222),
	BackgroundColor3 = Color3.fromRGB(32, 32, 42), BorderSizePixel = 0,
	Text = "", PlaceholderText = "Put id", ClearTextOnFocus = false,
	Font = Enum.Font.GothamMedium, TextSize = 12,
	TextColor3 = Color3.fromRGB(255, 255, 255),
}, content)
round(pictureBox, 5)
pictureBox.FocusLost:Connect(function()
	local id = string.match(pictureBox.Text, "%d+")
	picture = id and ("rbxthumb://type=Asset&id=" .. id .. "&w=420&h=420") or nil
end)

-- beam type button
local beamNames = { "Smooth", "Thick", "Thin", "Glow" }
local beamType = 1
local beamBtn = button("Smooth", UDim2.new(1, -16, 0, 28), UDim2.new(0, 8, 0, 254), gray, content)
beamBtn.Activated:Connect(function()
	beamType = beamType % #beamNames + 1
	beamBtn.Text = beamNames[beamType]
end)

local status = label("", UDim2.new(1, 0, 0, 16), UDim2.new(0, 0, 0, 284), 11, content)
label("by i_.i_.i_.i_. on Discord", UDim2.new(1, 0, 0, 14), UDim2.new(0, 0, 0, 302), 10, content).TextColor3 = Color3.fromRGB(140, 140, 155)

-- 0 = solid color, 1 = invisible tint
local SEE_THROUGH = 0
local tints = {}

local function paintAll(item, color)
	local tint = tints[item]
	if not tint or not tint.Parent then
		tint = make("Highlight", {
			Adornee = item,
			DepthMode = Enum.HighlightDepthMode.Occluded,
			OutlineTransparency = 1,
			FillTransparency = SEE_THROUGH,
		}, item)
		tints[item] = tint
	end
	tint.FillColor = color
	-- the solid tint would hide the textures, so only use it on Smooth
	tint.Enabled = look == 1 and not picture
	-- paint the parts directly for textures and pictures
	local direct = look > 1 or picture ~= nil

	-- recolor the glow effects, which the tint doesn't cover
	local parts = item:GetDescendants()
	table.insert(parts, item)
	for _, obj in ipairs(parts) do
		if direct and obj:IsA("SurfaceAppearance") then
			obj:Destroy()
		elseif direct and obj:IsA("SpecialMesh") then
			local c = (picture and look ~= 3) and Color3.new(1, 1, 1) or color
			obj.TextureId = picture or ""
			obj.VertexColor = Vector3.new(c.R, c.G, c.B)
		elseif direct and obj:IsA("BasePart") then
			originals[obj] = originals[obj] or obj.Transparency
			if originals[obj] < 1 then -- keep hidden parts hidden
				-- with a picture, your color only shows on Neon
				obj.Color = (picture and look ~= 3) and Color3.new(1, 1, 1) or color
				obj.Material = look == 1 and Enum.Material.SmoothPlastic or Enum.Material[looks[look]]
				obj.Transparency = looks[look] == "Glass" and 0.7 or originals[obj]
				if obj:IsA("MeshPart") then obj.TextureID = picture or "" end
				if obj:IsA("UnionOperation") then obj.UsePartColor = true end
			end
		elseif obj:IsA("ParticleEmitter") or obj:IsA("Beam") or obj:IsA("Trail") then
			obj.Color = ColorSequence.new(color)
		elseif obj:IsA("Light") then
			obj.Color = color
		elseif obj:IsA("BasePart") then
			if originals[obj] then
				obj.Transparency = originals[obj]
				obj.Material = Enum.Material.SmoothPlastic
			end
			if obj.Material == Enum.Material.Neon then obj.Color = color end
		end
	end
end

local function getGuns()
	local found = {}
	local char = player.Character
	-- gun on your waist
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root then
		for _, part in ipairs(root:GetConnectedParts(true)) do
			if part.Name == "GunDisplay" then table.insert(found, part) end
		end
	end
	-- gun in your hand or backpack
	for _, container in pairs({ char, player:FindFirstChild("Backpack") }) do
		for _, tool in ipairs(container:GetChildren()) do
			local name = string.lower(tool.Name)
			if tool:IsA("Tool") and (name == "gun" or string.find(name, "matrixscope")) then
				table.insert(found, tool)
			end
		end
	end
	return found
end

-- rainbow effect on the menu button
local rainbowConn = RunService.RenderStepped:Connect(function()
	rainbowBtn.BackgroundColor3 = Color3.fromHSV((os.clock() * 0.25) % 1, 0.85, 1)
end)

local last = 0
local loop = RunService.Heartbeat:Connect(function()
	if os.clock() - last < 0.05 then return end
	last = os.clock()

	if isRainbow then
		selectedColor = Color3.fromHSV((os.clock() * 0.25) % 1, 0.85, 1)
		stroke.Color = selectedColor
	end
	if not selectedColor and not picture then return end

	local guns = getGuns()
	status.Text = #guns > 0 and "Gun color on" or "Gun not found"
	for _, gun in ipairs(guns) do paintAll(gun, selectedColor or Color3.new(1, 1, 1)) end
end)

-- color your shot trail
local shotConn = workspace.DescendantAdded:Connect(function(obj)
	if (not selectedColor and beamType == 1) or not obj:IsA("Beam") or obj.Name ~= "CustomBeam" then return end
	task.defer(function()
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root then return end
		-- only shots that start or end next to you
		local mine = false
		for _, a in pairs({ obj.Attachment0, obj.Attachment1 }) do
			if (a.WorldPosition - root.Position).Magnitude < 12 then mine = true end
		end
		if not mine then return end
		-- follow the game's own width changes so the beam still fades
		local base0, base1, set0, set1 = obj.Width0, obj.Width1, nil, nil
		while obj.Parent and gui.Parent do
			if selectedColor then obj.Color = ColorSequence.new(selectedColor) end
			local kind = beamNames[beamType]
			local size = (kind == "Thick" and 2.5) or (kind == "Thin" and 0.4) or (kind == "Glow" and 1.5) or 1
			if size ~= 1 then
				if obj.Width0 ~= set0 then base0 = obj.Width0 end
				if obj.Width1 ~= set1 then base1 = obj.Width1 end
				obj.Width0, obj.Width1 = base0 * size, base1 * size
				set0, set1 = obj.Width0, obj.Width1
			end
			if kind == "Glow" then
				obj.LightEmission, obj.LightInfluence = 1, 0
			end
			RunService.RenderStepped:Wait()
		end
	end)
end)

local dragInput, dragStart, startPos
title.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		dragInput, dragStart, startPos = input, input.Position, main.Position
	end
end)
local moveConn = UserInputService.InputChanged:Connect(function(input)
	if dragInput and (input == dragInput or input.UserInputType == Enum.UserInputType.MouseMovement) then
		local d = input.Position - dragStart
		main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
	end
end)
local endConn = UserInputService.InputEnded:Connect(function(input)
	if input == dragInput then dragInput = nil end
end)

local minimized = false
minBtn.Activated:Connect(function()
	minimized = not minimized
	minBtn.Text = minimized and "+" or "-"
	if not minimized then content.Visible = true end

	local style = minimized and Enum.EasingStyle.Quart or Enum.EasingStyle.Back
	local anim = TweenService:Create(main, TweenInfo.new(0.3, style, Enum.EasingDirection.Out), {
		Size = UDim2.new(0, 258, 0, minimized and 32 or 352),
	})
	anim.Completed:Connect(function(state)
		if minimized and state == Enum.PlaybackState.Completed then content.Visible = false end
	end)
	anim:Play()
end)
local closing = false
closeBtn.Activated:Connect(function()
	if closing then return end
	closing = true
	-- slide-up animation, then remove the menu
	local anim = TweenService:Create(main, TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.In), { Size = UDim2.new(0, 258, 0, 0) })
	anim.Completed:Connect(function() gui:Destroy() end)
	anim:Play()
end)

gui.Destroying:Connect(function()
	loop:Disconnect()
	moveConn:Disconnect()
	endConn:Disconnect()
	shotConn:Disconnect()
	rainbowConn:Disconnect()
	for _, tint in pairs(tints) do tint:Destroy() end
end)
