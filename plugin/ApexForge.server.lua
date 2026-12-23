--!nocheck
-- Apex for Roblox Studio
-- This file is packaged as a plugin Script. It does nothing outside plugin context.
if not plugin then
	return
end

-- A small, dependency-free art-direction toolkit: audit, greybox, FX lab, style presets, alignment, measurement.
-- Install: build this file into an .rbxmx and place it in your Roblox Plugins folder.
-- Every change uses ChangeHistoryService waypoints and can be undone with Ctrl+Z.

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Selection = game:GetService("Selection")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local VERSION = "1.0.0"
local GRID = 4

-- ---------------------------------------------------------------------------
-- Theme
-- ---------------------------------------------------------------------------

local C = {
	bg = Color3.fromHex("#0B0F14"),
	panel = Color3.fromHex("#121923"),
	panelHi = Color3.fromHex("#1A2432"),
	stroke = Color3.fromHex("#263445"),
	text = Color3.fromHex("#E8EEF5"),
	muted = Color3.fromHex("#8A96A8"),
	accent = Color3.fromHex("#66F2D5"),
	warn = Color3.fromHex("#F2C14E"),
	fail = Color3.fromHex("#E23E57"),
	pass = Color3.fromHex("#7FD1C1"),
}

local function hex(value)
	return Color3.fromHex(value)
end

local function ns(a, b)
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, a),
		NumberSequenceKeypoint.new(1, b),
	})
end

local function ns3(a, b, c)
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, a),
		NumberSequenceKeypoint.new(0.5, b),
		NumberSequenceKeypoint.new(1, c),
	})
end

local function cs(a, b)
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, a),
		ColorSequenceKeypoint.new(1, b),
	})
end

local function comma(n)
	local s = tostring(math.floor(n))
	local k
	repeat
		s, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return s
end

local function esc(text)
	return (tostring(text):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

-- ---------------------------------------------------------------------------
-- Dock UI
-- ---------------------------------------------------------------------------

local toolbar = plugin:CreateToolbar("Apex")
local toggle = toolbar:CreateButton("Apex", "Open the Apex art-direction tools", "", "Apex")

local widgetInfo = DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Right, false, false, 340, 560, 340, 560)
local widget
local okWidget, widgetResult = pcall(function()
	return plugin:CreateDockWidgetPluginGuiAsync("ApexForgePanel", widgetInfo)
end)
if okWidget and widgetResult then
	widget = widgetResult
else
	widget = plugin:CreateDockWidgetPluginGui("ApexForgePanel", widgetInfo)
end
widget.Title = "Apex — Roblox Art Direction"
widget.Name = "ApexForgePanel"

local root = Instance.new("Frame")
root.Name = "Root"
root.Size = UDim2.fromScale(1, 1)
root.BackgroundColor3 = C.bg
root.BorderSizePixel = 0
root.Parent = widget

local scroll = Instance.new("ScrollingFrame")
scroll.Name = "Scroll"
scroll.Size = UDim2.fromScale(1, 1)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.ScrollBarThickness = 4
scroll.ScrollBarImageColor3 = C.stroke
scroll.ScrollingDirection = Enum.ScrollingDirection.Y
scroll.Parent = root

local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 12)
padding.PaddingBottom = UDim.new(0, 16)
padding.PaddingLeft = UDim.new(0, 14)
padding.PaddingRight = UDim.new(0, 14)
padding.Parent = scroll

local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 7)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = scroll

local order = 0
local function nextOrder()
	order += 1
	return order
end

local function label(text, size, color, bold)
	local textLabel = Instance.new("TextLabel")
	textLabel.Size = UDim2.new(1, 0, 0, 0)
	textLabel.AutomaticSize = Enum.AutomaticSize.Y
	textLabel.BackgroundTransparency = 1
	textLabel.Text = text
	textLabel.TextColor3 = color or C.text
	textLabel.TextSize = size or 13
	textLabel.TextXAlignment = Enum.TextXAlignment.Left
	textLabel.TextYAlignment = Enum.TextYAlignment.Top
	textLabel.TextWrapped = true
	textLabel.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
	textLabel.LayoutOrder = nextOrder()
	textLabel.Parent = scroll
	return textLabel
end

local function divider()
	local line = Instance.new("Frame")
	line.Size = UDim2.new(1, 0, 0, 1)
	line.BackgroundColor3 = C.stroke
	line.BorderSizePixel = 0
	line.LayoutOrder = nextOrder()
	line.Parent = scroll
	return line
end

local function section(title)
	local textLabel = label(title:upper(), 11, C.accent, true)
	textLabel.LayoutOrder = nextOrder()
	return textLabel
end

local reportText = label("Ready. Run an audit, drop a greybox, or try an effect.", 12, C.muted, false)
reportText.Font = Enum.Font.Code
reportText.RichText = true
reportText.TextYAlignment = Enum.TextYAlignment.Top

local function setReport(rich)
	reportText.Text = rich
end

local function addButton(text, callback)
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1, 0, 0, 34)
	button.BackgroundColor3 = C.panel
	button.BorderSizePixel = 0
	button.AutoButtonColor = false
	button.Text = "  " .. text
	button.TextColor3 = C.text
	button.TextSize = 13
	button.TextXAlignment = Enum.TextXAlignment.Left
	button.Font = Enum.Font.GothamMedium
	button.LayoutOrder = nextOrder()
	button.Parent = scroll

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = button

	local stroke = Instance.new("UIStroke")
	stroke.Color = C.stroke
	stroke.Thickness = 1
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = button

	local accent = Instance.new("Frame")
	accent.Size = UDim2.new(0, 3, 0, 18)
	accent.Position = UDim2.new(0, 8, 0.5, -9)
	accent.BackgroundColor3 = C.accent
	accent.BorderSizePixel = 0
	accent.Parent = button

	local accentCorner = Instance.new("UICorner")
	accentCorner.CornerRadius = UDim.new(0, 2)
	accentCorner.Parent = accent

	button.MouseEnter:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.12), { BackgroundColor3 = C.panelHi }):Play()
		stroke.Color = C.accent
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.12), { BackgroundColor3 = C.panel }):Play()
		stroke.Color = C.stroke
	end)
	button.MouseButton1Click:Connect(function()
		local ok, err = pcall(callback)
		if not ok then
			setReport('<font color="#E23E57">ERROR</font>  ' .. esc(err))
		end
	end)
	return button
