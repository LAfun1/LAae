-- Gun Studio by 9_a38k
-- Inspired by i_.i_.i_.i_. on Discord

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
for _, name in ipairs({ "GunColoringMenu", "GunStudioSnow" }) do
	local old = playerGui:FindFirstChild(name)
	if old then old:Destroy() end
end

local rgb = Color3.fromRGB
local WHITE, PANEL, PURPLE = rgb(255,255,255), rgb(232,224,255), rgb(178,140,255)
local looks = { "Smooth", "Glass", "Neon", "ForceField" }
local look, picture, originals = 1, nil, {}

local function make(class, props, parent)
	local obj = Instance.new(class)
	for k, v in pairs(props) do obj[k] = v end
	obj.Parent = parent
	return obj
end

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

local tabs = { "Gun", "Knife", "Bomb", "Gold" }
local settings = {}
for _, t in ipairs(tabs) do settings[t] = { look = 1 } end
local tab, goldItems, beam = "Gun", {}, 1
local hue, sat, val = 0.73, 0.6, 1

local function colorOf(s)
	if s.color == "rainbow" then return Color3.fromHSV((os.clock() * 0.25) % 1, 0.85, 1) end
	return s.color
end
local function idOf(t) return t.Name .. "|" .. t.TextureId end

local function itemsFor(which)
	local found, char = {}, player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and (which == "Gun" or which == "Knife") then
		for _, p in ipairs(root:GetConnectedParts(true)) do
			if p.Name == which .. "Display" then table.insert(found, p) end
		end
	end
	for _, box in pairs({ char, player:FindFirstChild("Backpack") }) do
		for _, t in ipairs(box:GetChildren()) do
			if not t:IsA("Tool") then continue end
			local n = string.lower(t.Name)
			local kind
			if goldItems[idOf(t)] then kind = "Gold"
			elseif string.find(n, "bomb") then kind = string.find(n, "gold") and "Gold" or "Bomb"
			elseif n == "knife" then kind = "Knife"
			elseif n == "gun" or string.find(n, "scope") then kind = "Gun" end
			if kind == which then table.insert(found, t) end
		end
	end
	return found
end

---------------- window ----------------
local gui = make("ScreenGui", { Name = "GunColoringMenu", ResetOnSpawn = false }, playerGui)
local main = make("Frame", { Size = UDim2.fromOffset(560, 362), Position = UDim2.fromScale(0.5, 0.5),
	AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, Active = true, ClipsDescendants = true }, gui)
local function round(o, r) make("UICorner", { CornerRadius = UDim.new(0, r or 10) }, o) end
round(main, 22)
local function fade(a, b, c)
	return ColorSequence.new({ ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(0.6, b),
		ColorSequenceKeypoint.new(1, c) })
end
-- black to purple to soft white
make("UIGradient", { Rotation = 70, Color = fade(rgb(5,4,9), rgb(58,30,110), rgb(190,175,225)) }, main)
local stroke = make("UIStroke", { Color = WHITE, Thickness = 2.5 }, main)
local edge = make("UIGradient", { Color = fade(WHITE, PURPLE, rgb(15,10,25)) }, stroke)
local screen = workspace.CurrentCamera.ViewportSize
make("UIScale", { Scale = math.min(1, screen.X / 590, screen.Y / 420) }, main)

local snow = {}
for i = 1, 80 do
	local s = math.random(2, 4)
	local f = make("Frame", { Size = UDim2.fromOffset(s, s), BackgroundColor3 = WHITE, BorderSizePixel = 0,
		BackgroundTransparency = math.random(30, 70) / 100, ZIndex = 0 }, main)
	round(f, 4)
	snow[i] = { f = f, x = math.random(0, 560), y = math.random(0, 362), speed = s * 9 }
end

local function ui(class, x, y, w, h, props, parent)
	props.Position, props.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	props.BorderSizePixel = 0
	local o = make(class, props, parent or main)
	round(o)
	return o
end
local function textProps(text, color)
	return { Text = text, BackgroundColor3 = color or PANEL, TextColor3 = rgb(40,10,80), Font = Enum.Font.GothamBlack, TextSize = 13 }
