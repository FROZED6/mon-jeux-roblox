-- Messages à l'écran (côté joueur) : TOUS les messages du jeu passent par ici,
-- pour qu'ils aient la même taille, le même style (texte simple avec un contour, sans fond)
-- et apparaissent au même endroit, au milieu de l'écran. Les anciens montent pour laisser la place.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Messages = {}

local ecran = nil
local affiches = {}
local MAX = 4

local function obtenirEcran()
	if ecran and ecran.Parent then
		return ecran
	end
	local joueur = Players.LocalPlayer
	ecran = Instance.new("ScreenGui")
	ecran.Name = "Messages"
	ecran.ResetOnSpawn = false
	ecran.IgnoreGuiInset = true
	ecran.DisplayOrder = 20
	ecran.Parent = joueur:WaitForChild("PlayerGui")
	return ecran
end

local function tween(objet, duree, props, style)
	local t = TweenService:Create(objet, TweenInfo.new(duree, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

-- afficher("Texte", couleur, duree)
function Messages.afficher(message, couleur, duree)
	local parent = obtenirEcran()
	for _, ancien in affiches do
		if ancien.Parent then
			tween(ancien, 0.2, { Position = ancien.Position - UDim2.fromScale(0, 0.055) })
		end
	end
	while #affiches >= MAX do
		local plusVieux = table.remove(affiches, 1)
		plusVieux:Destroy()
	end
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.4)
	t.Size = UDim2.fromScale(0.5, 0.048)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.LuckiestGuy
	t.TextScaled = true
	t.Text = message
	t.TextColor3 = couleur or Color3.fromRGB(255, 230, 120)
	t.ZIndex = 50
	local contour = Instance.new("UIStroke")
	contour.Thickness = 2.5
	contour.Color = Color3.fromRGB(25, 20, 35)
	contour.Parent = t
	t:GetPropertyChangedSignal("TextTransparency"):Connect(function()
		contour.Transparency = t.TextTransparency
	end)
	local limite = Instance.new("UITextSizeConstraint")
	limite.MaxTextSize = 34
	limite.Parent = t
	local echelle = Instance.new("UIScale")
	echelle.Scale = 0.6
	echelle.Parent = t
	t.Parent = parent
	table.insert(affiches, t)
	tween(echelle, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(duree or 3.2, function()
		if not t.Parent then
			return
		end
		tween(t, 0.4, { TextTransparency = 1 })
		task.wait(0.45)
		local i = table.find(affiches, t)
		if i then
			table.remove(affiches, i)
		end
		t:Destroy()
	end)
end

return Messages