end

local function togglePanel()
	widget.Enabled = not widget.Enabled
	toggle:SetActive(widget.Enabled)
end

toggle.Click:Connect(togglePanel)
widget:GetPropertyChangedSignal("Enabled"):Connect(function()
	toggle:SetActive(widget.Enabled)
end)

-- ---------------------------------------------------------------------------
-- Audit
-- ---------------------------------------------------------------------------

local lastOffenders = {}

local function isCharacterPart(part)
	local model = part:FindFirstAncestorOfClass("Model")
	return model ~= nil and model:FindFirstChildOfClass("Humanoid") ~= nil
end

local function hasInteractive(part)
	for _, descendant in part:GetDescendants() do
		if descendant:IsA("ProximityPrompt") or descendant:IsA("ClickDetector") then
			return true
		end
	end
	return false
end

local function addOffender(part)
	if #lastOffenders < 120 then
		table.insert(lastOffenders, part)
	end
end

local function audit()
	table.clear(lastOffenders)

	local parts = 0
	local meshes = 0
	local unions = 0
	local emitters = 0
	local liveParticles = 0
	local lights = 0
	local sounds = 0
	local highlights = 0
	local transparent = 0
	local neon = 0
	local unanchored = 0
	local decor = 0
	local defaultCollision = 0
	local materials = {}
	local colors = {}
	local sceneSound = 0
	local fxRoot = Workspace:FindFirstChild("Apex_FX")

	for _, inst in Workspace:GetDescendants() do
		if fxRoot and inst:IsDescendantOf(fxRoot) then
			continue
		end
		if inst:IsA("BasePart") and not inst:IsA("Terrain") then
			parts += 1
			if inst:IsA("MeshPart") then
				meshes += 1
				if inst.CollisionFidelity == Enum.CollisionFidelity.Default then
					defaultCollision += 1
				end
			end
			if inst:IsA("PartOperation") then
				unions += 1
			end
			materials[inst.Material.Name] = true
			colors[inst.Color:ToHex()] = true
			if inst.Transparency > 0.05 and inst.Transparency < 0.95 then
				transparent += 1
			end
			if inst.Material == Enum.Material.Neon then
				neon += 1
			end
			if not isCharacterPart(inst) then
				if not inst.Anchored then
					unanchored += 1
					addOffender(inst)
				end
				if not inst.CanCollide and (inst.CanQuery or inst.CanTouch) and not hasInteractive(inst) then
					decor += 1
					addOffender(inst)
				end
			end
		elseif inst:IsA("ParticleEmitter") then
			emitters += 1
			local lifetime = inst.Lifetime
			liveParticles += inst.Rate * lifetime.Max
		elseif inst:IsA("PointLight") or inst:IsA("SpotLight") or inst:IsA("SurfaceLight") then
			if inst.Enabled then
				lights += 1
			end
		elseif inst:IsA("Sound") then
			if inst.Playing then
				sounds += 1
			end
			sceneSound += 1
		elseif inst:IsA("Highlight") then
			if inst.Enabled then
				highlights += 1
			end
		end
	end

	local materialCount = 0
	for _ in materials do
		materialCount += 1
	end
	local colorCount = 0
	for _ in colors do
		colorCount += 1
	end

	local score = 100
	local lines = {}
	local plain = {}

	local function row(level, message, deduction)
		if deduction then
			score -= deduction
		end
		local color = C.pass
		if level == "WARN" then
			color = C.warn
		elseif level == "FAIL" then
			color = C.fail
		end
		table.insert(lines, string.format('<font color="#%s">%s</font>  %s', color:ToHex(), level, esc(message)))
		table.insert(plain, level .. "  " .. message)
	end

	row("PASS", string.format("Scan complete: %s parts, %s meshes, %s unions", comma(parts), comma(meshes), comma(unions)))
	row("PASS", string.format("Effects: %s emitters, ~%s live particles, %s lights, %s sounds, %s highlights", comma(emitters), comma(liveParticles), comma(lights), comma(sounds), comma(highlights)))
	row("PASS", string.format("Palette: %s materials, %s unique colors, %s transparent parts, %s neon parts", comma(materialCount), comma(colorCount), comma(transparent), comma(neon)))

	if parts > 15000 then
		row("FAIL", string.format("Part count %s (mobile ceiling ~15,000). Use streaming, merge, or LOD.", comma(parts)), 15)
	elseif parts > 5000 then
		row("WARN", string.format("Part count %s is high for mobile. Consider streaming and merging.", comma(parts)), 5)
	else
		row("PASS", "Part count is inside the mobile budget.")
	end

	if liveParticles > 2000 then
		row("FAIL", string.format("Estimated live particles ~%s (target < 800 on mobile). Reduce rate/lifetime.", comma(liveParticles)), 12)
	elseif liveParticles > 800 then
		row("WARN", string.format("Estimated live particles ~%s (target < 800 on mobile).", comma(liveParticles)), 6)
	else
		row("PASS", "Particle estimate is inside the mobile budget.")
	end

	if lights > 30 then
		row("FAIL", string.format("%s dynamic lights (target < 12). Disable shadow-casting and distant lights.", comma(lights)), 8)
	elseif lights > 12 then
		row("WARN", string.format("%s dynamic lights (target < 12).", comma(lights)), 4)
	else
		row("PASS", "Dynamic light count is sane.")
	end

	if materialCount > 20 then
		row("FAIL", string.format("%s unique materials (target < 12 per zone). Each material is a draw call.", comma(materialCount)), 6)
	elseif materialCount > 12 then
		row("WARN", string.format("%s unique materials (target < 12 per zone).", comma(materialCount)), 3)
	else
		row("PASS", "Material count is coherent.")
	end

	if colorCount > 80 then
		row("WARN", string.format("%s unique colors. Is there a 60/30/10 palette, or noise?", comma(colorCount)), 3)
	else
		row("PASS", "Color count suggests a palette rather than random variation.")
	end

	if transparent > 300 then
		row("FAIL", string.format("%s transparent parts (overdraw risk).", comma(transparent)), 7)
	elseif transparent > 100 then
		row("WARN", string.format("%s transparent parts (overdraw risk).", comma(transparent)), 3)
	else
		row("PASS", "Transparency/overdraw is under control.")
	end

	if unanchored > 50 then
		row("FAIL", string.format("%s unanchored non-character parts. Physics cost and clutter.", comma(unanchored)), 8)
	elseif unanchored > 0 then
		row("WARN", string.format("%s unanchored non-character parts. Anchor static geometry.", comma(unanchored)), 4)
	else
		row("PASS", "No unanchored static clutter.")
	end

	if decor > 100 then
		row("FAIL", string.format("%s decorative parts still query/touch. Turn off CanQuery/CanTouch.", comma(decor)), 5)
	elseif decor > 0 then
		row("WARN", string.format("%s decorative parts still query/touch. Turn off CanQuery/CanTouch.", comma(decor)), 2)
	else
		row("PASS", "Decorative geometry is not wasting spatial queries.")
	end

	if parts > 5000 and not Workspace.StreamingEnabled then
		row("FAIL", "StreamingEnabled is off for a large place. Enable it before shipping.", 8)
	elseif Workspace.StreamingEnabled then
		row("PASS", "Streaming is enabled.")
	end

	local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
	if bloom then
		if bloom.Intensity > 2.5 then
			row("FAIL", string.format("Bloom intensity %.1f is blowing out the scene (target 0.3–0.8).", bloom.Intensity), 5)
		elseif bloom.Intensity > 1.2 then
			row("WARN", string.format("Bloom intensity %.1f is high (target 0.3–0.8).", bloom.Intensity), 2)
		else
			row("PASS", string.format("Bloom intensity %.1f is restrained.", bloom.Intensity))
		end
	else
		row("WARN", "No BloomEffect. A subtle bloom (0.3–0.8, threshold 1.6–2.4) helps hot cores.", 1)
	end

	if defaultCollision > 50 then
		row("WARN", string.format("%s mesh parts use Default collision. Set Box/Hull for props.", comma(defaultCollision)), 2)
	else
		row("PASS", "Mesh collision fidelity looks intentional.")
	end

	if highlights > 20 then
		row("WARN", string.format("%s active Highlights. They are expensive and flatten the hierarchy.", comma(highlights)), 2)
	else
		row("PASS", "Highlight usage is restrained.")
	end

	if sounds > 24 then
		row("WARN", string.format("%s sounds playing at once (target < 16 on mobile).", comma(sounds)), 3)
	else
		row("PASS", "Concurrent sound count is under control.")
	end

	score = math.clamp(score, 0, 100)
	local grade = "F"
	if score >= 90 then
		grade = "A"
	elseif score >= 80 then
		grade = "B"
	elseif score >= 70 then
		grade = "C"
	elseif score >= 55 then
		grade = "D"
	end

	local header = string.format(
		'<font color="#66F2D5"><b>APEX AUDIT</b></font>  %s\n<font color="#8A96A8">v%s · %s</font>\n\n<font color="#E8EEF5"><b>Score %d/100 (%s)</b></font>\n\n',
		esc(game.Name),
		VERSION,
		esc(Workspace.Name),
		score,
		grade
	)

	setReport(header .. table.concat(lines, "\n") .. "\n\n<font color=\"#8A96A8\">Select offenders to inspect the first 60 issues.</font>")
	print(string.format("[Apex] Audit score %d/100 (%s). %s", score, grade, plain[1] or ""))
