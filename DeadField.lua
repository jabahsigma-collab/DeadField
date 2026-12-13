--[[
    DeadField UI Library v1.0
    Стиль: liquid glass / iOS
    Использование:
      local DeadField = loadstring(game:HttpGet("ССЫЛКА_НА_RAW"))()   -- экзекутор
      local DeadField = require(ReplicatedStorage.DeadField)          -- ModuleScript
]]

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local DeadField = {}

-- ================= ТЕМА =================
local Theme = {
	Accent = Color3.fromRGB(10, 132, 255),
	Purple = Color3.fromRGB(191, 90, 242),
	Orange = Color3.fromRGB(255, 159, 10),
	Pink = Color3.fromRGB(255, 69, 58),
	Green = Color3.fromRGB(48, 209, 88),
	Glass = Color3.fromRGB(30, 30, 40),
	Track = Color3.fromRGB(70, 70, 82),
	Text = Color3.fromRGB(245, 245, 250),
	SubText = Color3.fromRGB(160, 160, 178),
	Font = Enum.Font.GothamMedium,
	FontBold = Enum.Font.GothamBold,
}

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

-- Стеклянная панель: полупрозрачное тело + блик сверху + светлая обводка
local function glass(parent, radius, transparency)
	local frame = new("Frame", {
		BackgroundColor3 = Theme.Glass,
		BackgroundTransparency = transparency or 0.4,
		BorderSizePixel = 0,
		Parent = parent,
	})
	corner(frame, radius or 24)
	new("UIStroke", {
		Color = Color3.new(1, 1, 1),
		Transparency = 0.7,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = frame,
	})
	new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(210, 210, 225)),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.8),
			NumberSequenceKeypoint.new(0.45, 0.94),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = frame,
	})
	return frame
end

-- Строка-карточка для элементов
local function row(parent, height)
	local r = glass(parent, 16, 0.35)
	r.Size = UDim2.new(1, -6, 0, height)
	return r
end

-- Растворить текст и фоны внутри элемента
local function fadeOut(root, time)
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("TextLabel") then
			tween(d, time, { TextTransparency = 1 })
		elseif d:IsA("Frame") then
			tween(d, time, { BackgroundTransparency = 1 })
		end
	end
end

-- Перетаскивание окна за handle
local function makeDraggable(handle, target)
	local dragging, startInput, startPos = false, nil, nil
	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			startInput = input.Position
			startPos = target.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - startInput
			target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

