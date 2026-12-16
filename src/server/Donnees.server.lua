-- Données des joueurs + classements au centre de la carte.
-- Sauvegarde l'argent, les œufs ouverts et le temps de jeu,
-- et affiche le top 10 mondial sur 3 grands panneaux.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")

local MISE_A_JOUR = 60 -- secondes entre deux mises à jour des classements
local TAILLE_TOP = 10

local sauvegarde = DataStoreService:GetDataStore("Joueurs_v1")

local CLASSEMENTS = {
	{ cle = "Argent", titre = "TOP ARGENT", couleur = Color3.fromRGB(255, 200, 50), position = Vector3.new(-22, 12, -28) },
	{ cle = "Temps", titre = "TOP TEMPS DE JEU", couleur = Color3.fromRGB(90, 190, 255), position = Vector3.new(0, 12, -34) },
	{ cle = "Oeufs", titre = "TOP ŒUFS OUVERTS", couleur = Color3.fromRGB(190, 120, 255), position = Vector3.new(22, 12, -28) },
}

for _, c in CLASSEMENTS do
	c.store = DataStoreService:GetOrderedDataStore("Top_" .. c.cle .. "_v1")
end

-- ===== Format des nombres =====
local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi" }

local function formaterNombre(n)
	local i = 1
	while n >= 1000 and i < #SUFFIXES do
		n /= 1000
		i += 1
	end
	if i == 1 then
		return tostring(math.floor(n))
	end
	return string.format("%.1f%s", n, SUFFIXES[i])
end

local function formaterTemps(secondes)
	local heures = math.floor(secondes / 3600)
	local minutes = math.floor((secondes % 3600) / 60)
	if heures > 0 then
		return heures .. " h " .. minutes .. " min"
	end
	return minutes .. " min"
end

local FORMATS = { Argent = formaterNombre, Temps = formaterTemps, Oeufs = formaterNombre }

-- ===== Données des joueurs =====
local tempsDeJeu = {} -- [joueur] = secondes

local function chargerJoueur(joueur)
	local ok, donnees = pcall(function()
		return sauvegarde:GetAsync(tostring(joueur.UserId))
	end)
	if not ok then
		warn("Chargement impossible (active l'accès aux API dans Studio ?) :", donnees)
		donnees = nil
	end
	donnees = donnees or {}

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"

	local argent = Instance.new("NumberValue")
	argent.Name = "Argent"
	argent.Value = donnees.Argent or 0
	argent.Parent = stats

	local oeufs = Instance.new("IntValue")
	oeufs.Name = "Oeufs"
	oeufs.Value = donnees.Oeufs or 0
	oeufs.Parent = stats

	tempsDeJeu[joueur] = donnees.Temps or 0

	-- Inventaire des pets : un compteur par pet obtenu
	local inventaire = Instance.new("Folder")
	inventaire.Name = "Inventaire"
	for nom, nombre in donnees.Pets or {} do
		local compteur = Instance.new("IntValue")
		compteur.Name = nom
		compteur.Value = nombre
		compteur.Parent = inventaire
	end
	inventaire.Parent = joueur

	stats.Parent = joueur
end

local function sauverJoueur(joueur)
	local stats = joueur:FindFirstChild("leaderstats")
	if not stats or not tempsDeJeu[joueur] then
		return
	end
	local donnees = {
		Argent = stats.Argent.Value,
		Oeufs = stats.Oeufs.Value,
		Temps = tempsDeJeu[joueur],
		Pets = {},
	}
	local inventaire = joueur:FindFirstChild("Inventaire")
	if inventaire then
		for _, compteur in inventaire:GetChildren() do
			donnees.Pets[compteur.Name] = compteur.Value
		end
	end
	local ok, erreur = pcall(function()
		sauvegarde:SetAsync(tostring(joueur.UserId), donnees)
	end)
	if not ok then
		warn("Sauvegarde impossible :", erreur)
	end
	for _, c in CLASSEMENTS do
		pcall(function()
			c.store:SetAsync(tostring(joueur.UserId), math.floor(donnees[c.cle]))
		end)
	end
end

Players.PlayerAdded:Connect(chargerJoueur)
for _, joueur in Players:GetPlayers() do
	task.spawn(chargerJoueur, joueur)
end

Players.PlayerRemoving:Connect(function(joueur)
	sauverJoueur(joueur)
	tempsDeJeu[joueur] = nil
end)

