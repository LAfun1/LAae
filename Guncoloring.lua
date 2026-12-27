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
local applied = {} -- weapon -> which mode is on it right now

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

-- puts a weapon back exactly how it was
local function untint(item)
	if item then applied[item] = nil else table.clear(applied) end
	for obj, r in pairs(records) do
		local holder = r.Parent or obj -- hidden textures remember where they were
		if not item or holder == item or holder:IsDescendantOf(item) then
			if r.proxy then r.proxy:Destroy() end
			for _, key in ipairs({ "Color", "VertexColor", "Material", "Transparency", "TextureID", "TextureId", "UsePartColor", "Parent" }) do
				if r[key] ~= nil then pcall(function() obj[key] = r[key] end) end
			end
			records[obj] = nil
		end
	end
end

local function save(obj, keys)
	local r = records[obj]
	if not r then
		r = {}
		for _, key in ipairs(keys) do r[key] = obj[key] end
		records[obj] = r
	end
	return r
end

local function paintAll(item, color)
	-- Smooth keeps the original look and only changes the color
	if look == 1 and not picture then
		tintKeep(item, color)
		return
	end
	local glass = looks[look] == "Glass" -- glass always stays clear, no colors
	local c = (glass or (picture and look ~= 3)) and Color3.new(1, 1, 1) or color
	local tex = not glass and picture or ""
	local parts = item:GetDescendants()
	table.insert(parts, item)
	for _, obj in ipairs(parts) do
		if obj:IsA("SurfaceAppearance") then
			save(obj, { "Parent" })
			obj.Parent = nil
		elseif obj:IsA("SpecialMesh") then
			save(obj, { "TextureId", "VertexColor" })
			obj.TextureId = tex
			obj.VertexColor = Vector3.new(c.R, c.G, c.B)
		elseif obj:IsA("BasePart") then
			local keys = { "Color", "Material", "Transparency" }
			if obj:IsA("MeshPart") then table.insert(keys, "TextureID") end
			if obj:IsA("UnionOperation") then table.insert(keys, "UsePartColor") end
			local r = save(obj, keys)
			if r.Transparency < 1 then -- keep hidden parts hidden
				obj.Color = c
				obj.Material = look == 1 and Enum.Material.SmoothPlastic or Enum.Material[looks[look]]
				obj.Transparency = glass and 0.7 or r.Transparency
				if obj:IsA("MeshPart") then obj.TextureID = tex end
				if obj:IsA("UnionOperation") then obj.UsePartColor = true end
			end
		elseif not glass and (obj:IsA("ParticleEmitter") or obj:IsA("Beam") or obj:IsA("Trail")) then
			save(obj, { "Color" })
			obj.Color = ColorSequence.new(color)
		elseif not glass and obj:IsA("Light") then
			save(obj, { "Color" })
			obj.Color = color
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

local hideMenu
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
button("X", 520, 12, 28, 28, function() hideMenu() end)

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
local shootId, soundBox, muted = nil, nil, {}
for i, name in ipairs({ "Smooth", "Glass", "Glow", "Icy" }) do
	finishes[i] = button(name, 14 + (i-1) * 76, 280, 70, 32, function() settings[tab].look = i; refresh() end)
end
local beams = { "Smooth", "Thick", "Thin" }
local beamButton
beamButton = button("Beam: Smooth", 332, 292, 214, 28, function()
	beam = beam % #beams + 1
	beamButton.Text = "Beam: " .. beams[beam]
end)
soundBox = box("Shoot sound ID", 332, 324, 214, 26)
soundBox.FocusLost:Connect(function()
	shootId = soundBox.Text:match("%d+")
	soundBox.Text = shootId or ""
end)

local lastShot = 0
local function playShot()
	if not shootId or os.clock() - lastShot < 0.2 then return end
	lastShot = os.clock()
	local sound = make("Sound", { SoundId = "rbxassetid://" .. shootId, Volume = 1 }, game:GetService("SoundService"))
	sound:Play()
	game:GetService("Debris"):AddItem(sound, 8)
end