end
local function button(text, x, y, w, h, fn, color)
	local b = ui("TextButton", x, y, w, h, textProps(text, color))
	b.Activated:Connect(fn)
	return b
end
local function box(hint, x, y, w, h)
	local p = textProps("")
	p.PlaceholderText, p.ClearTextOnFocus = hint, false
	return ui("TextBox", x, y, w, h, p)
end

local p = textProps("gun studio")
p.TextSize = 18
local title = ui("TextLabel", 16, 8, 150, 26, p)
title.Active = true
p = textProps("by 9_a38k | insp. i_.i_.i_.i_.")
p.TextSize = 11
ui("TextLabel", 16, 32, 164, 14, p).TextSize = 9

local refresh
local tabButtons = {}
for i, t in ipairs(tabs) do
	tabButtons[t] = button(t, 180 + (i-1) * 61, 12, 57, 28, function() tab = t; refresh() end)
end
button("X", 520, 12, 28, 28, function() gui:Destroy() end)

---------------- preview ----------------
local view = ui("ViewportFrame", 14, 52, 300, 218, { BackgroundColor3 = rgb(27,25,38),
	BackgroundTransparency = 0.25, Ambient = rgb(170,170,170), LightColor = WHITE })
local cam = make("Camera", { FieldOfView = 40 }, view)
view.CurrentCamera = cam
local model, shown, center, dist = nil, nil, Vector3.zero, 6

local function rebuild(item)
	if model then untint(model); model:Destroy() end
	model, shown = make("Model", {}, nil), item
	if item then
		untint(item) -- copy the original look, the loop repaints it
		local list = item:GetDescendants()
		table.insert(list, item)
		for _, part in ipairs(list) do
			if not part:IsA("BasePart") then continue end
			local was = part.Archivable
			part.Archivable = true
			local c = part:Clone()
			part.Archivable = was
			for _, d in ipairs(c:GetDescendants()) do
				if d:IsA("BasePart") or d:IsA("JointInstance") or d:IsA("LuaSourceContainer") then d:Destroy() end
			end
			c.Anchored, c.Parent = true, model
		end
		if #model:GetChildren() > 0 then
			local cf, size = model:GetBoundingBox()
			center, dist = cf.Position, size.Magnitude * 1.25
		end
	end
	model.Parent = view
end

---------------- color wheel ----------------
local wheel = ui("TextButton", 332, 52, 160, 160, { Text = "", BackgroundTransparency = 1, AutoButtonColor = false })
for x = 0, 31 do
	for y = 0, 31 do
		local dx, dy = (x + 0.5) / 16 - 1, (y + 0.5) / 16 - 1
		local d = math.sqrt(dx*dx + dy*dy)
		if d <= 1 then
			make("Frame", { Size = UDim2.fromOffset(6, 6), Position = UDim2.fromOffset(x * 5, y * 5), BorderSizePixel = 0,
				BackgroundColor3 = Color3.fromHSV((math.atan2(dy, dx) / (2 * math.pi)) % 1, d, 1) }, wheel)
		end
	end
end
local marker = ui("Frame", 0, 0, 14, 14, { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 3 }, wheel)
make("UIStroke", { Color = WHITE, Thickness = 3 }, marker)

local slider = ui("TextButton", 510, 52, 20, 160, { Text = "", BackgroundColor3 = WHITE, AutoButtonColor = false })
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(0,0,0)) }, slider)
local knob = ui("Frame", -3, 0, 26, 6, { BackgroundColor3 = PURPLE }, slider)

local function useHSV()
	settings[tab].color = Color3.fromHSV(hue, sat, val)
	refresh()
end
local dragging, moveStart, startPos
local function pickAt(pos)
	if dragging == wheel then
		local d = (pos - wheel.AbsolutePosition) / wheel.AbsoluteSize * 2 - Vector2.one
		hue, sat = (math.atan2(d.Y, d.X) / (2 * math.pi)) % 1, math.min(d.Magnitude, 1)
	else
		val = 1 - math.clamp((pos.Y - slider.AbsolutePosition.Y) / slider.AbsoluteSize.Y, 0, 1)
	end
	useHSV()
end
local function pressed(input)
	return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
