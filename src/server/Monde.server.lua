-- Construit le monde : grande prairie, forêts, grosse montagne, lac,
-- place centrale en pierre avec la statue du pet le plus rare du serveur,
-- et 8 vraies bases de joueurs avec des améliorations à acheter.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Sons = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sons"))
local Lanterne = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Lanterne"))

local RAYON_PLACE = 119 -- place du centre (25 % plus grande)
local RAYON_BASES = 470
local NOMBRE_BASES = 8
local TAILLE_BASE = 240
local RAYON_FORET = { 680, 900 }
local RAYON_MONTAGNES = { 960, 1060 }
local TAILLE_CARTE = 3200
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
	-- une pièce faite avec debout() est un cylindre couché sur le côté : on lui donne la forme ronde
	if props.Shape == nil and props.CFrame and math.abs(p.CFrame.RightVector.Y) > 0.95 and math.abs(p.Size.Y - p.Size.Z) < 0.01 then
		p.Shape = Enum.PartType.Cylinder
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
	t.Font = Enum.Font.LuckiestGuy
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
spawn.Position = Vector3.new(0, 0, 80)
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
-- pas de brouillard : on enlève celui du modèle de base et on garde un air très léger
for _, effet in Lighting:GetChildren() do
	if effet:IsA("Atmosphere") then
		effet:Destroy()
	end
end
Lighting.FogStart = 0
Lighting.FogEnd = 100000
-- rendu moderne : reflets et lumière d'ambiance réalistes, ombres douces,
-- matériaux récents de Roblox et éclairage « Future » (si Studio permet de le changer par script)
Lighting.EnvironmentDiffuseScale = 1
Lighting.EnvironmentSpecularScale = 1
Lighting.ShadowSoftness = 0.25
Lighting.Brightness = 2.6
Lighting.OutdoorAmbient = Color3.fromRGB(128, 132, 140)
pcall(function()
	Lighting.Technology = Enum.Technology.Future
end)
pcall(function()
	game:GetService("MaterialService").Use2022Materials = true
end)
local couleurs = Lighting:FindFirstChildOfClass("ColorCorrectionEffect") or Instance.new("ColorCorrectionEffect")
couleurs.Saturation = 0.08
couleurs.Contrast = 0.06
couleurs.Parent = Lighting
-- eau plus réaliste (lac et fontaine)
terrain.WaterColor = Color3.fromRGB(40, 110, 140)
terrain.WaterTransparency = 0.75
terrain.WaterReflectance = 0.6
terrain.WaterWaveSize = 0.08
terrain.WaterWaveSpeed = 6
local atmosphere = Instance.new("Atmosphere")
atmosphere.Density = 0.02
atmosphere.Offset = 0
atmosphere.Haze = 0
atmosphere.Glare = 0
atmosphere.Color = Color3.fromRGB(200, 220, 255)
atmosphere.Decay = Color3.fromRGB(150, 175, 215)
atmosphere.Parent = Lighting
local bloom = Instance.new("BloomEffect")
bloom.Intensity = 0.15
bloom.Size = 30
bloom.Threshold = 1.5
bloom.Parent = Lighting
local rayonsSoleil = Instance.new("SunRaysEffect")
rayonsSoleil.Intensity = 0.06
rayonsSoleil.Parent = Lighting
Lighting.ClockTime = 14.5

-- ===== Sol =====
-- On utilise l'herbe « LeafyGrass » : elle n'a pas de brins 3D,
-- donc elle est belle et pareille partout sur la carte, sans zone autour du joueur.
terrain:SetMaterialColor(Enum.Material.LeafyGrass, Color3.fromRGB(104, 160, 70))
terrain:SetMaterialColor(Enum.Material.Rock, Color3.fromRGB(165, 155, 140))
terrain:SetMaterialColor(Enum.Material.Snow, Color3.fromRGB(240, 245, 250))
terrain:FillBlock(CFrame.new(0, -6, 0), Vector3.new(TAILLE_CARTE, 12, TAILLE_CARTE), Enum.Material.LeafyGrass)

-- vraie hauteur du sol, mesurée avec un rayon (pour ne rien poser à moitié dans la terre)
local rayonTerrain = RaycastParams.new()
rayonTerrain.FilterType = Enum.RaycastFilterType.Include
rayonTerrain.FilterDescendantsInstances = { terrain }
local function hauteurSol(x, z)
	local touche = workspace:Raycast(Vector3.new(x, 800, z), Vector3.new(0, -1000, 0), rayonTerrain)
	return touche and touche.Position.Y or 0
end
-- le terrain met parfois un instant à être « solide » : on réessaie jusqu'à ce que le rayon le touche
local function mesurerSol()
	for _ = 1, 100 do
		local touche = workspace:Raycast(Vector3.new(0, 800, 40), Vector3.new(0, -1000, 0), rayonTerrain)
		if touche then
			return touche.Position.Y
		end
		task.wait(0.05)
	end
	return 0
end
local SOL = mesurerSol()
-- le dessus de l'herbe doit être à la hauteur 0 (tout le reste du jeu est posé dessus).
-- S'il est plus haut, on refait le sol un peu plus bas.
if math.abs(SOL) > 0.1 then
	terrain:Clear()
	terrain:FillBlock(CFrame.new(0, -6 - SOL, 0), Vector3.new(TAILLE_CARTE, 12, TAILLE_CARTE), Enum.Material.LeafyGrass)
	task.wait(0.1)
	SOL = mesurerSol()
end

-- ===== Montagnes =====
-- Faites en grandes facettes (style « low poly ») plutôt qu'en terrain :
-- elles s'affichent toujours, même de très loin, et se construisent en une seconde.
local DEBUT_MONTAGNES = RAYON_MONTAGNES[1]
local montagnes = Instance.new("Model")
montagnes.Name = "Montagnes"
pcall(function()
	montagnes.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- toujours envoyées aux joueurs, même loin
end)
montagnes.Parent = carte

-- dessine un triangle quelconque avec deux coins (WedgePart)
local function triangle(a, b, c, couleur, matiere)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local droite = ac:Cross(ab).Unit
	local haut = bc:Cross(droite).Unit
	local arriere = bc.Unit
	local hauteur = math.abs(ab:Dot(haut))
	for _, infos in { { (a + b) / 2, droite, math.abs(ab:Dot(arriere)), arriere }, { (a + c) / 2, -droite, math.abs(ac:Dot(arriere)), -arriere } } do
		local coin = Instance.new("WedgePart")
		coin.Anchored = true
		coin.CanCollide = false
		coin.CastShadow = false
		coin.CanQuery = false
		coin.CanTouch = false
		coin.TopSurface = Enum.SurfaceType.Smooth
		coin.BottomSurface = Enum.SurfaceType.Smooth
		coin.Material = matiere
		coin.Color = couleur
		coin.Size = Vector3.new(1, hauteur, infos[3])
		coin.CFrame = CFrame.fromMatrix(infos[1], infos[2], haut, infos[4])
		coin.Parent = montagnes
	end
end

local hasardMontagnes = Random.new(77)
local ROCHE = { Color3.fromRGB(132, 126, 118), Color3.fromRGB(120, 115, 109), Color3.fromRGB(142, 136, 126), Color3.fromRGB(112, 108, 104) }
local NEIGE = { Color3.fromRGB(236, 240, 245), Color3.fromRGB(224, 230, 238), Color3.fromRGB(244, 246, 250) }
local HERBE = { Color3.fromRGB(96, 132, 72), Color3.fromRGB(104, 138, 78), Color3.fromRGB(88, 122, 68) }
local TERRE = Color3.fromRGB(122, 108, 88)

-- une couleur un peu plus claire ou plus foncée pour chaque facette : ça donne du relief
local function nuance(couleur)
	local t = hasardMontagnes:NextNumber(-0.07, 0.07)
	return t > 0 and couleur:Lerp(Color3.new(1, 1, 1), t) or couleur:Lerp(Color3.new(0, 0, 0), -t)