game:BindToClose(function()
	for _, joueur in Players:GetPlayers() do
		sauverJoueur(joueur)
	end
end)

-- Compte le temps de jeu, seconde par seconde
task.spawn(function()
	while true do
		task.wait(1)
		for joueur, secondes in tempsDeJeu do
			tempsDeJeu[joueur] = secondes + 1
		end
	end
end)

-- ===== Panneaux de classement =====
local dossier = Instance.new("Folder")
dossier.Name = "Classements"
dossier.Parent = workspace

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
	ui("TextLabel", centre, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "★",
		Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = Color3.fromRGB(255, 250, 220) })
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

local function creerPanneau(c)
	local panneau = Instance.new("Part")
	panneau.Name = c.cle
	panneau.Size = Vector3.new(16, 21, 1)
	panneau.CFrame = CFrame.lookAt(c.position, Vector3.new(0, c.position.Y, 0))
	panneau.Anchored = true
	panneau.Color = Color3.fromRGB(22, 20, 32)
	panneau.Material = Enum.Material.SmoothPlastic
	panneau.Parent = dossier

	-- cadre lumineux autour du panneau
	for _, bord in {
		{ Vector3.new(16.6, 0.4, 1.3), CFrame.new(0, 10.6, 0) },
		{ Vector3.new(16.6, 0.4, 1.3), CFrame.new(0, -10.6, 0) },
		{ Vector3.new(0.4, 21.6, 1.3), CFrame.new(8.1, 0, 0) },
		{ Vector3.new(0.4, 21.6, 1.3), CFrame.new(-8.1, 0, 0) },
	} do
		local cadre = Instance.new("Part")
		cadre.Size = bord[1]
		cadre.CFrame = panneau.CFrame * bord[2]
		cadre.Anchored = true
		cadre.Material = Enum.Material.Neon
		cadre.Color = c.couleur
		cadre.Parent = panneau
	end
	local lumiere = Instance.new("SurfaceLight")
	lumiere.Face = Enum.NormalId.Front
	lumiere.Color = c.couleur
	lumiere.Brightness = 1.5
	lumiere.Range = 14
	lumiere.Parent = panneau

	local gui = ui("SurfaceGui", panneau, { Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 50, LightInfluence = 0 })
	local fond = ui("Frame", gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1) })
	degrade(fond, Color3.fromRGB(38, 34, 58), Color3.fromRGB(16, 14, 24))

	-- en-tête
	local entete = ui("Frame", fond, { Position = UDim2.fromScale(0.03, 0.02), Size = UDim2.fromScale(0.94, 0.13),
		BackgroundColor3 = Color3.new(1, 1, 1) })
	ui("UICorner", entete, { CornerRadius = UDim.new(0.25, 0) })
	degrade(entete, c.couleur:Lerp(Color3.new(1, 1, 1), 0.25), c.couleur:Lerp(Color3.new(0, 0, 0), 0.35))
	ui("UIStroke", entete, { Color = c.couleur:Lerp(Color3.new(1, 1, 1), 0.5), Thickness = 4 })

	local zoneIcone = ui("Frame", entete, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.03, 0.5),
		Size = UDim2.fromScale(0.85, 0.85), BackgroundTransparency = 1 })
	ui("UIAspectRatioConstraint", zoneIcone, { AspectRatio = 1 })
	ICONES[c.cle](zoneIcone, c.couleur)

	local titre = ui("TextLabel", entete, { Position = UDim2.fromScale(0.2, 0.08), Size = UDim2.fromScale(0.78, 0.84),
		BackgroundTransparency = 1, Text = c.titre, Font = Enum.Font.FredokaOne, TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left })
	ui("UIStroke", titre, { Thickness = 4, Color = c.couleur:Lerp(Color3.new(0, 0, 0), 0.6) })

	local liste = ui("Frame", fond, { Name = "Liste", Position = UDim2.fromScale(0.03, 0.17), Size = UDim2.fromScale(0.94, 0.81),
		BackgroundTransparency = 1 })
	ui("UIListLayout", liste, { Padding = UDim.new(0.012, 0), SortOrder = Enum.SortOrder.LayoutOrder })

	for rang = 1, TAILLE_TOP do
		local ligne = ui("Frame", liste, { Name = "Ligne" .. rang, LayoutOrder = rang, Size = UDim2.fromScale(1, 0.088),
			BackgroundColor3 = Color3.new(1, 1, 1) })
		ui("UICorner", ligne, { CornerRadius = UDim.new(0.3, 0) })
		if MEDAILLES[rang] then
			degrade(ligne, MEDAILLES[rang][2]:Lerp(Color3.fromRGB(30, 28, 45), 0.55), Color3.fromRGB(34, 32, 50), 0)
			ui("UIStroke", ligne, { Color = MEDAILLES[rang][1], Thickness = 2, Transparency = 0.3 })
		else
			degrade(ligne, Color3.fromRGB(48, 45, 68), Color3.fromRGB(34, 32, 50), 0)
		end

		-- médaille ou numéro
		local badge = ui("Frame", ligne, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.015, 0.5),
			Size = UDim2.fromScale(0.8, 0.8), BackgroundColor3 = Color3.fromRGB(70, 66, 95) })
		ui("UIAspectRatioConstraint", badge, { AspectRatio = 1 })
		rond(badge)
		if MEDAILLES[rang] then
			degrade(badge, MEDAILLES[rang][1], MEDAILLES[rang][2], 45)
			ui("UIStroke", badge, { Color = Color3.new(1, 1, 1), Thickness = 2, Transparency = 0.4 })
		end
		local numero = ui("TextLabel", badge, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = tostring(rang),
			Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = Color3.new(1, 1, 1) })
		ui("UIStroke", numero, { Thickness = 2 })

		-- photo du joueur
		local photo = ui("ImageLabel", ligne, { Name = "Photo", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.11, 0.5),
			Size = UDim2.fromScale(0.85, 0.85), BackgroundColor3 = Color3.fromRGB(25, 23, 36), Image = "" })
		ui("UIAspectRatioConstraint", photo, { AspectRatio = 1 })
		rond(photo)
		ui("UIStroke", photo, { Color = c.couleur, Thickness = 2 })

		local nom = ui("TextLabel", ligne, { Name = "Nom", Position = UDim2.fromScale(0.22, 0.15), Size = UDim2.fromScale(0.45, 0.7),
			BackgroundTransparency = 1, Text = "", Font = Enum.Font.GothamBold, TextScaled = true,
			TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left })
		ui("UITextSizeConstraint", nom, { MaxTextSize = 40 })
		local valeur = ui("TextLabel", ligne, { Name = "Valeur", Position = UDim2.fromScale(0.66, 0.15), Size = UDim2.fromScale(0.32, 0.7),
			BackgroundTransparency = 1, Text = "", Font = Enum.Font.FredokaOne, TextScaled = true,
			TextColor3 = c.couleur, TextXAlignment = Enum.TextXAlignment.Right })
		ui("UIStroke", valeur, { Thickness = 2, Color = Color3.fromRGB(15, 12, 22) })
		ui("UITextSizeConstraint", valeur, { MaxTextSize = 40 })
	end

	c.liste = liste