end
for _, control in ipairs({ wheel, slider }) do
	control.InputBegan:Connect(function(input)
		if pressed(input) then dragging = control; pickAt(Vector2.new(input.Position.X, input.Position.Y)) end
	end)
end
title.InputBegan:Connect(function(input)
	if pressed(input) then dragging, moveStart, startPos = title, input.Position, main.Position end
end)
local moveConn = UIS.InputChanged:Connect(function(input)
	if not dragging or not (input.UserInputType == Enum.UserInputType.Touch
		or input.UserInputType == Enum.UserInputType.MouseMovement) then return end
	if dragging == title then
		local d = input.Position - moveStart
		main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
	else
		pickAt(Vector2.new(input.Position.X, input.Position.Y))
	end
end)
local endConn = UIS.InputEnded:Connect(function(input)
	if pressed(input) then dragging = nil end
end)

---------------- controls ----------------
local hex = box("#hex", 332, 222, 104, 28)
hex.FocusLost:Connect(function()
	local h = hex.Text:match("^#?(%x%x%x%x%x%x)$")
	if h then hue, sat, val = Color3.fromHex(h):ToHSV(); useHSV() else refresh() end
end)
local pic = box("Picture ID", 442, 222, 104, 28)
pic.FocusLost:Connect(function()
	local id = pic.Text:match("%d+")
	settings[tab].picture = id and ("rbxthumb://type=Asset&id=" .. id .. "&w=420&h=420") or nil
	refresh()
end)
button("Rainbow", 332, 258, 214, 28, function() settings[tab].color = "rainbow"; refresh() end)

local finishes = {}
for i, name in ipairs({ "Smooth", "Glass", "Glow", "Icy" }) do
	finishes[i] = button(name, 14 + (i-1) * 76, 280, 70, 32, function() settings[tab].look = i; refresh() end)
end
local beams = { "Smooth", "Thick", "Thin" }
local beamButton
beamButton = button("Beam: Smooth", 332, 292, 214, 28, function()
	beam = beam % #beams + 1
	beamButton.Text = "Beam: " .. beams[beam]
end)
button("Reset", 14, 320, 298, 30, function()
	settings[tab] = { look = 1 }
	for _, item in ipairs(itemsFor(tab)) do untint(item) end
	shown = nil
	refresh()
end)
local goldButton = button("Held item = Gold bomb", 332, 326, 214, 24, function()
	local t = player.Character and player.Character:FindFirstChildOfClass("Tool")
	if t then goldItems[idOf(t)] = true end
end, rgb(150,110,30))

refresh = function()
	local s = settings[tab]
	for t, b in pairs(tabButtons) do b.BackgroundColor3 = t == tab and PURPLE or PANEL end
	for i, b in ipairs(finishes) do b.BackgroundColor3 = i == s.look and PURPLE or PANEL end
	if typeof(s.color) == "Color3" then hue, sat, val = s.color:ToHSV() end
	local a = hue * 2 * math.pi
	marker.Position = UDim2.fromScale(0.5 + math.cos(a) * sat / 2, 0.5 + math.sin(a) * sat / 2)
	knob.Position = UDim2.new(0, -3, 1 - val, -3)
	hex.Text = typeof(s.color) == "Color3" and ("#" .. s.color:ToHex()) or ""
	pic.Text = s.picture and s.picture:match("id=(%d+)") or ""
	beamButton.Visible, goldButton.Visible = tab == "Gun", tab == "Gold"
end
refresh()

---------------- welcome screen ----------------
do
	local hidden = {}
	for _, child in ipairs(main:GetChildren()) do
		if child:IsA("GuiObject") and child.ZIndex ~= 0 then -- keep the snow showing
			hidden[child] = true
			child.Visible = false
		end
	end
	local welcome = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, main)
	local function line(text, y, size, color)
		local l = ui("TextLabel", 0, y, 560, size + 8, textProps(text), welcome)
		l.BackgroundTransparency, l.TextSize = 0.08, size
		l.Position, l.Size = UDim2.fromOffset(110, y), UDim2.fromOffset(340, size + 8)
		return l
	end
	line("welcome", 88, 18, rgb(190,170,230))
	line(player.DisplayName, 116, 34, WHITE)
	line("to gun studio <3", 164, 16, rgb(190,170,230))
	line("by 9_a38k | inspired by i_.i_.i_.i_.", 326, 11, rgb(40,25,70))
	local enter = ui("TextButton", 210, 218, 140, 40, textProps("Enter", PURPLE), welcome)
	local pop = make("UIScale", {}, enter)
	local TweenService = game:GetService("TweenService")
	TweenService:Create(pop, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Scale = 1.08 }):Play()
	enter.Activated:Connect(function()
		welcome:Destroy()
		for child in pairs(hidden) do child.Visible = true end
		refresh()
		local zoom = main:FindFirstChildOfClass("UIScale")
		local full = zoom.Scale
		zoom.Scale = full * 0.85
		TweenService:Create(zoom, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = full }):Play()
	end)
