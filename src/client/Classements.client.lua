-- Affichage des 3 classements (top 100) sur les panneaux du centre.
-- Chaque panneau se fait défiler avec la molette de la souris (ou le doigt sur mobile).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local joueur = Players.LocalPlayer
local playerGui = joueur:WaitForChild("PlayerGui")
local donneesTop = ReplicatedStorage:WaitForChild("Classements")
local panneaux = workspace:WaitForChild("Classements")

local HAUTEUR_LIGNE = 92 -- en pixels (le panneau fait 1000 x 1300 pixels)

local function ui(classe, parent, props)
	local objet = Instance.new(classe)
	if objet:IsA("GuiObject") then
		objet.BorderSizePixel = 0
	end
	for cle, valeur in props or {} do
		objet[cle] = valeur
	end
	objet.Parent = parent
	return objet
end

local function rond(objet)
	ui("UICorner", objet, { CornerRadius = UDim.new(1, 0) })
end

local function degrade(objet, haut, bas, rotation)
	return ui("UIGradient", objet, { Color = ColorSequence.new(haut, bas), Rotation = rotation or 90 })
end

-- Icônes dessinées avec des formes (provisoires, on les remplacera par de vraies images)
local ICONES = {}

function ICONES.Argent(parent, couleur)
	local piece = ui("Frame", parent, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = couleur })
	rond(piece)
	degrade(piece, Color3.fromRGB(255, 240, 150), Color3.fromRGB(220, 140, 20), 45)
	ui("UIStroke", piece, { Color = Color3.fromRGB(150, 90, 10), Thickness = 4 })
	local centre = ui("Frame", piece, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.68, 0.68), BackgroundColor3 = couleur })
	rond(centre)
	degrade(centre, Color3.fromRGB(230, 160, 30), Color3.fromRGB(255, 230, 120), 45)
	ui("TextLabel", centre, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "",
		Font = Enum.Font.LuckiestGuy, TextScaled = true, TextColor3 = Color3.fromRGB(255, 250, 220) })
end

function ICONES.Temps(parent, couleur)
	local cadran = ui("Frame", parent, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(240, 248, 255) })
	rond(cadran)
	ui("UIStroke", cadran, { Color = couleur, Thickness = 6 })
	for i = 0, 11 do
		local angle = math.rad(i * 30)
		ui("Frame", cadran, { AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5 + math.sin(angle) * 0.4, 0.5 - math.cos(angle) * 0.4),
			Size = UDim2.fromScale(0.06, 0.06), BackgroundColor3 = Color3.fromRGB(40, 60, 90) })
	end
	local function aiguille(longueur, epaisseur, rotation)
		local pivot = ui("Frame", cadran, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(longueur * 2, epaisseur), BackgroundTransparency = 1, Rotation = rotation })
		local trait = ui("Frame", pivot, { Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.5, 1),
			BackgroundColor3 = Color3.fromRGB(40, 60, 90) })
		ui("UICorner", trait, { CornerRadius = UDim.new(1, 0) })
	end
	aiguille(0.3, 0.07, -90)
	aiguille(0.38, 0.05, 20)
	local centre = ui("Frame", cadran, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.12, 0.12), BackgroundColor3 = couleur })
	rond(centre)
end

function ICONES.Oeufs(parent, couleur)
	local oeuf = ui("Frame", parent, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromScale(0.78, 1), BackgroundColor3 = Color3.new(1, 1, 1) })
	ui("UICorner", oeuf, { CornerRadius = UDim.new(0.5, 0) })
	degrade(oeuf, Color3.fromRGB(250, 240, 255), couleur, 60)
	ui("UIStroke", oeuf, { Color = couleur:Lerp(Color3.new(0, 0, 0), 0.4), Thickness = 4 })
	for _, tache in { { 0.3, 0.35, 0.18 }, { 0.65, 0.55, 0.22 }, { 0.38, 0.72, 0.14 } } do
		local point = ui("Frame", oeuf, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(tache[1], tache[2]),
			Size = UDim2.fromScale(tache[3], tache[3] * 0.8), BackgroundColor3 = couleur:Lerp(Color3.new(1, 1, 1), 0.3) })
		rond(point)
	end
	local reflet = ui("Frame", oeuf, { Position = UDim2.fromScale(0.2, 0.12), Size = UDim2.fromScale(0.16, 0.22),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.3 })
	rond(reflet)
