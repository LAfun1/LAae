local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local old = playerGui:FindFirstChild("GunColoringMenu")
if old then old:Destroy() end

local rgb, V2 = Color3.fromRGB, Vector3.new
local WHITE, DARK, GRAY, BG = rgb(255,255,255), rgb(32,32,42), rgb(70,70,85), rgb(16,16,21)
local MATS = { Enum.Material.SmoothPlastic, Enum.Material.Glass, Enum.Material.Neon, Enum.Material.ForceField }
local MATNAMES = { "Smooth", "Invi", "Glowy", "Icy" }
local BEAMS = { "Smooth", "Thick", "Thin", "Glow" }

local function defaults()
	return { body = { mat = 1 }, core = { mat = 3 }, beam = 1 }
end
local function copy(s)
	return { body = table.clone(s.body), core = table.clone(s.core), beam = s.beam }
end
local draft, applied = defaults(), defaults()

local function colorOf(c)
	if c == "rainbow" then return Color3.fromHSV((os.clock() * 0.25) % 1, 0.85, 1) end
	return c
end

---------------- painting ----------------
local function newStore() return setmetatable({}, { __mode = "k" }) end
local gunStore, viewStore = newStore(), newStore()

local function save(store, obj)
	local o = store[obj]
	if o then return o end
	if obj:IsA("BasePart") then
		o = { Color = obj.Color, Material = obj.Material, Transparency = obj.Transparency }
		if obj:IsA("MeshPart") then o.TextureID = obj.TextureID end
		if obj:IsA("UnionOperation") then o.UsePartColor = obj.UsePartColor end
	elseif obj:IsA("SpecialMesh") then
		o = { TextureId = obj.TextureId, VertexColor = obj.VertexColor }
	elseif obj:IsA("SurfaceAppearance") then
		o = { Parent = obj.Parent }
	elseif obj:IsA("ParticleEmitter") or obj:IsA("Beam") or obj:IsA("Trail") or obj:IsA("Light") then
		o = { Color = obj.Color }
	end
	store[obj] = o
	return o
end

local function restore(store)
	for obj, o in pairs(store) do
		for k, v in pairs(o) do pcall(function() obj[k] = v end) end
	end
end

-- glowing parts and effects are the "core", everything else is the "body"
local function paint(item, set, store)
	local list = item:GetDescendants()
	table.insert(list, item)
	-- hidden SurfaceAppearances aren't descendants anymore
	for obj, o in pairs(store) do
		if obj:IsA("SurfaceAppearance") and not obj.Parent and o.Parent and (o.Parent == item or o.Parent:IsDescendantOf(item)) then
			table.insert(list, obj)
		end
	end
	for _, obj in ipairs(list) do
		local o = save(store, obj)
		if not o then continue end
		local part = obj:IsA("BasePart") and obj or o.Parent or obj.Parent
		local po = part and part:IsA("BasePart") and save(store, part)
		local isEffect = obj:IsA("ParticleEmitter") or obj:IsA("Beam") or obj:IsA("Trail") or obj:IsA("Light")
		local s = (isEffect or (po and po.Material == Enum.Material.Neon)) and set.core or set.body
		local color = colorOf(s.color)
		local on = color ~= nil or s.tex ~= nil
		local mat = MATS[s.mat]
		local c = (s.tex and mat ~= Enum.Material.Neon) and WHITE or color or WHITE

		if obj:IsA("SurfaceAppearance") then
			obj.Parent = (not on) and o.Parent or nil
		elseif isEffect then
			if obj:IsA("Light") then obj.Color = color or o.Color
			else obj.Color = color and ColorSequence.new(color) or o.Color end
		elseif not on then
			for k, v in pairs(o) do obj[k] = v end
		elseif obj:IsA("SpecialMesh") then
			obj.TextureId = s.tex or ""
			obj.VertexColor = V2(c.R, c.G, c.B)
		elseif o.Transparency < 1 then -- keep hidden parts hidden
			obj.Color, obj.Material = c, mat
			obj.Transparency = mat == Enum.Material.Glass and 0.7 or o.Transparency
			if obj:IsA("MeshPart") then obj.TextureID = s.tex or "" end
			if obj:IsA("UnionOperation") then obj.UsePartColor = true end
		end
	end