-- ================= ЗАГРУЗОЧНЫЙ ЭКРАН =================
local function runLoader(settings)
	local gui = new("ScreenGui", {
		Name = "DeadFieldLoader",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 100,
		Parent = PlayerGui,
	})
	local dim = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = gui,
	})
	local blur = new("BlurEffect", { Size = 0, Parent = Lighting })
	tween(dim, 0.6, { BackgroundTransparency = 0.5 })
	tween(blur, 0.6, { Size = 16 })

	-- Дрейфующие цветные капли
	local blobs = {}
	for i, color in ipairs({ Theme.Accent, Theme.Purple, Theme.Orange }) do
		local b = new("Frame", {
			Size = UDim2.fromOffset(320, 320),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = color,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
			Parent = dim,
		})
		corner(b, 160)
		blobs[i] = b
	end

	-- Карточка
	local card = glass(dim, 34, 0.2)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromOffset(380, 200)
	local cardScale = new("UIScale", { Scale = 0.6, Parent = card })
	tween(cardScale, 0.9, { Scale = 1 }, Enum.EasingStyle.Back)

	-- Буквы названия по очереди
	local word = new("Frame", {
		Size = UDim2.new(1, 0, 0, 52),
		Position = UDim2.fromOffset(0, 30),
		BackgroundTransparency = 1,
		Parent = card,
	})
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Parent = word,
	})
	local title = settings.LoadingTitle or "DeadField"
	local letters = {}
	for i = 1, #title do
		local l = new("TextLabel", {
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Text = title:sub(i, i),
			TextColor3 = Theme.Text,
			TextSize = 44,
			Font = Theme.FontBold,
			TextTransparency = 1,
			Parent = word,
		})
		letters[i] = { l, new("UIScale", { Scale = 1.8, Parent = l }) }
	end
	for i, pair in ipairs(letters) do
		task.delay(0.06 * i, function()
			tween(pair[1], 0.4, { TextTransparency = 0 })
			tween(pair[2], 0.6, { Scale = 1 }, Enum.EasingStyle.Back)
		end)
	end

	local sub = new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 20),
		Position = UDim2.fromOffset(0, 86),
		BackgroundTransparency = 1,
		Text = settings.LoadingSubtitle or "liquid glass interface",
		TextColor3 = Theme.SubText,
		TextSize = 14,
		Font = Theme.Font,
		TextTransparency = 1,
		Parent = card,
	})
	tween(sub, 0.8, { TextTransparency = 0 })

	-- Жидкий прогресс-бар
	local track = new("Frame", {
		Size = UDim2.new(0.75, 0, 0, 10),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, -44),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.85,
		BorderSizePixel = 0,
		Parent = card,
	})
	corner(track, 5)
	local fill = new("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = track,
	})
	corner(fill, 5)
	local wave = new("UIGradient", {
		Color = ColorSequence.new(Theme.Accent, Theme.Purple),
		Parent = fill,
	})

	-- Цикл анимаций
	local t0 = os.clock()
	local loop = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		for i, b in ipairs(blobs) do
			local a = t * (0.5 + i * 0.2) + i * 2.1
			b.Position = UDim2.fromScale(0.5 + math.sin(a) * 0.3, 0.5 + math.cos(a * 0.7) * 0.25)
		end
		wave.Offset = Vector2.new(math.sin(t * 3) * 0.25, 0)
	end)

	-- Заполнение
	local fillTween = tween(fill, settings.LoaderDuration or 2.4, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
	fillTween.Completed:Wait()

	-- Всплеск карточки перед уходом
	tween(cardScale, 0.2, { Scale = 1.05 }, Enum.EasingStyle.Quad)
	task.wait(0.2)

	-- Уход
	tween(cardScale, 0.45, { Scale = 0.9 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	fadeOut(dim, 0.45)
	tween(dim, 0.5, { BackgroundTransparency = 1 })
	tween(blur, 0.5, { Size = 0 })
	task.wait(0.5)

	loop:Disconnect()
	gui:Destroy()
	blur:Destroy()
end

-- ================= ОКНО =================
function DeadField:CreateWindow(settings)
	settings = settings or {}
	local Window = {}

	local screen = new("ScreenGui", {
		Name = "DeadField",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = PlayerGui,
	})

	local startSize = settings.Size or Vector2.new(560, 380)
	local minSize, maxSize = Vector2.new(440, 300), Vector2.new(900, 700)

	-- Главная панель
	local main = glass(screen, 28, 0.3)
	main.AnchorPoint = Vector2.new(0.5, 0.5)
	main.Position = UDim2.fromScale(0.5, 0.5)
	main.Size = UDim2.fromOffset(startSize.X, startSize.Y)
	main.ClipsDescendants = true
	main.Visible = false
	local mainScale = new("UIScale", { Parent = main })

	-- Верхняя панель
	local topbar = new("Frame", {
		Size = UDim2.new(1, 0, 0, 48),
		BackgroundTransparency = 1,
		Parent = main,
	})
	new("TextLabel", {
		Size = UDim2.new(1, -120, 1, 0),
		Position = UDim2.fromOffset(18, 0),
		BackgroundTransparency = 1,
		Text = settings.Name or "DeadField",
		TextColor3 = Theme.Text,
		TextSize = 17,
		Font = Theme.FontBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = topbar,
	})
	local function dot(text, color, offsetX)
		local b = new("TextButton", {
			Size = UDim2.fromOffset(26, 26),
			Position = UDim2.new(1, offsetX, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundColor3 = color,
			BackgroundTransparency = 0.15,
			AutoButtonColor = false,
			Text = text,
			TextColor3 = Color3.new(1, 1, 1),
			TextSize = 16,
			Font = Theme.FontBold,
			Parent = topbar,
		})
		corner(b, 13)
		return b
	end
	local closeBtn = dot("×", Theme.Pink, -14)
	local minBtn = dot("–", Theme.Orange, -48)
	makeDraggable(topbar, main)

	-- Тело: сайдбар + контент
	local body = new("Frame", {
		Size = UDim2.new(1, -24, 1, -60),
		Position = UDim2.fromOffset(12, 52),
		BackgroundTransparency = 1,
		Parent = main,
	})
	local sidebar = glass(body, 18, 0.5)
	sidebar.Size = UDim2.new(0, 140, 1, 0)

	-- Индикатор выбранной вкладки (позади кнопок)
	local indicator = new("Frame", {
		Size = UDim2.new(1, -12, 0, 34),
		Position = UDim2.fromOffset(6, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.8,
		BorderSizePixel = 0,
		Visible = false,
		Parent = sidebar,
	})
	corner(indicator, 12)

	local tabBar = new("ScrollingFrame", {
		Size = UDim2.new(1, -12, 1, -12),
		Position = UDim2.fromOffset(6, 6),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = sidebar,
	})
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = tabBar })

	local content = new("Frame", {
		Size = UDim2.new(1, -160, 1, 0),
		Position = UDim2.new(0, 152, 0, 0),
		BackgroundTransparency = 1,
		Parent = body,
	})

	-- Показ / скрытие
	local shown = false
	local function setShown(v)
		shown = v
		if v then
			main.Visible = true
			mainScale.Scale = 0.85
			tween(mainScale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
		else
			local t = tween(mainScale, 0.25, { Scale = 0.85 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
			t.Completed:Connect(function()
				if not shown then
					main.Visible = false
				end
			end)
		end
	end

	local toggleKey = Enum.KeyCode[settings.ToggleKey or "RightShift"]
	local inputConn = UserInputService.InputBegan:Connect(function(input, gp)
		if not gp and input.KeyCode == toggleKey then
			setShown(not shown)
		end
	end)

	minBtn.MouseButton1Click:Connect(function()
		setShown(false)
	end)
	closeBtn.MouseButton1Click:Connect(function()
		inputConn:Disconnect()
		setShown(false)
		task.delay(0.3, function()
			screen:Destroy()
		end)
	end)

	-- Ресайз за грип в правом нижнем углу
	local targetSize = nil
	local resizing, startMouse, startAbs = false, nil, nil
	local grip = new("TextButton", {
		Size = UDim2.fromOffset(24, 24),
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -4, 1, -4),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Parent = main,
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
			local w = math.clamp(startAbs.X + d.X, minSize.X, maxSize.X)
			local h = math.clamp(startAbs.Y + d.Y, minSize.Y, maxSize.Y)
			targetSize = UDim2.fromOffset(w, h)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			resizing = false
		end
	end)
	-- Плавное догоняние размера (эффект «жидкости»)
	local resizeLoop = RunService.RenderStepped:Connect(function()
		if targetSize and main.Size ~= targetSize then
			main.Size = main.Size:Lerp(targetSize, 0.25)
		end
	end)
	screen.Destroying:Connect(function()
		resizeLoop:Disconnect()
	end)

	-- Уведомления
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
		local n = glass(notifHolder, 18, 0.2)
		n.Size = UDim2.new(1, 0, 0, 62)
		local sc = new("UIScale", { Scale = 0.8, Parent = n })
		tween(sc, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
		new("TextLabel", {
			Size = UDim2.new(1, -24, 0, 20),
			Position = UDim2.fromOffset(12, 8),
			BackgroundTransparency = 1,
			Text = opts.Title or "DeadField",
			TextColor3 = Theme.Text,
			TextSize = 15,
			Font = Theme.FontBold,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = n,
		})
		new("TextLabel", {
			Size = UDim2.new(1, -24, 0, 22),
			Position = UDim2.fromOffset(12, 30),
			BackgroundTransparency = 1,
			Text = opts.Content or "",
			TextColor3 = Theme.SubText,
			TextSize = 13,
			Font = Theme.Font,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = n,
		})
		task.delay(opts.Duration or 3, function()
			tween(sc, 0.3, { Scale = 0.8 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
			fadeOut(n, 0.3)
			local t = tween(n, 0.3, { BackgroundTransparency = 1 })
			t.Completed:Connect(function()
				n:Destroy()
			end)
		end)
	end

	-- Вкладки
	local tabs = {}

	function Window:CreateTab(name, icon)
		local tab = {}

		local btn = new("TextButton", {
			Size = UDim2.new(1, 0, 0, 34),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Text = "",
			Parent = tabBar,
		})
		corner(btn, 12)
		local lbl = new("TextLabel", {
			Size = UDim2.new(1, -20, 1, 0),
			Position = UDim2.fromOffset(12, 0),
			BackgroundTransparency = 1,
			Text = (icon and (icon .. "  ") or "") .. name,
			TextColor3 = Theme.SubText,
			TextSize = 14,
			Font = Theme.FontBold,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = btn,
		})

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

		local entry = { Button = btn, Label = lbl, Page = page }
		table.insert(tabs, entry)

		local function moveIndicator()
			tween(indicator, 0.5, {
				Position = UDim2.fromOffset(6, btn.AbsolutePosition.Y - sidebar.AbsolutePosition.Y),
				Size = UDim2.new(1, -12, 0, btn.AbsoluteSize.Y),
			}, Enum.EasingStyle.Quint)
		end

		local function select()
			for _, e in ipairs(tabs) do
				e.Page.Visible = false
				tween(e.Label, 0.25, { TextColor3 = Theme.SubText })
				if e.Button ~= btn then
					tween(e.Button, 0.25, { BackgroundTransparency = 1 })
				end
			end
			page.Position = UDim2.fromOffset(0, 16)
			page.Visible = true
			tween(page, 0.5, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back)
			tween(lbl, 0.25, { TextColor3 = Theme.Text })
			indicator.Visible = true
			moveIndicator()
		end

		btn.MouseButton1Click:Connect(select)
		btn.MouseEnter:Connect(function()
			if not page.Visible then
				tween(btn, 0.25, { BackgroundTransparency = 0.9 })
			end
		end)
		btn.MouseLeave:Connect(function()
			if not page.Visible then
				tween(btn, 0.25, { BackgroundTransparency = 1 })
			end
		end)

		if #tabs == 1 then
			task.delay(0.1, select)
		end

		-- ---------- ЭЛЕМЕНТЫ ----------

		function tab:CreateSection(text)
			new("TextLabel", {
				Size = UDim2.new(1, -6, 0, 22),
				BackgroundTransparency = 1,
				Text = string.upper(text),
				TextColor3 = Theme.SubText,
				TextSize = 12,
				Font = Theme.FontBold,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = page,
			})
		end

		function tab:CreateLabel(text)
			local r = row(page, 36)
			local l = new("TextLabel", {
				Size = UDim2.new(1, -32, 1, 0),
				Position = UDim2.fromOffset(16, 0),
				BackgroundTransparency = 1,
				Text = text,
				TextColor3 = Theme.SubText,
				TextSize = 13,
				Font = Theme.Font,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = r,
			})
			return { Set = function(_, t) l.Text = t end }
		end

		function tab:CreateButton(opts)
			local r = row(page, 44)
			local scale = new("UIScale", { Parent = r })
			new("TextLabel", {
				Size = UDim2.new(1, -40, 1, 0),
				Position = UDim2.fromOffset(16, 0),
				BackgroundTransparency = 1,
				Text = opts.Name or "Button",
				TextColor3 = Theme.Text,
				TextSize = 15,
				Font = Theme.Font,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = r,
			})
			new("TextLabel", {
				Size = UDim2.new(0, 20, 1, 0),
				Position = UDim2.new(1, -16, 0, 0),
				AnchorPoint = Vector2.new(1, 0),
				BackgroundTransparency = 1,
				Text = "›",
				TextColor3 = Theme.SubText,
				TextSize = 22,
				Font = Theme.Font,
				Parent = r,
			})
			local hit = new("TextButton", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				AutoButtonColor = false,
				Text = "",
				Parent = r,
			})
			hit.MouseEnter:Connect(function() tween(r, 0.3, { BackgroundTransparency = 0.2 }) end)
			hit.MouseLeave:Connect(function() tween(r, 0.3, { BackgroundTransparency = 0.35 }) end)
			hit.MouseButton1Down:Connect(function() tween(scale, 0.12, { Scale = 0.96 }) end)
			hit.MouseButton1Up:Connect(function() tween(scale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back) end)
			hit.MouseButton1Click:Connect(function()
				local ok, err = pcall(opts.Callback or function() end)
				if not ok then
					warn("[DeadField] " .. tostring(err))
				end
			end)
		end

		function tab:CreateToggle(opts)
			local value = opts.CurrentValue == true
			local r = row(page, 44)
			new("TextLabel", {
				Size = UDim2.new(1, -90, 1, 0),
				Position = UDim2.fromOffset(16, 0),
				BackgroundTransparency = 1,
				Text = opts.Name or "Toggle",
				TextColor3 = Theme.Text,
				TextSize = 15,
				Font = Theme.Font,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = r,
			})
			local track = new("Frame", {
				Size = UDim2.fromOffset(50, 28),
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -14, 0.5, 0),
				BackgroundColor3 = value and Theme.Green or Theme.Track,
				BorderSizePixel = 0,
				Parent = r,
			})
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

			local function set(v, runCallback)
				value = v
				tween(track, 0.35, { BackgroundColor3 = v and Theme.Green or Theme.Track })
				tween(knob, 0.45, { Position = UDim2.new(0, v and 24 or 2, 0.5, 0) }, Enum.EasingStyle.Back)
				if runCallback and opts.Callback then
					local ok, err = pcall(opts.Callback, v)
					if not ok then warn("[DeadField] " .. tostring(err)) end
				end
			end

			local hit = new("TextButton", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				AutoButtonColor = false,
				Text = "",
				Parent = r,
			})
			hit.MouseEnter:Connect(function() tween(r, 0.3, { BackgroundTransparency = 0.2 }) end)
			hit.MouseLeave:Connect(function() tween(r, 0.3, { BackgroundTransparency = 0.35 }) end)
			hit.MouseButton1Click:Connect(function() set(not value, true) end)

			return {
				Set = function(_, v) set(v == true, true) end,
				Get = function() return value end,
			}
		end

		function tab:CreateSlider(opts)
			local min, max = opts.Range[1], opts.Range[2]
			local step = opts.Increment or 1
			local suffix = opts.Suffix or ""
			local value = math.clamp(opts.CurrentValue or min, min, max)

			local r = row(page, 60)
			new("TextLabel", {
				Size = UDim2.new(1, -100, 0, 20),
				Position = UDim2.fromOffset(16, 10),
				BackgroundTransparency = 1,
				Text = opts.Name or "Slider",
				TextColor3 = Theme.Text,
				TextSize = 15,
				Font = Theme.Font,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = r,
			})
			local valueLbl = new("TextLabel", {
				Size = UDim2.new(0, 84, 0, 20),
				Position = UDim2.new(1, -16, 0, 10),
				AnchorPoint = Vector2.new(1, 0),
				BackgroundTransparency = 1,
				Text = tostring(value) .. suffix,
				TextColor3 = Theme.SubText,
				TextSize = 13,
				Font = Theme.Font,
				TextXAlignment = Enum.TextXAlignment.Right,
				Parent = r,
			})
			local track = new("Frame", {
				Size = UDim2.new(1, -32, 0, 6),
				Position = UDim2.new(0, 16, 1, -18),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.8,
				BorderSizePixel = 0,
				Parent = r,
			})
			corner(track, 3)
			local fill = new("Frame", {
				Size = UDim2.new(0, 0, 1, 0),
				BackgroundColor3 = Theme.Accent,
				BorderSizePixel = 0,
				Parent = track,
			})
			corner(fill, 3)
			local knob = new("Frame", {
				Size = UDim2.fromOffset(18, 18),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0, 0, 0.5, 0),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				Parent = track,
			})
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
			render(false)

			local dragging = false
			local function setFromX(x)
				local alpha = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
				local raw = min + alpha * (max - min)
				local snapped = math.floor(raw / step + 0.5) * step
				local newVal = tonumber(string.format("%.3f", math.clamp(snapped, min, max)))
				if newVal ~= value then
					value = newVal
					render(true)
					if opts.Callback then
						local ok, err = pcall(opts.Callback, value)
						if not ok then warn("[DeadField] " .. tostring(err)) end
					end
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
					tween(knob, 0.2, { Size = UDim2.fromOffset(24, 24) }, Enum.EasingStyle.Back)
					setFromX(input.Position.X)
				end
			end)
			UserInputService.InputChanged:Connect(function(input)
				if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
					setFromX(input.Position.X)
				end
			end)
			UserInputService.InputEnded:Connect(function(input)
				if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
					dragging = false
					tween(knob, 0.3, { Size = UDim2.fromOffset(18, 18) }, Enum.EasingStyle.Back)
				end
			end)

			return {
				Set = function(_, v)
					value = math.clamp(v, min, max)
					render(true)
					if opts.Callback then pcall(opts.Callback, value) end
				end,
				Get = function() return value end,
			}
		end

		return tab
	end

	-- Запуск: загрузчик, затем показ окна
	if settings.Loader ~= false then
		task.spawn(function()
			runLoader(settings)
			setShown(true)
		end)
	else
		setShown(true)
	end

	return Window
end

return DeadField