-- silence the gun's own shot sound while you use a custom one
local function muteGun()
	for sound, volume in pairs(muted) do
		if not shootId then sound.Volume = volume; muted[sound] = nil end
	end
	if not shootId then return end
	for _, item in ipairs(itemsFor("Gun")) do
		for _, d in ipairs(item:GetDescendants()) do
			local n = string.lower(d.Name)
			if d:IsA("Sound") and (n:find("shoot") or n:find("shot") or n:find("fire")) then
				muted[d] = muted[d] or d.Volume
				d.Volume = 0
			end
		end
	end
end

button("Reset", 14, 320, 298, 30, function()
	settings[tab] = { look = 1 }
	for _, item in ipairs(itemsFor(tab)) do untint(item) end
	if tab == "Gun" then shootId, soundBox.Text, beam, beamButton.Text = nil, "", 1, "Beam: Smooth" end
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
	soundBox.Visible = tab == "Gun"
end
refresh()

local openFront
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
		if openFront then task.defer(openFront) end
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
local show
function show(open)
	main.Visible, shade.Visible, pill.Visible = open, open, not open
end
button("<", 488, 12, 28, 28, function() openFront() end)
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

---------------- cute front menu ----------------
-- add your own textures here: { "Name", "texture id" }
local MY_TEXTURES = {
}
local front = make("Frame", { Size = UDim2.fromOffset(300, 410), Position = UDim2.fromScale(0.5, 0.5),
	AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = rgb(255,248,244), Active = true,
	Draggable = true, Visible = false }, gui)
round(front, 20)
make("UIStroke", { Color = rgb(95,190,120), Thickness = 4 }, front)
make("UIScale", { Scale = math.min(1, screen.Y / 470) }, front)

local function cute(class, text, x, y, w, h, color, textColor, parent)
	local o = ui(class, x, y, w, h, { Text = text, BackgroundColor3 = color, TextColor3 = textColor,
		Font = Enum.Font.FredokaOne, TextSize = 16 }, parent or front)
	o:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 14)
	return o
end
local white, ink = rgb(255,255,255), rgb(45,35,55)
cute("TextLabel", "COLOR SCOPE", 62, 10, 180, 34, white, rgb(75,175,105)).TextSize = 22
cute("TextButton", "X", 254, 10, 34, 34, rgb(240,100,115), white).Activated:Connect(function() hideMenu() end)
cute("TextButton", "-", 14, 10, 34, 34, rgb(255,190,90), white).Activated:Connect(function() show(false) end)
local current = cute("TextLabel", "Pick a style", 14, 52, 272, 34, white, ink)

local function restoreTab()
	settings[tab] = { look = 1 }
	for _, item in ipairs(itemsFor(tab)) do untint(item) end
	shown = nil
	current.Text = "Normal"
	refresh()
end
cute("TextButton", "NORMAL - RESTORE", 14, 90, 272, 34, white, ink).Activated:Connect(restoreTab)

local tabColors = { rgb(80,190,110), rgb(195,70,75), rgb(240,160,60), rgb(150,100,185) }
local chips = {}
for i, t in ipairs(tabs) do
	chips[i] = cute("TextButton", t, 14 + (i-1) * 69, 130, 65, 34, tabColors[i], white)
	chips[i].Activated:Connect(function()
		tab = t
		for j, c in ipairs(chips) do c.BackgroundTransparency = j == i and 0 or 0.45 end
		current.Text = t .. " selected"
		refresh()
	end)
	chips[i].BackgroundTransparency = i == 1 and 0 or 0.45
end

local search = cute("TextBox", "", 14, 170, 272, 32, white, ink)
search.PlaceholderText, search.ClearTextOnFocus = "Search styles...", false
local list = make("ScrollingFrame", { Position = UDim2.fromOffset(14, 208), Size = UDim2.fromOffset(272, 154),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y }, front)
make("UIListLayout", { Padding = UDim.new(0, 6) }, list)

