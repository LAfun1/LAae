local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("GunColoringMenu")
if old then old:Destroy() end

local selectedColor, isRainbow = nil, false
local rgb = Color3.fromRGB
local WHITE, PANEL = rgb(255, 255, 255), rgb(44, 42, 64)

local function make(class, props, parent)
	local obj = Instance.new(class)
	for key, value in pairs(props) do obj[key] = value end
	obj.Parent = parent
	return obj
end

local function round(obj, radius)
	return make("UICorner", { CornerRadius = UDim.new(0, radius) }, obj)
end

local function label(text, size, pos, textSize, parent)
	return make("TextLabel", {
		Text = text, Size = size, Position = pos, TextSize = textSize,
		BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextColor3 = WHITE,
	}, parent)
end

local function button(text, size, pos, color, parent, radius)
	local b = make("TextButton", {
		Text = text, Size = size, Position = pos, BackgroundColor3 = color,
		BorderSizePixel = 0, AutoButtonColor = true, Font = Enum.Font.GothamBold,
		TextSize = 13, TextColor3 = WHITE,
	}, parent)
	round(b, radius or 9)
	-- grow on hover, squish on press, bounce back
	local scale = make("UIScale", {}, b)
	local function grow(n, style)
		TweenService:Create(scale, TweenInfo.new(0.2, style or Enum.EasingStyle.Quad), { Scale = n }):Play()
	end
	local hover = text == "" and 1.22 or 1.04
	b.MouseEnter:Connect(function() grow(hover) end)
	b.MouseLeave:Connect(function() grow(1) end)
	b.MouseButton1Down:Connect(function() grow(0.88) end)
	b.MouseButton1Up:Connect(function() grow(hover, Enum.EasingStyle.Back) end)
	b.Activated:Connect(function()
		task.delay(0.15, grow, 1, Enum.EasingStyle.Back)
	end)
	return b
end

local gui = make("ScreenGui", { Name = "GunColoringMenu", ResetOnSpawn = false }, playerGui)
local main = make("Frame", {
	Size = UDim2.new(0, 500, 0, 204), Position = UDim2.new(0, 16, 0.08, 0),
	BackgroundColor3 = WHITE, Active = true, ClipsDescendants = true,
}, gui)
round(main, 16)
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(36, 29, 60), rgb(13, 13, 20)) }, main)
-- shrink to fit small screens
local screen = workspace.CurrentCamera.ViewportSize
local fit = math.min(1, screen.X / 540, screen.Y / 300)
local mainScale = make("UIScale", { Scale = 0 }, main)
-- pop in
TweenService:Create(mainScale, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Scale = fit }):Play()
local stroke = make("UIStroke", { Color = rgb(150, 100, 255), Thickness = 2.5 }, main)
-- shine that travels around the border
local shine = make("UIGradient", { Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.75), NumberSequenceKeypoint.new(1, 0) }) }, stroke)

-- background dots that scatter away from the cursor
local GuiService = game:GetService("GuiService")
local dots = {}
for i = 1, 90 do
	local home = Vector2.new(math.random(6, 494), math.random(6, 198))
	local size = math.random(2, 4)
	local dot = make("Frame", { Size = UDim2.fromOffset(size, size), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(home.X, home.Y), BackgroundColor3 = rgb(190, 170, 255),
		BackgroundTransparency = math.random(30, 70) / 100, BorderSizePixel = 0, ZIndex = 0 }, main)
	round(dot, 4)
	dots[i] = { obj = dot, home = home, pos = home }
end
local dotConn = RunService.RenderStepped:Connect(function(dt)
	if mainScale.Scale <= 0 then return end
	local inset = GuiService:GetGuiInset()
	local mouse = (UserInputService:GetMouseLocation() - inset - main.AbsolutePosition) / mainScale.Scale
	for i, d in ipairs(dots) do
		-- gentle drift around the starting spot
		local goal = d.home + Vector2.new(math.sin(os.clock() + i) * 4, math.cos(os.clock() * 0.8 + i) * 4)
		local away = d.pos - mouse
		local dist = away.Magnitude
		if dist > 0.1 and dist < 55 then
			goal = d.pos + away.Unit * (55 - dist)
		end
		d.pos = d.pos:Lerp(goal, math.min(1, dt * 7))
		d.obj.Position = UDim2.fromOffset(d.pos.X, d.pos.Y)
	end
end)

local title = label("GUN STUDIO", UDim2.new(1, -80, 0, 32), UDim2.new(0, 12, 0, 0), 15, main)
title.TextXAlignment, title.Active = Enum.TextXAlignment.Left, true
local accent = make("Frame", { Size = UDim2.new(1, -24, 0, 2), Position = UDim2.new(0, 12, 0, 31),
	BackgroundColor3 = stroke.Color, BorderSizePixel = 0 }, main)