end

local function getGuns()
	local found, char = {}, player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root then
		for _, p in ipairs(root:GetConnectedParts(true)) do
			if p.Name == "GunDisplay" then table.insert(found, p) end
		end
	end
	for _, box in pairs({ char, player:FindFirstChild("Backpack") }) do
		for _, t in ipairs(box:GetChildren()) do
			local n = string.lower(t.Name)
			if t:IsA("Tool") and (n == "gun" or string.find(n, "matrixscope")) then table.insert(found, t) end
		end
	end
	return found
end

-- same solid overlay as the first version, used for plain Smooth colors
local tints = {}
local function tint(item)
	local t = tints[item]
	if not t or not t.Parent then
		t = Instance.new("Highlight")
		t.Adornee = item
		t.DepthMode = Enum.HighlightDepthMode.Occluded
		t.OutlineTransparency, t.FillTransparency = 1, 0
		t.Parent = item
		tints[item] = t
	end
	local b, c = applied.body, applied.core
	t.Enabled = b.color ~= nil and b.mat == 1 and not b.tex and not c.tex and (c.color == nil or c.color == b.color)
	if t.Enabled then t.FillColor = colorOf(b.color) end
end

---------------- UI helpers ----------------
local function make(class, props, parent)
	local obj = Instance.new(class)
	for k, v in pairs(props) do obj[k] = v end
	obj.Parent = parent
	return obj
end
local function round(obj) make("UICorner", { CornerRadius = UDim.new(0, 5) }, obj) end
local function at(x, y, w, h) return UDim2.fromOffset(x, y), UDim2.fromOffset(w, h) end

local function text(class, str, parent, x, y, w, h)
	local pos, size = at(x, y, w, h)
	local t = make(class, { Text = str, Position = pos, Size = size, BackgroundColor3 = DARK,
		BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = WHITE }, parent)
	if class == "TextLabel" then t.BackgroundTransparency = 1 end
	round(t)
	return t
end
local function button(str, parent, x, y, w, h, fn)
	local b = text("TextButton", str, parent, x, y, w, h)
	b.Activated:Connect(fn)
	return b
end

local gui = make("ScreenGui", { Name = "GunColoringMenu", ResetOnSpawn = false }, playerGui)
local main = make("Frame", { Size = UDim2.fromOffset(500, 326), Position = UDim2.new(0.5, 0, 0.5, 0),
	AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = BG, Active = true }, gui)
round(main)
local stroke = make("UIStroke", { Color = GRAY, Thickness = 2 }, main)
local screen = workspace.CurrentCamera.ViewportSize
make("UIScale", { Scale = math.min(1, screen.X / 520, screen.Y / 380) }, main)

local title = text("TextLabel", "GUN COLORING", main, 10, 4, 400, 24)
title.TextXAlignment, title.Active, title.TextSize = Enum.TextXAlignment.Left, true, 14
local content = make("Frame", { Size = UDim2.fromOffset(500, 294), Position = UDim2.fromOffset(0, 32),
	BackgroundTransparency = 1 }, main)
local minBtn
minBtn = button("-", main, 436, 4, 26, 24, function()
	content.Visible = not content.Visible
	main.Size = UDim2.fromOffset(500, content.Visible and 326 or 32)
	minBtn.Text = content.Visible and "-" or "+"
end)
button("X", main, 468, 4, 26, 24, function() gui:Destroy() end).BackgroundColor3 = rgb(200, 55, 55)

---------------- preview ----------------
local view = make("ViewportFrame", { Position = UDim2.fromOffset(8, 0), Size = UDim2.fromOffset(170, 112),
	BackgroundColor3 = DARK, BorderSizePixel = 0, Ambient = rgb(170,170,170), LightColor = WHITE }, content)
round(view)
local cam = make("Camera", { FieldOfView = 40 }, view)
view.CurrentCamera = cam

