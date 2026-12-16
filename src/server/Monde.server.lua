-- Construit le monde : grande prairie, forêts, grosse montagne, lac,
-- place centrale en pierre avec la statue du pet le plus rare du serveur,
-- et 8 vraies bases de joueurs avec des améliorations à acheter.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local RAYON_PLACE = 90
local RAYON_BASES = 470
local NOMBRE_BASES = 8
local TAILLE_BASE = 240
local RAYON_FORET = { 680, 900 }
local RAYON_MONTAGNES = { 960, 1060 }
local TAILLE_CARTE = 2500
local LAC = Vector3.new(math.sin(math.rad(67.5)) * 790, 0, math.cos(math.rad(67.5)) * 790)
local RAYON_LAC = 80

-- Améliorations de base : chaque coin de fouille débloqué fait creuser un pet de plus
-- (les meilleurs pets du sac sont placés automatiquement)
local SOCLES = {
	{ prix = 0 },
	{ prix = 150 },
	{ prix = 1000 },
	{ prix = 6000 },
	{ prix = 30000 },
}
local FONTAINE = { prix = 100000, gain = 150 }
local DELAI_PRODUCTION = 2 -- secondes

local COULEURS_BASES = {
	Color3.fromRGB(230, 70, 70), Color3.fromRGB(70, 140, 240), Color3.fromRGB(80, 200, 100), Color3.fromRGB(250, 190, 50),
	Color3.fromRGB(170, 90, 230), Color3.fromRGB(250, 130, 40), Color3.fromRGB(60, 200, 200), Color3.fromRGB(240, 110, 180),
}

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

-- un cylindre posé debout : renvoie CFrame et Size
local function debout(hauteur, diametre, position)
	return CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(hauteur, diametre, diametre)
end

local function texteSurPart(partie, face, contenu, couleur)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = partie
	local t = Instance.new("TextLabel")
	t.Name = "Texte"
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = contenu
	t.TextColor3 = couleur or Color3.new(1, 1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	local trait = Instance.new("UIStroke")
	trait.Thickness = 3
	trait.Parent = t
	t.Parent = gui
	return t
end

-- ===== Point d'apparition (créé en premier pour que personne ne tombe) =====
local spawn = Instance.new("SpawnLocation")
spawn.Anchored = true
spawn.Size = Vector3.new(10, 1, 10)
spawn.Position = Vector3.new(0, 0, 60)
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
local rayonsSoleil = Instance.new("SunRaysEffect")
rayonsSoleil.Intensity = 0.06
rayonsSoleil.Parent = Lighting
Lighting.ClockTime = 14.5

-- ===== Sol : de l'herbe partout =====
-- Les brins d'herbe 3D sont désactivés dans Studio (Terrain > Decoration décoché) :
-- le sol est une belle herbe plate, partout pareille.
terrain:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(106, 168, 72))
terrain:SetMaterialColor(Enum.Material.LeafyGrass, Color3.fromRGB(90, 150, 60))
terrain:FillBlock(CFrame.new(0, -6, 0), Vector3.new(TAILLE_CARTE, 12, TAILLE_CARTE), Enum.Material.Grass)

-- petites collines
for _ = 1, 26 do
	local angle = hasard:NextNumber() * math.pi * 2
	local distance = hasard:NextNumber(680, 900)
	local position = Vector3.new(math.sin(angle) * distance, 0, math.cos(angle) * distance)
	if (position - LAC).Magnitude > RAYON_LAC + 60 then
		local rayon = hasard:NextNumber(35, 70)
		terrain:FillBall(position - Vector3.new(0, rayon * 0.65, 0), rayon, Enum.Material.LeafyGrass)
	end
end

-- montagnes tout autour
for i = 1, 90 do
	local angle = (i / 90) * math.pi * 2 + hasard:NextNumber(-0.03, 0.03)
	local distance = hasard:NextNumber(RAYON_MONTAGNES[1], RAYON_MONTAGNES[2])
	local rayon = hasard:NextNumber(90, 190)
	local centre = Vector3.new(math.sin(angle) * distance, -rayon * 0.3, math.cos(angle) * distance)
	terrain:FillBall(centre, rayon, Enum.Material.Rock)
	if rayon > 140 then
		terrain:FillBall(centre + Vector3.new(0, rayon * 0.55, 0), rayon * 0.5, Enum.Material.Snow)
	end
end