end

local function selectOffenders()
	if #lastOffenders == 0 then
		setReport("No offenders stored. Run Audit first.")
		return
	end
	local selection = {}
	for index = 1, math.min(#lastOffenders, 60) do
		table.insert(selection, lastOffenders[index])
	end
	Selection:Set(selection)
	setReport(string.format("Selected %d offender(s). Use Harden on decorative selection, or anchor static geometry.", #selection))
end

-- ---------------------------------------------------------------------------
-- Greybox
-- ---------------------------------------------------------------------------

local function uniqueName(base)
	local name = base
	local index = 2
	while Workspace:FindFirstChild(name) do
		name = base .. "_" .. index
		index += 1
	end
	return name
end

local function makePart(parent, name, size, cframe, color, material)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.Concrete
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function makeWedge(parent, name, size, cframe, color, material)
	local part = Instance.new("WedgePart")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.Concrete
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function makeSpawn(parent, position)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Size = Vector3.new(6, 1, 6)
	spawn.CFrame = CFrame.new(position)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.CanQuery = false
	spawn.CanTouch = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = parent
	return spawn
end

local function buildGreybox()
	local folder = Instance.new("Folder")
	folder.Name = uniqueName("Apex_Greybox")
	folder.Parent = Workspace

	local floorColor = hex("#6E7681")
	local wallColor = hex("#3B4452")
	local coverColor = hex("#8A6A4A")
	local accentColor = hex("#66F2D5")

	makePart(folder, "Floor", Vector3.new(128, 1, 128), CFrame.new(0, -0.5, 0), floorColor, Enum.Material.Concrete)
	makePart(folder, "Wall_N", Vector3.new(128, 24, 4), CFrame.new(0, 12, -64), wallColor, Enum.Material.Metal)
	makePart(folder, "Wall_S", Vector3.new(128, 24, 4), CFrame.new(0, 12, 64), wallColor, Enum.Material.Metal)
	makePart(folder, "Wall_E", Vector3.new(4, 24, 128), CFrame.new(64, 12, 0), wallColor, Enum.Material.Metal)
	makePart(folder, "Wall_W", Vector3.new(4, 24, 128), CFrame.new(-64, 12, 0), wallColor, Enum.Material.Metal)

	makePart(folder, "CenterPlatform", Vector3.new(32, 1, 32), CFrame.new(0, 8, 0), hex("#B8BEC6"), Enum.Material.Concrete)
	makeWedge(folder, "Ramp_N", Vector3.new(12, 8, 24), CFrame.new(0, 4, -22), floorColor, Enum.Material.Concrete)
	makeWedge(folder, "Ramp_S", Vector3.new(12, 8, 24), CFrame.new(0, 4, 22) * CFrame.Angles(0, math.rad(180), 0), floorColor, Enum.Material.Concrete)
	makeWedge(folder, "Ramp_E", Vector3.new(12, 8, 24), CFrame.new(22, 4, 0) * CFrame.Angles(0, math.rad(90), 0), floorColor, Enum.Material.Concrete)
	makeWedge(folder, "Ramp_W", Vector3.new(12, 8, 24), CFrame.new(-22, 4, 0) * CFrame.Angles(0, math.rad(-90), 0), floorColor, Enum.Material.Concrete)

	local coverPositions = {
		Vector3.new(28, 2, 0),
		Vector3.new(-28, 2, 0),
		Vector3.new(0, 2, 28),
		Vector3.new(0, 2, -28),
		Vector3.new(20, 2, 20),
		Vector3.new(-20, 2, 20),
		Vector3.new(20, 2, -20),
		Vector3.new(-20, 2, -20),
	}
	for index, position in coverPositions do
		makePart(folder, "Cover_" .. index, Vector3.new(6, 4, 6), CFrame.new(position), coverColor, Enum.Material.Metal)
	end

	makePart(folder, "HighGround_E", Vector3.new(24, 1, 24), CFrame.new(40, 10, 0), hex("#9AA3AF"), Enum.Material.Concrete)
	makePart(folder, "HighGround_W", Vector3.new(24, 1, 24), CFrame.new(-40, 10, 0), hex("#9AA3AF"), Enum.Material.Concrete)
	makeWedge(folder, "HighRamp_E", Vector3.new(12, 10, 24), CFrame.new(40, 5, 22) * CFrame.Angles(0, math.rad(180), 0), floorColor, Enum.Material.Concrete)
	makeWedge(folder, "HighRamp_W", Vector3.new(12, 10, 24), CFrame.new(-40, 5, 22) * CFrame.Angles(0, math.rad(180), 0), floorColor, Enum.Material.Concrete)

	local laneA = makePart(folder, "LaneMarker_E", Vector3.new(12, 0.2, 40), CFrame.new(28, 0.1, 0), accentColor, Enum.Material.Neon)
	laneA.CanCollide = false
	laneA.CanQuery = false
	laneA.CanTouch = false
	local laneB = makePart(folder, "LaneMarker_W", Vector3.new(12, 0.2, 40), CFrame.new(-28, 0.1, 0), accentColor, Enum.Material.Neon)
	laneB.CanCollide = false
	laneB.CanQuery = false
	laneB.CanTouch = false

	makeSpawn(folder, Vector3.new(48, 0.5, 48))
	makeSpawn(folder, Vector3.new(-48, 0.5, 48))
	makeSpawn(folder, Vector3.new(48, 0.5, -48))
	makeSpawn(folder, Vector3.new(-48, 0.5, -48))

	Selection:Set({ folder })
	ChangeHistoryService:SetWaypoint("Apex Greybox")
	setReport(string.format(
		"<b>Greybox built.</b>\n%s\n\n128×128 arena · 4 spawns · center platform · 4 ramps · 8 cover blocks · 2 high-ground platforms · 2 lane markers.\n\nNext: walk every lane, test the gaps at default movement, then apply a style preset.",
		esc(folder.Name)
	))
end

-- ---------------------------------------------------------------------------
-- FX Lab
-- ---------------------------------------------------------------------------

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FLAME = "rbxasset://textures/particles/fire_main.dds"
local CORE = "rbxasset://textures/particles/explosion01_core_main.dds"
local SHOCK = "rbxasset://textures/particles/explosion01_shockwave_main.dds"

local fxFolder = Workspace:FindFirstChild("Apex_FX")
if not fxFolder then
	fxFolder = Instance.new("Folder")
	fxFolder.Name = "Apex_FX"
	fxFolder.Parent = Workspace
end

local function fxOrigin()
	local selected = Selection:Get()
	if #selected > 0 and selected[1]:IsA("BasePart") then
		return selected[1].Position + Vector3.new(0, 1, 0)
	end
	local camera = Workspace.CurrentCamera
	if camera then
		return camera.CFrame.Position + camera.CFrame.LookVector * 14
	end
	return Vector3.new(0, 6, 0)
end

local function makeAnchor(position, lifetime)
	local part = Instance.new("Part")
	part.Name = "Apex_FX_Anchor"
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.CFrame = CFrame.new(position)
	part.Parent = fxFolder
	Debris:AddItem(part, lifetime or 2)
	return part
end

local function addEmitter(parent, texture, props)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = texture
	for key, value in pairs(props) do
		emitter[key] = value
	end
	emitter.Parent = parent
	return emitter
end

local function addLight(parent, color, brightness, range, duration)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = brightness
	light.Range = range
	light.Shadows = false
	light.Parent = parent
	TweenService:Create(light, TweenInfo.new(duration or 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0 }):Play()
	Debris:AddItem(light, (duration or 0.2) + 0.2)
	return light
end

local function flashSphere(position, color, maxSize, duration)
	local part = Instance.new("Part")
	part.Name = "Apex_Flash"
	part.Shape = Enum.PartType.Ball
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Size = Vector3.new(1, 1, 1)
	part.Transparency = 0.1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.CFrame = CFrame.new(position)
	part.Parent = fxFolder
	TweenService:Create(part, TweenInfo.new(duration or 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(maxSize, maxSize, maxSize),
		Transparency = 1,
	}):Play()
	Debris:AddItem(part, (duration or 0.18) + 0.1)
	return part
end

local function fxImpact()
	local position = fxOrigin()
	local anchor = makeAnchor(position, 1.4)
	local attachment = Instance.new("Attachment")
	attachment.Parent = anchor

	local spark = addEmitter(attachment, SPARK, {
		Rate = 0,
		Lifetime = NumberRange.new(0.2, 0.42),
		Speed = NumberRange.new(18, 34),
		SpreadAngle = Vector2.new(35, 35),
		Size = ns(0.35, 0),
		Transparency = ns(0, 1),
		Color = cs(hex("#FFFFFF"), hex("#F2C14E")),
		LightEmission = 0.85,
		Acceleration = Vector3.new(0, -60, 0),
		Drag = 2,
	})
	spark:Emit(22)

	local dust = addEmitter(attachment, SMOKE, {
		Rate = 0,
		Lifetime = NumberRange.new(0.4, 0.7),
		Speed = NumberRange.new(3, 7),
		Size = ns(0.6, 1.6),
		Transparency = ns(0.6, 1),
		Color = cs(hex("#8A7A6A"), hex("#4A4038")),
		LightInfluence = 1,
	})
	dust:Emit(8)

	addLight(anchor, hex("#F2C14E"), 5, 16, 0.2)
	flashSphere(position, hex("#FFF2D0"), 4, 0.12)
	setReport("Impact dropped. Select a part before pressing FX to place it there. Tune: spark count 18–24, light 4–6, lifetime 0.2–0.4.")
end

local function fxSlash()
	local position = fxOrigin()
	local anchor = makeAnchor(position, 1)
	local a0 = Instance.new("Attachment")
	a0.Name = "SlashA"
	a0.Position = Vector3.new(-2.2, 0, 0)
	a0.Parent = anchor
	local a1 = Instance.new("Attachment")
	a1.Name = "SlashB"
	a1.Position = Vector3.new(2.2, 0, 0)
	a1.Parent = anchor

	local beam = Instance.new("Beam")
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.Width0 = 1.4
	beam.Width1 = 0.05
	beam.Color = cs(hex("#FFFFFF"), hex("#66F2D5"))
	beam.Transparency = ns(0, 1)
	beam.Segments = 24
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.Parent = anchor
	TweenService:Create(beam, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Width0 = 0.05,
		Width1 = 0,
	}):Play()

	local spark = addEmitter(anchor, SPARK, {
		Rate = 0,
		Lifetime = NumberRange.new(0.15, 0.3),
		Speed = NumberRange.new(20, 30),
		SpreadAngle = Vector2.new(20, 20),
		Size = ns(0.2, 0),
		Transparency = ns(0, 1),
		Color = cs(hex("#FFFFFF"), hex("#66F2D5")),
		LightEmission = 1,
	})
	spark:Emit(12)

	addLight(anchor, hex("#66F2D5"), 3, 10, 0.12)
	setReport("Slash dropped. The beam is 2.2 studs per side; scale it to the weapon's actual arc. FaceCamera keeps it readable from the side.")
end

local function fxExplosion()
	local position = fxOrigin()
	local anchor = makeAnchor(position, 2.6)
	local attachment = Instance.new("Attachment")
	attachment.Parent = anchor

	local fire = addEmitter(attachment, CORE, {
		Rate = 0,
		Lifetime = NumberRange.new(0.35, 0.65),
		Speed = NumberRange.new(22, 44),
		SpreadAngle = Vector2.new(180, 180),
		Size = ns3(1.4, 3.2, 4.6),
		Transparency = ns(0, 1),
		Color = cs(hex("#FFF2B0"), hex("#D96C3B")),
		LightEmission = 1,
		Acceleration = Vector3.new(0, 8, 0),
	})
	fire:Emit(40)

	local smoke = addEmitter(attachment, SMOKE, {
		Rate = 0,
		Lifetime = NumberRange.new(1.2, 2.2),
		Speed = NumberRange.new(5, 12),
		Size = ns(2, 6),
		Transparency = ns(0.5, 1),
		Color = cs(hex("#5A4A42"), hex("#2A2522")),
		LightInfluence = 1,
		Acceleration = Vector3.new(0, 4, 0),
	})
	smoke:Emit(18)

	local debris = addEmitter(attachment, SPARK, {
		Rate = 0,
		Lifetime = NumberRange.new(0.5, 1),
		Speed = NumberRange.new(25, 50),
		SpreadAngle = Vector2.new(70, 70),
		Size = ns(0.35, 0),
		Transparency = ns(0, 1),
		Color = cs(hex("#F2C14E"), hex("#8C3B2A")),
		LightEmission = 0.7,
		Acceleration = Vector3.new(0, -100, 0),
		Drag = 1,
	})
	debris:Emit(24)

	local disc = Instance.new("Part")
	disc.Name = "Apex_ShockDisc"
	disc.Shape = Enum.PartType.Ball
	disc.Material = Enum.Material.Neon
	disc.Color = hex("#F2C14E")
	disc.Size = Vector3.new(2, 0.2, 2)
	disc.Transparency = 0.35
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanQuery = false
	disc.CanTouch = false
	disc.CastShadow = false
	disc.CFrame = CFrame.new(position)
	disc.Parent = fxFolder
	TweenService:Create(disc, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(18, 0.2, 18),
		Transparency = 1,
	}):Play()
	Debris:AddItem(disc, 0.5)

	addLight(anchor, hex("#F2C14E"), 9, 32, 0.22)
	setReport("Explosion dropped. Peak ~82 particles + 1 light. On mobile, halve fire/smoke counts. The disc is a flat shockwave, not a ring mesh.")
end

local function fxPickup()
	local position = fxOrigin()
	local anchor = makeAnchor(position, 1.6)
	local attachment = Instance.new("Attachment")
	attachment.Parent = anchor

	local motes = addEmitter(attachment, SPARK, {
		Rate = 0,
		Lifetime = NumberRange.new(0.6, 1.0),
		Speed = NumberRange.new(3, 7),
		SpreadAngle = Vector2.new(180, 180),
		Size = ns(0.12, 0.25),
		Transparency = ns(0, 1),
		Color = cs(hex("#66F2D5"), hex("#FFFFFF")),
		LightEmission = 1,
		Acceleration = Vector3.new(0, 5, 0),
	})
	motes:Emit(14)

	local ring = Instance.new("Part")
	ring.Name = "Apex_PickupRing"
	ring.Shape = Enum.PartType.Ball
	ring.Material = Enum.Material.Neon
	ring.Color = hex("#66F2D5")
	ring.Size = Vector3.new(0.4, 0.4, 0.4)
	ring.Transparency = 0.1
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.CFrame = CFrame.new(position)
	ring.Parent = fxFolder
	TweenService:Create(ring, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = Vector3.new(2.2, 2.2, 2.2),
		Transparency = 1,
	}):Play()
	Debris:AddItem(ring, 0.5)

	addLight(anchor, hex("#66F2D5"), 2.5, 9, 0.2)
	setReport("Pickup dropped. For rarity, keep the shape but change the color + light: common white, rare blue, epic purple, legendary gold.")
