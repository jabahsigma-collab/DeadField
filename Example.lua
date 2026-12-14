--[[
    DeadField v3: пример со всеми функциями.
    Положи DeadField_v3 как ModuleScript "DeadField" в ReplicatedStorage
    или залей на GitHub и используй loadstring (см. строку ниже).
]]

-- local DeadField = require(game:GetService("ReplicatedStorage"):WaitForChild("DeadField"))
local DeadField = loadstring(game:HttpGet("ВСТАВЬ_RAW_ССЫЛКУ_НА_DeadField_v3"))()

local Lighting = game:GetService("Lighting")

-- ================= ОКНО =================
local Window = DeadField:CreateWindow({
	Name = "DeadField Demo",
	LoadingTitle = "DeadField",
	LoadingSubtitle = "liquid glass interface",
	Size = Vector2.new(580, 420),
	ToggleKey = "RightShift",       -- клавиша по умолчанию (можно поменять в Настройках)
	ConfigName = "DeadFieldDemo",   -- имя JSON-файла: DeadField/DeadFieldDemo.json
	ConfigurationSaving = true,     -- автосохранение значений флагов
	Loader = true,                  -- загрузочный экран
	LoaderDuration = 1.8,
	Mobile = nil,                   -- nil = определить автоматически (тач-экран)
	-- Sounds = false,              -- выключить все звуки
	-- Sounds = { Open = "rbxassetid://ВАШ_ID" }, -- свои звуки
})

-- ================= ВКЛАДКА "ГЛАВНАЯ" =================
-- Вкладка создаётся, если её ещё нет. Иконки: имя из Lucide или rbxassetid число.
local Main = Window:CreateTab("Главная", "house")

Main:CreateSection("Кнопки и уведомления")

Main:CreateButton({
	Name = "Показать уведомление",
	Icon = "bell",
	Callback = function()
		Window:Notify({ Title = "Привет!", Content = "Кнопка работает", Icon = "check", Duration = 3 })
	end,
})

Main:CreateLabel("Нажми RightShift, чтобы скрыть окно. Тяни угол, чтобы изменить размер.")

Main:CreateSection("Переключатели и слайдеры")

Main:CreateToggle({
	Name = "Туман",
	Flag = "Fog",                  -- значение сохраняется в конфиг и доступно как Window.Flags.Fog
	Icon = "cloud-fog",
	CurrentValue = false,
	Callback = function(value)
		Lighting.FogEnd = value and 300 or 100000
	end,
})

Main:CreateSlider({
	Name = "Яркость",
	Flag = "Brightness",
	Range = { 0, 5 },
	Increment = 0.1,
	CurrentValue = Lighting.Brightness,
	Suffix = "",
	Callback = function(value)
		Lighting.Brightness = value
	end,
})

Main:CreateSection("Текст и списки")

Main:CreateTextBox({
	Name = "Ник",
	Flag = "Nickname",
	Icon = "user",
	Placeholder = "Введи ник",
	CurrentValue = "",
	Callback = function(text)
		print("Ник:", text)
	end,
})

Main:CreateDropdown({
	Name = "Режим",
	Flag = "Mode",
	Icon = "gauge",
	Options = { "Обычный", "Быстрый", "Медленный" },
	CurrentOption = "Обычный",
	Callback = function(option)
		print("Режим:", option)
	end,
})

Main:CreateDropdown({
	Name = "Команды",
	Flag = "Teams",
	Icon = "users",
	Options = { "Красные", "Синие", "Зелёные", "Жёлтые" },
	MultipleOptions = true,        -- мульти-выбор
	CurrentOption = { "Красные" },
	Callback = function(options)
		print("Выбрано:", table.concat(options, ", "))
	end,
})

Main:CreateSection("Цвет и клавиши")

Main:CreateColorPicker({
	Name = "Цвет неба",
	Flag = "SkyColor",
	Icon = "palette",
	Color = Color3.fromRGB(120, 180, 255),
	Callback = function(color)
		print("Цвет:", color)
	end,
})

Main:CreateKeybind({
	Name = "Бег",
	Flag = "SprintKey",
	Icon = "footprints",
	CurrentKeybind = "LeftShift",
	Hold = true,                   -- true: callback(true) при зажатии, callback(false) при отпускании
	Callback = function(held)
		print("Бег:", held)
	end,
})

Main:CreateKeybind({
	Name = "Быстрый телепорт",
	Flag = "TeleportKey",
	CurrentKeybind = "F",
	Callback = function()
		print("Телепорт!")
	end,
})

-- ================= ЭЛЕМЕНТ В ДРУГОЙ ВКЛАДКЕ (через код) =================
-- Tab = "Фарм" создаст вкладку, если её нет
Window:CreateToggle({
	Name = "Авто-сбор",
	Flag = "AutoFarm",
	Tab = "Фарм",
	Icon = "bot",
	CurrentValue = false,
	Callback = function(value)
		print("Авто-сбор:", value)
	end,
})

Window:CreateSlider({
	Name = "Скорость фарма",
	Flag = "FarmSpeed",
	Tab = "Фарм",
	Range = { 1, 10 },
	Increment = 1,
	CurrentValue = 5,
	Callback = function(value)
		print("Скорость:", value)
	end,
})

-- ================= ЭЛЕМЕНТ БЕЗ Tab → попадёт в "Настройки" =================
Window:CreateSlider({
	Name = "Громкость эффектов",
	Flag = "Volume",
	Range = { 0, 100 },
	Increment = 1,
	CurrentValue = 50,
	Suffix = "%",
	Callback = function(value)
		print("Громкость:", value)
	end,
})

-- ================= УПРАВЛЕНИЕ ИЗ КОДА =================
-- Значения флагов всегда доступны через Window.Flags
task.delay(5, function()
	print("Туман сейчас:", Window.Flags.Fog)
	print("Ник сейчас:", Window.Flags.Nickname)
end)

-- Программно поменять тему и акцент
-- Window:SetTheme("Light")
-- Window:SetAccent("Фиолетовый")
