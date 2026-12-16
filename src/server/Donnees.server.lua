-- Données des joueurs + classements au centre de la carte.
-- Sauvegarde l'argent, les œufs ouverts et le temps de jeu,
-- et affiche le top 10 mondial sur 3 grands panneaux.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")

local MISE_A_JOUR = 60 -- secondes entre deux mises à jour des classements
local TAILLE_TOP = 10

local sauvegarde = DataStoreService:GetDataStore("Joueurs_v1")

local CLASSEMENTS = {
	{ cle = "Argent", titre = "💰 TOP ARGENT", couleur = Color3.fromRGB(255, 200, 50), position = Vector3.new(-22, 11, -28) },
	{ cle = "Temps", titre = "⏱️ TOP TEMPS DE JEU", couleur = Color3.fromRGB(90, 190, 255), position = Vector3.new(0, 11, -34) },
	{ cle = "Oeufs", titre = "🥚 TOP ŒUFS OUVERTS", couleur = Color3.fromRGB(190, 120, 255), position = Vector3.new(22, 11, -28) },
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

local function creerPanneau(c)
	local panneau = Instance.new("Part")
	panneau.Name = c.cle
	panneau.Size = Vector3.new(16, 20, 1)
	panneau.CFrame = CFrame.lookAt(c.position, Vector3.new(0, c.position.Y, 0))
	panneau.Anchored = true
	panneau.Color = Color3.fromRGB(25, 25, 35)
	panneau.Material = Enum.Material.SmoothPlastic
	panneau.Parent = dossier

	local cadre = Instance.new("SelectionBox")
	cadre.Adornee = panneau
	cadre.Color3 = c.couleur
	cadre.LineThickness = 0.15
	cadre.Parent = panneau

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 0
	gui.Parent = panneau

	local titre = Instance.new("TextLabel")
	titre.Size = UDim2.new(1, 0, 0.12, 0)
	titre.BackgroundColor3 = c.couleur
	titre.Text = c.titre
	titre.TextColor3 = Color3.new(1, 1, 1)
	titre.TextStrokeTransparency = 0.3
	titre.Font = Enum.Font.FredokaOne
	titre.TextScaled = true
	titre.Parent = gui

	local liste = Instance.new("Frame")
	liste.Name = "Liste"
	liste.Position = UDim2.new(0.04, 0, 0.15, 0)
	liste.Size = UDim2.new(0.92, 0, 0.83, 0)
	liste.BackgroundTransparency = 1
	liste.Parent = gui

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0.01, 0)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = liste

	for rang = 1, TAILLE_TOP do
		local ligne = Instance.new("Frame")
		ligne.Name = "Ligne" .. rang
		ligne.LayoutOrder = rang
		ligne.Size = UDim2.new(1, 0, 0.09, 0)
		ligne.BackgroundColor3 = rang % 2 == 0 and Color3.fromRGB(40, 40, 55) or Color3.fromRGB(32, 32, 45)
		ligne.Parent = liste
		Instance.new("UICorner").Parent = ligne

		local function texte(nom, x, largeur, alignement)
			local t = Instance.new("TextLabel")
			t.Name = nom
			t.Position = UDim2.new(x, 0, 0.1, 0)
			t.Size = UDim2.new(largeur, 0, 0.8, 0)
			t.BackgroundTransparency = 1
			t.TextColor3 = Color3.new(1, 1, 1)
			t.Font = Enum.Font.GothamBold
			t.TextScaled = true
			t.TextXAlignment = alignement
			t.Text = ""
			t.Parent = ligne
			return t
		end
		local r = texte("Rang", 0.02, 0.12, Enum.TextXAlignment.Left)
		r.Text = "#" .. rang
		if rang <= 3 then
			r.TextColor3 = ({ Color3.fromRGB(255, 215, 0), Color3.fromRGB(200, 200, 210), Color3.fromRGB(205, 127, 50) })[rang]
		end
		texte("Nom", 0.16, 0.5, Enum.TextXAlignment.Left)
		texte("Valeur", 0.66, 0.32, Enum.TextXAlignment.Right).TextColor3 = c.couleur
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
			ligne.Nom.Text = nomDuJoueur(tonumber(entree.key))
			ligne.Valeur.Text = FORMATS[c.cle](entree.value)
		else
			ligne.Nom.Text = "—"
			ligne.Valeur.Text = ""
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
