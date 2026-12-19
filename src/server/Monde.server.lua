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

local RAYON_PLACE = 82 -- place du centre (rapetissée encore de 15 % : demandé)
local RAYON_BASES = 340 -- bases rapprochées du centre (carte beaucoup plus petite)
local NOMBRE_BASES = 8
local TAILLE_BASE = 240
-- la base est plus courte : de l'entrée (z = -120) jusqu'au muret du fond (z = 20), dans le repère de la base
local BASE_DEMI_X = 76 -- base rétrécie sur les côtés (nouveau schéma), symétrique
local BASE_Z_AVANT = -120
local BASE_Z_FOND = 20
local RAYON_FORET = { 378, 430 }
local RAYON_MONTAGNES = { 465, 670 } -- la falaise commence juste derrière la forêt, derrière les bases
-- la carte est ronde : rien au-delà de ce rayon (plus de coins carrés, beaucoup moins de terrain à afficher)
local RAYON_CARTE = 1136
-- (plus de lac : son rond de sable sans eau était laid)

-- Améliorations de base : chaque coin de fouille débloqué fait creuser un pet de plus
-- (les meilleurs pets du sac sont placés automatiquement)
-- 1 pet au départ, jusqu'à 10 pets dans l'enclos. Le 2e coûte 1 000 $, le 10e 1 trillion (1 000 milliards).
local SOCLES = {
	{ prix = 0 },
	{ prix = 1000 },
	{ prix = 15000 },
	{ prix = 200000 },
	{ prix = 2500000 },
	{ prix = 30000000 },
	{ prix = 400000000 },
	{ prix = 5000000000 },
	{ prix = 75000000000 },
	{ prix = 1000000000000 },
}
local FONTAINE = { prix = 100000, gain = 150 }
local DELAI_PRODUCTION = 2 -- secondes

local COULEURS_BASES = {
	Color3.fromRGB(230, 70, 70), Color3.fromRGB(70, 140, 240), Color3.fromRGB(80, 200, 100), Color3.fromRGB(250, 190, 50),
	Color3.fromRGB(170, 90, 230), Color3.fromRGB(250, 130, 40), Color3.fromRGB(60, 200, 200), Color3.fromRGB(240, 110, 180),
}

local hasard = Random.new(2026) -- même carte à chaque fois
local terrain = workspace.Terrain

-- chantiers du décor construits en arrière-plan (falaises, forêt, fleurs...) : quand tout est fini,
-- workspace reçoit « MondeComplet » et le nombre de pièces, et l'écran de chargement attend que tout soit arrivé
local chantiers = 0
local function chantierCommence()
	chantiers += 1
end
local function chantierFini()
	chantiers -= 1
end
-- le script lui-même compte comme un chantier jusqu'à sa dernière ligne : sinon « MaCarte » pouvait être
-- appliquée trop tôt (pendant le relief), avant que les arbres et les chemins générés existent, et tout était en double
chantierCommence()
-- ===== Ma carte : le décor que tu as figé dans Studio =====
-- Pendant un test (F5), copie un groupe du décor (ex. Workspace > Carte > Foret), arrête le test et colle-le
-- dans un dossier « MaCarte » de Workspace. Ensuite tu peux bouger, enlever ou ajouter ce que tu veux dedans
-- en mode édition : au lancement, le jeu garde TA version et jette celle qu'il vient de générer.
-- (seulement le décor : la place, les bases, les boutiques et les machines restent faites par les scripts)
local DECOR_FIGEABLE = {
	Foret = true, -- arbres, buissons, rochers et fleurs de la prairie
	ForetMontagne = true, -- arbres sur les montagnes
	DetailsMontagne = true, -- rochers et buissons sur les montagnes
	FalaisesCartoon = true, -- falaises
	Montagnes = true, -- montagnes
	Chemins = true, -- chemins, marches et lampadaires
	Route = true, -- route autour de la place
}
local function appliquerMaCarte()
	local maCarte = workspace:FindFirstChild("MaCarte")
	if not maCarte then
		return
	end
	local carte = workspace:FindFirstChild("Carte")
	for _, fige in maCarte:GetChildren() do
		if not DECOR_FIGEABLE[fige.Name] then
			continue -- un objet que tu as ajouté toi-même : il reste tel quel dans MaCarte
		end
		-- la version générée (dans Carte, ou directement dans Workspace) est remplacée par la tienne
		local genere = carte and carte:FindFirstChild(fige.Name)
		if not genere and fige.Name ~= "Foret" then
			genere = workspace:FindFirstChild(fige.Name)
		end
		local parent = genere and genere.Parent or carte or workspace
		if genere then
			genere:Destroy()
		end
		for _, d in fige:GetDescendants() do
			if d:IsA("LuaSourceContainer") then
				d:Destroy() -- pas de script caché dans le décor
			end
		end
		fige.Parent = parent
		print(("[MaCarte] %s : ta version remplace celle du script"):format(fige.Name))
	end
end

