-- Construit le monde : grande prairie, forêts et montagnes autour,
-- place centrale avec la statue du pet le plus rare du serveur, et 8 bases de joueurs.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local RAYON_PLACE = 90
local RAYON_BASES = 300
local NOMBRE_BASES = 8
local TAILLE_BASE = 80
local RAYON_FORET = { 470, 640 }
local RAYON_MONTAGNES = { 700, 800 }
local TAILLE_CARTE = 1800

local GAIN_TRESOR = 1 -- argent produit à chaque fois
local DELAI_TRESOR = 2 -- secondes entre deux productions

local hasard = Random.new(2026) -- même carte à chaque fois
local terrain = workspace.Terrain

local carte = Instance.new("Folder")
carte.Name = "Carte"
carte.Parent = workspace

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for cle, valeur in props do
		if cle ~= "Parent" then
			p[cle] = valeur
		end
	end
	p.Parent = props.Parent or carte
	return p
end

local function cylindreDebout(hauteur, diametre, position)
	return CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(hauteur, diametre, diametre)
end

-- ===== Point d'apparition (créé en premier pour que personne ne tombe) =====
local spawn = Instance.new("SpawnLocation")
spawn.Anchored = true
spawn.Size = Vector3.new(10, 1, 10)
spawn.Position = Vector3.new(0, 0, 45)
spawn.Transparency = 1
spawn.Neutral = true
spawn.Duration = 0
spawn.Parent = carte
for _, objet in workspace:GetChildren() do
	if (objet:IsA("SpawnLocation") and objet ~= spawn) or objet.Name == "Baseplate" then
		objet:Destroy()
	end
end

-- ===== Ambiance =====
local atmosphere = Instance.new("Atmosphere")
atmosphere.Density = 0.3
atmosphere.Haze = 1.2
atmosphere.Color = Color3.fromRGB(200, 220, 255)
atmosphere.Decay = Color3.fromRGB(120, 150, 200)
atmosphere.Parent = Lighting
local bloom = Instance.new("BloomEffect")
bloom.Intensity = 0.4
bloom.Size = 30
bloom.Threshold = 1.5
bloom.Parent = Lighting
local rayons = Instance.new("SunRaysEffect")
rayons.Intensity = 0.06
rayons.Parent = Lighting
Lighting.ClockTime = 14.5

-- ===== Sol : de l'herbe partout =====
-- brins d'herbe 3 fois plus courts (0,7 par défaut)
pcall(function()
	terrain.GrassLength = 0.23
end)
terrain:FillBlock(CFrame.new(0, -6, 0), Vector3.new(TAILLE_CARTE, 12, TAILLE_CARTE), Enum.Material.Grass)

-- petites collines entre la forêt et les bases
for _ = 1, 26 do
	local angle = hasard:NextNumber() * math.pi * 2
	local distance = hasard:NextNumber(400, 560)
	local rayon = hasard:NextNumber(35, 70)
	terrain:FillBall(Vector3.new(math.sin(angle) * distance, -rayon * 0.65, math.cos(angle) * distance), rayon, Enum.Material.Grass)
end

-- montagnes tout autour de la carte
for i = 1, 70 do
	local angle = (i / 70) * math.pi * 2 + hasard:NextNumber(-0.03, 0.03)
	local distance = hasard:NextNumber(RAYON_MONTAGNES[1], RAYON_MONTAGNES[2])
	local rayon = hasard:NextNumber(90, 190)
	local centre = Vector3.new(math.sin(angle) * distance, -rayon * 0.3, math.cos(angle) * distance)
	terrain:FillBall(centre, rayon, Enum.Material.Rock)
	if rayon > 140 then
		terrain:FillBall(centre + Vector3.new(0, rayon * 0.55, 0), rayon * 0.5, Enum.Material.Snow)
	end
end

-- ===== Forêt =====
local foret = Instance.new("Folder")
foret.Name = "Foret"
foret.Parent = carte

local VERTS = { Color3.fromRGB(70, 150, 60), Color3.fromRGB(55, 130, 55), Color3.fromRGB(90, 165, 70), Color3.fromRGB(45, 115, 60) }