end

local function fxAura()
	local position = fxOrigin()
	local anchor = makeAnchor(position, 6)
	local attachment = Instance.new("Attachment")
	attachment.Parent = anchor

	addEmitter(attachment, SPARK, {
		Rate = 30,
		Lifetime = NumberRange.new(0.7, 1.2),
		Speed = NumberRange.new(1, 3),
		Size = ns(0.1, 0.3),
		Transparency = ns(0, 1),
		Color = cs(hex("#66F2D5"), hex("#1B2A4A")),
		LightEmission = 1,
		LightInfluence = 0,
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		ShapePartial = 0.25,
		LockedToPart = true,
		VelocityInheritance = 0.4,
	})

	addLight(anchor, hex("#66F2D5"), 2, 8, 5.5)
	setReport("Aura dropped for 6 s. This is a single sphere-shape emitter, not dozens of attachments. Move the anchor to follow a character.")
end

local function fxDash()
	local position = fxOrigin()
	local anchor = makeAnchor(position, 1.6)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.4, 0.4)
	a0.Parent = anchor
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.4, -0.4)
	a1.Parent = anchor

	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.25
	trail.MinLength = 0.1
	trail.Color = cs(hex("#66F2D5"), hex("#FFFFFF"))
	trail.Transparency = ns(0, 1)
	trail.WidthScale = ns(1.2, 0)
	trail.FaceCamera = true
	trail.LightEmission = 1
	trail.Parent = anchor

	local direction = Vector3.new(0, 0, -1)
	local camera = Workspace.CurrentCamera
	if camera then
		direction = camera.CFrame.LookVector
	end
	TweenService:Create(anchor, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = CFrame.new(position + direction * 14),
	}):Play()

	local lines = addEmitter(anchor, SPARK, {
		Rate = 0,
		Lifetime = NumberRange.new(0.2, 0.35),
		Speed = NumberRange.new(25, 40),
		SpreadAngle = Vector2.new(15, 15),
		Size = ns(0.25, 0),
		Transparency = ns(0, 1),
		Color = cs(hex("#FFFFFF"), hex("#66F2D5")),
		LightEmission = 1,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = ns(3, 1),
	})
	lines:Emit(12)

	setReport("Dash dropped. The trail only reads because the anchor moves 14 studs. On a real character, attach the trail to the weapon/body and let movement do the work.")