-- name, color, finish (1 Smooth, 2 Glass, 3 Glow, 4 Icy), texture id
local styles = {
	{ "Frog Pond", rgb(110,215,130), 1 }, { "Lemon Star", rgb(255,210,50), 1 },
	{ "Strawberry Milk", rgb(255,135,190), 1 }, { "Blue Raspberry", rgb(120,200,255), 1 },
	{ "Candy Cane", rgb(235,55,70), 3 }, { "Snow Angel", rgb(240,248,255), 3 },
	{ "Frostbite", rgb(150,230,255), 4 }, { "Grape Soda", rgb(170,120,255), 1 },
	{ "Gingerbread", rgb(185,115,65), 1 }, { "Crystal Clear", rgb(225,240,250), 2 },
	{ "Rainbow", "rainbow", 1 },
}
for _, mine in ipairs(MY_TEXTURES) do table.insert(styles, { mine[1], rgb(255,255,255), 1, mine[2] }) end

local rows = {}
for _, st in ipairs(styles) do
	local color = typeof(st[2]) == "Color3" and st[2] or rgb(255,170,90)
	local b = cute("TextButton", st[1], 0, 0, 262, 34, color, ink, list)
	rows[b] = string.lower(st[1])
	b.Activated:Connect(function()
		local set = settings[tab]
		set.color, set.look = st[2], st[3]
		set.picture = st[4] and ("rbxthumb://type=Asset&id=" .. st[4] .. "&w=420&h=420") or nil
		current.Text = st[1]
		refresh()
	end)
end
search:GetPropertyChangedSignal("Text"):Connect(function()
	local query = string.lower(search.Text)
	for b, name in pairs(rows) do b.Visible = string.find(name, query, 1, true) ~= nil end
end)

cute("TextButton", "MORE: wheel, beam, sound, admin", 14, 368, 272, 32, rgb(95,190,120), white).Activated:Connect(function()
	front.Visible, main.Visible = false, true
end)

-- holiday decorations
for _, d in ipairs({ { "🎄", -26, -30, 62 }, { "⭐", 34, -34, 30 }, { "⛄", 274, 458, 46 }, { "🎁", -26, 464, 40 } }) do
	make("TextLabel", { Text = d[1], Position = UDim2.fromOffset(d[2], d[3]), Size = UDim2.fromOffset(d[4], d[4]),
		BackgroundTransparency = 1, TextScaled = true, ZIndex = 5 }, front)
end

openFront = function() main.Visible, front.Visible = false, true end
show = function(open)
	main.Visible, front.Visible, shade.Visible = false, open, open
end
hideMenu = function() show(false) end

-- round icon that always stays on screen: tap to open or close, drag to move
pill:Destroy()
pill = make("TextButton", { Text = "🎨", TextSize = 28, Size = UDim2.fromOffset(60, 60),
	Position = UDim2.new(0, 14, 0.45, 0), BackgroundColor3 = rgb(255,248,244), Active = true, ZIndex = 20 }, gui)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, pill)