local function arbre(position)
	local taille = hasard:NextNumber(0.8, 1.6)
	local modele = Instance.new("Model")
	modele.Name = "Arbre"
	local hauteurTronc = 14 * taille
	local cf, size = cylindreDebout(hauteurTronc, 2.6 * taille, position + Vector3.new(0, hauteurTronc / 2 - 1, 0))
	part({ Name = "Tronc", CFrame = cf, Size = size, Material = Enum.Material.Wood, Color = Color3.fromRGB(110, 75, 45), Parent = modele })
	local vert = VERTS[hasard:NextInteger(1, #VERTS)]
	for _, couche in { { 0, 1 }, { 4.5, 0.75 }, { 8, 0.5 } } do
		local diametre = 14 * taille * couche[2]
		part({ Name = "Feuilles", Shape = Enum.PartType.Ball, Size = Vector3.new(diametre, diametre, diametre),
			Position = position + Vector3.new(hasard:NextNumber(-1, 1), hauteurTronc + couche[1] * taille, hasard:NextNumber(-1, 1)),
			Material = Enum.Material.Grass, Color = vert, CanCollide = false, Parent = modele })
	end
	modele.Parent = foret
end

for _ = 1, 320 do
	local angle = hasard:NextNumber() * math.pi * 2
	local distance = hasard:NextNumber(RAYON_FORET[1], RAYON_FORET[2])
	arbre(Vector3.new(math.sin(angle) * distance, 0, math.cos(angle) * distance))
end
-- quelques bosquets entre les bases
for i = 1, NOMBRE_BASES do
	local angle = (i - 0.5) / NOMBRE_BASES * math.pi * 2
	for _ = 1, 7 do
		local a = angle + hasard:NextNumber(-0.08, 0.08)
		local distance = RAYON_BASES + hasard:NextNumber(-50, 50)
		arbre(Vector3.new(math.sin(a) * distance, 0, math.cos(a) * distance))
	end
end

-- ===== Place centrale =====
local place = Instance.new("Model")
place.Name = "PlaceCentrale"
place.Parent = carte

local cf, size = cylindreDebout(0.6, RAYON_PLACE * 2, Vector3.new(0, 0.1, 0))
part({ Name = "Dalles", CFrame = cf, Size = size, Material = Enum.Material.Slate, Color = Color3.fromRGB(175, 170, 162), Parent = place })
cf, size = cylindreDebout(0.8, RAYON_PLACE * 2 + 6, Vector3.new(0, 0.05, 0))
part({ Name = "Bordure", CFrame = cf, Size = size, Material = Enum.Material.Marble, Color = Color3.fromRGB(240, 235, 225), Parent = place })
cf, size = cylindreDebout(0.7, 70, Vector3.new(0, 0.2, 0))
part({ Name = "Cercle", CFrame = cf, Size = size, Material = Enum.Material.Marble, Color = Color3.fromRGB(230, 225, 215), Parent = place })

-- lampadaires autour de la place
for i = 1, 12 do
	local angle = i / 12 * math.pi * 2
	local pos = Vector3.new(math.sin(angle) * (RAYON_PLACE - 4), 0, math.cos(angle) * (RAYON_PLACE - 4))
	cf, size = cylindreDebout(12, 1, pos + Vector3.new(0, 6, 0))
	part({ Name = "Poteau", CFrame = cf, Size = size, Material = Enum.Material.Metal, Color = Color3.fromRGB(50, 50, 60), Parent = place })
	local globe = part({ Name = "Lampe", Shape = Enum.PartType.Ball, Size = Vector3.new(2.5, 2.5, 2.5), Position = pos + Vector3.new(0, 12.5, 0),
		Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 230, 170), Parent = place })
	local l = Instance.new("PointLight")
	l.Color = Color3.fromRGB(255, 220, 160)
	l.Range = 24
	l.Parent = globe
end

-- ===== Statue : le pet le plus rare du serveur =====
local statue = Instance.new("Model")
statue.Name = "Statue"
statue.Parent = place

cf, size = cylindreDebout(3, 32, Vector3.new(0, 1.5, 0))
part({ Name = "Marche", CFrame = cf, Size = size, Material = Enum.Material.Marble, Color = Color3.fromRGB(235, 230, 220), Parent = statue })
cf, size = cylindreDebout(6, 22, Vector3.new(0, 6, 0))
local socle = part({ Name = "Socle", CFrame = cf, Size = size, Material = Enum.Material.Marble, Color = Color3.fromRGB(245, 242, 235), Parent = statue })
cf, size = cylindreDebout(0.6, 23, Vector3.new(0, 9, 0))
local anneau = part({ Name = "Anneau", CFrame = cf, Size = size, Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 200, 60), Parent = statue })

-- forme provisoire du pet (remplacée plus tard par le vrai modèle 3D)
local figure = Instance.new("Model")
figure.Name = "Pet"
figure.Parent = statue
local corps = part({ Name = "Corps", Shape = Enum.PartType.Ball, Size = Vector3.new(16, 16, 16), Position = Vector3.new(0, 17.5, 0),
	Material = Enum.Material.Metal, Reflectance = 0.25, Parent = figure })
local tete = part({ Name = "Tete", Shape = Enum.PartType.Ball, Size = Vector3.new(11, 11, 11), Position = Vector3.new(0, 28.5, 1.5),
	Material = Enum.Material.Metal, Reflectance = 0.25, Parent = figure })
