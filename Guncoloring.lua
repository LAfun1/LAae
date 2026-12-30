-- Gun Studio by 9_a38k
-- Inspired by i_.i_.i_.i_. on Discord
-- PC: press ' to open or close. Phone/iPad: tap the round button.

-- OPEN BUTTON SETTINGS
local ICON_URL = "https://i.pinimg.com/736x/45/6b/8f/456b8f7de632ac3cc01c2a05cb72d5f0.jpg" -- picture
local ICON_EMOJI = "🎨" -- shown if the picture can't load
local ICON_SIZE = 46

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Tween = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
for _, name in ipairs({ "GunColoringMenu", "GunStudioSnow", "GunStudioCursor" }) do
	local old = playerGui:FindFirstChild(name)
	if old then old:Destroy() end
end

local rgb = Color3.fromRGB
local WHITE, INK, SOFT, ACCENT = rgb(255,255,255), rgb(235,232,245), rgb(30,30,36), rgb(150,105,240)
local looks = { "Smooth", "Glass", "Neon", "ForceField" }
local look, picture = 1, nil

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
local tab, goldItems, beam, shootId = "Gun", {}, 1, nil
local BEAMS = { { "Normal", 1 }, { "Thick", 2.5 }, { "Thin", 0.4 } }

-- add more here: { "Name", "id" }
local PICTURES = { { "Galaxy", "3131549391" }, { "Galaxy Hair", "275625339" },
	{ "Sakura", "1367427819" }, { "Cat Gun", "5205790826" } }
local SOUNDS = { { "Sci-fi Laser", "4489709429" }, { "Laser Gun", "6440571654" }, { "Laser SFX", "6167219547" },
	{ "Laser Shot", "6603571443" }, { "Laser Beam", "4571098531" }, { "Sniper", "8974751426" } }

local SPEEDS = { { "Slow", 0.08 }, { "Normal", 0.25 }, { "Fast", 0.8 } }
local speed = 2
local function colorOf(s)
	if s.color == "rainbow" then return Color3.fromHSV((os.clock() * SPEEDS[speed][2]) % 1, 0.85, 1) end
	return s.color
end
local function thumb(id) return "rbxthumb://type=Asset&id=" .. id .. "&w=420&h=420" end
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
			local n, kind = string.lower(t.Name), nil
			if goldItems[idOf(t)] then kind = "Gold"
			elseif string.find(n, "bomb") then kind = string.find(n, "gold") and "Gold" or "Bomb"
			elseif n == "knife" then kind = "Knife"
			elseif n == "gun" or string.find(n, "scope") then kind = "Gun" end
			if kind == which then table.insert(found, t) end
		end
	end
	return found
end

---------------- ui helpers ----------------
local gui = make("ScreenGui", { Name = "GunColoringMenu", ResetOnSpawn = false, DisplayOrder = 10,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
local function tween(o, t, goal, style)
	local a = Tween:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint), goal)
	a:Play()
	return a
end
local function round(o, r) make("UICorner", { CornerRadius = UDim.new(0, r or 10) }, o) end
local function ui(class, parent, x, y, w, h, props, r)
	props.Position, props.Size, props.BorderSizePixel = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), 0
	local o = make(class, props, parent)
	round(o, r)
	return o
end
local function label(parent, text, x, y, w, h, size, color)
	return ui("TextLabel", parent, x, y, w, h, { Text = text, BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
		TextSize = size or 12, TextColor3 = color or INK })