-- la grande montagne au nord, visible de partout
local SOMMET = Vector3.new(0, 0, -1180)
terrain:FillBall(SOMMET + Vector3.new(0, -60, 0), 330, Enum.Material.Rock)
terrain:FillBall(SOMMET + Vector3.new(0, 150, 40), 220, Enum.Material.Rock)
terrain:FillBall(SOMMET + Vector3.new(0, 290, 60), 120, Enum.Material.Snow)
terrain:FillBall(SOMMET + Vector3.new(-220, -40, 120), 200, Enum.Material.Rock)
terrain:FillBall(SOMMET + Vector3.new(230, -50, 100), 190, Enum.Material.Rock)
terrain:FillBall(SOMMET + Vector3.new(-220, 100, 120), 90, Enum.Material.Snow)
terrain:FillBall(SOMMET + Vector3.new(230, 90, 100), 85, Enum.Material.Snow)

-- un lac entre deux bases, avec une plage
terrain:FillCylinder(CFrame.new(LAC + Vector3.new(0, -2, 0)), 4, RAYON_LAC + 10, Enum.Material.Sand)
terrain:FillCylinder(CFrame.new(LAC + Vector3.new(0, -3, 0)), 6, RAYON_LAC, Enum.Material.Water)
terrain:FillCylinder(CFrame.new(LAC + Vector3.new(0, -9, 0)), 6, RAYON_LAC, Enum.Material.Sand)

-- ===== Arbres =====
local foret = Instance.new("Folder")
foret.Name = "Foret"
foret.Parent = carte

local FEUILLES = {
	Color3.fromRGB(70, 150, 60), Color3.fromRGB(55, 130, 55), Color3.fromRGB(95, 170, 70), Color3.fromRGB(45, 115, 60),
	Color3.fromRGB(120, 175, 70),
}