local model, shown, center, dist, angle, spinning = nil, nil, V2(), 6, 0, true
local function rebuild(gun)
	if model then model:Destroy() end
	viewStore, shown = newStore(), gun
	model = Instance.new("Model")
	if gun then
		restore(gunStore) -- clone the original look, the loop repaints right after
		local list = gun:GetDescendants()
		table.insert(list, gun)
		for _, p in ipairs(list) do
			if p:IsA("BasePart") then
				local was = p.Archivable
				p.Archivable = true
				local c = p:Clone()
				p.Archivable = was
				for _, d in ipairs(c:GetDescendants()) do
					if d:IsA("BasePart") or d:IsA("JointInstance") or d:IsA("LuaSourceContainer") then d:Destroy() end
				end
				c.Anchored = true
				c.Parent = model
			end
		end
		if #model:GetChildren() > 0 then
			local cf, size = model:GetBoundingBox()
			center, dist = cf.Position, size.Magnitude * 1.3
		end
	end
	model.Parent = view
end

local pauseBtn
pauseBtn = button("Pause spin", content, 8, 116, 83, 22, function()
	spinning = not spinning
	pauseBtn.Text = spinning and "Pause spin" or "Spin"
end)
button("Reset angle", content, 95, 116, 83, 22, function() angle = 0 end)

---------------- settings ----------------
local refreshers = {}
local function refresh() for _, f in ipairs(refreshers) do f() end end

local beamBtn = button("", content, 8, 142, 170, 22, function()
	draft.beam = draft.beam % #BEAMS + 1
	refresh()
end)
table.insert(refreshers, function() beamBtn.Text = "Beam: " .. BEAMS[draft.beam] end)