local oreilles = {}
for _, x in { -3.5, 3.5 } do
	oreilles[#oreilles + 1] = part({ Name = "Oreille", Size = Vector3.new(2, 7, 2),
		CFrame = CFrame.new(x, 35.5, 1.5) * CFrame.Angles(0, 0, math.rad(-x * 5)), Material = Enum.Material.Metal, Reflectance = 0.25, Parent = figure })
end
local lueur = Instance.new("PointLight")
lueur.Range = 45
lueur.Brightness = 3
lueur.Parent = corps

local etiquette = Instance.new("BillboardGui")
etiquette.Size = UDim2.fromOffset(420, 150)
etiquette.StudsOffset = Vector3.new(0, 14, 0)
etiquette.MaxDistance = 250
etiquette.Parent = tete
local function ligneTexte(y, h, couleur)
	local t = Instance.new("TextLabel")
	t.Position = UDim2.fromScale(0, y)
	t.Size = UDim2.fromScale(1, h)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = couleur
	local trait = Instance.new("UIStroke")
	trait.Thickness = 3
	trait.Parent = t
	t.Parent = etiquette
	return t
end
local titreStatue = ligneTexte(0, 0.22, Color3.fromRGB(255, 230, 150))
titreStatue.Text = "👑 PET LE PLUS RARE DU SERVEUR 👑"
local nomStatue = ligneTexte(0.24, 0.36, Color3.new(1, 1, 1))
local rareteStatue = ligneTexte(0.6, 0.2, Color3.new(1, 1, 1))
local proprioStatue = ligneTexte(0.8, 0.2, Color3.fromRGB(220, 220, 230))

local function mettreAJourStatue()
	local meilleur, proprietaire = nil, nil
	for _, joueur in Players:GetPlayers() do
		local inventaire = joueur:FindFirstChild("Inventaire")
		if inventaire then
			for _, compteur in inventaire:GetChildren() do
				local pet = Config.PETS_PAR_NOM[compteur.Name]
				if pet and compteur.Value > 0 and Config.plusRare(pet, meilleur) then
					meilleur, proprietaire = pet, joueur
				end
			end
		end
	end

	local couleur = Color3.fromRGB(230, 230, 235)
	if meilleur then
		couleur = Config.RARETES[meilleur.rarete].couleur
		nomStatue.Text = meilleur.nom
		rareteStatue.Text = string.upper(meilleur.rarete)
		proprioStatue.Text = "à " .. proprietaire.DisplayName
	else
		nomStatue.Text = "???"
		rareteStatue.Text = "Ouvre un œuf pour apparaître ici !"
		proprioStatue.Text = ""
	end
	rareteStatue.TextColor3 = couleur
	for _, morceau in { corps, tete, oreilles[1], oreilles[2] } do
		TweenService:Create(morceau, TweenInfo.new(1), { Color = couleur }):Play()
	end
	TweenService:Create(anneau, TweenInfo.new(1), { Color = couleur }):Play()
	lueur.Color = couleur
end

-- la figure tourne doucement sur elle-même
task.spawn(function()
	local depart = {}
	for _, morceau in figure:GetChildren() do
		depart[morceau] = morceau.CFrame
	end
	local angle = 0
	while true do
		angle += math.rad(0.6)
		local rotation = CFrame.Angles(0, angle, 0)
		local flottement = math.sin(angle * 3) * 0.8
		for morceau, cframe in depart do
			morceau.CFrame = CFrame.new(0, flottement, 0) * rotation * cframe
		end
		task.wait(1 / 30)
	end
end)

task.spawn(function()
	while true do
		mettreAJourStatue()
		task.wait(3)
	end
end)

-- ===== Bases des joueurs =====
local bases = {}

local function creerPanneauNom(baseModel, cframe)
	local panneau = part({ Name = "Panneau", Size = Vector3.new(18, 5, 0.8), CFrame = cframe,
		Material = Enum.Material.Wood, Color = Color3.fromRGB(120, 80, 45), Parent = baseModel })
	for _, x in { -7, 7 } do
		part({ Name = "Pied", Size = Vector3.new(0.8, cframe.Position.Y, 0.8), CFrame = cframe * CFrame.new(x, -cframe.Position.Y / 2, 0.5),
			Material = Enum.Material.Wood, Color = Color3.fromRGB(100, 65, 35), Parent = baseModel })
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = panneau
	local texte = Instance.new("TextLabel")
	texte.Name = "Texte"
	texte.Size = UDim2.fromScale(1, 1)
	texte.BackgroundTransparency = 1
	texte.Text = "Base libre"
	texte.TextColor3 = Color3.new(1, 1, 1)
	texte.Font = Enum.Font.FredokaOne
	texte.TextScaled = true
	local trait = Instance.new("UIStroke")
	trait.Thickness = 3
	trait.Parent = texte
	texte.Parent = gui
	return texte