end
local function button(parent, text, x, y, w, h, fn, color)
	local b = ui("TextButton", parent, x, y, w, h, { Text = text, BackgroundColor3 = color or SOFT, AutoButtonColor = false,
		Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = INK })
	local sc = make("UIScale", {}, b)
	b.MouseEnter:Connect(function() tween(sc, 0.2, { Scale = 1.05 }) end)
	b.MouseLeave:Connect(function() tween(sc, 0.2, { Scale = 1 }) end)
	b.Activated:Connect(function()
		sc.Scale = 0.9
		tween(sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		if fn then fn() end
	end)
	return b
end
local function box(parent, hint, x, y, w, h)
	return ui("TextBox", parent, x, y, w, h, { Text = "", PlaceholderText = hint, ClearTextOnFocus = false,
		BackgroundColor3 = SOFT, Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = INK })
end
local function scroller(parent, x, y, w, h)
	local f = make("ScrollingFrame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y }, parent)
	make("UIListLayout", { Padding = UDim.new(0, 5) }, f)
	return f
end

---------------- panel ----------------
local screen = workspace.CurrentCamera.ViewportSize
local full = math.min(1, screen.X / 600, screen.Y / 470)
local function group(name)
	local g = ui("CanvasGroup", gui, 0, 0, 580, 430, { Name = name, BackgroundColor3 = rgb(8,8,10), Visible = false,
		GroupTransparency = 1, Active = true }, 75)
	g.ZIndex = 2
	g.AnchorPoint, g.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	make("UIStroke", { Color = rgb(70,60,100), Thickness = 2 }, g)
	return g, make("UIScale", { Scale = full }, g)
end
local main, mainScale = group("Main")
local title = label(main, "Gun Studio", 16, 12, 120, 28, 18, ACCENT)
title.Active = true
local skins = ui("CanvasGroup", main, 0, 50, 580, 350, { BackgroundTransparency = 1 })
local admin = ui("CanvasGroup", main, 0, 50, 580, 350, { BackgroundTransparency = 1, Visible = false })

local refresh, showPage
local tabButtons = {}
for i, t in ipairs({ "Gun", "Knife", "Bomb", "Gold", "Admin" }) do
	tabButtons[t] = button(main, t, 140 + (i-1) * 68, 12, 62, 28, function() showPage(t) end)
end

local view = ui("ViewportFrame", skins, 14, 0, 200, 150, { BackgroundColor3 = rgb(18,18,22),
	Ambient = rgb(170,170,170), LightColor = WHITE })
local cam = make("Camera", { FieldOfView = 40 }, view)
view.CurrentCamera = cam
local model, shown, center, dist = nil, nil, Vector3.zero, 6
local function rebuild(item)
	if model then untint(model); model:Destroy() end
	model, shown = make("Model", {}, nil), item
	if item then
		untint(item)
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

---------------- color squares ----------------
for col = 0, 5 do
	for row = 0, 5 do
		local color
		if row == 5 then
			color = Color3.new(1 - col / 5, 1 - col / 5, 1 - col / 5)
		else
			local shade = ({ { 0.3, 1 }, { 0.6, 1 }, { 1, 1 }, { 1, 0.7 }, { 1, 0.45 } })[row + 1]
			color = Color3.fromHSV(({ 0, 0.08, 0.15, 0.33, 0.6, 0.78 })[col + 1], shade[1], shade[2])
		end
		button(skins, "", 228 + col * 29, row * 25, 25, 22, function() settings[tab].color = color; refresh() end, color)
	end
end

local hex = box(skins, "#hex color", 228, 158, 170, 28)
button(skins, "Rainbow", 228, 192, 96, 28, function() settings[tab].color = "rainbow"; refresh() end)
local speedButton
speedButton = button(skins, "Normal", 328, 192, 70, 28, function() speed = speed % #SPEEDS + 1; refresh() end)
local pic = box(skins, "Picture ID", 228, 226, 170, 28)
local sound = box(skins, "Shoot sound ID", 228, 260, 170, 28)

-- beam chooser with a live preview under it
local beamButtons = {}
for i, b in ipairs(BEAMS) do
	beamButtons[i] = button(skins, b[1], 228 + (i-1) * 58, 294, 54, 24, function() beam = i; refresh() end)
end
local stage = ui("Frame", skins, 228, 322, 170, 24, { BackgroundColor3 = rgb(25,20,38), ClipsDescendants = true })
local ray = ui("Frame", stage, 8, 12, 154, 5, { BackgroundColor3 = ACCENT }, 6)
ray.AnchorPoint = Vector2.new(0, 0.5)
local shine = make("UIGradient", {}, ray)
shine.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.5, 0),
	NumberSequenceKeypoint.new(1, 0.6) })

local finishes = {}
for i, name in ipairs({ "Smooth", "Glass", "Glow", "Icy" }) do
	finishes[i] = button(skins, name, 14 + (i-1) * 51, 158, 47, 28, function() settings[tab].look = i; refresh() end)
