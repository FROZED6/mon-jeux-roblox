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
local RAYON_FORET = { 600, 700 }
local RAYON_MONTAGNES = { 720, 900 } -- la falaise commence un peu derrière les bases
local TAILLE_CARTE = 3200
local LAC = Vector3.new(math.sin(math.rad(67.5)) * 630, 0, math.cos(math.rad(67.5)) * 630)
local RAYON_LAC = 60

-- Améliorations de base : chaque coin de fouille débloqué fait creuser un pet de plus
-- (les meilleurs pets du sac sont placés automatiquement)
local SOCLES = {
	{ prix = 0 },
	{ prix = 1000 },
	{ prix = 25000 },
	{ prix = 500000 },
	{ prix = 10000000 },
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
atmosphere.Density = 0.1
atmosphere.Offset = 0.25
atmosphere.Haze = 0.4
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

-- ===== Falaise tout autour de la carte =====
-- Un mur de roche presque droit (on ne peut pas grimper), avec des couches de roche de deux teintes,
-- un plateau d'herbe en haut avec des sapins, et des sommets enneigés posés dessus par endroits.
local HERBE_PIED = { Color3.fromRGB(98, 150, 66), Color3.fromRGB(92, 142, 62), Color3.fromRGB(104, 154, 70) }
local SAPIN = { Color3.fromRGB(46, 96, 58), Color3.fromRGB(40, 86, 52), Color3.fromRGB(54, 104, 62) }
local STRATES = { Color3.fromRGB(150, 128, 104), Color3.fromRGB(128, 108, 88) }
local CHAINE = {
	segments = 180,
	-- distance depuis le pied, et part de la hauteur de la crête : le mur monte presque droit jusqu'au plateau (0.6),
	-- puis les sommets s'élèvent plus loin derrière
	profil = { { -10, -0.03 }, { 0, 0 }, { 3, 0.12 }, { 6, 0.25 }, { 9, 0.37 }, { 12, 0.48 }, { 15, 0.56 }, { 19, 0.6 },
		{ 34, 0.62 }, { 60, 0.68 }, { 95, 0.8 }, { 135, 0.93 }, { 175, 1 } },
	plateau = 8, -- rang du bord du plateau
}
local hasardChaine = Random.new(4242)
local phases = { hasardChaine:NextNumber(0, 6.28), hasardChaine:NextNumber(0, 6.28), hasardChaine:NextNumber(0, 6.28) }
local function hauteurCrete(a)
	-- falaise régulière, et de grands sommets de temps en temps derrière
	local base = 170 + 18 * math.sin(a * 5 + phases[1]) + 10 * math.sin(a * 13 + phases[2])
	local pic = math.max(0, math.sin(a * 6 + phases[3])) ^ 3 * 130
	return base + pic
end
local sommets = {} -- [segment][rang] = point
for i = 0, CHAINE.segments - 1 do
	sommets[i] = {}
	local aBase = i / CHAINE.segments * math.pi * 2
	local crete = hauteurCrete(aBase)
	local hautFalaise = 170 * 0.6 -- même hauteur de falaise partout : le plateau est bien à plat
	for j, rang in CHAINE.profil do
		local a = aBase + ((j > 1 and j < #CHAINE.profil) and hasardChaine:NextNumber(-0.004, 0.004) or 0)
		local r = DEBUT_MONTAGNES + rang[1] + (j > 1 and hasardChaine:NextNumber(-1.5, 1.5) or 0)
		local y
		if j <= CHAINE.plateau then
			y = rang[2] / 0.6 * hautFalaise + (j > 2 and hasardChaine:NextNumber(-1.5, 1.5) or 0)
		else
			y = hautFalaise + (rang[2] - 0.6) / 0.4 * (crete - hautFalaise) + hasardChaine:NextNumber(-4, 4)
		end
		sommets[i][j] = Vector3.new(math.sin(a) * r, y, math.cos(a) * r)
	end
end
local function couleurChaine(a, b, c)
	local y = (a.Y + b.Y + c.Y) / 3
	local normale = (b - a):Cross(c - a).Unit
	local raide = math.abs(normale.Y) < 0.5
	if raide and y < 110 then
		-- couches de roche, comme une vraie falaise
		return nuance(STRATES[math.floor(y / 13) % 2 + 1])
	elseif y > 210 and not raide then
		return nuance(auHasard(NEIGE))
	elseif y > 195 then
		return nuance(auHasard(ROCHE_CLAIRE))
	elseif y < 8 then
		return nuance(auHasard(HERBE_PIED))
	elseif not raide and y < 150 then
		return nuance(auHasard(HERBE))
	end
	return nuance(auHasard(ROCHE))
end
for i = 0, CHAINE.segments - 1 do
	local suivant = (i + 1) % CHAINE.segments
	for j = 1, #CHAINE.profil - 1 do
		local a, b = sommets[i][j], sommets[suivant][j]
		local c, d = sommets[i][j + 1], sommets[suivant][j + 1]
		triangle(a, b, c, couleurChaine(a, b, c), Enum.Material.SmoothPlastic)
		triangle(b, d, c, couleurChaine(b, d, c), Enum.Material.SmoothPlastic)
	end
end
-- rebord d'herbe en haut de la falaise et rochers tombés au pied
for i = 0, CHAINE.segments - 1, 3 do
	local p = sommets[i][1]
	local direction = Vector3.new(p.X, 0, p.Z).Unit
	local taille = hasardChaine:NextNumber(6, 14)
	local roc = Instance.new("Part")
	roc.Name = "Eboulis"
	roc.Anchored = true
	roc.CastShadow = false
	roc.Material = Enum.Material.Slate
	roc.Color = nuance(STRATES[hasardChaine:NextInteger(1, 2)])
	roc.Size = Vector3.new(taille, taille * 0.6, taille * 0.8)
	roc.CFrame = CFrame.new(p - direction * hasardChaine:NextNumber(2, 8) + Vector3.new(0, taille * 0.2, 0))
		* CFrame.Angles(hasardChaine:NextNumber(-0.3, 0.3), hasardChaine:NextNumber(0, 6.28), hasardChaine:NextNumber(-0.3, 0.3))
	roc.Parent = montagnes
end

-- sapins sur les pentes d'herbe (pyramides en coins, trois étages)
local function sapin(position, taille)
	local modele = Instance.new("Model")
	modele.Name = "Sapin"
	local tronc = Instance.new("Part")
	tronc.Anchored = true
	tronc.CastShadow = false
	tronc.Size = Vector3.new(taille * 0.18, taille * 0.35, taille * 0.18)
	tronc.CFrame = CFrame.new(position + Vector3.new(0, taille * 0.15, 0))
	tronc.Color = Color3.fromRGB(96, 66, 44)
	tronc.Material = Enum.Material.Wood
	tronc.Parent = modele
	local couleur = auHasard(SAPIN)
	local tourne = hasardChaine:NextNumber(0, math.pi / 2)
	for etage = 0, 1 do
		local largeur = taille * (0.5 - etage * 0.14)
		local base = position + Vector3.new(0, taille * (0.22 + etage * 0.32), 0)
		local pointe = base + Vector3.new(0, taille * (0.6 - etage * 0.08), 0)
		local coins = {}
		for k = 0, 3 do
			local angle = tourne + k * math.pi / 2
			coins[k] = base + Vector3.new(math.cos(angle), 0, math.sin(angle)) * largeur
		end
		for k = 0, 3 do
			triangle(coins[k], coins[(k + 1) % 4], pointe, nuance(couleur:Lerp(Color3.new(1, 1, 1), etage * 0.05)), Enum.Material.SmoothPlastic)
		end
	end
	modele.Parent = montagnes
end
for i = 0, CHAINE.segments - 1 do
	for j = CHAINE.plateau, CHAINE.plateau + 2 do
		local p = sommets[i][j]
		if p.Y < 150 and hasardChaine:NextNumber() < 0.3 then
			local suivant = sommets[(i + 1) % CHAINE.segments][j]
			local point = p:Lerp(suivant, hasardChaine:NextNumber(0.2, 0.8))
			-- un peu enfoncé dans la pente pour ne pas flotter
			sapin(point - Vector3.new(0, 3, 0), hasardChaine:NextNumber(16, 26))
		end
	end
end

-- cascade qui tombe de la montagne, en face du lac, avec un petit bassin au pied
do
	local a = math.rad(67.5 + 180)
	local direction = Vector3.new(math.sin(a), 0, math.cos(a))
	local i = math.floor((a % (math.pi * 2)) / (math.pi * 2) * CHAINE.segments + 0.5) % CHAINE.segments
	local hautCascade = sommets[i][CHAINE.plateau]
	local pied = direction * (DEBUT_MONTAGNES + 10)
	local longueur = (hautCascade - pied).Magnitude
	local eau = Instance.new("Part")
	eau.Name = "Cascade"
	eau.Anchored = true
	eau.CanCollide = false
	eau.CastShadow = false
	eau.Material = Enum.Material.Glass
	eau.Color = Color3.fromRGB(150, 210, 255)
	eau.Transparency = 0.25
	eau.Size = Vector3.new(14, 1.2, longueur)
	eau.CFrame = CFrame.lookAt((hautCascade + pied) / 2 - direction * 3, hautCascade - direction * 3)
	eau.Parent = montagnes
	local ecume = Instance.new("ParticleEmitter")
	ecume.Texture = "rbxasset://textures/particles/smoke_main.dds"
	ecume.Color = ColorSequence.new(Color3.new(1, 1, 1))
	ecume.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	ecume.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4), NumberSequenceKeypoint.new(1, 9) })
	ecume.Lifetime = NumberRange.new(1, 1.6)
	ecume.Rate = 14
	ecume.Speed = NumberRange.new(2, 5)
	ecume.SpreadAngle = Vector2.new(60, 60)
	local pierreEcume = Instance.new("Part")
	pierreEcume.Name = "Ecume"
	pierreEcume.Anchored = true
	pierreEcume.CanCollide = false
	pierreEcume.Transparency = 1
	pierreEcume.Size = Vector3.new(12, 1, 12)
	pierreEcume.CFrame = CFrame.new(pied - direction * 12 + Vector3.new(0, 1, 0))
	pierreEcume.Parent = montagnes
	ecume.Parent = pierreEcume
	terrain:FillCylinder(CFrame.new(pied - direction * 18 + Vector3.new(0, -2, 0)), 4, 22, Enum.Material.Sand)
	terrain:FillCylinder(CFrame.new(pied - direction * 18 + Vector3.new(0, -2.6, 0)), 4, 18, Enum.Material.Water)