end

local function fxStress()
	local origin = fxOrigin()
	for index = 1, 10 do
		local angle = (index / 10) * math.pi * 2
		local offset = Vector3.new(math.cos(angle) * 8, math.sin(angle) * 2, math.sin(angle) * 8)
		local anchor = makeAnchor(origin + offset, 1.4)
		local attachment = Instance.new("Attachment")
		attachment.Parent = anchor
		local emitter = addEmitter(attachment, SPARK, {
			Rate = 0,
			Lifetime = NumberRange.new(0.2, 0.4),
			Speed = NumberRange.new(18, 34),
			SpreadAngle = Vector2.new(35, 35),
			Size = ns(0.35, 0),
			Transparency = ns(0, 1),
			Color = cs(hex("#FFFFFF"), hex("#F2C14E")),
			LightEmission = 0.8,
		})
		emitter:Emit(22)
	end
	setReport("Stress test: 10 impacts, ~220 particles. Watch the frame time and the MicroProfiler. If it dips, cut count or lifetime before anything else.")
end

-- ---------------------------------------------------------------------------
-- Style presets
-- ---------------------------------------------------------------------------

local STYLES = {
	["Golden Hour"] = {
		clock = 17.2,
		brightness = 2.2,
		ambient = "#6B5A4A",
		outdoor = "#8A7A6A",
		top = "#FFD9A0",
		bottom = "#3A2A2A",
		exposure = 0.1,
		diffuse = 0.4,
		specular = 0.5,
		shadow = 0.3,
		atmosphere = { density = 0.32, offset = 0.1, color = "#F4C9A0", decay = "#6B4A3A", glare = 0.15, haze = 1.2 },
		bloom = { intensity = 0.45, size = 24, threshold = 1.8 },
		cc = { brightness = 0.02, contrast = 0.08, saturation = 0.05, tint = "#FFF2E0" },
		sun = { intensity = 0.08, spread = 0.8 },
	},
	["Neon Night"] = {
		clock = 0.2,
		brightness = 1.2,
		ambient = "#0A0E18",
		outdoor = "#121A2A",
		top = "#3A4A8A",
		bottom = "#0A0A12",
		exposure = 0.15,
		diffuse = 0.2,
		specular = 0.8,
		shadow = 0.2,
		atmosphere = { density = 0.4, offset = 0.2, color = "#1B2A4A", decay = "#0A0F1A", glare = 0.3, haze = 0.8 },
		bloom = { intensity = 0.7, size = 32, threshold = 1.6 },
		cc = { brightness = -0.02, contrast = 0.16, saturation = 0.1, tint = "#C8D8FF" },
		sun = { intensity = 0.02, spread = 0.5 },
	},
	["Overcast"] = {
		clock = 12,
		brightness = 1.6,
		ambient = "#8A8F96",
		outdoor = "#A0A6AD",
		top = "#C8CDD4",
		bottom = "#5A5F66",
		exposure = 0,
		diffuse = 0.6,
		specular = 0.3,
		shadow = 0.6,
		atmosphere = { density = 0.45, offset = 0, color = "#B8BEC6", decay = "#6A7078", glare = 0.05, haze = 1.6 },
		bloom = { intensity = 0.2, size = 20, threshold = 2.2 },
		cc = { brightness = 0, contrast = 0.04, saturation = -0.08, tint = "#E8EEF5" },
		sun = { intensity = 0.02, spread = 0.6 },
	},
	["Volcanic"] = {
		clock = 19.4,
		brightness = 1.4,
		ambient = "#2A1510",
		outdoor = "#3A1A12",
		top = "#FF6A3A",
		bottom = "#1A0806",
		exposure = 0.2,
		diffuse = 0.3,
		specular = 0.6,
		shadow = 0.25,
		atmosphere = { density = 0.5, offset = 0.15, color = "#5A2A1A", decay = "#1A0806", glare = 0.2, haze = 2 },
		bloom = { intensity = 0.8, size = 28, threshold = 1.4 },
		cc = { brightness = 0, contrast = 0.18, saturation = 0.12, tint = "#FFD0B0" },
		sun = { intensity = 0.12, spread = 1 },
	},
	["Clean Studio"] = {
		clock = 13,
		brightness = 2.5,
		ambient = "#B8C4D4",
		outdoor = "#D0D8E4",
		top = "#FFFFFF",
		bottom = "#A0AAB8",
		exposure = 0,
		diffuse = 0.5,
		specular = 0.4,
		shadow = 0.4,
		atmosphere = { density = 0.15, offset = 0, color = "#DCE6F2", decay = "#A0AAB8", glare = 0.02, haze = 0.4 },
		bloom = { intensity = 0.25, size = 20, threshold = 2 },
		cc = { brightness = 0.02, contrast = 0.05, saturation = 0, tint = "#FFFFFF" },
		sun = { intensity = 0.03, spread = 0.5 },
	},
}