end
button(skins, "Reset", 14, 192, 200, 28, function()
	settings[tab] = { look = 1 }
	for _, item in ipairs(itemsFor(tab)) do untint(item) end
	if tab == "Gun" then shootId, beam = nil, 1 end
	shown = nil
	refresh()
end)
local goldButton = button(skins, "Held item = Gold bomb", 14, 260, 200, 28, function()
	local t = player.Character and player.Character:FindFirstChildOfClass("Tool")
	if t then goldItems[idOf(t)] = true end
end, rgb(120,92,20))

label(skins, "Picture skins", 410, 0, 156, 16)
local picList = scroller(skins, 410, 20, 156, 140)
for _, p in ipairs(PICTURES) do
	local b = button(picList, "      " .. p[1], 0, 0, 148, 34, function()
		settings[tab].picture, settings[tab].look = thumb(p[2]), 1
		refresh()
	end)
	ui("ImageLabel", b, 4, 3, 28, 28, { Image = thumb(p[2]), BackgroundTransparency = 1 })
end
label(skins, "Shot sounds (tap to hear)", 410, 168, 156, 16)
local soundList = scroller(skins, 410, 188, 156, 158)
local function playId(id)
	local s = make("Sound", { SoundId = "rbxassetid://" .. id, Volume = 1 }, game:GetService("SoundService"))
	s:Play()
	game:GetService("Debris"):AddItem(s, 8)
end
for _, snd in ipairs(SOUNDS) do
	button(soundList, snd[1], 0, 0, 148, 28, function() shootId = snd[2]; playId(shootId); refresh() end)
end

---------------- admin page ----------------
local function send(message)
	local chat = game:GetService("TextChatService")
	return pcall(function()
		if chat.ChatVersion == Enum.ChatVersion.TextChatService then
			chat.TextChannels.RBXGeneral:SendAsync(message)
		else
			game:GetService("ReplicatedStorage").DefaultChatSystemChatEvents.SayMessageRequest:FireServer(message, "All")
		end
	end)
end
local note = label(admin, "Type a name, then press Send", 20, 230, 540, 24)
for i, row in ipairs({ { "/sheriff", "Sheriff name" }, { "/murderer", "Murderer name" }, { "/map", "Map name" } }) do
	local input = box(admin, row[2], 20, 20 + (i-1) * 64, 400, 44)
	button(admin, "Send " .. row[1], 432, 20 + (i-1) * 64, 128, 44, function()
		local value = input.Text:match("^%s*(.-)%s*$")
		if value == "" then return end
		if row[1] ~= "/map" then
			for _, who in ipairs(Players:GetPlayers()) do
				if who.Name:lower():sub(1, #value) == value:lower() or who.DisplayName:lower():sub(1, #value) == value:lower() then
					value = who.Name
					break
				end
			end
		end
		note.Text = send(row[1] .. " " .. value) and ("Sent " .. row[1] .. " " .. value) or "Couldn't send it here"
	end, rgb(60,42,110))
end

---------------- refresh and pages ----------------
local page = "Gun"
refresh = function()
	local s = settings[tab]
	for t, b in pairs(tabButtons) do tween(b, 0.25, { BackgroundColor3 = t == page and rgb(95,62,180) or SOFT }) end
	for i, b in ipairs(finishes) do tween(b, 0.25, { BackgroundColor3 = i == s.look and rgb(95,62,180) or SOFT }) end
	for i, b in ipairs(beamButtons) do tween(b, 0.25, { BackgroundColor3 = i == beam and rgb(95,62,180) or SOFT }) end
	speedButton.Text = SPEEDS[speed][1]
	hex.Text = typeof(s.color) == "Color3" and ("#" .. s.color:ToHex()) or ""
	pic.Text = s.picture and s.picture:match("id=(%d+)") or ""
	sound.Text = shootId or ""
	tween(ray, 0.3, { Size = UDim2.fromOffset(154, 5 * BEAMS[beam][2]) })
	goldButton.Visible = tab == "Gold"
end
showPage = function(t)
	page = t
	if t ~= "Admin" then tab = t end
	admin.Visible, skins.Visible = t == "Admin", t ~= "Admin"
	local g = t == "Admin" and admin or skins
	g.Position, g.GroupTransparency = UDim2.fromOffset(40, 50), 1
	tween(g, 0.35, { Position = UDim2.fromOffset(0, 50), GroupTransparency = 0 })
	refresh()
end
hex.FocusLost:Connect(function()
	local h = hex.Text:match("^#?(%x%x%x%x%x%x)$")
	if h then settings[tab].color = Color3.fromHex(h) end
	refresh()
end)
pic.FocusLost:Connect(function()
	local id = pic.Text:match("%d+")
	settings[tab].picture = id and thumb(id) or nil
	refresh()
end)
sound.FocusLost:Connect(function() shootId = sound.Text:match("%d+"); refresh() end)

---------------- snow, welcome, open/close ----------------
local flakes = {}
local function addSnow(parent, count, color)
	for i = 1, count do
		local z = math.random(2, 6)
		local f = make("Frame", { Size = UDim2.fromOffset(z, z), BackgroundColor3 = color, BorderSizePixel = 0,
			BackgroundTransparency = 0.2, ZIndex = 0 }, parent)
		round(f, 6)
		table.insert(flakes, { f = f, x = math.random(), y = math.random(), z = z })
	end
end
local snowLayer = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 0 }, main)
addSnow(snowLayer, 70, WHITE)