end

local MEDAILLES = {
	{ Color3.fromRGB(255, 225, 90), Color3.fromRGB(210, 150, 20) },
	{ Color3.fromRGB(240, 240, 250), Color3.fromRGB(150, 155, 170) },
	{ Color3.fromRGB(240, 170, 110), Color3.fromRGB(160, 90, 40) },
}

local function creerLigne(liste, rang, couleur)
	local ligne = ui("Frame", liste, { Name = "Ligne" .. rang, LayoutOrder = rang, Size = UDim2.new(1, -14, 0, HAUTEUR_LIGNE),
		BackgroundColor3 = Color3.new(1, 1, 1) })
	ui("UICorner", ligne, { CornerRadius = UDim.new(0.3, 0) })
	if MEDAILLES[rang] then
		degrade(ligne, MEDAILLES[rang][2]:Lerp(Color3.fromRGB(30, 28, 45), 0.55), Color3.fromRGB(34, 32, 50), 0)
		ui("UIStroke", ligne, { Color = MEDAILLES[rang][1], Thickness = 2, Transparency = 0.3 })
	else
		degrade(ligne, Color3.fromRGB(48, 45, 68), Color3.fromRGB(34, 32, 50), 0)
	end

	local badge = ui("Frame", ligne, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.015, 0.5),
		Size = UDim2.fromScale(0.8, 0.8), BackgroundColor3 = Color3.fromRGB(70, 66, 95) })
	ui("UIAspectRatioConstraint", badge, { AspectRatio = 1 })
	rond(badge)
	if MEDAILLES[rang] then
		degrade(badge, MEDAILLES[rang][1], MEDAILLES[rang][2], 45)
		ui("UIStroke", badge, { Color = Color3.new(1, 1, 1), Thickness = 2, Transparency = 0.4 })
	end
	local numero = ui("TextLabel", badge, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = tostring(rang),
		Font = Enum.Font.LuckiestGuy, TextScaled = true, TextColor3 = Color3.new(1, 1, 1) })
	ui("UIStroke", numero, { Thickness = 2 })

	local photo = ui("ImageLabel", ligne, { Name = "Photo", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.11, 0.5),
		Size = UDim2.fromScale(0.85, 0.85), BackgroundColor3 = Color3.fromRGB(25, 23, 36), Image = "" })
	ui("UIAspectRatioConstraint", photo, { AspectRatio = 1 })
	rond(photo)
	ui("UIStroke", photo, { Color = couleur, Thickness = 2 })

	local nom = ui("TextLabel", ligne, { Name = "Nom", Position = UDim2.fromScale(0.22, 0.15), Size = UDim2.fromScale(0.45, 0.7),
		BackgroundTransparency = 1, Text = "", Font = Enum.Font.GothamBold, TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left })
	ui("UITextSizeConstraint", nom, { MaxTextSize = 40 })
	local valeur = ui("TextLabel", ligne, { Name = "Valeur", Position = UDim2.fromScale(0.66, 0.15), Size = UDim2.fromScale(0.32, 0.7),
		BackgroundTransparency = 1, Text = "", Font = Enum.Font.LuckiestGuy, TextScaled = true,
		TextColor3 = couleur, TextXAlignment = Enum.TextXAlignment.Right })
	ui("UIStroke", valeur, { Thickness = 2, Color = Color3.fromRGB(15, 12, 22) })
	ui("UITextSizeConstraint", valeur, { MaxTextSize = 40 })
	return ligne