make("UIStroke", { Color = rgb(255,120,170), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pill)

-- picture icon from your GitHub (keeps the emoji if your executor can't load it)
local ICON_URL = "https://raw.githubusercontent.com/LAfun1/LAae/refs/heads/main/icon.jpg"
task.spawn(function()
	local ok, asset = pcall(function()
		writefile("gunstudio_icon.jpg", game:HttpGet(ICON_URL))
		return (getcustomasset or getsynasset)("gunstudio_icon.jpg")
	end)
	if ok and pill.Parent then
		local image = make("ImageLabel", { Image = asset, Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop, ZIndex = 21 }, pill)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, image)
		pill.Text = ""
	end
end)

-- a short press opens or closes the menu, a longer move drags the icon
local press, pressAt, pillAt, moved
pill.InputBegan:Connect(function(input)
	if pressed(input) then press, pressAt, pillAt, moved = input, input.Position, pill.Position, false end
end)
local pillMove = UIS.InputChanged:Connect(function(input)
	if not press or not (input == press or input.UserInputType == Enum.UserInputType.MouseMovement) then return end
	local d = input.Position - pressAt
	if d.Magnitude > 10 then moved = true end
	if moved then
		pill.Position = UDim2.new(pillAt.X.Scale, pillAt.X.Offset + d.X, pillAt.Y.Scale, pillAt.Y.Offset + d.Y)
	end
end)
local pillEnd = UIS.InputEnded:Connect(function(input)
	if not press or not pressed(input) then return end
	press = nil
	if not moved then show(not (front.Visible or main.Visible)) end
end)
gui.Destroying:Connect(function() pillMove:Disconnect(); pillEnd:Disconnect() end)

---------------- animations + shift lock ----------------
do
	local Tween = game:GetService("TweenService")
	local function tween(o, t, goal, style)
		local a = Tween:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint), goal)
		a:Play()
		return a
	end
	local frontScale = front:FindFirstChildOfClass("UIScale")
	local full = math.min(1, screen.Y / 540)
	frontScale.Scale = full
	front.Size = UDim2.fromOffset(300, 486)

	-- tabs slide the list inside a clipped holder
	local holder = make("Frame", { Position = list.Position, Size = list.Size, BackgroundTransparency = 1,
		ClipsDescendants = true }, front)
	list.Position, list.Size, list.Parent = UDim2.new(), UDim2.fromScale(1, 1), holder

	local function cascade()
		local n = 0
		for _, row in ipairs(list:GetChildren()) do
			if row:IsA("TextButton") then
				local sc = row:FindFirstChildOfClass("UIScale") or make("UIScale", {}, row)
				sc.Scale = 0
				task.delay(n * 0.035, tween, sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
				n += 1
			end
		end
	end
	local oldTab = 1
	for i, chip in ipairs(chips) do
		chip.Activated:Connect(function()
			list.Position = UDim2.fromScale(i >= oldTab and 1 or -1, 0)
			tween(list, 0.4, { Position = UDim2.new() })
			oldTab = i
			list.CanvasPosition = Vector2.zero
			cascade()
		end)
	end

	-- bounce on every button, glowing ring on the picked style
	local ringSel = make("UIStroke", { Color = rgb(255,90,160), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	for _, b in ipairs(front:GetDescendants()) do
		if b:IsA("TextButton") then
			local sc = b:FindFirstChildOfClass("UIScale") or make("UIScale", {}, b)
			b.MouseEnter:Connect(function() tween(sc, 0.2, { Scale = 1.05 }) end)
			b.MouseLeave:Connect(function() tween(sc, 0.2, { Scale = 1 }) end)
			b.Activated:Connect(function()
				sc.Scale = 0.88
				tween(sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
				if b.Parent == list then ringSel.Parent = b end
			end)
		end
	end

	-- open / close pop
	local isOpen = false
	show = function(open)
		isOpen = open
		main.Visible, shade.Visible = false, open
		if open then
			front.Visible = true
			frontScale.Scale = full * 0.5
			tween(frontScale, 0.45, { Scale = full }, Enum.EasingStyle.Back)
			cascade()
		else
			tween(frontScale, 0.2, { Scale = 0 }).Completed:Connect(function()
				if not isOpen then front.Visible = false end
			end)
		end
	end
	openFront = function() show(true) end

	-- shift lock and crosshairs
	local locked, styleIndex = false, 1
	local crosshairs = { { "Dot", "•" }, { "Plus", "+" }, { "Circle", "○" }, { "Heart", "♥" }, { "Star", "★" } }
	local cross = make("TextLabel", { Text = "•", Size = UDim2.fromOffset(40, 40), Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, TextColor3 = rgb(255,120,180),
		TextSize = 30, Font = Enum.Font.GothamBold, TextStrokeTransparency = 0.3, Visible = false }, gui)
	local lockIcon = make("TextButton", { Text = "🔓", TextSize = 26, Size = UDim2.fromOffset(52, 52),
		Position = UDim2.new(1, -74, 0.55, 0), BackgroundColor3 = rgb(255,248,244), Visible = false }, gui)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, lockIcon)
	local lockRow
	local function setLock(on)
		locked = on
		cross.Visible = on
		lockIcon.Text = on and "🔒" or "🔓"
		lockRow.Text = on and "Shift lock: On" or "Shift lock: Off"
		if on then lockIcon.Visible = true end
		if not on then
			UIS.MouseBehavior = Enum.MouseBehavior.Default
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum then hum.AutoRotate = true; tween(hum, 0.25, { CameraOffset = Vector3.zero }) end
		end
	end
	lockRow = cute("TextButton", "Shift lock: Off", 14, 406, 134, 32, rgb(255,150,190), white)
	lockRow.Activated:Connect(function() setLock(not locked) end)
	lockIcon.Activated:Connect(function() setLock(not locked) end)
	local crossRow = cute("TextButton", "Cursor: Dot", 152, 406, 134, 32, rgb(150,120,220), white)
	crossRow.Activated:Connect(function()
		styleIndex = styleIndex % #crosshairs + 1
		crossRow.Text = "Cursor: " .. crosshairs[styleIndex][1]
		cross.Text = crosshairs[styleIndex][2]
	end)
	cute("TextButton", "🎲 Random", 14, 442, 134, 32, rgb(255,190,90), white).Activated:Connect(function()
		local st = styles[math.random(#styles)]
		local set = settings[tab]
		set.color, set.look, set.picture = st[2], st[3], nil
		current.Text = st[1]
		refresh()
	end)
	local snowOn = true
	local snowRow = cute("TextButton", "Snow: On", 152, 442, 134, 32, rgb(110,180,230), white)
	snowRow.Activated:Connect(function()
		snowOn = not snowOn
		backGui.Enabled = snowOn
		snowRow.Text = snowOn and "Snow: On" or "Snow: Off"
	end)

	local keyConn = UIS.InputBegan:Connect(function(input, typing)
		if not typing and input.KeyCode == Enum.KeyCode.V then setLock(not locked) end
	end)
	RunService:BindToRenderStep("GunStudioLock", Enum.RenderPriority.Camera.Value + 1, function()
		if not locked then return end
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not hum or not root or hum.Health <= 0 then return end
		if UIS.MouseEnabled then UIS.MouseBehavior = Enum.MouseBehavior.LockCenter end
		hum.AutoRotate = false
		hum.CameraOffset = hum.CameraOffset:Lerp(Vector3.new(1.75, 0, 0), 0.2)
		local look = workspace.CurrentCamera.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude > 0.01 then root.CFrame = CFrame.lookAt(root.Position, root.Position + flat) end
		cross.Rotation = math.sin(os.clock() * 3) * 8
	end)
	gui.Destroying:Connect(function()
		setLock(false)
		keyConn:Disconnect()
		RunService:UnbindFromRenderStep("GunStudioLock")
	end)
end

---------------- loops ----------------
local function paintWith(item, s)
	local color = colorOf(s)
	local mode = s.look .. "|" .. (s.picture or "")
	-- changing mode starts again from the original weapon
	if applied[item] and applied[item] ~= mode then untint(item) end
	if not color and not s.picture and s.look == 1 then
		if applied[item] then untint(item) end
		return
	end
	applied[item] = mode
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
	muteGun()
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
			playShot()
			-- keep re-applying, because the game changes the beam while it fades
			local base0, base1, set0, set1 = obj.Width0, obj.Width1, nil, nil
			while obj.Parent and gui.Parent do
				local color = colorOf(settings.Gun)
				if color then obj.Color = ColorSequence.new(color) end
				local size = beam == 2 and 2.5 or beam == 3 and 0.4 or 1
				if size ~= 1 then
					if obj.Width0 ~= set0 then base0 = obj.Width0 end
					if obj.Width1 ~= set1 then base1 = obj.Width1 end
					obj.Width0, obj.Width1 = base0 * size, base1 * size
					set0, set1 = obj.Width0, obj.Width1
				end
				RunService.RenderStepped:Wait()
			end
		end
	end)
end)

gui.Destroying:Connect(function()
	loop:Disconnect()
	worldConn:Disconnect()
	for sound, volume in pairs(muted) do sound.Volume = volume end
	moveConn:Disconnect()
	endConn:Disconnect()
	untint()
	snowConn:Disconnect()
	backGui:Destroy()
end)