local welcome, welcomeScale = group("Welcome")
addSnow(welcome, 50, rgb(190,200,250))
label(welcome, "welcome", 0, 100, 580, 24, 18, rgb(150,135,180))
label(welcome, player.DisplayName, 0, 130, 580, 44, 36, INK)
label(welcome, "to gun studio <3", 0, 180, 580, 22, 16, rgb(150,135,180))
label(welcome, "by 9_a38k | inspired by i_.i_.i_.i_.", 0, 366, 580, 18, 11, rgb(150,135,180))

local halo = ui("Frame", gui, 0, 0, 598, 448, { BackgroundColor3 = WHITE, BackgroundTransparency = 1 }, 84)
halo.AnchorPoint, halo.ZIndex = Vector2.new(0.5, 0.5), 1
local haloScale = make("UIScale", { Scale = 0 }, halo)
local keys = {}
for i = 0, 6 do keys[i + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i / 6) % 1, 0.85, 1)) end
local haloColors = make("UIGradient", { Color = ColorSequence.new(keys) }, halo)

local current, isOpen = welcome, false
local pillColors
local function burst(open)
	haloScale.Scale, halo.BackgroundTransparency, halo.Position = 0, 0, current.Position
	tween(haloScale, 0.6, { Scale = full })
	if not open then
		task.delay(0.35, function()
			if not isOpen then tween(halo, 0.35, { BackgroundTransparency = 1 }) end
		end)
	end
end
local function setOpen(open)
	isOpen = open
	local g = current
	burst(open)
	local sc = g == welcome and welcomeScale or mainScale
	if open then
		g.Visible = true
		sc.Scale = full * 0.85
		tween(g, 0.45, { GroupTransparency = 0 })
		tween(sc, 0.45, { Scale = full }, Enum.EasingStyle.Back)
	else
		tween(sc, 0.3, { Scale = full * 0.9 })
		tween(g, 0.3, { GroupTransparency = 1 }).Completed:Connect(function()
			if not isOpen then g.Visible = false end
		end)
	end
end
local enter = button(welcome, "Enter", 220, 236, 140, 40, function()
	local a = tween(welcome, 0.45, { GroupTransparency = 1 })
	a.Completed:Connect(function()
		welcome.Visible = false
		current = main
		setOpen(true)
		showPage("Gun")
	end)
end, ACCENT)
enter.TextColor3 = WHITE
local mini = button(main, "", 486, 10, 32, 32, function() setOpen(false) end, WHITE)
mini:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
make("UIGradient", { Rotation = 45, Color = ColorSequence.new(rgb(255,90,170), rgb(110,90,255)) }, mini)
local bar = ui("Frame", mini, 0, 0, 14, 3, { BackgroundColor3 = WHITE }, 2)
bar.AnchorPoint, bar.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
mini.MouseEnter:Connect(function() tween(bar, 0.25, { Rotation = 180, Size = UDim2.fromOffset(18, 3) }) end)
mini.MouseLeave:Connect(function() tween(bar, 0.25, { Rotation = 0, Size = UDim2.fromOffset(14, 3) }) end)