end

for i = 1, NOMBRE_BASES do
	local angle = (i - 1) / NOMBRE_BASES * math.pi * 2
	local centre = Vector3.new(math.sin(angle) * RAYON_BASES, 0, math.cos(angle) * RAYON_BASES)
	-- l'avant de la base regarde vers la place centrale
	local repere = CFrame.lookAt(centre, Vector3.new(0, 0, 0))

	local modele = Instance.new("Model")
	modele.Name = "Base" .. i
	modele.Parent = carte

	-- petite bordure de pierre qui délimite la base (ouverte devant)
	local demi = TAILLE_BASE / 2
	for _, bord in {
		{ Vector3.new(TAILLE_BASE + 2, 1.5, 2), CFrame.new(0, 0.75, demi) },
		{ Vector3.new(2, 1.5, TAILLE_BASE), CFrame.new(-demi, 0.75, 0) },
		{ Vector3.new(2, 1.5, TAILLE_BASE), CFrame.new(demi, 0.75, 0) },
		{ Vector3.new(TAILLE_BASE / 2 - 8, 1.5, 2), CFrame.new(-(demi / 2 + 4), 0.75, -demi) },
		{ Vector3.new(TAILLE_BASE / 2 - 8, 1.5, 2), CFrame.new(demi / 2 + 4, 0.75, -demi) },
	} do
		part({ Name = "Bordure", Size = bord[1], CFrame = repere * bord[2], Material = Enum.Material.Cobblestone,
			Color = Color3.fromRGB(160, 155, 150), Parent = modele })
	end

	-- 5 socles pour les pets trésors
	local socles = {}
	for s = -2, 2 do
		local position = (repere * CFrame.new(s * 13, 0, 18)).Position + Vector3.new(0, 1, 0)
		cf, size = cylindreDebout(2, 7, position)
		socles[#socles + 1] = part({ Name = "Socle", CFrame = cf, Size = size, Material = Enum.Material.Marble,
			Color = Color3.fromRGB(235, 230, 220), Parent = modele })
	end

	local texteNom = creerPanneauNom(modele, repere * CFrame.new(0, 9, -demi + 1) * CFrame.Angles(0, 0, 0))

	bases[i] = { modele = modele, socles = socles, texteNom = texteNom, proprietaire = nil, pets = {} }
end

-- ===== Pet trésor (forme provisoire) =====
local function afficherGain(partie, texte)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(90, 36)
	gui.StudsOffset = Vector3.new(0, 2.5, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 80
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = texte
	label.TextColor3 = Color3.fromRGB(255, 220, 60)
	label.TextStrokeTransparency = 0
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Parent = gui
	gui.Parent = partie
	TweenService:Create(gui, TweenInfo.new(1), { StudsOffset = Vector3.new(0, 5, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(1), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1, function()
		gui:Destroy()
	end)
end

local function poserPetTresor(base, socle, argent)
	local position = socle.Position + Vector3.new(0, 3, 0)
	local pet = part({ Name = "PetTresor", Shape = Enum.PartType.Ball, Size = Vector3.new(3, 3, 3), Position = position,
		Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(255, 240, 200), Parent = base.modele })
	TweenService:Create(pet, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Position = position + Vector3.new(0, 0.8, 0) }):Play()
	table.insert(base.pets, pet)

	task.spawn(function()
		while pet.Parent do
			task.wait(DELAI_TRESOR)
			if not pet.Parent then
				break
			end
			argent.Value += GAIN_TRESOR
			afficherGain(pet, "+" .. GAIN_TRESOR .. " $")
		end
	end)
end

-- ===== Attribution des bases =====
local function donnerBase(joueur)
	for _, base in bases do
		if base.proprietaire == nil then
			base.proprietaire = joueur
			base.texteNom.Text = "Base de " .. joueur.DisplayName
			joueur:SetAttribute("Base", base.modele.Name)
			local argent = joueur:WaitForChild("leaderstats"):WaitForChild("Argent")
			poserPetTresor(base, base.socles[3], argent)
			return
		end
	end
	warn("Plus de base libre pour", joueur.Name)
end

local function libererBase(joueur)
	for _, base in bases do
		if base.proprietaire == joueur then
			base.proprietaire = nil
			base.texteNom.Text = "Base libre"
			for _, pet in base.pets do
				pet:Destroy()
			end
			base.pets = {}
		end
	end
end

Players.PlayerAdded:Connect(donnerBase)
Players.PlayerRemoving:Connect(libererBase)
for _, joueur in Players:GetPlayers() do
	task.spawn(donnerBase, joueur)
end