end

local function creerAffichage(source)
	local cle = source.Name
	local titreTexte = source:GetAttribute("Titre")
	local couleur = source:GetAttribute("Couleur")
	local panneau = panneaux:WaitForChild(cle)

	local gui = ui("SurfaceGui", playerGui, { Name = "Classement" .. cle, Adornee = panneau, Face = Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 50 * 20 / math.max(1, panneau.Size.X), LightInfluence = 0, ResetOnSpawn = false,
		MaxDistance = 600 })
	local fond = ui("Frame", gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1) })
	degrade(fond, Color3.fromRGB(38, 34, 58), Color3.fromRGB(16, 14, 24))

	-- en-tête
	local entete = ui("Frame", fond, { Position = UDim2.fromScale(0.03, 0.02), Size = UDim2.fromScale(0.94, 0.13),
		BackgroundColor3 = Color3.new(1, 1, 1) })
	ui("UICorner", entete, { CornerRadius = UDim.new(0.25, 0) })
	degrade(entete, couleur:Lerp(Color3.new(1, 1, 1), 0.25), couleur:Lerp(Color3.new(0, 0, 0), 0.35))
	ui("UIStroke", entete, { Color = couleur:Lerp(Color3.new(1, 1, 1), 0.5), Thickness = 4 })
	local zoneIcone = ui("Frame", entete, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.03, 0.5),
		Size = UDim2.fromScale(0.85, 0.85), BackgroundTransparency = 1 })
	ui("UIAspectRatioConstraint", zoneIcone, { AspectRatio = 1 })
	ICONES[cle](zoneIcone, couleur)
	local titre = ui("TextLabel", entete, { Position = UDim2.fromScale(0.2, 0.08), Size = UDim2.fromScale(0.78, 0.84),
		BackgroundTransparency = 1, Text = titreTexte, Font = Enum.Font.LuckiestGuy, TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left })
	ui("UIStroke", titre, { Thickness = 4, Color = couleur:Lerp(Color3.new(0, 0, 0), 0.6) })

	-- liste qui défile
	local liste = ui("ScrollingFrame", fond, { Position = UDim2.fromScale(0.03, 0.17), Size = UDim2.fromScale(0.94, 0.75),
		BackgroundTransparency = 1, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 10, ScrollBarImageColor3 = couleur, ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.Always })
	ui("UIListLayout", liste, { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder })

	local aide = ui("TextLabel", fond, { Position = UDim2.fromScale(0.03, 0.93), Size = UDim2.fromScale(0.94, 0.05),
		BackgroundTransparency = 1, Text = "Molette pour défiler · mis à jour chaque minute", Font = Enum.Font.GothamMedium,
		TextScaled = true, TextColor3 = Color3.fromRGB(160, 155, 190) })

	local lignes = {}
	local function afficher()
		local ok, top = pcall(HttpService.JSONDecode, HttpService, source.Value)
		if not ok then
			return
		end
		for rang, entree in top do
			local ligne = lignes[rang] or creerLigne(liste, rang, couleur)
			lignes[rang] = ligne
			ligne.Visible = true
			ligne.Nom.Text = entree.nom
			ligne.Valeur.Text = entree.valeur
			ligne.Photo.Image = "rbxthumb://type=AvatarHeadShot&id=" .. entree.id .. "&w=150&h=150"
		end
		for rang = #top + 1, #lignes do
			lignes[rang].Visible = false
		end
		aide.Text = #top == 0 and "Personne pour le moment… à toi de jouer !" or "Molette pour défiler · mis à jour chaque minute"
	end
	afficher()
	source.Changed:Connect(afficher)
end

for _, source in donneesTop:GetChildren() do
	task.spawn(creerAffichage, source)
end
donneesTop.ChildAdded:Connect(creerAffichage)