---------------- shift lock ----------------
local locked, style = false, 1
local CURSORS = { { "Off", "" }, { "Dot", "•" }, { "Plus", "+" }, { "Circle", "○" }, { "Heart", "♥" }, { "Star", "★" } }
local cursorGui = make("ScreenGui", { Name = "GunStudioCursor", ResetOnSpawn = false, DisplayOrder = 1000,
	IgnoreGuiInset = true }, playerGui)
local cross = make("TextLabel", { Text = "", Size = UDim2.fromOffset(40, 40), AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundTransparency = 1, TextColor3 = rgb(255,120,180), TextSize = 30,
	Font = Enum.Font.GothamBold, TextStrokeTransparency = 0.3, Visible = false }, cursorGui)
local lockRow
local lockIcon = button(gui, "🔓", 0, 0, 52, 52, nil, SOFT)
lockIcon.Position, lockIcon.TextSize, lockIcon.Visible = UDim2.new(1, -74, 0.55, 0), 24, false
local function setLock(on)
	locked = on
	lockIcon.Text = on and "🔒" or "🔓"
	lockRow.Text = on and "Lock: On" or "Lock: Off"
	if on then lockIcon.Visible = true return end
	UIS.MouseBehavior = Enum.MouseBehavior.Default
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum.AutoRotate, hum.CameraOffset = true, Vector3.zero end
end
lockRow = button(skins, "Lock: Off", 14, 226, 97, 28, function() setLock(not locked) end)
lockIcon.Activated:Connect(function() setLock(not locked) end)
local cursorRow
cursorRow = button(skins, "Cursor: Off", 117, 226, 97, 28, function()
	style = style % #CURSORS + 1
	cursorRow.Text = "Cursor: " .. CURSORS[style][1]
end)
local snowRow
snowRow = button(skins, "Snow: On", 14, 294, 200, 24, function()
	snowLayer.Visible = not snowLayer.Visible
	snowRow.Text = snowLayer.Visible and "Snow: On" or "Snow: Off"
end)
local hidMouse = false
RunService:BindToRenderStep("GunStudioCursor", Enum.RenderPriority.Last.Value, function()
	local on = style > 1 and (UIS.MouseEnabled or locked)
	cross.Visible = on or locked
	cross.Text = style > 1 and CURSORS[style][2] or "•"
	if locked then
		cross.Position = UDim2.fromScale(0.5, 0.5)
	else
		local m = UIS:GetMouseLocation()
		cross.Position = UDim2.fromOffset(m.X, m.Y)
	end
	if cross.Visible then
		UIS.MouseIconEnabled, hidMouse = false, true
	elseif hidMouse then
		UIS.MouseIconEnabled, hidMouse = true, false
	end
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
	local dir = workspace.CurrentCamera.CFrame.LookVector
	local flat = Vector3.new(dir.X, 0, dir.Z)
	if flat.Magnitude > 0.01 then root.CFrame = CFrame.lookAt(root.Position, root.Position + flat) end
end)

---------------- input: open button, drag, wheel ----------------
local function pressed(i)
	return i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1
end
local pill = ui("TextButton", gui, 0, 0, ICON_SIZE, ICON_SIZE, { Text = ICON_EMOJI, TextSize = ICON_SIZE * 0.5,
	BackgroundColor3 = SOFT, ZIndex = 20 }, 13)