local atmosphereBackup = nil

local function clearApexStyle()
	-- Restore a user Atmosphere we borrowed instead of deleting their settings.
	if atmosphereBackup then
		local target = atmosphereBackup.instance
		if target and target.Parent then
			target.Density = atmosphereBackup.density
			target.Offset = atmosphereBackup.offset
			target.Color = atmosphereBackup.color
			target.Decay = atmosphereBackup.decay
			target.Glare = atmosphereBackup.glare
			target.Haze = atmosphereBackup.haze
		end
		atmosphereBackup = nil
	end
	for _, name in { "Apex_Atmosphere", "Apex_Bloom", "Apex_ColorCorrection", "Apex_SunRays", "Apex_DepthOfField" } do
		local existing = Lighting:FindFirstChild(name)
		if existing then
			existing:Destroy()
		end
	end
end

local function applyStyle(name)
	local style = STYLES[name]
	if not style then
		setReport("Unknown style: " .. esc(name))
		return
	end

	Lighting.ClockTime = style.clock
	Lighting.Brightness = style.brightness
	Lighting.Ambient = hex(style.ambient)
	Lighting.OutdoorAmbient = hex(style.outdoor)
	Lighting.ColorShift_Top = hex(style.top)
	Lighting.ColorShift_Bottom = hex(style.bottom)
	Lighting.ExposureCompensation = style.exposure
	Lighting.EnvironmentDiffuseScale = style.diffuse
	Lighting.EnvironmentSpecularScale = style.specular
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = style.shadow
	pcall(function()
		Lighting.LightingStyle = Enum.LightingStyle.Realistic
	end)
	-- Lighting.Technology is a deprecated, RobloxScriptSecurity place property.
	-- Plugins cannot read or write it, so the report asks for the one manual step.

	clearApexStyle()

	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere and atmosphere.Name ~= "Apex_Atmosphere" then
		-- Roblox only applies one Atmosphere; borrow the user's instead of silently losing ours.
		if not atmosphereBackup then
			atmosphereBackup = {
				instance = atmosphere,
				density = atmosphere.Density,
				offset = atmosphere.Offset,
				color = atmosphere.Color,
				decay = atmosphere.Decay,
				glare = atmosphere.Glare,
				haze = atmosphere.Haze,
			}
		end
	elseif not atmosphere then
		atmosphere = Instance.new("Atmosphere")
		atmosphere.Name = "Apex_Atmosphere"
		atmosphere.Parent = Lighting
	end
	atmosphere.Density = style.atmosphere.density
	atmosphere.Offset = style.atmosphere.offset
	atmosphere.Color = hex(style.atmosphere.color)
	atmosphere.Decay = hex(style.atmosphere.decay)
	atmosphere.Glare = style.atmosphere.glare
	atmosphere.Haze = style.atmosphere.haze

	local bloom = Instance.new("BloomEffect")
	bloom.Name = "Apex_Bloom"
	bloom.Intensity = style.bloom.intensity
	bloom.Size = style.bloom.size
	bloom.Threshold = style.bloom.threshold
	bloom.Parent = Lighting

	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "Apex_ColorCorrection"
	cc.Brightness = style.cc.brightness
	cc.Contrast = style.cc.contrast
	cc.Saturation = style.cc.saturation
	cc.TintColor = hex(style.cc.tint)
	cc.Parent = Lighting

	local sun = Instance.new("SunRaysEffect")
	sun.Name = "Apex_SunRays"
	sun.Intensity = style.sun.intensity
	sun.Spread = style.sun.spread
	sun.Parent = Lighting

	ChangeHistoryService:SetWaypoint("Apex Style — " .. name)
	setReport(string.format(
		"<b>%s applied.</b>\nLighting, Atmosphere, Bloom, ColorCorrection, and SunRays are set. Tweak one variable at a time and screenshot at the gameplay camera.\n\nOne manual step: set <b>Lighting.Technology</b> to <b>Future</b> in the Properties panel. It is a place property, not a scriptable API.",
		esc(name)
	))