end

terrain:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(140, 120, 92))

-- pas de nuages Roblox : vus d'en bas ils ressemblaient à de la fumée
local anciensNuages = terrain:FindFirstChildOfClass("Clouds")
if anciensNuages then
	anciensNuages:Destroy()
end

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

-- un lac avec une plage (sable doré, pas blanc)
terrain:SetMaterialColor(Enum.Material.Sand, Color3.fromRGB(214, 190, 140))
terrain:FillCylinder(CFrame.new(LAC + Vector3.new(0, -2, 0)), 4, RAYON_LAC + 10, Enum.Material.Sand)
terrain:FillCylinder(CFrame.new(LAC + Vector3.new(0, -3, 0)), 6, RAYON_LAC, Enum.Material.Water)
terrain:FillCylinder(CFrame.new(LAC + Vector3.new(0, -9, 0)), 6, RAYON_LAC, Enum.Material.Sand)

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
local function modelesDesPacks(mots, etiquette)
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
local function poserModele(source, cf, hauteur, parent, nom, solide)
	local modele = source:Clone()
	if modele:IsA("BasePart") then
		local m = Instance.new("Model")
		modele.Parent = m
		modele = m
	end
	local _, taille = modele:GetBoundingBox()
	pcall(function()
		modele:ScaleTo(modele:GetScale() * hauteur / math.max(taille.Y, 0.05))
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
	if ok and taille.Y >= 2.2 * math.max(taille.X, taille.Z) then
		table.insert(LAMPES.grandes, m)
	else
		table.insert(LAMPES.petites, m)
	end
end
-- clôtures du pack (une section de barrière), pour l'enclos
local CLOTURES = modelesDesPacks({ "fence", "cloture", "clôture" }, "Clotures")

-- une lampe du pack sans lumière en reçoit une, sur sa partie la plus haute (ou la partie en néon)
local function allumer(modele)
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
		lumiere.Color = Color3.fromRGB(255, 200, 130)
		lumiere.Range = 18
		lumiere.Brightness = 1.2
		lumiere.Shadows = false
		lumiere.Parent = choix
	end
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
	-- Arbres en 3D du Creator Store (gratuits) : si un modèle « PackArbres » est dans ServerStorage ou Workspace,
	-- on prend ses arbres pour une bonne partie de la forêt (on garde aussi les nôtres pour varier).
	local ServerStorage = game:GetService("ServerStorage")
	local packArbres = ServerStorage:FindFirstChild("PackArbres") or workspace:FindFirstChild("PackArbres")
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
	local function arbreDuPack(sol, echelle)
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
				if estFeuillage(p) then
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
		modele.Parent = foret
	end
	local function planter(position, echelle, plat)
		local sol, normale = surLeSol(position)
		if sol and normale > (plat or 0.9) then
			if #arbresDuPack > 0 and hasard:NextNumber() < 0.65 then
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
	for numero = 1, 640 do
		pause(numero)
		local position = pointAuHasard(RAYON_FORET[1], DEBUT_MONTAGNES - 60)
		if endroitLibre(position, 10) then
			planter(position, tailleArbre())
		end
	end
	-- arbres isolés dans la prairie
	for numero = 1, 150 do
		pause(numero)
		local position = pointAuHasard(RAYON_PLACE + 40, RAYON_FORET[1])
		if endroitLibre(position, 12) then
			planter(position, tailleArbre())
		end
	end
	-- rochers solides : beaucoup au pied des montagnes, quelques-uns dans la forêt et la prairie
	local function rochers(sol)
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
	-- Fleurs en 3D : tous les packs dont le nom contient « fleur » ou « flower » (ServerStorage ou Workspace).
	-- Elles poussent en petits massifs dans la prairie, au bord de la forêt et autour de la place.
	local fleursDuPack = modelesDesPacks({ "fleur", "flower" }, "Fleurs")
	if #fleursDuPack > 0 then
		local fleurs = Instance.new("Folder")
		fleurs.Name = "Fleurs"
		fleurs.Parent = foret
		local function fleurDuPack(sol, hauteur)
			local source = fleursDuPack[hasard:NextInteger(1, #fleursDuPack)]
			for _, d in poserModele(source, CFrame.new(sol - Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, hasard:NextNumber(0, math.pi * 2), 0), hauteur, fleurs, "Fleur"):GetDescendants() do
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
					fleurDuPack(sol, hasard:NextNumber(1.4, 2.6))
				end
			end
		end
		-- massifs dans la prairie
		for numero = 1, 160 do
			pause(numero)
			massif(pointAuHasard(RAYON_PLACE + 28, RAYON_FORET[1] + 20), hasard:NextInteger(4, 8), 5)
		end
		-- quelques fleurs isolées au bord de la forêt
		for numero = 1, 120 do
			pause(numero)
			massif(pointAuHasard(RAYON_FORET[1] - 30, RAYON_FORET[2]), 1, 0)
		end
		print(("[Fleurs] %d fleurs plantées"):format(#fleurs:GetChildren()))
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
		Material = Enum.Material.Glass, Color = Color3.fromRGB(150, 110, 240), Parent = statue })
end
-- huit cristaux taillés posés sur de petits socles dorés tout autour du plateau
local COULEURS_CRISTAUX = { Color3.fromRGB(160, 110, 245), Color3.fromRGB(90, 200, 255) }
for k = 0, 7 do
	local a = (k + 0.5) / 8 * math.pi * 2
	local pied = Vector3.new(math.sin(a) * 12.4, hautPave + 27.2, math.cos(a) * 12.4)
	local cfs, tailles = debout(0.5, 1.1, pied + Vector3.new(0, 0.25, 0))
	part({ Name = "SocleCristal", CFrame = cfs, Size = tailles, Material = Enum.Material.Metal, Color = OR, Parent = statue })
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
	local couleurRarete = couleur
	if meilleur then
		couleur = meilleur.couleur or Config.RARETES[meilleur.rarete].couleur
		couleurRarete = Config.RARETES[meilleur.rarete].couleur
		nomStatue.Text = meilleur.nom
		rareteStatue.Text = string.upper(meilleur.rarete)
		proprioStatue.Text = "à " .. proprietaire.DisplayName
	else
		nomStatue.Text = "???"
		rareteStatue.Text = "Ouvre un œuf pour apparaître ici !"
		proprioStatue.Text = ""
	end
	rareteStatue.TextColor3 = couleurRarete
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
	-- rebord de pierre à fleur d'eau tout autour, à l'intérieur du muret :
	-- l'eau arrive pile contre ce rebord, bien plate (pas de bord qui descend)
	for k = 0, SEGMENTS_BASSIN - 1 do
		local a = (k + 0.5) / SEGMENTS_BASSIN * math.pi * 2
		local longueur = 2 * math.pi * 28.6 / SEGMENTS_BASSIN + 0.5
		local cfr = CFrame.lookAt(surPlace(a, 28.6, 0.6), Vector3.new(0, 0.6, 0))
		part({ Name = "RebordBassin", CFrame = cfr, Size = Vector3.new(longueur, 2.2, 3.4), Material = Enum.Material.Limestone,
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
		-- un palier au niveau de la place qui entre dans l'ouverture, puis 3 marches : tout est collé à la place
		local largeurMarches = 2 * math.sin(math.rad(ECART_PILIER)) * (RAYON_PLACE + 1.5) - 3.4
		local debutPalier = RAYON_PLACE - 3
		part({ Name = "Palier", Size = Vector3.new(largeurMarches, hauteurMarches + 1, 8.5), CFrame = repereA(debutPalier + 4.25, SOL + (hauteurMarches - 1) / 2 + 0.02),
			Material = Enum.Material.Slate, Color = Color3.fromRGB(150, 145, 140), Parent = chemins })
		local debut = debutPalier + 8.5
		for m = 1, 3 do
			local haut = SOL + hauteurMarches * (4 - m) / 4
			local epaisseur = haut - SOL + 1
			part({ Name = "Marche", Size = Vector3.new(largeurMarches + m * 1.2, epaisseur, 2.4), CFrame = repereA(debut + (m - 0.5) * 2.4 - 0.05, haut - epaisseur / 2),
				Material = Enum.Material.Slate, Color = m % 2 == 0 and Color3.fromRGB(135, 130, 126) or Color3.fromRGB(125, 120, 116), Parent = chemins })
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
		-- lampadaires de chaque côté, en alternance
		local numero = 0
		for r = r1 + 18, r2 - 10, 38 do
			numero += 1
			local cote = numero % 2 == 0 and 1 or -1
			local pied = repereA(r, SOL) * CFrame.new(cote * (LARGEUR_CHEMIN / 2 + 2.2), 0, 0)
			if #LAMPES.grandes > 0 then
				-- vrai lampadaire du pack, tourné vers le chemin
				local source = LAMPES.grandes[(numero - 1) % #LAMPES.grandes + 1]
				local lampe = poserModele(source, pied * CFrame.Angles(0, cote > 0 and math.pi / 2 or -math.pi / 2, 0), 16, chemins, "Lampadaire", true)
				allumer(lampe)
				continue
			end
			-- grand lampadaire : socle en pierre, mât en fonte avec bagues, double bras et deux lanternes
			local FONTE = Color3.fromRGB(38, 40, 44)
			local cfs, tailles = debout(1.6, 2.6, (pied * CFrame.new(0, 0.8, 0)).Position)
			part({ Name = "SocleLampadaire", CFrame = cfs, Size = tailles, Material = Enum.Material.Slate, Color = Color3.fromRGB(110, 106, 102), Parent = chemins })
			local cfb, tailleb = debout(1.2, 1.5, (pied * CFrame.new(0, 2.2, 0)).Position)
			part({ Name = "PiedLampadaire", CFrame = cfb, Size = tailleb, Material = Enum.Material.Metal, Color = FONTE, Parent = chemins })
			local cfp, taillep = debout(13, 0.7, (pied * CFrame.new(0, 8.6, 0)).Position)
			part({ Name = "Lampadaire", CFrame = cfp, Size = taillep, Material = Enum.Material.Metal, Color = FONTE, Parent = chemins })
			for _, y in { 4.5, 9, 14.6 } do
				local cfa, taillea = debout(0.35, 1.05, (pied * CFrame.new(0, y, 0)).Position)
				part({ Name = "Bague", CFrame = cfa, Size = taillea, Material = Enum.Material.Metal, Color = Color3.fromRGB(176, 132, 64), Parent = chemins })
			end
			part({ Name = "Chapeau", Shape = Enum.PartType.Ball, Size = Vector3.new(0.9, 0.9, 0.9), CFrame = pied * CFrame.new(0, 15.3, 0), Material = Enum.Material.Metal,
				Color = Color3.fromRGB(176, 132, 64), Parent = chemins })
			for _, sens in { -1, 1 } do
				part({ Name = "Bras", Size = Vector3.new(0.3, 0.3, 2.6), CFrame = pied * CFrame.new(0, 14.4, sens * 1.2), Material = Enum.Material.Metal,
					Color = FONTE, Parent = chemins })
				part({ Name = "Volute", Shape = Enum.PartType.Ball, Size = Vector3.new(0.45, 0.45, 0.45), CFrame = pied * CFrame.new(0, 14.4, sens * 2.5),
					Material = Enum.Material.Metal, Color = Color3.fromRGB(176, 132, 64), Parent = chemins })
				part({ Name = "Chaine", Size = Vector3.new(0.12, 0.6, 0.12), CFrame = pied * CFrame.new(0, 13.95, sens * 2.4), Material = Enum.Material.Metal,
					Color = FONTE, Parent = chemins })
				if #LAMPES.petites > 0 then
					local source = LAMPES.petites[hasard:NextInteger(1, #LAMPES.petites)]
					allumer(poserModele(source, pied * CFrame.new(0, 10.6, sens * 2.4), 2.6, chemins, "Lanterne"))
				else
					Lanterne.creer(pied * CFrame.new(0, 12.1, sens * 2.4), chemins, 1.25)
				end
			end
		end
	end
end
-- vraie eau (terrain) dans le bassin de la fontaine : elle bouge et reflète le ciel
-- (on remplit depuis le sol : le terrain marche par blocs de 4 studs, comme ça la surface tombe à la bonne hauteur)
do
	-- la surface est juste sous le dessus du rebord de pierre : le bord arrondi de l'eau du terrain est caché dessous
	-- eau plate faite d'une pièce (l'eau du terrain faisait un bourrelet en forme de beigne sur les bords)
	local hautEau = DECALAGE + 1.4
	part({ Name = "EauFontaine", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 58.6, 58.6),
		CFrame = CFrame.new(0, hautEau - 0.15, 0) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Glass,
		Color = Color3.fromRGB(80, 170, 225), Transparency = 0.3, Reflectance = 0.15, CanCollide = false, Parent = place })
	part({ Name = "FondFontaine", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 58.4, 58.4),
		CFrame = CFrame.new(0, hautEau - 2.2, 0) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.SmoothPlastic,
		Color = Color3.fromRGB(40, 105, 150), CanCollide = false, Parent = place })
end
spawn.Position = Vector3.new(0, HAUT_PLACE - 0.4, 80) -- à fleur du sol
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
		Material = Enum.Material.Cobblestone, Color = (i % 3 == 0) and Color3.fromRGB(184, 178, 168) or Color3.fromRGB(178, 172, 162), Parent = route })
	for _, cote in { -1, 1 } do
		part({ Name = "Route", Size = Vector3.new(3.5, 1, longueur), CFrame = repereRoute * CFrame.new(cote * (LARGEUR_ROUTE / 2 - 1.75), -0.37, 0),
			Material = Enum.Material.Ground, Color = Color3.fromRGB(150, 118, 82), Parent = route })
		part({ Name = "BordureRoute", Size = Vector3.new(1.2, 1, longueur), CFrame = repereRoute * CFrame.new(cote * (LARGEUR_ROUTE / 2 + 0.6), -0.3, 0),
			Material = Enum.Material.Slate, Color = Color3.fromRGB(140, 134, 128), Parent = route })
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
	-- devant, le rebord s'ouvre entre les deux piliers de l'arche : c'est la vraie entrée de la base
	local OUVERTURE = 11.5
	local longueurAvant = (TAILLE_BASE + 4) / 2 - OUVERTURE
	for _, cote in { { 0, demi + 1, TAILLE_BASE + 4, 2 }, { -(OUVERTURE + longueurAvant / 2), -demi - 1, longueurAvant, 2 }, { OUVERTURE + longueurAvant / 2, -demi - 1, longueurAvant, 2 },
		{ demi + 1, 0, 2, TAILLE_BASE }, { -demi - 1, 0, 2, TAILLE_BASE } } do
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
	part({ Name = "Sol", Size = Vector3.new(TAILLE_BASE, 1, TAILLE_BASE), CFrame = repere * CFrame.new(0, 0.5, 0),
		Material = Enum.Material.Grass, Color = Color3.fromRGB(120, 185, 80), Parent = modele })
	-- allée en pierre de l'entrée jusqu'aux socles, et allée des socles
	part({ Name = "Allee", Size = Vector3.new(16, 0.2, TAILLE_BASE * 0.78), CFrame = repere * CFrame.new(0, 1.05, -TAILLE_BASE * 0.11),
		Material = Enum.Material.Cobblestone, Color = Color3.fromRGB(175, 170, 160), Parent = modele })
	part({ Name = "Allee", Size = Vector3.new(TAILLE_BASE * 0.62, 0.2, 16), CFrame = repere * CFrame.new(0, 1.06, TAILLE_BASE * 0.29 - 12),
		Material = Enum.Material.Cobblestone, Color = Color3.fromRGB(175, 170, 160), Parent = modele })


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
			part({ Name = "MuretBas", Size = Vector3.new(2.6, 1.7, pas + 0.05), CFrame = cf * CFrame.new(0, 1.85, 0), Material = Enum.Material.Slate,
				Color = PIERRES[hasardMur:NextInteger(1, #PIERRES)], Parent = modele })
			-- rangée du haut décalée : deux pierres de longueurs différentes
			local coupe = hasardMur:NextNumber(0.35, 0.65) * pas
			part({ Name = "MuretHaut", Size = Vector3.new(2.3, 1.4, coupe - 0.1), CFrame = cf * CFrame.new(0, 3.4, -pas / 2 + coupe / 2), Material = Enum.Material.Cobblestone,
				Color = PIERRES[hasardMur:NextInteger(1, #PIERRES)], Parent = modele })
			part({ Name = "MuretHaut", Size = Vector3.new(2.3, 1.4, pas - coupe - 0.1), CFrame = cf * CFrame.new(0, 3.4, coupe / 2), Material = Enum.Material.Cobblestone,
				Color = PIERRES[hasardMur:NextInteger(1, #PIERRES)], Parent = modele })
			part({ Name = "Couverture", Size = Vector3.new(3, 0.5, pas + 0.1), CFrame = cf * CFrame.new(0, 4.35, 0), Material = Enum.Material.Limestone,
				Color = Color3.fromRGB(200, 194, 182), Parent = modele })
		end
		-- un gros pilier de pierre à chaque bout
		for _, bout in { depart, fin } do
			part({ Name = "PilierMuret", Size = Vector3.new(3.6, 5.4, 3.6), CFrame = repere * CFrame.new(bout + Vector3.new(0, 3.2, 0)), Material = Enum.Material.Slate,
				Color = Color3.fromRGB(118, 113, 108), Parent = modele })
			part({ Name = "ChapeauMuret", Size = Vector3.new(4.2, 0.6, 4.2), CFrame = repere * CFrame.new(bout + Vector3.new(0, 6.2, 0)), Material = Enum.Material.Limestone,
				Color = Color3.fromRGB(200, 194, 182), Parent = modele })
		end
	end
	muret(Vector3.new(-demi, 0, demi), Vector3.new(demi, 0, demi))
	muret(Vector3.new(-demi, 0, -demi), Vector3.new(-demi, 0, demi))
	muret(Vector3.new(demi, 0, -demi), Vector3.new(demi, 0, demi))
	muret(Vector3.new(-demi, 0, -demi), Vector3.new(-17, 0, -demi))
	muret(Vector3.new(17, 0, -demi), Vector3.new(demi, 0, -demi))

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
		local pierre = part({ Name = clef and "CleDeVoute" or "Voussoir", Size = Vector3.new(clef and 4.4 or 3.8, clef and 5 or 4.4, clef and 6 or 5),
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
	-- liseré lumineux à l'intérieur de l'arc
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

	-- ===== Enclos (à gauche de l'entrée) : les pets s'y promènent et remplissent la machine à pierres =====
	-- (repère de la base : x vers la gauche quand on entre, z vers le fond ; l'entrée est à z = -demi)
	local BOIS_ENCLOS = Color3.fromRGB(135, 92, 56)
	local E_X1, E_X2, E_Z1, E_Z2 = 28, demi - 5, -demi + 5, -50
	local centreEnclos = (repere * CFrame.new((E_X1 + E_X2) / 2, 0, (E_Z1 + E_Z2) / 2)).Position
	local rayonEnclos = math.min(E_X2 - E_X1, E_Z2 - E_Z1) / 2 - 4
	part({ Name = "SolEnclos", Size = Vector3.new(E_X2 - E_X1, 0.12, E_Z2 - E_Z1), CFrame = repere * CFrame.new((E_X1 + E_X2) / 2, 1.04, (E_Z1 + E_Z2) / 2),
		Material = Enum.Material.LeafyGrass, Color = Color3.fromRGB(128, 176, 82), CanCollide = false, Parent = modele })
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
			local n = math.max(1, math.floor(d.Magnitude / section + 0.5))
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
	barriere(Vector3.new(E_X1, 0, E_Z2), Vector3.new(E_X2, 0, E_Z2), nil)
	barriere(Vector3.new(E_X2, 0, E_Z2), Vector3.new(E_X2, 0, E_Z1), nil)
	barriere(Vector3.new(E_X2, 0, E_Z1), Vector3.new(E_X1, 0, E_Z1), nil)
	-- arche du portail avec l'écriteau ENCLOS
	for _, dz in { -5, 5 } do
		part({ Name = "PilierPortail", Size = Vector3.new(1.2, 8, 1.2), CFrame = repere * CFrame.new(E_X1, 5, porte.Z + dz), Material = Enum.Material.Wood,
			Color = BOIS_ENCLOS, Parent = modele })
	end
	part({ Name = "LinteauPortail", Size = Vector3.new(1.4, 1, 12), CFrame = repere * CFrame.new(E_X1, 9.2, porte.Z), Material = Enum.Material.Wood,
		Color = BOIS_ENCLOS:Lerp(Color3.new(0, 0, 0), 0.15), Parent = modele })
	local ecriteau = part({ Name = "EcriteauEnclos", Size = Vector3.new(0.3, 2.2, 7), CFrame = repere * CFrame.new(E_X1 - 0.8, 7.6, porte.Z), Material = Enum.Material.WoodPlanks,
		Color = Color3.fromRGB(170, 120, 75), Parent = modele })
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
		t.Text = "ENCLOS"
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
	part({ Name = "Abreuvoir", Size = Vector3.new(7, 1.6, 2.6), CFrame = repere * CFrame.new(E_X2 - 8, 1.8, E_Z2 - 4), Material = Enum.Material.Wood,
		Color = BOIS_ENCLOS, Parent = modele })
	part({ Name = "EauAbreuvoir", Size = Vector3.new(6.2, 0.2, 1.8), CFrame = repere * CFrame.new(E_X2 - 8, 2.5, E_Z2 - 4), Material = Enum.Material.Glass,
		Color = Color3.fromRGB(90, 170, 225), Transparency = 0.25, CanCollide = false, Parent = modele })
	for k, p in { Vector3.new(E_X1 + 7, 0, E_Z1 + 7), Vector3.new(E_X2 - 7, 0, E_Z1 + 9) } do
		part({ Name = "Foin", Size = Vector3.new(4, 2.6, 2.6), CFrame = repere * CFrame.new(p.X, 2.3, p.Z) * CFrame.Angles(0, k * 0.6, 0), Material = Enum.Material.Fabric,
			Color = Color3.fromRGB(225, 190, 95), Parent = modele })
	end

	-- les pets de l'enclos : chaque joueur les affiche et les anime chez lui (ils se baladent et « travaillent »)
	local socles = {}
	local petsFouille = Instance.new("Folder")
	petsFouille.Name = "PetsFouille"
	petsFouille.Parent = modele
	for s = 1, #SOCLES do
		socles[s] = { partie = {}, etiquette = {}, centre = centreEnclos, rayon = rayonEnclos }
	end

	-- ===== Deuxième chemin, en travers de la base =====
	for _, sens in { -1, 1 } do
		part({ Name = "Allee", Size = Vector3.new(demi - 8, 0.2, 14), CFrame = repere * CFrame.new(sens * (8 + (demi - 8) / 2), 1.04, -37),
			Material = Enum.Material.Cobblestone, Color = Color3.fromRGB(175, 170, 160), Parent = modele })
	end

	-- chemin entre les présentoirs et la machine : il part du chemin en travers et monte vers le fond
	-- (il s'arrête avant la machine et ne passe pas dessus)
	part({ Name = "Allee", Size = Vector3.new(12, 0.2, 86), CFrame = repere * CFrame.new(44, 1.04, -30 + 43),
		Material = Enum.Material.Cobblestone, Color = Color3.fromRGB(175, 170, 160), Parent = modele })

	-- ===== Machine à pierres (au-dessus de l'enclos, l'avant regarde l'allée) =====
	local machine = Instance.new("Model")
	machine.Name = "MachinePierres"
	machine:SetAttribute("Remplissage", 0)
	machine.Parent = modele
	local rm = repere * CFrame.new(86, 0, 4) * CFrame.Angles(0, math.rad(90), 0) -- -Z de rm = vers l'allée
	local function bloc(nom, taille, cf, couleur, matiere, forme)
		return part({ Name = nom, Size = taille, CFrame = rm * cf, Color = couleur, Material = matiere, Shape = forme or Enum.PartType.Block, Parent = machine })
	end
	local METAL_M = Color3.fromRGB(78, 74, 92)
	local CUIVRE_M = Color3.fromRGB(205, 135, 75)
	local PIERRE_M = Color3.fromRGB(130, 124, 118)
	bloc("Socle", Vector3.new(26, 1.2, 22), CFrame.new(0, 1.6, 2), PIERRE_M, Enum.Material.Slate)
	bloc("Corps", Vector3.new(16, 10, 12), CFrame.new(0, 7.2, 5), METAL_M, Enum.Material.DiamondPlate)
	bloc("Bandeau", Vector3.new(16.6, 1, 12.6), CFrame.new(0, 12.6, 5), CUIVRE_M, Enum.Material.Metal)
	bloc("Bandeau", Vector3.new(16.6, 0.8, 12.6), CFrame.new(0, 2.6, 5), CUIVRE_M, Enum.Material.Metal)
	-- grande cuve en verre : le liquide monte avec la barre
	local cuveCF = CFrame.new(0, 19, 5)
	local cuve = bloc("Cuve", Vector3.new(12, 10, 10), cuveCF * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(210, 235, 255), Enum.Material.Glass, Enum.PartType.Cylinder)
	cuve.Transparency = 0.6
	cuve.CanCollide = false
	local liquide = bloc("Liquide", Vector3.new(0.4, 9, 9), CFrame.new(0, 13.4, 5) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(150, 145, 140),
		Enum.Material.Neon, Enum.PartType.Cylinder)
	liquide.CanCollide = false
	liquide.Transparency = 0.15
	bloc("Couvercle", Vector3.new(1, 11, 11), CFrame.new(0, 25.3, 5) * CFrame.Angles(0, 0, math.rad(90)), CUIVRE_M, Enum.Material.Metal, Enum.PartType.Cylinder)
	-- trémie sur le côté (là où les pets versent ce qu'ils trouvent) et tuyau qui vient de l'enclos
	bloc("Tremie", Vector3.new(7, 3, 7), CFrame.new(10.5, 14, 9), METAL_M, Enum.Material.Metal)
	bloc("BordTremie", Vector3.new(7.6, 0.6, 7.6), CFrame.new(10.5, 15.7, 9), CUIVRE_M, Enum.Material.Metal)
	-- goulotte à l'avant et plateau où sort la pierre
	bloc("Goulotte", Vector3.new(5, 1, 6), CFrame.new(0, 6, -3.5) * CFrame.Angles(math.rad(-25), 0, 0), CUIVRE_M, Enum.Material.Metal)
	bloc("Plateau", Vector3.new(0.8, 6, 6), CFrame.new(0, 2.6, -7.5), PIERRE_M:Lerp(Color3.new(1, 1, 1), 0.2), Enum.Material.Marble, Enum.PartType.Cylinder).CFrame =
		rm * CFrame.new(0, 2.6, -7.5) * CFrame.Angles(0, 0, math.rad(90))
	-- 6 voyants : un par niveau atteint
	local voyants = {}
	for k = 1, #Config.NIVEAUX_PIERRES do
		local v = bloc("Voyant" .. k, Vector3.new(1, 1, 1), CFrame.new(-6.25 + (k - 1) * 2.5, 10.6, -1.1), Color3.fromRGB(60, 58, 70), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		voyants[k] = v
	end
	-- écran à l'avant : niveau, nom de la pierre et barre
	local ecran = bloc("Ecran", Vector3.new(12, 5, 0.3), CFrame.new(0, 7, -1.1), Color3.fromRGB(25, 24, 34), Enum.Material.SmoothPlastic)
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
	local titreEcran = texteEcran(0.06, 0.26, "MACHINE À PIERRES", Color3.fromRGB(255, 220, 140))
	local niveauEcran = texteEcran(0.36, 0.24, "Les pets la remplissent", Color3.new(1, 1, 1))
	local fondBarre = Instance.new("Frame")
	fondBarre.Position = UDim2.fromScale(0.08, 0.68)
	fondBarre.Size = UDim2.fromScale(0.84, 0.2)
	fondBarre.BackgroundColor3 = Color3.fromRGB(55, 52, 70)
	fondBarre.BorderSizePixel = 0
	fondBarre.Parent = guiEcran
	Instance.new("UICorner", fondBarre).CornerRadius = UDim.new(1, 0)
	local barre = Instance.new("Frame")
	barre.Size = UDim2.fromScale(0, 1)
	barre.BackgroundColor3 = Color3.fromRGB(150, 145, 140)
	barre.BorderSizePixel = 0
	barre.Parent = fondBarre
	Instance.new("UICorner", barre).CornerRadius = UDim.new(1, 0)
	local _ = titreEcran
	-- enseigne au-dessus
	local enseigneM = bloc("EnseigneMachine", Vector3.new(14, 2.6, 0.4), CFrame.new(0, 27.6, 5), Color3.fromRGB(60, 40, 28), Enum.Material.Wood)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0
		gui.Parent = enseigneM
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.LuckiestGuy
		t.TextScaled = true
		t.Text = "MACHINE À PIERRES"
		t.TextColor3 = Color3.fromRGB(255, 215, 120)
		t.Parent = gui
	end
	-- tuyau qui part de l'enclos, passe au-dessus du chemin et arrive dans la trémie
	do
		local depart = (repere * CFrame.new(80, 4, E_Z2 + 4)).Position
		local haut1 = (repere * CFrame.new(80, 16, E_Z2 + 4)).Position
		local arrivee = (rm * CFrame.new(10.5, 16, 9)).Position
		local haut2 = Vector3.new(arrivee.X, haut1.Y, arrivee.Z)
		for _, seg in { { depart, haut1 }, { haut1, haut2 }, { haut2, arrivee } } do
			local l = (seg[2] - seg[1]).Magnitude
			if l > 0.3 then
				part({ Name = "Tuyau", Size = Vector3.new(1.6, 1.6, l + 1.4), CFrame = CFrame.lookAt((seg[1] + seg[2]) / 2, seg[2]), Material = Enum.Material.Metal,
					Color = CUIVRE_M, Parent = machine })
			end
		end
		part({ Name = "PiedTuyau", Size = Vector3.new(3, 3, 3), CFrame = CFrame.new(depart - Vector3.new(0, 1, 0)), Material = Enum.Material.Metal, Color = METAL_M, Parent = machine })
	end
	-- la pierre prête, posée sur le plateau, et le bouton pour la récupérer
	local apercu = bloc("PierrePrete", Vector3.new(2.6, 2.2, 2.4), CFrame.new(0, 4.1, -7.5), Color3.fromRGB(150, 145, 140), Enum.Material.Slate, Enum.PartType.Ball)
	apercu.CanCollide = false
	apercu.Transparency = 1
	local invite = Instance.new("ProximityPrompt")
	invite.Name = "Recuperer"
	invite.ActionText = "Récupérer"
	invite.ObjectText = "Machine à pierres"
	invite.HoldDuration = 0.3
	invite.MaxActivationDistance = 14
	invite.RequiresLineOfSight = false
	invite.Enabled = false
	invite.Parent = apercu
	local function afficherMachine()
		local remplissage = machine:GetAttribute("Remplissage") or 0
		local niveau, avance = Config.niveauPierre(remplissage)
		local infos = Config.NIVEAUX_PIERRES[niveau]
		local suivant = Config.NIVEAUX_PIERRES[niveau + 1]
		local couleur = (infos or Config.NIVEAUX_PIERRES[1]).couleur
		niveauEcran.Text = infos and ("Niveau " .. niveau .. " : " .. infos.nom) or "Les pets la remplissent..."
		niveauEcran.TextColor3 = infos and couleur:Lerp(Color3.new(1, 1, 1), 0.35) or Color3.new(1, 1, 1)
		barre.Size = UDim2.fromScale(math.max(avance, 0.03), 1)
		barre.BackgroundColor3 = (suivant or infos or Config.NIVEAUX_PIERRES[1]).couleur
		local h = 0.4 + 9 * (suivant and avance or 1)
		liquide.Size = Vector3.new(h, 9, 9)
		liquide.CFrame = rm * CFrame.new(0, 14 + h / 2, 5) * CFrame.Angles(0, 0, math.rad(90))
		liquide.Color = (suivant or infos).couleur
		for k, v in voyants do
			v.Color = k <= niveau and Config.NIVEAUX_PIERRES[k].couleur or Color3.fromRGB(60, 58, 70)
			v.Material = k <= niveau and Enum.Material.Neon or Enum.Material.SmoothPlastic
		end
		apercu.Transparency = infos and 0 or 1
		apercu.Color = couleur
		apercu.Size = Vector3.new(2.2, 1.9, 2) * (1 + niveau * 0.12)
		invite.Enabled = infos ~= nil
		invite.ActionText = infos and ("Récupérer : " .. infos.nom) or "Récupérer"
		invite.ObjectText = suivant and ("Niveau suivant : " .. suivant.nom .. " (" .. math.floor(avance * 100) .. " %)") or "Niveau maximum !"
	end
	machine:GetAttributeChangedSignal("Remplissage"):Connect(afficherMachine)
	afficherMachine()

	-- panneaux d'amélioration là où ils servent :
	-- vitesse de fouille et coins de fouille devant les socles des pets, au fond ;
	local panneaux = {
		vitesse = creerPanneauAmelioration(modele, repere * CFrame.new(-14, 1, 40), Color3.fromRGB(90, 200, 255), ""),
		coin = creerPanneauAmelioration(modele, repere * CFrame.new(14, 1, 40), Color3.fromRGB(255, 190, 80), ""),
	}

	return {
		panneaux = panneaux, affiche = affiche, photo = photo, pseudo = pseudo,
		modele = modele, couleur = couleur, socles = socles, texteNom = texteNom, proprietaire = nil,
		petsFouille = petsFouille, connexions = {}, machine = machine, texteEnclos = texteEnclos,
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
	valeur:SetAttribute("Fouilles", 0)
	valeur.Parent = base.petsFouille
	socle.valeur = valeur
end

-- boucle de fouille d'une base : à chaque tour, chaque pet creuse et trouve parfois un objet.
-- Le serveur décide de la trouvaille ; chaque joueur voit le pet creuser et la trouvaille s'afficher.
local function lancerFouille(base, joueur, argent)
	task.spawn(function()
		while base.proprietaire == joueur do
			local pets = meilleursPets(joueur)
			for s, socle in base.socles do
				local valeur = socle.valeur
				if valeur then
					local pet = pets[s]
					if pet then
						valeur.Value = pet.nom
						-- les pets ne rapportent pas d'argent eux-mêmes : ils remplissent la machine à pierres.
						-- Plus le pet est rare, plus il remplit vite.
						local evenement = Config.evenementActuel()
						local apport = Config.apportPet(pet) * (1 + Config.effetBonus(joueur, "Trouvailles")) * (evenement and evenement.reliques or 1)
						if base.machine then
							base.machine:SetAttribute("Remplissage", (base.machine:GetAttribute("Remplissage") or 0) + apport)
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

	for _, base in bases do
		if base.proprietaire == nil then
			base.proprietaire = joueur
			base.texteNom.Text = "Base de " .. joueur.DisplayName
			base.photo.Image = "rbxthumb://type=AvatarHeadShot&id=" .. joueur.UserId .. "&w=420&h=420"
			base.pseudo.Text = joueur.DisplayName
			base.affiche.Enabled = true
			joueur:SetAttribute("Base", base.modele.Name)
			if base.machine then
				base.machine:SetAttribute("Remplissage", 0)
			end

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
							socle.etiquette.Text = "Coin " .. s .. " : " .. formaterPrix(SOCLES[s].prix)
							socle.etiquette.TextColor3 = Color3.fromRGB(255, 220, 120)
						else
							socle.etiquette.Text = ""
						end
					elseif s == nombreSocles.Value + 1 then
						socle.etiquette.Text = "Coin " .. s .. " : " .. formaterPrix(SOCLES[s].prix)
						socle.etiquette.TextColor3 = Color3.fromRGB(255, 220, 120)
					else
						socle.etiquette.Text = ""
					end
				end
				-- panneaux
				local nv = niveauVitesse.Value
				base.panneaux.vitesse.afficher("Vitesse des pets", "Niveau " .. nv .. " / " .. #Config.PRIX_VITESSE,
					Config.VITESSES[nv + 1] .. " s" .. (Config.VITESSES[nv + 2] and ("  >  " .. Config.VITESSES[nv + 2] .. " s") or ""), Config.PRIX_VITESSE[nv + 1])
				base.panneaux.vitesse.activer(Config.PRIX_VITESSE[nv + 1] ~= nil)
				local ns = nombreSocles.Value
				base.panneaux.coin.afficher("Places dans l'enclos", ns .. " / " .. #SOCLES .. " pets",
					SOCLES[ns + 1] and "Un pet de plus remplit la machine" or "Enclos complet", SOCLES[ns + 1] and SOCLES[ns + 1].prix)
				for _, t in base.texteEnclos or {} do
					t.Text = "ENCLOS  " .. ns .. "/" .. #SOCLES
				end
				base.panneaux.coin.activer(SOCLES[ns + 1] ~= nil)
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
			table.insert(base.connexions, niveauVitesse.Changed:Connect(rafraichir))
			table.insert(base.connexions, nombreSocles.Changed:Connect(rafraichir))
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
			if base.machine then
				base.machine:SetAttribute("Remplissage", 0)
			end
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
				panneau.afficher("Base libre", "", "", nil)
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