pill.Position = UDim2.new(0, 14, 0.45, 0)
local pillStroke = make("UIStroke", { Color = WHITE, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pill)
pillColors = make("UIGradient", { Color = haloColors.Color }, pillStroke)
local pillScale = pill:FindFirstChildOfClass("UIScale") or make("UIScale", {}, pill)
pill.MouseEnter:Connect(function() tween(pillScale, 0.3, { Scale = 1.15 }, Enum.EasingStyle.Back); tween(pill, 0.3, { Rotation = 8 }) end)
pill.MouseLeave:Connect(function() tween(pillScale, 0.25, { Scale = 1 }); tween(pill, 0.25, { Rotation = 0 }) end)
task.spawn(function()
	local ok, asset = pcall(function()
		writefile("gunstudio_icon.jpg", game:HttpGet(ICON_URL))
		return (getcustomasset or getsynasset)("gunstudio_icon.jpg")
	end)
	if ok and pill.Parent then
		ui("ImageLabel", pill, 0, 0, ICON_SIZE, ICON_SIZE, { Image = asset, BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Crop }, 13)
		pill.Text = ""
	end
end)

local drag, startInput, startPos, moved
pill.InputBegan:Connect(function(i)
	if pressed(i) then drag, startInput, startPos, moved = pill, i.Position, pill.Position, false end
end)
title.InputBegan:Connect(function(i)
	if pressed(i) then drag, startInput, startPos = main, i.Position, main.Position end
end)
local connections = {}
table.insert(connections, UIS.InputChanged:Connect(function(i)
	if i.UserInputType ~= Enum.UserInputType.Touch and i.UserInputType ~= Enum.UserInputType.MouseMovement then return end
	if drag then
		local d = i.Position - startInput
		if d.Magnitude > 10 then moved = true end
		if moved or drag == main then
			drag.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end
end))
table.insert(connections, UIS.InputEnded:Connect(function(i)
	if not pressed(i) then return end
	if drag == pill and not moved then setOpen(not isOpen) end
	drag = nil
end))
table.insert(connections, UIS.InputBegan:Connect(function(i, typing)
	if typing then return end
	if i.KeyCode == Enum.KeyCode.Quote then setOpen(not isOpen)
	elseif i.KeyCode == Enum.KeyCode.V then setLock(not locked) end
end))

---------------- painting loops ----------------
local applied2 = applied
local function paintWith(item, s)
	local color = colorOf(s)
	local mode = s.look .. "|" .. (s.picture or "")
	if applied2[item] and applied2[item] ~= mode then untint(item) end
	if not color and not s.picture and s.look == 1 then
		if applied2[item] then untint(item) end
		return
	end
	applied2[item] = mode
	look, picture = s.look, s.picture
	paintAll(item, color or WHITE)
end
local function meshOf(o)
	if o:IsA("MeshPart") or o:IsA("SpecialMesh") then return o.MeshId end
end

local heldMeshes, heldKind, heldAt, thrown, muted, last = {}, "Bomb", 0, {}, {}, 0
table.insert(connections, RunService.Heartbeat:Connect(function(dt)
	for i, k in ipairs(flakes) do
		k.y = (k.y + dt * k.z * 0.022) % 1
		k.f.Position = UDim2.new(k.x, math.sin(os.clock() * 1.3 + i) * k.z * 4, k.y, -6)
	end
	local radius = 80 + math.sin(os.clock() * 1.5) * 10
	for _, g in ipairs({ main, welcome }) do g:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, radius) end
	halo:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, radius + 9)
	halo.Position = current.Position
	haloColors.Rotation = (os.clock() * 60) % 360
	if pillColors then pillColors.Rotation = (os.clock() * 120) % 360 end
	cam.CFrame = CFrame.new(center + CFrame.Angles(0, os.clock() * 0.8, 0):VectorToWorldSpace(
		Vector3.new(0, dist * 0.25, dist)), center)
	ray.BackgroundColor3 = colorOf(settings.Gun) or ACCENT
	shine.Offset = Vector2.new((os.clock() * 1.5) % 2 - 1, 0)
	if os.clock() - last < 0.05 then return end
	last = os.clock()

	for s, volume in pairs(muted) do
		if not shootId then s.Volume = volume; muted[s] = nil end
	end
	local first = itemsFor(tab)[1]
	if first ~= shown then rebuild(first) end
	for _, t in ipairs(tabs) do
		for _, item in ipairs(itemsFor(t)) do
			paintWith(item, settings[t])
			if t == "Gun" and shootId then
				for _, d in ipairs(item:GetDescendants()) do
					local n = d.Name:lower()
					if d:IsA("Sound") and (n:find("shoot") or n:find("shot") or n:find("fire")) then
						muted[d] = muted[d] or d.Volume
						d.Volume = 0
					end
				end
			elseif (t == "Bomb" or t == "Gold") and item.Parent == player.Character then
				heldKind, heldAt = t, os.clock()
				for _, d in ipairs(item:GetDescendants()) do
					local mesh = meshOf(d)
					if mesh and mesh ~= "" then heldMeshes[mesh] = true end
				end
			end
		end
	end
	if model then paintWith(model, settings[tab]) end
	for obj, kind in pairs(thrown) do
		if obj.Parent then paintWith(obj, settings[kind]) else thrown[obj] = nil end
	end
end))

