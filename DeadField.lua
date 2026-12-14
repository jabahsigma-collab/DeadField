--[[
    DeadField UI Library v3.0
    Стиль: iOS / liquid glass
    Элементы: Button, Toggle, Slider, TextBox, Dropdown (одиночный и мульти), ColorPicker, Keybind, Label, Section
    Настройки: сохраняются в JSON через writefile, есть тёмная и светлая тема, акцент, мобильный вид, поиск, иконки Lucide

    Использование:
      ModuleScript:  local DeadField = require(ReplicatedStorage.DeadField)
      loadstring:    local DeadField = loadstring(game:HttpGet("RAW_ССЫЛКА"))()
]]

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local PlayerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local DeadField = {}

local SETTINGS_TAB = "Настройки"
local ICON_SOURCE = "https://raw.githubusercontent.com/SiriusSoftwareLtd/Rayfield/357610d89acdf0652551cbb204e4bddfafc5350e/icons.lua"
local FONT = Enum.Font.GothamMedium
local FONT_BOLD = Enum.Font.GothamBold

-- ================= ИКОНКИ (Lucide) =================
local Icons = nil
do
	local ok, result = pcall(function()
		return loadstring(game:HttpGet(ICON_SOURCE))()
	end)
	if ok and type(result) == "table" then
		Icons = result
	end
end

-- ================= ТЕМЫ И АКЦЕНТ =================
local Themes = {
	Dark = {
		Glass = Color3.fromRGB(28, 28, 36),
		Stroke = Color3.new(1, 1, 1),
		Text = Color3.fromRGB(245, 245, 250),
		SubText = Color3.fromRGB(160, 160, 178),
		Track = Color3.fromRGB(70, 70, 82),
		Field = Color3.fromRGB(48, 48, 60),
	},
	Light = {
		Glass = Color3.fromRGB(246, 246, 250),
		Stroke = Color3.new(0, 0, 0),
		Text = Color3.fromRGB(28, 28, 34),
		SubText = Color3.fromRGB(110, 110, 122),
		Track = Color3.fromRGB(205, 205, 214),
		Field = Color3.fromRGB(228, 228, 236),
	},
}

local Accents = {
	["Синий"] = Color3.fromRGB(10, 132, 255),
	["Фиолетовый"] = Color3.fromRGB(191, 90, 242),
	["Розовый"] = Color3.fromRGB(255, 45, 85),
	["Зелёный"] = Color3.fromRGB(48, 209, 88),
	["Оранжевый"] = Color3.fromRGB(255, 159, 10),
	["Красный"] = Color3.fromRGB(255, 69, 58),
}

local State = {
	Theme = "Dark",
	Accent = Accents["Синий"],
}

local bound = {}

local function colorOf(key)
	if key == "Accent" then
		return State.Accent
	end
	return Themes[State.Theme][key]
end

-- Привязка цвета к теме: при смене темы или акцента цвет плавно меняется
local function bindColor(obj, prop, key)
	table.insert(bound, { obj = obj, prop = prop, key = key })
	obj[prop] = colorOf(key)
	return obj
end

local function refreshColors()
	for i = #bound, 1, -1 do
		local b = bound[i]
		if b.obj.Parent == nil then
			table.remove(bound, i)
		else
			TweenService:Create(b.obj, TweenInfo.new(0.4, Enum.EasingStyle.Quint), { [b.prop] = colorOf(b.key) }):Play()
		end
	end
end

-- ================= ХЕЛПЕРЫ =================
local function new(class, props)
	local inst = Instance.new(class)
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then
			parent = v
		else
			inst[k] = v
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function tween(obj, time, props, style, direction)
	local info = TweenInfo.new(time, style or Enum.EasingStyle.Quint, direction or Enum.EasingDirection.Out)
	local t = TweenService:Create(obj, info, props)
	t:Play()
	return t
end

local function corner(parent, radius)
	return new("UICorner", { CornerRadius = UDim.new(0, radius), Parent = parent })
end

local function glass(parent, radius, transparency)
	local frame = new("Frame", {
		BackgroundTransparency = transparency or 0.3,
		BorderSizePixel = 0,
		Parent = parent,
	})
	bindColor(frame, "BackgroundColor3", "Glass")
	corner(frame, radius or 24)
	local stroke = new("UIStroke", {
		Transparency = 0.75,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = frame,
	})
	bindColor(stroke, "Color", "Stroke")
	return frame
end

local function label(parent, txt, opts)
	opts = opts or {}
	local l = new("TextLabel", {
		Size = opts.Size or UDim2.new(1, 0, 1, 0),
		Position = opts.Position or UDim2.new(),
		AnchorPoint = opts.AnchorPoint or Vector2.zero,
		BackgroundTransparency = 1,
		Text = txt,
		TextSize = opts.TextSize or 15,
		Font = opts.Font or FONT,
		TextXAlignment = opts.Align or Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = parent,
	})
	bindColor(l, "TextColor3", opts.Color or "Text")
	return l
end

local function playSoundSafe(soundId)
	-- звуки управляются ниже, эта функция переопределяется
end

-- ================= ЗВУКИ =================
local DEFAULT_SOUNDS = {
	Open = "rbxasset://sounds/swoosh.wav",
	Close = "rbxasset://sounds/swoosh.wav",
	Collapse = "rbxasset://sounds/electronicpingshort.wav",
	Expand = "rbxasset://sounds/electronicpingshort.wav",
	Click = "rbxasset://sounds/button.wav",
	Toggle = "rbxasset://sounds/snap.wav",
}
local soundsConfig = table.clone(DEFAULT_SOUNDS)
local soundsEnabled = true

local function playSound(key)
	if not soundsEnabled then return end
	local id = soundsConfig[key]
	if not id or id == "" then return end
	local s = new("Sound", { SoundId = id, Volume = 0.5, Parent = SoundService })
	s.Ended:Connect(function()
		s:Destroy()
	end)
	s:Play()
	task.delay(6, function()
		if s.Parent then s:Destroy() end
	end)
end

-- ================= РАЗМЫТИЕ МИРА =================
local blur = nil
local function blurIn(size)
	if not blur then
		blur = new("BlurEffect", { Size = 0, Parent = Lighting })
	end
	tween(blur, 0.5, { Size = size or 14 })
end
local function blurOut()
	if not blur then return end
	local b = blur
	blur = nil
	tween(b, 0.4, { Size = 0 }).Completed:Connect(function()
		b:Destroy()
	end)
end

-- ================= ИКОНКИ =================
local function iconInfo(icon)
	if icon == nil or icon == 0 or icon == "" then return nil end
	if typeof(icon) == "number" then
		return { Image = "rbxassetid://" .. icon }
	end
	if type(icon) == "string" then
		if string.find(icon, "rbxasset") then
			return { Image = icon }
		end
		if Icons and Icons["48px"] then
			local r = Icons["48px"][string.lower(icon)]
			if r then
				return {
					Image = "rbxassetid://" .. r[1],
					RectSize = Vector2.new(r[2][1], r[2][2]),
					RectOffset = Vector2.new(r[3][1], r[3][2]),
				}
			end
		end
	end
	return nil
end