stroke:GetPropertyChangedSignal("Color"):Connect(function() accent.BackgroundColor3 = stroke.Color end)
local minBtn = button("-", UDim2.new(0, 26, 0, 24), UDim2.new(1, -64, 0, 4), PANEL, main)
local closeBtn = button("X", UDim2.new(0, 26, 0, 24), UDim2.new(1, -34, 0, 4), rgb(220, 60, 90), main)

local content = make("Frame", {
	Size = UDim2.new(1, 0, 1, -32), Position = UDim2.new(0, 0, 0, 32), BackgroundTransparency = 1,
}, main)

-- white ring around the color you picked
local ring = make("UIStroke", { Color = WHITE, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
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
		local tile = button("", UDim2.new(0, 21, 0, 21), UDim2.new(0, 6 + c * 25, 0, 6 + r * 25), color, content, 11)
		tile.Activated:Connect(function()
			pick(color)
			ring.Parent = tile
		end)
	end
end

local rainbowBtn = button("🌈 Rainbow", UDim2.new(0, 228, 0, 28), UDim2.new(0, 264, 0, 6), rgb(255, 80, 160), content)
rainbowBtn.TextStrokeTransparency = 0.4
rainbowBtn.Activated:Connect(function()
	isRainbow = true
	ring.Parent = nil
end)

-- texture button: Smooth, Glass, Neon, ForceField
local looks = { "Smooth", "Glass", "Neon", "ForceField" }
local names = { "Smooth", "Invi", "Glowy", "Icy" } -- button text
local look = 1
local originals = {}
local lookBtn = button("Material: " .. names[look], UDim2.new(0, 228, 0, 28), UDim2.new(0, 264, 0, 38), PANEL, content)
lookBtn.Activated:Connect(function()
	look = look % #looks + 1
	lookBtn.Text = "Material: " .. names[look]
end)

-- picture ID box (leave it empty to remove the picture)
local picture = nil
local pictureBox = make("TextBox", {
	Size = UDim2.new(0, 228, 0, 26), Position = UDim2.new(0, 264, 0, 70),
	BackgroundColor3 = rgb(24, 22, 36), BorderSizePixel = 0,
	Text = "", PlaceholderText = "Picture ID", ClearTextOnFocus = false,
	Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = WHITE,
}, content)
round(pictureBox, 9)
make("UIStroke", { Color = PANEL, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pictureBox)
pictureBox.FocusLost:Connect(function()
	local id = string.match(pictureBox.Text, "%d+")
	picture = id and ("rbxthumb://type=Asset&id=" .. id .. "&w=420&h=420") or nil
end)

-- beam type button
local beamNames = { "Smooth", "Thick", "Thin", "Glow" }
local beamType = 1
local beamBtn = button("Beam: Smooth", UDim2.new(0, 228, 0, 28), UDim2.new(0, 264, 0, 100), PANEL, content)
beamBtn.Activated:Connect(function()
	beamType = beamType % #beamNames + 1
	beamBtn.Text = "Beam: " .. beamNames[beamType]
end)

local status = label("", UDim2.new(0, 228, 0, 16), UDim2.new(0, 264, 0, 134), 11, content)
label("by 9_a38k on Discord", UDim2.new(0, 228, 0, 14), UDim2.new(0, 264, 0, 152), 10, content).TextColor3 = rgb(160, 150, 190)


-- tint that keeps the weapon's own texture and details
local records = {} -- object -> original values

local function makeProxy(part, texture)
	local proxy = make("Part", { Name = "ColorProxy", Size = part.Size, CFrame = part.CFrame,
		CanCollide = false, CanQuery = false, CanTouch = false, Massless = true }, nil)
	local mesh = make("SpecialMesh", { MeshType = Enum.MeshType.FileMesh, MeshId = part.MeshId,
		TextureId = texture, Scale = part.Size / part.MeshSize }, proxy)
	make("WeldConstraint", { Part0 = part, Part1 = proxy }, proxy)
	proxy.Parent = part
	return proxy, mesh
end

local function tintKeep(item, color)
	local list = item:GetDescendants()
	table.insert(list, item)
	local vertex = Vector3.new(color.R, color.G, color.B)
	for _, obj in ipairs(list) do
		if obj.Name == "ColorProxy" or obj.Parent and obj.Parent.Name == "ColorProxy" then continue end
		local r = records[obj]
		if obj:IsA("SpecialMesh") then
			r = r or { VertexColor = obj.VertexColor }
			obj.VertexColor = vertex
		elseif obj:IsA("MeshPart") then
			if not r then
				if obj.Transparency >= 1 then continue end
				local texture = obj.TextureID
				local surface = obj:FindFirstChildOfClass("SurfaceAppearance")
				if surface and texture == "" then pcall(function() texture = surface.ColorMap end) end
				if texture ~= "" then
					r = { Transparency = obj.Transparency }
					r.proxy, r.mesh = makeProxy(obj, texture)
				else
					r = { Color = obj.Color }
				end
			end
			if r.proxy then
				r.mesh.VertexColor = vertex
				obj.Transparency = 1
			else
				obj.Color = color
				local surface = obj:FindFirstChildOfClass("SurfaceAppearance")
				if surface then pcall(function() surface.Color = color end) end
			end
		elseif obj:IsA("BasePart") then
			r = r or { Color = obj.Color }
			obj.Color = color
		elseif obj:IsA("ParticleEmitter") or obj:IsA("Beam") or obj:IsA("Trail") then
			r = r or { Color = obj.Color }
			obj.Color = ColorSequence.new(color)
		elseif obj:IsA("Light") then
			r = r or { Color = obj.Color }
			obj.Color = color
		end
		records[obj] = r
	end
end

local function untint(item)
	for obj, r in pairs(records) do
		if not item or obj == item or obj:IsDescendantOf(item) then
			if r.proxy then r.proxy:Destroy() end
			for _, key in ipairs({ "Color", "VertexColor", "Transparency" }) do
				if r[key] ~= nil then obj[key] = r[key] end
			end
			if obj:IsA("MeshPart") then
				local surface = obj:FindFirstChildOfClass("SurfaceAppearance")
				if surface then pcall(function() surface.Color = Color3.new(1, 1, 1) end) end
			end
			records[obj] = nil
		end
	end
end

local function paintAll(item, color)
	-- paint the parts directly for textures and pictures
	local direct = look > 1 or picture ~= nil
	-- Smooth keeps the original look and only changes the color
	if not direct then
		tintKeep(item, color)
		return
	end
	untint(item)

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
			if part.Name == "GunDisplay" or part.Name == "KnifeDisplay" then table.insert(found, part) end
		end
	end
	-- gun in your hand or backpack
	for _, container in pairs({ char, player:FindFirstChild("Backpack") }) do
		for _, tool in ipairs(container:GetChildren()) do
			local name = string.lower(tool.Name)
			if tool:IsA("Tool") and (name == "gun" or name == "knife" or string.find(name, "scope")) then
				table.insert(found, tool)
			end
		end
	end
	return found
end

-- rainbow effect on the menu button
local rainbowConn = RunService.RenderStepped:Connect(function()
	rainbowBtn.BackgroundColor3 = Color3.fromHSV((os.clock() * 0.25) % 1, 0.85, 1)
	shine.Rotation = (os.clock() * 90) % 360
	ring.Thickness = 2.5 + math.sin(os.clock() * 5) * 0.8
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
	status.Text = #guns > 0 and "Weapon color on" or "Weapon not found"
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
		Size = UDim2.new(0, 500, 0, minimized and 34 or 204),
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
	-- shrink away, then remove the menu
	local anim = TweenService:Create(mainScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 })
	anim.Completed:Connect(function() gui:Destroy() end)
	anim:Play()
end)

---------------- bomb menu ----------------
local bombMenu = make("Frame", { Size = UDim2.fromOffset(258, 200), Position = UDim2.fromScale(0.5, 0.6),
	AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = rgb(24, 20, 40), Active = true,
	Draggable = true, Visible = false }, gui)
round(bombMenu, 16)
make("UIStroke", { Color = rgb(255, 190, 60), Thickness = 2 }, bombMenu)
local bombScale = make("UIScale", { Scale = 0 }, bombMenu)
label("BOMB COLORS", UDim2.fromOffset(200, 30), UDim2.fromOffset(8, 0), 14, bombMenu)

local bombColors = {} -- "regular" / "gold" -> Color3 or "rainbow"
local editing = "regular"
local regularTab = button("Regular bomb", UDim2.fromOffset(117, 26), UDim2.fromOffset(8, 32), rgb(130, 90, 230), bombMenu)
local goldTab = button("Gold bomb", UDim2.fromOffset(117, 26), UDim2.fromOffset(133, 32), PANEL, bombMenu)
local function choose(which)
	editing = which
	regularTab.BackgroundColor3 = which == "regular" and rgb(130, 90, 230) or PANEL
	goldTab.BackgroundColor3 = which == "gold" and rgb(200, 145, 30) or PANEL
end
regularTab.Activated:Connect(function() choose("regular") end)
goldTab.Activated:Connect(function() choose("gold") end)

for i = 0, 19 do
	local color = i < 10 and Color3.fromHSV(i / 10, 0.9, 1) or Color3.fromHSV(0, 0, 1 - (i - 10) / 9)
	local tile = button("", UDim2.fromOffset(21, 21),
		UDim2.fromOffset(6 + (i % 10) * 25, 64 + math.floor(i / 10) * 25), color, bombMenu, 11)
	tile.Activated:Connect(function() bombColors[editing] = color end)
end
button("Rainbow", UDim2.fromOffset(117, 26), UDim2.fromOffset(8, 116), rgb(255, 80, 160), bombMenu).Activated:Connect(function()
	bombColors[editing] = "rainbow"
end)
button("Reset", UDim2.fromOffset(117, 26), UDim2.fromOffset(133, 116), PANEL, bombMenu).Activated:Connect(function()
	bombColors[editing] = nil
end)
local bombStatus = label("", UDim2.fromOffset(258, 18), UDim2.fromOffset(0, 178), 11, bombMenu)

-- hold your gold bomb and press this if it isn't detected by itself
local goldItems = {}
local function idOf(tool) return tool.Name .. "|" .. tool.TextureId end
button("Held item = Gold bomb", UDim2.fromOffset(242, 26), UDim2.fromOffset(8, 148), PANEL, bombMenu).Activated:Connect(function()
	local tool = player.Character and player.Character:FindFirstChildOfClass("Tool")
	if tool then
		goldItems[idOf(tool)] = true
		choose("gold")
	end
end)

local heldKind, heldAt, heldMeshes = "regular", 0, {}
local function currentColor(kind)
	local color = bombColors[kind]
	if color == "rainbow" then return Color3.fromHSV((os.clock() * 0.25) % 1, 0.85, 1) end
	return color
end

local function meshOf(obj)
	if obj:IsA("MeshPart") or obj:IsA("SpecialMesh") then return obj.MeshId end
end

-- keep the color on the bomb after you throw it
local thrown = {}
local throwConn = workspace.DescendantAdded:Connect(function(obj)
	if os.clock() - heldAt > 2 then return end
	local kind = heldKind
	task.defer(function()
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root or not obj.Parent or obj:FindFirstAncestorOfClass("Tool") then return end
		local model = obj:FindFirstAncestorOfClass("Model")
		if model and Players:GetPlayerFromCharacter(model) then return end
		local mesh = meshOf(obj)
		local named = (obj:IsA("BasePart") or obj:IsA("Model")) and string.find(string.lower(obj.Name), "bomb")
		if not named and not (mesh and mesh ~= "" and heldMeshes[mesh]) then return end
		local target = obj:IsA("SpecialMesh") and obj.Parent or obj
		local where = target:IsA("Model") and target:GetPivot().Position or target:IsA("BasePart") and target.Position
		if not where or (where - root.Position).Magnitude > 20 then return end
		thrown[target] = { kind = kind }
	end)
end)

local bombConn = RunService.Heartbeat:Connect(function()
	local seen = {}
	for _, container in pairs({ player.Character, player:FindFirstChild("Backpack") }) do
		for _, tool in ipairs(container:GetChildren()) do
			local name = string.lower(tool.Name)
			if tool:IsA("Tool") and (goldItems[idOf(tool)] or string.find(name, "bomb")) then
				local kind = (goldItems[idOf(tool)] or string.find(name, "gold")) and "gold" or "regular"
				if container == player.Character then
					heldKind, heldAt = kind, os.clock()
					for _, obj in ipairs(tool:GetDescendants()) do
						local mesh = meshOf(obj)
						if mesh then heldMeshes[mesh] = true end
					end
				end
				seen[kind] = true
				local color = bombColors[kind]
				if color == "rainbow" then color = Color3.fromHSV((os.clock() * 0.25) % 1, 0.85, 1) end
				if color then tintKeep(tool, color) else untint(tool) end
			end
		end
	end
	for target, info in pairs(thrown) do
		local color = currentColor(info.kind)
		if not target.Parent or not color then
			untint(target)
			thrown[target] = nil
		else
			tintKeep(target, color)
		end
	end
	bombStatus.Text = seen[editing] and "Bomb found" or "Bomb not found"
end)

local bombOpen = false
button("BOMBS", UDim2.fromOffset(70, 24), UDim2.new(1, -140, 0, 4), rgb(200, 145, 30), main).Activated:Connect(function()
	bombOpen = not bombOpen
	if bombOpen then bombMenu.Visible = true end
	local anim = TweenService:Create(bombScale, TweenInfo.new(0.3, Enum.EasingStyle.Back,
		bombOpen and Enum.EasingDirection.Out or Enum.EasingDirection.In), { Scale = bombOpen and mainScale.Scale or 0 })
	anim.Completed:Connect(function() bombMenu.Visible = bombOpen end)
	anim:Play()
end)

gui.Destroying:Connect(function()
	loop:Disconnect()
	moveConn:Disconnect()
	endConn:Disconnect()
	shotConn:Disconnect()
	rainbowConn:Disconnect()
	dotConn:Disconnect()
	bombConn:Disconnect()
	throwConn:Disconnect()
	untint()
end)
