-- Quand on récupère l'argent de la machine à cash : son de caisse et gros « +X $ » qui saute à l'écran.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sons = require(Shared:WaitForChild("Sons"))
local joueur = Players.LocalPlayer
local evCash = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("CashRecupere")

local function formater(n)
	for _, palier in { { 1e15, "Qa" }, { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } } do
		if n >= palier[1] then
			return (string.format("%.2f", n / palier[1]):gsub("%.?0+$", "")) .. palier[2]
		end
	end
	return tostring(math.floor(n))
end

local ecran = Instance.new("ScreenGui")
ecran.Name = "CashRecupere"
ecran.ResetOnSpawn = false
ecran.IgnoreGuiInset = true
ecran.DisplayOrder = 25
ecran.Parent = joueur:WaitForChild("PlayerGui")

evCash.OnClientEvent:Connect(function(montant)
	Sons.jouer("Cash")
	local texte = Instance.new("TextLabel")
	texte.AnchorPoint = Vector2.new(0.5, 0.5)
	texte.Position = UDim2.fromScale(0.5, 0.42)
	texte.Size = UDim2.fromScale(0.5, 0.11)
	texte.BackgroundTransparency = 1
	texte.Font = Enum.Font.LuckiestGuy
	texte.TextScaled = true
	texte.Text = "+" .. formater(montant) .. " $"
	texte.TextColor3 = Color3.fromRGB(120, 255, 140)
	texte.Rotation = -6
	texte.Parent = ecran
	local trait = Instance.new("UIStroke")
	trait.Thickness = 5
	trait.Color = Color3.fromRGB(20, 90, 40)
	trait.Parent = texte
	local degrade = Instance.new("UIGradient")
	degrade.Color = ColorSequence.new(Color3.fromRGB(255, 255, 200), Color3.fromRGB(90, 230, 110))
	degrade.Rotation = 90
	degrade.Parent = texte
	local echelle = Instance.new("UIScale")
	echelle.Scale = 0.2
	echelle.Parent = texte
	TweenService:Create(echelle, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(texte, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 3 }):Play()
	task.delay(0.9, function()
		TweenService:Create(texte, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = UDim2.fromScale(0.5, 0.3), TextTransparency = 1 }):Play()
		TweenService:Create(trait, TweenInfo.new(0.6), { Transparency = 1 }):Play()
		task.delay(0.65, function()
			texte:Destroy()
		end)
	end)
end)