task.spawn(function()
	task.wait(2)
	local debut = os.clock()
	while chantiers > 0 and os.clock() - debut < 180 do -- (sécurité : si un chantier plante, le jeu démarre quand même)
		task.wait(0.5)
	end
	task.wait(1)
	appliquerMaCarte()
	-- OPTIMISATION : le décor ne sert qu'à être regardé. Aucune pièce n'a besoin de détecter un contact,
	-- et les petites pièces (fleurs, buissons, cailloux) et tout le décor lointain ne font plus d'ombre.
	local LOINTAIN = { ForetMontagne = true, DetailsMontagne = true, Montagnes = true, FalaisesCartoon = true }
	local carteDecor = workspace:FindFirstChild("Carte")
	for nom in DECOR_FIGEABLE do
		local groupe = (carteDecor and carteDecor:FindFirstChild(nom)) or workspace:FindFirstChild(nom)
		if groupe then
			for _, d in groupe:GetDescendants() do
				if d:IsA("BasePart") then
					d.CanTouch = false
					if LOINTAIN[nom] or math.max(d.Size.X, d.Size.Y, d.Size.Z) < 6 then
						d.CastShadow = false
					end
				elseif d:IsA("PointLight") or d:IsA("SpotLight") then
					d.Shadows = false
				end
			end
		end
	end
	local total = 0
	for _, d in workspace:GetDescendants() do
		local modele = d:IsA("BasePart") and d:FindFirstAncestorWhichIsA("Model")
		if d:IsA("BasePart") and not (modele and modele:FindFirstChildOfClass("Humanoid")) then -- (sans les personnages)
			total += 1
		end
	end
	workspace:SetAttribute("PiecesMonde", total)
	workspace:SetAttribute("MondeComplet", true)
	print(("[Monde] décor fini : %d pièces"):format(total))
end)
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
spawn.Position = Vector3.new(0, 0, 66)
spawn.Transparency = 1
spawn.CanCollide = false -- invisible : on ne doit pas buter dessus
spawn.CanQuery = false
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
couleurs.Saturation = 0.1
couleurs.Contrast = 0.08
couleurs.TintColor = Color3.fromRGB(255, 251, 245) -- très légèrement chaud
couleurs.Parent = Lighting
-- eau plus réaliste (lac et fontaine)
terrain.WaterColor = Color3.fromRGB(40, 110, 140)
terrain.WaterTransparency = 0.75
terrain.WaterReflectance = 0.6
terrain.WaterWaveSize = 0.08
terrain.WaterWaveSpeed = 6
local atmosphere = Instance.new("Atmosphere")
-- un voile très léger qui ne se voit que de loin : les montagnes au fond prennent une teinte bleutée (profondeur)
-- (plus épais qu'avant : les montagnes au loin sont dans un brouillard léger, on ne les voit plus trop nettement)
atmosphere.Density = 0.32
atmosphere.Offset = 0.12
atmosphere.Haze = 1.8
atmosphere.Glare = 0
atmosphere.Color = Color3.fromRGB(200, 220, 255)
atmosphere.Decay = Color3.fromRGB(150, 175, 215)
atmosphere.Parent = Lighting
local bloom = Instance.new("BloomEffect")
bloom.Intensity = 0.1
bloom.Size = 28
bloom.Threshold = 1.8
bloom.Parent = Lighting
local rayonsSoleil = Instance.new("SunRaysEffect")
rayonsSoleil.Intensity = 0.06
rayonsSoleil.Parent = Lighting
Lighting.ClockTime = 15
Lighting.GeographicLatitude = 35

-- ===== Sol =====
-- On utilise l'herbe « LeafyGrass » : elle n'a pas de brins 3D,
-- donc elle est belle et pareille partout sur la carte, sans zone autour du joueur.
terrain:SetMaterialColor(Enum.Material.LeafyGrass, Color3.fromRGB(104, 160, 70))
terrain:SetMaterialColor(Enum.Material.Rock, Color3.fromRGB(165, 155, 140))
terrain:SetMaterialColor(Enum.Material.Snow, Color3.fromRGB(240, 245, 250))
-- sol plat et rond : un disque d'herbe, puis on vide tout ce qui dépasse au-dessus de la hauteur voulue
-- (le disque seul laissait une couche d'herbe plus haute : tout était à moitié enterré)
local function solPlat(haut)
	terrain:FillCylinder(CFrame.new(0, haut - 6, 0), 16, RAYON_CARTE + 8, Enum.Material.LeafyGrass)
	terrain:FillBlock(CFrame.new(0, haut + 60, 0), Vector3.new((RAYON_CARTE + 40) * 2, 120, (RAYON_CARTE + 40) * 2), Enum.Material.Air)
end
-- terrain figé dans Studio (attribut « TerrainFige » sur Workspace > Terrain) : le script n'y touche plus du tout,
-- donc tes collines, trous et peintures de terrain restent comme tu les as faits
local TERRAIN_FIGE = terrain:GetAttribute("TerrainFige") == true
if not TERRAIN_FIGE then
	solPlat(0)
end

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
if math.abs(SOL) > 0.1 and not TERRAIN_FIGE then
	terrain:Clear()
	solPlat(-SOL)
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
		coin.CanCollide = true -- solide : on ne traverse plus les montagnes
		coin.CastShadow = false
		coin.CanQuery = true -- les arbres ne poussent pas dedans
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
-- roche brun-gris foncé et neige un peu bleutée : moins de contraste, pas de mélange bizarre
local ROCHE = { Color3.fromRGB(112, 104, 95), Color3.fromRGB(104, 97, 90), Color3.fromRGB(120, 111, 100), Color3.fromRGB(98, 92, 86) }
local ROCHE_CLAIRE = { Color3.fromRGB(150, 144, 138), Color3.fromRGB(160, 155, 150) }
local NEIGE = { Color3.fromRGB(232, 236, 242), Color3.fromRGB(224, 229, 237), Color3.fromRGB(238, 241, 246) }
local HERBE = { Color3.fromRGB(86, 122, 64), Color3.fromRGB(94, 128, 70), Color3.fromRGB(80, 114, 60), Color3.fromRGB(100, 132, 72) }
local TERRE = Color3.fromRGB(122, 108, 88)

-- une couleur un peu plus claire ou plus foncée pour chaque facette : ça donne du relief
local function nuance(couleur)
	local t = hasardMontagnes:NextNumber(-0.045, 0.045)
	return t > 0 and couleur:Lerp(Color3.new(1, 1, 1), t) or couleur:Lerp(Color3.new(0, 0, 0), -t)
end
local function auHasard(liste)
	return liste[hasardMontagnes:NextInteger(1, #liste)]
end

-- montagne en anneaux successifs : plus d'anneaux = plus de facettes et plus de détails
local NIVEAUX_DETAIL = { { 0, 1 }, { 0.1, 0.9 }, { 0.2, 0.8 }, { 0.31, 0.69 }, { 0.42, 0.58 }, { 0.53, 0.47 }, { 0.64, 0.36 }, { 0.75, 0.25 }, { 0.86, 0.14 } }
local NIVEAUX_LOIN = { { 0, 1 }, { 0.2, 0.8 }, { 0.4, 0.6 }, { 0.6, 0.4 }, { 0.8, 0.2 } }
local function montagne(centre, hauteur, rayon, detail)
	local NIVEAUX = detail >= 3 and NIVEAUX_DETAIL or detail == 2 and { { 0, 1 }, { 0.16, 0.84 }, { 0.33, 0.67 }, { 0.5, 0.5 }, { 0.66, 0.35 }, { 0.82, 0.19 } } or NIVEAUX_LOIN
	local cotes = detail >= 3 and hasardMontagnes:NextInteger(13, 15) or detail == 2 and hasardMontagnes:NextInteger(10, 12) or 9
	local sommet = centre + Vector3.new(hasardMontagnes:NextNumber(-0.12, 0.12) * rayon, hauteur, hasardMontagnes:NextNumber(-0.12, 0.12) * rayon)
	local anneaux = {}
	local depart = hasardMontagnes:NextNumber(0, math.pi * 2)
	-- chaque montagne a sa propre forme : des crêtes qui ressortent et des ravins
	local bosses = {}
	for k = 1, cotes do
		bosses[k] = hasardMontagnes:NextNumber(0.82, 1.22)
	end
	for n, niveau in NIVEAUX do
		anneaux[n] = {}
		for k = 1, cotes do
			local a = depart + k / cotes * math.pi * 2 + hasardMontagnes:NextNumber(-0.1, 0.1)
			local direction = Vector3.new(math.sin(a), 0, math.cos(a))
			-- les crêtes (côtés pairs) ressortent plus en montant, ça fait des arêtes rocheuses
			local crete = (k % 2 == 0) and (1 + 0.12 * niveau[1]) or (1 - 0.08 * niveau[1])
			local r = rayon * niveau[2] * bosses[k] * crete * hasardMontagnes:NextNumber(0.9, 1.1)
			local y = niveau[1] * hauteur + (n > 1 and hasardMontagnes:NextNumber(-0.05, 0.05) * hauteur or -6)
			anneaux[n][k] = centre:Lerp(Vector3.new(sommet.X, centre.Y, sommet.Z), niveau[1]) + direction * r + Vector3.new(0, y, 0)
		end
	end
	local colline = hauteur < 180
	-- limite de la neige propre à chaque montagne (nette : neige au-dessus, roche en dessous)
	local limiteNeige = hauteur * hasardMontagnes:NextNumber(0.6, 0.7)
	local limiteHerbe = hauteur * hasardMontagnes:NextNumber(colline and 0.5 or 0.12, colline and 0.7 or 0.22)
	local function couleurFacette(a, b, c)
		local y = (a.Y + b.Y + c.Y) / 3 - centre.Y
		local normale = (b - a):Cross(c - a).Unit
		local raide = math.abs(normale.Y) < 0.45
		if not colline and hauteur > 230 then
			if y > limiteNeige and not (raide and y < limiteNeige + hauteur * 0.08) then
				return nuance(auHasard(NEIGE))
			elseif y > limiteNeige - hauteur * 0.07 then
				-- une bande de roche claire juste sous la neige : la transition est douce
				return nuance(auHasard(ROCHE_CLAIRE))
			end
		end
		if y < limiteHerbe and not raide then
			return nuance(colline and auHasard(HERBE) or auHasard(HERBE):Lerp(TERRE, 0.35))
		end
		if colline and y < limiteHerbe * 1.3 then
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
	for _ = 1, detail >= 3 and hasardMontagnes:NextInteger(4, 7) or 2 do
		local a = hasardMontagnes:NextNumber(0, math.pi * 2)
		local taille = hasardMontagnes:NextNumber(8, 22)
		local p = centre + Vector3.new(math.sin(a), 0, math.cos(a)) * rayon * hasardMontagnes:NextNumber(0.95, 1.1)
		local roc = Instance.new("Part")
		roc.Name = "Rocher"
		roc.Anchored = true
		roc.CanCollide = true
		roc.CastShadow = false
		roc.Material = Enum.Material.Slate
		roc.Color = nuance(auHasard(ROCHE))
		roc.Size = Vector3.new(taille, taille * 0.7, taille * 0.9)
		roc.CFrame = CFrame.new(p + Vector3.new(0, taille * 0.15, 0)) * CFrame.Angles(hasardMontagnes:NextNumber(-0.4, 0.4), a, hasardMontagnes:NextNumber(-0.4, 0.4))
		roc.Parent = montagnes
	end
end

-- ===== Falaise et montagnes : un vrai relief lisse en terrain (carte de hauteurs) =====
-- Tout est calculé colonne par colonne (une colonne tous les 4 studs) puis écrit d'un coup avec WriteVoxels.
-- Le remplissage de chaque voxel suit la DISTANCE à la surface (pas seulement la hauteur) : même les parois
-- très raides restent lisses, sans les facettes « carton plié » de la roche Roblox.
-- • la falaise : une paroi lisse et raide tout autour de la carte (même place qu'avant), avec des strates
--   plus sombres, et un plateau d'herbe vallonné en haut ;
-- • derrière : de vraies chaînes de montagnes (bruit « en crêtes » : arêtes, vallées, cols), de plus en plus hautes ;
-- • les couleurs suivent l'altitude et la pente : herbe et terre en bas, roche lisse sur les pentes raides,
--   neige au-dessus de la limite des neiges (qui ondule).
terrain:SetMaterialColor(Enum.Material.Slate, Color3.fromRGB(132, 124, 114))
terrain:SetMaterialColor(Enum.Material.Basalt, Color3.fromRGB(98, 92, 88))
terrain:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(96, 146, 66))
terrain:SetMaterialColor(Enum.Material.Mud, Color3.fromRGB(112, 96, 74))
local HAUT_FALAISE = 105
local HAUTEUR_MONTAGNES = 430 -- hauteur des plus hauts sommets au-dessus du plateau
local LIMITE_NEIGE = HAUT_FALAISE + 215
local LIMITE_ARBRES = HAUT_FALAISE + 150
local reliefTerrain = {}
do
	local R = DEBUT_MONTAGNES
	local MAX = math.ceil((R + 600) / 128) * 128 -- (multiple de 128 : les tuiles tombent sur la grille du terrain) jusqu'où le relief est dessiné (au-delà, on ne le voit plus derrière les sommets)
	local RES = 4
	local noise = math.noise
	local function lisse(t)
		t = math.clamp(t, 0, 1)
		return t * t * (3 - 2 * t)
	end
	-- crêtes : 1 - |bruit|, au carré : des arêtes fines et des vallées larges, comme de vraies montagnes
	local function cretes(x, z)
		local total, poids, freq, amp = 0, 0, 1 / 300, 1
		for octave = 1, 4 do
			local n = 1 - math.abs(noise(x * freq, z * freq, octave * 13.7))
			total += n * n * amp
			poids += amp
			freq *= 2.05
			amp *= 0.48
		end
		return total / poids
	end
	local function hauteur(x, z)
		local r = math.sqrt(x * x + z * z)
		local a = math.atan2(z, x)
		-- bord de la falaise : la même place qu'avant, qui ondule doucement
		local bord = R + noise(math.cos(a) * 4, math.sin(a) * 4, 3.1) * 9 + noise(math.cos(a) * 18, math.sin(a) * 18, 7.3) * 3
		local d = r - bord
		if d < -6 or r > RAYON_CARTE then
			return nil, d
		end
		local hautFalaise = HAUT_FALAISE + noise(math.cos(a) * 6, math.sin(a) * 6, 11.9) * 9
		-- paroi raide mais lisse (sur 16 studs), avec une petite corniche à mi-hauteur par endroits
		local h = lisse(d / 16) * hautFalaise
		h += math.max(0, noise(math.cos(a) * 25, math.sin(a) * 25, 5.5)) * 10 * lisse((d - 2) / 6) * (1 - lisse((d - 10) / 6))
		-- plateau vallonné
		local plateau = lisse((d - 14) / 30)
		h += plateau * (noise(x / 90, z / 90, 21.1) * 10 + noise(x / 35, z / 35, 4.4) * 3)
		-- montagnes : elles montent derrière le plateau, de plus en plus hautes en s'éloignant
		local m = math.clamp((d - 90) / 230, 0, 1) -- (montagnes plus proches : carte plus petite)
		if m > 0 then
			local force = m ^ 1.4 * (0.75 + 0.35 * noise(x / 700, z / 700, 31.7))
			h += force * HAUTEUR_MONTAGNES * cretes(x, z)
			-- quelques gros massifs en plus (silhouette variée)
			h += force * 120 * math.max(0, noise(x / 420, z / 420, 41.3))
		end
		-- tout au bord de la carte ronde, le relief redescend doucement jusqu'au sol (pas de mur coupé net)
		h *= 1 - lisse((r - (RAYON_CARTE - 140)) / 140)
		return h, d
	end
	reliefTerrain.hauteur = hauteur

	local TUILE = 16 -- colonnes par tuile (64 studs)
	local debutX = -MAX
	local nombre = math.ceil(2 * MAX / (TUILE * RES))
	if TERRAIN_FIGE then
		nombre = 0 -- terrain figé : le relief est déjà dans la place, on ne le réécrit pas
	end
	local tuilesFaites = 0
	for tx = 0, nombre - 1 do
		for tz = 0, nombre - 1 do
			local x0 = debutX + tx * TUILE * RES
			local z0 = debutX + tz * TUILE * RES
			-- tuile entièrement dans la carte (loin du bord de la falaise) : rien à faire
			local plusLoin = math.sqrt(math.max(math.abs(x0), math.abs(x0 + TUILE * RES)) ^ 2 + math.max(math.abs(z0), math.abs(z0 + TUILE * RES)) ^ 2)
			if plusLoin < R - 30 then
				continue
			end
			-- tuile entièrement hors de la carte ronde (les coins) : rien à faire
			local procheX = math.max(0, math.max(x0, -(x0 + TUILE * RES)))
			local procheZ = math.max(0, math.max(z0, -(z0 + TUILE * RES)))
			if math.sqrt(procheX ^ 2 + procheZ ^ 2) > RAYON_CARTE then
				continue
			end
			-- hauteurs des colonnes (avec une colonne de bord tout autour pour la pente)
			local H = {}
			local maxH, aEcrire, garder = -1e9, false, false
			for i = 0, TUILE + 1 do
				H[i] = {}
				for k = 0, TUILE + 1 do
					local x = x0 + (i - 0.5) * RES
					local z = z0 + (k - 0.5) * RES
					local h = hauteur(x, z)
					H[i][k] = h or false
					if h then
						maxH = math.max(maxH, h)
						if i >= 1 and i <= TUILE and k >= 1 and k <= TUILE then
							aEcrire = true
						end
					elseif i >= 1 and i <= TUILE and k >= 1 and k <= TUILE then
						garder = true
					end
				end
			end
			if not aEcrire then
				continue
			end
			local yBas = -12
			local yHaut = math.ceil((maxH + 12) / RES) * RES
			local region = Region3.new(Vector3.new(x0, yBas, z0), Vector3.new(x0 + TUILE * RES, yHaut, z0 + TUILE * RES))
			local materiaux, remplissage
			if garder then
				materiaux, remplissage = terrain:ReadVoxels(region, RES)
			else
				materiaux, remplissage = {}, {}
			end
			local nbY = (yHaut - yBas) / RES
			for i = 1, TUILE do
				materiaux[i] = materiaux[i] or {}
				remplissage[i] = remplissage[i] or {}
				local mi, ri = materiaux[i], remplissage[i]
				for j = 1, nbY do
					mi[j] = mi[j] or {}
					ri[j] = ri[j] or {}
				end
				for k = 1, TUILE do
					local h = H[i][k]
					if h then
						local x = x0 + (i - 0.5) * RES
						local z = z0 + (k - 0.5) * RES
						-- pente (studs de montée par stud) d'après les colonnes voisines
						local hx1, hx0 = H[i + 1][k] or 0, H[i - 1][k] or 0
						local hz1, hz0 = H[i][k + 1] or 0, H[i][k - 1] or 0
						local gx, gz = (hx1 - hx0) / (2 * RES), (hz1 - hz0) / (2 * RES)
						local pente = math.sqrt(gx * gx + gz * gz)
						local facteur = math.sqrt(1 + pente * pente)
						-- matière de surface selon l'altitude et la pente
						local ondulation = noise(x / 120, z / 120, 3.3) * 1.5
						local neige = LIMITE_NEIGE + noise(x / 140, z / 140, 61.2) * 45
						local surface
						if h > neige and pente < 2.4 then
							surface = Enum.Material.Snow
						elseif pente > 1.15 then
							surface = nil -- roche (avec strates, voir plus bas)
						elseif pente > 0.7 then
							surface = noise(x / 30, z / 30, 9.9) > 0 and Enum.Material.Ground or Enum.Material.Mud
						elseif h > LIMITE_ARBRES + 40 then
							surface = noise(x / 40, z / 40, 2.2) > 0.25 and Enum.Material.Ground or Enum.Material.Grass
						else
							surface = noise(x / 45, z / 45, 2.2) > 0.42 and Enum.Material.Ground or Enum.Material.LeafyGrass
						end
						for j = 1, nbY do
							local y = yBas + (j - 0.5) * RES
							local occ = math.clamp(0.5 + (h - y) / facteur / RES, 0, 1)
							local m
							if occ <= 0 then
								m = Enum.Material.Air
							elseif surface and h - y < 6 then
								m = surface
							elseif h - y > 8 * facteur then
								m = Enum.Material.Slate -- l'intérieur ne se voit jamais
							else
								-- roche lisse en couches : ardoise claire et basalte sombre en bandes qui ondulent
								m = noise(y / 16 + ondulation, x / 400, z / 400) > 0.22 and Enum.Material.Basalt or Enum.Material.Slate
							end
							materiaux[i][j][k] = m
							remplissage[i][j][k] = occ
						end
					elseif not garder then
						for j = 1, nbY do
							materiaux[i][j][k] = Enum.Material.Air
							remplissage[i][j][k] = 0
						end
					end
				end
			end
			pcall(function()
				terrain:WriteVoxels(region, RES, materiaux, remplissage)
			end)
			tuilesFaites += 1
			if tuilesFaites % 3 == 0 then
				task.wait() -- on laisse respirer le serveur
			end
		end
	end
	print(("[Relief] %d morceaux de falaise et de montagnes écrits"):format(tuilesFaites))
end

terrain:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(140, 120, 92))

-- nuages dans le ciel (les nuages de Roblox, hauts et doux)
local nuagesCiel = terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
nuagesCiel.Cover = 0.58
nuagesCiel.Density = 0.42
nuagesCiel.Color = Color3.fromRGB(255, 255, 255)
nuagesCiel.Enabled = true
nuagesCiel.Parent = terrain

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

terrain:SetMaterialColor(Enum.Material.Sand, Color3.fromRGB(214, 190, 140))

-- ===== Falaises cartoon tout autour de la carte =====
-- De grosses colonnes de roche arrondies (gris-violet), serrées les unes contre les autres devant la paroi,
-- avec un chapeau d'herbe bien vert qui déborde en boules : simple et mignon, pas réaliste.
-- Une rangée haute (le bord du plateau) et une rangée plus basse devant, pour un effet en marches.
chantierCommence()
task.spawn(function()
	local hasardF = Random.new(77) -- son propre hasard : le reste de la carte ne change pas
	local falaises = Instance.new("Model")
	falaises.Name = "FalaisesCartoon"
	pcall(function()
		falaises.LevelOfDetail = Enum.ModelLevelOfDetail.StreamingMesh
	end)
	falaises.Parent = workspace
	-- mêmes matières et couleurs que les montagnes (roche et ardoise du terrain, herbe du plateau)
	local ROCHES = { { Color3.fromRGB(165, 155, 140), Enum.Material.Rock }, { Color3.fromRGB(132, 124, 114), Enum.Material.Slate },
		{ Color3.fromRGB(150, 141, 128), Enum.Material.Rock }, { Color3.fromRGB(140, 132, 120), Enum.Material.Slate } }
	local HERBE = Color3.fromRGB(104, 160, 70)
	local LISSE = Enum.Material.Grass
	local function colonne(position, diametre, hauteurCol)
		local roche = ROCHES[hasardF:NextInteger(1, #ROCHES)]
		local couleur, matiereRoche = roche[1], roche[2]
		local base = CFrame.new(position)
		local function cyl(d, h, y, c, nom, matiere)
			return part({ Name = nom, Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, d, d), CFrame = base * CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.rad(90)),
				Color = c, Material = matiere or LISSE, CastShadow = false, CanQuery = false, CanTouch = false, Parent = falaises })
		end
		cyl(diametre, hauteurCol + 8, (hauteurCol - 8) / 2, couleur, "Colonne", matiereRoche)
		-- deux ou trois strates un peu plus foncées qui dépassent (style dessin animé)
		local y = hasardF:NextNumber(14, 22)
		while y < hauteurCol - 12 do
			cyl(diametre + 0.9, 1.6, y, couleur:Lerp(Color3.fromRGB(70, 64, 58), 0.2), "Strate", matiereRoche)
			y += hasardF:NextNumber(22, 34)
		end
		-- chapeau d'herbe arrondi qui déborde
		cyl(diametre + 2.4, 3, hauteurCol + 0.6, HERBE, "Herbe")
		cyl(diametre + 1.2, 1.4, hauteurCol + 2.6, HERBE:Lerp(Color3.new(1, 1, 1), 0.1), "DessusHerbe")
		for _ = 1, hasardF:NextInteger(2, 3) do
			local a = hasardF:NextNumber(0, math.pi * 2)
			local taille = hasardF:NextNumber(3.4, 5.2) * math.clamp(diametre / 16, 0.8, 1.4)
			part({ Name = "BouleHerbe", Shape = Enum.PartType.Ball, Size = Vector3.one * taille,
				CFrame = base * CFrame.new(math.cos(a) * (diametre / 2 + 0.4), hauteurCol - 0.4, math.sin(a) * (diametre / 2 + 0.4)),
				Color = HERBE:Lerp(Color3.fromRGB(80, 130, 56), hasardF:NextNumber(0, 0.3)), Material = LISSE, CastShadow = false, CanQuery = false, CanTouch = false,
				Parent = falaises })
		end
	end
	local R = DEBUT_MONTAGNES
	local a = 0
	local nombre = 0
	while a < math.pi * 2 do
		local diametre = hasardF:NextNumber(13, 22)
		local x, z = math.cos(a) * R, math.sin(a) * R
		local _, d = reliefTerrain.hauteur(x, z)
		local bord = R - (d or 0)
		local direction = Vector3.new(math.cos(a), 0, math.sin(a))
		-- rangée haute : juste devant la paroi, le dessus à hauteur du plateau (en zigzag)
		colonne(direction * (bord + hasardF:NextNumber(2, 5)), diametre, HAUT_FALAISE + hasardF:NextNumber(-16, 5))
		-- rangée basse devant (pas partout)
		if hasardF:NextNumber() < 0.6 then
			local petit = diametre * hasardF:NextNumber(0.7, 0.9)
			colonne(direction * (bord - diametre * 0.45) + Vector3.new(-direction.Z, 0, direction.X) * hasardF:NextNumber(-3, 3), petit,
				HAUT_FALAISE * hasardF:NextNumber(0.38, 0.7))
		end
		a += diametre * 0.7 / R
		nombre += 1
		if nombre % 25 == 0 then
			task.wait()
		end
	end
	print(("[Falaises] %d colonnes cartoon autour de la carte"):format(nombre))
	chantierFini()
end)


-- ===== Végétation =====
local foret = Instance.new("Folder")
foret.Name = "Foret"
foret.Parent = carte

-- beaucoup de verts différents, un peu plus foncés ou plus clairs, jamais flashy
local FEUILLES = {
	Color3.fromRGB(76, 140, 60), Color3.fromRGB(60, 124, 56), Color3.fromRGB(92, 152, 64), Color3.fromRGB(52, 108, 60),
	Color3.fromRGB(106, 158, 68), Color3.fromRGB(68, 118, 50), Color3.fromRGB(84, 134, 72), Color3.fromRGB(58, 100, 48),
	Color3.fromRGB(98, 146, 58), Color3.fromRGB(72, 128, 76), Color3.fromRGB(114, 150, 62), Color3.fromRGB(46, 96, 54),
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
local buissonsDuPack = nil
local modelesDesPacks, poserModele -- définis plus bas
local function buisson(position, parent)
	-- buissons de tes packs (nom avec « bush » ou « buisson ») ; sinon rien (plus de boules vertes faites à la main)
	if buissonsDuPack == nil then
		buissonsDuPack = modelesDesPacks({ "bush", "buisson", "shrub" }, "Buissons")
	end
	if #buissonsDuPack > 0 then
		poserModele(buissonsDuPack[hasard:NextInteger(1, #buissonsDuPack)], CFrame.new(position) * CFrame.Angles(0, hasard:NextNumber(0, math.pi * 2), 0),
			hasard:NextNumber(2.4, 4), parent, "Buisson", false, false)
	end
	if true then
		return
	end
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
	bouleau = { tronc = Color3.fromRGB(228, 224, 214), feuilles = { Color3.fromRGB(122, 168, 78), Color3.fromRGB(140, 178, 86), Color3.fromRGB(108, 150, 70), Color3.fromRGB(130, 160, 64) }, largeur = 0.72, hauteur = 1.35, branches = { 3, 3 } },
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
		-- marques sombres collées sur l'écorce blanche : elles suivent le tronc qui ondule
		for k = 1, 7 do
			local t = k / 8 * 3
			local morceau = math.clamp(math.floor(t) + 1, 1, 3)
			local bas, haut = points[morceau], points[morceau + 1]
			local centreMarque = bas:Lerp(haut, t - (morceau - 1))
			local rayonTronc = epaisseur * (1 - (morceau - 1) * 0.08) / 2
			local axe = CFrame.lookAt(centreMarque, centreMarque + (haut - bas).Unit) * CFrame.Angles(math.rad(-90), 0, 0)
			part({ Name = "Marque", Size = Vector3.new(rayonTronc * 1.1, 0.22, 0.14),
				CFrame = axe * CFrame.Angles(0, k * 2.1, 0) * CFrame.new(0, 0, -rayonTronc + 0.04),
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
	if t < 0.68 then
		return "chene"
	elseif t < 0.94 then
		return "bouleau"
	end
	return "cerisier" -- quelques arbres roses seulement
end

local function loinDuLac(_position)
	return true
end

local function loinDesBases(position, marge)
	for i = 1, NOMBRE_BASES do
		local a = (i - 1) / NOMBRE_BASES * math.pi * 2
		local centreBase = Vector3.new(math.sin(a) * RAYON_BASES, 0, math.cos(a) * RAYON_BASES)
		local local_ = CFrame.lookAt(centreBase, Vector3.zero):PointToObjectSpace(position)
		if math.abs(local_.X) < BASE_DEMI_X + marge and local_.Z > BASE_Z_AVANT - marge and local_.Z < BASE_Z_FOND + marge then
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
		and (Vector3.new(position.X, 0, position.Z) - Vector3.new(math.sin(math.rad(Config.GALERIE.angle)), 0, math.cos(math.rad(Config.GALERIE.angle))) * Config.GALERIE.centre).Magnitude
			> Config.GALERIE.rayon + 10 -- galerie des boutiques
end

-- pose un point exactement sur le sol, mesuré avec un rayon. Renvoie aussi si le sol est assez plat.
local rayonSolEtMontagnes = RaycastParams.new()
rayonSolEtMontagnes.FilterType = Enum.RaycastFilterType.Include
rayonSolEtMontagnes.FilterDescendantsInstances = { terrain, montagnes }
local function surLeSol(position)
	local touche = workspace:Raycast(Vector3.new(position.X, 800, position.Z), Vector3.new(0, -1000, 0), rayonSolEtMontagnes)
	-- rien sur l'eau ni dans une montagne (sinon l'arbre a l'air de flotter ou d'être à moitié dedans)
	if not touche or touche.Instance ~= terrain or touche.Material == Enum.Material.Water then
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

-- Modèles 3D de packs insérés à la main : tous les enfants de ServerStorage ou Workspace dont le nom
-- contient un des mots donnés. Les packs posés sur la carte sont rangés dans ServerStorage, sans leurs scripts.
-- Renvoie la liste des modèles « du haut » (ou le pack lui-même s'il n'est qu'un seul modèle).
-- les objets d'un pack, un par un (ex. Rock 1 à Rock 7) : jamais le pack entier d'un bloc
local function objetsDuPack(pack)
	local candidats = {}
	local function aDesPieces(o)
		return o:IsA("BasePart") or ((o:IsA("Model") or o:IsA("Folder")) and o:FindFirstChildWhichIsA("BasePart", true) ~= nil)
	end
	-- une pièce seule sans forme (bloc ou poteau tout simple, boîte de collision invisible) n'est pas un rocher
	local function pieceNue(e)
		if not e:IsA("BasePart") then
			return false
		end
		if e.Transparency >= 0.9 then
			return true
		end
		if e:IsA("MeshPart") then
			return e.MeshId == ""
		end
		if e:IsA("Part") then
			return e:FindFirstChildWhichIsA("DataModelMesh") == nil
		end
		return false
	end
	local function extraire(conteneur, profondeur)
		local enfants = {}
		for _, e in conteneur:GetChildren() do
			if aDesPieces(e) then
				table.insert(enfants, e)
			end
		end
		-- simple emballage (un seul modèle ou dossier dedans) : on regarde à l'intérieur
		if #enfants == 1 and not enfants[1]:IsA("BasePart") and profondeur < 5 then
			extraire(enfants[1], profondeur + 1)
			return
		end
		-- un modèle fait seulement de pièces : plusieurs objets numérotés (Rock1, Rock 2...) ou un seul objet en plusieurs morceaux ?
		if conteneur:IsA("Model") then
			local pieces, numerotees = 0, 0
			for _, e in enfants do
				if e:IsA("BasePart") then
					pieces += 1
					if e.Name:match("%d+%s*$") then
						numerotees += 1
					end
				end
			end
			-- des morceaux qui se touchent (tronc + feuillage...) forment un seul objet ; des rochers rangés côte à côte, non
			local touches, paires = 0, 0
			if pieces == #enfants and pieces > 1 then
				for i = 1, #enfants do
					for k = i + 1, #enfants do
						local p, q = enfants[i], enfants[k]
						local ecart = (p.Position - q.Position)
						local demi = (p.Size + q.Size) / 2
						paires += 1
						if math.abs(ecart.X) < demi.X and math.abs(ecart.Y) < demi.Y and math.abs(ecart.Z) < demi.Z then
							touches += 1
						end
					end
				end
			end
			if pieces == #enfants and pieces > 1 and (numerotees < pieces / 2 or touches > paires * 0.3) then
				table.insert(candidats, conteneur) -- un seul objet en plusieurs morceaux
				return
			end
		end
		for _, e in enfants do
			if e:IsA("Folder") then
				extraire(e, profondeur + 1)
			elseif not pieceNue(e) then
				table.insert(candidats, e)
			end
		end
	end
	if pack:IsA("BasePart") then
		table.insert(candidats, pack)
	else
		extraire(pack, 0)
	end
	return candidats
end

modelesDesPacks = function(mots, etiquette, unParUn)
	local SS = game:GetService("ServerStorage")
	local liste = {}
	for _, lieu in { SS, workspace } do
		for _, pack in lieu:GetChildren() do
			local nom = string.lower(pack.Name)
			local garde = false
			for _, mot in mots do
				if nom:find(mot, 1, true) then
					garde = true
				end
			end
			if garde and (pack:IsA("Folder") or pack:IsA("Model") or pack:IsA("BasePart")) then
				pack.Parent = SS
				for _, d in pack:GetDescendants() do
					if d:IsA("LuaSourceContainer") or d:IsA("Sound") then
						d:Destroy()
					end
				end
				local candidats = {}
				if unParUn then
					-- rochers : chaque objet DANS le pack (ex. Rock 1 à Rock 7), jamais le pack entier d'un bloc
					candidats = objetsDuPack(pack)
				else
					-- lampadaires, arbres, fleurs... : chaque modèle reste entier (sinon le poteau et la lanterne partent chacun de leur côté)
					for _, d in pack:GetDescendants() do
						local estModele = d:IsA("Model") and d:FindFirstChildWhichIsA("BasePart", true) ~= nil
						local estPiece = d:IsA("BasePart") and not d.Parent:IsA("Model")
						if estModele or estPiece then
							local parent, dedans = d.Parent, false
							while parent and parent ~= pack do
								if parent:IsA("Model") then
									dedans = true
									break
								end
								parent = parent.Parent
							end
							if not dedans then
								table.insert(candidats, d)
							end
						end
					end
					if #candidats == 0 and (pack:IsA("Model") or pack:IsA("BasePart")) then
						table.insert(candidats, pack)
					end
				end
				for _, c in candidats do
					table.insert(liste, c)
				end
				print(("[%s] %s : %d modèles"):format(etiquette, pack.Name, #candidats))
			end
		end
	end
	return liste
end

-- copie d'un modèle de pack : ancré, sans collision, à la hauteur voulue, le bas posé sur « cf »
-- parTaille : « hauteur » est alors la plus grande dimension (pour les modèles plats ou larges, comme une fleur couchée)
poserModele = function(source, cf, hauteur, parent, nom, solide, parTaille)
	local modele = source:Clone()
	if modele:IsA("BasePart") then
		local m = Instance.new("Model")
		modele.Parent = m
		modele = m
	end
	local _, taille = modele:GetBoundingBox()
	local reference = parTaille and math.max(taille.X, taille.Y, taille.Z) or taille.Y
	pcall(function()
		modele:ScaleTo(modele:GetScale() * hauteur / math.max(reference, 0.05))
	end)
	for _, d in modele:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = solide == true
			d.CanTouch = false
			if not solide then
				d.CanQuery = false
			end
		end
	end
	modele:PivotTo(cf * (modele:GetPivot() - modele:GetPivot().Position))
	local boite, tailleFinale = modele:GetBoundingBox()
	local bas = boite.Position - Vector3.new(0, tailleFinale.Y / 2, 0)
	modele:PivotTo(modele:GetPivot() + (cf.Position - bas))
	modele.Name = nom
	modele.Parent = parent
	return modele
end

-- lampes du pack (lampadaires sur pied = « grandes », lanternes et petites lampes = « petites »)
local LAMPES = { grandes = {}, petites = {} }
for _, m in modelesDesPacks({ "lamp", "lampe", "lampadaire", "lantern", "lanterne" }, "Lampes") do
	local ok, taille = pcall(function()
		if m:IsA("BasePart") then
			return m.Size
		end
		return (m :: Model):GetExtentsSize()
	end)
	-- tes « lanternes » sont en fait des poteaux de lumière : tout ce qui est plus haut que large devient un lampadaire
	-- posé au sol ; seules les vraies petites lampes (plus larges que hautes) restent des lanternes accrochées
	if ok and taille.Y >= 0.9 * math.max(taille.X, taille.Z) then
		table.insert(LAMPES.grandes, m)
	else
		table.insert(LAMPES.petites, m)
	end
end
-- clôtures du pack (une section de barrière), pour l'enclos
local CLOTURES = modelesDesPacks({ "fence", "cloture", "clôture" }, "Clotures")

-- minerais du pack « Géode » : un modèle par niveau de la machine à pierres, du plus simple au plus rare.
-- Tri « naturel » (Ore2 avant Ore10) ; une boule d'argile du pack passe en premier.
local function cleNaturelle(nom)
	nom = string.lower(nom)
	return (nom:gsub("%d+", function(n)
		return string.format("%08d", tonumber(n))
	end))
end
local MINERAIS = {}
-- le pack peut être un seul modèle qui contient toutes les pierres : on prend alors chaque pierre à part
local function eclater(objet)
	local enfants = {}
	if objet:IsA("Model") or objet:IsA("Folder") then
		for _, e in objet:GetChildren() do
			if e:IsA("BasePart") or (e:IsA("Model") and e:FindFirstChildWhichIsA("BasePart", true)) then
				table.insert(enfants, e)
			end
		end
	end
	if #enfants >= 3 then
		for _, e in enfants do
			eclater(e)
		end
	else
		table.insert(MINERAIS, objet)
	end
end
for _, m in modelesDesPacks({ "géode", "geode" }, "Geode") do
	eclater(m)
end
local function estTerre(nom)
	nom = string.lower(nom)
	for _, mot in { "dirt", "terre", "soil", "mud", "clay", "argile", "boue" } do
		if nom:find(mot, 1, true) then
			return true
		end
	end
	return false
end
table.sort(MINERAIS, function(a, b)
	local argileA = estTerre(a.Name) or nil
	local argileB = estTerre(b.Name) or nil
	if (argileA ~= nil) ~= (argileB ~= nil) then
		return argileA ~= nil
	end
	return cleNaturelle(a.Name) < cleNaturelle(b.Name)
end)
-- copie partagée (ReplicatedStorage.Minerais : « 01 », « 02 »...) pour les pierres tenues en main et l'ouverture
do
	local dossier = Instance.new("Folder")
	dossier.Name = "Minerais"
	for i, m in MINERAIS do
		if i > #Config.NIVEAUX_PIERRES then
			break
		end
		local copie = m:Clone()
		if Config.NIVEAUX_PIERRES[i].nom == "Dirt" then
			-- niveau 1 (terre) : la pierre « argile » du pack est ROSE ; on la remplace par une vraie motte de terre brune
			copie:Destroy()
			copie = Instance.new("Model")
			local TERRES_M = { Color3.fromRGB(112, 80, 52), Color3.fromRGB(94, 66, 44), Color3.fromRGB(130, 96, 64), Color3.fromRGB(104, 74, 50), Color3.fromRGB(86, 62, 42) }
			local MORCEAUX = {
				{ Vector3.new(0, 0, 0), 0.8 }, { Vector3.new(-0.3, -0.08, 0.12), 0.58 }, { Vector3.new(0.3, -0.05, -0.1), 0.6 },
				{ Vector3.new(0.05, 0.22, 0.18), 0.48 }, { Vector3.new(-0.08, 0.12, -0.26), 0.42 },
			}
			for k, mo in MORCEAUX do
				local boule = Instance.new("Part")
				boule.Name = "Motte"
				boule.Shape = Enum.PartType.Ball
				boule.Material = Enum.Material.Ground
				boule.Color = TERRES_M[k]
				boule.Anchored = true
				boule.CanCollide = false
				boule.Size = Vector3.new(mo[2], mo[2] * 0.9, mo[2])
				boule.CFrame = CFrame.new(mo[1])
				boule.Parent = copie
			end
		end
		copie.Name = string.format("%02d", i)
		-- la pierre Iron du pack brillait beaucoup trop : on lui enlève toute lueur (néon, lumières, effets)
		if Config.NIVEAUX_PIERRES[i].nom == "Iron" then
			for _, d in copie:GetDescendants() do
				if d:IsA("Light") or d:IsA("ParticleEmitter") or d:IsA("Highlight") or d:IsA("Sparkles") or d:IsA("Fire") or d:IsA("Beam") or d:IsA("Trail") then
					d:Destroy()
				elseif d:IsA("BasePart") then
					if d.Material == Enum.Material.Neon or d.Material == Enum.Material.ForceField or d.Material == Enum.Material.Glass then
						d.Material = Enum.Material.Metal
					end
					d.Reflectance = 0
					d.Transparency = math.min(d.Transparency, 0.05)
					-- gris fer plus foncé : le blanc presque pur éblouissait sous la lumière de la machine
					d.Color = d.Color:Lerp(Color3.fromRGB(105, 104, 112), 0.6)
				elseif d:IsA("SurfaceAppearance") then
					pcall(function()
						(d :: any).EmissiveStrength = 0
					end)
				end
			end
			if copie:IsA("BasePart") then
				if copie.Material == Enum.Material.Neon or copie.Material == Enum.Material.ForceField or copie.Material == Enum.Material.Glass then
					copie.Material = Enum.Material.Metal
				end
				copie.Reflectance = 0
				copie.Color = copie.Color:Lerp(Color3.fromRGB(105, 104, 112), 0.6)
			end
		end
		copie:SetAttribute("NomPack", m.Name)
		copie.Parent = dossier
	end
	dossier.Parent = ReplicatedStorage
	local noms = {}
	for i, m in MINERAIS do
		table.insert(noms, i .. "=" .. m.Name)
	end
	print(("[Geode] %d pierres, dans l'ordre des niveaux : %s"):format(#MINERAIS, table.concat(noms, ", ")))
end

-- une lampe du pack sans lumière en reçoit une, sur sa partie la plus haute (ou la partie en néon)
local BLANC_LAMPE = Color3.fromRGB(255, 246, 232) -- blanc à peine chaud (avant : trop orange)
local function allumer(modele)
	-- les lampes de ton pack : leur lumière et leurs ampoules (néon, ou verre orangé) deviennent blanches
	for _, d in modele:GetDescendants() do
		if d:IsA("Light") then
			d.Color = BLANC_LAMPE
			d.Brightness = math.min(d.Brightness, 1.1)
		elseif d:IsA("BasePart") then
			local h, sat, v = d.Color:ToHSV()
			local orange = h > 0.03 and h < 0.17 and sat > 0.35 and v > 0.6
			if d.Material == Enum.Material.Neon or (orange and (d.Material == Enum.Material.Glass or d.Transparency > 0.2)) then
				d.Color = BLANC_LAMPE
			end
		elseif d:IsA("ParticleEmitter") or d:IsA("Fire") then
			d:Destroy()
		end
	end
	if modele:FindFirstChildWhichIsA("Light", true) then
		return
	end
	local choix, haut = nil, -math.huge
	for _, d in modele:GetDescendants() do
		if d:IsA("BasePart") then
			if d.Material == Enum.Material.Neon then
				choix, haut = d, math.huge
			elseif d.Position.Y > haut then
				choix, haut = d, d.Position.Y
			end
		end
	end
	if choix then
		local lumiere = Instance.new("PointLight")
		lumiere.Color = BLANC_LAMPE
		lumiere.Range = 18
		lumiere.Brightness = 1
		lumiere.Shadows = false
		lumiere.Parent = choix
	end
end

-- les arbres sont construits petit à petit en arrière-plan, une fois les montagnes finies
-- (comme ça chaque arbre est posé sur le vrai sol, jamais à moitié dedans)
chantierCommence()
task.spawn(function()
	task.wait(1)
	local function pause(numero)
		if numero % 20 == 0 then
			task.wait()
		end
	end
	-- Arbres en 3D du Creator Store (gratuits) : si un modèle « PackArbres » est dans ServerStorage ou Workspace,
	-- on prend ses arbres pour une bonne partie de la forêt (on garde aussi les nôtres pour varier).
	local ServerStorage = game:GetService("ServerStorage")
	local packArbres = ServerStorage:FindFirstChild("PackArbres") or workspace:FindFirstChild("PackArbres")
	-- un pack d'arbres stylisés (ex. « Yasu's Stylized Tree Pack », ou un dossier nommé ArbresStylises) passe en premier :
	-- ses arbres gardent leurs vraies couleurs (cerisiers roses, verts, automne...)
	-- ton pack d'arbres (Yasu's Stylized Tree Pack) garde ses VRAIES couleurs (cerisiers roses, verts, automne...) :
	-- on ne repeint plus les feuillages
	local stylises = true
	for _, lieu in { ServerStorage, workspace } do
		for _, enfant in lieu:GetChildren() do
			local nom = string.lower(enfant.Name)
			if not packArbres and (nom == "arbresstylises" or (nom:find("styli", 1, true) and nom:find("tree", 1, true))) then
				packArbres = enfant
			end
		end
	end
	local arbresDuPack = {}
	if packArbres then
		packArbres.Parent = ServerStorage
		for _, d in packArbres:GetDescendants() do
			if d:IsA("LuaSourceContainer") then
				d:Destroy()
			end
		end
		for _, d in packArbres:GetDescendants() do
			if d:IsA("Model") and d:FindFirstChildWhichIsA("BasePart", true) then
				-- un modèle « du haut » (pas un morceau d'un autre arbre)
				local parent, dansModele = d.Parent, false
				while parent and parent ~= packArbres do
					if parent:IsA("Model") then
						dansModele = true
						break
					end
					parent = parent.Parent
				end
				if not dansModele then
					local _, taille = d:GetBoundingBox()
					if taille.Y >= 8 then
						table.insert(arbresDuPack, d)
					end
				end
			end
		end
		print(("PackArbres : %d arbres trouvés"):format(#arbresDuPack))
	end
	-- feuillages naturels : surtout des verts, parfois un cerisier rose ou un arbre d'automne
	local FEUILLAGES = {
		Color3.fromRGB(96, 168, 74), Color3.fromRGB(118, 182, 82), Color3.fromRGB(78, 146, 72), Color3.fromRGB(132, 190, 92), Color3.fromRGB(88, 158, 96),
		Color3.fromRGB(96, 168, 74), Color3.fromRGB(240, 172, 200), Color3.fromRGB(232, 150, 70),
	}
	local function estFeuillage(p)
		local nom = string.lower(p.Name)
		return p:FindFirstChildWhichIsA("Decal") ~= nil or p:FindFirstChildWhichIsA("Texture") ~= nil
			or nom:find("leaf") ~= nil or nom:find("leaves") ~= nil or nom:find("canop") ~= nil or nom:find("foliage") ~= nil or nom:find("bush") ~= nil
	end
	local function arbreDuPack(sol, echelle, parent)
		local modele = arbresDuPack[hasard:NextInteger(1, #arbresDuPack)]:Clone()
		local _, taille = modele:GetBoundingBox()
		local hauteur = 15 * echelle * hasard:NextNumber(0.9, 1.15)
		pcall(function()
			modele:ScaleTo(modele:GetScale() * hauteur / math.max(taille.Y, 1))
		end)
		local teinte = FEUILLAGES[hasard:NextInteger(1, #FEUILLAGES)]
		for _, p in modele:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored = true
				if stylises then
					p.CanCollide = estFeuillage(p) == false and p.CanCollide
				elseif estFeuillage(p) then
					local c = teinte:Lerp(Color3.new(1, 1, 1), hasard:NextNumber(0, 0.08))
					p.Color = c
					p.CanCollide = false
					-- les textures de feuilles sont sans couleur : on les teinte aussi
					for _, e in p:GetChildren() do
						if e:IsA("Decal") then
							e.Color3 = c
						elseif e:IsA("SurfaceAppearance") then
							pcall(function()
								(e :: any).Color = c
							end)
						end
					end
				end
			end
		end
		-- posé pile sur le sol (le bas du modèle un peu enfoncé pour que les racines ne flottent pas)
		modele:PivotTo(CFrame.new(sol) * CFrame.Angles(0, hasard:NextNumber(0, math.pi * 2), 0))
		local boite, tailleFinale = modele:GetBoundingBox()
		local bas = boite.Position.Y - tailleFinale.Y / 2
		modele:PivotTo(modele:GetPivot() + Vector3.new(0, sol.Y - bas - 0.4, 0))
		modele.Name = "Arbre"
		modele.Parent = parent or foret
	end
	local function planter(position, echelle, plat)
		local sol, normale = surLeSol(position)
		if sol and normale > (plat or 0.9) then
			-- seulement les arbres du pack quand il est là (plus nos anciens arbres)
			if #arbresDuPack > 0 then
				arbreDuPack(sol, echelle)
			else
				arbre(sol - Vector3.new(0, 0.2, 0), echelle, sorteAuHasard())
			end
			return true
		end
		return false
	end
	-- petits, moyens et grands arbres
	local function tailleArbre()
		local t = hasard:NextNumber()
		if t < 0.3 then
			return hasard:NextNumber(0.55, 0.85)
		elseif t < 0.75 then
			return hasard:NextNumber(0.95, 1.4)
		end
		return hasard:NextNumber(1.7, 2.5)
	end
	-- forêt dense
	for numero = 1, 170 do -- (carte plus petite : moins d'arbres)
		pause(numero)
		local position = pointAuHasard(RAYON_FORET[1], DEBUT_MONTAGNES - 60)
		if endroitLibre(position, 10) then
			planter(position, tailleArbre())
		end
	end
	-- arbres isolés dans la prairie
	for numero = 1, 60 do
		pause(numero)
		local position = pointAuHasard(RAYON_PLACE + 40, RAYON_FORET[1])
		if endroitLibre(position, 12) then
			planter(position, tailleArbre())
		end
	end
	-- arbres sur le plateau en haut de la falaise (on les voit dépasser du bord)
	if #arbresDuPack > 0 then
		for numero = 1, 120 do
			pause(numero)
			planter(pointAuHasard(DEBUT_MONTAGNES + 25, DEBUT_MONTAGNES + 150), hasard:NextNumber(1.2, 2.3), 0.85)
		end
	end
	-- arbres sur les pentes douces des montagnes, jusqu'à la limite des arbres (forêts de montagne)
	if #arbresDuPack > 0 then
		-- rangés dans un modèle à part : de loin, Roblox les montre en version simplifiée (StreamingMesh)
		-- au lieu de les faire disparaître, pour que les montagnes restent boisées vues de la place
		local foretMontagne = Instance.new("Model")
		foretMontagne.Name = "ForetMontagne"
		pcall(function()
			foretMontagne.LevelOfDetail = Enum.ModelLevelOfDetail.StreamingMesh
		end)
		foretMontagne.Parent = workspace
		local plantes = 0
		for numero = 1, 900 do
			pause(numero)
			local sol, normale = surLeSol(pointAuHasard(DEBUT_MONTAGNES + 150, DEBUT_MONTAGNES + 520))
			if sol and normale > 0.8 and sol.Y > HAUT_FALAISE - 5 and sol.Y < LIMITE_ARBRES + hasard:NextNumber(-20, 20) then
				arbreDuPack(sol, hasard:NextNumber(1.4, 2.8), foretMontagne)
				plantes += 1
				if plantes >= 260 then -- (optimisation : moins d'arbres au loin)
					break
				end
			end
		end
		print(("[Relief] %d arbres sur les montagnes"):format(plantes))
	end
	-- rochers solides : beaucoup au pied des montagnes, quelques-uns dans la forêt et la prairie
	-- rochers des packs (nom avec « rock » ou « roche ») : ils remplacent nos rochers faits à la main
	local rochersDuPack = modelesDesPacks({ "rock", "roche", "boulder" }, "Rochers", true)
	-- + les rochers et pierres trouvés dans tes autres packs (rangés dans DecorProps)
	local decorProps = game:GetService("ServerStorage"):FindFirstChild("DecorProps")
	for _, d in decorProps and decorProps:GetChildren() or {} do
		local n = string.lower(d.Name)
		if n:find("rock", 1, true) or n:find("stone", 1, true) or n:find("boulder", 1, true) or n:find("roche", 1, true) or n:find("pierre", 1, true) then
			for _, objet in objetsDuPack(d) do
				table.insert(rochersDuPack, objet)
			end
		end
	end
	-- chaque rocher garde sa taille par rapport aux autres (les gros restent gros, les petits restent petits)
	local tailleRocher, medianeRocher = {}, 1
	do
		local liste = {}
		for _, m in rochersDuPack do
			local ok, t = pcall(function()
				return m:IsA("BasePart") and m.Size or m:GetExtentsSize()
			end)
			local v = ok and math.max(t.X, t.Y, t.Z) or 1
			tailleRocher[m] = v
			table.insert(liste, v)
		end
		table.sort(liste)
		medianeRocher = liste[math.max(1, math.ceil(#liste / 2))] or 1
	end
	print(("[Déco] %d rochers et pierres de tes packs"):format(#rochersDuPack))
	local function rochers(sol, parent, facteurTaille)
		if #rochersDuPack > 0 then
			local source = rochersDuPack[hasard:NextInteger(1, #rochersDuPack)]
			local relatif = math.clamp(((tailleRocher[source] or medianeRocher) / math.max(medianeRocher, 0.05)) ^ 0.7, 0.4, 2.5)
			poserModele(source, CFrame.new(sol - Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, hasard:NextNumber(0, math.pi * 2), 0),
				5 * relatif * hasard:NextNumber(0.8, 1.2) * (facteurTaille or 1), parent or foret, "Rocher", true, true)
			return
		end
		if true then
			return -- pas de rochers faits à la main : seulement ceux de tes packs
		end
		local groupe = Instance.new("Model")
		groupe.Name = "Rochers"
		local grand = hasard:NextNumber(4, 11)
		for k = 1, hasard:NextInteger(2, 4) do
			local taille = grand * (k == 1 and 1 or hasard:NextNumber(0.35, 0.65))
			local decale = k == 1 and Vector3.zero or Vector3.new(hasard:NextNumber(-1, 1), 0, hasard:NextNumber(-1, 1)).Unit * grand * hasard:NextNumber(0.6, 0.9)
			local roc = part({ Name = "Rocher", Size = Vector3.new(taille, taille * hasard:NextNumber(0.55, 0.8), taille * hasard:NextNumber(0.75, 1)),
				CFrame = CFrame.new(sol + decale + Vector3.new(0, taille * 0.2, 0)) * CFrame.Angles(hasard:NextNumber(-0.35, 0.35), hasard:NextNumber(0, 6.28), hasard:NextNumber(-0.35, 0.35)),
				Material = Enum.Material.Slate, Color = nuance(auHasard(ROCHE)), Parent = groupe })
			-- un peu de mousse sur le dessus de certains
			if hasard:NextNumber() < 0.4 then
				part({ Name = "Mousse", Size = Vector3.new(roc.Size.X * 0.7, 0.3, roc.Size.Z * 0.6), CFrame = roc.CFrame * CFrame.new(0, roc.Size.Y / 2, 0),
					Material = Enum.Material.Grass, Color = Color3.fromRGB(86, 126, 62), CanCollide = false, Parent = groupe })
			end
		end
		groupe.Parent = foret
	end
	for numero = 1, 150 do
		pause(numero)
		local position = pointAuHasard(DEBUT_MONTAGNES - 160, DEBUT_MONTAGNES - 15)
		local sol = surLeSol(position)
		if sol and endroitLibre(position, 8) then
			rochers(sol)
		end
	end
	for numero = 1, 45 do
		pause(numero)
		local position = pointAuHasard(RAYON_PLACE + 60, RAYON_FORET[2])
		local sol, normale = surLeSol(position)
		if sol and normale > 0.9 and endroitLibre(position, 10) then
			rochers(sol)
		end
	end
	-- détails sur les montagnes : gros rochers sur les pentes, buissons dans les prairies d'altitude
	do
		local details = Instance.new("Model")
		details.Name = "DetailsMontagne"
		pcall(function()
			details.LevelOfDetail = Enum.ModelLevelOfDetail.StreamingMesh
		end)
		details.Parent = workspace
		local nbRochers, nbBuissons = 0, 0
		for numero = 1, 700 do
			pause(numero)
			local sol, normale = surLeSol(pointAuHasard(DEBUT_MONTAGNES + 40, DEBUT_MONTAGNES + 520))
			if sol and sol.Y > HAUT_FALAISE - 5 and sol.Y < LIMITE_NEIGE then
				if normale > 0.55 and normale < 0.92 and nbRochers < 100 then
					rochers(sol, details, hasard:NextNumber(1.5, 3))
					nbRochers += 1
				elseif normale >= 0.85 and sol.Y < LIMITE_ARBRES + 30 and nbBuissons < 130 then
					buisson(sol - Vector3.new(0, 0.3, 0), details)
					nbBuissons += 1
				end
			end
		end
		print(("[Relief] détails des montagnes : %d rochers, %d buissons"):format(nbRochers, nbBuissons))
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
	-- (plus de touffes d'herbe, champignons ni troncs faits à la main : seulement la déco de tes packs)
	for numero = 1, 0 do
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
	for numero = 1, 0 do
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
	-- Fleurs en 3D : tous les packs dont le nom contient « fleur » ou « flower » (ServerStorage ou Workspace).
	-- Elles poussent en petits massifs dans la prairie, au bord de la forêt et autour de la place.
	local fleursDuPack = modelesDesPacks({ "fleur", "flower" }, "Fleurs")
	if #fleursDuPack > 0 then
		local fleurs = Instance.new("Folder")
		fleurs.Name = "Fleurs"
		fleurs.Parent = foret
		-- chaque sorte de fleur garde sa taille par rapport aux autres (une grande fleur reste plus grande qu'une petite)
		local hauteurFleur, medianeFleur = {}, 1
		do
			local liste = {}
			for _, m in fleursDuPack do
				local ok, t = pcall(function()
					return m:IsA("BasePart") and m.Size or m:GetExtentsSize()
				end)
				local v = ok and math.max(t.X, t.Y, t.Z) or 1
				hauteurFleur[m] = v
				table.insert(liste, v)
			end
			table.sort(liste)
			medianeFleur = liste[math.max(1, math.ceil(#liste / 2))] or 1
		end
		local function fleurDuPack(sol, hauteur)
			local source = fleursDuPack[hasard:NextInteger(1, #fleursDuPack)]
			local relatif = math.clamp(((hauteurFleur[source] or medianeFleur) / math.max(medianeFleur, 0.05)) ^ 0.8, 0.5, 2.6)
			hauteur = hauteur * relatif
			for _, d in poserModele(source, CFrame.new(sol - Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, hasard:NextNumber(0, math.pi * 2), 0), hauteur, fleurs, "Fleur", false, true):GetDescendants() do
				if d:IsA("BasePart") then
					d.CastShadow = false
				end
			end
		end
		local function massif(centre, nombre, ecart)
			for _ = 1, nombre do
				local position = centre + Vector3.new(hasard:NextNumber(-ecart, ecart), 0, hasard:NextNumber(-ecart, ecart))
				local sol, normale = surLeSol(position)
				if sol and normale > 0.85 and endroitLibre(position, 3) then
					fleurDuPack(sol, hasard:NextNumber(1.4, 1.9))
				end
			end
		end
		-- massifs dans la prairie
		for numero = 1, 80 do -- (moitié moins de fleurs : demandé)
			pause(numero)
			massif(pointAuHasard(RAYON_PLACE + 28, RAYON_FORET[1] + 20), hasard:NextInteger(4, 8), 5)
		end
		-- quelques fleurs isolées au bord de la forêt
		for numero = 1, 60 do
			pause(numero)
			massif(pointAuHasard(RAYON_FORET[1] - 30, RAYON_FORET[2]), 1, 0)
		end
		print(("[Fleurs] %d fleurs plantées"):format(#fleurs:GetChildren()))
	end
	chantierFini()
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
-- podium : marches en marbre, bandes dorées, médaillons et cristaux mauves (sans les cannelures)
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
-- quatre médaillons dorés avec un cristal mauve au centre, sur les côtés du fût
for k = 0, 3 do
	local a = k / 4 * math.pi * 2 + math.pi / 4
	local cfm = CFrame.lookAt(Vector3.new(math.sin(a) * 9.7, hautPave + 15.3, math.cos(a) * 9.7), Vector3.new(0, hautPave + 15.3, 0))
	part({ Name = "Medaillon", Shape = Enum.PartType.Cylinder, CFrame = cfm * CFrame.Angles(0, math.rad(90), 0), Size = Vector3.new(0.5, 3.6, 3.6),
		Material = Enum.Material.Metal, Color = OR, Parent = statue })
	part({ Name = "CristalMedaillon", CFrame = cfm * CFrame.new(0, 0, -0.35) * CFrame.Angles(0, 0, math.rad(45)), Size = Vector3.new(1.5, 1.5, 0.6),
		Material = Enum.Material.Glass, Color = Color3.fromRGB(255, 130, 195), Parent = statue })
end
-- tes gemmes (packs avec « gem », « diamond », « crystal »...) : elles remplacent les cristaux faits à la main
local MOTS_PAS_GEMME = { "effect", "vfx", "glow", "light", "beam", "particle", "aura", "part" }
local gemmesDuPack = {}
for _, g in modelesDesPacks({ "gem", "diamond", "diamant", "crystal", "cristal", "jewel", "gemme", "bijou" }, "Gemmes") do
	local n = string.lower(g.Name)
	local garde = true
	for _, mot in MOTS_PAS_GEMME do
		if n == mot or n:find(mot .. " ", 1, true) or n:find(mot .. "%d") then
			garde = false
		end
	end
	if garde then
		table.insert(gemmesDuPack, g)
	end
end
-- une gemme du pack qui flotte : ses morceaux sont soudés à un point invisible ancré, qu'on fait monter et descendre
local function gemmeFlottante(source, centre, taille, rotation, amplitude, duree)
	local modele = poserModele(source, CFrame.new(centre) * rotation, taille, statue, "GemmeFlottante", false, true)
	local boite = modele:GetBoundingBox()
	local racine = part({ Name = "RacineGemme", Size = Vector3.new(0.2, 0.2, 0.2), CFrame = boite, Transparency = 1, CanCollide = false, CanQuery = false, Parent = modele })
	for _, d in modele:GetDescendants() do
		if d:IsA("BasePart") and d ~= racine then
			d.Anchored = false
			d.Massless = true
			local soudure = Instance.new("WeldConstraint")
			soudure.Part0 = racine
			soudure.Part1 = d
			soudure.Parent = d
		end
	end
	modele.PrimaryPart = racine
	if amplitude > 0 then
		TweenService:Create(racine, TweenInfo.new(duree, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ CFrame = racine.CFrame * CFrame.new(0, amplitude, 0) * CFrame.Angles(0, math.rad(40), 0) }):Play()
	end
	return modele
end
-- huit cristaux taillés posés sur de petits socles dorés tout autour du plateau
local COULEURS_CRISTAUX = { Color3.fromRGB(255, 120, 190), Color3.fromRGB(255, 175, 220) } -- pierres roses (comme l'ancien pilier)
for k = 0, 7 do
	local a = (k + 0.5) / 8 * math.pi * 2
	local pied = Vector3.new(math.sin(a) * 12.4, hautPave + 27.2, math.cos(a) * 12.4)
	local cfs, tailles = debout(0.5, 1.1, pied + Vector3.new(0, 0.25, 0))
	part({ Name = "SocleCristal", CFrame = cfs, Size = tailles, Material = Enum.Material.Metal, Color = OR, Parent = statue })
	if #gemmesDuPack > 0 then
		poserModele(gemmesDuPack[k % #gemmesDuPack + 1], CFrame.new(pied + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, a, 0), 1.7, statue, "Gemme", false, true)
		continue
	end
	local cristal = part({ Name = "Cristal", Size = Vector3.new(0.55, 1.2, 0.55), CFrame = CFrame.new(pied + Vector3.new(0, 1.1, 0)) * CFrame.Angles(0, a + math.rad(45), 0),
		Material = Enum.Material.Glass, Color = COULEURS_CRISTAUX[k % 2 + 1], Transparency = 0.15, Parent = statue })
	part({ Name = "PointeCristal", Size = Vector3.new(0.42, 0.42, 0.42), CFrame = cristal.CFrame * CFrame.new(0, 0.6, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)),
		Material = Enum.Material.Glass, Color = COULEURS_CRISTAUX[k % 2 + 1], Transparency = 0.15, Parent = statue })
	local lueur = Instance.new("PointLight")
	lueur.Color = COULEURS_CRISTAUX[k % 2 + 1]
	lueur.Range = 5
	lueur.Brightness = 0.5
	lueur.Parent = cristal
end
local hautSocle = hautPave + 27.2
-- des pierres roses taillées qui flottent doucement autour du fût (le style de l'ancien pilier, en plus moderne) :
-- un cristal en verre rose avec un cœur lumineux, qui monte et descend lentement
do
	for k = 0, 5 do
		local a = (k + 0.25) / 6 * math.pi * 2
		local hauteur = hautPave + 13 + (k % 2) * 5
		local centre = Vector3.new(math.sin(a) * 15.5, hauteur, math.cos(a) * 15.5)
		local taille = k % 2 == 0 and 2.2 or 1.7
		if #gemmesDuPack > 0 then
			gemmeFlottante(gemmesDuPack[(k + 3) % #gemmesDuPack + 1], centre, taille * 1.8, CFrame.Angles(0, a, math.rad(10)), 1.2, 2.6 + k * 0.3)
			continue
		end
		local pierre = part({ Name = "PierreRose", Size = Vector3.new(taille, taille * 1.7, taille), CFrame = CFrame.new(centre) * CFrame.Angles(0, a, math.rad(12)),
			Material = Enum.Material.Glass, Color = Color3.fromRGB(255, 140, 200), Transparency = 0.12, CanCollide = false, Parent = statue })
		local coeur = part({ Name = "CoeurPierreRose", Size = Vector3.new(taille * 0.45, taille * 0.9, taille * 0.45), CFrame = pierre.CFrame,
			Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 185, 225), CanCollide = false, CanQuery = false, Parent = statue })
		local pointes = {}
		for _, sens in { 1, -1 } do
			table.insert(pointes, part({ Name = "PointePierreRose", Size = Vector3.one * taille * 0.72,
				CFrame = pierre.CFrame * CFrame.new(0, sens * taille * 0.85, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)),
				Material = Enum.Material.Glass, Color = Color3.fromRGB(255, 140, 200), Transparency = 0.12, CanCollide = false, Parent = statue }))
		end
		local lueur = Instance.new("PointLight")
		lueur.Color = Color3.fromRGB(255, 150, 210)
		lueur.Range = 9
		lueur.Brightness = 0.8
		lueur.Shadows = false
		lueur.Parent = coeur
		local infos = TweenInfo.new(2.6 + k * 0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		for _, morceau in { pierre, coeur, pointes[1], pointes[2] } do
			TweenService:Create(morceau, infos, { CFrame = morceau.CFrame + Vector3.new(0, 1.2, 0) }):Play()
		end
	end
end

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
etiquette.StudsOffset = Vector3.new(0, 7.5, 0) -- le bas du texte reste au-dessus de la tête du pet (voir placerTexte)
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
titreStatue.Text = "RAREST PET IN THE SERVER"
local nomStatue = ligneTexte(0.24, 0.36, Color3.new(1, 1, 1))
local rareteStatue = ligneTexte(0.6, 0.2, Color3.new(1, 1, 1))
local proprioStatue = ligneTexte(0.8, 0.2, Color3.fromRGB(220, 220, 230))

-- le texte est posé juste au-dessus du pet, quelle que soit sa taille (le pet ne cache plus le pseudo)
local function placerTexte()
	local ok, boite, taille = pcall(function()
		return figure:GetBoundingBox()
	end)
	local hautPet = ok and (boite.Position.Y + taille.Y / 2) or (hautSocle + 3.1 * ECHELLE_STATUE)
	tete.Position = Vector3.new(0, hautPet + 1.5, 0)
end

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
	local couleurRarete = couleur
	if meilleur then
		couleur = meilleur.couleur or Config.RARETES[meilleur.rarete].couleur
		couleurRarete = Config.RARETES[meilleur.rarete].couleur
		nomStatue.Text = meilleur.nom
		rareteStatue.Text = string.upper(meilleur.rarete)
		proprioStatue.Text = "by " .. proprietaire.DisplayName
	else
		nomStatue.Text = "???"
		rareteStatue.Text = "Open an egg to show up here!"
		proprioStatue.Text = ""
	end
	rareteStatue.TextColor3 = couleurRarete
	-- la statue prend le modèle du pet (le modèle de ton pack)
	local forme = meilleur and meilleur.forme or "chat"
	local cle = meilleur and meilleur.nom or "?"
	if figure:GetAttribute("PetStatue") ~= cle then
		local ancienne = figure
		figure = ModelesPets.creer(couleur, ECHELLE_STATUE, forme, meilleur)
		figure.Name = "Pet"
		figure:SetAttribute("PetStatue", cle)
		figure:PivotTo(ancienne:GetPivot())
		figure.Parent = statue
		ancienne:Destroy()
		placerTexte()
	end
	if not figure:GetAttribute("Modele3D") then
		ModelesPets.colorer(figure, couleur)
	end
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
	local cff, taillef = debout(0.6, 58.6, Vector3.new(0, 0.2, 0))
	local fond = part({ Name = "FondBassin", CFrame = cff, Size = taillef, Material = Enum.Material.Slate, Color = Color3.fromRGB(50, 70, 85), Parent = place })
	local SEGMENTS_BASSIN = 40
	for k = 0, SEGMENTS_BASSIN - 1 do
		local a = (k + 0.5) / SEGMENTS_BASSIN * math.pi * 2
		local longueur = 2 * math.pi * 29 / SEGMENTS_BASSIN + 0.3
		local cfm = CFrame.lookAt(surPlace(a, 29, 1.45), Vector3.new(0, 1.45, 0))
		part({ Name = "MuretBassin", CFrame = cfm, Size = Vector3.new(longueur, 2.4, 1), Material = Enum.Material.Brick, Color = BRIQUE, Parent = place })
		part({ Name = "Margelle", CFrame = cfm + Vector3.new(0, 1.35, 0), Size = Vector3.new(longueur + 0.1, 0.35, 1.3),
			Material = Enum.Material.Marble, Color = PIERRE, Parent = place })
	end
	-- rebord de pierre à fleur d'eau tout autour, à l'intérieur du muret :
	-- l'eau arrive pile contre ce rebord, bien plate (pas de bord qui descend)
	for k = 0, SEGMENTS_BASSIN - 1 do
		local a = (k + 0.5) / SEGMENTS_BASSIN * math.pi * 2
		local longueur = 2 * math.pi * 27.7 / SEGMENTS_BASSIN + 0.4
		local cfr = CFrame.lookAt(surPlace(a, 27.7, 0.6), Vector3.new(0, 0.6, 0))
		part({ Name = "RebordBassin", CFrame = cfr, Size = Vector3.new(longueur, 2.2, 1.6), Material = Enum.Material.Limestone,
			Color = Color3.fromRGB(205, 198, 186), Parent = place })
	end
	-- quelques nénuphars sur l'eau
	for k = 0, 9 do
		local a = hasardDeco:NextNumber(0, math.pi * 2)
		local r = hasardDeco:NextNumber(21.5, 25.5)
		local d = hasardDeco:NextNumber(1.6, 2.6)
		part({ Name = "Nenuphar", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, d, d),
			CFrame = CFrame.new(surPlace(a, r, 1.72)) * CFrame.Angles(0, a, math.rad(90)), Material = Enum.Material.Grass,
			Color = Color3.fromRGB(70, 130, 60), CanCollide = false, Parent = place })
		if k % 3 == 0 then
			part({ Name = "Fleur", Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.4, 0.6), Position = surPlace(a, r, 1.9),
				Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(255, 190, 220), CanCollide = false, Parent = place })
		end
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
local CENTRE_GALERIE = surPlace(math.rad(Config.GALERIE.angle), Config.GALERIE.centre, 0)
local ECART_PILIER = 7.5 -- en degrés : les piliers sont à 7,5° de chaque côté du centre de l'entrée
do
	local RAYON_MUR = RAYON_PLACE + 1.5
	-- un arc de muret entre chaque paire d'entrées, d'un pilier à l'autre : les ouvertures sont pile en face des marches
	for i, e in ENTREES do
		local suivant = ENTREES[i % #ENTREES + 1] + (i == #ENTREES and 360 or 0)
		local debutArc, finArc = math.rad(e + ECART_PILIER), math.rad(suivant - ECART_PILIER)
		local MORCEAUX = 9
		for k = 0, MORCEAUX - 1 do
			local a = debutArc + (k + 0.5) / MORCEAUX * (finArc - debutArc)
			local longueur = (finArc - debutArc) / MORCEAUX * RAYON_MUR + 0.3
			local cfm = CFrame.lookAt(surPlace(a, RAYON_MUR, 1.3), Vector3.new(0, 1.3, 0))
			-- la galerie des boutiques traverse le mur : pas de muret à cet endroit
			if (surPlace(a, RAYON_MUR, 0) - CENTRE_GALERIE).Magnitude < Config.GALERIE.rayon - 0.5 then
				continue
			end
			part({ Name = "Muret", CFrame = cfm, Size = Vector3.new(longueur, 2.4, 1.6), Material = Enum.Material.Brick, Color = BRIQUE, Parent = place })
			part({ Name = "Chaperon", CFrame = cfm + Vector3.new(0, 1.35, 0), Size = Vector3.new(longueur + 0.1, 0.35, 2.2),
				Material = Enum.Material.Slate, Color = Color3.fromRGB(120, 115, 112), Parent = place })
		end
	end
	-- piliers de chaque côté des entrées, avec une boule de pierre
	for _, e in ENTREES do
		for _, cote in { -ECART_PILIER, ECART_PILIER } do
			local a = math.rad(e + cote)
			local cfp = CFrame.lookAt(surPlace(a, RAYON_MUR, 2.4), Vector3.new(0, 2.4, 0))
			part({ Name = "Pilier", CFrame = cfp, Size = Vector3.new(3, 4.8, 3), Material = Enum.Material.Brick, Color = BRIQUE, Parent = place })
			part({ Name = "ChapeauPilier", CFrame = cfp + Vector3.new(0, 2.6, 0), Size = Vector3.new(3.6, 0.5, 3.6),
				Material = Enum.Material.Slate, Color = Color3.fromRGB(120, 115, 112), Parent = place })
			-- colonne de l'arche au-dessus du pilier
			part({ Name = "ColonneArche", CFrame = cfp + Vector3.new(0, 8.45, 0), Size = Vector3.new(2.6, 11.4, 2.6), Material = Enum.Material.Brick, Color = BRIQUE, Parent = place })
			part({ Name = "ChapiteauArche", CFrame = cfp + Vector3.new(0, 14.35, 0), Size = Vector3.new(3.4, 0.5, 3.4), Material = Enum.Material.Slate,
				Color = Color3.fromRGB(120, 115, 112), Parent = place })
		end
	end
	-- une arche au-dessus de chaque entrée, avec une clé de voûte dorée, une lanterne et des fanions
	-- de la couleur de la base en face
	for i, e in ENTREES do
		local gauche = surPlace(math.rad(e - ECART_PILIER), RAYON_MUR, 16.8)
		local droite = surPlace(math.rad(e + ECART_PILIER), RAYON_MUR, 16.8)
		local milieu = (gauche + droite) / 2
		local cote = (droite - gauche) / 2
		local SEGMENTS = 12
		local points = {}
		for k = 0, SEGMENTS do
			local theta = math.pi - k / SEGMENTS * math.pi
			points[k] = milieu + cote * math.cos(theta) + Vector3.new(0, math.sin(theta) * 5.5, 0)
		end
		local couleurBase = COULEURS_BASES[(i - 1) % #COULEURS_BASES + 1]
		for k = 0, SEGMENTS - 1 do
			local a, b = points[k], points[k + 1]
			local longueur = (b - a).Magnitude + 0.5
			-- le haut de chaque pierre pointe vers l'extérieur de l'arche (sinon les pierres presque
			-- verticales tournent n'importe comment et l'arche fait des X)
			local exterieur = ((a + b) / 2 - milieu).Unit
			local cfs = CFrame.lookAt((a + b) / 2, b, exterieur)
			part({ Name = "Arche", CFrame = cfs, Size = Vector3.new(2.2, 2.2, longueur), Material = Enum.Material.Brick, Color = BRIQUE, Parent = place })
			part({ Name = "BordArche", CFrame = cfs * CFrame.new(0, 1.2, 0), Size = Vector3.new(2.6, 0.3, longueur), Material = Enum.Material.Slate,
				Color = Color3.fromRGB(120, 115, 112), Parent = place })
		end
		local sommet = points[SEGMENTS / 2]
		local versCentre = CFrame.lookAt(sommet, Vector3.new(0, sommet.Y, 0))
		part({ Name = "CleDeVoute", CFrame = versCentre, Size = Vector3.new(2.4, 2.8, 2.6), Material = Enum.Material.Metal, Color = Color3.fromRGB(230, 185, 70), Parent = place })
		part({ Name = "GemmeVoute", CFrame = versCentre * CFrame.new(0, 0, -1.35) * CFrame.Angles(0, 0, math.rad(45)), Size = Vector3.new(1, 1, 0.3),
			Material = Enum.Material.Neon, Color = couleurBase, Parent = place })
		Lanterne.creer(versCentre * CFrame.new(0, -4.2, 0), place, 1)
		part({ Name = "ChaineLanterne", CFrame = versCentre * CFrame.new(0, -2.3, 0), Size = Vector3.new(0.2, 1.8, 0.2), Material = Enum.Material.Metal,
			Color = Color3.fromRGB(50, 50, 55), CanCollide = false, Parent = place })
		-- guirlande de fanions sous l'arche, accrochés à une corde
		local function pointCorde(t)
			return gauche:Lerp(droite, t) + Vector3.new(0, -1.2 - math.sin(t * math.pi) * 1.8, 0)
		end
		for k = 0, 9 do
			local a, b = pointCorde(k / 10), pointCorde((k + 1) / 10)
			part({ Name = "Corde", CFrame = CFrame.lookAt((a + b) / 2, b), Size = Vector3.new(0.12, 0.12, (b - a).Magnitude + 0.05),
				Material = Enum.Material.Fabric, Color = Color3.fromRGB(90, 70, 50), CanCollide = false, Parent = place })
		end
		for k = 1, 9 do
			local t = k / 10
			local point = pointCorde(t) + Vector3.new(0, -0.7, 0)
			part({ Name = "Fanion", CFrame = CFrame.lookAt(point, point + (point - Vector3.new(0, point.Y, 0))) * CFrame.Angles(0, 0, math.rad(45)),
				Size = Vector3.new(1, 1, 0.08), Material = Enum.Material.Fabric, Color = k % 2 == 0 and couleurBase or Color3.fromRGB(250, 245, 235),
				CanCollide = false, Parent = place })
		end
	end
end

-- ===== Place surélevée : toute la place monte au-dessus de l'herbe =====
-- ===== Relief et couleurs sur la place (elle faisait vide) =====
-- rosace de dalles en brique de deux couleurs autour de la fontaine, 8 allées en brique vers les entrées
-- (légèrement en relief, avec une bordure sombre), bacs à fleurs en brique avec tes fleurs entre les allées
do
	local TERRE_CUITE = Color3.fromRGB(186, 106, 74)
	local SABLE = Color3.fromRGB(222, 196, 150)
	local ARDOISE = Color3.fromRGB(96, 92, 98)
	local deco = Instance.new("Model")
	deco.Name = "ReliefPlace"
	deco.Parent = place
	-- rosace : un disque d'ardoise dessous (les bords forment deux anneaux continus), puis 48 dalles en couronne
	-- assez larges pour se toucher (couleurs alternées, l'une un tout petit peu plus haute que l'autre)
	do
		local cfd, tailled = debout(0.3, 81.6, Vector3.new(0, hautPave + 0.06, 0))
		part({ Name = "DisqueRosace", CFrame = cfd, Size = tailled, Material = Enum.Material.Slate, Color = ARDOISE, Parent = deco })
	end
	for k = 0, 47 do
		local a = (k + 0.5) / 48 * math.pi * 2
		local rayon = 36.7
		local longueur = 2 * math.pi * 40 / 48 + 0.15 -- largeur du bord extérieur : pas de trou entre deux dalles
		local hauteur = 0.3 + (k % 2) * 0.04
		local cf = CFrame.lookAt(surPlace(a, rayon, hautPave + hauteur / 2), Vector3.new(0, hautPave + hauteur / 2, 0))
		part({ Name = "DalleRosace", CFrame = cf, Size = Vector3.new(longueur, hauteur, 6.6), Material = Enum.Material.Brick,
			Color = k % 2 == 0 and TERRE_CUITE or SABLE, Parent = deco })
	end
	-- allées en brique vers chaque entrée, en chevrons de deux couleurs
	for _, e in ENTREES do
		local a = math.rad(e)
		local dir = Vector3.new(math.sin(a), 0, math.cos(a))
		local cote = Vector3.new(dir.Z, 0, -dir.X)
		local debutAllee, finAllee = 40.6, RAYON_PLACE - 3
		local pas = 2.5
		local n = 0
		for d = debutAllee, finAllee, pas do
			n += 1
			local centre = dir * (d + pas / 2) + Vector3.new(0, hautPave + 0.08, 0)
			for _, c in { -1, 1 } do
				part({ Name = "BriqueAllee", CFrame = CFrame.lookAt(centre + cote * c * 2.3, centre + cote * c * 2.3 + dir) * CFrame.Angles(0, math.rad(c * 35), 0),
					Size = Vector3.new(4.2, 0.16, 1.6), Material = Enum.Material.Brick, Color = (n + (c > 0 and 1 or 0)) % 2 == 0 and TERRE_CUITE or SABLE, Parent = deco })
			end
		end
		for _, c in { -1, 1 } do
			local milieu = dir * ((debutAllee + finAllee) / 2) + cote * c * 5.4 + Vector3.new(0, hautPave + 0.12, 0)
			part({ Name = "BordureAllee", CFrame = CFrame.lookAt(milieu, milieu + dir), Size = Vector3.new(0.8, 0.26, finAllee - debutAllee + 1.2), Material = Enum.Material.Slate,
				Color = ARDOISE, Parent = deco })
		end
	end
	-- (plus de bacs à fleurs sur la place)
end

local DECALAGE = SOL + 1.2
place:PivotTo(place:GetPivot() + Vector3.new(0, DECALAGE, 0))
hautSocle += DECALAGE
local HAUT_PLACE = hautPave + DECALAGE -- dessus des pavés
-- un socle de pierre sous la place pour qu'elle ne flotte pas
do
	-- de 3 sous le sol jusqu'à juste sous les pavés (avant, il dépassait au-dessus de la place si le sol n'était pas à 0)
	local bas, haut = SOL - 3, DECALAGE - 0.45
	local cfs, tailles = debout(haut - bas, (RAYON_PLACE + 4) * 2, Vector3.new(0, (bas + haut) / 2, 0))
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
	local PIERRE_CHEMIN = Color3.fromRGB(134, 130, 124) -- (20 % plus foncé)
	local BORDURE = Color3.fromRGB(84, 80, 77)
	local hauteurMarches = HAUT_PLACE - SOL
	for _, e in ENTREES do
		local a = math.rad(e)
		local dehors = Vector3.new(math.sin(a), 0, math.cos(a))
		local function repereA(r, y)
			local p = dehors * r + Vector3.new(0, y, 0)
			return CFrame.lookAt(p, p + dehors)
		end
		-- un palier au niveau de la place qui entre dans l'ouverture, puis 3 marches : tout est collé à la place
		local largeurMarches = 2 * math.sin(math.rad(ECART_PILIER)) * (RAYON_PLACE + 1.5) - 3.4
		local debutPalier = RAYON_PLACE - 3
		part({ Name = "Palier", Size = Vector3.new(largeurMarches, hauteurMarches + 1, 8.5), CFrame = repereA(debutPalier + 4.25, SOL + (hauteurMarches - 1) / 2 + 0.02),
			Material = Enum.Material.Slate, Color = Color3.fromRGB(120, 116, 112), Parent = chemins })
		local debut = debutPalier + 8.5
		for m = 1, 3 do
			local haut = SOL + hauteurMarches * (4 - m) / 4
			local epaisseur = haut - SOL + 1
			part({ Name = "Marche", Size = Vector3.new(largeurMarches + m * 1.2, epaisseur, 2.4), CFrame = repereA(debut + (m - 0.5) * 2.4 - 0.05, haut - epaisseur / 2),
				Material = Enum.Material.Slate, Color = m % 2 == 0 and Color3.fromRGB(108, 104, 101) or Color3.fromRGB(100, 96, 93), Parent = chemins })
		end
		debut += 7.2 - 6.4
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
		-- (plus de lampadaires le long des chemins : demandé)
	end
end
-- vraie eau (terrain) dans le bassin de la fontaine : elle bouge et reflète le ciel
-- (on remplit depuis le sol : le terrain marche par blocs de 4 studs, comme ça la surface tombe à la bonne hauteur)
do
	-- la surface est juste sous le dessus du rebord de pierre : le bord arrondi de l'eau du terrain est caché dessous
	-- eau plate faite d'une pièce (l'eau du terrain faisait un bourrelet en forme de beigne sur les bords)
	local hautEau = DECALAGE + 1.4
	local surface = part({ Name = "EauFontaine", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 56, 56),
		CFrame = CFrame.new(0, hautEau - 0.15, 0) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Glass,
		Color = Color3.fromRGB(70, 160, 200), Transparency = 0.42, Reflectance = 0.28, CanCollide = false, CastShadow = false, Parent = place })
	-- profondeur : une couche bleu-vert sous la surface, puis le fond sombre (l'eau paraît plus profonde au milieu)
	part({ Name = "ProfondeurFontaine", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 55.8, 55.8),
		CFrame = CFrame.new(0, hautEau - 1.1, 0) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Glass,
		Color = Color3.fromRGB(30, 120, 140), Transparency = 0.55, CanCollide = false, CastShadow = false, Parent = place })
	part({ Name = "FondFontaine", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 55.8, 55.8),
		CFrame = CFrame.new(0, hautEau - 2.2, 0) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Slate,
		Color = Color3.fromRGB(28, 78, 98), CanCollide = false, Parent = place })
	-- reflets du soleil qui scintillent sur l'eau
	local reflets = Instance.new("ParticleEmitter")
	reflets.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	reflets.Color = ColorSequence.new(Color3.fromRGB(255, 255, 240))
	reflets.LightEmission = 1
	reflets.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.5), NumberSequenceKeypoint.new(1, 0) })
	reflets.Lifetime = NumberRange.new(0.6, 1.2)
	reflets.Speed = NumberRange.new(0, 0)
	reflets.Rate = 14
	reflets.Parent = surface
	-- jets d'eau qui partent du pied de la statue et retombent dans le bassin
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		local bec = part({ Name = "BecFontaine", Size = Vector3.new(0.8, 0.8, 0.8), Shape = Enum.PartType.Ball,
			CFrame = CFrame.lookAt(Vector3.new(math.sin(a) * 21.5, hautEau + 0.2, math.cos(a) * 21.5), Vector3.new(math.sin(a) * 40, hautEau + 14, math.cos(a) * 40)),
			Material = Enum.Material.Metal, Color = Color3.fromRGB(222, 182, 80), CanCollide = false, Parent = place })
		local jet = Instance.new("ParticleEmitter")
		jet.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		jet.Color = ColorSequence.new(Color3.fromRGB(210, 240, 255), Color3.fromRGB(140, 200, 240))
		jet.LightEmission = 0.3
		jet.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 0.8) })
		jet.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0.25) })
		jet.Lifetime = NumberRange.new(0.6, 0.7)
		jet.Speed = NumberRange.new(10.5, 11.5)
		jet.SpreadAngle = Vector2.new(3, 3)
		jet.Acceleration = Vector3.new(0, -26, 0)
		jet.EmissionDirection = Enum.NormalId.Front
		jet.Rate = 45
		jet.Parent = bec
	end
	-- (plus de rides qui s'ouvrent sur l'eau : demandé)
end
-- effets de tes packs sur la place : lucioles de lumière autour de la statue et scintillement sur la fontaine
task.spawn(function()
	local dossierEffets = ReplicatedStorage:WaitForChild("Effets3D", 60)
	if not dossierEffets then
		return
	end
	task.wait(1)
	local Effets = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Effets"))
	local support = part({ Name = "EffetsPlace", Size = Vector3.new(40, 1, 40), CFrame = CFrame.new(0, hautSocle + 6, 0), Transparency = 1, CanCollide = false,
		CanQuery = false, CanTouch = false, Parent = place })
	for _, mot in { "light", "sparkle effect", "sparkle" } do
		local effet = Effets.active(mot)
		if effet then
			effet.Rate = math.clamp(effet.Rate, 4, 12)
			effet.Parent = support
		end
	end
end)
spawn.Position = Vector3.new(0, HAUT_PLACE - 0.4, 66) -- à fleur du sol
workspace:SetAttribute("HauteurPlace", HAUT_PLACE)

-- ===== Route en cercle qui relie toutes les bases =====
local route = Instance.new("Model")
route.Name = "Route"
route.Parent = carte
local SEGMENTS = 96
for i = 0, SEGMENTS - 1 do
	local a = (i + 0.5) / SEGMENTS * math.pi * 2
	local longueur = 2 * math.pi * RAYON_ROUTE / SEGMENTS + 0.6
	local centre = Vector3.new(math.sin(a), 0, math.cos(a)) * RAYON_ROUTE
	local repereRoute = CFrame.lookAt(centre, centre + Vector3.new(math.cos(a), 0, -math.sin(a)))
	-- chemin de pierre comme les autres allées : pavés au milieu, bandes de terre battue, bordures en pierre plate
	part({ Name = "Route", Size = Vector3.new(LARGEUR_ROUTE - 7, 1, longueur), CFrame = repereRoute + Vector3.new(0, -0.35, 0),
		Material = Enum.Material.Cobblestone, Color = (i % 3 == 0) and Color3.fromRGB(147, 142, 134) or Color3.fromRGB(142, 138, 130), Parent = route })
	for _, cote in { -1, 1 } do
		part({ Name = "Route", Size = Vector3.new(3.5, 1, longueur), CFrame = repereRoute * CFrame.new(cote * (LARGEUR_ROUTE / 2 - 1.75), -0.37, 0),
			Material = Enum.Material.Ground, Color = Color3.fromRGB(150, 118, 82), Parent = route })
		part({ Name = "BordureRoute", Size = Vector3.new(1.2, 1, longueur), CFrame = repereRoute * CFrame.new(cote * (LARGEUR_ROUTE / 2 + 0.6), -0.3, 0),
			Material = Enum.Material.Slate, Color = Color3.fromRGB(112, 107, 102), Parent = route })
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
	return Config.abreger(n) .. " $"
end

-- panneau d'amélioration : socle en pierre, deux poteaux en bois avec boules dorées, grande planche encadrée d'or,
-- (plus de toit ni d'emblème au-dessus : design simple d'avant).
-- L'écran montre le titre, le niveau avec une barre, l'effet, et un gros bouton prix (vert, ou doré quand c'est MAX).
local function creerPanneauAmelioration(modele, cf, couleur, genre, echelle)
	local bois = Color3.fromRGB(96, 64, 40)
	local OR = Color3.fromRGB(240, 190, 70)
	local fonce = couleur:Lerp(Color3.new(0, 0, 0), 0.45)
	local groupe = Instance.new("Model")
	groupe.Name = "Panneau_" .. (genre or "")
	groupe.Parent = modele
	-- echelle donnée = petit panneau simple (deux poteaux de bois, la planche et son cadre, rien d'autre)
	local simple = echelle ~= nil
	local e = echelle or 1
	local function ici(x, y, z)
		return cf * CFrame.new(x * e, y * e, z * e)
	end
	-- repère de la planche : le petit panneau est penché vers l'arrière (comme un pupitre) : on lit bien dessus, même de haut
	local cfPlanche = ici(0, 7.2, 0)
	local NOIR_P = Color3.fromRGB(28, 28, 32)
	if simple then
		-- panneau tout simple et droit : deux poteaux noirs fins, une planche sombre, un fin cadre noir
		for _, x in { -5.4, 5.4 } do
			part({ Name = "PiedPanneau", Size = Vector3.new(0.5, 10.8, 0.5) * e, CFrame = ici(x, 5.4, 0.45), Material = Enum.Material.SmoothPlastic, Color = NOIR_P, Parent = groupe })
		end
	else
		-- socle : dalle de pierre et deux blocs sous les poteaux
		part({ Name = "SoclePanneau", Size = Vector3.new(13, 0.6, 4), CFrame = cf * CFrame.new(0, 0.3, 0.4), Material = Enum.Material.Slate,
			Color = Color3.fromRGB(120, 116, 112), Parent = groupe })
		for _, x in { -5.4, 5.4 } do
			part({ Name = "PiedPierre", Size = Vector3.new(2, 1.4, 2), CFrame = cf * CFrame.new(x, 1.3, 0.4), Material = Enum.Material.Cobblestone,
				Color = Color3.fromRGB(150, 144, 136), Parent = groupe })
			part({ Name = "PiedPanneau", Size = Vector3.new(1, 10.4, 1), CFrame = cf * CFrame.new(x, 6.6, 0.4), Material = Enum.Material.Wood, Color = bois, Parent = groupe })
			part({ Name = "BagueOr", Size = Vector3.new(1.2, 0.3, 1.2), CFrame = cf * CFrame.new(x, 3, 0.4), Material = Enum.Material.Metal, Color = OR, Parent = groupe })
			part({ Name = "BouleOr", Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), CFrame = cf * CFrame.new(x, 12.4, 0.4), Material = Enum.Material.Metal,
				Color = OR, Parent = groupe })
		end
	end
	-- planche et cadre doré (quatre baguettes qui se touchent)
	local planche = part({ Name = "Panneau", Size = Vector3.new(10.4, 7.2, 0.5) * e, CFrame = cfPlanche, Material = simple and Enum.Material.SmoothPlastic or Enum.Material.WoodPlanks,
		Color = simple and Color3.fromRGB(32, 26, 44) or Color3.fromRGB(140, 98, 62), Parent = groupe })
	local couleurCadre = simple and NOIR_P or OR
	local matiereCadre = simple and Enum.Material.SmoothPlastic or Enum.Material.Metal
	for _, y in { -3.75, 3.75 } do
		part({ Name = "Cadre", Size = Vector3.new(11.2, 0.4, 0.7) * e, CFrame = cfPlanche * CFrame.new(0, y * e, 0), Material = matiereCadre, Color = couleurCadre, Parent = groupe })
	end
	for _, x in { -5.4, 5.4 } do
		part({ Name = "Cadre", Size = Vector3.new(0.4, 7.9, 0.7) * e, CFrame = cfPlanche * CFrame.new(x * e, 0, 0), Material = matiereCadre, Color = couleurCadre, Parent = groupe })
	end
	-- (plus de petit toit ni d'emblème rond au-dessus : panneau simple comme avant, demandé)
	-- point invisible en haut de la planche : étincelles quand on achète, petite lueur quand on peut acheter
	local embleme = part({ Name = "PointEtincelles", Size = Vector3.new(1, 1, 1), CFrame = cfPlanche * CFrame.new(0, 4 * e, 0.6), Transparency = 1, CanCollide = false,
		CanQuery = false, CanTouch = false, Parent = groupe })
	local lueur = Instance.new("PointLight")
	lueur.Color = couleur
	lueur.Range = 7
	lueur.Brightness = 0.5
	lueur.Parent = embleme
	-- étincelles quand on achète
	local etincelles = Instance.new("ParticleEmitter")
	etincelles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	etincelles.Color = ColorSequence.new(couleur, Color3.new(1, 1, 1))
	etincelles.Size = NumberSequence.new(0.8, 0)
	etincelles.Lifetime = NumberRange.new(0.6, 1)
	etincelles.Speed = NumberRange.new(8, 14)
	etincelles.SpreadAngle = Vector2.new(70, 70)
	etincelles.LightEmission = 1
	etincelles.Rate = 0
	etincelles.Parent = embleme

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40 / e
	gui.LightInfluence = 0
	gui.Parent = planche
	local fond = Instance.new("Frame")
	fond.Size = UDim2.new(1, -20, 1, -20)
	fond.Position = UDim2.fromOffset(10, 10)
	fond.BackgroundColor3 = Color3.fromRGB(32, 26, 44)
	fond.Parent = gui
	Instance.new("UICorner", fond).CornerRadius = UDim.new(0, 22)
	local degradeFond = Instance.new("UIGradient")
	degradeFond.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 170))
	degradeFond.Rotation = 90
	degradeFond.Parent = fond
	local trait = Instance.new("UIStroke")
	trait.Color = couleur
	trait.Thickness = 6
	trait.Parent = fond
	-- bandeau de titre de la couleur de l'amélioration
	local bandeau = Instance.new("Frame")
	bandeau.Size = UDim2.fromScale(1, 0.24)
	bandeau.BackgroundColor3 = fonce
	bandeau.Parent = fond
	Instance.new("UICorner", bandeau).CornerRadius = UDim.new(0, 22)
	local function ligne(parent, x, y, l, h, coul, contour)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Position = UDim2.fromScale(x, y)
		t.Size = UDim2.fromScale(l, h)
		t.Font = Enum.Font.LuckiestGuy
		t.TextScaled = true
		t.TextColor3 = coul
		local c = Instance.new("UIStroke")
		c.Thickness = 3
		c.Color = contour or Color3.fromRGB(20, 14, 28)
		c.Parent = t
		t.Parent = parent
		return t
	end
	local panneau = {
		titre = ligne(bandeau, 0.05, 0.12, 0.9, 0.76, Color3.new(1, 1, 1), fonce:Lerp(Color3.new(0, 0, 0), 0.5)),
		niveau = ligne(fond, 0.06, 0.265, 0.88, 0.13, Color3.fromRGB(235, 235, 248)),
		effet = ligne(fond, 0.05, 0.49, 0.9, 0.16, couleur:Lerp(Color3.new(1, 1, 1), 0.55)),
		prix = nil,
		genre = genre,
		planche = planche,
	}
	-- barre de niveau
	local barre = Instance.new("Frame")
	barre.Position = UDim2.fromScale(0.1, 0.41)
	barre.Size = UDim2.fromScale(0.8, 0.06)
	barre.BackgroundColor3 = Color3.fromRGB(16, 12, 22)
	barre.Parent = fond
	Instance.new("UICorner", barre).CornerRadius = UDim.new(1, 0)
	local remplie = Instance.new("Frame")
	remplie.Size = UDim2.fromScale(0, 1)
	remplie.BackgroundColor3 = couleur
	remplie.Parent = barre
	Instance.new("UICorner", remplie).CornerRadius = UDim.new(1, 0)
	-- le prix est écrit sur un bouton, comme un bouton à cliquer
	local boutonPrix = Instance.new("Frame")
	boutonPrix.AnchorPoint = Vector2.new(0.5, 0)
	boutonPrix.Position = UDim2.fromScale(0.5, 0.67)
	boutonPrix.Size = UDim2.fromScale(0.76, 0.27)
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
	local textePrix = ligne(boutonPrix, 0.06, 0.1, 0.88, 0.8, Color3.new(1, 1, 1), Color3.fromRGB(20, 80, 30))
	local contourPrix = textePrix:FindFirstChildOfClass("UIStroke")
	panneau.prix = textePrix
	panneau.boutonPrix = boutonPrix

	-- on clique directement sur le panneau (seul le propriétaire de la base peut acheter)
	local bouton = Instance.new("ClickDetector")
	bouton.MaxActivationDistance = 0
	bouton.Parent = planche
	panneau.bouton = bouton
	function panneau.activer(oui)
		bouton.MaxActivationDistance = oui and 45 or 0
		embleme.Material = oui and Enum.Material.Neon or Enum.Material.SmoothPlastic
		embleme.Color = oui and couleur:Lerp(Color3.new(0, 0, 0), 0.15) or couleur
		lueur.Enabled = oui
	end
	-- niveau actuel / maximum : remplit la barre
	function panneau.progression(fait, total)
		remplie.Size = UDim2.fromScale(math.clamp(total > 0 and fait / total or 1, 0, 1), 1)
	end
	-- effet d'achat : son d'amélioration, étincelles, et le panneau « saute » un peu
	function panneau.achete()
		Sons.jouerSur(planche, "Amelioration")
		etincelles:Emit(40)
		local depart = embleme.CFrame
		task.spawn(function()
			for k = 1, 12 do
				embleme.CFrame = depart + Vector3.new(0, math.sin(k / 12 * math.pi) * 1.2, 0)
				task.wait(0.03)
			end
			embleme.CFrame = depart
		end)
	end
	function panneau.afficher(titre, niveau, effet, prix)
		panneau.titre.Text = titre
		panneau.niveau.Text = niveau
		panneau.effet.Text = effet
		if prix then
			panneau.prix.Text = formaterPrix(prix)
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
	-- devant, le rebord s'ouvre entre les deux piliers de l'arche : c'est la vraie entrée de la base
	local OUVERTURE = 11.5
	local LX = BASE_DEMI_X -- demi-largeur (gauche-droite) ; « demi » reste la distance jusqu'à l'entrée
	local longueurAvant = (LX * 2 + 4) / 2 - OUVERTURE
	local LONGUEUR = BASE_Z_FOND - BASE_Z_AVANT -- 140 : la base est plus courte qu'avant
	local MILIEU_Z = (BASE_Z_FOND + BASE_Z_AVANT) / 2
	for _, cote in { { 0, BASE_Z_FOND + 1, LX * 2 + 4, 2 }, { -(OUVERTURE + longueurAvant / 2), -demi - 1, longueurAvant, 2 }, { OUVERTURE + longueurAvant / 2, -demi - 1, longueurAvant, 2 },
		{ LX + 1, MILIEU_Z, 2, LONGUEUR }, { -LX - 1, MILIEU_Z, 2, LONGUEUR } } do
		part({ Name = "Bordure", Size = Vector3.new(cote[3], 1.6, cote[4]), CFrame = repere * CFrame.new(cote[1], 0.5, cote[2]),
			Material = Enum.Material.Concrete, Color = GRIS, Parent = modele })
	end
	-- rampe pavée en pente douce qui part de la route et monte jusqu'au sol de la base (plus de marche à sauter)
	local rampe = Instance.new("WedgePart")
	rampe.Name = "RampeEntree"
	rampe.Anchored = true
	rampe.Size = Vector3.new(OUVERTURE * 2, 0.9, 4.2)
	rampe.CFrame = repere * CFrame.new(0, 0.6, -demi - 2.1)
	rampe.Material = Enum.Material.Cobblestone
	rampe.Color = Color3.fromRGB(175, 170, 160)
	rampe.TopSurface = Enum.SurfaceType.Smooth
	rampe.BottomSurface = Enum.SurfaceType.Smooth
	rampe.Parent = modele
	part({ Name = "SeuilEntree", Size = Vector3.new(OUVERTURE * 2, 0.22, 2.2), CFrame = repere * CFrame.new(0, 1.04, -demi + 1.1),
		Material = Enum.Material.Slate, Color = Color3.fromRGB(150, 144, 136), Parent = modele })
	part({ Name = "Herbe", Size = Vector3.new(LX * 2, 1, LONGUEUR), CFrame = repere * CFrame.new(0, 0.5, MILIEU_Z),
		Material = Enum.Material.Grass, Color = Color3.fromRGB(120, 185, 80), Parent = modele })
	-- « Sol » : point de repère invisible au centre de l'ancienne base (les autres scripts placent tout par rapport à lui)
	part({ Name = "Sol", Size = Vector3.new(1, 1, 1), CFrame = repere * CFrame.new(0, 0.5, 0), Transparency = 1, CanCollide = false, CanQuery = false,
		Parent = modele })
	-- lumière dans les 4 coins de la base (sans lampadaire : des lumières invisibles en hauteur, une par quart de base)
	for _, coin in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local x = coin[1] * LX * 0.52
		local z = MILIEU_Z + coin[2] * LONGUEUR * 0.25
		local source = part({ Name = "LumiereBase", Size = Vector3.new(0.5, 0.5, 0.5), CFrame = repere * CFrame.new(x, 22, z), Transparency = 1,
			CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Parent = modele })
		local lumiere = Instance.new("PointLight")
		lumiere.Range = 60
		lumiere.Brightness = 0.9
		lumiere.Color = Color3.fromRGB(255, 244, 226)
		lumiere.Shadows = false
		lumiere.Parent = source
	end
	-- grande allée en pierre de l'entrée jusqu'au fond
	local PAVE = Color3.fromRGB(175, 170, 160)
	-- ouvertures = { { cote, debut, fin } } : morceaux de bordure enlevés là où un autre chemin arrive (raccord sans ligne)
	local function allee(x1, z1, x2, z2, sansBordure, ouvertures)
		local bord = Color3.fromRGB(112, 106, 100) -- (même bordure sombre que les terrasses des présentoirs)
		part({ Name = "Allee", Size = Vector3.new(math.abs(x2 - x1), 0.2, math.abs(z2 - z1)), CFrame = repere * CFrame.new((x1 + x2) / 2, 1.05, (z1 + z2) / 2),
			Material = Enum.Material.Cobblestone, Color = PAVE, Parent = modele })
		-- petite bordure plus foncée de chaque côté (un chemin propre)
		if sansBordure then
			return
		end
		if math.abs(x2 - x1) > math.abs(z2 - z1) then
			for _, z in { math.min(z1, z2) - 0.3, math.max(z1, z2) + 0.3 } do
				part({ Name = "BordAllee", Size = Vector3.new(math.abs(x2 - x1), 0.3, 0.6), CFrame = repere * CFrame.new((x1 + x2) / 2, 1.08, z),
					Material = Enum.Material.Slate, Color = bord, Parent = modele })
			end
		else
			for cote, x in { [-1] = math.min(x1, x2) - 0.3, [1] = math.max(x1, x2) + 0.3 } do
				-- la bordure, coupée aux ouvertures de ce côté
				local morceaux = { { math.min(z1, z2), math.max(z1, z2) } }
				for _, o in ouvertures or {} do
					if o[1] == cote then
						local suite = {}
						for _, m in morceaux do
							if o[3] <= m[1] or o[2] >= m[2] then
								table.insert(suite, m)
							else
								table.insert(suite, { m[1], o[2] })
								table.insert(suite, { o[3], m[2] })
							end
						end
						morceaux = suite
					end
				end
				for _, m in morceaux do
					if m[2] - m[1] > 0.3 then
						part({ Name = "BordAllee", Size = Vector3.new(0.6, 0.3, m[2] - m[1]), CFrame = repere * CFrame.new(x, 1.08, (m[1] + m[2]) / 2),
							Material = Enum.Material.Slate, Color = bord, Parent = modele })
					end
				end
			end
		end
	end
	-- (elle s'arrête au chemin en travers : plus de bout d'allée qui va jusqu'au fond)
	allee(-8, BASE_Z_AVANT + 2, 8, -30, false, {
		-- raccords sans bordure : allée de l'enclos, chemin de la machine, chemins en travers, allée de gauche
		{ 1, -106.2, -94.8 }, { 1, -74, -58 }, { 1, -44.6, -29 }, { -1, -44.6, -29 }, { -1, -99.6, -90.4 },
	})


	-- muret de pierre tout autour (ouvert devant) : deux rangées de pierres de teintes variées et une couverture
	local PIERRES = { Color3.fromRGB(150, 144, 136), Color3.fromRGB(136, 130, 124), Color3.fromRGB(162, 156, 146), Color3.fromRGB(124, 120, 116) }
	local hasardMur = Random.new(i * 31)
	local function muret(depart, fin)
		local longueur = (fin - depart).Magnitude
		local direction = (fin - depart).Unit
		local nombre = math.max(1, math.floor(longueur / 12))
		local pas = longueur / nombre
		for p = 0, nombre - 1 do
			local milieu = depart + direction * (p + 0.5) * pas
			local cf = repere * CFrame.lookAt(milieu, milieu + direction)
			-- muret plus haut : trois rangées de pierres et une couverture (environ 7 studs)
			part({ Name = "MuretBas", Size = Vector3.new(2.8, 2.4, pas + 0.05), CFrame = cf * CFrame.new(0, 2.2, 0), Material = Enum.Material.Slate,
				Color = PIERRES[hasardMur:NextInteger(1, #PIERRES)], Parent = modele })
			for rang, y in { 4.25, 5.95 } do
				-- rangées décalées : deux pierres de longueurs différentes
				local coupe = hasardMur:NextNumber(0.35, 0.65) * pas
				local largeur = rang == 1 and 2.6 or 2.4
				part({ Name = "MuretHaut", Size = Vector3.new(largeur, 1.7, coupe - 0.1), CFrame = cf * CFrame.new(0, y, -pas / 2 + coupe / 2), Material = Enum.Material.Cobblestone,
					Color = PIERRES[hasardMur:NextInteger(1, #PIERRES)], Parent = modele })
				part({ Name = "MuretHaut", Size = Vector3.new(largeur, 1.7, pas - coupe - 0.1), CFrame = cf * CFrame.new(0, y, coupe / 2), Material = Enum.Material.Cobblestone,
					Color = PIERRES[hasardMur:NextInteger(1, #PIERRES)], Parent = modele })
			end
			part({ Name = "Couverture", Size = Vector3.new(3.2, 0.6, pas + 0.1), CFrame = cf * CFrame.new(0, 7.1, 0), Material = Enum.Material.Limestone,
				Color = Color3.fromRGB(200, 194, 182), Parent = modele })
		end
		-- un gros pilier de pierre à chaque bout
		for _, bout in { depart, fin } do
			part({ Name = "PilierMuret", Size = Vector3.new(4, 8.4, 4), CFrame = repere * CFrame.new(bout + Vector3.new(0, 4.7, 0)), Material = Enum.Material.Slate,
				Color = Color3.fromRGB(118, 113, 108), Parent = modele })
			part({ Name = "ChapeauMuret", Size = Vector3.new(4.8, 0.7, 4.8), CFrame = repere * CFrame.new(bout + Vector3.new(0, 9.2, 0)), Material = Enum.Material.Limestone,
				Color = Color3.fromRGB(200, 194, 182), Parent = modele })
		end
	end
	muret(Vector3.new(-LX, 0, BASE_Z_FOND), Vector3.new(LX, 0, BASE_Z_FOND))
	muret(Vector3.new(-LX, 0, -demi), Vector3.new(-LX, 0, BASE_Z_FOND))
	muret(Vector3.new(LX, 0, -demi), Vector3.new(LX, 0, BASE_Z_FOND))
	muret(Vector3.new(-LX, 0, -demi), Vector3.new(-17, 0, -demi))
	muret(Vector3.new(17, 0, -demi), Vector3.new(LX, 0, -demi))

	-- grande arche d'entrée en pierre, aux couleurs de la base :
	-- piliers avec bannières, arc de pierres taillées avec une clé de voûte lumineuse, orbes au sommet
	local PIERRE_ARCHE = Color3.fromRGB(214, 206, 192)
	local fonce = couleur:Lerp(Color3.new(0, 0, 0), 0.35)
	for _, x in { -15, 15 } do
		part({ Name = "SoclePilier", Size = Vector3.new(7, 2, 7), CFrame = repere * CFrame.new(x, 1.5, -demi), Material = Enum.Material.Slate,
			Color = Color3.fromRGB(110, 105, 100), Parent = modele })
		part({ Name = "Pilier", Size = Vector3.new(5, 14, 5), CFrame = repere * CFrame.new(x, 9, -demi), Material = Enum.Material.Limestone,
			Color = PIERRE_ARCHE, Parent = modele })
		for _, y in { 5, 13 } do
			part({ Name = "BaguePilier", Size = Vector3.new(5.6, 0.7, 5.6), CFrame = repere * CFrame.new(x, y, -demi), Material = Enum.Material.Metal,
				Color = Color3.fromRGB(214, 172, 80), Parent = modele })
		end
		-- bannière aux couleurs de la base, sur la face avant du pilier
		local banniere = part({ Name = "Banniere", Size = Vector3.new(3.4, 7, 0.2), CFrame = repere * CFrame.new(x, 8.6, -demi - 2.62),
			Material = Enum.Material.Fabric, Color = couleur, Parent = modele })
		part({ Name = "BordBanniere", Size = Vector3.new(3.8, 0.35, 0.3), CFrame = banniere.CFrame * CFrame.new(0, 3.6, 0), Material = Enum.Material.Metal,
			Color = Color3.fromRGB(214, 172, 80), Parent = modele })
		part({ Name = "PointeBanniere", Size = Vector3.new(2.4, 2.4, 0.2), CFrame = banniere.CFrame * CFrame.new(0, -3.5, 0) * CFrame.Angles(0, 0, math.rad(45)),
			Material = Enum.Material.Fabric, Color = couleur, Parent = modele })
		part({ Name = "Embleme", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, 2, 2), CFrame = banniere.CFrame * CFrame.new(0, 0.8, -0.12) * CFrame.Angles(0, math.rad(90), 0),
			Material = Enum.Material.Metal, Color = Color3.fromRGB(240, 205, 110), Parent = modele })
	end
	-- l'arc : 13 pierres taillées en demi-cercle
	local RAYON_ARC, HAUT_ARC = 15, 16
	for k = 0, 12 do
		local t = (k + 0.5) / 13 * math.pi
		local position = Vector3.new(math.cos(t) * RAYON_ARC, HAUT_ARC + math.sin(t) * RAYON_ARC, -demi)
		local clef = k == 6
		-- assez larges pour se toucher sur le bord extérieur de l'arc (plus de trous entre les pierres).
		-- Une pierre sur deux est un peu plus épaisse : deux pierres qui se chevauchent n'ont jamais leurs faces
		-- au même endroit (avant, les textures se mélangeaient et clignotaient), et aucune n'a la même épaisseur que les piliers.
		local epaisseur = clef and 6 or (k % 2 == 0 and 5.5 or 4.7)
		local pierre = part({ Name = clef and "CleDeVoute" or "Voussoir", Size = Vector3.new(clef and 4.8 or 4.6, clef and 5 or 4.4, epaisseur),
			CFrame = repere * CFrame.new(position) * CFrame.Angles(0, 0, t - math.pi / 2), Material = clef and Enum.Material.Neon or Enum.Material.Limestone,
			Color = clef and couleur or (k % 2 == 0 and PIERRE_ARCHE or PIERRE_ARCHE:Lerp(Color3.new(0, 0, 0), 0.08)), Parent = modele })
		if clef then
			local lueur = Instance.new("PointLight")
			lueur.Color = couleur
			lueur.Range = 22
			lueur.Brightness = 1.4
			lueur.Parent = pierre
		end
	end
	-- lisere lumineux à l'intérieur de l'arc
	for k = 0, 17 do
		local t1, t2 = k / 18 * math.pi, (k + 1) / 18 * math.pi
		local r = RAYON_ARC - 2.35
		local p1 = Vector3.new(math.cos(t1) * r, HAUT_ARC + math.sin(t1) * r, -demi)
		local p2 = Vector3.new(math.cos(t2) * r, HAUT_ARC + math.sin(t2) * r, -demi)
		part({ Name = "LisereArche", Size = Vector3.new(0.4, 0.4, (p2 - p1).Magnitude + 0.1), CFrame = repere * CFrame.lookAt((p1 + p2) / 2, p2),
			Material = Enum.Material.Neon, Color = couleur:Lerp(Color3.new(1, 1, 1), 0.25), CanCollide = false, Parent = modele })
	end
	-- orbes lumineux au sommet des piliers
	for _, x in { -15, 15 } do
		part({ Name = "SupportOrbe", Size = Vector3.new(3, 1, 3), CFrame = repere * CFrame.new(x + (x > 0 and 2.2 or -2.2), 16.6, -demi), Material = Enum.Material.Metal,
			Color = Color3.fromRGB(214, 172, 80), Parent = modele })
		local orbe = part({ Name = "Orbe", Shape = Enum.PartType.Ball, Size = Vector3.new(2.6, 2.6, 2.6), CFrame = repere * CFrame.new(x + (x > 0 and 2.2 or -2.2), 18.4, -demi),
			Material = Enum.Material.Neon, Color = couleur:Lerp(Color3.new(1, 1, 1), 0.2), Parent = modele })
		local lueur = Instance.new("PointLight")
		lueur.Color = couleur
		lueur.Range = 16
		lueur.Brightness = 1
		lueur.Parent = orbe
	end
	-- l'enseigne avec le nom pend sous l'arc par deux chaînes
	for _, x in { -9, 9 } do
		part({ Name = "ChaineEnseigne", Size = Vector3.new(0.25, 5.2, 0.25), CFrame = repere * CFrame.new(x, 23.4, -demi), Material = Enum.Material.Metal,
			Color = Color3.fromRGB(45, 45, 50), CanCollide = false, Parent = modele })
	end
	part({ Name = "CadreEnseigne", Size = Vector3.new(23, 6.2, 0.8), CFrame = repere * CFrame.new(0, 18, -demi + 0.2), Material = Enum.Material.Metal,
		Color = fonce, Parent = modele })
	local enseigne = part({ Name = "Enseigne", Size = Vector3.new(22, 5.2, 1), CFrame = repere * CFrame.new(0, 18, -demi),
		Material = Enum.Material.Wood, Color = Color3.fromRGB(110, 75, 45), Parent = modele })
	local texteNom = texteSurPart(enseigne, Enum.NormalId.Front, "Free base")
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

	-- ===== Enclos (à gauche de l'entrée) : les pets s'y promènent et remplissent la machine à pierres =====
	-- (repère de la base : x vers la gauche quand on entre, z vers le fond ; l'entrée est à z = -demi)
	local BOIS_ENCLOS = Color3.fromRGB(135, 92, 56)
	-- enclos plus petit, en bas à gauche, avec une herbe plus foncée ; la machine à pierres est juste derrière lui
	local MACHINE_X = LX - 18 -- la machine à pierres colle au muret de gauche, juste derrière l'enclos
	local E_X1, E_X2, E_Z1, E_Z2 = 26, LX - 5, -demi + 5, -86
	local centreEnclos = (repere * CFrame.new((E_X1 + E_X2) / 2, 0, (E_Z1 + E_Z2) / 2)).Position
	local rayonEnclos = math.min(E_X2 - E_X1, E_Z2 - E_Z1) / 2 - 4
	local zoneEnclos = repere * CFrame.new((E_X1 + E_X2) / 2, 1.15, (E_Z1 + E_Z2) / 2)
	local tailleEnclos = Vector3.new(E_X2 - E_X1 - 8, 0, E_Z2 - E_Z1 - 8)
	part({ Name = "SolEnclos", Size = Vector3.new(E_X2 - E_X1, 0.12, E_Z2 - E_Z1), CFrame = repere * CFrame.new((E_X1 + E_X2) / 2, 1.04, (E_Z1 + E_Z2) / 2),
		Material = Enum.Material.LeafyGrass, Color = Color3.fromRGB(78, 132, 56), CanCollide = false, Parent = modele })
	-- barrière en bois : poteaux et deux lisses, avec un portail ouvert du côté de l'allée
	-- avec la clôture du pack : des sections mises bout à bout le long du côté (coupées au portail)
	local function barriereDuPack(a, b, porte)
		local source = CLOTURES[1]
		local direction = (b - a).Unit
		local morceaux = { { a, b } }
		if porte then
			morceaux = { { a, porte - direction * 5 }, { porte + direction * 5, b } }
		end
		-- taille d'une section une fois mise à 3.6 studs de haut ; son côté long suit la barrière
		local taille = source:IsA("BasePart") and source.Size or source:GetExtentsSize()
		local echelle = 3.6 / math.max(taille.Y, 0.05)
		local longX = taille.X >= taille.Z
		local section = math.max(taille.X, taille.Z) * echelle
		for _, m in morceaux do
			local d = m[2] - m[1]
			-- assez de sections pour qu'elles se touchent toutes (elles se chevauchent un tout petit peu : jamais de trou)
			local n = math.max(1, math.ceil(d.Magnitude / (section * 0.96)))
			for k = 0, n - 1 do
				local centre = m[1] + d * ((k + 0.5) / n)
				local cf = repere * CFrame.lookAt(Vector3.new(centre.X, 0.85, centre.Z), Vector3.new(centre.X, 0.85, centre.Z) + d.Unit)
				if longX then
					cf *= CFrame.Angles(0, math.pi / 2, 0)
				end
				poserModele(source, cf, 3.6, modele, "ClotureEnclos", true)
			end
		end
	end
	local function barriere(a, b, porte)
		if #CLOTURES > 0 then
			barriereDuPack(a, b, porte)
			return
		end
		local longueur = (b - a).Magnitude
		local direction = (b - a).Unit
		local nombre = math.max(1, math.floor(longueur / 6))
		for k = 0, nombre do
			local p = a + direction * (longueur * k / nombre)
			local dansPorte = porte and (p - porte).Magnitude < 5
			if not dansPorte then
				part({ Name = "PoteauEnclos", Size = Vector3.new(0.7, 3.4, 0.7), CFrame = repere * CFrame.new(p.X, 2.4, p.Z), Material = Enum.Material.Wood,
					Color = BOIS_ENCLOS, Parent = modele })
				part({ Name = "ChapeauPoteau", Size = Vector3.new(0.9, 0.25, 0.9), CFrame = repere * CFrame.new(p.X, 4.2, p.Z), Material = Enum.Material.Wood,
					Color = BOIS_ENCLOS:Lerp(Color3.new(0, 0, 0), 0.2), Parent = modele })
			end
		end
		-- lisses (coupées au portail)
		local morceaux = { { a, b } }
		if porte then
			local avant = porte - direction * 5
			local apres = porte + direction * 5
			morceaux = { { a, avant }, { apres, b } }
		end
		for _, m in morceaux do
			local d = m[2] - m[1]
			if d.Magnitude > 0.5 then
				for _, y in { 2.3, 3.5 } do
					local milieu = (m[1] + m[2]) / 2
					part({ Name = "LisseEnclos", Size = Vector3.new(0.3, 0.35, d.Magnitude), CFrame = repere * CFrame.lookAt(Vector3.new(milieu.X, y, milieu.Z),
						Vector3.new(m[2].X, y, m[2].Z)), Material = Enum.Material.Wood, Color = BOIS_ENCLOS:Lerp(Color3.new(1, 1, 1), 0.08), Parent = modele })
				end
			end
		end
	end
	local porte = Vector3.new(E_X1, 0, (E_Z1 + E_Z2) / 2)
	barriere(Vector3.new(E_X1, 0, E_Z1), Vector3.new(E_X1, 0, E_Z2), porte)
	-- ouverture dans la clôture pour le tapis roulant qui part vers la machine à pierres
	barriere(Vector3.new(E_X1, 0, E_Z2), Vector3.new(E_X2, 0, E_Z2), Vector3.new(MACHINE_X + 3, 0, E_Z2)) -- (centrée sur le convoyeur)
	barriere(Vector3.new(E_X2, 0, E_Z2), Vector3.new(E_X2, 0, E_Z1), nil)
	barriere(Vector3.new(E_X2, 0, E_Z1), Vector3.new(E_X1, 0, E_Z1), nil)
	-- arche du portail : deux gros rondins sur des socles de pierre, une poutre, des jambes de force,
	-- un petit toit aux couleurs de la base, et l'écriteau ENCLOS bien en haut, sur le toit
	local BOIS_FONCE = BOIS_ENCLOS:Lerp(Color3.new(0, 0, 0), 0.2)
	for _, dz in { -5.6, 5.6 } do
		part({ Name = "SoclePortail", Size = Vector3.new(2.6, 1.2, 2.6), CFrame = repere * CFrame.new(E_X1, 1.6, porte.Z + dz), Material = Enum.Material.Cobblestone,
			Color = Color3.fromRGB(150, 144, 136), Parent = modele })
		part({ Name = "PilierPortail", Shape = Enum.PartType.Cylinder, Size = Vector3.new(10.4, 1.6, 1.6),
			CFrame = repere * CFrame.new(E_X1, 7.2, porte.Z + dz) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Wood, Color = BOIS_ENCLOS, Parent = modele })
		for _, y in { 3.2, 10.6 } do
			part({ Name = "CerclagePortail", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.35, 1.75, 1.75),
				CFrame = repere * CFrame.new(E_X1, y, porte.Z + dz) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Metal,
				Color = Color3.fromRGB(80, 78, 84), Parent = modele })
		end
		-- jambe de force entre le rondin et la poutre
		local haut = Vector3.new(E_X1, 11.2, porte.Z + dz * 0.62)
		local bas = Vector3.new(E_X1, 9, porte.Z + dz * 0.98)
		part({ Name = "JambeForce", Size = Vector3.new(0.6, 0.6, (haut - bas).Magnitude + 0.4), CFrame = repere * CFrame.lookAt((haut + bas) / 2, haut),
			Material = Enum.Material.Wood, Color = BOIS_FONCE, Parent = modele })
	end
	part({ Name = "LinteauPortail", Size = Vector3.new(1.5, 1.1, 14), CFrame = repere * CFrame.new(E_X1, 12, porte.Z), Material = Enum.Material.Wood,
		Color = BOIS_FONCE, Parent = modele })
	-- petit toit à deux pentes (le faîte suit la poutre)
	for _, c in { -1, 1 } do
		part({ Name = "ToitPortail", Size = Vector3.new(2.3, 0.3, 15), CFrame = repere * CFrame.new(E_X1 + c * 0.95, 12.95, porte.Z) * CFrame.Angles(0, 0, math.rad(-c * 28)),
			Material = Enum.Material.SmoothPlastic, Color = couleur:Lerp(Color3.new(0, 0, 0), 0.15), Parent = modele })
	end
	part({ Name = "FaitePortail", Size = Vector3.new(0.5, 0.4, 15.2), CFrame = repere * CFrame.new(E_X1, 13.5, porte.Z), Material = Enum.Material.Wood,
		Color = BOIS_FONCE, Parent = modele })
	-- l'écriteau, debout sur le faîte, avec un cadre doré
	for _, dz in { -2.6, 2.6 } do
		part({ Name = "PiedEcriteau", Size = Vector3.new(0.4, 1.2, 0.4), CFrame = repere * CFrame.new(E_X1, 14.1, porte.Z + dz), Material = Enum.Material.Metal,
			Color = Color3.fromRGB(214, 172, 80), Parent = modele })
	end
	local ecriteau = part({ Name = "EcriteauEnclos", Size = Vector3.new(0.4, 3, 9), CFrame = repere * CFrame.new(E_X1, 16.1, porte.Z), Material = Enum.Material.WoodPlanks,
		Color = Color3.fromRGB(150, 104, 64), Parent = modele })
	for _, dy in { -1.6, 1.6 } do
		part({ Name = "CadreEcriteau", Size = Vector3.new(0.55, 0.3, 9.5), CFrame = repere * CFrame.new(E_X1, 16.1 + dy, porte.Z), Material = Enum.Material.Metal,
			Color = Color3.fromRGB(214, 172, 80), Parent = modele })
	end
	for _, dz in { -4.6, 4.6 } do
		part({ Name = "CadreEcriteau", Size = Vector3.new(0.55, 3.5, 0.3), CFrame = repere * CFrame.new(E_X1, 16.1, porte.Z + dz), Material = Enum.Material.Metal,
			Color = Color3.fromRGB(214, 172, 80), Parent = modele })
	end
	local texteEnclos = nil
	for _, face in { Enum.NormalId.Left, Enum.NormalId.Right } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0
		gui.Parent = ecriteau
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.LuckiestGuy
		t.TextScaled = true
		t.Text = "PET PEN"
		t.TextColor3 = Color3.fromRGB(255, 240, 210)
		t.Parent = gui
		local trait = Instance.new("UIStroke")
		trait.Thickness = 3
		trait.Color = Color3.fromRGB(70, 40, 20)
		trait.Parent = t
		texteEnclos = texteEnclos or {}
		table.insert(texteEnclos, t)
	end
	-- un abreuvoir et deux bottes de foin
	-- abreuvoir : un vrai bac creux (fond, quatre planches, pieds) avec de l'eau à l'intérieur
	do
		local cfBac = repere * CFrame.new(E_X1 + 10, 1, E_Z2 - 4.5)
		local L, P, H = 7, 3, 1.6
		local function planche(nom, taille, cf)
			part({ Name = nom, Size = taille, CFrame = cfBac * cf, Material = Enum.Material.WoodPlanks, Color = BOIS_ENCLOS, Parent = modele })
		end
		planche("FondAbreuvoir", Vector3.new(L, 0.3, P), CFrame.new(0, 0.55, 0))
		planche("CoteAbreuvoir", Vector3.new(L, H, 0.35), CFrame.new(0, 0.4 + H / 2, -P / 2 + 0.175))
		planche("CoteAbreuvoir", Vector3.new(L, H, 0.35), CFrame.new(0, 0.4 + H / 2, P / 2 - 0.175))
		planche("BoutAbreuvoir", Vector3.new(0.35, H, P - 0.7), CFrame.new(-L / 2 + 0.175, 0.4 + H / 2, 0))
		planche("BoutAbreuvoir", Vector3.new(0.35, H, P - 0.7), CFrame.new(L / 2 - 0.175, 0.4 + H / 2, 0))
		for _, x in { -L / 2 + 0.6, L / 2 - 0.6 } do
			for _, z in { -P / 2 + 0.4, P / 2 - 0.4 } do
				part({ Name = "PiedAbreuvoir", Size = Vector3.new(0.5, 0.5, 0.5), CFrame = cfBac * CFrame.new(x, 0.2, z), Material = Enum.Material.Wood,
					Color = BOIS_ENCLOS:Lerp(Color3.new(0, 0, 0), 0.25), Parent = modele })
			end
		end
		part({ Name = "EauAbreuvoir", Size = Vector3.new(L - 0.7, 0.9, P - 0.7), CFrame = cfBac * CFrame.new(0, 1.15, 0), Material = Enum.Material.Glass,
			Color = Color3.fromRGB(70, 160, 215), Transparency = 0.3, Reflectance = 0.2, CanCollide = false, CastShadow = false, Parent = modele })
	end
	for k, p in { Vector3.new(E_X1 + 7, 0, E_Z1 + 7), Vector3.new(E_X2 - 7, 0, E_Z1 + 9) } do
		part({ Name = "Foin", Size = Vector3.new(4, 2.6, 2.6), CFrame = repere * CFrame.new(p.X, 2.3, p.Z) * CFrame.Angles(0, k * 0.6, 0), Material = Enum.Material.Fabric,
			Color = Color3.fromRGB(225, 190, 95), Parent = modele })
	end

	-- les pets de l'enclos : chaque joueur les affiche et les anime chez lui (ils se baladent et « travaillent »)
	local socles = {}
	local petsFouille = Instance.new("Folder")
	petsFouille.Name = "PetsFouille"
	petsFouille.Parent = modele
	-- dépôt : là où les pets apportent ce qu'ils ont trouvé (l'entrée de la machine, au bord de l'enclos)
	-- (le pet se met à côté de la partie plate du tapis roulant et pose sa terre dessus)
	local depot = (repere * CFrame.new(MACHINE_X - 3.4, 1.15, E_Z2 - 3)).Position
	local pointTapis = (repere * CFrame.new(MACHINE_X, 1.15, E_Z2 - 3)).Position
	for s = 1, #SOCLES do
		socles[s] = { partie = {}, etiquette = {}, centre = centreEnclos, rayon = rayonEnclos, zone = zoneEnclos, taille = tailleEnclos, depot = depot }
	end

	-- ===== Chemins =====
	-- chemin en travers de la base, d'un muret à l'autre
	allee(-LX + 4, -44, -8, -30)
	allee(8, -44, LX - 4, -30)
	-- chemin vers la machine à pierres
	allee(8, -74, MACHINE_X - 3.5, -58, true) -- (plus large ; va jusque sous le socle de la machine : plus d'herbe entre les deux ; sans bordures)
	-- petite allée entre le chemin principal et l'entrée de l'enclos (ton schéma : des poteaux du portail jusqu'au chemin)
	allee(8, -105.4, 26, -95.6)
	-- petit chemin de l'allée jusqu'à l'avant de la machine à cash
	allee(-34, -99, -8, -91)

	-- ===== Machine à pierres (derrière l'enclos, l'avant regarde l'allée) =====
	-- Les pets déposent ce qu'ils trouvent dans la goulotte (au bord de l'enclos). La cuve se remplit et montre
	-- la pierre en train de se former ; l'écran affiche le niveau, la barre et le pourcentage.
	local machine = Instance.new("Model")
	machine.Name = "MachinePierres"
	machine:SetAttribute("Luck", 0)
	machine:SetAttribute("Palier", 0)
	machine.Parent = modele
	local rm = repere * CFrame.new(MACHINE_X, 0, -66) * CFrame.Angles(0, math.rad(90), 0) -- -Z de rm = vers l'allée ; +X de rm = vers l'enclos
	local function bloc(nom, taille, cf, couleur, matiere, forme)
		return part({ Name = nom, Size = taille, CFrame = rm * cf, Color = couleur, Material = matiere, Shape = forme or Enum.PartType.Block, Parent = machine })
	end
	-- couleurs vives (demandé), mais la lumière de la machine reste faible
	local METAL_M = Color3.fromRGB(64, 70, 110)
	local CUIVRE_M = Color3.fromRGB(240, 172, 60)
	local CLAIR_M = Color3.fromRGB(236, 232, 240)
	local PIERRE_M = Color3.fromRGB(140, 134, 128)
	-- Nouvelle machine : socle rond en pierre, grande cuve ronde à bandes dorées et rivets, cheminée,
	-- dôme de verre où les minerais de ton pack flottent et tournent (animés chez chaque joueur),
	-- trémie sur le côté, et un vrai tapis roulant qui monte depuis le bord de l'enclos jusqu'à la trémie.
	local VIOLET_M = Color3.fromRGB(116, 64, 214)
	local VIOLET_C = Color3.fromRGB(168, 118, 255)
	local function rond(nom, hauteur, diametre, y, couleur, matiere, x, z)
		return bloc(nom, Vector3.new(hauteur, diametre, diametre), CFrame.new(x or 0, y, z or 3) * CFrame.Angles(0, 0, math.rad(90)), couleur, matiere, Enum.PartType.Cylinder)
	end
	-- socle : deux disques de pierre, un lisere doré
	rond("Socle", 1, 21, 1.5, PIERRE_M, Enum.Material.Slate)
	rond("BordSocle", 0.5, 22, 1.1, PIERRE_M:Lerp(Color3.new(0, 0, 0), 0.25), Enum.Material.Slate)
	rond("LisereSocle", 0.25, 21.3, 2.05, CUIVRE_M, Enum.Material.Metal)
	-- cuve : corps rond, bandes dorées, rivets, pieds
	rond("Cuve", 9, 13, 6.6, VIOLET_M, Enum.Material.SmoothPlastic)
	rond("CuveHaut", 1.2, 13.6, 11.4, VIOLET_C, Enum.Material.SmoothPlastic)
	for _, y in { 3.2, 7, 10.4 } do
		rond("BandeOr", 0.55, 13.35, y, CUIVRE_M, Enum.Material.Metal)
	end
	for k = 0, 15 do
		local a = k / 16 * math.pi * 2
		for _, y in { 3.2, 10.4 } do
			bloc("Rivet", Vector3.new(0.45, 0.45, 0.45), CFrame.new(math.cos(a) * 6.75, y, 3 + math.sin(a) * 6.75), CLAIR_M, Enum.Material.Metal, Enum.PartType.Ball)
		end
	end
	for k = 0, 3 do
		local a = k / 4 * math.pi * 2 + math.pi / 4
		bloc("PiedCuve", Vector3.new(2, 2.4, 2), CFrame.new(math.cos(a) * 6, 2.6, 3 + math.sin(a) * 6) * CFrame.Angles(0, -a, 0), CUIVRE_M, Enum.Material.Metal)
	end
	-- cheminée à l'arrière, avec de petites bouffées de vapeur
	rond("Cheminee", 6, 2, 14, VIOLET_C, Enum.Material.SmoothPlastic, -4, 7)
	rond("BordCheminee", 0.6, 2.6, 17.2, CUIVRE_M, Enum.Material.Metal, -4, 7)
	do
		local vapeur = Instance.new("ParticleEmitter")
		vapeur.Texture = "rbxasset://textures/particles/smoke_main.dds"
		vapeur.Color = ColorSequence.new(Color3.fromRGB(240, 240, 250))
		vapeur.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
		vapeur.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 3) })
		vapeur.Lifetime = NumberRange.new(1.5, 2.5)
		vapeur.Speed = NumberRange.new(3, 5)
		vapeur.SpreadAngle = Vector2.new(12, 12)
		vapeur.Rate = 3
		vapeur.EmissionDirection = Enum.NormalId.Right -- le haut d'un cylindre couché redressé
		vapeur.Parent = machine:FindFirstChild("BordCheminee")
	end
	-- détails : hublots qui luisent tout autour de la cuve, manomètre à l'avant, couronne de gemmes au pied du dôme,
	-- marche en demi-lune devant, et deux lanternes sur le socle
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2 + math.pi / 6
		if math.sin(a) > -0.9 then -- (pas derrière l'écran)
			local cfH = CFrame.new(math.cos(a) * 6.55, 8.7, 3 + math.sin(a) * 6.55) * CFrame.Angles(0, -a, 0)
			bloc("Hublot", Vector3.new(0.35, 2.1, 2.1), cfH * CFrame.Angles(0, 0, 0), CUIVRE_M, Enum.Material.Metal, Enum.PartType.Cylinder)
			local vitre = bloc("VitreHublot", Vector3.new(0.4, 1.5, 1.5), cfH, Color3.fromRGB(196, 186, 226), Enum.Material.Glass, Enum.PartType.Cylinder)
			vitre.Transparency = 0.48 -- (hublots un peu moins lumineux)
			vitre.CanCollide = false
		end
	end
	do
		local aM = math.rad(232)
		local posM = Vector3.new(math.cos(aM) * 6.65, 5.4, 3 + math.sin(aM) * 6.65)
		local cfM = CFrame.lookAt(posM, posM + Vector3.new(math.cos(aM), 0, math.sin(aM)))
		bloc("Manometre", Vector3.new(0.4, 2.2, 2.2), cfM * CFrame.Angles(0, math.rad(90), 0), CUIVRE_M, Enum.Material.Metal, Enum.PartType.Cylinder)
		bloc("CadranManometre", Vector3.new(0.42, 1.8, 1.8), cfM * CFrame.new(0, 0, -0.03) * CFrame.Angles(0, math.rad(90), 0), CLAIR_M, Enum.Material.SmoothPlastic,
			Enum.PartType.Cylinder)
		bloc("AiguilleManometre", Vector3.new(0.12, 0.75, 0.05), cfM * CFrame.new(0.15, 0.2, -0.27) * CFrame.Angles(0, 0, math.rad(-35)), Color3.fromRGB(200, 40, 50),
			Enum.Material.SmoothPlastic).CanCollide = false
	end
	for k = 0, 11 do
		local a = k / 12 * math.pi * 2
		local g = bloc("GemmeCouronne", Vector3.new(0.7, 0.7, 0.7), CFrame.new(math.cos(a) * 6.3, 12.95, 3 + math.sin(a) * 6.3) * CFrame.Angles(0, a, math.rad(45)),
			k % 2 == 0 and Color3.fromRGB(190, 140, 255) or Color3.fromRGB(120, 210, 255), Enum.Material.Glass)
		g.CanCollide = false
	end
	bloc("Marche", Vector3.new(0.8, 9, 9), CFrame.new(0, 0.4, -9.2) * CFrame.Angles(0, 0, math.rad(90)), PIERRE_M, Enum.Material.Slate, Enum.PartType.Cylinder)
	-- (plus de lanternes sur le socle de la machine : demandé)
	-- dôme de verre : les minerais y flottent et tournent (ajoutés chez chaque joueur)
	local CENTRE_DOME = CFrame.new(0, 17.4, 3)
	local dome = bloc("Dome", Vector3.new(11.5, 11.5, 11.5), CENTRE_DOME, Color3.fromRGB(220, 240, 255), Enum.Material.Glass, Enum.PartType.Ball)
	dome.Transparency = 0.9 -- verre très clair : on voit bien les pierres dedans
	dome.Reflectance = 0
	dome.CanCollide = false
	dome.CastShadow = false
	rond("BaseDome", 1, 12.4, 12.4, CUIVRE_M, Enum.Material.Metal)
	local lueur = rond("LueurDome", 0.3, 10, 12.95, Color3.fromRGB(150, 145, 140), Enum.Material.Neon)
	lueur.Transparency = 0.45 -- (lueur plus douce)
	lueur.CanCollide = false
	local lumiereDome = Instance.new("PointLight")
	lumiereDome.Range = 16
	lumiereDome.Brightness = 0.9
	lumiereDome.Parent = lueur
	bloc("PointeDome", Vector3.new(1.2, 1.2, 1.2), CENTRE_DOME * CFrame.new(0, 5.9, 0), CUIVRE_M, Enum.Material.Metal, Enum.PartType.Ball)
	local centreDome = bloc("CentreDome", Vector3.new(0.2, 0.2, 0.2), CENTRE_DOME, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
	centreDome.Transparency = 1
	centreDome.CanCollide = false
	centreDome.CanQuery = false
	-- trémie : une vraie bouche ouverte sur le côté de la cuve. Le tapis lâche la terre dans le trou,
	-- elle tombe dedans et rentre dans la machine par le col.
	local TREMIE = Vector3.new(9, 11.4, 3) -- centre du haut de la partie basse
	local SOMBRE = Color3.fromRGB(22, 16, 30)
	-- partie basse (étroite), le col qui rentre dans la cuve, et deux jambes de force
	bloc("Tremie", Vector3.new(2.6, 1.8, 3.6), CFrame.new(TREMIE.X - 0.4, TREMIE.Y - 0.9, TREMIE.Z), VIOLET_C, Enum.Material.SmoothPlastic)
	bloc("ColTremie", Vector3.new(1.8, 1.3, 2.4), CFrame.new(7, TREMIE.Y - 1, TREMIE.Z), VIOLET_M, Enum.Material.SmoothPlastic)
	bloc("BagueCol", Vector3.new(0.3, 1.6, 2.7), CFrame.new(7.75, TREMIE.Y - 1, TREMIE.Z), CUIVRE_M, Enum.Material.Metal)
	for _, c in { -1, 1 } do
		local haut = Vector3.new(TREMIE.X, TREMIE.Y - 1.8, TREMIE.Z + c * 1.3)
		local bas = Vector3.new(6.7, 6.2, TREMIE.Z + c * 1.3)
		bloc("JambeTremie", Vector3.new(0.35, 0.35, (haut - bas).Magnitude), CFrame.lookAt((haut + bas) / 2, haut), CUIVRE_M, Enum.Material.Metal)
	end
	-- partie haute : un bac ouvert plus large (4 parois), l'intérieur est sombre, un rebord doré en haut
	local HAUT_BAC, LX_BAC, LZ_BAC, EP = 1.9, 4.2, 5, 0.35
	local yBac = TREMIE.Y + HAUT_BAC / 2
	for _, c in { -1, 1 } do
		bloc("ParoiTremie", Vector3.new(EP, HAUT_BAC, LZ_BAC), CFrame.new(TREMIE.X + c * (LX_BAC / 2 - EP / 2), yBac, TREMIE.Z), VIOLET_C, Enum.Material.SmoothPlastic)
		bloc("ParoiTremie", Vector3.new(LX_BAC - 2 * EP, HAUT_BAC, EP), CFrame.new(TREMIE.X, yBac, TREMIE.Z + c * (LZ_BAC / 2 - EP / 2)), VIOLET_C, Enum.Material.SmoothPlastic)
		-- doublure sombre à l'intérieur : on voit bien que c'est un trou
		bloc("DedansTremie", Vector3.new(0.05, HAUT_BAC - 0.1, LZ_BAC - 2 * EP), CFrame.new(TREMIE.X + c * (LX_BAC / 2 - EP - 0.03), yBac + 0.05, TREMIE.Z), SOMBRE,
			Enum.Material.SmoothPlastic)
		bloc("DedansTremie", Vector3.new(LX_BAC - 2 * EP, HAUT_BAC - 0.1, 0.05), CFrame.new(TREMIE.X, yBac + 0.05, TREMIE.Z + c * (LZ_BAC / 2 - EP - 0.03)), SOMBRE,
			Enum.Material.SmoothPlastic)
		bloc("RebordTremie", Vector3.new(0.5, 0.3, LZ_BAC + 0.3), CFrame.new(TREMIE.X + c * (LX_BAC / 2 - 0.1), TREMIE.Y + HAUT_BAC + 0.15, TREMIE.Z), CUIVRE_M, Enum.Material.Metal)
		bloc("RebordTremie", Vector3.new(LX_BAC - 0.7, 0.3, 0.5), CFrame.new(TREMIE.X, TREMIE.Y + HAUT_BAC + 0.15, TREMIE.Z + c * (LZ_BAC / 2 - 0.1)), CUIVRE_M, Enum.Material.Metal)
	end
	bloc("FondTremie", Vector3.new(LX_BAC - 2 * EP, 0.2, LZ_BAC - 2 * EP), CFrame.new(TREMIE.X, TREMIE.Y + 0.1, TREMIE.Z), SOMBRE, Enum.Material.SmoothPlastic)
	-- tout au fond, une petite lueur violette : la machine qui tourne dedans
	local lueurTrou = bloc("LueurTrou", Vector3.new(1.6, 0.05, 2.2), CFrame.new(TREMIE.X, TREMIE.Y + 0.22, TREMIE.Z), Color3.fromRGB(120, 80, 200), Enum.Material.Neon)
	lueurTrou.Transparency = 0.55
	lueurTrou.CanCollide = false
	-- tapis roulant tout plat au ras du sol (les pets y posent la terre), jusqu'à une bouche d'aspiration.
	-- De là, un vrai TUBE en verre (sans tapis dedans) aspire la terre : il monte tout droit, fait une arche
	-- au-dessus et redescend dans le bac de la machine.
	local entree = rm:PointToObjectSpace(pointTapis)
	local SOL_M = 1 -- dessus de l'herbe dans le repère de la machine
	local Y_TAPIS = 3.4 -- convoyeur surélevé (avant : au ras du sol)
	local X_ASPI = 14 -- l'entrée du tube, au bout du convoyeur (plus loin de la machine : convoyeur plus long)
	local debutCharge = Vector3.new(entree.X + 4.5, Y_TAPIS, TREMIE.Z)
	local debutTapis = Vector3.new(X_ASPI, Y_TAPIS, TREMIE.Z)
	local LARGEUR_TAPIS = 4.2 -- (avant : 3.2)
	local X_ENCLOS = 20 -- là où le convoyeur passe la clôture de l'enclos
	local BOITE_X = 2.4 -- demi-longueur de la boîte d'entrée du tube
	do
		local de, a = debutCharge, debutTapis
		local longueur = (a - de).Magnitude
		local cf = CFrame.lookAt((de + a) / 2, a)
		-- bande claire : les pierres et la terre se voient bien dessus
		bloc("Tapis", Vector3.new(LARGEUR_TAPIS, 0.3, longueur), cf, Color3.fromRGB(214, 208, 198), Enum.Material.SmoothPlastic)
		bloc("ChassisTapis", Vector3.new(LARGEUR_TAPIS + 0.3, 0.7, longueur), cf * CFrame.new(0, -0.5, 0), METAL_M, Enum.Material.Metal)
		for _, c in { -1, 1 } do
			bloc("BordTapis", Vector3.new(0.35, 0.7, longueur + 0.4), cf * CFrame.new(c * (LARGEUR_TAPIS / 2 + 0.17), 0.15, 0), CUIVRE_M, Enum.Material.Metal)
		end
		for _, t in { -0.5, 0.5 } do
			bloc("Rouleau", Vector3.new(LARGEUR_TAPIS + 0.6, 0.9, 0.9), cf * CFrame.new(0, -0.2, t * longueur), CLAIR_M, Enum.Material.Metal, Enum.PartType.Cylinder)
		end
	end
	-- pieds jusqu'au sol, avec une traverse
	local hautPied = Y_TAPIS - 0.85 - SOL_M
	for x = X_ASPI + BOITE_X + 1.2, debutCharge.X - 0.4, 3.4 do
		for _, c in { -1, 1 } do
			bloc("PiedTapis", Vector3.new(0.55, hautPied, 0.55), CFrame.new(x, SOL_M + hautPied / 2, TREMIE.Z + c * (LARGEUR_TAPIS / 2 - 0.2)), METAL_M, Enum.Material.Metal)
			bloc("SemellePied", Vector3.new(1, 0.2, 1), CFrame.new(x, SOL_M + 0.1, TREMIE.Z + c * (LARGEUR_TAPIS / 2 - 0.2)), METAL_M, Enum.Material.Metal)
		end
		bloc("TraversePied", Vector3.new(0.3, 0.3, LARGEUR_TAPIS - 0.4), CFrame.new(x, SOL_M + hautPied * 0.4, TREMIE.Z), METAL_M, Enum.Material.Metal)
	end
	-- barrières de chaque côté du convoyeur (côté pets : seulement hors de l'enclos, pour qu'ils puissent poser la terre)
	local function barriereTapis(z, x1, x2)
		if x2 - x1 < 0.8 then
			return
		end
		local n = math.max(1, math.ceil((x2 - x1) / 2.4))
		for k = 0, n do
			local x = x1 + (x2 - x1) * k / n
			bloc("PoteauBarriere", Vector3.new(0.28, 1.5, 0.28), CFrame.new(x, Y_TAPIS + 0.9, z), METAL_M, Enum.Material.Metal)
			bloc("BoutPoteau", Vector3.new(0.4, 0.4, 0.4), CFrame.new(x, Y_TAPIS + 1.7, z), CUIVRE_M, Enum.Material.Metal, Enum.PartType.Ball)
		end
		bloc("RampeBarriere", Vector3.new(x2 - x1, 0.22, 0.22), CFrame.new((x1 + x2) / 2, Y_TAPIS + 1.6, z), CUIVRE_M, Enum.Material.Metal)
		bloc("LisseBarriere", Vector3.new(x2 - x1, 0.16, 0.16), CFrame.new((x1 + x2) / 2, Y_TAPIS + 1.0, z), CUIVRE_M, Enum.Material.Metal)
	end
	local zBord = LARGEUR_TAPIS / 2 + 0.45
	barriereTapis(TREMIE.Z + zBord, X_ASPI + BOITE_X + 0.2, debutCharge.X)
	barriereTapis(TREMIE.Z - zBord, X_ASPI + BOITE_X + 0.2, X_ENCLOS)
	-- l'entrée du tube : une boîte posée AU SOL, vitrée sur les côtés (on voit les pierres entrer et commencer à monter),
	-- ouverte du côté du convoyeur avec un cadre doré, le tube en verre sort par le toit
	do
		local ZB = LARGEUR_TAPIS / 2 + 0.9 -- demi-largeur de la boîte
		local HB = Y_TAPIS + 3 - SOL_M -- hauteur de la boîte
		local yMilieu = SOL_M + HB / 2
		bloc("SocleEntree", Vector3.new(BOITE_X * 2 + 1, 0.4, ZB * 2 + 1), CFrame.new(X_ASPI, SOL_M + 0.2, TREMIE.Z), PIERRE_M, Enum.Material.Slate)
		bloc("BasEntree", Vector3.new(BOITE_X * 2, Y_TAPIS - 0.6 - SOL_M, ZB * 2), CFrame.new(X_ASPI, SOL_M + (Y_TAPIS - 0.6 - SOL_M) / 2, TREMIE.Z), VIOLET_M,
			Enum.Material.SmoothPlastic)
		bloc("FondEntree", Vector3.new(0.4, HB, ZB * 2), CFrame.new(X_ASPI - BOITE_X + 0.2, yMilieu, TREMIE.Z), VIOLET_C, Enum.Material.SmoothPlastic)
		bloc("ToitEntree", Vector3.new(BOITE_X * 2 + 0.4, 0.5, ZB * 2 + 0.4), CFrame.new(X_ASPI, SOL_M + HB + 0.25, TREMIE.Z), VIOLET_C, Enum.Material.SmoothPlastic)
		bloc("BordToitEntree", Vector3.new(BOITE_X * 2 + 0.7, 0.25, ZB * 2 + 0.7), CFrame.new(X_ASPI, SOL_M + HB, TREMIE.Z), CUIVRE_M, Enum.Material.Metal)
		local hautVitre = HB - (Y_TAPIS - 0.6 - SOL_M)
		local yVitre = Y_TAPIS - 0.6 + hautVitre / 2
		for _, c in { -1, 1 } do
			local vitre = bloc("VitreEntree", Vector3.new(BOITE_X * 2 - 0.4, hautVitre, 0.15), CFrame.new(X_ASPI, yVitre, TREMIE.Z + c * (ZB - 0.1)),
				Color3.fromRGB(196, 228, 255), Enum.Material.Glass)
			vitre.Transparency = 0.65
			vitre.CastShadow = false
			-- cadre doré des vitres
			for _, dx in { -1, 1 } do
				bloc("MontantEntree", Vector3.new(0.35, HB, 0.35), CFrame.new(X_ASPI + dx * (BOITE_X - 0.17), yMilieu, TREMIE.Z + c * (ZB - 0.1)), CUIVRE_M, Enum.Material.Metal)
			end
			bloc("TraverseEntree", Vector3.new(BOITE_X * 2, 0.3, 0.35), CFrame.new(X_ASPI, Y_TAPIS - 0.6, TREMIE.Z + c * (ZB - 0.1)), CUIVRE_M, Enum.Material.Metal)
		end
		-- ouverture côté convoyeur : grand cadre doré, l'intérieur reste bien éclairé
		bloc("CadreOuverture", Vector3.new(0.35, 0.4, ZB * 2 + 0.3), CFrame.new(X_ASPI + BOITE_X, SOL_M + HB - 0.2, TREMIE.Z), CUIVRE_M, Enum.Material.Metal)
		local lueurEntree = bloc("LueurEntree", Vector3.new(BOITE_X * 2 - 0.8, 0.05, 0.4), CFrame.new(X_ASPI, SOL_M + HB - 0.05, TREMIE.Z), Color3.fromRGB(200, 170, 255),
			Enum.Material.Neon)
		lueurEntree.CanCollide = false
		local lumiere = Instance.new("PointLight")
		lumiere.Range = 8
		lumiere.Brightness = 0.7
		lumiere.Color = Color3.fromRGB(225, 210, 255)
		lumiere.Parent = lueurEntree
		-- petites étincelles aspirées vers le haut dans le tube (discret)
		local aspire = Instance.new("ParticleEmitter")
		aspire.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		aspire.Color = ColorSequence.new(Color3.fromRGB(200, 180, 255))
		aspire.LightEmission = 0.3
		aspire.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
		aspire.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0.05) })
		aspire.Lifetime = NumberRange.new(0.5, 0.8)
		aspire.Speed = NumberRange.new(2, 3)
		aspire.Acceleration = Vector3.new(0, 10, 0)
		aspire.SpreadAngle = Vector2.new(40, 40)
		aspire.Rate = 4
		aspire.Parent = bloc("SourceEtincelles", Vector3.new(1, 0.1, 1), CFrame.new(X_ASPI, Y_TAPIS + 0.4, TREMIE.Z), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
		aspire.Parent.Transparency = 1
		aspire.Parent.CanCollide = false
	end
	-- chemin du tube (dans le repère de la machine) : départ dans la bouche, montée, arche, descente dans le bac
	local DIAMETRE_TUBE = 3
	local HAUT_ARCHE = 18.5
	local RAYON_ARCHE = (X_ASPI - TREMIE.X) / 2
	local chemin = { Vector3.new(X_ASPI, Y_TAPIS + 0.9, TREMIE.Z), Vector3.new(X_ASPI, HAUT_ARCHE, TREMIE.Z) }
	for k = 1, 12 do
		local th = k / 12 * math.pi
		table.insert(chemin, Vector3.new(TREMIE.X + RAYON_ARCHE + math.cos(th) * RAYON_ARCHE, HAUT_ARCHE + math.sin(th) * RAYON_ARCHE, TREMIE.Z))
	end
	table.insert(chemin, Vector3.new(TREMIE.X, TREMIE.Y + HAUT_BAC + 0.6, TREMIE.Z))
	local VERRE = Color3.fromRGB(196, 228, 255)
	for k = 1, #chemin - 1 do
		local de, a = chemin[k], chemin[k + 1]
		local longueur = (a - de).Magnitude
		local cf = CFrame.lookAt((de + a) / 2, a)
		local tube = bloc("Tube", Vector3.new(longueur + 0.08, DIAMETRE_TUBE, DIAMETRE_TUBE), cf * CFrame.Angles(0, math.rad(90), 0), VERRE, Enum.Material.Glass,
			Enum.PartType.Cylinder)
		tube.Transparency = 0.6
		tube.CastShadow = false
		tube.CanCollide = false
		-- joint rond aux coudes de l'arche (le tube a l'air d'un seul morceau bien courbé)
		if k > 1 then
			local joint = bloc("JointTube", Vector3.one * DIAMETRE_TUBE, CFrame.new(de), VERRE, Enum.Material.Glass, Enum.PartType.Ball)
			joint.Transparency = 0.6
			joint.CastShadow = false
			joint.CanCollide = false
		end
	end
	-- bagues de cuivre régulières sur la montée, et aux deux bouts
	local function bague(position, direction, epaisseur)
		bloc("BagueTube", Vector3.new(epaisseur or 0.35, DIAMETRE_TUBE + 0.4, DIAMETRE_TUBE + 0.4),
			CFrame.lookAt(position, position + direction) * CFrame.Angles(0, math.rad(90), 0), CUIVRE_M, Enum.Material.Metal, Enum.PartType.Cylinder)
	end
	for y = Y_TAPIS + 5, HAUT_ARCHE - 0.5, 3.2 do
		bague(Vector3.new(X_ASPI, y, TREMIE.Z), Vector3.yAxis)
	end
	for k = 3, 13, 5 do
		bague(chemin[k], chemin[k + 1] - chemin[k - 1])
	end
	bague(chemin[#chemin] + Vector3.new(0, 0.6, 0), Vector3.yAxis, 0.6)
	-- collier qui tient le tube contre la machine (bras en cuivre jusqu'au bord du dôme)
	do
		local haut = Vector3.new(TREMIE.X + RAYON_ARCHE, HAUT_ARCHE + RAYON_ARCHE - DIAMETRE_TUBE / 2, TREMIE.Z)
		local bas = Vector3.new(6.4, 12.6, TREMIE.Z)
		bloc("BrasTube", Vector3.new(0.4, 0.4, (haut - bas).Magnitude), CFrame.lookAt((haut + bas) / 2, haut), CUIVRE_M, Enum.Material.Metal)
		local mi = Vector3.new(X_ASPI, 9, TREMIE.Z)
		bloc("BrasTube", Vector3.new(0.4, 0.4, X_ASPI - TREMIE.X - 1.2), CFrame.lookAt(Vector3.new((X_ASPI + TREMIE.X + 1.2) / 2, 9, TREMIE.Z), mi), CUIVRE_M,
			Enum.Material.Metal)
	end
	-- butée au début de la partie plate : c'est là que les pets posent
	bloc("ButeeTapis", Vector3.new(0.5, 1.2, LARGEUR_TAPIS + 0.7), CFrame.new(debutCharge.X + 0.6, Y_TAPIS + 0.3, TREMIE.Z), CUIVRE_M, Enum.Material.Metal)
	-- pour l'animation chez les joueurs : la partie plate, puis le chemin du tube (aspiré dedans jusqu'au bac)
	local cheminMonde = {}
	for _, point in chemin do
		local p = rm * point
		table.insert(cheminMonde, { math.floor(p.X * 100) / 100, math.floor(p.Y * 100) / 100, math.floor(p.Z * 100) / 100 })
	end
	machine:SetAttribute("DebutCharge", rm * debutCharge)
	machine:SetAttribute("DebutTapis", rm * debutTapis)
	machine:SetAttribute("LargeurTapis", LARGEUR_TAPIS)
	machine:SetAttribute("FinTapis", rm * chemin[#chemin])
	machine:SetAttribute("CheminTube", game:GetService("HttpService"):JSONEncode(cheminMonde))
	machine:SetAttribute("Tremie", rm * (TREMIE + Vector3.new(0, HAUT_BAC - 0.2, 0)))
	-- sortie à l'avant : plateau où apparaît la pierre prête
	-- présentoir où on récupère la pierre : plus haut (la pierre est à hauteur des yeux), plateau clair,
	-- anneau lumineux de la couleur de la pierre et une lumière qui l'éclaire par en dessous
	bloc("PiedPlateau", Vector3.new(1.2, 4.6, 4.6), CFrame.new(0, 2.6, -6.5) * CFrame.Angles(0, 0, math.rad(90)), VIOLET_M, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	bloc("BagueVPlateau", Vector3.new(0.25, 4.9, 4.9), CFrame.new(0, 2.4, -6.5) * CFrame.Angles(0, 0, math.rad(90)), CUIVRE_M, Enum.Material.Metal, Enum.PartType.Cylinder)
	bloc("BordPlateau", Vector3.new(0.45, 6.8, 6.8), CFrame.new(0, 3.35, -6.5) * CFrame.Angles(0, 0, math.rad(90)), CUIVRE_M, Enum.Material.Metal, Enum.PartType.Cylinder)
	bloc("Plateau", Vector3.new(0.4, 6.2, 6.2), CFrame.new(0, 3.6, -6.5) * CFrame.Angles(0, 0, math.rad(90)), CLAIR_M, Enum.Material.Marble, Enum.PartType.Cylinder)
	local anneauPlateau = bloc("AnneauPlateau", Vector3.new(0.12, 6.5, 6.5), CFrame.new(0, 3.62, -6.5) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(150, 145, 140),
		Enum.Material.Neon, Enum.PartType.Cylinder)
	anneauPlateau.CanCollide = false
	anneauPlateau.Transparency = 0.3
	-- (le plateau clair est posé par-dessus : seul le bord de l'anneau dépasse et luit)
	local coeurPlateau = bloc("CoeurPlateau", Vector3.new(0.05, 2.6, 2.6), CFrame.new(0, 3.82, -6.5) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(150, 145, 140),
		Enum.Material.Neon, Enum.PartType.Cylinder)
	coeurPlateau.CanCollide = false
	coeurPlateau.Transparency = 0.4
	local lumierePlateau = Instance.new("PointLight")
	lumierePlateau.Range = 8
	lumierePlateau.Brightness = 0.7
	lumierePlateau.Shadows = false
	lumierePlateau.Parent = coeurPlateau
	-- écran à l'avant : niveau, nom de la pierre, barre et pourcentage (tout est affiché sur la machine)
	local ecran = bloc("Ecran", Vector3.new(9, 5, 0.3), CFrame.new(0, 7.9, -3.95), Color3.fromRGB(20, 20, 30), Enum.Material.SmoothPlastic)
	bloc("CadreEcran", Vector3.new(9.8, 5.8, 0.6), CFrame.new(0, 7.9, -3.6), CUIVRE_M, Enum.Material.Metal)
	local guiEcran = Instance.new("SurfaceGui")
	guiEcran.Face = Enum.NormalId.Front
	guiEcran.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	guiEcran.PixelsPerStud = 40
	guiEcran.LightInfluence = 0
	guiEcran.Parent = ecran
	local function texteEcran(y, h, contenu, couleur)
		local t = Instance.new("TextLabel")
		t.Position = UDim2.fromScale(0.05, y)
		t.Size = UDim2.fromScale(0.9, h)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.LuckiestGuy
		t.TextScaled = true
		t.Text = contenu
		t.TextColor3 = couleur
		t.Parent = guiEcran
		return t
	end
	-- écran simple : le palier, la Luck (gagnée / à atteindre), une grande barre et le prochain palier
	guiEcran.ClipsDescendants = true
	local fondEcran = Instance.new("Frame")
	fondEcran.Size = UDim2.fromScale(1, 1)
	fondEcran.BorderSizePixel = 0
	fondEcran.BackgroundColor3 = Color3.new(1, 1, 1)
	fondEcran.Parent = guiEcran
	local degradeFond = Instance.new("UIGradient")
	degradeFond.Rotation = 90
	degradeFond.Color = ColorSequence.new(Color3.fromRGB(38, 34, 62), Color3.fromRGB(18, 16, 30))
	degradeFond.Parent = fondEcran
	local niveauEcran = texteEcran(0.05, 0.17, "TIER 0", Color3.fromRGB(255, 220, 140))
	local luckTitre = texteEcran(0.25, 0.08, "LUCK", Color3.fromRGB(140, 235, 150))
	local nomEcran = texteEcran(0.34, 0.21, "0 / 100", Color3.new(1, 1, 1))
	for _, t in { niveauEcran, luckTitre, nomEcran } do
		t.ZIndex = 2
		local trait = Instance.new("UIStroke")
		trait.Thickness = 2
		trait.Color = Color3.fromRGB(10, 8, 20)
		trait.Parent = t
	end
	local fondBarre = Instance.new("Frame")
	fondBarre.Position = UDim2.fromScale(0.07, 0.6)
	fondBarre.Size = UDim2.fromScale(0.86, 0.16)
	fondBarre.ZIndex = 2
	fondBarre.BackgroundColor3 = Color3.fromRGB(50, 48, 66)
	fondBarre.BorderSizePixel = 0
	fondBarre.Parent = guiEcran
	Instance.new("UICorner", fondBarre).CornerRadius = UDim.new(1, 0)
	local barre = Instance.new("Frame")
	barre.Size = UDim2.fromScale(0, 1)
	barre.BackgroundColor3 = Color3.fromRGB(150, 145, 140)
	barre.BorderSizePixel = 0
	barre.Parent = fondBarre
	Instance.new("UICorner", barre).CornerRadius = UDim.new(1, 0)
	barre.ZIndex = 3
	local refletBarre = Instance.new("UIGradient")
	refletBarre.Rotation = 90
	refletBarre.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 175))
	refletBarre.Parent = barre
	local contourBarre = Instance.new("UIStroke")
	contourBarre.Thickness = 2
	contourBarre.Color = Color3.fromRGB(90, 84, 120)
	contourBarre.Parent = fondBarre
	local suivantEcran = texteEcran(0.8, 0.13, "", Color3.fromRGB(200, 200, 215))
	suivantEcran.ZIndex = 2
	-- grande enseigne en haut : planche violette encadrée de cuivre, bouts arrondis avec une gemme,
	-- tenue par deux mâts de cuivre plantés sur le haut de la cuve (de chaque côté du dôme)
	do
		local Y_E, L_E, H_E = 26, 14, 3.2
		local planche = bloc("EnseigneMachine", Vector3.new(L_E, H_E, 0.5), CFrame.new(0, Y_E, 3), Color3.fromRGB(58, 44, 100), Enum.Material.SmoothPlastic)
		for _, y in { -1, 1 } do
			bloc("CadreEnseigne", Vector3.new(L_E + 0.2, 0.32, 0.75), CFrame.new(0, Y_E + y * (H_E / 2 + 0.05), 3), CUIVRE_M, Enum.Material.Metal)
		end
		for _, x in { -1, 1 } do
			bloc("BoutEnseigne", Vector3.new(0.8, H_E + 0.5, H_E + 0.5), CFrame.new(x * (L_E / 2 + 1.5), Y_E, 3) * CFrame.Angles(0, math.rad(90), 0), CUIVRE_M,
				Enum.Material.Metal, Enum.PartType.Cylinder)
			bloc("BoutEnseigneDedans", Vector3.new(0.9, H_E - 0.4, H_E - 0.4), CFrame.new(x * (L_E / 2 + 1.5), Y_E, 3) * CFrame.Angles(0, math.rad(90), 0),
				Color3.fromRGB(58, 44, 100), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
			local gemme = bloc("GemmeEnseigne", Vector3.new(1.1, 1.1, 1.1), CFrame.new(x * (L_E / 2 + 1.5), Y_E, 3) * CFrame.Angles(0, 0, math.rad(45)),
				Color3.fromRGB(190, 140, 255), Enum.Material.Glass)
			gemme.Size = Vector3.new(1.2, 1.2, 1.2)
			gemme.CanCollide = false
			-- mâts
			bloc("MatEnseigne", Vector3.new(0.45, Y_E - H_E / 2 - 12.2, 0.45), CFrame.new(x * 6.4, (Y_E - H_E / 2 + 12.2) / 2, 3), CUIVRE_M, Enum.Material.Metal)
			bloc("PiedMat", Vector3.new(1, 0.5, 1), CFrame.new(x * 6.4, 12.25, 3), CUIVRE_M, Enum.Material.Metal)
		end
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local gui = Instance.new("SurfaceGui")
			gui.Face = face
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.PixelsPerStud = 40
			gui.LightInfluence = 0
			gui.Parent = planche
			local fond = Instance.new("Frame")
			fond.Size = UDim2.fromScale(1, 1)
			fond.BorderSizePixel = 0
			fond.BackgroundColor3 = Color3.new(1, 1, 1)
			fond.Parent = gui
			local degrade = Instance.new("UIGradient")
			degrade.Rotation = 90
			degrade.Color = ColorSequence.new(Color3.fromRGB(122, 92, 200), Color3.fromRGB(64, 46, 120))
			degrade.Parent = fond
			local t = Instance.new("TextLabel")
			t.Size = UDim2.fromScale(0.94, 0.78)
			t.Position = UDim2.fromScale(0.03, 0.11)
			t.BackgroundTransparency = 1
			t.Font = Enum.Font.LuckiestGuy
			t.TextScaled = true
			t.Text = "STONE MACHINE"
			t.TextColor3 = Color3.fromRGB(255, 236, 180)
			t.Parent = fond
			local reflet = Instance.new("UIGradient")
			reflet.Rotation = 90
			reflet.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 200, 110))
			reflet.Parent = t
			local trait = Instance.new("UIStroke")
			trait.Thickness = 4
			trait.Color = Color3.fromRGB(40, 24, 70)
			trait.Parent = t
		end
	end
	-- la pierre prête, posée sur le plateau, et le bouton pour la récupérer
	local apercu = bloc("PierrePrete", Vector3.new(2.6, 2.2, 2.4), CFrame.new(0, 5.4, -6.5), Color3.fromRGB(150, 145, 140), Enum.Material.Slate, Enum.PartType.Ball)
	apercu.CanCollide = false
	apercu.Transparency = 1
	local invite = Instance.new("ProximityPrompt")
	invite.Name = "Recuperer"
	invite.ActionText = "Collect"
	invite.ObjectText = "Stone Machine"
	invite.HoldDuration = 0.3
	invite.MaxActivationDistance = 14
	invite.RequiresLineOfSight = false
	invite.Enabled = false
	invite.Parent = apercu
	local TweenServiceM = game:GetService("TweenService")
	local function afficherMachine()
		local niveau = machine:GetAttribute("Palier") or 0
		local luck = machine:GetAttribute("Luck") or 0
		local cout = machine:GetAttribute("CoutPalier") or Config.coutPalier(niveau + 1, 0)
		local infos = Config.NIVEAUX_PIERRES[niveau]
		local suivant = Config.NIVEAUX_PIERRES[niveau + 1]
		local cible = suivant or infos or Config.NIVEAUX_PIERRES[1]
		local avance = suivant and math.clamp(luck / math.max(cout, 1), 0, 1) or 1
		-- il n'y a pas de « palier 0 » à l'écran : au début (et après avoir récupéré une pierre), on montre
		-- le palier 1 en train de se remplir ; dès qu'une pierre est prête, son palier et son nom
		niveauEcran.Text = niveau == 0 and "TIER 1  ·  IN PROGRESS" or ("TIER " .. niveau .. (infos and ("  ·  " .. string.upper(infos.nom)) or ""))
		niveauEcran.TextColor3 = infos and infos.couleur:Lerp(Color3.new(1, 1, 1), 0.45) or Color3.fromRGB(255, 220, 140)
		nomEcran.Text = suivant and (Config.abreger(luck) .. " / " .. Config.abreger(cout)) or "MAX"
		TweenServiceM:Create(barre, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(math.max(avance, 0.03), 1) }):Play()
		barre.BackgroundColor3 = cible.couleur:Lerp(Color3.new(1, 1, 1), 0.15)
		suivantEcran.Text = niveau == 0 and "FIRST STONE: " .. (suivant and suivant.nom or "") or (suivant and ("NEXT TIER: " .. (niveau + 1)) or "MAX TIER!")
		-- les couleurs très claires (Iron, Quartz, Silver...) deviennent blanches et éblouissantes en néon :
		-- on les assombrit pour les néons et les lumières de la machine
		local function sansEblouir(c)
			local _, sat, v = c:ToHSV()
			if v > 0.6 and sat < 0.35 then
				return c:Lerp(Color3.fromRGB(60, 58, 70), 0.5)
			end
			return c
		end
		lueur.Color = sansEblouir(cible.couleur)
		-- présentoir : il s'allume de la couleur de la pierre quand elle est prête
		local couleurPrete = sansEblouir(infos and infos.couleur or Color3.fromRGB(150, 145, 140))
		anneauPlateau.Color = couleurPrete
		coeurPlateau.Color = couleurPrete
		coeurPlateau.Transparency = infos and 0.4 or 0.7
		lumierePlateau.Color = couleurPrete
		lumierePlateau.Enabled = infos ~= nil
		-- plus on approche du prochain palier, plus la machine s'illumine
		lumiereDome.Color = sansEblouir(cible.couleur):Lerp(Color3.new(1, 1, 1), 0.3)
		lumiereDome.Brightness = 0.7 + avance * 0.7 -- (beaucoup moins fort : demandé)
		-- la pierre prête (le vrai minerai) et les pierres du dôme sont affichées chez chaque joueur
		machine:SetAttribute("Niveau", niveau)
		apercu.Transparency = 1
		invite.Enabled = infos ~= nil
		invite.ActionText = infos and ("Collect: " .. infos.nom) or "Collect"
		invite.ObjectText = "Stone Machine"
	end
	machine:GetAttributeChangedSignal("Luck"):Connect(afficherMachine)
	machine:GetAttributeChangedSignal("Palier"):Connect(afficherMachine)
	afficherMachine()

	-- ===== Panneaux d'amélioration (là où ils servent) =====
	-- tournés vers le chemin ; le pet le plus proche du joueur voit le panneau de face
	-- (placés comme sur ton schéma : l'avant d'un panneau regarde vers -Z de son repère ; un angle de a degrés le tourne vers l'allée)
	local function tourne(a)
		return CFrame.Angles(0, math.rad(a), 0)
	end
	-- ton schéma (traits orange) : panneau des pets au coin de l'enclos, vitesse devant l'entrée de l'enclos,
	-- machine juste à côté de la machine à pierres ; piliers à sa place habituelle
	local function face(x, z, direction)
		local position = Vector3.new(x, 1, z)
		return repere * CFrame.lookAt(position, position + direction)
	end
	local panneaux = {
		-- (petits panneaux simples de chaque côté de l'entrée de l'enclos, contre la clôture, en V vers l'entrée : ton schéma)
		-- (plus gros, droits devant la clôture, de chaque côté de l'entrée : ton schéma)
		-- (en V de chaque côté de l'allée de l'enclos : le bord intérieur près de l'allée, le bord extérieur vers l'avant ; tes traits orange)
		coin = creerPanneauAmelioration(modele, face(21, -110.6, Vector3.new(-0.94, 0, 0.34).Unit), Color3.fromRGB(255, 190, 80), "pets", 0.8),
		vitesse = creerPanneauAmelioration(modele, face(21, -90.4, Vector3.new(-0.94, 0, -0.34).Unit), Color3.fromRGB(90, 200, 255), "vitesse", 0.8),
		machine = creerPanneauAmelioration(modele, face(45.4, -54.7, Vector3.new(-0.66, 0, -0.75).Unit), Color3.fromRGB(190, 120, 255), "machine", 0.8), -- (glissé vers le chemin : ton trait ; il ne cache plus l'étiquette du présentoir)
		piliers = creerPanneauAmelioration(modele, repere * CFrame.new(-62, 1, -67) * tourne(-90), Color3.fromRGB(255, 225, 120), "piliers"),
	}

	do
		local bientot = creerPanneauAmelioration(modele, repere * CFrame.new(40, 1, -16) * tourne(15), Color3.fromRGB(150, 150, 170), "bientot")
		bientot.afficher("COMING SOON", "New upgrade", "Coming soon!", nil)
		bientot.activer(false)
		bientot.prix.Text = "SOON"
		bientot.boutonPrix.BackgroundColor3 = Color3.fromRGB(120, 120, 140)
		bientot.progression(0, 1)
	end

	-- ===== Machine à cash (petit carré vert près de l'entrée) =====
	-- L'argent ne se ramasse plus tout seul : il s'accumule ici (et pendant qu'on est absent).
	local cash = Instance.new("Model")
	cash.Name = "MachineCash"
	cash.Parent = modele
	-- (tournée comme la flèche du schéma : l'avant regarde le fond de la base, un petit chemin y mène depuis l'allée)
	local rc = repere * CFrame.new(-26, 0, -106) * CFrame.Angles(0, math.rad(180), 0)
	local function blocCash(nom, taille, cf, couleur, matiere, forme)
		return part({ Name = nom, Size = taille, CFrame = rc * cf, Color = couleur, Material = matiere, Shape = forme or Enum.PartType.Block, Parent = cash })
	end
	local OR_C = Color3.fromRGB(245, 196, 70)
	local VERT_C = Color3.fromRGB(32, 104, 70)
	local VERT_CLAIR = Color3.fromRGB(70, 190, 120)
	local function rondCash(nom, hauteur, diametre, cf, couleur, matiere)
		return blocCash(nom, Vector3.new(hauteur, diametre, diametre), cf * CFrame.Angles(0, 0, math.rad(90)), couleur, matiere, Enum.PartType.Cylinder)
	end
	-- Machine à cash simple et clean : un coffre vert au dessus arrondi sur un socle carré, deux bandes dorées,
	-- un écran encadré d'or et le plateau doré où les billets s'empilent devant.
	-- socle carré tout simple (dalle claire et liseré doré)
	blocCash("SocleCash", Vector3.new(13, 0.8, 13), CFrame.new(0, 1.4, 0), Color3.fromRGB(120, 116, 112), Enum.Material.Slate)
	blocCash("BordSocleCash", Vector3.new(13.4, 0.3, 13.4), CFrame.new(0, 1.85, 0), OR_C, Enum.Material.Metal)
	blocCash("DalleCash", Vector3.new(12, 0.12, 12), CFrame.new(0, 1.9, 0), VERT_CLAIR, Enum.Material.Marble)
	blocCash("MarcheCash", Vector3.new(6, 0.5, 2), CFrame.new(0, 1.25, -7.6), Color3.fromRGB(130, 126, 120), Enum.Material.Slate)
	blocCash("NezMarcheCash", Vector3.new(6.2, 0.15, 0.3), CFrame.new(0, 1.55, -8.55), OR_C, Enum.Material.Metal)
	-- corps du coffre et dessus arrondi
	blocCash("CorpsCash", Vector3.new(9, 6.4, 6), CFrame.new(0, 5.1, 1), VERT_C, Enum.Material.SmoothPlastic)
	blocCash("DessusCash", Vector3.new(9, 6, 6), CFrame.new(0, 8.3, 1), VERT_C, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	for _, y in { 2.3, 8.25 } do
		blocCash("BandeOrCash", Vector3.new(9.4, 0.4, 6.4), CFrame.new(0, y, 1), OR_C, Enum.Material.Metal)
	end
	-- écran encadré d'or
	blocCash("CadreEcranCash", Vector3.new(6.6, 3.6, 0.2), CFrame.new(0, 6.2, -2.02), OR_C, Enum.Material.Metal)
	local ecranCash = blocCash("EcranCash", Vector3.new(6, 3, 0.2), CFrame.new(0, 6.2, -2.1), Color3.fromRGB(12, 28, 18), Enum.Material.SmoothPlastic)
	-- plaque « MACHINE À CASH » sur le dessus arrondi
	local plaque = blocCash("PlaqueCash", Vector3.new(6.4, 1.2, 0.2), CFrame.new(0, 9.6, -1.85), OR_C, Enum.Material.Metal)
	texteSurPart(plaque, Enum.NormalId.Front, "CASH MACHINE")
	-- bouche de sortie et plateau doré où les billets s'empilent
	blocCash("BoucheCash", Vector3.new(4.4, 1.2, 0.3), CFrame.new(0, 3.3, -2.1), Color3.fromRGB(14, 20, 16), Enum.Material.SmoothPlastic)
	blocCash("LevreCash", Vector3.new(4.8, 0.25, 0.5), CFrame.new(0, 2.65, -2.2), OR_C, Enum.Material.Metal)
	blocCash("PlateauCash", Vector3.new(5, 0.3, 2.8), CFrame.new(0, 2.15, -3.6), OR_C, Enum.Material.Metal)
	for _, x in { -2.45, 2.45 } do
		blocCash("BordPlateauCash", Vector3.new(0.2, 0.5, 2.8), CFrame.new(x, 2.45, -3.6), OR_C, Enum.Material.Metal)
	end
	blocCash("BordPlateauCash", Vector3.new(5, 0.5, 0.2), CFrame.new(0, 2.45, -4.95), OR_C, Enum.Material.Metal)
	local pileCash = blocCash("PileCash", Vector3.new(3, 0.6, 2), CFrame.new(0, 2.6, -3.6), Color3.fromRGB(110, 210, 110), Enum.Material.SmoothPlastic)
	-- ton modèle « Money » (ServerStorage) : c'est lui, l'argent posé sur le plateau ; il grossit avec l'argent qui attend
	-- (MachineCash.server.lua). La pile verte reste là, invisible, pour le bouton « Récupérer ».
	local sourceArgent = nil
	for _, lieu in { game:GetService("ServerStorage"), workspace } do
		for _, enfant in lieu:GetChildren() do
			if string.lower(enfant.Name) == "money" and (enfant:IsA("Model") or enfant:IsA("BasePart")) then
				sourceArgent = enfant
				break
			end
		end
		if sourceArgent then
			break
		end
	end
	if sourceArgent then
		if sourceArgent.Parent == workspace then
			sourceArgent.Parent = game:GetService("ServerStorage")
		end
		local argentVisuel = sourceArgent:Clone()
		if argentVisuel:IsA("BasePart") then
			local m = Instance.new("Model")
			argentVisuel.Parent = m
			argentVisuel = m
		end
		argentVisuel.Name = "ArgentVisuel"
		for _, d in argentVisuel:GetDescendants() do
			if d:IsA("LuaSourceContainer") or d:IsA("Sound") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanTouch = false
				d.CanQuery = false
			end
		end
		-- une liasse = ton modèle « Money », toujours à la même taille (il tient sur le plateau) ;
		-- la pile est montée chez chaque joueur (MachineCash.client.lua), une liasse par versement
		local _, tailleArgent = argentVisuel:GetBoundingBox()
		local echelle = math.min(2.4 / math.max(tailleArgent.X, tailleArgent.Z, 0.05), 1.2 / math.max(tailleArgent.Y, 0.05))
		pcall(function()
			argentVisuel:ScaleTo(argentVisuel:GetScale() * echelle)
		end)
		if not game:GetService("ReplicatedStorage"):FindFirstChild("LiasseCash") then
			argentVisuel.Name = "LiasseCash"
			local boite = argentVisuel:GetBoundingBox()
			argentVisuel.WorldPivot = boite
			argentVisuel:PivotTo(CFrame.new())
			argentVisuel.Parent = game:GetService("ReplicatedStorage")
		else
			argentVisuel:Destroy()
		end
		pileCash.Transparency = 1
	end
	-- (plus de roue, de réservoir, de tuyaux, d'emblème ni de lampes : machine simple et clean, demandé)
	local guiCash = Instance.new("SurfaceGui")
	guiCash.Face = Enum.NormalId.Front
	guiCash.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	guiCash.PixelsPerStud = 50
	guiCash.LightInfluence = 0
	guiCash.Parent = ecranCash
	local texteCash = Instance.new("TextLabel")
	texteCash.Size = UDim2.fromScale(1, 0.55)
	texteCash.Position = UDim2.fromScale(0, 0.4)
	texteCash.BackgroundTransparency = 1
	texteCash.Font = Enum.Font.LuckiestGuy
	texteCash.TextScaled = true
	texteCash.Name = "TexteCash"
	texteCash.Text = "0 $"
	texteCash.TextColor3 = Color3.fromRGB(120, 255, 140)
	texteCash.Parent = guiCash
	local titreCash = texteCash:Clone()
	titreCash.Size = UDim2.fromScale(1, 0.35)
	titreCash.Position = UDim2.fromScale(0, 0.04)
	titreCash.Text = "YOUR MONEY"
	titreCash.TextColor3 = Color3.fromRGB(255, 225, 120)
	titreCash.Parent = guiCash
	local inviteCash = Instance.new("ProximityPrompt")
	inviteCash.Name = "RecupererCash"
	inviteCash.ActionText = "Collect money"
	inviteCash.ObjectText = "Cash Machine"
	inviteCash.HoldDuration = 0
	inviteCash.MaxActivationDistance = 12
	inviteCash.RequiresLineOfSight = false
	inviteCash.Parent = pileCash
	local zoneCash = blocCash("ZoneCash", Vector3.new(10, 6, 6), CFrame.new(0, 4, -5), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
	zoneCash.Transparency = 1
	zoneCash.CanCollide = false
	zoneCash.CanQuery = false

	-- ===== Emplacement de l'incubateur (machine à fusion) : herbe plus foncée qui marque l'endroit =====
	part({ Name = "ZoneIncubateur", Size = Vector3.new(30, 0.12, 24), CFrame = repere * CFrame.new(-44, 1.04, -6), Material = Enum.Material.LeafyGrass,
		Color = Color3.fromRGB(70, 122, 50), CanCollide = false, Parent = modele })
	return {
		panneaux = panneaux, affiche = affiche, photo = photo, pseudo = pseudo,
		modele = modele, couleur = couleur, socles = socles, texteNom = texteNom, proprietaire = nil,
		petsFouille = petsFouille, connexions = {}, machine = machine, texteEnclos = texteEnclos,
		cash = { texte = texteCash, invite = inviteCash, zone = zoneCash, pile = pileCash },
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

local function activerSocle(base, s)
	local socle = base.socles[s]
	if socle.trou then
		return
	end
	-- une place de plus dans l'enclos : le pet est affiché et animé par chaque joueur (il se balade et travaille)
	socle.trou = Instance.new("Folder")
	local valeur = Instance.new("StringValue")
	valeur.Name = tostring(s)
	valeur:SetAttribute("Centre", socle.centre + Vector3.new(0, 1.15, 0))
	valeur:SetAttribute("Rayon", socle.rayon)
	if socle.zone then
		valeur:SetAttribute("Zone", socle.zone)
		valeur:SetAttribute("Taille", socle.taille)
	end
	if socle.depot then
		valeur:SetAttribute("Depot", socle.depot)
	end
	valeur:SetAttribute("Fouilles", 0)
	valeur.Parent = base.petsFouille
	socle.valeur = valeur
end

-- boucle de fouille d'une base : à chaque tour, chaque pet creuse et trouve parfois un objet.
-- Le serveur décide de la trouvaille ; chaque joueur voit le pet creuser et la trouvaille s'afficher.
-- pets posés dans l'enclos du joueur (dossier « PetsEnclos »), dans l'ordre où il les a posés.
-- Un pet posé qu'il n'a plus (vendu, fusionné...) est enlevé ; pareil pour ceux en trop après un rebirth.
local function petsPoses(joueur)
	local dossier = joueur:FindFirstChild("PetsEnclos")
	local inventaire = joueur:FindFirstChild("Inventaire")
	local ameliorations = joueur:FindFirstChild("Ameliorations")
	local places = ameliorations and ameliorations:FindFirstChild("Socles") and ameliorations.Socles.Value or 1
	if not dossier then
		return {}, {}
	end
	local valeurs = dossier:GetChildren()
	table.sort(valeurs, function(a, b)
		return a.Name < b.Name
	end)
	local liste, gardees, vus = {}, {}, {}
	for _, v in valeurs do
		local compteur = inventaire and inventaire:FindFirstChild(v.Value)
		vus[v.Value] = (vus[v.Value] or 0) + 1
		local pet = Config.PETS_PAR_NOM[v.Value]
		if not pet or not compteur or vus[v.Value] > compteur.Value or #liste >= places then
			v:Destroy()
		else
			table.insert(liste, pet)
			table.insert(gardees, v)
		end
	end
	return liste, gardees
end

-- chaque pet garde sa place dans l'enclos : quand on en reprend un, les autres ne bougent pas
-- (avant, tous les suivants changeaient de place et réapparaissaient ailleurs)
local function attribuerPlaces(base, pets)
	local restants = table.clone(pets)
	local places = {}
	for s, socle in base.socles do
		local actuel = socle.valeur and socle.valeur.Value or ""
		if actuel ~= "" then
			for k, pet in restants do
				if pet.nom == actuel then
					places[s] = pet
					table.remove(restants, k)
					break
				end
			end
		end
	end
	for s, socle in base.socles do
		if not places[s] and socle.valeur and #restants > 0 then
			places[s] = table.remove(restants, 1)
		end
	end
	return places
end

-- montre tout de suite les pets posés dans l'enclos (sans attendre la prochaine fouille)
local function majEnclos(base, joueur)
	local pets = attribuerPlaces(base, (petsPoses(joueur)))
	for s, socle in base.socles do
		if socle.valeur then
			socle.valeur.Value = pets[s] and pets[s].nom or ""
		end
	end
	local nombrePets = 0
	for _ in pets do
		nombrePets += 1
	end
	local ameliorations = joueur:FindFirstChild("Ameliorations")
	local places = ameliorations and ameliorations:FindFirstChild("Socles") and ameliorations.Socles.Value or 1
	for _, t in base.texteEnclos or {} do
		t.Text = "PET PEN  " .. nombrePets .. "/" .. places
	end
end

-- ===== Terre qui tombe dans la machine : c'est là que la pierre gagne son XP =====
local evLuck = Instance.new("RemoteEvent")
evLuck.Name = "LuckGagnee" -- serveur -> tous : (machine, gain, rareté du pet, nouveau palier ou nil)
evLuck.Parent = ReplicatedStorage:WaitForChild("Remotes")

-- recopie la Luck et le palier du joueur sur sa machine (pour l'écran et l'animation)
local function synchroniserMachine(base)
	local joueur, machine = base.proprietaire, base.machine
	if not machine then
		return
	end
	local palier = math.max(1, joueur and joueur:GetAttribute("PalierMachine") or 1) -- le tier 1 est toujours prêt
	machine:SetAttribute("CoutPalier", Config.coutPalier(palier + 1, joueur and Config.rebirthsDe(joueur) or 0))
	machine:SetAttribute("Palier", palier)
	machine:SetAttribute("Luck", joueur and joueur:GetAttribute("LuckMachine") or 0)
end

-- ajoute de la Luck (calculée ici, sur le serveur) et passe les paliers atteints
local function ajouterLuck(base, gain, rarete)
	local joueur = base.proprietaire
	if not joueur or gain <= 0 then
		return
	end
	local luck = (joueur:GetAttribute("LuckMachine") or 0) + gain
	local palier = math.max(1, joueur:GetAttribute("PalierMachine") or 1)
	local rebirths = Config.rebirthsDe(joueur)
	local nouveau = nil
	while palier < #Config.NIVEAUX_PIERRES do
		local cout = Config.coutPalier(palier + 1, rebirths)
		if luck < cout then
			break
		end
		luck -= cout
		palier += 1
		nouveau = palier
	end
	joueur:SetAttribute("LuckMachine", luck)
	joueur:SetAttribute("PalierMachine", palier)
	synchroniserMachine(base)
	if base.machine then
		evLuck:FireAllClients(base.machine, gain, rarete, nouveau)
	end
end

-- ===== Terre qui tombe dans la machine : c'est là que la machine gagne sa Luck =====
local function verserTerre(base, combien)
	local attente = base.attente
	if not attente or #attente == 0 or not base.machine then
		return
	end
	for _ = 1, math.min(combien, #attente) do
		local e = table.remove(attente, 1)
		ajouterLuck(base, e.apport, e.rarete)
	end
end
do
	local remotesTerre = ReplicatedStorage:WaitForChild("Remotes")
	local evTerre = remotesTerre:FindFirstChild("TerreDansMachine") or Instance.new("RemoteEvent")
	evTerre.Name = "TerreDansMachine"
	evTerre.Parent = remotesTerre
	local derniereTerre = {}
	Players.PlayerRemoving:Connect(function(joueur)
		derniereTerre[joueur] = nil
	end)
	evTerre.OnServerEvent:Connect(function(joueur)
		-- anti-triche : au plus 4 mottes par seconde
		local maintenant = os.clock()
		if (derniereTerre[joueur] or 0) > maintenant - 0.25 then
			return
		end
		derniereTerre[joueur] = maintenant
		for _, base in bases do
			if base.proprietaire == joueur then
				verserTerre(base, 1)
			end
		end
	end)
	-- si personne ne regarde (joueur loin, animation coupée), la terre est comptée quand même après 30 s
	task.spawn(function()
		while true do
			task.wait(1)
			local maintenant = os.clock()
			for _, base in bases do
				local attente = base.attente
				if attente and base.proprietaire then
					local vieux = 0
					for _, e in attente do
						if maintenant - e.t > 30 then
							vieux += 1
						else
							break
						end
					end
					if vieux > 0 then
						verserTerre(base, vieux)
					end
				elseif attente then
					table.clear(attente)
				end
			end
		end
	end)
end

local function lancerFouille(base, joueur, argent)
	task.spawn(function()
		while base.proprietaire == joueur do
			local pets = attribuerPlaces(base, (petsPoses(joueur)))
			for s, socle in base.socles do
				local valeur = socle.valeur
				if valeur then
					local pet = pets[s]
					if pet then
						valeur.Value = pet.nom
						-- les pets ne rapportent pas d'argent eux-mêmes : ils remplissent la machine à pierres.
						-- Plus le pet est rare, plus il remplit vite.
						local evenement = Config.evenementActuel()
						local ameliorationsJ = joueur:FindFirstChild("Ameliorations")
						local niveauMachine = ameliorationsJ and ameliorationsJ:FindFirstChild("Machine") and ameliorationsJ.Machine.Value or 0
						-- Luck : selon la rareté du pet, avec les bonus de la machine, des bonus permanents et de l'événement
						local apport = math.max(1, math.floor(Config.luckPet(pet) * (1 + Config.effetBonus(joueur, "Trouvailles"))
							* (evenement and evenement.reliques or 1) * (1 + Config.MACHINE_BONUS * niveauMachine) + 0.5))
						-- l'XP n'arrive dans la machine que quand la motte de terre tombe dans le trou
						-- (le joueur le signale ; sinon elle est comptée toute seule après un moment)
						if base.machine then
							base.attente = base.attente or {}
							table.insert(base.attente, { apport = apport, rarete = pet.rarete, t = os.clock() })
						end
						valeur:SetAttribute("Tresor", "")
						valeur:SetAttribute("Valeur", 0)
						task.defer(function()
							valeur:SetAttribute("Fouilles", (valeur:GetAttribute("Fouilles") or 0) + 1)
						end)
					else
						valeur.Value = ""
					end
				end
			end
			local ameliorations = joueur:FindFirstChild("Ameliorations")
			local niveau = ameliorations and ameliorations:FindFirstChild("Vitesse") and ameliorations.Vitesse.Value or 0
			task.wait(Config.VITESSES[math.clamp(niveau + 1, 1, #Config.VITESSES)])
		end
	end)
end


-- ===== Attribution des bases =====
local function donnerBase(joueur)
	local stats = joueur:WaitForChild("leaderstats")
	local argent = stats:WaitForChild("Argent")
	local ameliorations = joueur:WaitForChild("Ameliorations")
	local nombreSocles = ameliorations:WaitForChild("Socles")
	local niveauVitesse = ameliorations:WaitForChild("Vitesse")
	local niveauMachine = ameliorations:WaitForChild("Machine")
	local nombrePiliers = ameliorations:WaitForChild("Piliers")

	for _, base in bases do
		if base.proprietaire == nil then
			base.proprietaire = joueur
			base.texteNom.Text = joueur.DisplayName .. "'s Base"
			base.photo.Image = "rbxthumb://type=AvatarHeadShot&id=" .. joueur.UserId .. "&w=420&h=420"
			base.pseudo.Text = joueur.DisplayName
			base.affiche.Enabled = true
			joueur:SetAttribute("Base", base.modele.Name)
			synchroniserMachine(base)

			local function rafraichir()
				for s = 1, #SOCLES do
					local socle = base.socles[s]
					if s <= nombreSocles.Value then
						activerSocle(base, s)
					elseif socle.trou then
						-- coin refermé (après un rebirth)
						socle.trou:Destroy()
						socle.trou = nil
						if socle.valeur then
							socle.valeur:Destroy()
							socle.valeur = nil
						end
						socle.partie.Transparency = 0
						if s == nombreSocles.Value + 1 then
							socle.etiquette.Text = "Spot " .. s .. " : " .. formaterPrix(SOCLES[s].prix)
							socle.etiquette.TextColor3 = Color3.fromRGB(255, 220, 120)
						else
							socle.etiquette.Text = ""
						end
					elseif s == nombreSocles.Value + 1 then
						socle.etiquette.Text = "Spot " .. s .. " : " .. formaterPrix(SOCLES[s].prix)
						socle.etiquette.TextColor3 = Color3.fromRGB(255, 220, 120)
					else
						socle.etiquette.Text = ""
					end
				end
				-- panneaux
				local nv = niveauVitesse.Value
				base.panneaux.vitesse.afficher("Pet Speed", "Level " .. nv .. " / " .. #Config.PRIX_VITESSE,
					Config.VITESSES[nv + 1] .. " s" .. (Config.VITESSES[nv + 2] and ("  >  " .. Config.VITESSES[nv + 2] .. " s") or ""), Config.PRIX_VITESSE[nv + 1])
				base.panneaux.vitesse.activer(Config.PRIX_VITESSE[nv + 1] ~= nil)
				base.panneaux.vitesse.progression(nv, #Config.PRIX_VITESSE)
				local ns = nombreSocles.Value
				base.panneaux.coin.afficher("Equipped Pets", ns .. " / " .. #SOCLES .. " pets in the pen",
					SOCLES[ns + 1] and ("One more pet: " .. ns .. "  >  " .. (ns + 1)) or "Pen full", SOCLES[ns + 1] and SOCLES[ns + 1].prix)
				base.panneaux.coin.progression(ns, #SOCLES)
				majEnclos(base, joueur)
				base.panneaux.coin.activer(SOCLES[ns + 1] ~= nil)
				local nm = niveauMachine.Value
				local prixM = Config.prixMachine(nm)
				base.panneaux.machine.afficher("Machine Multiplier", "Level " .. nm .. " / " .. Config.MACHINE_NIVEAUX,
					"x" .. string.format("%.2f", 1 + Config.MACHINE_BONUS * nm) .. (prixM and ("  >  x" .. string.format("%.2f", 1 + Config.MACHINE_BONUS * (nm + 1))) or ""), prixM)
				base.panneaux.machine.activer(prixM ~= nil)
				base.panneaux.machine.progression(nm, Config.MACHINE_NIVEAUX)
				local np = nombrePiliers.Value
				local prixP = Config.PRIX_PILIERS[np + 1]
				base.panneaux.piliers.afficher("Pillars", np .. " / " .. #Config.PRIX_PILIERS .. " unlocked",
					prixP and ("One more pillar: " .. np .. "  >  " .. (np + 1)) or "All pillars", prixP)
				base.panneaux.piliers.activer(prixP ~= nil)
				base.panneaux.piliers.progression(np, #Config.PRIX_PILIERS)
				if base.machine then
					base.machine:SetAttribute("Multiplicateur", 1 + Config.MACHINE_BONUS * nm)
				end
			end

			local function acheter(prix, appliquer, panneau)
				if argent.Value < prix then
					local remotes = ReplicatedStorage:FindFirstChild("Remotes")
					local notification = remotes and remotes:FindFirstChild("Notification")
					if notification then
						notification:FireClient(joueur, "Not enough money: you need " .. formaterPrix(prix - argent.Value))
					end
					return false
				end
				argent.Value -= prix
				appliquer()
				if panneau then
					panneau.achete()
				end
				return true
			end

			table.insert(base.connexions, base.panneaux.vitesse.bouton.MouseClick:Connect(function(qui)
				local prix = Config.PRIX_VITESSE[niveauVitesse.Value + 1]
				if qui == joueur and prix then
					acheter(prix, function()
						niveauVitesse.Value += 1
					end, base.panneaux.vitesse)
				end
			end))
			table.insert(base.connexions, base.panneaux.coin.bouton.MouseClick:Connect(function(qui)
				local s = nombreSocles.Value + 1
				if qui == joueur and SOCLES[s] then
					acheter(SOCLES[s].prix, function()
						nombreSocles.Value = s
					end, base.panneaux.coin)
				end
			end))
			table.insert(base.connexions, base.panneaux.machine.bouton.MouseClick:Connect(function(qui)
				local prix = Config.prixMachine(niveauMachine.Value)
				if qui == joueur and prix then
					acheter(prix, function()
						niveauMachine.Value += 1
					end, base.panneaux.machine)
				end
			end))
			table.insert(base.connexions, base.panneaux.piliers.bouton.MouseClick:Connect(function(qui)
				local prix = Config.PRIX_PILIERS[nombrePiliers.Value + 1]
				if qui == joueur and prix then
					acheter(prix, function()
						nombrePiliers.Value += 1
					end, base.panneaux.piliers)
				end
			end))
			table.insert(base.connexions, nombrePiliers.Changed:Connect(rafraichir))
			table.insert(base.connexions, niveauMachine.Changed:Connect(rafraichir))
			local dossierPoses = joueur:WaitForChild("PetsEnclos", 20)
			if dossierPoses then
				table.insert(base.connexions, dossierPoses.ChildAdded:Connect(function()
					majEnclos(base, joueur)
				end))
				table.insert(base.connexions, dossierPoses.ChildRemoved:Connect(function()
					majEnclos(base, joueur)
				end))
			end
			table.insert(base.connexions, niveauVitesse.Changed:Connect(rafraichir))
			table.insert(base.connexions, nombreSocles.Changed:Connect(rafraichir))
			-- Luck et palier sauvegardés : arrivent peut-être après l'attribution de la base
			for _, attribut in { "LuckMachine", "PalierMachine" } do
				table.insert(base.connexions, joueur:GetAttributeChangedSignal(attribut):Connect(function()
					synchroniserMachine(base)
				end))
			end
			rafraichir()
			lancerFouille(base, joueur, argent)
			return
		end
	end
	warn("Plus de base libre pour", joueur.Name)
end

-- ===== Poser un pet dans l'enclos / le reprendre =====
local ServerStorage = game:GetService("ServerStorage")
local function baseDe(joueur)
	for _, base in bases do
		if base.proprietaire == joueur then
			return base
		end
	end
	return nil
end
local function dansEnclos(base, position)
	local socle = base.socles[1]
	if not socle or not socle.zone then
		return false
	end
	local localPos = socle.zone:PointToObjectSpace(position)
	return math.abs(localPos.X) <= socle.taille.X / 2 + 5 and math.abs(localPos.Z) <= socle.taille.Z / 2 + 5 and math.abs(localPos.Y) < 12
end

local poserPet = ServerStorage:FindFirstChild("PoserPetEnclos") or Instance.new("BindableFunction")
poserPet.Name = "PoserPetEnclos"
poserPet.OnInvoke = function(joueur, nom)
	local base = baseDe(joueur)
	local racine = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart")
	if not base or not racine or not dansEnclos(base, racine.Position) then
		return false, "Go to your pen (the dark grass) to place this pet."
	end
	local dossier = joueur:FindFirstChild("PetsEnclos")
	local ameliorations = joueur:FindFirstChild("Ameliorations")
	local places = ameliorations and ameliorations:FindFirstChild("Socles") and ameliorations.Socles.Value or 1
	if not dossier then
		return false, nil
	end
	local poses = petsPoses(joueur)
	if #poses >= places then
		return false, "Your pen is full (" .. places .. " pets). Buy one more spot on the sign!"
	end
	local inventaire = joueur:FindFirstChild("Inventaire")
	local compteur = inventaire and inventaire:FindFirstChild(nom)
	local memes = 0
	for _, pet in poses do
		if pet.nom == nom then
			memes += 1
		end
	end
	if not compteur or memes >= compteur.Value then
		return false, nil
	end
	local plusGrand = 0
	for _, v in dossier:GetChildren() do
		plusGrand = math.max(plusGrand, tonumber(v.Name) or 0)
	end
	local v = Instance.new("StringValue")
	v.Name = string.format("%04d", plusGrand + 1)
	v.Value = nom
	v.Parent = dossier
	return true, nil
end
poserPet.Parent = ServerStorage

do
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local evReprendre = remotes:FindFirstChild("ReprendrePetEnclos") or Instance.new("RemoteEvent")
	evReprendre.Name = "ReprendrePetEnclos" -- joueur -> serveur : (numéro de la place dans l'enclos)
	evReprendre.Parent = remotes
	evReprendre.OnServerEvent:Connect(function(joueur, place)
		if typeof(place) ~= "number" or place ~= place then
			return
		end
		place = math.floor(place)
		-- le pet qui est VRAIMENT à cette place dans l'enclos de sa base (les pets gardent leur place)
		local nomVoulu = nil
		for _, base in bases do
			if base.proprietaire == joueur then
				local socle = base.socles[place]
				nomVoulu = socle and socle.valeur and socle.valeur.Value
			end
		end
		if not nomVoulu or nomVoulu == "" then
			return
		end
		local _, valeurs = petsPoses(joueur)
		local v = nil
		for _, valeur in valeurs do
			if valeur.Value == nomVoulu then
				v = valeur
				break
			end
		end
		if not v then
			return
		end
		local nom = v.Value
		v:Destroy()
		for _, base in bases do
			if base.proprietaire == joueur and base.socles[place] and base.socles[place].valeur then
				base.socles[place].valeur.Value = ""
			end
		end
		local donner = ServerStorage:FindFirstChild("DonnerPetEnMain")
		local enMain = donner and donner:Invoke(joueur, nom)
		local notification = remotes:FindFirstChild("Notification")
		if notification then
			notification:FireClient(joueur, enMain and (nom .. " is in your hand.") or (nom .. " is in your bag."))
		end
	end)
end

local function libererBase(joueur)
	for _, base in bases do
		if base.proprietaire == joueur then
			base.proprietaire = nil
			base.texteNom.Text = "Free base"
			synchroniserMachine(base)
			base.affiche.Enabled = false
			for _, connexion in base.connexions do
				connexion:Disconnect()
			end
			base.connexions = {}
			for _, socle in base.socles do
				if socle.trou then
					socle.trou:Destroy()
					socle.trou = nil
				end
				if socle.valeur then
					socle.valeur:Destroy()
					socle.valeur = nil
				end
				socle.partie.Transparency = 0
				socle.etiquette.Text = ""
			end
			for _, panneau in base.panneaux do
				panneau.afficher("Free base", "", "", nil)
				panneau.boutonPrix.Visible = false
				panneau.activer(false)
			end
		end
	end
end

Players.PlayerAdded:Connect(donnerBase)
Players.PlayerRemoving:Connect(libererBase)
for _, joueur in Players:GetPlayers() do
	task.spawn(donnerBase, joueur)
end

-- la carte est construite : l'écran de chargement attend qu'au moins 90 % de ses pièces soient arrivées chez le joueur
do
	local total = 0
	for _, d in carte:GetDescendants() do
		if d:IsA("BasePart") then
			total += 1
		end
	end
	carte:SetAttribute("PartiesCarte", total)
	carte:SetAttribute("CartePrete", true)
	-- la carte reste toujours chargée chez le joueur (même quand il part sur l'île des parcours, très loin) :
	-- en revenant, rien ne se recharge. Seuls les modèles peuvent être « persistants ».
	for _, enfant in carte:GetChildren() do
		if enfant:IsA("Model") then
			enfant.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		end
	end
end
chantierFini() -- (le script principal a fini de construire)