local function makeIcon(parent, icon, size, position)
	local info = iconInfo(icon)
	if not info then return nil end
	local img = new("ImageLabel", {
		Size = UDim2.fromOffset(size or 18, size or 18),
		Position = position or UDim2.new(0, 14, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundTransparency = 1,
		Image = info.Image,
		ScaleType = Enum.ScaleType.Fit,
		Parent = parent,
	})
	if info.RectSize then
		img.ImageRectSize = info.RectSize
		img.ImageRectOffset = info.RectOffset
	end
	bindColor(img, "ImageColor3", "Text")
	return img
end

-- ================= КОНФИГ: КОДИРОВАНИЕ =================
local function encodeValue(v)
	if typeof(v) == "Color3" then
		return {
			__c = true,
			r = math.floor(v.R * 255 + 0.5),
			g = math.floor(v.G * 255 + 0.5),
			b = math.floor(v.B * 255 + 0.5),
		}
	end
	return v
end

local function decodeValue(v)
	if type(v) == "table" and v.__c then
		return Color3.fromRGB(v.r, v.g, v.b)
	end
	return v
end

local function sanitize(name)
	local s = string.gsub(tostring(name), "[^%w_%-]", "_")
	if s == "" then s = "config" end
	return s
end

-- ================= ЗАГРУЗЧИК =================
local function runLoader(settings)
	local gui = new("ScreenGui", {
		Name = "DeadFieldLoader",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 100,
		Parent = PlayerGui,
	})
	blurIn(14)

	local card = glass(gui, 32, 0.25)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromOffset(320, 150)
	local cardScale = new("UIScale", { Scale = 0.7, Parent = card })
	tween(cardScale, 0.6, { Scale = 1 }, Enum.EasingStyle.Back)
	playSound("Open")

	local title = label(card, settings.LoadingTitle or settings.Name or "DeadField", {
		Size = UDim2.new(1, 0, 0, 40),
		Position = UDim2.fromOffset(0, 34),
		TextSize = 30,
		Font = FONT_BOLD,
		Align = Enum.TextXAlignment.Center,
	})
	local subtitle = label(card, settings.LoadingSubtitle or "", {
		Size = UDim2.new(1, 0, 0, 20),
		Position = UDim2.fromOffset(0, 78),
		TextSize = 14,
		Color = "SubText",
		Align = Enum.TextXAlignment.Center,
	})
	title.TextTransparency = 1
	subtitle.TextTransparency = 1
	tween(title, 0.5, { TextTransparency = 0 })
	tween(subtitle, 0.7, { TextTransparency = 0 })

	local track = new("Frame", {
		Size = UDim2.new(0.7, 0, 0, 6),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, -40),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.85,
		BorderSizePixel = 0,
		Parent = card,
	})
	corner(track, 3)
	local fill = bindColor(new("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BorderSizePixel = 0,
		Parent = track,
	}), "BackgroundColor3", "Accent")
	corner(fill, 3)

	tween(fill, settings.LoaderDuration or 2, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut).Completed:Wait()

	tween(cardScale, 0.35, { Scale = 0.85 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	tween(card, 0.35, { BackgroundTransparency = 1 })
	tween(title, 0.3, { TextTransparency = 1 })
	tween(subtitle, 0.3, { TextTransparency = 1 })
	tween(track, 0.3, { BackgroundTransparency = 1 })
	tween(fill, 0.3, { BackgroundTransparency = 1 })
	task.wait(0.35)
	gui:Destroy()
end

-- ================= ОКНО =================
function DeadField:CreateWindow(settings)
	settings = settings or {}

	local windowName = settings.Name or "DeadField"
	local CONFIG_DIR = "DeadField"
	local CONFIG_PATH = CONFIG_DIR .. "/" .. sanitize(settings.ConfigName or windowName) .. ".json"
	local saveEnabled = settings.ConfigurationSaving ~= false
	local canFiles = writefile ~= nil and readfile ~= nil and isfile ~= nil

	if settings.Sounds == false then
		soundsEnabled = false
	elseif type(settings.Sounds) == "table" then
		for k, v in pairs(settings.Sounds) do
			soundsConfig[k] = v
		end
	end

	-- Загрузка сохранённых значений
	local savedData = {}
	if saveEnabled and canFiles then
		pcall(function()
			if isfile(CONFIG_PATH) then
				savedData = HttpService:JSONDecode(readfile(CONFIG_PATH))
			end
		end)
	end
	if type(savedData) ~= "table" then
		savedData = {}
	end

	local function restoreTheme()
		local t = savedData["_Theme"]
		if t == "Светлая" then
			State.Theme = "Light"
		end
		local a = savedData["_Accent"]
		if type(a) == "string" and Accents[a] then
			State.Accent = Accents[a]
		end
	end
	restoreTheme()

	local isMobile
	if savedData["_Mobile"] ~= nil then
		isMobile = savedData["_Mobile"] == true
	elseif settings.Mobile ~= nil then
		isMobile = settings.Mobile
	else
		isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	end

	local loading = true
	local dirty = false
	local flagsTable = {}   -- Window.Flags: значения по флагам
	local handles = {}      -- флаг -> элемент
	local entries = {}      -- для поиска
	local keybinds = {}     -- для диспетчера клавиш
	local listening = nil   -- кейбинд, который ждёт клавишу
	local Window = {}
	Window.Flags = flagsTable

	local function saveNow()
		if not saveEnabled or not canFiles then return end
		local data = {}
		for flag, value in pairs(flagsTable) do
			data[flag] = encodeValue(value)
		end
		pcall(function()
			if makefolder and isfolder and not isfolder(CONFIG_DIR) then
				makefolder(CONFIG_DIR)
			end
			writefile(CONFIG_PATH, HttpService:JSONEncode(data))
		end)
	end

	local function markDirty()
		if not saveEnabled or loading or dirty then return end
		dirty = true
		task.delay(0.6, function()
			dirty = false
			saveNow()
		end)
	end

	local function setFlag(flag, value)
		if flag then
			flagsTable[flag] = value
			markDirty()
		end
	end

	-- Значение из конфига (если есть) или значение по умолчанию
	local function initialValue(flag, default)
		if flag and savedData[flag] ~= nil then
			return decodeValue(savedData[flag]), true
		end
		return default, false
	end

	local PILL_W, PILL_H = 300, 44
	local viewport = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(800, 600)
	local minSize, maxSize = Vector2.new(440, 300), Vector2.new(900, 700)
	local startSize = settings.Size or Vector2.new(560, 380)
	if isMobile then
		startSize = Vector2.new(math.min(viewport.X - 24, 520), math.min(viewport.Y - 120, 420))
	end

	local screen = new("ScreenGui", {
		Name = "DeadField",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = PlayerGui,
	})

	-- ---------- Главная панель (она же превращается в линию) ----------
	local main = glass(screen, 28, 0.25)
	main.AnchorPoint = Vector2.new(0.5, 0.5)
	main.Position = UDim2.fromScale(0.5, 0.5)
	main.Size = UDim2.fromOffset(startSize.X, startSize.Y)
	main.ClipsDescendants = true
	main.Visible = false
	local mainScale = new("UIScale", { Parent = main })
	local mainCorner = main:FindFirstChildOfClass("UICorner")
	local mainStroke = main:FindFirstChildOfClass("UIStroke")

	local goalPos = main.Position
	local goalSize = main.Size
	local fullPos, fullSize = goalPos, goalSize
	local busy = false

	local smoothLoop = RunService.RenderStepped:Connect(function()
		if busy or not main.Visible then return end
		if main.Position ~= goalPos then
			main.Position = main.Position:Lerp(goalPos, 0.25)
		end
		if main.Size ~= goalSize then
			main.Size = main.Size:Lerp(goalSize, 0.25)
		end
	end)

	local body = new("CanvasGroup", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		GroupTransparency = 0,
		Parent = main,
	})

	local pillLayer = new("CanvasGroup", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		GroupTransparency = 1,
		Visible = false,
		Parent = main,
	})

	-- ---------- Верхняя панель ----------
	local topbar = new("Frame", {
		Size = UDim2.new(1, 0, 0, 48),
		BackgroundTransparency = 1,
		Parent = body,
	})
	local titleLbl = label(topbar, windowName, {
		Size = UDim2.new(1, -250, 1, 0),
		Position = UDim2.fromOffset(18, 0),
		TextSize = 17,
		Font = FONT_BOLD,
	})

	local searchBox = new("TextBox", {
		Size = UDim2.fromOffset(130, 28),
		Position = UDim2.new(1, -130, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundTransparency = 0.3,
		PlaceholderText = "Поиск",
		Text = "",
		TextSize = 13,
		Font = FONT,
		ClearTextOnFocus = false,
		Parent = topbar,
	})
	bindColor(searchBox, "BackgroundColor3", "Field")
	bindColor(searchBox, "TextColor3", "Text")
	bindColor(searchBox, "PlaceholderColor3", "SubText")
	corner(searchBox, 10)

	local function dot(text, color, offsetX)
		local b = new("TextButton", {
			Size = UDim2.fromOffset(26, 26),
			Position = UDim2.new(1, offsetX, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundColor3 = color,
			BackgroundTransparency = 0.1,
			AutoButtonColor = false,
			Text = text,
			TextColor3 = Color3.new(1, 1, 1),
			TextSize = 16,
			Font = FONT_BOLD,
			Parent = topbar,
		})
		corner(b, 13)
		return b
	end
	local closeBtn = dot("×", Color3.fromRGB(255, 69, 58), -14)
	local collapseBtn = dot("–", Color3.fromRGB(255, 159, 10), -48)

	-- Перетаскивание окна за верхнюю панель
	do
		local dragging, startInput, startPos = false, nil, nil
		topbar.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				startInput = input.Position
				startPos = goalPos
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				local d = input.Position - startInput
				goalPos = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
				fullPos = goalPos
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)
	end

	-- ---------- Сайдбар с вкладками ----------
	local sidebar = glass(body, 18, 0.5)

	local indicator = bindColor(new("Frame", {
		BackgroundTransparency = 0.8,
		BorderSizePixel = 0,
		Visible = false,
		Parent = nil,
	}), "BackgroundColor3", "Text")
	corner(indicator, 12)
	indicator.Parent = sidebar

	local tabBar = new("ScrollingFrame", {
		Size = UDim2.new(1, -12, 1, -12),
		Position = UDim2.fromOffset(6, 6),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 0,
		CanvasSize = UDim2.new(),
		Parent = sidebar,
	})
	local tabLayout = new("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = tabBar,
	})

	local content = new("Frame", {
		BackgroundTransparency = 1,
		Parent = body,
	})

	-- ---------- Ресайз ----------
	local resizing, startMouse, startAbs = false, nil, nil
	local grip = new("TextButton", {
		Size = UDim2.fromOffset(24, 24),
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -4, 1, -4),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Parent = body,
	})
	for _, off in ipairs({ UDim2.new(0.5, -3, 0.5, 0), UDim2.new(0.5, 3, 0.5, 4) }) do
		local pill = new("Frame", {
			Size = UDim2.fromOffset(10, 3),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = off,
			Rotation = -45,
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.45,
			BorderSizePixel = 0,
			Parent = grip,
		})
		corner(pill, 2)
	end

	grip.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			resizing = true
			startMouse = input.Position
			startAbs = main.AbsoluteSize
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if resizing and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - startMouse
			goalSize = UDim2.fromOffset(
				math.clamp(startAbs.X + d.X, minSize.X, maxSize.X),
				math.clamp(startAbs.Y + d.Y, minSize.Y, maxSize.Y)
			)
			fullSize = goalSize
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			resizing = false
		end
	end)

	-- ---------- Линия (свёрнутое состояние) ----------
	local pillOpen = new("TextButton", {
		Size = UDim2.fromOffset(70, 30),
		Position = UDim2.new(0, 8, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		AutoButtonColor = false,
		Text = "Открыть",
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = 13,
		Font = FONT_BOLD,
		Parent = pillLayer,
	})
	bindColor(pillOpen, "BackgroundColor3", "Accent")
	corner(pillOpen, 15)

	local pillHide = new("TextButton", {
		Size = UDim2.fromOffset(70, 30),
		Position = UDim2.new(1, -8, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = Color3.fromRGB(90, 90, 100),
		AutoButtonColor = false,
		Text = "Скрыть",
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = 13,
		Font = FONT_BOLD,
		Parent = pillLayer,
	})
	corner(pillHide, 15)

	local marqueeClip = new("Frame", {
		Size = UDim2.new(1, -176, 1, 0),
		Position = UDim2.fromOffset(86, 0),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Parent = pillLayer,
	})
	local marqueeLbl = label(marqueeClip, windowName, {
		Size = UDim2.new(0, 0, 1, 0),
		TextSize = 15,
		Font = FONT_BOLD,
	})
	marqueeLbl.AutomaticSize = Enum.AutomaticSize.X

	local marqueeTween = nil
	local function startMarquee()
		if marqueeTween then
			marqueeTween:Cancel()
			marqueeTween = nil
		end
		local textW = marqueeLbl.AbsoluteSize.X
		local clipW = marqueeClip.AbsoluteSize.X
		marqueeLbl.Position = UDim2.fromOffset(0, 0)
		if textW <= clipW or clipW <= 0 then return end
		local distance = textW - clipW
		local duration = math.max(2.5, distance / 35)
		marqueeTween = TweenService:Create(
			marqueeLbl,
			TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, true, 1.2),
			{ Position = UDim2.fromOffset(-distance, 0) }
		)
		marqueeTween:Play()
	end

	-- ---------- Мобильный вид и разметка ----------
	local function applyLayout()
		if isMobile then
			sidebar.Position = UDim2.fromOffset(12, 52)
			sidebar.Size = UDim2.new(1, -24, 0, 46)
			content.Position = UDim2.fromOffset(12, 108)
			content.Size = UDim2.new(1, -24, 1, -120)
			tabBar.AutomaticCanvasSize = Enum.AutomaticSize.X
			tabBar.ScrollingDirection = Enum.ScrollingDirection.X
			tabLayout.FillDirection = Enum.FillDirection.Horizontal
			tabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
			grip.Visible = false
		else
			sidebar.Position = UDim2.fromOffset(12, 56)
			sidebar.Size = UDim2.new(0, 140, 1, -112)
			content.Position = UDim2.fromOffset(160, 56)
			content.Size = UDim2.new(1, -170, 1, -112)
			tabBar.AutomaticCanvasSize = Enum.AutomaticSize.Y
			tabBar.ScrollingDirection = Enum.ScrollingDirection.Y
			tabLayout.FillDirection = Enum.FillDirection.Vertical
			tabLayout.VerticalAlignment = Enum.VerticalAlignment.Top
			grip.Visible = true
		end
	end

	-- ---------- Вкладки ----------
	local tabs = {}
	local tabByName = {}
	local currentTab = nil
	local userSelected = false

	local function moveIndicator(btn, animate)
		local pos = UDim2.fromOffset(btn.AbsolutePosition.X - sidebar.AbsolutePosition.X, btn.AbsolutePosition.Y - sidebar.AbsolutePosition.Y)
		local size = UDim2.fromOffset(btn.AbsoluteSize.X, btn.AbsoluteSize.Y)
		if animate then
			tween(indicator, 0.5, { Position = pos, Size = size }, Enum.EasingStyle.Quint)
		else
			indicator.Position = pos
			indicator.Size = size
		end
	end

	local function selectTab(tab)
		currentTab = tab
		for _, t in ipairs(tabs) do
			t.Page.Visible = false
			tween(t.Label, 0.25, { TextTransparency = 0.25 })
		end
		tab.Page.Position = UDim2.fromOffset(0, 16)
		tab.Page.Visible = true
		tween(tab.Page, 0.5, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back)
		tween(tab.Label, 0.25, { TextTransparency = 0 })
		indicator.Visible = true
		moveIndicator(tab.Button, true)

		-- Элементы появляются по очереди
		for i, rs in ipairs(tab.Reveals) do
			rs.Scale = 0.9
			task.delay(i * 0.03, function()
				if rs.Parent then
					tween(rs, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
				end
			end)
		end
	end

	local function createTab(name, icon)
		if tabByName[name] then
			return tabByName[name]
		end
		local isSettings = name == SETTINGS_TAB

		local btn = new("TextButton", {
			Size = isMobile and UDim2.fromOffset(120, 34) or UDim2.new(1, 0, 0, 34),
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Text = "",
			LayoutOrder = isSettings and 9999 or #tabs,
			Parent = tabBar,
		})
		corner(btn, 12)

		local iconImg = makeIcon(btn, icon, 18, UDim2.new(0, 10, 0.5, 0))
		local lbl = label(btn, name, {
			Size = UDim2.new(1, -(iconImg and 36 or 12) - 6, 1, 0),
			Position = UDim2.fromOffset(iconImg and 36 or 12, 0),
			TextSize = 14,
			Font = FONT_BOLD,
		})
		lbl.TextTransparency = 0.25

		local page = new("ScrollingFrame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 3,
			ScrollBarImageTransparency = 0.5,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Visible = false,
			Parent = content,
		})
		new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = page })
		new("UIPadding", {
			PaddingTop = UDim.new(0, 4),
			PaddingBottom = UDim.new(0, 8),
			PaddingLeft = UDim.new(0, 2),
			PaddingRight = UDim.new(0, 8),
			Parent = page,
		})

		local tab = { Name = name, Button = btn, Label = lbl, Page = page, Reveals = {} }
		table.insert(tabs, tab)
		tabByName[name] = tab

		btn.MouseButton1Click:Connect(function()
			playSound("Click")
			selectTab(tab)
		end)
		btn.MouseEnter:Connect(function()
			if currentTab ~= tab then
				tween(btn, 0.25, { BackgroundTransparency = 0.9 })
			end
		end)
		btn.MouseLeave:Connect(function()
			if currentTab ~= tab then
				tween(btn, 0.25, { BackgroundTransparency = 1 })
			end
		end)

		if not isSettings and not userSelected then
			userSelected = true
			task.defer(function() selectTab(tab) end)
		end
		return tab
	end

	-- ---------- Поиск ----------
	local function applySearch()
		local q = string.lower(searchBox.Text)
		local firstMatchTab = nil
		for _, e in ipairs(entries) do
			local match = q == "" or string.find(e.name, q, 1, true) ~= nil
			e.frame.Visible = match
			if match and q ~= "" and not firstMatchTab then
				firstMatchTab = e.tab
			end
		end
		if q ~= "" and firstMatchTab and currentTab ~= firstMatchTab then
			selectTab(firstMatchTab)
		end
	end
	searchBox:GetPropertyChangedSignal("Text"):Connect(applySearch)

	-- ---------- Показ / скрытие / сворачивание / закрытие ----------
	local collapsed = false
	local animating = false
	local shown = false

	local function collapse()
		if collapsed or animating then return end
		animating = true
		collapsed = true
		busy = true
		playSound("Collapse")
		fullSize = goalSize
		fullPos = goalPos

		tween(body, 0.2, { GroupTransparency = 1 })
		tween(main, 0.6, {
			Size = UDim2.fromOffset(PILL_W, PILL_H),
			Position = UDim2.new(0.5, 0, 1, -(PILL_H / 2) - 24),
		}, Enum.EasingStyle.Quint)
		if mainCorner then
			tween(mainCorner, 0.6, { CornerRadius = UDim.new(0, PILL_H / 2) })
		end
		task.delay(0.3, function()
			pillLayer.Visible = true
			tween(pillLayer, 0.3, { GroupTransparency = 0 })
			task.defer(startMarquee)
		end)
		task.delay(0.6, function()
			body.Visible = false
			animating = false
			busy = false
			goalPos = main.Position
			goalSize = main.Size
		end)
	end

	local function expand()
		if not collapsed or animating then return end
		animating = true
		playSound("Expand")
		if marqueeTween then
			marqueeTween:Cancel()
			marqueeTween = nil
		end
		tween(pillLayer, 0.2, { GroupTransparency = 1 })
		body.Visible = true
		busy = true
		tween(main, 0.6, { Size = fullSize, Position = fullPos }, Enum.EasingStyle.Quint)
		if mainCorner then
			tween(mainCorner, 0.6, { CornerRadius = UDim.new(0, 28) })
		end
		task.delay(0.25, function()
			tween(body, 0.4, { GroupTransparency = 0 })
		end)
		task.delay(0.6, function()
			pillLayer.Visible = false
			collapsed = false
			animating = false
			busy = false
			goalPos = fullPos
			goalSize = fullSize
		end)
	end

	local function setShown(v)
		if animating then return end
		shown = v
		if v then
			main.Visible = true
			mainScale.Scale = 0.6
			tween(mainScale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
			blurIn(14)
			playSound("Open")
		else
			playSound("Close")
			blurOut()
			local t = tween(mainScale, 0.3, { Scale = 0.6 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
			t.Completed:Connect(function()
				if not shown then
					main.Visible = false
				end
			end)
		end
	end

	local function toggleShown()
		setShown(not shown)
	end

	local function closeWindow()
		if animating then return end
		animating = true
		busy = true
		playSound("Close")
		blurOut()
		tween(body, 0.25, { GroupTransparency = 1 })
		if pillLayer.Visible then
			tween(pillLayer, 0.25, { GroupTransparency = 1 })
		end
		tween(mainScale, 0.4, { Scale = 0.85 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		if mainStroke then
			tween(mainStroke, 0.4, { Transparency = 1 })
		end
		local t = tween(main, 0.4, { BackgroundTransparency = 1 })
		t.Completed:Connect(function()
			smoothLoop:Disconnect()
			screen:Destroy()
		end)
	end

	collapseBtn.MouseButton1Click:Connect(function()
		playSound("Click")
		collapse()
	end)
	pillOpen.MouseButton1Click:Connect(function()
		playSound("Click")
		expand()
	end)
	pillHide.MouseButton1Click:Connect(function()
		playSound("Click")
		setShown(false)
	end)
	closeBtn.MouseButton1Click:Connect(closeWindow)

	-- ---------- Диспетчер клавиш (кейбинды) ----------
	UserInputService.InputBegan:Connect(function(input, gp)
		if listening then
			if input.UserInputType == Enum.UserInputType.Keyboard then
				if input.KeyCode ~= Enum.KeyCode.Escape then
					listening.Set(input.KeyCode.Name)
				else
					listening.Set(listening.Get(), true)
				end
				listening = nil
			end
			return
		end
		if gp or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
		for _, kb in ipairs(keybinds) do
			if kb.key ~= "" and input.KeyCode.Name == kb.key then
				if kb.hold then
					pcall(kb.callback, true)
				else
					pcall(kb.callback)
				end
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
		for _, kb in ipairs(keybinds) do
			if kb.hold and kb.key ~= "" and input.KeyCode.Name == kb.key then
				pcall(kb.callback, false)
			end
		end
	end)

	-- ================= ЭЛЕМЕНТЫ =================
	local function newRow(tab, height, name)
		local r = glass(tab.Page, 16, 0.4)
		r.Size = UDim2.new(1, -6, 0, height)
		local rs = new("UIScale", { Parent = r })
		table.insert(tab.Reveals, rs)
		table.insert(entries, { frame = r, name = string.lower(name or ""), tab = tab })
		return r
	end

	local function rowH(h)
		return isMobile and math.floor(h * 1.2) or h
	end

	local function rowTitle(r, name, icon, rightReserve)
		local x = icon and 44 or 16
		makeIcon(r, icon, 18, UDim2.new(0, 14, 0.5, 0))
		return label(r, name or "", {
			Size = UDim2.new(1, -(x + rightReserve), 1, 0),
			Position = UDim2.fromOffset(x, 0),
		})
	end

	local function register(flag, handle)
		if flag then
			handles[flag] = handle
		end
	end

	local function resolveTab(opts)
		local t = opts.Tab
		if type(t) == "table" and t.Page then
			return t
		end
		if type(t) == "string" and t ~= "" then
			return createTab(t, opts.TabIcon)
		end
		return tabByName[SETTINGS_TAB]
	end

	-- Кнопка
	local function buildButton(tab, opts)
		local r = newRow(tab, rowH(44), opts.Name)
		rowTitle(r, opts.Name or "Button", opts.Icon, 40)
		label(r, "›", {
			Size = UDim2.new(0, 20, 1, 0),
			Position = UDim2.new(1, -16, 0, 0),
			AnchorPoint = Vector2.new(1, 0),
			TextSize = 22,
			Color = "SubText",
		})
		local hit = new("TextButton", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Text = "",
			Parent = r,
		})
		hit.MouseButton1Click:Connect(function()
			playSound("Click")
			local ok, err = pcall(opts.Callback or function() end)
			if not ok then warn("[DeadField] " .. tostring(err)) end
		end)
		return {
			Get = function() return nil end,
			Set = function() end,
		}
	end

	-- Переключатель
	local function buildToggle(tab, opts)
		local startValue, restored = initialValue(opts.Flag, opts.CurrentValue == true)
		local value = startValue == true
		local r = newRow(tab, rowH(44), opts.Name)
		rowTitle(r, opts.Name or "Toggle", opts.Icon, 90)

		local track = bindColor(new("Frame", {
			Size = UDim2.fromOffset(50, 28),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -14, 0.5, 0),
			BorderSizePixel = 0,
			Parent = r,
		}), "BackgroundColor3", value and "Accent" or "Track")
		corner(track, 14)
		local knob = new("Frame", {
			Size = UDim2.fromOffset(24, 24),
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, value and 24 or 2, 0.5, 0),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			Parent = track,
		})
		corner(knob, 12)

		local handle = {}
		local function paint(v, animate)
			local t = animate and 0.35 or 0
			tween(track, math.max(t, 0.01), { BackgroundColor3 = v and colorOf("Accent") or colorOf("Track") })
			tween(knob, math.max(t, 0.01), { Position = UDim2.new(0, v and 24 or 2, 0.5, 0) }, Enum.EasingStyle.Back)
			-- переключаем тип привязки цвета на акцент/трек
			for i = #bound, 1, -1 do
				if bound[i].obj == track then
					bound[i].key = v and "Accent" or "Track"
				end
			end
		end

		function handle.Set(v, silent)
			value = v == true
			paint(value, true)
			setFlag(opts.Flag, value)
			if not silent and opts.Callback then
				playSound("Toggle")
				local ok, err = pcall(opts.Callback, value)
				if not ok then warn("[DeadField] " .. tostring(err)) end
			end
		end
		function handle.Get() return value end

		local hit = new("TextButton", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Text = "",
			Parent = r,
		})
		hit.MouseButton1Click:Connect(function()
			handle.Set(not value, false)
		end)

		flagsTable[opts.Flag or ""] = value
		if opts.Flag then flagsTable[opts.Flag] = value end
		register(opts.Flag, handle)
		if restored and opts.Callback then
			task.defer(function() pcall(opts.Callback, value) end)
		end
		return handle
	end

	-- Слайдер
	local function buildSlider(tab, opts)
		local min, max = opts.Range[1], opts.Range[2]
		local step = opts.Increment or 1
		local suffix = opts.Suffix or ""
		local startValue, restored = initialValue(opts.Flag, opts.CurrentValue or min)
		local value = math.clamp(startValue, min, max)

		local r = newRow(tab, rowH(60), opts.Name)
		local title = label(r, opts.Name or "Slider", {
			Size = UDim2.new(1, -110, 0, 20),
			Position = UDim2.fromOffset(16, 10),
		})
		local valueLbl = label(r, "", {
			Size = UDim2.new(0, 90, 0, 20),
			Position = UDim2.new(1, -16, 0, 10),
			AnchorPoint = Vector2.new(1, 0),
			TextSize = 13,
			Color = "SubText",
			Align = Enum.TextXAlignment.Right,
		})

		local track = bindColor(new("Frame", {
			Size = UDim2.new(1, -32, 0, 6),
			Position = UDim2.new(0, 16, 1, -18),
			BorderSizePixel = 0,
			Parent = r,
		}), "BackgroundColor3", "Track")
		corner(track, 3)
		local fill = bindColor(new("Frame", {
			Size = UDim2.new(0, 0, 1, 0),
			BorderSizePixel = 0,
			Parent = track,
		}), "BackgroundColor3", "Accent")
		corner(fill, 3)
		local knob = bindColor(new("Frame", {
			Size = UDim2.fromOffset(18, 18),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, 0, 0.5, 0),
			BorderSizePixel = 0,
			Parent = track,
		}), "BackgroundColor3", "Text")
		corner(knob, 9)

		local function render(animate)
			local alpha = (value - min) / (max - min)
			if animate then
				tween(fill, 0.15, { Size = UDim2.new(alpha, 0, 1, 0) }, Enum.EasingStyle.Quad)
				tween(knob, 0.15, { Position = UDim2.new(alpha, 0, 0.5, 0) }, Enum.EasingStyle.Quad)
			else
				fill.Size = UDim2.new(alpha, 0, 1, 0)
				knob.Position = UDim2.new(alpha, 0, 0.5, 0)
			end
			valueLbl.Text = tostring(value) .. suffix
		end

		local handle = {}
		function handle.Set(v, silent)
			value = math.clamp(v, min, max)
			render(true)
			setFlag(opts.Flag, value)
			if not silent and opts.Callback then
				pcall(opts.Callback, value)
			end
		end
		function handle.Get() return value end

		local dragging = false
		local function setFromX(x)
			local alpha = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
			local snapped = math.floor((min + alpha * (max - min)) / step + 0.5) * step
			local newVal = tonumber(string.format("%.3f", math.clamp(snapped, min, max)))
			if newVal ~= value then
				handle.Set(newVal, false)
			end
		end

		local hit = new("TextButton", {
			Size = UDim2.new(1, -32, 0, 28),
			Position = UDim2.new(0, 16, 1, -32),
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Text = "",
			Parent = r,
		})
		hit.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				setFromX(input.Position.X)
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				setFromX(input.Position.X)
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)

		value = math.clamp(value, min, max)
		render(false)
		flagsTable[opts.Flag or ""] = nil
		if opts.Flag then flagsTable[opts.Flag] = value end
		register(opts.Flag, handle)
		if restored and opts.Callback then
			task.defer(function() pcall(opts.Callback, value) end)
		end
		return handle
	end

	-- Поле ввода
	local function buildTextBox(tab, opts)
		local startValue, restored = initialValue(opts.Flag, opts.CurrentValue or "")
		local r = newRow(tab, rowH(44), opts.Name)
		rowTitle(r, opts.Name or "TextBox", opts.Icon, 170)

		local box = new("TextBox", {
			Size = UDim2.new(0, 150, 0, 30),
			Position = UDim2.new(1, -12, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundTransparency = 0.2,
			PlaceholderText = opts.Placeholder or "",
			Text = tostring(startValue),
			TextSize = 14,
			Font = FONT,
			ClearTextOnFocus = false,
			Parent = r,
		})
		bindColor(box, "BackgroundColor3", "Field")
		bindColor(box, "TextColor3", "Text")
		bindColor(box, "PlaceholderColor3", "SubText")
		corner(box, 9)
		local stroke = new("UIStroke", { Thickness = 1.5, Transparency = 1, Parent = box })
		bindColor(stroke, "Color", "Accent")

		local value = tostring(startValue)
		local handle = {}
		function handle.Set(v, silent)
			value = tostring(v or "")
			box.Text = value
			setFlag(opts.Flag, value)
			if not silent and opts.Callback then
				pcall(opts.Callback, value)
			end
		end
		function handle.Get() return value end

		box.Focused:Connect(function()
			tween(stroke, 0.25, { Transparency = 0.2 })
		end)
		box.FocusLost:Connect(function()
			tween(stroke, 0.25, { Transparency = 1 })
			local text = box.Text
			if opts.Numeric then
				text = string.gsub(text, "[^%d%.%-]", "")
				box.Text = text
			end
			if text ~= value then
				handle.Set(text, false)
			end
		end)

		flagsTable[opts.Flag or ""] = nil
		if opts.Flag then flagsTable[opts.Flag] = value end
		register(opts.Flag, handle)
		if restored and opts.Callback then
			task.defer(function() pcall(opts.Callback, value) end)
		end
		return handle
	end

	-- Выпадающий список (одиночный или мульти)
	local function buildDropdown(tab, opts)
		local multi = opts.MultipleOptions == true
		local options = opts.Options or {}
		local defaultValue = opts.CurrentOption
		if multi then
			defaultValue = type(defaultValue) == "table" and defaultValue or (defaultValue and { defaultValue } or {})
		else
			if type(defaultValue) == "table" then defaultValue = defaultValue[1] end
		end
		local startValue, restored = initialValue(opts.Flag, defaultValue)
		local value = startValue

		local base = rowH(44)
		local r = newRow(tab, base, opts.Name)
		r.ClipsDescendants = true
		rowTitle(r, opts.Name or "Dropdown", opts.Icon, 170)

		local valueLbl = label(r, "", {
			Size = UDim2.new(0, 130, 0, base),
			Position = UDim2.new(1, -40, 0, 0),
			AnchorPoint = Vector2.new(1, 0),
			TextSize = 13,
			Color = "SubText",
			Align = Enum.TextXAlignment.Right,
		})
		local arrow = label(r, "›", {
			Size = UDim2.new(0, 20, 0, base),
			Position = UDim2.new(1, -14, 0, 0),
			AnchorPoint = Vector2.new(1, 0),
			TextSize = 22,
			Color = "SubText",
			Align = Enum.TextXAlignment.Center,
		})

		local list = new("ScrollingFrame", {
			Size = UDim2.new(1, -16, 0, 0),
			Position = UDim2.fromOffset(8, base + 2),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 2,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Parent = r,
		})
		new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })

		local open = false
		local optionBtns = {}

		local function isSelected(opt)
			if multi then
				return table.find(value, opt) ~= nil
			end
			return value == opt
		end

		local function refreshText()
			if multi then
				if #value == 0 then
					valueLbl.Text = "Нет"
				elseif #value == 1 then
					valueLbl.Text = value[1]
				else
					valueLbl.Text = "Выбрано: " .. #value
				end
			else
				valueLbl.Text = value or "Нет"
			end
		end

		local function paintOptions()
			for _, b in ipairs(optionBtns) do
				local sel = isSelected(b.Name)
				tween(b, 0.25, { BackgroundTransparency = sel and 0.35 or 0.85 })
			end
		end

		local function setOpen(v)
			open = v
			local listH = math.min(#options, 6) * 34
			local target = v and (base + 2 + listH + 8) or base
			tween(r, 0.45, { Size = UDim2.new(1, -6, 0, target) }, Enum.EasingStyle.Quint)
			tween(list, 0.45, { Size = UDim2.new(1, -16, 0, v and listH or 0) }, Enum.EasingStyle.Quint)
			tween(arrow, 0.3, { Rotation = v and 90 or 0 })
		end

		local function buildOptions()
			for _, b in ipairs(optionBtns) do b:Destroy() end
			optionBtns = {}
			for _, opt in ipairs(options) do
				local b = new("TextButton", {
					Name = opt,
					Size = UDim2.new(1, -4, 0, 30),
					BackgroundTransparency = 0.85,
					AutoButtonColor = false,
					Text = opt,
					TextSize = 14,
					Font = FONT,
					TextXAlignment = Enum.TextXAlignment.Left,
					Parent = list,
				})
				bindColor(b, "BackgroundColor3", "Accent")
				bindColor(b, "TextColor3", "Text")
				corner(b, 9)
				new("UIPadding", { PaddingLeft = UDim.new(0, 10), Parent = b })
				b.MouseButton1Click:Connect(function()
					playSound("Click")
					if multi then
						local idx = table.find(value, opt)
						if idx then
							table.remove(value, idx)
						else
							table.insert(value, opt)
						end
						refreshText()
						paintOptions()
						setFlag(opts.Flag, value)
						if opts.Callback then pcall(opts.Callback, value) end
					else
						value = opt
						refreshText()
						paintOptions()
						setOpen(false)
						setFlag(opts.Flag, value)
						if opts.Callback then pcall(opts.Callback, value) end
					end
				end)
				table.insert(optionBtns, b)
			end
			paintOptions()
		end

		local header = new("TextButton", {
			Size = UDim2.new(1, 0, 0, base),
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Text = "",
			Parent = r,
		})
		header.MouseButton1Click:Connect(function()
			setOpen(not open)
		end)

		buildOptions()
		refreshText()
		if multi and type(value) ~= "table" then value = {} end

		local handle = {}
		function handle.Set(v, silent)
			if multi then
				value = type(v) == "table" and v or { v }
			else
				value = type(v) == "table" and v[1] or v
			end
			refreshText()
			paintOptions()
			setFlag(opts.Flag, value)
			if not silent and opts.Callback then pcall(opts.Callback, value) end
		end
		function handle.Get() return value end
		function handle.Refresh(newOptions)
			options = newOptions or {}
			buildOptions()
		end

		flagsTable[opts.Flag or ""] = nil
		if opts.Flag then flagsTable[opts.Flag] = value end
		register(opts.Flag, handle)
		if restored and opts.Callback then
			task.defer(function() pcall(opts.Callback, value) end)
		end
		return handle
	end

	-- Цветовой пикер (HSV)
	local function buildColorPicker(tab, opts)
		local startValue, restored = initialValue(opts.Flag, opts.Color or Color3.fromRGB(255, 255, 255))
		local color = startValue
		local h, s, v = color:ToHSV()

		local base = rowH(44)
		local expandedH = base + 3 * 32 + 12
		local r = newRow(tab, base, opts.Name)
		r.ClipsDescendants = true
		rowTitle(r, opts.Name or "ColorPicker", opts.Icon, 60)

		local swatch = new("TextButton", {
			Size = UDim2.fromOffset(34, 26),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -14, 0, base / 2),
			BackgroundColor3 = color,
			AutoButtonColor = false,
			Text = "",
			Parent = r,
		})
		corner(swatch, 8)

		local function makeBar(y, gradient)
			local bar = new("Frame", {
				Size = UDim2.new(1, -32, 0, 14),
				Position = UDim2.fromOffset(16, y),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				Parent = r,
			})
			corner(bar, 7)
			new("UIGradient", { Color = gradient, Parent = bar })
			local knob = new("Frame", {
				Size = UDim2.fromOffset(18, 18),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0, 0, 0.5, 0),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				Parent = bar,
			})
			corner(knob, 9)
			new("UIStroke", { Color = Color3.new(0, 0, 0), Transparency = 0.6, Parent = knob })
			local hit = new("TextButton", {
				Size = UDim2.new(1, 0, 0, 26),
				Position = UDim2.new(0, 0, 0.5, -13),
				BackgroundTransparency = 1,
				AutoButtonColor = false,
				Text = "",
				Parent = bar,
			})
			return bar, knob, hit
		end

		local hueBar, hueKnob, hueHit = makeBar(base + 6, ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
			ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
			ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 255, 255)),
			ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
			ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0)),
		}))
		local satBar, satKnob, satHit = makeBar(base + 38, ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 0, 0)))
		local valBar, valKnob, valHit = makeBar(base + 70, ColorSequence.new(Color3.new(0, 0, 0), Color3.new(1, 1, 1)))

		local open = false
		local function paintKnobs()
			hueKnob.Position = UDim2.new(h, 0, 0.5, 0)
			satKnob.Position = UDim2.new(s, 0, 0.5, 0)
			valKnob.Position = UDim2.new(v, 0, 0.5, 0)
			satBar.UIGradient.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHSV(h, 1, 1))
			valBar.UIGradient.Color = ColorSequence.new(Color3.new(0, 0, 0), Color3.fromHSV(h, s, 1))
		end

		local handle = {}
		local function apply(silent)
			color = Color3.fromHSV(h, s, v)
			swatch.BackgroundColor3 = color
			paintKnobs()
			setFlag(opts.Flag, color)
			if not silent and opts.Callback then
				pcall(opts.Callback, color)
			end
		end

		local function drag(hit, bar, onAlpha)
			local dragging = false
			hit.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					dragging = true
					onAlpha(math.clamp((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1))
				end
			end)
			UserInputService.InputChanged:Connect(function(input)
				if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
					onAlpha(math.clamp((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1))
				end
			end)
			UserInputService.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					dragging = false
				end
			end)
		end
		drag(hueHit, hueBar, function(a) h = a; apply(false) end)
		drag(satHit, satBar, function(a) s = a; apply(false) end)
		drag(valHit, valBar, function(a) v = a; apply(false) end)

		swatch.MouseButton1Click:Connect(function()
			open = not open
			tween(r, 0.45, { Size = UDim2.new(1, -6, 0, open and expandedH or base) }, Enum.EasingStyle.Quint)
		end)

		function handle.Set(c, silent)
			if typeof(c) ~= "Color3" then return end
			h, s, v = c:ToHSV()
			apply(silent)
		end
		function handle.Get() return color end

		paintKnobs()
		swatch.BackgroundColor3 = color
		flagsTable[opts.Flag or ""] = nil
		if opts.Flag then flagsTable[opts.Flag] = color end
		register(opts.Flag, handle)
		if restored and opts.Callback then
			task.defer(function() pcall(opts.Callback, color) end)
		end
		return handle
	end

	-- Кейбинд
	local function buildKeybind(tab, opts)
		local startValue, restored = initialValue(opts.Flag, opts.CurrentKeybind or "None")
		local key = startValue
		local r = newRow(tab, rowH(44), opts.Name)
		rowTitle(r, opts.Name or "Keybind", opts.Icon, 110)

		local keyBtn = new("TextButton", {
			Size = UDim2.new(0, 96, 0, 30),
			Position = UDim2.new(1, -12, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			AutoButtonColor = false,
			Text = key,
			TextSize = 13,
			Font = FONT_BOLD,
			Parent = r,
		})
		bindColor(keyBtn, "BackgroundColor3", "Field")
		bindColor(keyBtn, "TextColor3", "Text")
		corner(keyBtn, 9)

		local kb = {
			key = key == "None" and "" or key,
			hold = opts.Hold == true,
			callback = opts.Callback or function() end,
		}
		table.insert(keybinds, kb)

		local handle = {}
		function handle.Set(newKey, silent)
			if newKey == nil or newKey == "" or newKey == "None" then
				newKey = "None"
			end
			key = newKey
			kb.key = newKey == "None" and "" or newKey
			keyBtn.Text = key
			setFlag(opts.Flag, key)
			if not silent then
				-- ничего: колбэк срабатывает только по нажатию клавиши
			end
		end
		function handle.Get() return key end

		keyBtn.MouseButton1Click:Connect(function()
			playSound("Click")
			keyBtn.Text = "..."
			listening = handle
		end)

		flagsTable[opts.Flag or ""] = nil
		if opts.Flag then flagsTable[opts.Flag] = key end
		register(opts.Flag, handle)
		return handle
	end

	-- Метка и секция
	local function buildLabel(tab, text)
		local r = newRow(tab, rowH(36), text)
		local l = label(r, text, {
			Size = UDim2.new(1, -32, 1, 0),
			Position = UDim2.fromOffset(16, 0),
			TextSize = 13,
			Color = "SubText",
		})
		l.TextWrapped = true
		return { Set = function(_, t) l.Text = t end }
	end

	local function buildSection(tab, text)
		local l = label(tab.Page, string.upper(text), {
			Size = UDim2.new(1, -6, 0, 22),
			TextSize = 12,
			Font = FONT_BOLD,
			Color = "SubText",
		})
		table.insert(entries, { frame = l, name = "", tab = tab })
		return l
	end

	-- ================= ПУБЛИЧНЫЕ МЕТОДЫ ЭЛЕМЕНТОВ =================
	-- Каждый метод принимает opts. Opts.Tab — название вкладки (создастся при необходимости),
	-- если не указан — элемент попадает во вкладку "Настройки".

	local ElementAPI = {}

	function ElementAPI.Button(tab, opts) return buildButton(tab, opts) end
	function ElementAPI.Toggle(tab, opts) return buildToggle(tab, opts) end
	function ElementAPI.Slider(tab, opts) return buildSlider(tab, opts) end
	function ElementAPI.TextBox(tab, opts) return buildTextBox(tab, opts) end
	function ElementAPI.Dropdown(tab, opts) return buildDropdown(tab, opts) end
	function ElementAPI.ColorPicker(tab, opts) return buildColorPicker(tab, opts) end
	function ElementAPI.Keybind(tab, opts) return buildKeybind(tab, opts) end
	function ElementAPI.Label(tab, text) return buildLabel(tab, text) end
	function ElementAPI.Section(tab, text) return buildSection(tab, text) end

	-- Методы на уровне окна: элемент сам выбирает вкладку по opts.Tab
	for name, builder in pairs(ElementAPI) do
		Window["Create" .. name] = function(_, opts)
			if name == "Label" or name == "Section" then
				return builder(resolveTab({}), opts)
			end
			opts = opts or {}
			return builder(resolveTab(opts), opts)
		end
	end

	-- ================= ВКЛАДКИ =================
	local function makeTabObject(tab)
		local t = { Name = tab.Name }
		for name, builder in pairs(ElementAPI) do
			t["Create" .. name] = function(_, opts)
				if name == "Label" or name == "Section" then
					return builder(tab, opts)
				end
				opts = table.clone(opts or {})
				opts.Tab = tab
				return builder(tab, opts)
			end
		end
		return t
	end

	function Window:CreateTab(name, icon)
		local tab = createTab(name, icon)
		return makeTabObject(tab)
	end

	-- ================= НАСТРОЙКИ (создаются всегда) =================
	local settingsTab = createTab(SETTINGS_TAB, "settings")

	buildDropdown(settingsTab, {
		Name = "Тема",
		Flag = "_Theme",
		Icon = "palette",
		Options = { "Тёмная", "Светлая" },
		CurrentOption = State.Theme == "Light" and "Светлая" or "Тёмная",
		Callback = function(value)
			State.Theme = value == "Светлая" and "Light" or "Dark"
			refreshColors()
		end,
	})

	buildDropdown(settingsTab, {
		Name = "Акцент",
		Flag = "_Accent",
		Icon = "paintbrush",
		Options = (function()
			local names = {}
			for name in pairs(Accents) do table.insert(names, name) end
			table.sort(names)
			return names
		end)(),
		CurrentOption = (function()
			for name, c in pairs(Accents) do
				if c == State.Accent then return name end
			end
			return "Синий"
		end)(),
		Callback = function(value)
			State.Accent = Accents[value] or Accents["Синий"]
			refreshColors()
		end,
	})

	buildToggle(settingsTab, {
		Name = "Звуки",
		Flag = "_Sounds",
		Icon = "volume-2",
		CurrentValue = true,
		Callback = function(v)
			soundsEnabled = v
		end,
	})

	local mobileHandle
	mobileHandle = buildToggle(settingsTab, {
		Name = "Мобильный вид",
		Flag = "_Mobile",
		Icon = "smartphone",
		CurrentValue = isMobile,
		Callback = function(v)
			isMobile = v
			applyLayout()
			if not collapsed then
				local vp = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(800, 600)
				goalSize = isMobile and UDim2.fromOffset(math.min(vp.X - 24, 520), math.min(vp.Y - 120, 420)) or UDim2.fromOffset(startSize.X, startSize.Y)
				fullSize = goalSize
			end
		end,
	})

	local toggleKeyHandle = buildKeybind(settingsTab, {
		Name = "Клавиша скрытия",
		Flag = "_ToggleKey",
		Icon = "keyboard",
		CurrentKeybind = settings.ToggleKey or "RightShift",
		Callback = toggleShown,
	})

	buildButton(settingsTab, {
		Name = "Сохранить сейчас",
		Icon = "save",
		Callback = function()
			saveNow()
			Window:Notify({ Title = "Сохранено", Content = "Настройки записаны в файл", Duration = 2 })
		end,
	})

	buildButton(settingsTab, {
		Name = "Удалить сохранение",
		Icon = "trash-2",
		Callback = function()
			if delfile and isfile and isfile(CONFIG_PATH) then
				pcall(delfile, CONFIG_PATH)
			end
			Window:Notify({ Title = "Удалено", Content = "Файл настроек удалён. Перезапусти скрипт.", Duration = 3 })
		end,
	})

	-- Применить разметку и тему
	applyLayout()
	refreshColors()
	grip.Visible = not isMobile
	if isMobile then
		main.Size = UDim2.fromOffset(math.min(viewport.X - 24, 520), math.min(viewport.Y - 120, 420))
		goalSize = main.Size
		fullSize = main.Size
	end

	-- ================= УВЕДОМЛЕНИЯ =================
	local notifHolder = new("Frame", {
		Size = UDim2.new(0, 320, 1, 0),
		Position = UDim2.new(0.5, -160, 0, 12),
		BackgroundTransparency = 1,
		Parent = screen,
	})
	new("UIListLayout", {
		Padding = UDim.new(0, 8),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = notifHolder,
	})

	function Window:Notify(opts)
		opts = opts or {}
		local n = glass(notifHolder, 18, 0.2)
		n.Size = UDim2.new(1, 0, 0, 62)
		local sc = new("UIScale", { Scale = 0.8, Parent = n })
		tween(sc, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
		local textX = opts.Icon and 46 or 12
		makeIcon(n, opts.Icon, 22, UDim2.new(0, 14, 0.5, 0))
		local t1 = label(n, opts.Title or windowName, {
			Size = UDim2.new(1, -(textX + 12), 0, 20),
			Position = UDim2.fromOffset(textX, 8),
			TextSize = 15,
			Font = FONT_BOLD,
		})
		local t2 = label(n, opts.Content or "", {
			Size = UDim2.new(1, -(textX + 12), 0, 22),
			Position = UDim2.fromOffset(textX, 30),
			TextSize = 13,
			Color = "SubText",
		})
		task.delay(opts.Duration or 3, function()
			tween(sc, 0.3, { Scale = 0.8 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
			tween(t1, 0.3, { TextTransparency = 1 })
			tween(t2, 0.3, { TextTransparency = 1 })
			local t = tween(n, 0.3, { BackgroundTransparency = 1 })
			t.Completed:Connect(function()
				n:Destroy()
			end)
		end)
	end

	-- ================= ПУБЛИЧНЫЕ МЕТОДЫ ОКНА =================
	function Window:SetTheme(name)
		flagsTable["_Theme"] = name
		State.Theme = (name == "Light" or name == "Светлая") and "Light" or "Dark"
		refreshColors()
		markDirty()
	end

	function Window:SetAccent(name)
		if Accents[name] then
			State.Accent = Accents[name]
			refreshColors()
			markDirty()
		end
	end

	function Window:Show()
		setShown(true)
	end

	function Window:Hide()
		setShown(false)
	end

	function Window:Save()
		saveNow()
	end

	-- ================= ЗАПУСК =================
	local function reveal()
		shown = true
		main.Visible = true
		mainScale.Scale = 0.6
		tween(mainScale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
		blurIn(14)
		playSound("Open")
	end

	-- Клавиша открытия уже создана в настройках (toggleKeyHandle)
	loading = false

	if settings.Loader ~= false then
		task.spawn(function()
			runLoader(settings)
			reveal()
		end)
	else
		reveal()
	end

	return Window
end

return DeadField