end
local function auHasard(liste)
	return liste[hasardMontagnes:NextInteger(1, #liste)]
end

-- montagne en anneaux successifs : plus d'anneaux = plus de facettes et plus de détails
local NIVEAUX = { { 0, 1 }, { 0.16, 0.84 }, { 0.33, 0.67 }, { 0.5, 0.5 }, { 0.66, 0.35 }, { 0.82, 0.19 } }
local function montagne(centre, hauteur, rayon)
	local cotes = hasardMontagnes:NextInteger(10, 12)
	local sommet = centre + Vector3.new(hasardMontagnes:NextNumber(-0.12, 0.12) * rayon, hauteur, hasardMontagnes:NextNumber(-0.12, 0.12) * rayon)
	local anneaux = {}
	local depart = hasardMontagnes:NextNumber(0, math.pi * 2)
	-- chaque montagne a sa propre forme : certains côtés plus bombés, d'autres plus creusés
	local bosses = {}
	for k = 1, cotes do
		bosses[k] = hasardMontagnes:NextNumber(0.85, 1.2)
	end
	for n, niveau in NIVEAUX do
		anneaux[n] = {}
		for k = 1, cotes do
			local a = depart + k / cotes * math.pi * 2 + hasardMontagnes:NextNumber(-0.12, 0.12)
			local direction = Vector3.new(math.sin(a), 0, math.cos(a))
			local r = rayon * niveau[2] * bosses[k] * hasardMontagnes:NextNumber(0.88, 1.12)
			local y = niveau[1] * hauteur + (n > 1 and hasardMontagnes:NextNumber(-0.06, 0.06) * hauteur or -6)
			anneaux[n][k] = centre:Lerp(Vector3.new(sommet.X, centre.Y, sommet.Z), niveau[1]) + direction * r + Vector3.new(0, y, 0)
		end
	end
	local colline = hauteur < 180
	-- limite de la neige propre à chaque montagne, et qui change d'une facette à l'autre
	local limiteNeige = hauteur * hasardMontagnes:NextNumber(0.55, 0.72)
	local limiteHerbe = hauteur * hasardMontagnes:NextNumber(colline and 0.45 or 0.1, colline and 0.65 or 0.22)
	local function couleurFacette(a, b, c)
		local y = (a.Y + b.Y + c.Y) / 3 - centre.Y
		-- une facette raide garde la roche, une facette plus plate garde la neige ou l'herbe
		local normale = (b - a):Cross(c - a).Unit
		local plat = math.abs(normale.Y)
		local bruit = hasardMontagnes:NextNumber(-0.12, 0.12) * hauteur
		if not colline and hauteur > 230 and y + bruit + plat * 0.1 * hauteur > limiteNeige then
			return nuance(auHasard(NEIGE))
		end
		if y + bruit * 0.6 < limiteHerbe then
			return nuance(colline and auHasard(HERBE) or auHasard(HERBE):Lerp(TERRE, 0.45))
		end
		if colline and hasardMontagnes:NextNumber() < 0.25 then
			return nuance(TERRE)
		end
		return nuance(auHasard(ROCHE))
	end
	local function facette(a, b, c)
		triangle(a, b, c, couleurFacette(a, b, c), Enum.Material.SmoothPlastic)
	end
	for n = 1, #NIVEAUX - 1 do
		for k = 1, cotes do
			local suivant = k % cotes + 1
			local a, b = anneaux[n][k], anneaux[n][suivant]
			local c, d = anneaux[n + 1][k], anneaux[n + 1][suivant]
			facette(a, b, c)
			facette(b, d, c)
		end
	end
	local dernier = anneaux[#NIVEAUX]
	for k = 1, cotes do
		facette(dernier[k], dernier[k % cotes + 1], sommet)
	end
	-- quelques gros rochers au pied des montagnes
	for _ = 1, hasardMontagnes:NextInteger(2, 4) do
		local a = hasardMontagnes:NextNumber(0, math.pi * 2)
		local taille = hasardMontagnes:NextNumber(8, 20)
		local p = centre + Vector3.new(math.sin(a), 0, math.cos(a)) * rayon * hasardMontagnes:NextNumber(0.95, 1.1)
		local roc = Instance.new("Part")
		roc.Name = "Rocher"
		roc.Anchored = true
		roc.CanCollide = false
		roc.CastShadow = false
		roc.Material = Enum.Material.Slate
		roc.Color = nuance(auHasard(ROCHE))
		roc.Size = Vector3.new(taille, taille * 0.7, taille * 0.9)
		roc.CFrame = CFrame.new(p + Vector3.new(0, taille * 0.15, 0)) * CFrame.Angles(hasardMontagnes:NextNumber(-0.4, 0.4), a, hasardMontagnes:NextNumber(-0.4, 0.4))
		roc.Parent = montagnes
	end
end

-- trois rangées tout autour : collines devant, montagnes au milieu, grands sommets derrière
local RANGEES = {
	{ rayon = DEBUT_MONTAGNES + 80, nombre = 24, hauteur = { 70, 150 }, largeur = 1.2, collines = true },
	{ rayon = DEBUT_MONTAGNES + 170, nombre = 20, hauteur = { 180, 320 }, largeur = 0.85 },
	{ rayon = DEBUT_MONTAGNES + 330, nombre = 15, hauteur = { 330, 560 }, largeur = 0.7 },
}
for _, rangee in RANGEES do
	for k = 1, rangee.nombre do
		local a = (k + hasardMontagnes:NextNumber(-0.3, 0.3)) / rangee.nombre * math.pi * 2
		local r = rangee.rayon + hasardMontagnes:NextNumber(-30, 30)
		local centre = Vector3.new(math.sin(a) * r, 0, math.cos(a) * r)
		local hauteur = hasardMontagnes:NextNumber(rangee.hauteur[1], rangee.hauteur[2])
		-- pas de colline sur le lac
		local presDuLac = rangee.collines and (centre - LAC).Magnitude < RAYON_LAC + hauteur * rangee.largeur + 60
		if not presDuLac then
			montagne(centre, hauteur, hauteur * rangee.largeur + 40)
		end
	end
end
terrain:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(140, 120, 92))

-- nuages dans le ciel
local nuages = terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
nuages.Cover = 0.55
nuages.Density = 0.6
nuages.Color = Color3.fromRGB(255, 255, 255)
nuages.Parent = terrain

-- mur invisible tout autour : on ne peut pas sortir de la carte
do
	local RAYON_LIMITE = DEBUT_MONTAGNES - 20
	local NOMBRE = 72
	for k = 0, NOMBRE - 1 do
		local a = (k + 0.5) / NOMBRE * math.pi * 2
		local centreMur = Vector3.new(math.sin(a) * RAYON_LIMITE, 150, math.cos(a) * RAYON_LIMITE)
		local mur = part({ Name = "LimiteCarte", Size = Vector3.new(2 * math.pi * RAYON_LIMITE / NOMBRE + 2, 400, 4),
			CFrame = CFrame.lookAt(centreMur, Vector3.new(0, 150, 0)), Transparency = 1, CanQuery = false, CanTouch = false, CastShadow = false })
		mur.Parent = carte
	end
end

-- un lac avec une plage
terrain:FillCylinder(CFrame.new(LAC + Vector3.new(0, -2, 0)), 4, RAYON_LAC + 10, Enum.Material.Sand)
terrain:FillCylinder(CFrame.new(LAC + Vector3.new(0, -3, 0)), 6, RAYON_LAC, Enum.Material.Water)
terrain:FillCylinder(CFrame.new(LAC + Vector3.new(0, -9, 0)), 6, RAYON_LAC, Enum.Material.Sand)

-- ===== Végétation =====
local foret = Instance.new("Folder")
foret.Name = "Foret"
foret.Parent = carte

local FEUILLES = {
	Color3.fromRGB(76, 145, 60), Color3.fromRGB(60, 128, 56), Color3.fromRGB(98, 160, 66), Color3.fromRGB(52, 112, 62),
	Color3.fromRGB(118, 168, 70),
}
local BOIS = Color3.fromRGB(105, 74, 50)
local SOMBRE_BUISSON = Color3.new(0, 0, 0)
local touffeHerbe

-- une touffe d'herbe haute : quelques brins fins un peu penchés
local HERBES = { Color3.fromRGB(92, 148, 62), Color3.fromRGB(110, 160, 70), Color3.fromRGB(80, 136, 58) }
touffeHerbe = function(position, parent)
	local couleur = HERBES[hasard:NextInteger(1, #HERBES)]
	for k = 1, hasard:NextInteger(4, 6) do
		local hauteur = hasard:NextNumber(1.2, 2.4)
		local brin = Instance.new("WedgePart")
		brin.Name = "Herbe"
		brin.Anchored = true
		brin.CanCollide = false
		brin.CanQuery = false
		brin.CanTouch = false
		brin.CastShadow = false
		brin.Material = Enum.Material.SmoothPlastic
		brin.Color = couleur:Lerp(Color3.fromRGB(200, 220, 120), hasard:NextNumber(0, 0.15))
		brin.Size = Vector3.new(0.12, hauteur, 0.35)
		brin.CFrame = CFrame.new(position + Vector3.new(hasard:NextNumber(-0.35, 0.35), hauteur / 2 - 0.1, hasard:NextNumber(-0.35, 0.35)))
			* CFrame.Angles(0, k * 1.3 + hasard:NextNumber(-0.3, 0.3), 0) * CFrame.Angles(hasard:NextNumber(-0.3, 0.3), 0, hasard:NextNumber(-0.25, 0.25))
		brin.Parent = parent
	end
end

-- un buisson rond en deux teintes, parfois avec des baies
local function buisson(position, parent)
	local teinte = FEUILLES[hasard:NextInteger(1, #FEUILLES)]
	local taille = hasard:NextNumber(2.2, 3.6)
	for k = 0, 2 do
		local a = k * 2.1 + hasard:NextNumber(-0.3, 0.3)
		local r = taille * hasard:NextNumber(0.55, 0.75)
		part({ Name = "Buisson", Shape = Enum.PartType.Ball, Size = Vector3.new(r * 2, r * 1.6, r * 2),
			Position = position + Vector3.new(math.cos(a) * taille * 0.45, r * 0.55, math.sin(a) * taille * 0.45), Material = Enum.Material.Grass,
			Color = teinte:Lerp(k == 0 and SOMBRE_BUISSON or Color3.fromRGB(255, 255, 215), 0.08), CanCollide = false, Parent = parent })
	end
	if hasard:NextNumber() < 0.35 then
		for _ = 1, 5 do
			part({ Name = "Baie", Shape = Enum.PartType.Ball, Size = Vector3.new(0.45, 0.45, 0.45),
				Position = position + Vector3.new(hasard:NextNumber(-1, 1) * taille * 0.7, taille * hasard:NextNumber(0.5, 0.9), hasard:NextNumber(-1, 1) * taille * 0.7),
				Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(200, 40, 60), CanCollide = false, CastShadow = false, Parent = parent })
		end
	end
end

-- arbres détaillés : racines, tronc légèrement courbé (même épaisseur du bas en haut, juste un peu plus fin au sommet),
-- plusieurs branches qui portent chacune une touffe de feuilles en trois teintes (foncé dessous, clair dessus)
-- sorte : "chene" (rond et large), "bouleau" (tronc blanc, feuillage haut), "cerisier" (fleurs roses)
local SORTES = {
	chene = { tronc = BOIS, feuilles = FEUILLES, largeur = 1, hauteur = 1, branches = { 3, 4 } },
	bouleau = { tronc = Color3.fromRGB(228, 224, 214), feuilles = { Color3.fromRGB(122, 168, 78), Color3.fromRGB(140, 178, 86) }, largeur = 0.72, hauteur = 1.35, branches = { 3, 3 } },
	cerisier = { tronc = Color3.fromRGB(92, 62, 52), feuilles = { Color3.fromRGB(246, 170, 198), Color3.fromRGB(240, 186, 210) }, largeur = 0.95, hauteur = 0.9, branches = { 4, 5 } },
}
local SOMBRE, CLAIR = Color3.new(0, 0, 0), Color3.fromRGB(255, 255, 215)

-- un morceau de bois cylindrique entre deux points
local function bout_de_bois(modele, depart, fin, epaisseur, couleur)
	local longueur = (fin - depart).Magnitude
	return part({ Name = "Bois", Shape = Enum.PartType.Cylinder, Size = Vector3.new(longueur + epaisseur * 0.3, epaisseur, epaisseur),
		CFrame = CFrame.lookAt((depart + fin) / 2, fin) * CFrame.Angles(0, math.rad(90), 0), Material = Enum.Material.Wood, Color = couleur, Parent = modele })
end

-- une touffe de feuilles : une grosse boule sombre, des boules moyennes autour, de petites boules claires dessus
local function touffe(modele, centre, rayon, teinte, etire)
	local function boule(position, r, couleur, ombre)
		part({ Name = "Feuilles", Shape = Enum.PartType.Ball, Size = Vector3.new(r * 2, r * 2, r * 2), Position = position, Material = Enum.Material.Grass,
			Color = couleur, CanCollide = false, CastShadow = ombre, Parent = modele })
	end
	boule(centre, rayon, teinte:Lerp(SOMBRE, 0.14), true)
	local nombre = hasard:NextInteger(3, 4)
	for k = 1, nombre do
		local a = k / nombre * math.pi * 2 + hasard:NextNumber(-0.4, 0.4)
		local d = Vector3.new(math.cos(a) * rayon * 0.62, hasard:NextNumber(0.05, 0.45) * rayon * etire, math.sin(a) * rayon * 0.62)
		boule(centre + d, rayon * hasard:NextNumber(0.6, 0.74), teinte:Lerp(CLAIR, hasard:NextNumber(0, 0.06)), false)
	end
	for _ = 1, hasard:NextInteger(1, 2) do
		local d = Vector3.new(hasard:NextNumber(-0.3, 0.3) * rayon, rayon * 0.62 * etire, hasard:NextNumber(-0.3, 0.3) * rayon)
		boule(centre + d, rayon * hasard:NextNumber(0.45, 0.55), teinte:Lerp(CLAIR, hasard:NextNumber(0.1, 0.18)), false)
	end
end

local function arbre(position, echelle, sorte)
	local infos = SORTES[sorte] or SORTES.chene
	local modele = Instance.new("Model")
	modele.Name = "Arbre"
	local hauteurTronc = 9 * echelle * infos.hauteur
	local epaisseur = 1.6 * echelle * (sorte == "bouleau" and 0.8 or 1)
	local tourne = hasard:NextNumber(0, math.pi * 2)
	-- racines qui sortent du sol tout autour du pied
	for k = 1, 4 do
		local a = tourne + k / 4 * math.pi * 2 + hasard:NextNumber(-0.3, 0.3)
		local dehors = Vector3.new(math.cos(a), 0, math.sin(a))
		bout_de_bois(modele, position + Vector3.new(0, epaisseur * 0.7, 0) + dehors * epaisseur * 0.2,
			position + dehors * epaisseur * 1.5 + Vector3.new(0, -0.1, 0), epaisseur * 0.42, infos.tronc)
	end
	-- tronc en trois morceaux qui ondulent un peu
	local points = { position - Vector3.new(0, 0.6, 0) }
	for k = 1, 3 do
		local decale = Vector3.new(hasard:NextNumber(-0.35, 0.35), 0, hasard:NextNumber(-0.35, 0.35)) * echelle
		points[k + 1] = position + Vector3.new(0, hauteurTronc * k / 3, 0) + decale
	end
	for k = 1, 3 do
		bout_de_bois(modele, points[k], points[k + 1], epaisseur * (1 - (k - 1) * 0.08), infos.tronc)
	end
	if sorte == "bouleau" then
		-- marques sombres sur l'écorce blanche
		for k = 1, 6 do
			local hauteurMarque = hauteurTronc * k / 7
			part({ Name = "Marque", Size = Vector3.new(epaisseur * 0.5, 0.22, 0.12),
				CFrame = CFrame.new(position + Vector3.new(0, hauteurMarque, 0)) * CFrame.Angles(0, k * 2.1, 0) * CFrame.new(0, 0, -epaisseur / 2 + 0.02),
				Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(50, 45, 45), CanCollide = false, CastShadow = false, Parent = modele })
		end
	end
	local sommet = points[4]
	local teinte = infos.feuilles[hasard:NextInteger(1, #infos.feuilles)]
	local rayon = 4.4 * echelle * infos.largeur
	local etire = sorte == "bouleau" and 1.5 or 1
	-- grosse touffe au sommet
	touffe(modele, sommet + Vector3.new(0, rayon * 0.6 * etire, 0), rayon, teinte, etire)
	-- branches qui partent du haut du tronc, chacune avec sa touffe
	local nombre = hasard:NextInteger(infos.branches[1], infos.branches[2])
	for k = 1, nombre do
		local a = tourne + k / nombre * math.pi * 2 + hasard:NextNumber(-0.3, 0.3)
		local depart = points[3]:Lerp(points[4], hasard:NextNumber(0.2, 0.8))
		local portee = rayon * hasard:NextNumber(0.9, 1.2)
		local bout = depart + Vector3.new(math.cos(a) * portee, portee * hasard:NextNumber(0.45, 0.7), math.sin(a) * portee)
		bout_de_bois(modele, depart, bout, epaisseur * 0.42, infos.tronc)
		touffe(modele, bout + Vector3.new(0, rayon * 0.25, 0), rayon * hasard:NextNumber(0.62, 0.78), teinte:Lerp(SOMBRE, hasard:NextNumber(0, 0.05)), etire)
	end
	if sorte == "cerisier" then
		-- pétales qui tombent doucement et quelques pétales au sol
		local emetteur = Instance.new("ParticleEmitter")
		emetteur.Color = ColorSequence.new(Color3.fromRGB(255, 190, 215))
		emetteur.Size = NumberSequence.new(0.25)
		emetteur.Lifetime = NumberRange.new(5, 7)
		emetteur.Rate = 1.5
		emetteur.Speed = NumberRange.new(0.5, 1)
		emetteur.SpreadAngle = Vector2.new(180, 180)
		emetteur.Acceleration = Vector3.new(0.4, -1.2, 0)
		emetteur.RotSpeed = NumberRange.new(-90, 90)
		emetteur.LightInfluence = 1
		local source = part({ Name = "Petales", Size = Vector3.new(rayon * 2, 1, rayon * 2), Position = sommet + Vector3.new(0, rayon * 0.2, 0),
			Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false, Parent = modele })
		emetteur.Parent = source
		for _ = 1, 6 do
			local p = position + Vector3.new(hasard:NextNumber(-1, 1) * rayon, 0.06, hasard:NextNumber(-1, 1) * rayon)
			local cfp, taillep = debout(0.08, hasard:NextNumber(0.4, 0.7), p)
			part({ Name = "PetaleSol", CFrame = cfp, Size = taillep, Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(250, 195, 215),
				CanCollide = false, CastShadow = false, CanQuery = false, Parent = modele })
		end
	end
	-- herbes hautes au pied de l'arbre
	for _ = 1, hasard:NextInteger(2, 3) do
		local a = hasard:NextNumber(0, math.pi * 2)
		touffeHerbe(position + Vector3.new(math.cos(a), 0, math.sin(a)) * epaisseur * hasard:NextNumber(1.4, 2.2), modele)
	end
	modele.Parent = foret
end

local function sorteAuHasard()
	local t = hasard:NextNumber()
	if t < 0.62 then
		return "chene"
	elseif t < 0.92 then
		return "bouleau"
	end
	return "cerisier"
end

local function loinDuLac(position)
	return (position - LAC).Magnitude > RAYON_LAC + 15
end

local function loinDesBases(position, marge)
	for i = 1, NOMBRE_BASES do
		local a = (i - 1) / NOMBRE_BASES * math.pi * 2
		local centreBase = Vector3.new(math.sin(a) * RAYON_BASES, 0, math.cos(a) * RAYON_BASES)
		local local_ = CFrame.lookAt(centreBase, Vector3.zero):PointToObjectSpace(position)
		if math.abs(local_.X) < TAILLE_BASE / 2 + marge and math.abs(local_.Z) < TAILLE_BASE / 2 + marge then
			return false
		end
	end
	return true
end

local function pointAuHasard(min, max)
	local angle = hasard:NextNumber() * math.pi * 2
	local distance = hasard:NextNumber(min, max)
	return Vector3.new(math.sin(angle) * distance, 0, math.cos(angle) * distance)
end

-- vrai si le point est sur (ou tout près) d'un des chemins qui vont de la place à la route
local function surUnChemin(position, rayonRoute)
	local r = position.Magnitude
	if r > rayonRoute + 12 then
		return false
	end
	local angle = math.atan2(position.X, position.Z)
	local pas = math.pi / 4
	local ecart = math.abs(angle - math.floor(angle / pas + 0.5) * pas)
	return math.sin(ecart) * r < 16
end

local function endroitLibre(position, marge)
	local rayonRoute = RAYON_BASES - TAILLE_BASE / 2 - 14
	return position.Magnitude > RAYON_PLACE + 25 and not surUnChemin(position, rayonRoute) and math.abs(position.Magnitude - rayonRoute) > 22
		and (position - Config.BOSS.position).Magnitude > 50 -- place libre pour le boss
		and loinDuLac(position) and loinDesBases(position, marge)
end

-- pose un point exactement sur le sol, mesuré avec un rayon. Renvoie aussi si le sol est assez plat.
local function surLeSol(position)
	local touche = workspace:Raycast(Vector3.new(position.X, 800, position.Z), Vector3.new(0, -1000, 0), rayonTerrain)
	if not touche or touche.Material == Enum.Material.Water then
		return nil
	end
	return touche.Position, touche.Normal.Y
end

local function champignons(position)
	for _ = 1, hasard:NextInteger(2, 4) do
		local p = position + Vector3.new(hasard:NextNumber(-1.5, 1.5), 0, hasard:NextNumber(-1.5, 1.5))
		local taille = hasard:NextNumber(0.6, 1.2)
		local cft, taillet = debout(1 * taille, 0.4 * taille, p + Vector3.new(0, 0.5 * taille, 0))
		part({ Name = "Pied", CFrame = cft, Size = taillet, Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(240, 230, 210),
			CanCollide = false, CastShadow = false, Parent = foret })
		part({ Name = "Chapeau", Shape = Enum.PartType.Ball, Size = Vector3.new(1.2, 0.6, 1.2) * taille, Position = p + Vector3.new(0, 1.05 * taille, 0),
			Material = Enum.Material.SmoothPlastic, Color = hasard:NextNumber() < 0.6 and Color3.fromRGB(200, 50, 45) or Color3.fromRGB(170, 120, 80),
			CanCollide = false, CastShadow = false, Parent = foret })
	end
end

local function tronc(position)
	local longueur = hasard:NextNumber(6, 10)
	local cf = CFrame.new(position + Vector3.new(0, 0.8, 0)) * CFrame.Angles(0, hasard:NextNumber(0, 6.28), 0)
	part({ Name = "TroncCouche", Shape = Enum.PartType.Cylinder, CFrame = cf, Size = Vector3.new(longueur, 1.8, 1.8), Material = Enum.Material.Wood,
		Color = Color3.fromRGB(95, 68, 46), Parent = foret })
	part({ Name = "Mousse", Shape = Enum.PartType.Ball, CFrame = cf * CFrame.new(hasard:NextNumber(-2, 2), 0.7, 0), Size = Vector3.new(2.2, 0.8, 1.6),
		Material = Enum.Material.Grass, Color = Color3.fromRGB(80, 140, 60), CanCollide = false, Parent = foret })
end

-- les arbres sont construits petit à petit en arrière-plan, une fois les montagnes finies
-- (comme ça chaque arbre est posé sur le vrai sol, jamais à moitié dedans)
task.spawn(function()
	task.wait(1)
	local function pause(numero)
		if numero % 20 == 0 then
			task.wait()
		end
	end
	local function planter(position, echelle, plat)
		local sol, normale = surLeSol(position)
		if sol and normale > (plat or 0.9) then
			arbre(sol - Vector3.new(0, 0.2, 0), echelle, sorteAuHasard())
			return true
		end
		return false
	end
	-- forêt dense
	for numero = 1, 460 do
		pause(numero)
		local position = pointAuHasard(RAYON_FORET[1], DEBUT_MONTAGNES - 90)
		if endroitLibre(position, 10) then
			planter(position, hasard:NextNumber(0.9, 1.7))
		end
	end
	-- arbres isolés dans la prairie
	for numero = 1, 110 do
		pause(numero)
		local position = pointAuHasard(RAYON_PLACE + 40, RAYON_FORET[1])
		if endroitLibre(position, 12) then
			planter(position, hasard:NextNumber(0.8, 1.4))
		end
	end
	-- buissons dans la prairie et en bordure de forêt
	for numero = 1, 220 do
		pause(numero)
		local position = pointAuHasard(RAYON_PLACE + 30, DEBUT_MONTAGNES - 90)
		local sol, normale = surLeSol(position)
		if sol and normale > 0.9 and endroitLibre(position, 6) then
			buisson(sol - Vector3.new(0, 0.3, 0), foret)
		end
	end
	-- touffes d'herbe haute un peu partout (plus serrées en petits groupes)
	for numero = 1, 320 do
		pause(numero)
		local centreGroupe = pointAuHasard(RAYON_PLACE + 25, DEBUT_MONTAGNES - 80)
		for _ = 1, 3 do
			local position = centreGroupe + Vector3.new(hasard:NextNumber(-4, 4), 0, hasard:NextNumber(-4, 4))
			local sol, normale = surLeSol(position)
			if sol and normale > 0.85 and endroitLibre(position, 4) then
				touffeHerbe(sol, foret)
			end
		end
	end
	-- champignons et troncs couchés dans la forêt
	for numero = 1, 90 do
		pause(numero)
		local position = pointAuHasard(RAYON_FORET[1], RAYON_FORET[2])
		local sol, normale = surLeSol(position)
		if sol and normale > 0.9 and endroitLibre(position, 8) then
			if hasard:NextNumber() < 0.7 then
				champignons(sol)
			else
				tronc(sol - Vector3.new(0, 0.3, 0))
			end
		end
	end
end)

-- ===== Place centrale : un grand cercle en pierre et brique =====
local place = Instance.new("Model")
place.Name = "PlaceCentrale"
place.Parent = carte

-- anneaux de pierre, du plus grand au plus petit (chacun un peu plus haut pour ne pas clignoter)
local ANNEAUX = {
	{ RAYON_PLACE + 4, Enum.Material.Slate, Color3.fromRGB(95, 90, 88) },
	{ RAYON_PLACE, Enum.Material.Cobblestone, Color3.fromRGB(178, 172, 164) },
	{ RAYON_PLACE * 0.62 + 2, Enum.Material.Slate, Color3.fromRGB(150, 146, 140) },
	{ RAYON_PLACE * 0.62, Enum.Material.Cobblestone, Color3.fromRGB(190, 185, 176) },
}
for i, anneau in ANNEAUX do
	local cfa, taillea = debout(1, anneau[1] * 2, Vector3.new(0, -0.4 + i * 0.02, 0))
	part({ Name = "Pave", CFrame = cfa, Size = taillea, Material = anneau[2], Color = anneau[3], Parent = place })
end
local hautPave = 0.25

-- ===== Statue : le pet le plus rare du serveur =====
local ModelesPets = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModelesPets"))

local statue = Instance.new("Model")
statue.Name = "Statue"
statue.Parent = place

-- grand podium en marbre blanc avec des bandes dorées
local marbre = Color3.fromRGB(240, 236, 228)
local OR = Color3.fromRGB(222, 182, 80)
local function etage(nom, hauteur, diametre, y, couleur, matiere)
	local cfp, taillep = debout(hauteur, diametre, Vector3.new(0, hautPave + y + hauteur / 2, 0))
	part({ Name = nom, CFrame = cfp, Size = taillep, Material = matiere, Color = couleur, Parent = statue })
end
etage("Base", 1.4, 40, 0, Color3.fromRGB(70, 68, 72), Enum.Material.Slate)
etage("Marche1", 1.4, 36, 1.4, marbre, Enum.Material.Marble)
etage("BandeOr1", 0.4, 36.4, 2.8, OR, Enum.Material.Metal)
etage("Marche2", 1.4, 32, 3.2, marbre, Enum.Material.Marble)
etage("Marche3", 1.4, 28, 4.6, marbre, Enum.Material.Marble)
etage("Plinthe", 2, 24, 6, marbre, Enum.Material.Marble)
etage("BandeOr2", 0.5, 24.6, 8, OR, Enum.Material.Metal)
etage("Fut", 14, 19, 8.5, marbre, Enum.Material.Marble)
etage("AnneauOr1", 0.4, 19.8, 12.5, OR, Enum.Material.Metal)
etage("AnneauOr2", 0.4, 19.8, 18.1, OR, Enum.Material.Metal)
etage("BandeOr3", 0.5, 24.6, 22.5, OR, Enum.Material.Metal)
etage("Chapiteau", 2, 23, 23, marbre, Enum.Material.Marble)
etage("Corniche", 0.8, 27, 25, OR, Enum.Material.Metal)
etage("Plateau", 1.4, 28, 25.8, marbre, Enum.Material.Marble)
-- cannelures : fines colonnes collées tout autour du fût (comme un vrai pilier antique)
for k = 0, 15 do
	local a = k / 16 * math.pi * 2
	local cfc, taillec = debout(14, 1.3, Vector3.new(math.sin(a) * 9.6, hautPave + 8.5 + 7, math.cos(a) * 9.6))
	part({ Name = "Cannelure", CFrame = cfc, Size = taillec, Material = Enum.Material.Marble, Color = Color3.fromRGB(250, 248, 242), Parent = statue })
end
-- quatre médaillons dorés avec un cristal au centre, sur les côtés du fût
for k = 0, 3 do
	local a = k / 4 * math.pi * 2 + math.pi / 4
	local cfm = CFrame.lookAt(Vector3.new(math.sin(a) * 10.4, hautPave + 15.3, math.cos(a) * 10.4), Vector3.new(0, hautPave + 15.3, 0))
	part({ Name = "Medaillon", Shape = Enum.PartType.Cylinder, CFrame = cfm * CFrame.Angles(0, math.rad(90), 0), Size = Vector3.new(0.5, 3.6, 3.6),
		Material = Enum.Material.Metal, Color = OR, Parent = statue })
	part({ Name = "CristalMedaillon", CFrame = cfm * CFrame.new(0, 0, 0.35) * CFrame.Angles(0, 0, math.rad(45)), Size = Vector3.new(1.5, 1.5, 0.6),
		Material = Enum.Material.Neon, Color = Color3.fromRGB(150, 110, 240), Parent = statue })
end
-- huit cristaux taillés posés sur de petits socles dorés tout autour du plateau
local COULEURS_CRISTAUX = { Color3.fromRGB(160, 110, 245), Color3.fromRGB(90, 200, 255) }
for k = 0, 7 do
	local a = (k + 0.5) / 8 * math.pi * 2
	local pied = Vector3.new(math.sin(a) * 12.4, hautPave + 27.2, math.cos(a) * 12.4)
	local cfs, tailles = debout(0.7, 1.8, pied + Vector3.new(0, 0.35, 0))
	part({ Name = "SocleCristal", CFrame = cfs, Size = tailles, Material = Enum.Material.Metal, Color = OR, Parent = statue })
	local cristal = part({ Name = "Cristal", Size = Vector3.new(1.1, 2.6, 1.1), CFrame = CFrame.new(pied + Vector3.new(0, 1.9, 0)) * CFrame.Angles(0, a + math.rad(45), 0),
		Material = Enum.Material.Glass, Color = COULEURS_CRISTAUX[k % 2 + 1], Transparency = 0.15, Parent = statue })
	part({ Name = "PointeCristal", Size = Vector3.new(0.9, 0.9, 0.9), CFrame = cristal.CFrame * CFrame.new(0, 1.3, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)),
		Material = Enum.Material.Glass, Color = COULEURS_CRISTAUX[k % 2 + 1], Transparency = 0.15, Parent = statue })
	local lueur = Instance.new("PointLight")
	lueur.Color = COULEURS_CRISTAUX[k % 2 + 1]
	lueur.Range = 7
	lueur.Brightness = 1.2
	lueur.Parent = cristal
end
local hautSocle = hautPave + 27.2

local ECHELLE_STATUE = 5.8
local figure = ModelesPets.creer(Color3.fromRGB(220, 220, 225), ECHELLE_STATUE)
figure.Name = "Pet"
figure.Parent = statue
-- point invisible au-dessus de la statue qui porte le texte
local tete = Instance.new("Part")
tete.Name = "SupportTexte"
tete.Size = Vector3.new(1, 1, 1)
tete.Transparency = 1
tete.Anchored = true
tete.CanCollide = false
tete.CanQuery = false
tete.Position = Vector3.new(0, hautSocle + 3.1 * ECHELLE_STATUE, 0)
tete.Parent = statue

local etiquette = Instance.new("BillboardGui")
etiquette.Size = UDim2.fromScale(34, 12) -- taille en studs : reste au-dessus du pet de près comme de loin
etiquette.StudsOffset = Vector3.new(0, 15, 0)
etiquette.LightInfluence = 0
etiquette.MaxDistance = 300
etiquette.Parent = tete
local function ligneTexte(y, h, couleur)
	local t = Instance.new("TextLabel")
	t.Position = UDim2.fromScale(0, y)
	t.Size = UDim2.fromScale(1, h)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.LuckiestGuy
	t.TextScaled = true
	t.TextColor3 = couleur
	local trait = Instance.new("UIStroke")
	trait.Thickness = 3
	trait.Parent = t
	t.Parent = etiquette
	return t
end
local titreStatue = ligneTexte(0, 0.22, Color3.fromRGB(255, 230, 150))
titreStatue.Text = "PET LE PLUS RARE DU SERVEUR"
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

	local couleur = Color3.fromRGB(220, 220, 225)
	if meilleur then
		couleur = Config.RARETES[meilleur.rarete].couleur
		nomStatue.Text = meilleur.nom
		rareteStatue.Text = string.upper(meilleur.rarete)
		proprioStatue.Text = "à " .. proprietaire.DisplayName
	else
		nomStatue.Text = "???"
		rareteStatue.Text = "Ouvre une géode pour apparaître ici !"
		proprioStatue.Text = ""
	end
	rareteStatue.TextColor3 = couleur
	-- change la forme de la statue si le pet n'a pas la même (lapin, dragon...)
	local forme = meilleur and meilleur.forme or "chat"
	if figure:GetAttribute("Forme") ~= forme then
		local ancienne = figure
		figure = ModelesPets.creer(couleur, ECHELLE_STATUE, forme)
		figure.Name = "Pet"
		figure:PivotTo(ancienne:GetPivot())
		figure.Parent = statue
		ancienne:Destroy()
	end
	ModelesPets.colorer(figure, couleur)
end

-- la statue tourne doucement
task.spawn(function()
	local angle = 0
	while true do
		angle += math.rad(0.4)
		figure:PivotTo(CFrame.new(0, hautSocle, 0) * CFrame.Angles(0, angle, 0))
		task.wait(1 / 30)
	end
end)

task.spawn(function()
	while true do
		mettreAJourStatue()
		task.wait(3)
	end
end)

-- ===== Décor de la place : fontaine, muret, estrade des classements, stands =====
-- Plan de la place (angle 0 = côté du point d'apparition) :
--   une entrée en face de chaque base (tous les 45°) • 67,5° boutique • 112,5°, 157,5° et 202,5° classements • 247,5° roulette
local BRIQUE = Color3.fromRGB(158, 98, 72)
local PIERRE = Color3.fromRGB(196, 190, 180)
local hasardDeco = Random.new(42)

local function surPlace(angle, rayon, y)
	return Vector3.new(math.sin(angle) * rayon, y or 0, math.cos(angle) * rayon)
end

-- fontaine autour du podium : un bassin d'eau entouré d'un muret en brique
do
	-- (l'eau elle-même est de la vraie eau de terrain, ajoutée une fois la place montée)
	local cff, taillef = debout(0.6, 61, Vector3.new(0, 0.2, 0))
	local fond = part({ Name = "FondBassin", CFrame = cff, Size = taillef, Material = Enum.Material.Slate, Color = Color3.fromRGB(50, 70, 85), Parent = place })
	local SEGMENTS_BASSIN = 40
	for k = 0, SEGMENTS_BASSIN - 1 do
		local a = (k + 0.5) / SEGMENTS_BASSIN * math.pi * 2
		local longueur = 2 * math.pi * 31 / SEGMENTS_BASSIN + 0.4
		local cfm = CFrame.lookAt(surPlace(a, 31, 1.45), Vector3.new(0, 1.45, 0))
		part({ Name = "MuretBassin", CFrame = cfm, Size = Vector3.new(longueur, 2.4, 1.6), Material = Enum.Material.Brick, Color = BRIQUE, Parent = place })
		part({ Name = "Margelle", CFrame = cfm + Vector3.new(0, 1.35, 0), Size = Vector3.new(longueur + 0.1, 0.35, 2.2),
			Material = Enum.Material.Marble, Color = PIERRE, Parent = place })
	end
	-- 8 jets d'eau qui partent du muret vers la statue
	for k = 0, 7 do
		local a = (k + 0.5) / 8 * math.pi * 2
		local bec = part({ Name = "Jet", Size = Vector3.new(0.8, 0.8, 1.4),
			CFrame = CFrame.lookAt(surPlace(a, 30.6, 3.1), Vector3.new(0, 12, 0)), Material = Enum.Material.Marble, Color = PIERRE, Parent = place })
		-- un vrai filet d'eau en arc (Beam courbé) qui retombe dans le bassin
		local vertical = CFrame.Angles(0, 0, math.rad(90)) -- l'axe X de l'attache pointe vers le haut
		local depart = Instance.new("Attachment")
		depart.Parent = fond
		depart.WorldCFrame = CFrame.new(surPlace(a, 30.2, 3.2)) * vertical
		local arrivee = Instance.new("Attachment")
		arrivee.Parent = fond
		arrivee.WorldCFrame = CFrame.new(surPlace(a, 23.5, 1.2)) * vertical
		local filet = Instance.new("Beam")
		filet.Attachment0 = depart
		filet.Attachment1 = arrivee
		filet.CurveSize0 = 5
		filet.CurveSize1 = -4
		filet.Segments = 24
		filet.Width0 = 0.55
		filet.Width1 = 0.35
		filet.FaceCamera = true
		filet.Color = ColorSequence.new(Color3.fromRGB(210, 240, 255), Color3.fromRGB(170, 215, 240))
		filet.Transparency = NumberSequence.new(0.25, 0.45)
		filet.LightEmission = 0.15
		filet.LightInfluence = 0.8
		filet.Parent = fond
		-- petite brume blanche là où l'eau retombe
		local brume = Instance.new("ParticleEmitter")
		brume.Texture = "rbxasset://textures/particles/smoke_main.dds"
		brume.Color = ColorSequence.new(Color3.fromRGB(235, 245, 255))
		brume.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1.8) })
		brume.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
		brume.Lifetime = NumberRange.new(0.6, 0.9)
		brume.Speed = NumberRange.new(1.5, 2.5)
		brume.SpreadAngle = Vector2.new(40, 40)
		brume.Rate = 10
		brume.EmissionDirection = Enum.NormalId.Right
		brume.Parent = arrivee
	end
end

-- muret tout autour de la place, avec des entrées
local ENTREES = { 0, 45, 90, 135, 180, 225, 270, 315 } -- en degrés : une entrée en face de chaque base
local function dansEntree(a)
	for _, e in ENTREES do
		local ecart = math.abs((math.deg(a) - e + 180) % 360 - 180)
		if ecart < 7 then
			return true
		end
	end
	return false
end
do
	local RAYON_MUR = RAYON_PLACE + 1.5
	local NOMBRE = 90
	for k = 0, NOMBRE - 1 do
		local a = (k + 0.5) / NOMBRE * math.pi * 2
		if not dansEntree(a) then
			local longueur = 2 * math.pi * RAYON_MUR / NOMBRE + 0.3
			local cfm = CFrame.lookAt(surPlace(a, RAYON_MUR, 1.3), Vector3.new(0, 1.3, 0))
			part({ Name = "Muret", CFrame = cfm, Size = Vector3.new(longueur, 2.4, 1.6), Material = Enum.Material.Brick, Color = BRIQUE, Parent = place })
			part({ Name = "Chaperon", CFrame = cfm + Vector3.new(0, 1.35, 0), Size = Vector3.new(longueur + 0.1, 0.35, 2.2),
				Material = Enum.Material.Slate, Color = Color3.fromRGB(120, 115, 112), Parent = place })
		end
	end
	-- piliers de chaque côté des entrées, avec une boule de pierre
	for _, e in ENTREES do
		for _, cote in { -8, 8 } do
			local a = math.rad(e + cote)
			local cfp = CFrame.lookAt(surPlace(a, RAYON_MUR, 2.4), Vector3.new(0, 2.4, 0))
			part({ Name = "Pilier", CFrame = cfp, Size = Vector3.new(3, 4.8, 3), Material = Enum.Material.Brick, Color = BRIQUE, Parent = place })
			part({ Name = "ChapeauPilier", CFrame = cfp + Vector3.new(0, 2.6, 0), Size = Vector3.new(3.6, 0.5, 3.6),
				Material = Enum.Material.Slate, Color = Color3.fromRGB(120, 115, 112), Parent = place })
			part({ Name = "Boule", Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), Position = cfp.Position + Vector3.new(0, 3.8, 0),
				Material = Enum.Material.Marble, Color = PIERRE, Parent = place })
		end
	end
end

-- ===== Place surélevée : toute la place monte au-dessus de l'herbe =====
local DECALAGE = SOL + 1.2
place:PivotTo(place:GetPivot() + Vector3.new(0, DECALAGE, 0))
hautSocle += DECALAGE
local HAUT_PLACE = hautPave + DECALAGE -- dessus des pavés
-- un socle de pierre sous la place pour qu'elle ne flotte pas
do
	local cfs, tailles = debout(DECALAGE + 3, (RAYON_PLACE + 4) * 2, Vector3.new(0, SOL + (DECALAGE - 3) / 2 - 0.45, 0))
	part({ Name = "Soubassement", CFrame = cfs, Size = tailles, Material = Enum.Material.Slate, Color = Color3.fromRGB(95, 90, 88), Parent = place })
end

-- ===== Chemins : un chemin de pierre part de chaque entrée de la place et va jusqu'à la route =====
-- (un pour chaque base), avec deux larges marches devant l'entrée et des lampadaires.
local RAYON_ROUTE = RAYON_BASES - TAILLE_BASE / 2 - 14
local LARGEUR_ROUTE = 18
local LARGEUR_CHEMIN = 14
local chemins = Instance.new("Model")
chemins.Name = "Chemins"
chemins.Parent = carte
do
	local PIERRE_CHEMIN = Color3.fromRGB(168, 163, 155)
	local BORDURE = Color3.fromRGB(105, 100, 96)
	local hauteurMarches = HAUT_PLACE - SOL
	for _, e in ENTREES do
		local a = math.rad(e)
		local dehors = Vector3.new(math.sin(a), 0, math.cos(a))
		local function repereA(r, y)
			local p = dehors * r + Vector3.new(0, y, 0)
			return CFrame.lookAt(p, p + dehors)
		end
		-- deux marches larges collées au soubassement de la place
		local debut = RAYON_PLACE + 4
		for m = 1, 2 do
			local haut = SOL + hauteurMarches * (3 - m) / 3
			local epaisseur = haut - SOL + 1
			part({ Name = "Marche", Size = Vector3.new(LARGEUR_CHEMIN + 6, epaisseur, 3.2), CFrame = repereA(debut + (m - 0.5) * 3.2, haut - epaisseur / 2),
				Material = Enum.Material.Slate, Color = Color3.fromRGB(125, 120, 116), Parent = chemins })
		end
		-- le chemin lui-même, de la dernière marche jusqu'au bord de la route
		local r1, r2 = debut + 6.4, RAYON_ROUTE - LARGEUR_ROUTE / 2
		local longueur = r2 - r1 + 1
		local milieu = (r1 + r2) / 2
		part({ Name = "Chemin", Size = Vector3.new(LARGEUR_CHEMIN, 1, longueur), CFrame = repereA(milieu, SOL - 0.38),
			Material = Enum.Material.Cobblestone, Color = PIERRE_CHEMIN, Parent = chemins })
		for _, cote in { -1, 1 } do
			part({ Name = "BordureChemin", Size = Vector3.new(1, 1, longueur), CFrame = repereA(milieu, SOL - 0.32) * CFrame.new(cote * (LARGEUR_CHEMIN / 2 + 0.5), 0, 0),
				Material = Enum.Material.Slate, Color = BORDURE, Parent = chemins })
		end
		-- lampadaires de chaque côté, en alternance
		local numero = 0
		for r = r1 + 18, r2 - 10, 38 do
			numero += 1
			local cote = numero % 2 == 0 and 1 or -1
			local pied = repereA(r, SOL) * CFrame.new(cote * (LARGEUR_CHEMIN / 2 + 2.2), 0, 0)
			local cfp, taillep = debout(9, 0.6, (pied * CFrame.new(0, 4.5, 0)).Position)
			part({ Name = "Lampadaire", CFrame = cfp, Size = taillep, Material = Enum.Material.Metal, Color = Color3.fromRGB(45, 45, 50), Parent = chemins })
			local cfb, tailleb = debout(0.6, 1.4, (pied * CFrame.new(0, 0.3, 0)).Position)
			part({ Name = "PiedLampadaire", CFrame = cfb, Size = tailleb, Material = Enum.Material.Metal, Color = Color3.fromRGB(45, 45, 50), Parent = chemins })
			-- bras courbé au sommet, avec une lanterne suspendue au-dessus du chemin
			local versChemin = -cote
			part({ Name = "Bras", Size = Vector3.new(2.4, 0.3, 0.3), CFrame = pied * CFrame.new(versChemin * 1.1, 8.85, 0), Material = Enum.Material.Metal,
				Color = Color3.fromRGB(45, 45, 50), Parent = chemins })
			part({ Name = "Chapeau", Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6), CFrame = pied * CFrame.new(0, 9.1, 0), Material = Enum.Material.Metal,
				Color = Color3.fromRGB(176, 132, 64), Parent = chemins })
			part({ Name = "Chaine", Size = Vector3.new(0.12, 0.5, 0.12), CFrame = pied * CFrame.new(versChemin * 2.1, 8.45, 0), Material = Enum.Material.Metal,
				Color = Color3.fromRGB(45, 45, 50), Parent = chemins })
			Lanterne.creer(pied * CFrame.new(versChemin * 2.1, 7.0, 0), chemins, 0.9)
		end
	end
end
-- vraie eau (terrain) dans le bassin de la fontaine : elle bouge et reflète le ciel
-- (on remplit depuis le sol : le terrain marche par blocs de 4 studs, comme ça la surface tombe à la bonne hauteur)
do
	local hautEau = DECALAGE + 1.5
	terrain:FillCylinder(CFrame.new(0, SOL + (hautEau - SOL) / 2, 0), hautEau - SOL, 29.6, Enum.Material.Water)
end
spawn.Position = Vector3.new(0, HAUT_PLACE + 0.5, 80)
workspace:SetAttribute("HauteurPlace", HAUT_PLACE)

-- ===== Route en cercle qui relie toutes les bases =====
-- Marcher dessus fait aller plus vite (géré côté joueur).
local route = Instance.new("Model")
route.Name = "Route"
route.Parent = carte
local SEGMENTS = 96
for i = 0, SEGMENTS - 1 do
	local a = (i + 0.5) / SEGMENTS * math.pi * 2
	local longueur = 2 * math.pi * RAYON_ROUTE / SEGMENTS + 0.6
	local centre = Vector3.new(math.sin(a), 0, math.cos(a)) * RAYON_ROUTE
	local repereRoute = CFrame.lookAt(centre, centre + Vector3.new(math.cos(a), 0, -math.sin(a)))
	part({ Name = "Route", Size = Vector3.new(LARGEUR_ROUTE, 1, longueur), CFrame = repereRoute + Vector3.new(0, -0.35, 0),
		Material = Enum.Material.Pavement, Color = Color3.fromRGB(150, 146, 140), Parent = route })
	for _, cote in { -1, 1 } do
		part({ Name = "Route", Size = Vector3.new(1.2, 1, longueur), CFrame = repereRoute * CFrame.new(cote * (LARGEUR_ROUTE / 2 + 0.6), -0.25, 0),
			Material = Enum.Material.Slate, Color = Color3.fromRGB(90, 86, 84), Parent = route })
	end
	-- flèches lumineuses douces au milieu, une sur trois
	if i % 3 == 0 then
		part({ Name = "Route", Size = Vector3.new(1, 0.1, 6), CFrame = repereRoute + Vector3.new(0, 0.2, 0),
			Material = Enum.Material.Neon, Color = Color3.fromRGB(120, 200, 255), Transparency = 0.45, Parent = route })
	end
end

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
	t.Font = Enum.Font.LuckiestGuy
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	local trait = Instance.new("UIStroke")
	trait.Thickness = 2.5
	trait.Parent = t
	t.Parent = gui
	return t, gui
end

local function formaterPrix(n)
	local texte = tostring(math.floor(n))
	local avecEspaces = texte:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (avecEspaces:gsub("^ ", "")) .. " $"
end

-- panneau d'amélioration en bois, avec le niveau, l'effet et le prix bien affichés
local function creerPanneauAmelioration(modele, cf, couleur, icone)
	local bois = Color3.fromRGB(120, 82, 50)
	for _, x in { -4.6, 4.6 } do
		part({ Name = "PiedPanneau", Size = Vector3.new(0.8, 9, 0.8), CFrame = cf * CFrame.new(x, 4.5, 0.3), Material = Enum.Material.Wood, Color = bois, Parent = modele })
	end
	local planche = part({ Name = "Panneau", Size = Vector3.new(10, 7, 0.6), CFrame = cf * CFrame.new(0, 6.5, 0), Material = Enum.Material.WoodPlanks,
		Color = Color3.fromRGB(150, 105, 65), Parent = modele })
	part({ Name = "Toit", Size = Vector3.new(11, 0.5, 1.6), CFrame = cf * CFrame.new(0, 10.25, 0.1), Material = Enum.Material.Wood, Color = bois, Parent = modele })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = planche
	local fond = Instance.new("Frame")
	fond.Size = UDim2.new(1, -24, 1, -24)
	fond.Position = UDim2.fromOffset(12, 12)
	fond.BackgroundColor3 = Color3.fromRGB(30, 26, 38)
	fond.Parent = gui
	Instance.new("UICorner", fond).CornerRadius = UDim.new(0, 18)
	local trait = Instance.new("UIStroke")
	trait.Color = couleur
	trait.Thickness = 5
	trait.Parent = fond
	local function ligne(y, h, taille, coul)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Position = UDim2.fromScale(0.05, y)
		t.Size = UDim2.fromScale(0.9, h)
		t.Font = Enum.Font.LuckiestGuy
		t.TextScaled = true
		t.TextColor3 = coul
		local contour = Instance.new("UIStroke")
		contour.Thickness = 2
		contour.Parent = t
		t.Parent = fond
		return t
	end
	local panneau = {
		titre = ligne(0.04, 0.2, 1, couleur),
		niveau = ligne(0.26, 0.13, 1, Color3.fromRGB(220, 220, 230)),
		effet = ligne(0.42, 0.17, 1, Color3.new(1, 1, 1)),
		prix = nil,
		icone = icone,
	}
	-- le prix est écrit sur un bouton vert, comme un bouton à cliquer
	local boutonPrix = Instance.new("Frame")
	boutonPrix.AnchorPoint = Vector2.new(0.5, 0)
	boutonPrix.Position = UDim2.fromScale(0.5, 0.63)
	boutonPrix.Size = UDim2.fromScale(0.72, 0.3)
	boutonPrix.BackgroundColor3 = Color3.fromRGB(60, 190, 80)
	boutonPrix.Parent = fond
	Instance.new("UICorner", boutonPrix).CornerRadius = UDim.new(0.35, 0)
	local traitBouton = Instance.new("UIStroke")
	traitBouton.Color = Color3.fromRGB(25, 100, 40)
	traitBouton.Thickness = 4
	traitBouton.Parent = boutonPrix
	local degradeBouton = Instance.new("UIGradient")
	degradeBouton.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 190))
	degradeBouton.Rotation = 90
	degradeBouton.Parent = boutonPrix
	local textePrix = Instance.new("TextLabel")
	textePrix.BackgroundTransparency = 1
	textePrix.Position = UDim2.fromScale(0.06, 0.1)
	textePrix.Size = UDim2.fromScale(0.88, 0.8)
	textePrix.Font = Enum.Font.LuckiestGuy
	textePrix.TextScaled = true
	textePrix.TextColor3 = Color3.new(1, 1, 1)
	local contourPrix = Instance.new("UIStroke")
	contourPrix.Thickness = 2.5
	contourPrix.Color = Color3.fromRGB(20, 80, 30)
	contourPrix.Parent = textePrix
	textePrix.Parent = boutonPrix
	panneau.prix = textePrix
	panneau.boutonPrix = boutonPrix

	-- on clique directement sur le panneau (seul le propriétaire de la base peut acheter)
	local bouton = Instance.new("ClickDetector")
	bouton.MaxActivationDistance = 0
	bouton.CursorIcon = "rbxasset://textures/Cursors/KeyboardMouse/ArrowCursor.png"
	bouton.Parent = planche
	panneau.bouton = bouton
	function panneau.activer(oui)
		bouton.MaxActivationDistance = oui and 45 or 0
	end
	function panneau.afficher(titre, niveau, effet, prix)
		panneau.titre.Text = titre
		panneau.niveau.Text = niveau
		panneau.effet.Text = effet
		if prix then
			panneau.prix.Text = formaterPrix(prix)
			panneau.boutonPrix.Visible = true
			panneau.boutonPrix.BackgroundColor3 = Color3.fromRGB(60, 190, 80)
			traitBouton.Color = Color3.fromRGB(25, 100, 40)
			contourPrix.Color = Color3.fromRGB(20, 80, 30)
		else
			panneau.prix.Text = "MAX"
			panneau.boutonPrix.BackgroundColor3 = Color3.fromRGB(240, 180, 40)
			traitBouton.Color = Color3.fromRGB(130, 85, 10)
			contourPrix.Color = Color3.fromRGB(110, 70, 10)
		end
	end
	return panneau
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
	-- rebord en pierre grise toute simple (style blocs), un peu plus haut que l'herbe
	local GRIS = Color3.fromRGB(163, 162, 165)
	for _, cote in { { 0, demi + 1, TAILLE_BASE + 4, 2 }, { 0, -demi - 1, TAILLE_BASE + 4, 2 }, { demi + 1, 0, 2, TAILLE_BASE }, { -demi - 1, 0, 2, TAILLE_BASE } } do
		part({ Name = "Bordure", Size = Vector3.new(cote[3], 1.6, cote[4]), CFrame = repere * CFrame.new(cote[1], 0.5, cote[2]),
			Material = Enum.Material.Concrete, Color = GRIS, Parent = modele })
	end
	part({ Name = "Sol", Size = Vector3.new(TAILLE_BASE, 1, TAILLE_BASE), CFrame = repere * CFrame.new(0, 0.5, 0),
		Material = Enum.Material.Grass, Color = Color3.fromRGB(120, 185, 80), Parent = modele })
	-- allée en pierre de l'entrée jusqu'aux socles, et allée des socles
	part({ Name = "Allee", Size = Vector3.new(16, 0.2, TAILLE_BASE * 0.78), CFrame = repere * CFrame.new(0, 1.05, -TAILLE_BASE * 0.11),
		Material = Enum.Material.Cobblestone, Color = Color3.fromRGB(175, 170, 160), Parent = modele })
	part({ Name = "Allee", Size = Vector3.new(TAILLE_BASE * 0.62, 0.2, 16), CFrame = repere * CFrame.new(0, 1.06, TAILLE_BASE * 0.29 - 12),
		Material = Enum.Material.Cobblestone, Color = Color3.fromRGB(175, 170, 160), Parent = modele })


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
		-- lanterne accrochée au pilier par un petit bras
		part({ Name = "Crochet", Size = Vector3.new(0.3, 0.3, 2.2), CFrame = repere * CFrame.new(x, 13.4, -demi - 3.1),
			Material = Enum.Material.Metal, Color = Color3.fromRGB(45, 45, 50), Parent = modele })
		Lanterne.creer(repere * CFrame.new(x, 12, -demi - 4), modele, 1)
	end
	local enseigne = part({ Name = "Enseigne", Size = Vector3.new(28, 5.5, 1), CFrame = repere * CFrame.new(0, 16.5, -demi),
		Material = Enum.Material.Wood, Color = Color3.fromRGB(110, 75, 45), Parent = modele })
	local texteNom = texteSurPart(enseigne, Enum.NormalId.Front, "Base libre")
	-- photo et pseudo du propriétaire, visibles de loin au-dessus de la base
	local affiche = Instance.new("BillboardGui")
	affiche.Size = UDim2.fromOffset(260, 300)
	affiche.StudsOffsetWorldSpace = Vector3.new(0, 55, 0)
	affiche.MaxDistance = 700
	affiche.LightInfluence = 0
	affiche.Enabled = false
	affiche.Parent = enseigne
	local cadre = Instance.new("Frame")
	cadre.AnchorPoint = Vector2.new(0.5, 0)
	cadre.Position = UDim2.fromScale(0.5, 0)
	cadre.Size = UDim2.fromOffset(190, 190)
	cadre.BackgroundColor3 = couleur
	cadre.Parent = affiche
	Instance.new("UICorner", cadre).CornerRadius = UDim.new(1, 0)
	local traitCadre = Instance.new("UIStroke")
	traitCadre.Color = Color3.new(1, 1, 1)
	traitCadre.Thickness = 6
	traitCadre.Parent = cadre
	local photo = Instance.new("ImageLabel")
	photo.AnchorPoint = Vector2.new(0.5, 0.5)
	photo.Position = UDim2.fromScale(0.5, 0.5)
	photo.Size = UDim2.fromScale(0.92, 0.92)
	photo.BackgroundTransparency = 1
	photo.Parent = cadre
	Instance.new("UICorner", photo).CornerRadius = UDim.new(1, 0)
	local pseudo = Instance.new("TextLabel")
	pseudo.Position = UDim2.fromOffset(0, 200)
	pseudo.Size = UDim2.new(1, 0, 0, 70)
	pseudo.BackgroundTransparency = 1
	pseudo.Font = Enum.Font.LuckiestGuy
	pseudo.TextScaled = true
	pseudo.TextColor3 = Color3.new(1, 1, 1)
	local traitPseudo = Instance.new("UIStroke")
	traitPseudo.Thickness = 4
	traitPseudo.Color = couleur:Lerp(Color3.new(0, 0, 0), 0.5)
	traitPseudo.Parent = pseudo
	pseudo.Parent = affiche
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

	-- panneaux d'amélioration là où ils servent :
	-- vitesse de fouille et coins de fouille devant les socles des pets, au fond ;
	-- taille de l'enclos juste à côté de l'enclos.
	local versAllee = CFrame.Angles(0, math.rad(-90), 0)
	local panneaux = {
		vitesse = creerPanneauAmelioration(modele, repere * CFrame.new(-14, 1, 40), Color3.fromRGB(90, 200, 255), ""),
		coin = creerPanneauAmelioration(modele, repere * CFrame.new(14, 1, 40), Color3.fromRGB(255, 190, 80), ""),
		enclos = creerPanneauAmelioration(modele, repere * CFrame.new(-34, 1, -76) * versAllee, Color3.fromRGB(120, 230, 120), ""),
	}

	-- enclos où les pets se baladent, à gauche de l'entrée
	local centreEnclos = repere * CFrame.new(-70, 0, -60)
	local TAILLE_ENCLOS = 56
	local zone = part({ Name = "ZoneEnclos", Size = Vector3.new(TAILLE_ENCLOS, 0.3, TAILLE_ENCLOS), CFrame = centreEnclos * CFrame.new(0, 1.1, 0),
		Material = Enum.Material.Grass, Color = Color3.fromRGB(140, 200, 95), Parent = modele })
	local demiE = TAILLE_ENCLOS / 2
	local function cloture(a, b)
		local longueur = (b - a).Magnitude
		local nombre = math.max(1, math.floor(longueur / 7))
		for p = 0, nombre do
			part({ Name = "PiquetEnclos", Size = Vector3.new(0.6, 3, 0.6), CFrame = centreEnclos * CFrame.new(a:Lerp(b, p / nombre) + Vector3.new(0, 2.5, 0)),
				Material = Enum.Material.Wood, Color = Color3.fromRGB(160, 115, 70), Parent = modele })
		end
		part({ Name = "LisseEnclos", Size = Vector3.new(0.4, 0.5, longueur), CFrame = centreEnclos * CFrame.lookAt((a + b) / 2 + Vector3.new(0, 3.2, 0), b + Vector3.new(0, 3.2, 0)),
			Material = Enum.Material.Wood, Color = Color3.fromRGB(160, 115, 70), Parent = modele })
	end
	cloture(Vector3.new(-demiE, 0, -demiE), Vector3.new(demiE, 0, -demiE))
	cloture(Vector3.new(-demiE, 0, demiE), Vector3.new(demiE, 0, demiE))
	cloture(Vector3.new(-demiE, 0, -demiE), Vector3.new(-demiE, 0, demiE))
	cloture(Vector3.new(demiE, 0, -demiE), Vector3.new(demiE, 0, -6))
	cloture(Vector3.new(demiE, 0, 6), Vector3.new(demiE, 0, demiE))
	local petsEnclos = Instance.new("Folder")
	petsEnclos.Name = "EnclosPets" -- les joueurs affichent et animent ces pets chez eux
	petsEnclos.Parent = zone

	return {
		panneaux = panneaux, petsEnclos = petsEnclos, affiche = affiche, photo = photo, pseudo = pseudo,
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
	label.Font = Enum.Font.LuckiestGuy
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
	nom.Font = Enum.Font.LuckiestGuy
	nom.TextScaled = true
	nom.Text = geode and ("" .. Config.OEUFS[geode].nom .. " !") or tresor.nom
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

	-- le pet qui creuse
	local position = centre + Vector3.new(0, 0.2, 0)
	local pet = ModelesPets.creer(Color3.fromRGB(200, 200, 200), 1.3)
	pet:PivotTo(CFrame.lookAt(position, position + (base.modele.Sol.Position - centre) * Vector3.new(1, 0, 1)))
	pet.Parent = socle.trou
	local poussiere = Instance.new("ParticleEmitter")
	poussiere.Color = ColorSequence.new(Color3.fromRGB(120, 90, 60))
	poussiere.Size = NumberSequence.new(0.6, 0)
	poussiere.Lifetime = NumberRange.new(0.4, 0.7)
	poussiere.Speed = NumberRange.new(6, 10)
	poussiere.SpreadAngle = Vector2.new(50, 50)
	poussiere.EmissionDirection = Enum.NormalId.Top
	poussiere.Rate = 0
	poussiere.Parent = socle.trou
	socle.pet = pet
	socle.poussiere = poussiere
	socle.positionPet = pet:GetPivot()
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
						for _, morceau in socle.pet:GetChildren() do
							morceau.Transparency = 0
						end
						local forme = Config.PETS_PAR_NOM[pet.nom] and Config.PETS_PAR_NOM[pet.nom].forme or "chat"
						if socle.pet:GetAttribute("Forme") ~= forme then
							local ancien = socle.pet
							socle.pet = ModelesPets.creer(infos.couleur, 1.3, forme)
							socle.pet:PivotTo(socle.positionPet)
							socle.pet.Parent = socle.trou
							ancien:Destroy()
						end
						ModelesPets.colorer(socle.pet, infos.couleur)
						socle.etiquette.Text = pet.nom
						socle.etiquette.TextColor3 = infos.couleur
						task.spawn(function()
							-- petits coups de pelle : le pet saute et projette de la terre
							for _ = 1, 3 do
								for i = 0, 8 do
									local hauteur = math.sin(i / 8 * math.pi) * 1.4
									local penche = math.sin(i / 8 * math.pi) * math.rad(-20)
									socle.pet:PivotTo(socle.positionPet * CFrame.new(0, hauteur, 0) * CFrame.Angles(penche, 0, 0))
									task.wait(1 / 30)
								end
								socle.poussiere:Emit(6)
								task.wait(0.05)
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
							trouvaille(socle.pet.PrimaryPart, tresor, valeur, geode)
							Sons.jouerSur(socle.pet.PrimaryPart, "Trouvaille", geode and 0.7 or 1.2)
						end)
					else
						for _, morceau in socle.pet:GetChildren() do
							morceau.Transparency = 0.8
						end
						socle.etiquette.Text = "Aucun pet"
						socle.etiquette.TextColor3 = Color3.fromRGB(200, 200, 200)
					end
				end
			end
			local ameliorations = joueur:FindFirstChild("Ameliorations")
			local niveau = ameliorations and ameliorations:FindFirstChild("Vitesse") and ameliorations.Vitesse.Value or 0
			task.wait(Config.VITESSES[math.clamp(niveau + 1, 1, #Config.VITESSES)])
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

-- ===== Enclos : les pets se baladent (animés par chaque joueur) et rapportent un peu d'argent =====
local function lancerEnclos(base, joueur, argent)
	task.spawn(function()
		local compteur = 0
		while base.proprietaire == joueur do
			local ameliorations = joueur:FindFirstChild("Ameliorations")
			local niveau = ameliorations and ameliorations.Enclos.Value or 0
			local maximum = Config.ENCLOS[math.clamp(niveau + 1, 1, #Config.ENCLOS)]
			local pets = meilleursPets(joueur)
			local nombreSocles = ameliorations and ameliorations.Socles.Value or 1
			-- d'abord les pets qui ne fouillent pas, puis on complète avec les autres
			local choisis = {}
			for k = nombreSocles + 1, #pets do
				if #choisis < maximum then
					table.insert(choisis, pets[k])
				end
			end
			for k = 1, math.min(nombreSocles, #pets) do
				if #choisis < maximum then
					table.insert(choisis, pets[k])
				end
			end
			-- mettre à jour la liste visible
			for k = 1, math.max(maximum, #base.petsEnclos:GetChildren()) do
				local valeur = base.petsEnclos:FindFirstChild(tostring(k))
				if choisis[k] then
					if not valeur then
						valeur = Instance.new("StringValue")
						valeur.Name = tostring(k)
						valeur.Parent = base.petsEnclos
					end
					valeur.Value = choisis[k].nom
				elseif valeur then
					valeur:Destroy()
				end
			end
			-- toutes les 10 secondes, chaque pet de l'enclos rapporte selon sa rareté
			compteur += 1
			if compteur % 5 == 0 then
				local gain = 0
				for _, pet in choisis do
					gain += math.ceil(Config.RARETES[pet.rarete].force)
				end
				argent.Value += gain
			end
			task.wait(2)
		end
	end)
end

-- ===== Attribution des bases =====
local function donnerBase(joueur)
	local stats = joueur:WaitForChild("leaderstats")
	local argent = stats:WaitForChild("Argent")
	local ameliorations = joueur:WaitForChild("Ameliorations")
	local nombreSocles = ameliorations:WaitForChild("Socles")
	local aFontaine = ameliorations:WaitForChild("Fontaine")
	local niveauVitesse = ameliorations:WaitForChild("Vitesse")
	local niveauEnclos = ameliorations:WaitForChild("Enclos")

	for _, base in bases do
		if base.proprietaire == nil then
			base.proprietaire = joueur
			base.texteNom.Text = "Base de " .. joueur.DisplayName
			base.photo.Image = "rbxthumb://type=AvatarHeadShot&id=" .. joueur.UserId .. "&w=420&h=420"
			base.pseudo.Text = joueur.DisplayName
			base.affiche.Enabled = true
			joueur:SetAttribute("Base", base.modele.Name)

			local function rafraichir()
				for s = 1, #SOCLES do
					local socle = base.socles[s]
					if s <= nombreSocles.Value then
						activerSocle(base, s, argent)
					elseif s == nombreSocles.Value + 1 then
						socle.bouton.Enabled = true
						socle.etiquette.Text = "Verrouillé : " .. SOCLES[s].prix .. " $"
					else
						socle.bouton.Enabled = false
						socle.etiquette.Text = ""
					end
				end
				-- panneaux
				local nv = niveauVitesse.Value
				base.panneaux.vitesse.afficher("Vitesse de fouille", "Niveau " .. nv .. " / " .. #Config.PRIX_VITESSE,
					Config.VITESSES[nv + 1] .. " s" .. (Config.VITESSES[nv + 2] and ("  >  " .. Config.VITESSES[nv + 2] .. " s") or ""), Config.PRIX_VITESSE[nv + 1])
				base.panneaux.vitesse.activer(Config.PRIX_VITESSE[nv + 1] ~= nil)
				local ns = nombreSocles.Value
				base.panneaux.coin.afficher("Coins de fouille", ns .. " / " .. #SOCLES .. " débloqués",
					SOCLES[ns + 1] and ("Coin " .. (ns + 1) .. " : un pet de plus") or "Tous débloqués", SOCLES[ns + 1] and SOCLES[ns + 1].prix)
				base.panneaux.coin.activer(SOCLES[ns + 1] ~= nil)
				local ne = niveauEnclos.Value
				base.panneaux.enclos.afficher("Enclos à pets", "Niveau " .. ne .. " / " .. #Config.PRIX_ENCLOS,
					Config.ENCLOS[ne + 1] .. " pets" .. (Config.ENCLOS[ne + 2] and ("  >  " .. Config.ENCLOS[ne + 2] .. " pets") or ""), Config.PRIX_ENCLOS[ne + 1])
				base.panneaux.enclos.activer(Config.PRIX_ENCLOS[ne + 1] ~= nil)
				if aFontaine.Value then
					construireFontaine(base, argent)
				else
					base.boutonFontaine.Enabled = nombreSocles.Value >= #SOCLES
					base.texteFontaine.Text = nombreSocles.Value >= #SOCLES and ("Fontaine : " .. FONTAINE.prix .. " $")
						or "Fontaine verrouillée (débloque les 5 coins de fouille)"
				end
			end

			local function acheter(prix, appliquer)
				if argent.Value < prix then
					local remotes = ReplicatedStorage:FindFirstChild("Remotes")
					local notification = remotes and remotes:FindFirstChild("Notification")
					if notification then
						notification:FireClient(joueur, "Pas assez d'argent : il te manque " .. formaterPrix(prix - argent.Value))
					end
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
			table.insert(base.connexions, base.panneaux.vitesse.bouton.MouseClick:Connect(function(qui)
				local prix = Config.PRIX_VITESSE[niveauVitesse.Value + 1]
				if qui == joueur and prix then
					acheter(prix, function()
						niveauVitesse.Value += 1
					end)
				end
			end))
			table.insert(base.connexions, base.panneaux.coin.bouton.MouseClick:Connect(function(qui)
				local s = nombreSocles.Value + 1
				if qui == joueur and SOCLES[s] then
					acheter(SOCLES[s].prix, function()
						nombreSocles.Value = s
					end)
				end
			end))
			table.insert(base.connexions, base.panneaux.enclos.bouton.MouseClick:Connect(function(qui)
				local prix = Config.PRIX_ENCLOS[niveauEnclos.Value + 1]
				if qui == joueur and prix then
					acheter(prix, function()
						niveauEnclos.Value += 1
					end)
				end
			end))
			table.insert(base.connexions, niveauVitesse.Changed:Connect(rafraichir))
			table.insert(base.connexions, niveauEnclos.Changed:Connect(rafraichir))
			table.insert(base.connexions, nombreSocles.Changed:Connect(rafraichir))
			table.insert(base.connexions, aFontaine.Changed:Connect(rafraichir))
			rafraichir()
			lancerFouille(base, joueur, argent)
			lancerEnclos(base, joueur, argent)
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
			base.affiche.Enabled = false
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
			for _, panneau in base.panneaux do
				panneau.afficher("Base libre", "", "", nil)
				panneau.boutonPrix.Visible = false
				panneau.activer(false)
			end
			base.petsEnclos:ClearAllChildren()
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