end

---------------- snowy backdrop ----------------
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 10
local backGui = make("ScreenGui", { Name = "GunStudioSnow", IgnoreGuiInset = true, ResetOnSpawn = false,
	DisplayOrder = 9 }, playerGui)
local shade = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(0,0,0),
	BackgroundTransparency = 0.45, BorderSizePixel = 0 }, backGui)
local flakes = {}
for i = 1, 140 do
	local z = math.random(2, 7)
	local f = make("Frame", { Size = UDim2.fromOffset(z, z), BackgroundColor3 = WHITE, BorderSizePixel = 0,
		BackgroundTransparency = 0.7 - z * 0.08 }, shade)
	round(f, 8)
	flakes[i] = { f = f, x = math.random(), y = math.random(), z = z }
end
local snowConn = RunService.RenderStepped:Connect(function(dt)
	for i, k in ipairs(flakes) do
		k.y = (k.y + dt * k.z * 0.022) % 1
		k.f.Position = UDim2.new(k.x, math.sin(os.clock() * 1.3 + i) * k.z * 4, k.y, -8)
	end
end)

-- hide button, so the menu doesn't block your game
local pill
local function show(open)
	main.Visible, shade.Visible, pill.Visible = open, open, not open
end
button("-", 488, 12, 28, 28, function() show(false) end)
pill = button("gun studio", 0, 0, 110, 34, function() show(true) end)
pill.Parent, pill.Position, pill.Visible = gui, UDim2.new(0, 12, 0.5, 0), false

-- admin tab: sends your game's admin commands for you
local adminPanel = ui("TextButton", 8, 50, 544, 304, { Text = "", AutoButtonColor = false,
	BackgroundColor3 = rgb(16,12,28), ZIndex = 8, Visible = false })

-- snow on the Admin tab too (it covers the menu's own snow)
adminPanel.ClipsDescendants = true
for i = 1, 50 do
	local size = math.random(2, 4)
	local f = make("Frame", { Size = UDim2.fromOffset(size, size), BackgroundColor3 = WHITE, BorderSizePixel = 0,
		BackgroundTransparency = math.random(30, 70) / 100, ZIndex = 0 }, adminPanel)
	round(f, 4)
	table.insert(snow, { f = f, x = math.random(0, 544), y = math.random(0, 362), speed = size * 9 })
end

local function send(message)
	local TextChatService = game:GetService("TextChatService")
	return pcall(function()
		if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
			TextChatService.TextChannels.RBXGeneral:SendAsync(message)
		else
			game:GetService("ReplicatedStorage").DefaultChatSystemChatEvents.SayMessageRequest:FireServer(message, "All")
		end
	end)
end

-- lets you type only the start of a username or display name
local function fullName(typed)
	local low = string.lower(typed)
	for _, who in ipairs(Players:GetPlayers()) do
		if string.sub(string.lower(who.Name), 1, #low) == low
			or string.sub(string.lower(who.DisplayName), 1, #low) == low then
			return who.Name
		end
	end
	return typed
end

local note = ui("TextLabel", 20, 250, 504, 30, textProps("Type a name, then press Send"), adminPanel)
for i, row in ipairs({ { "/sheriff", "Sheriff name", true }, { "/murderer", "Murderer name", true },
	{ "/map", "Map name", false } }) do
	local y = 20 + (i-1) * 70
	local input = box(row[2], 20, y, 370, 46)
	input.Parent = adminPanel
	button("Send " .. row[1], 402, y, 122, 46, function()
		local value = input.Text:match("^%s*(.-)%s*$")
		if value == "" then note.Text = "Type a " .. string.lower(row[2]) .. " first"; return end
		if row[3] then value = fullName(value) end
		local command = row[1] .. " " .. value
		note.Text = send(command) and ("Sent " .. command) or "Couldn't send it in this game"
	end).Parent = adminPanel
end
button("Admin", 424, 12, 60, 28, function() adminPanel.Visible = not adminPanel.Visible end)
for _, t in ipairs(tabs) do
	tabButtons[t].Activated:Connect(function() adminPanel.Visible = false end)
end

-- purple to black gradient on the text only
local function styleText(o)
	if not (o:IsA("TextButton") or o:IsA("TextLabel")) or o.Text == "" then return end
	local copy = make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = o.Text,
		Font = o.Font, TextSize = o.TextSize, TextColor3 = WHITE }, o)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(125,45,230), rgb(8,0,18)) }, copy)
	o.TextTransparency = 1
	o:GetPropertyChangedSignal("Text"):Connect(function() copy.Text = o.Text end)