local function arbre(position, echelleFixe)
	local echelle = echelleFixe or hasard:NextNumber(0.9, 1.7)
	local modele = Instance.new("Model")
	modele.Name = "Arbre"
	local bois = Color3.fromRGB(105, 72, 45)

	-- tronc un peu penché, plus large en bas
	local hauteur = 13 * echelle
	local inclinaison = CFrame.Angles(math.rad(hasard:NextNumber(-4, 4)), 0, math.rad(hasard:NextNumber(-4, 4)))
	local base = CFrame.new(position) * inclinaison
	local cf, taille = debout(hauteur * 0.55, 3.2 * echelle, Vector3.zero)
	part({ Name = "Tronc", CFrame = base * CFrame.new(0, hauteur * 0.27, 0) * cf.Rotation, Size = taille,
		Material = Enum.Material.Wood, Color = bois, Parent = modele })
	cf, taille = debout(hauteur * 0.55, 2.3 * echelle, Vector3.zero)
	part({ Name = "Tronc", CFrame = base * CFrame.new(0, hauteur * 0.72, 0) * cf.Rotation, Size = taille,
		Material = Enum.Material.Wood, Color = bois, Parent = modele })
	local sommet = (base * CFrame.new(0, hauteur, 0)).Position

	-- branches
	for b = 1, 3 do
		local angle = b / 3 * math.pi * 2 + hasard:NextNumber(-0.4, 0.4)
		local longueur = 5 * echelle
		local depart = sommet - Vector3.new(0, 2.5 * echelle, 0)
		local bout = depart + Vector3.new(math.cos(angle) * longueur, 2.5 * echelle, math.sin(angle) * longueur)
		part({ Name = "Branche", Size = Vector3.new(0.9 * echelle, 0.9 * echelle, (bout - depart).Magnitude),
			CFrame = CFrame.lookAt((depart + bout) / 2, bout), Material = Enum.Material.Wood, Color = bois, Parent = modele })
	end

	-- feuillage en grappe de boules de tailles et de tons différents
	local teinte = FEUILLES[hasard:NextInteger(1, #FEUILLES)]
	for f = 1, 9 do
		local rayon = hasard:NextNumber(4, 6.5) * echelle
		local decalage = Vector3.new(hasard:NextNumber(-6, 6), hasard:NextNumber(-1.5, 5), hasard:NextNumber(-6, 6)) * echelle
		if f == 1 then
			decalage = Vector3.new(0, 2 * echelle, 0)
			rayon = 7.5 * echelle
		end
		local ton = teinte:Lerp(Color3.new(1, 1, 0.6), hasard:NextNumber(0, 0.15)):Lerp(Color3.new(0, 0.1, 0), hasard:NextNumber(0, 0.15))
		part({ Name = "Feuilles", Shape = Enum.PartType.Ball, Size = Vector3.new(rayon * 2, rayon * 2, rayon * 2),
			Position = sommet + decalage, Material = Enum.Material.Grass, Color = ton, CanCollide = false, CastShadow = f <= 3,
			Parent = modele })
	end
	modele.Parent = foret
end

local function buisson(position)
	local couleur = FEUILLES[hasard:NextInteger(1, #FEUILLES)]
	for _ = 1, 3 do
		local rayon = hasard:NextNumber(1.5, 2.8)
		part({ Name = "Buisson", Shape = Enum.PartType.Ball, Size = Vector3.new(rayon * 2, rayon * 1.6, rayon * 2),
			Position = position + Vector3.new(hasard:NextNumber(-2, 2), rayon * 0.5, hasard:NextNumber(-2, 2)),
			Material = Enum.Material.Grass, Color = couleur, CanCollide = false, Parent = foret })
	end
end

local function loinDuLac(position)
	return (position - LAC).Magnitude > RAYON_LAC + 15
end

for _ = 1, 520 do
	local angle = hasard:NextNumber() * math.pi * 2
	local distance = hasard:NextNumber(RAYON_FORET[1], RAYON_FORET[2])
	local position = Vector3.new(math.sin(angle) * distance, 0, math.cos(angle) * distance)
	if loinDuLac(position) then
		arbre(position)
	end
end
for _ = 1, 260 do
	local angle = hasard:NextNumber() * math.pi * 2
	local distance = hasard:NextNumber(140, 900)
	local position = Vector3.new(math.sin(angle) * distance, 0, math.cos(angle) * distance)
	local loinDesBases = true
	for i = 1, NOMBRE_BASES do
		local a = (i - 1) / NOMBRE_BASES * math.pi * 2
		if (position - Vector3.new(math.sin(a) * RAYON_BASES, 0, math.cos(a) * RAYON_BASES)).Magnitude < TAILLE_BASE * 0.8 then
			loinDesBases = false
		end
	end
	if loinDesBases and loinDuLac(position) then
		buisson(position)
	end
end
-- bosquets entre les bases
for i = 1, NOMBRE_BASES do
	local angle = (i - 0.5) / NOMBRE_BASES * math.pi * 2
	for _ = 1, 12 do
		local a = angle + hasard:NextNumber(-0.06, 0.06)
		local position = Vector3.new(math.sin(a), 0, math.cos(a)) * (RAYON_BASES + hasard:NextNumber(-20, 120))
		if loinDuLac(position) then
			arbre(position)
		end
	end
end

-- ===== Place centrale en pierre (cercles bien ronds) =====
local place = Instance.new("Model")
place.Name = "PlaceCentrale"
place.Parent = carte

local DALLES = {
	{ RAYON_PLACE + 5, Enum.Material.Brick, Color3.fromRGB(160, 100, 75) },
	{ RAYON_PLACE + 1, Enum.Material.Slate, Color3.fromRGB(110, 105, 100) },
	{ RAYON_PLACE, Enum.Material.Cobblestone, Color3.fromRGB(185, 180, 172) },
	{ 64, Enum.Material.Slate, Color3.fromRGB(120, 112, 105) },
	{ 62, Enum.Material.Cobblestone, Color3.fromRGB(200, 195, 186) },
	{ 34, Enum.Material.Brick, Color3.fromRGB(165, 105, 80) },
	{ 31, Enum.Material.Marble, Color3.fromRGB(235, 230, 220) },
}
for i, dalle in DALLES do
	local cfd, tailled = debout(0.6, dalle[1] * 2, Vector3.new(0, 0.1 + i * 0.03, 0))
	part({ Name = "Dalle", CFrame = cfd, Size = tailled, Material = dalle[2], Color = dalle[3], Parent = place })
end

-- jardinières rondes avec un petit arbre et des fleurs
local FLEURS = { Color3.fromRGB(255, 90, 120), Color3.fromRGB(255, 210, 60), Color3.fromRGB(180, 110, 255), Color3.fromRGB(255, 255, 255) }
for _, angleDeg in { 45, 135, 225, 315 } do
	local a = math.rad(angleDeg)
	local centreJ = Vector3.new(math.sin(a) * 48, 0, math.cos(a) * 48)
	local cfj, taillej = debout(2.4, 16, centreJ + Vector3.new(0, 1.2, 0))
	part({ Name = "Jardiniere", CFrame = cfj, Size = taillej, Material = Enum.Material.Brick, Color = Color3.fromRGB(165, 105, 80), Parent = place })
	cfj, taillej = debout(0.4, 14, centreJ + Vector3.new(0, 2.3, 0))
	part({ Name = "Terre", CFrame = cfj, Size = taillej, Material = Enum.Material.Grass, Color = Color3.fromRGB(90, 150, 60), Parent = place })
	for _ = 1, 14 do
		local r, b = hasard:NextNumber(2.5, 6.2), hasard:NextNumber() * math.pi * 2
		part({ Name = "Fleur", Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1),
			Position = centreJ + Vector3.new(math.cos(b) * r, 2.9, math.sin(b) * r), Material = Enum.Material.SmoothPlastic,
			Color = FLEURS[hasard:NextInteger(1, #FLEURS)], CanCollide = false, Parent = place })
	end
	arbre(centreJ + Vector3.new(0, 2.4, 0), 0.75)
end

-- bancs autour de la place
for i = 1, 8 do
	local a = math.rad(i * 45 + 22.5)
	local pos = Vector3.new(math.sin(a) * 76, 0, math.cos(a) * 76)
	local repereBanc = CFrame.lookAt(pos, Vector3.new(0, 0, 0))
	local bois = Color3.fromRGB(150, 100, 60)
	part({ Name = "Assise", Size = Vector3.new(9, 0.6, 2.6), CFrame = repereBanc * CFrame.new(0, 2, 0), Material = Enum.Material.Wood, Color = bois, Parent = place })
	part({ Name = "Dossier", Size = Vector3.new(9, 2.4, 0.5), CFrame = repereBanc * CFrame.new(0, 3.4, 1.2), Material = Enum.Material.Wood, Color = bois, Parent = place })
	for _, x in { -3.8, 3.8 } do
		part({ Name = "Pied", Size = Vector3.new(0.6, 2, 2.4), CFrame = repereBanc * CFrame.new(x, 1, 0), Material = Enum.Material.Metal,
			Color = Color3.fromRGB(50, 50, 55), Parent = place })
	end
end

-- ===== Statue : le pet le plus rare du serveur =====

local statue = Instance.new("Model")
statue.Name = "Statue"
statue.Parent = place

local cf, size = debout(2, 36, Vector3.new(0, 1, 0))
part({ Name = "Marche", CFrame = cf, Size = size, Material = Enum.Material.Marble, Color = Color3.fromRGB(225, 220, 210), Parent = statue })
cf, size = debout(2, 30, Vector3.new(0, 3, 0))
part({ Name = "Marche", CFrame = cf, Size = size, Material = Enum.Material.Marble, Color = Color3.fromRGB(235, 230, 220), Parent = statue })
cf, size = debout(6, 22, Vector3.new(0, 7, 0))
part({ Name = "Socle", CFrame = cf, Size = size, Material = Enum.Material.Marble, Color = Color3.fromRGB(245, 242, 235), Parent = statue })
cf, size = debout(0.6, 23, Vector3.new(0, 10, 0))
local anneau = part({ Name = "Anneau", CFrame = cf, Size = size, Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 200, 60), Parent = statue })

-- forme provisoire du pet (remplacée plus tard par le vrai modèle 3D)
local figure = Instance.new("Model")
figure.Name = "Pet"
figure.Parent = statue
local corps = part({ Name = "Corps", Shape = Enum.PartType.Ball, Size = Vector3.new(16, 16, 16), Position = Vector3.new(0, 18.5, 0),
	Material = Enum.Material.Metal, Reflectance = 0.25, Parent = figure })
local tete = part({ Name = "Tete", Shape = Enum.PartType.Ball, Size = Vector3.new(11, 11, 11), Position = Vector3.new(0, 29.5, 1.5),
	Material = Enum.Material.Metal, Reflectance = 0.25, Parent = figure })
local oreilles = {}
for _, x in { -3.5, 3.5 } do
	oreilles[#oreilles + 1] = part({ Name = "Oreille", Size = Vector3.new(2, 7, 2),
		CFrame = CFrame.new(x, 36.5, 1.5) * CFrame.Angles(0, 0, math.rad(-x * 5)), Material = Enum.Material.Metal, Reflectance = 0.25, Parent = figure })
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

local function etiquetteFlottante(partie, decalage)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(160, 60)
	gui.StudsOffset = decalage
	gui.MaxDistance = 60
	gui.Parent = partie
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	local trait = Instance.new("UIStroke")
	trait.Thickness = 2.5
	trait.Parent = t
	t.Parent = gui
	return t, gui
end

local function construireBase(i)
	local angle = (i - 1) / NOMBRE_BASES * math.pi * 2
	local centre = Vector3.new(math.sin(angle) * RAYON_BASES, 0, math.cos(angle) * RAYON_BASES)
	local repere = CFrame.lookAt(centre, Vector3.new(0, 0, 0)) -- l'avant regarde la place centrale
	local couleur = COULEURS_BASES[i]
	local demi = TAILLE_BASE / 2

	local modele = Instance.new("Model")
	modele.Name = "Base" .. i
	modele.Parent = carte

	-- sol en planches avec une bordure de pierre
	part({ Name = "Bordure", Size = Vector3.new(TAILLE_BASE + 4, 1, TAILLE_BASE + 4), CFrame = repere * CFrame.new(0, 0.3, 0),
		Material = Enum.Material.Cobblestone, Color = Color3.fromRGB(150, 145, 140), Parent = modele })
	part({ Name = "Sol", Size = Vector3.new(TAILLE_BASE, 1, TAILLE_BASE), CFrame = repere * CFrame.new(0, 0.5, 0),
		Material = Enum.Material.Grass, Color = Color3.fromRGB(120, 185, 80), Parent = modele })
	-- allée en pierre de l'entrée jusqu'aux socles, et allée des socles
	part({ Name = "Allee", Size = Vector3.new(16, 0.2, TAILLE_BASE * 0.78), CFrame = repere * CFrame.new(0, 1.05, -TAILLE_BASE * 0.11),
		Material = Enum.Material.Cobblestone, Color = Color3.fromRGB(175, 170, 160), Parent = modele })
	part({ Name = "Allee", Size = Vector3.new(TAILLE_BASE * 0.62, 0.2, 16), CFrame = repere * CFrame.new(0, 1.06, TAILLE_BASE * 0.29 - 12),
		Material = Enum.Material.Cobblestone, Color = Color3.fromRGB(175, 170, 160), Parent = modele })
	-- tapis à la couleur du joueur devant l'entrée
	part({ Name = "Tapis", Size = Vector3.new(16, 0.2, 30), CFrame = repere * CFrame.new(0, 1.2, -demi + 16),
		Material = Enum.Material.Fabric, Color = couleur, Parent = modele })
	-- arbres dans les coins de la base
	for _, coin in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		arbre((repere * CFrame.new(coin[1] * (demi - 18), 1, coin[2] * (demi - 18))).Position)
	end

	-- barrière tout autour (ouverte devant)
	local blanc = Color3.fromRGB(245, 240, 230)
	local function barriere(depart, fin)
		local longueur = (fin - depart).Magnitude
		local nombre = math.max(1, math.floor(longueur / 10))
		for p = 0, nombre do
			local pos = depart:Lerp(fin, p / nombre)
			part({ Name = "Poteau", Size = Vector3.new(1, 5, 1), CFrame = repere * CFrame.new(pos + Vector3.new(0, 3.5, 0)),
				Material = Enum.Material.Wood, Color = blanc, Parent = modele })
		end
		for _, h in { 2.6, 4.6 } do
			part({ Name = "Planche", Size = Vector3.new(0.5, 0.7, longueur),
				CFrame = repere * CFrame.lookAt((depart + fin) / 2 + Vector3.new(0, h, 0), fin + Vector3.new(0, h, 0)),
				Material = Enum.Material.Wood, Color = blanc, Parent = modele })
		end
	end
	barriere(Vector3.new(-demi, 0, demi), Vector3.new(demi, 0, demi))
	barriere(Vector3.new(-demi, 0, -demi), Vector3.new(-demi, 0, demi))
	barriere(Vector3.new(demi, 0, -demi), Vector3.new(demi, 0, demi))
	barriere(Vector3.new(-demi, 0, -demi), Vector3.new(-14, 0, -demi))
	barriere(Vector3.new(14, 0, -demi), Vector3.new(demi, 0, -demi))

	-- portail d'entrée avec le nom du joueur
	for _, x in { -14, 14 } do
		part({ Name = "Pilier", Size = Vector3.new(4, 18, 4), CFrame = repere * CFrame.new(x, 9.5, -demi),
			Material = Enum.Material.Cobblestone, Color = Color3.fromRGB(140, 135, 130), Parent = modele })
		part({ Name = "Chapeau", Size = Vector3.new(4.8, 1.2, 4.8), CFrame = repere * CFrame.new(x, 19, -demi),
			Material = Enum.Material.Slate, Color = Color3.fromRGB(90, 85, 80), Parent = modele })
		local drapeau = part({ Name = "Drapeau", Size = Vector3.new(0.2, 5, 3.5), CFrame = repere * CFrame.new(x, 13, -demi - 2.3),
			Material = Enum.Material.Fabric, Color = couleur, Parent = modele })
		drapeau.CFrame = drapeau.CFrame * CFrame.Angles(0, math.rad(90), 0)
	end
	local enseigne = part({ Name = "Enseigne", Size = Vector3.new(28, 5.5, 1), CFrame = repere * CFrame.new(0, 16.5, -demi),
		Material = Enum.Material.Wood, Color = Color3.fromRGB(110, 75, 45), Parent = modele })
	local texteNom = texteSurPart(enseigne, Enum.NormalId.Front, "Base libre")
	texteSurPart(enseigne, Enum.NormalId.Back, "")

	-- point d'arrivée (pour le bouton « Ma base »)
	part({ Name = "Arrivee", Size = Vector3.new(4, 1, 4), CFrame = repere * CFrame.new(0, 1.2, -demi + 12),
		Transparency = 1, CanCollide = false, Parent = modele })

	-- socles des pets trésors au fond de la base
	local socles = {}
	for s = 1, #SOCLES do
		local position = (repere * CFrame.new((s - 3) * 28, 0, TAILLE_BASE * 0.29)).Position
		local cfs, tailles = debout(2.5, 8, position + Vector3.new(0, 2.2, 0))
		local socle = part({ Name = "Socle" .. s, CFrame = cfs, Size = tailles, Material = Enum.Material.Marble,
			Color = Color3.fromRGB(235, 230, 220), Parent = modele })
		local cfa, taillea = debout(0.3, 8.4, position + Vector3.new(0, 3.5, 0))
		local lisere = part({ Name = "Lisere", CFrame = cfa, Size = taillea, Material = Enum.Material.Neon,
			Color = Color3.fromRGB(120, 120, 130), Parent = modele })
		local etiquetteSocle = etiquetteFlottante(socle, Vector3.new(0, 4, 0))
		local bouton = Instance.new("ProximityPrompt")
		bouton.ActionText = "Débloquer"
		bouton.ObjectText = "Coin de fouille " .. s .. " (" .. SOCLES[s].prix .. " $)"
		bouton.HoldDuration = 0.4
		bouton.MaxActivationDistance = 10
		bouton.Enabled = false
		bouton.Parent = socle
		socles[s] = { partie = socle, lisere = lisere, etiquette = etiquetteSocle, bouton = bouton, pet = nil }
	end

	-- emplacement de la fontaine (grosse amélioration) au milieu de la base
	local centreFontaine = (repere * CFrame.new(0, 0, -10)).Position
	local cff, taillef = debout(0.4, 18, centreFontaine + Vector3.new(0, 1.2, 0))
	local emplacement = part({ Name = "EmplacementFontaine", CFrame = cff, Size = taillef, Material = Enum.Material.Neon,
		Color = Color3.fromRGB(255, 220, 90), Transparency = 0.6, CanCollide = false, Parent = modele })
	local texteFontaine = etiquetteFlottante(emplacement, Vector3.new(0, 4, 0))
	local boutonFontaine = Instance.new("ProximityPrompt")
	boutonFontaine.ActionText = "Construire"
	boutonFontaine.ObjectText = "Fontaine à pièces (" .. FONTAINE.prix .. " $)"
	boutonFontaine.HoldDuration = 0.6
	boutonFontaine.MaxActivationDistance = 12
	boutonFontaine.Enabled = false
	boutonFontaine.Parent = emplacement

	return {
		modele = modele, couleur = couleur, socles = socles, texteNom = texteNom, proprietaire = nil,
		emplacement = emplacement, texteFontaine = texteFontaine, boutonFontaine = boutonFontaine,
		centreFontaine = centreFontaine, fontaine = nil, connexions = {},
	}
end

for i = 1, NOMBRE_BASES do
	bases[i] = construireBase(i)
end

-- ===== Production d'argent =====
local function afficherGain(partie, texte)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(110, 40)
	gui.StudsOffset = Vector3.new(0, 3, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 70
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
	TweenService:Create(gui, TweenInfo.new(1), { StudsOffset = Vector3.new(0, 6, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(1), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1, function()
		gui:Destroy()
	end)
end

local function producteur(objet, gain, argent)
	task.spawn(function()
		while objet.Parent do
			task.wait(DELAI_PRODUCTION)
			if not objet.Parent then
				break
			end
			argent.Value += gain
			afficherGain(objet, "+" .. gain .. " $")
		end
	end)
end

-- ----- Fouille -----
local function meilleursPets(joueur)
	local liste = {}
	local inventaire = joueur:FindFirstChild("Inventaire")
	if inventaire then
		for _, compteur in inventaire:GetChildren() do
			local pet = Config.PETS_PAR_NOM[compteur.Name]
			if pet then
				for _ = 1, compteur.Value do
					table.insert(liste, pet)
				end
			end
		end
	end
	table.sort(liste, function(a, b)
		return Config.plusRare(a, b)
	end)
	return liste
end

local function trouvaille(partie, tresor, valeur, geode)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(200, 56)
	gui.StudsOffset = Vector3.new(0, 3, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 90
	local nom = Instance.new("TextLabel")
	nom.Size = UDim2.fromScale(1, 0.55)
	nom.BackgroundTransparency = 1
	nom.Font = Enum.Font.FredokaOne
	nom.TextScaled = true
	nom.Text = geode and ("💎 " .. Config.OEUFS[geode].nom .. " !") or tresor.nom
	nom.TextColor3 = geode and Config.OEUFS[geode].couleur:Lerp(Color3.new(1, 1, 1), 0.3) or tresor.couleur
	nom.TextStrokeTransparency = 0
	nom.Parent = gui
	local prix = nom:Clone()
	prix.Position = UDim2.fromScale(0, 0.55)
	prix.Size = UDim2.fromScale(1, 0.45)
	prix.Text = "+" .. valeur .. " $"
	prix.TextColor3 = Color3.fromRGB(255, 220, 60)
	prix.Parent = gui
	gui.Parent = partie
	TweenService:Create(gui, TweenInfo.new(1.4), { StudsOffset = Vector3.new(0, 8, 0) }):Play()
	TweenService:Create(nom, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	TweenService:Create(prix, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1.4, function()
		gui:Destroy()
	end)
end

local function activerSocle(base, s, argent)
	local socle = base.socles[s]
	if socle.trou then
		return
	end
	socle.bouton.Enabled = false
	socle.lisere.Color = base.couleur
	socle.partie.Transparency = 1
	socle.lisere.Transparency = 1

	-- un coin de terre retournée avec un petit tas
	local centre = socle.partie.Position - Vector3.new(0, 1.2, 0)
	local cft, taillet = debout(0.3, 12, centre + Vector3.new(0, 0.1, 0))
	socle.trou = part({ Name = "CoinFouille", CFrame = cft, Size = taillet, Material = Enum.Material.Ground,
		Color = Color3.fromRGB(110, 80, 55), Parent = base.modele })
	part({ Name = "Tas", Shape = Enum.PartType.Ball, Size = Vector3.new(4, 2, 4), Position = centre + Vector3.new(3.5, 0.6, 2),
		Material = Enum.Material.Ground, Color = Color3.fromRGB(95, 68, 45), CanCollide = false, Parent = socle.trou })

	-- le pet (forme provisoire, remplacée plus tard par le vrai modèle 3D)
	local position = centre + Vector3.new(0, 2, 0)
	local pet = part({ Name = "Pet", Shape = Enum.PartType.Ball, Size = Vector3.new(3.2, 3.2, 3.2), Position = position,
		Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(200, 200, 200), CanCollide = false, Parent = socle.trou })
	local poussiere = Instance.new("ParticleEmitter")
	poussiere.Color = ColorSequence.new(Color3.fromRGB(120, 90, 60))
	poussiere.Size = NumberSequence.new(0.6, 0)
	poussiere.Lifetime = NumberRange.new(0.4, 0.7)
	poussiere.Speed = NumberRange.new(6, 10)
	poussiere.SpreadAngle = Vector2.new(50, 50)
	poussiere.EmissionDirection = Enum.NormalId.Top
	poussiere.Rate = 0
	poussiere.Parent = pet
	socle.pet = pet
	socle.poussiere = poussiere
	socle.positionPet = position
end

-- boucle de fouille d'une base
local function lancerFouille(base, joueur, argent)
	task.spawn(function()
		while base.proprietaire == joueur do
			local pets = meilleursPets(joueur)
			for s, socle in base.socles do
				if socle.pet then
					local pet = pets[s]
					if pet then
						local infos = Config.RARETES[pet.rarete]
						socle.pet.Transparency = 0
						socle.pet.Color = infos.couleur
						socle.etiquette.Text = pet.nom
						socle.etiquette.TextColor3 = infos.couleur
						task.spawn(function()
							-- petits coups de pelle : le pet saute et projette de la terre
							for _ = 1, 3 do
								TweenService:Create(socle.pet, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true),
									{ Position = socle.positionPet + Vector3.new(0, 1.4, 0) }):Play()
								socle.poussiere:Emit(6)
								task.wait(0.32)
							end
							if base.proprietaire ~= joueur then
								return
							end
							local tresor, valeur, geode = Config.fouiller(infos.force)
							argent.Value += valeur
							if geode then
								local geodes = joueur:FindFirstChild("Geodes")
								if geodes then
									local compteur = geodes:FindFirstChild(geode)
									if not compteur then
										compteur = Instance.new("IntValue")
										compteur.Name = geode
										compteur.Parent = geodes
									end
									compteur.Value += 1
								end
							end
							trouvaille(socle.pet, tresor, valeur, geode)
						end)
					else
						socle.pet.Transparency = 0.7
						socle.etiquette.Text = "Aucun pet"
						socle.etiquette.TextColor3 = Color3.fromRGB(200, 200, 200)
					end
				end
			end
			task.wait(Config.DELAI_FOUILLE)
		end
	end)
end

local function construireFontaine(base, argent)
	if base.fontaine then
		return
	end
	base.boutonFontaine.Enabled = false
	base.emplacement.Transparency = 1
	base.texteFontaine.Text = "+" .. FONTAINE.gain .. " $ / " .. DELAI_PRODUCTION .. " s"
	local modele = Instance.new("Model")
	modele.Name = "Fontaine"
	modele.Parent = base.modele
	local c = base.centreFontaine
	local cf1, t1 = debout(2.5, 16, c + Vector3.new(0, 2.2, 0))
	part({ Name = "Bassin", CFrame = cf1, Size = t1, Material = Enum.Material.Marble, Color = Color3.fromRGB(235, 230, 220), Parent = modele })
	local cf2, t2 = debout(0.4, 14, c + Vector3.new(0, 3.3, 0))
	part({ Name = "Eau", CFrame = cf2, Size = t2, Material = Enum.Material.Glass, Color = Color3.fromRGB(90, 180, 255), Transparency = 0.3, Parent = modele })
	local cf3, t3 = debout(7, 2.5, c + Vector3.new(0, 6.5, 0))
	part({ Name = "Colonne", CFrame = cf3, Size = t3, Material = Enum.Material.Marble, Color = Color3.fromRGB(240, 235, 225), Parent = modele })
	local piece = part({ Name = "Piece", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 5, 5),
		CFrame = CFrame.new(c + Vector3.new(0, 12, 0)), Material = Enum.Material.Metal, Color = Color3.fromRGB(255, 205, 60),
		Reflectance = 0.3, Parent = modele })
	TweenService:Create(piece, TweenInfo.new(3, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
		{ CFrame = piece.CFrame * CFrame.Angles(0, math.rad(180), 0) }):Play()
	local eclat = Instance.new("Sparkles")
	eclat.SparkleColor = Color3.fromRGB(255, 220, 90)
	eclat.Parent = piece
	base.fontaine = modele
	producteur(piece, FONTAINE.gain, argent)
end

-- ===== Attribution des bases =====
local function donnerBase(joueur)
	local stats = joueur:WaitForChild("leaderstats")
	local argent = stats:WaitForChild("Argent")
	local ameliorations = joueur:WaitForChild("Ameliorations")
	local nombreSocles = ameliorations:WaitForChild("Socles")
	local aFontaine = ameliorations:WaitForChild("Fontaine")

	for _, base in bases do
		if base.proprietaire == nil then
			base.proprietaire = joueur
			base.texteNom.Text = "Base de " .. joueur.DisplayName
			joueur:SetAttribute("Base", base.modele.Name)

			local function rafraichir()
				for s = 1, #SOCLES do
					local socle = base.socles[s]
					if s <= nombreSocles.Value then
						activerSocle(base, s, argent)
					elseif s == nombreSocles.Value + 1 then
						socle.bouton.Enabled = true
						socle.etiquette.Text = "🔒 " .. SOCLES[s].prix .. " $"
					else
						socle.bouton.Enabled = false
						socle.etiquette.Text = "🔒"
					end
				end
				if aFontaine.Value then
					construireFontaine(base, argent)
				else
					base.boutonFontaine.Enabled = nombreSocles.Value >= #SOCLES
					base.texteFontaine.Text = nombreSocles.Value >= #SOCLES and ("Fontaine : " .. FONTAINE.prix .. " $")
						or "Fontaine 🔒 (débloque les 5 coins de fouille)"
				end
			end

			local function acheter(prix, appliquer)
				if argent.Value < prix then
					return false
				end
				argent.Value -= prix
				appliquer()
				return true
			end

			for s = 2, #SOCLES do
				table.insert(base.connexions, base.socles[s].bouton.Triggered:Connect(function(qui)
					if qui == joueur and s == nombreSocles.Value + 1 then
						acheter(SOCLES[s].prix, function()
							nombreSocles.Value = s
						end)
					end
				end))
			end
			table.insert(base.connexions, base.boutonFontaine.Triggered:Connect(function(qui)
				if qui == joueur and not aFontaine.Value and nombreSocles.Value >= #SOCLES then
					acheter(FONTAINE.prix, function()
						aFontaine.Value = true
					end)
				end
			end))
			table.insert(base.connexions, nombreSocles.Changed:Connect(rafraichir))
			table.insert(base.connexions, aFontaine.Changed:Connect(rafraichir))
			rafraichir()
			lancerFouille(base, joueur, argent)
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
			for _, connexion in base.connexions do
				connexion:Disconnect()
			end
			base.connexions = {}
			for s, socle in base.socles do
				if socle.trou then
					socle.trou:Destroy()
					socle.trou = nil
					socle.pet = nil
				end
				socle.partie.Transparency = 0
				socle.lisere.Transparency = 0
				socle.bouton.Enabled = false
				socle.lisere.Color = Color3.fromRGB(120, 120, 130)
				socle.etiquette.Text = ""
			end
			if base.fontaine then
				base.fontaine:Destroy()
				base.fontaine = nil
			end
			base.emplacement.Transparency = 0.6
			base.boutonFontaine.Enabled = false
			base.texteFontaine.Text = ""
		end
	end
end

Players.PlayerAdded:Connect(donnerBase)
Players.PlayerRemoving:Connect(libererBase)
for _, joueur in Players:GetPlayers() do
	task.spawn(donnerBase, joueur)
end