text("TextLabel", "Presets", content, 8, 166, 170, 16)
local presets = {
	{ "Flux", rgb(255,255,255), rgb(150,70,255) }, { "Frost", rgb(215,240,255), rgb(40,190,255) },
	{ "Toxic", rgb(30,35,30), rgb(100,255,40) }, { "Void", rgb(12,8,20), rgb(160,50,255) },
	{ "Ember", rgb(35,25,25), rgb(255,110,20) }, { "Gold", rgb(255,200,60), rgb(255,245,180) },
}
for i, p in ipairs(presets) do
	local b = button(p[1], content, 8 + ((i-1) % 3) * 58, 184 + math.floor((i-1) / 3) * 30, 54, 26, function()
		draft.body.color, draft.core.color = p[2], p[3]
		draft.body.tex, draft.core.tex = nil, nil
		refresh()
	end)
	make("UIStroke", { Color = p[3], ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
end

local swatches = { WHITE, rgb(20,20,20), rgb(255,50,50), rgb(255,150,0), rgb(255,230,40),
	rgb(60,230,80), rgb(40,220,240), rgb(60,110,255), rgb(160,70,255), rgb(255,100,190) }

local function section(key, name, y)
	text("TextLabel", name, content, 188, y, 100, 16).TextXAlignment = Enum.TextXAlignment.Left
	local hex = text("TextBox", "", content, 188, y + 20, 76, 22)
	hex.PlaceholderText, hex.ClearTextOnFocus = "#hex", false
	for i, color in ipairs(swatches) do
		button("", content, 268 + (i-1) * 20, y + 22, 18, 18, function()
			draft[key].color = color
			refresh()
		end).BackgroundColor3 = color
	end
	button("Rainbow", content, 402, y, 90, 18, function()
		draft[key].color = "rainbow"
		refresh()
	end)
	local tex = text("TextBox", "", content, 188, y + 46, 304, 22)
	tex.PlaceholderText, tex.ClearTextOnFocus = "Texture ID (empty = none)", false
	local mat = button("", content, 188, y + 72, 304, 22, function()
		draft[key].mat = draft[key].mat % #MATS + 1
		refresh()
	end)
	hex.FocusLost:Connect(function()
		local h = hex.Text:match("^#?(%x%x%x%x%x%x)$")
		if h then draft[key].color = Color3.fromHex(h) end
		refresh()
	end)
	tex.FocusLost:Connect(function()
		local id = tex.Text:match("%d+")
		draft[key].tex = id and ("rbxthumb://type=Asset&id=" .. id .. "&w=420&h=420") or nil
		refresh()
	end)
	table.insert(refreshers, function()
		local s = draft[key]
		hex.Text = typeof(s.color) == "Color3" and ("#" .. s.color:ToHex()) or ""
		tex.Text = s.tex and s.tex:match("id=(%d+)") or ""
		mat.Text = "Material: " .. MATNAMES[s.mat]
	end)
end
section("body", "Body (skin)", 0)
section("core", "Core (glow)", 108)

local status = text("TextLabel", "", content, 188, 222, 304, 18)
text("TextLabel", "by 9_a38k on Discord", content, 8, 270, 170, 18).TextColor3 = rgb(140,140,155)
button("Reset defaults", content, 188, 250, 110, 30, function() draft = defaults(); refresh() end)
button("Discard", content, 302, 250, 80, 30, function() draft = copy(applied); refresh() end)
button("Apply", content, 386, 250, 106, 30, function()
	applied = copy(draft)
	status.Text = "Applied!"
end).BackgroundColor3 = rgb(110, 70, 220)
refresh()

---------------- loops ----------------
local last = 0
local loop = RunService.Heartbeat:Connect(function(dt)
	if spinning then angle += dt end
	cam.CFrame = CFrame.new(center + CFrame.Angles(0, angle, 0):VectorToWorldSpace(V2(0, dist * 0.25, dist)), center)
	if os.clock() - last < 0.05 then return end
	last = os.clock()
	local guns = getGuns()
	if guns[1] ~= shown then rebuild(guns[1]) end
	for _, gun in ipairs(guns) do paint(gun, applied, gunStore); tint(gun) end
	paint(model or view, draft, viewStore)
	stroke.Color = colorOf(draft.core.color) or GRAY
	if #guns == 0 then status.Text = "Gun not found"
	elseif status.Text == "Gun not found" then status.Text = "" end
end)

-- color your own shot trail
local shotConn = workspace.DescendantAdded:Connect(function(obj)
	if not obj:IsA("Beam") or obj.Name ~= "CustomBeam" then return end
	if not applied.core.color and applied.beam == 1 then return end
	task.defer(function()
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root then return end
		local mine = false
		for _, a in pairs({ obj.Attachment0, obj.Attachment1 }) do
			if (a.WorldPosition - root.Position).Magnitude < 12 then mine = true end
		end
		if not mine then return end
		local base0, base1, set0, set1 = obj.Width0, obj.Width1, nil, nil
		while obj.Parent and gui.Parent do
			local color = colorOf(applied.core.color)
			if color then obj.Color = ColorSequence.new(color) end
			local kind = BEAMS[applied.beam]
			local size = (kind == "Thick" and 2.5) or (kind == "Thin" and 0.4) or (kind == "Glow" and 1.5) or 1
			if size ~= 1 then
				if obj.Width0 ~= set0 then base0 = obj.Width0 end
				if obj.Width1 ~= set1 then base1 = obj.Width1 end
				obj.Width0, obj.Width1 = base0 * size, base1 * size
				set0, set1 = obj.Width0, obj.Width1
			end
			if kind == "Glow" then obj.LightEmission, obj.LightInfluence = 1, 0 end
			RunService.RenderStepped:Wait()
		end
	end)
end)

---------------- dragging ----------------
local dragInput, dragStart, startPos
title.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		dragInput, dragStart, startPos = input, input.Position, main.Position
	end
end)
local moveConn = UIS.InputChanged:Connect(function(input)
	if dragInput and (input == dragInput or input.UserInputType == Enum.UserInputType.MouseMovement) then
		local d = input.Position - dragStart
		main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
	end
end)
local endConn = UIS.InputEnded:Connect(function(input)
	if input == dragInput then dragInput = nil end
end)

gui.Destroying:Connect(function()
	loop:Disconnect()
	shotConn:Disconnect()
	moveConn:Disconnect()
	endConn:Disconnect()
	restore(gunStore)
	for _, t in pairs(tints) do t:Destroy() end
end)

