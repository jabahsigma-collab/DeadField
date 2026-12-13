local DeadField = loadstring(game:HttpGet("https://raw.githubusercontent.com/jabahsigma-collab/DeadField/refs/heads/main/DeadField.lua"))()

local Lighting = game:GetService("Lighting")

local Window = DeadField:CreateWindow({
	Name = "DeadField",
	LoadingTitle = "DeadField",
	LoadingSubtitle = "liquid glass interface",
	Size = Vector2.new(580, 400),   -- стартовый размер, его можно менять тянуть грипом справа снизу
	ToggleKey = "RightShift",       -- клавиша скрыть/показать
	Loader = true,                  -- анимированный загрузочный экран
	LoaderDuration = 2.4,           -- длительность загрузки в секундах
})

local Main = Window:CreateTab("Main")
local Settings = Window:CreateTab("Settings")

-- Вкладка Main
Main:CreateSection("Lighting")

local BrightnessSlider = Main:CreateSlider({
	Name = "Brightness",
	Range = { 0, 5 },
	Increment = 0.1,
	CurrentValue = Lighting.Brightness,
	Suffix = "",
	Callback = function(value)
		Lighting.Brightness = value
	end,
})

Main:CreateToggle({
	Name = "Fog",
	CurrentValue = false,
	Callback = function(on)
		Lighting.FogEnd = on and 300 or 100000
	end,
})

Main:CreateButton({
	Name = "Show notification",
	Callback = function()
		Window:Notify({
			Title = "Hello!",
			Content = "Кнопка работает",
			Duration = 3,
		})
	end,
})

-- Вкладка Settings
Settings:CreateSection("Info")

Settings:CreateLabel("Нажмите RightShift, чтобы скрыть окно. Тяните угол, чтобы изменить размер.")

Settings:CreateButton({
	Name = "Reset brightness",
	Callback = function()
		BrightnessSlider:Set(1)
	end,
})