end

local nomsEnCache = {}
local function nomDuJoueur(userId)
	if not nomsEnCache[userId] then
		local ok, nom = pcall(Players.GetNameFromUserIdAsync, Players, userId)
		nomsEnCache[userId] = ok and nom or "???"
	end
	return nomsEnCache[userId]
end

local function rafraichir(c)
	local ok, pages = pcall(function()
		return c.store:GetSortedAsync(false, TAILLE_TOP)
	end)
	if not ok then
		return
	end
	local entrees = pages:GetCurrentPage()
	for rang = 1, TAILLE_TOP do
		local ligne = c.liste["Ligne" .. rang]
		local entree = entrees[rang]
		if entree then
			local userId = tonumber(entree.key)
			ligne.Nom.Text = nomDuJoueur(userId)
			ligne.Valeur.Text = FORMATS[c.cle](entree.value)
			ligne.Photo.Image = "rbxthumb://type=AvatarHeadShot&id=" .. userId .. "&w=150&h=150"
		else
			ligne.Nom.Text = "—"
			ligne.Valeur.Text = ""
			ligne.Photo.Image = ""
		end
	end
end

for _, c in CLASSEMENTS do
	creerPanneau(c)
end

while true do
	for _, joueur in Players:GetPlayers() do
		sauverJoueur(joueur)
	end
	for _, c in CLASSEMENTS do
		rafraichir(c)
	end
	task.wait(MISE_A_JOUR)
end