end
-- white outline that follows the rounded buttons
for _, o in ipairs(gui:GetDescendants()) do
	if o:IsA("TextButton") and o.Text ~= "" then
		make("UIStroke", { Color = rgb(150,100,255), Thickness = 1.5,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	end
	styleText(o)
end

---------------- loops ----------------
local function paintWith(item, s)
	local color = colorOf(s)
	if not color and not s.picture then return end
	look, picture = s.look, s.picture
	paintAll(item, color or WHITE)
end

local heldKind, heldAt, thrown, last = "Bomb", 0, {}, 0
local loop = RunService.Heartbeat:Connect(function(dt)
	for _, f in ipairs(snow) do
		f.y = (f.y + f.speed * dt) % 362
		f.f.Position = UDim2.fromOffset(f.x + math.sin(os.clock() + f.speed) * 8, f.y)
	end
	cam.CFrame = CFrame.new(center + CFrame.Angles(0, os.clock() * 0.8, 0):VectorToWorldSpace(
		Vector3.new(0, dist * 0.25, dist)), center)
	if os.clock() - last < 0.05 then return end
	last = os.clock()
	local current = itemsFor(tab)[1]
	if current ~= shown then rebuild(current) end
	for _, t in ipairs(tabs) do
		for _, item in ipairs(itemsFor(t)) do
			paintWith(item, settings[t])
			if (t == "Bomb" or t == "Gold") and item.Parent == player.Character then heldKind, heldAt = t, os.clock() end
		end
	end
	if model then paintWith(model, settings[tab]) end
	for obj, kind in pairs(thrown) do
		if obj.Parent then paintWith(obj, settings[kind]) else thrown[obj] = nil end
	end
	edge.Rotation = (os.clock() * 60) % 360
end)

-- thrown bombs and your own shot beams
local worldConn = workspace.DescendantAdded:Connect(function(obj)
	local kind, recent = heldKind, os.clock() - heldAt < 2
	task.defer(function()
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root or not obj.Parent then return end
		if recent and (obj:IsA("BasePart") or obj:IsA("Model")) and string.find(string.lower(obj.Name), "bomb") then
			if not obj:FindFirstAncestorOfClass("Tool") and (obj:GetPivot().Position - root.Position).Magnitude < 20 then
				thrown[obj] = kind
			end
		elseif obj:IsA("Beam") and obj.Name == "CustomBeam" then
			local mine = false
			for _, a in pairs({ obj.Attachment0, obj.Attachment1 }) do
				if (a.WorldPosition - root.Position).Magnitude < 12 then mine = true end
			end
			if not mine then return end
			local size = beam == 2 and 2.5 or beam == 3 and 0.4 or 1
			obj.Width0, obj.Width1 = obj.Width0 * size, obj.Width1 * size
			local color = colorOf(settings.Gun)
			if color then obj.Color = ColorSequence.new(color) end
		end
	end)
end)

gui.Destroying:Connect(function()
	loop:Disconnect()
	worldConn:Disconnect()
	moveConn:Disconnect()
	endConn:Disconnect()
	untint()
	snowConn:Disconnect()
	backGui:Destroy()
end)