end

-- ---------------------------------------------------------------------------
-- Selection tools
-- ---------------------------------------------------------------------------

local function snap(value)
	return math.floor(value / GRID + 0.5) * GRID
end

local function align4()
	local selected = Selection:Get()
	if #selected == 0 then
		setReport("Select parts or models first. Align snaps their pivot to a 4-stud grid.")
		return
	end

	local count = 0
	for _, inst in selected do
		if inst:IsA("BasePart") then
			local position = inst.Position
			inst.Position = Vector3.new(snap(position.X), snap(position.Y), snap(position.Z))
			count += 1
		elseif inst:IsA("Model") then
			local pivot = inst:GetPivot()
			local position = pivot.Position
			inst:PivotTo(CFrame.new(snap(position.X), snap(position.Y), snap(position.Z)) * pivot.Rotation)
			count += 1
		end
	end

	ChangeHistoryService:SetWaypoint("Apex Align 4")
	setReport(string.format("Aligned %d object(s) to a %d-stud grid.", count, GRID))
end

local function measure()
	local selected = Selection:Get()
	if #selected == 0 then
		setReport("Select a part or model to measure. Reference: default R15 avatar = 5 studs (1.4 m).")
		return
	end

	local lines = { "<b>Measure</b>" }
	for index, inst in selected do
		if index > 8 then
			table.insert(lines, "…")
			break
		end
		local size
		if inst:IsA("Model") then
			size = inst:GetExtentsSize()
		elseif inst:IsA("BasePart") then
			size = inst.Size
		end
		if size then
			table.insert(lines, string.format(
				"%s: %.1f × %.1f × %.1f studs (%.2f × %.2f × %.2f m) · %.1f× avatar height",
				esc(inst.Name),
				size.X,
				size.Y,
				size.Z,
				size.X * 0.28,
				size.Y * 0.28,
				size.Z * 0.28,
				size.Y / 5
			))
		end
	end
	setReport(table.concat(lines, "\n"))