local lastShot = 0
table.insert(connections, workspace.DescendantAdded:Connect(function(obj)
	local kind, recent = heldKind, os.clock() - heldAt < 4
	task.defer(function()
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root or not obj.Parent then return end
		if obj:IsA("Beam") and obj.Name == "CustomBeam" then
			local mine = false
			for _, a in pairs({ obj.Attachment0, obj.Attachment1 }) do
				if (a.WorldPosition - root.Position).Magnitude < 12 then mine = true end
			end
			if not mine then return end
			if shootId and os.clock() - lastShot > 0.2 then lastShot = os.clock(); playId(shootId) end
			local base0, base1, set0, set1 = obj.Width0, obj.Width1, nil, nil
			while obj.Parent and gui.Parent do
				local color, size = colorOf(settings.Gun), BEAMS[beam][2]
				if color then obj.Color = ColorSequence.new(color) end
				if size ~= 1 then
					if obj.Width0 ~= set0 then base0 = obj.Width0 end
					if obj.Width1 ~= set1 then base1 = obj.Width1 end
					obj.Width0, obj.Width1 = base0 * size, base1 * size
					set0, set1 = obj.Width0, obj.Width1
				end
				RunService.RenderStepped:Wait()
			end
			return
		end
		local mesh = meshOf(obj)
		local bomb = (mesh and heldMeshes[mesh])
			or ((obj:IsA("BasePart") or obj:IsA("Model")) and obj.Name:lower():find("bomb"))
		if not recent or not bomb or obj.Name == "ColorProxy" or obj.Parent.Name == "ColorProxy" then return end
		local target = obj:IsA("SpecialMesh") and obj.Parent or obj
		local owner = target:FindFirstAncestorOfClass("Model")
		if target:FindFirstAncestorOfClass("Tool") or (owner and Players:GetPlayerFromCharacter(owner)) then return end
		if (target:IsA("BasePart") or target:IsA("Model")) and (target:GetPivot().Position - root.Position).Magnitude < 30 then
			thrown[target] = kind
		end
	end)
end))

gui.Destroying:Connect(function()
	for _, c in ipairs(connections) do c:Disconnect() end
	setLock(false)
	RunService:UnbindFromRenderStep("GunStudioLock")
	for s, volume in pairs(muted) do s.Volume = volume end
	untint()
	cursorGui:Destroy()
	UIS.MouseIconEnabled = true
	RunService:UnbindFromRenderStep("GunStudioCursor")
end)

---------------- remember settings ----------------
local FILE = "gunstudio_settings.json"
local Http = game:GetService("HttpService")
local function pack()
	local data = { beam = beam, sound = shootId, speed = speed, cursor = style, snow = snowLayer.Visible, tabs = {} }
	for _, t in ipairs(tabs) do
		local v = settings[t]
		local color = v.color
		if typeof(color) == "Color3" then color = color:ToHex() end
		data.tabs[t] = { look = v.look, picture = v.picture, color = color }
	end
	return Http:JSONEncode(data)
end
pcall(function()
	local data = Http:JSONDecode(readfile(FILE))
	beam, shootId, speed, style = data.beam or 1, data.sound, data.speed or 2, data.cursor or 1
	snowLayer.Visible = data.snow ~= false
	for _, t in ipairs(tabs) do
		local v = data.tabs[t]
		if v then
			local color = v.color
			if color and color ~= "rainbow" then color = Color3.fromHex(color) end
			settings[t] = { look = v.look or 1, picture = v.picture, color = color }
		end
	end
end)
cursorRow.Text = "Cursor: " .. CURSORS[style][1]
snowRow.Text = snowLayer.Visible and "Snow: On" or "Snow: Off"
refresh()
task.spawn(function()
	local saved
	while gui.Parent do
		local now = pack()
		if now ~= saved and pcall(writefile, FILE, now) then saved = now end
		task.wait(1)
	end
end)

setOpen(true)