end

local function harden()
	local selected = Selection:Get()
	if #selected == 0 then
		setReport("Select decorative parts first. Harden turns off CanQuery, CanTouch, CastShadow, and sets Massless. Collision is not changed.")
		return
	end

	local count = 0
	for _, inst in selected do
		if inst:IsA("BasePart") then
			inst.CanQuery = false
			inst.CanTouch = false
			inst.CastShadow = false
			inst.Massless = true
			count += 1
		end
	end

	ChangeHistoryService:SetWaypoint("Apex Harden")
	setReport(string.format("Hardened %d decorative part(s): no query, no touch, no shadow, massless. Collision untouched.", count))
end

-- ---------------------------------------------------------------------------
-- Build the panel
-- ---------------------------------------------------------------------------

local header = label("APEX", 22, C.text, true)
header.Font = Enum.Font.GothamBlack
local sub = label("Roblox art direction · animation · VFX · maps · models · UI", 11, C.muted, false)
sub.Text = "Roblox art direction · animation · VFX · maps · models · UI"
local versionLabel = label("v" .. VERSION .. " · evidence over vibes", 10, C.muted, false)
versionLabel.Text = "v" .. VERSION .. " · evidence over vibes"

divider()
section("Audit")
addButton("Audit this place", audit)
addButton("Select offenders", selectOffenders)
addButton("Harden decorative selection", harden)

divider()
section("Build")
addButton("Greybox arena (128×128)", buildGreybox)
addButton("Align selection to 4-stud grid", align4)
addButton("Measure selection", measure)

divider()
section("FX Lab")
addButton("Impact", fxImpact)
addButton("Slash", fxSlash)
addButton("Explosion", fxExplosion)
addButton("Pickup", fxPickup)
addButton("Aura (6 s)", fxAura)
addButton("Dash", fxDash)
addButton("Stress test · 10 impacts", fxStress)

divider()
section("Lighting")
for _, name in { "Golden Hour", "Neon Night", "Overcast", "Volcanic", "Clean Studio" } do
	addButton(name, function()
		applyStyle(name)
	end)
end
addButton("Clear Apex style", function()
	clearApexStyle()
	ChangeHistoryService:SetWaypoint("Apex Clear Style")
	setReport("Apex lighting effects removed. If the place already had an Atmosphere, its original values are restored; other Lighting values are left as-is so you can keep tuning.")
end)

divider()
section("Reference")
addButton("Open the Apex checklist", function()
	setReport("Read references/08-qa-rubric.md. The short version: silhouette, value, palette, focal point, contact frame, 100 ms read, 60 FPS, no invisible walls, no foot slide, no slop.")
end)

widget.Enabled = true
toggle:SetActive(true)
setReport("Ready. Run an audit, drop a greybox, or try an effect. Every action is undoable with Ctrl+Z.")
