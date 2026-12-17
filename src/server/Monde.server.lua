-- Construit le monde : grande prairie, forêts, grosse montagne, lac,
-- place centrale en pierre avec la statue du pet le plus rare du serveur,
-- et 8 vraies bases de joueurs avec des améliorations à acheter.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Sons = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sons"))

local RAYON_PLACE = 95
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
terrain:SetMaterialColor(Enum.Material.Rock, Color3.fromRGB(128, 122, 114))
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
local SOL = hauteurSol(0, 40)

-- ===== Montagnes réalistes =====
-- Un relief calculé point par point (bruit de Perlin) tout autour de la carte,
-- avec quelques très grands sommets. Écrit d'un coup dans le terrain.
local DEBUT_MONTAGNES = RAYON_MONTAGNES[1]
local GRANDS_SOMMETS = {
	{ position = Vector3.new(0, 0, -1130), hauteur = 540, rayon = 320 },
	{ position = Vector3.new(-830, 0, -790), hauteur = 420, rayon = 270 },
	{ position = Vector3.new(870, 0, -710), hauteur = 450, rayon = 280 },
	{ position = Vector3.new(-1010, 0, 430), hauteur = 370, rayon = 250 },
	{ position = Vector3.new(960, 0, 630), hauteur = 390, rayon = 260 },
	{ position = Vector3.new(-380, 0, 1120), hauteur = 330, rayon = 240 },
	{ position = Vector3.new(450, 0, 1100), hauteur = 300, rayon = 230 },
}

local function douceur(a, b, x)
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

local GRAINE = 17.3
local function hauteurMontagne(x, z)
	local distance = math.sqrt(x * x + z * z)
	local anneau = douceur(DEBUT_MONTAGNES - 80, DEBUT_MONTAGNES + 200, distance)
	if anneau <= 0 then
		return 0
	end
	-- on « tord » un peu les coordonnées : les crêtes serpentent au lieu d'être des bosses rondes
	local tx = x + math.noise(x / 400, z / 400, 3.7) * 90
	local tz = z + math.noise(x / 400, z / 400, 9.1) * 90
	-- crêtes : bruit « ridged » sur plusieurs échelles
	local crete, amplitude, frequence = 0, 1, 1 / 300
	for _ = 1, 5 do
		local n = 1 - math.abs(math.noise(tx * frequence, tz * frequence, GRAINE))
		crete += n * n * amplitude
		amplitude *= 0.48
		frequence *= 2.05
	end
	-- collines douces au pied des montagnes
	local collines = (math.noise(x / 160, z / 160, 5.5) + 0.6) * 22
	local h = anneau * (math.max(collines, 0) + crete * crete * 150)
	for _, sommet in GRANDS_SOMMETS do
		local dx, dz = x - sommet.position.X, z - sommet.position.Z
		local d2 = (dx * dx + dz * dz) / (sommet.rayon * sommet.rayon)
		if d2 < 4 then
			h += math.exp(-d2 * 2.2) * sommet.hauteur * (0.7 + 0.3 * crete)
		end
	end
	return h
end

local montagnesFinies = false
task.spawn(function()
	task.wait(4) -- on laisse le joueur arriver avant de construire les montagnes
	local RESOLUTION = 4
	local HAUT_MAX = 640
	local TAILLE_MORCEAU = 32 -- voxels de côté par morceau (petits morceaux = pas de gros ralentissement)
	local COTE = TAILLE_MORCEAU * RESOLUTION
	local demiCarte = TAILLE_CARTE / 2
	local nombre = math.ceil(TAILLE_CARTE / COTE)
	local AIR = Enum.Material.Air
	for mx = 0, nombre - 1 do
		for mz = 0, nombre - 1 do
			local x0 = -demiCarte + mx * COTE
			local z0 = -demiCarte + mz * COTE
			-- on saute les morceaux sans montagne (tout le centre de la carte)
			local coinLoin = math.max(Vector3.new(x0, 0, z0).Magnitude, Vector3.new(x0 + COTE, 0, z0).Magnitude,
				Vector3.new(x0, 0, z0 + COTE).Magnitude, Vector3.new(x0 + COTE, 0, z0 + COTE).Magnitude)
			if coinLoin > DEBUT_MONTAGNES - 120 then
				-- une rangée de plus de chaque côté pour calculer les pentes
				local hauteurs = {}
				local hMax = 0
				for ix = 0, TAILLE_MORCEAU + 1 do
					hauteurs[ix] = {}
					for iz = 0, TAILLE_MORCEAU + 1 do
						local h = hauteurMontagne(x0 + (ix - 0.5) * RESOLUTION, z0 + (iz - 0.5) * RESOLUTION)
						hauteurs[ix][iz] = h
						hMax = math.max(hMax, h)
					end
				end
				if hMax > 2 then
					local ny = math.min(math.ceil(hMax / RESOLUTION) + 1, HAUT_MAX / RESOLUTION)
					local matieres, remplissage = {}, {}
					for ix = 1, TAILLE_MORCEAU do
						local colonneM, colonneR = {}, {}
						matieres[ix], remplissage[ix] = colonneM, colonneR
						for iy = 1, ny do
							colonneM[iy], colonneR[iy] = {}, {}
						end
						for iz = 1, TAILLE_MORCEAU do
							local h = hauteurs[ix][iz]
							local px, pz = x0 + (ix - 0.5) * RESOLUTION, z0 + (iz - 0.5) * RESOLUTION
							-- pente : différence entre les voisins
							local gx = (hauteurs[ix + 1][iz] - hauteurs[ix - 1][iz]) / (2 * RESOLUTION)
							local gz = (hauteurs[ix][iz + 1] - hauteurs[ix][iz - 1]) / (2 * RESOLUTION)
							local pente = math.sqrt(gx * gx + gz * gz)
							local bruit = math.noise(px / 60, pz / 60, 2.2)
							local limiteNeige = 290 + bruit * 45
							for iy = 1, ny do
								local basVoxel = (iy - 1) * RESOLUTION
								local plein = math.clamp((h - basVoxel) / RESOLUTION, 0, 1)
								local matiere = AIR
								if plein > 0 then
									local y = basVoxel
									if y > limiteNeige and pente < 1.5 then
										matiere = Enum.Material.Snow
									elseif pente > 1.25 then
										-- falaises : bandes de roche claire et foncée
										matiere = (math.floor((y + bruit * 12) / 14) % 3 == 0) and Enum.Material.Slate or Enum.Material.Rock
									elseif y < 70 + bruit * 25 and pente < 0.75 then
										matiere = Enum.Material.LeafyGrass
									elseif y < 140 + bruit * 30 and pente < 1 then
										matiere = Enum.Material.Ground
									else
										matiere = Enum.Material.Rock
									end
								end
								colonneM[iy][iz] = matiere
								colonneR[iy][iz] = plein
							end
						end
					end
					local region = Region3.new(Vector3.new(x0, 0, z0), Vector3.new(x0 + COTE, ny * RESOLUTION, z0 + COTE))
					terrain:WriteVoxels(region, RESOLUTION, matieres, remplissage)
					task.wait(0.03)
				end
			end
		end
	end
	montagnesFinies = true
end)
terrain:SetMaterialColor(Enum.Material.Slate, Color3.fromRGB(92, 88, 90))
terrain:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(120, 105, 85))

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

-- arbres : un seul tronc bien droit et un gros feuillage en nuage (style doux et arrondi)
-- sorte : "chene" (rond et large), "bouleau" (tronc blanc, feuillage haut), "cerisier" (fleurs roses)
local SORTES = {
	chene = { tronc = BOIS, feuilles = FEUILLES, largeur = 1, hauteur = 1 },
	bouleau = { tronc = Color3.fromRGB(225, 220, 210), feuilles = { Color3.fromRGB(130, 180, 80), Color3.fromRGB(150, 190, 90) }, largeur = 0.75, hauteur = 1.3 },
	cerisier = { tronc = Color3.fromRGB(90, 60, 50), feuilles = { Color3.fromRGB(255, 170, 200), Color3.fromRGB(250, 190, 215) }, largeur = 0.95, hauteur = 0.9 },
}
local function arbre(position, echelle, sorte)
	local infos = SORTES[sorte] or SORTES.chene
	local modele = Instance.new("Model")
	modele.Name = "Arbre"
	local hauteurTronc = 9 * echelle * infos.hauteur
	local epaisseur = 1.7 * echelle
	local penche = CFrame.Angles(hasard:NextNumber(-0.05, 0.05), hasard:NextNumber(0, 6.28), hasard:NextNumber(-0.05, 0.05))
	local base = CFrame.new(position) * penche
	-- le tronc commence un peu sous le sol pour être bien planté
	local cf, taille = debout(hauteurTronc + 1, epaisseur, Vector3.zero)
	part({ Name = "Tronc", CFrame = base * CFrame.new(0, (hauteurTronc - 1) / 2, 0) * cf.Rotation, Size = taille, Material = Enum.Material.Wood,
		Color = infos.tronc, Parent = modele })
	if sorte == "bouleau" then
		-- petites marques sombres sur l'écorce blanche
		for k = 1, 4 do
			part({ Name = "Marque", Size = Vector3.new(epaisseur * 0.55, 0.25, 0.1),
				CFrame = base * CFrame.Angles(0, k * 1.7, 0) * CFrame.new(0, hauteurTronc * k / 5, -epaisseur / 2), Material = Enum.Material.SmoothPlastic,
				Color = Color3.fromRGB(50, 45, 45), CanCollide = false, CastShadow = false, Parent = modele })
		end
	end
	-- deux branches qui partent dans le feuillage
	for k = 1, 2 do
		local a = k * math.pi + hasard:NextNumber(-0.4, 0.4)
		local depart = (base * CFrame.new(0, hauteurTronc * 0.7, 0)).Position
		local bout = depart + Vector3.new(math.cos(a) * 3.2 * echelle * infos.largeur, 2.6 * echelle, math.sin(a) * 3.2 * echelle * infos.largeur)
		part({ Name = "Branche", Size = Vector3.new(0.7 * echelle, 0.7 * echelle, (bout - depart).Magnitude), CFrame = CFrame.lookAt((depart + bout) / 2, bout),
			Material = Enum.Material.Wood, Color = infos.tronc, Parent = modele })
	end
	-- feuillage : une grosse boule entourée de boules plus petites
	local sommet = (base * CFrame.new(0, hauteurTronc, 0)).Position
	local teinte = infos.feuilles[hasard:NextInteger(1, #infos.feuilles)]
	local rayon = 5.2 * echelle * infos.largeur
	local hauteurFeuillage = sorte == "bouleau" and 1.35 or 0.9
	part({ Name = "Feuilles", Shape = Enum.PartType.Ball, Size = Vector3.new(rayon * 2, rayon * 2, rayon * 2),
		Position = sommet + Vector3.new(0, rayon * 0.55 * hauteurFeuillage, 0), Material = Enum.Material.Grass, Color = teinte, CanCollide = false, Parent = modele })
	local nombre = hasard:NextInteger(5, 7)
	for k = 1, nombre do
		local a = k / nombre * math.pi * 2 + hasard:NextNumber(-0.3, 0.3)
		local r = rayon * hasard:NextNumber(0.6, 0.78)
		local decalage = Vector3.new(math.cos(a) * rayon * 0.75, hasard:NextNumber(-0.25, 0.75) * rayon * hauteurFeuillage, math.sin(a) * rayon * 0.75)
		part({ Name = "Feuilles", Shape = Enum.PartType.Ball, Size = Vector3.new(r * 2, r * 2, r * 2), Position = sommet + Vector3.new(0, rayon * 0.4, 0) + decalage,
			Material = Enum.Material.Grass, Color = teinte:Lerp(Color3.new(1, 1, 0.8), hasard:NextNumber(0, 0.12)), CanCollide = false, CastShadow = false, Parent = modele })
	end
	part({ Name = "Feuilles", Shape = Enum.PartType.Ball, Size = Vector3.new(rayon * 1.3, rayon * 1.3, rayon * 1.3),
		Position = sommet + Vector3.new(0, rayon * 1.3 * hauteurFeuillage, 0), Material = Enum.Material.Grass, Color = teinte:Lerp(Color3.new(1, 1, 0.8), 0.08),
		CanCollide = false, CastShadow = false, Parent = modele })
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

local function endroitLibre(position, marge)
	local rayonRoute = RAYON_BASES - TAILLE_BASE / 2 - 14
	return position.Magnitude > RAYON_PLACE + 25 and math.abs(position.Magnitude - rayonRoute) > 22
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
	while not montagnesFinies do
		task.wait(0.5)
	end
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
	for numero = 1, 520 do
		pause(numero)
		local position = pointAuHasard(RAYON_FORET[1], RAYON_FORET[2])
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
	-- arbres sur le bas des montagnes
	for numero = 1, 300 do
		pause(numero)
		local position = pointAuHasard(RAYON_FORET[2], TAILLE_CARTE / 2)
		if loinDuLac(position) and hauteurMontagne(position.X, position.Z) < 90 then
			planter(position, hasard:NextNumber(1, 1.6), 0.88)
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
	{ RAYON_PLACE * 0.62 + 3, Enum.Material.Brick, Color3.fromRGB(158, 98, 72) },
	{ RAYON_PLACE * 0.62, Enum.Material.Cobblestone, Color3.fromRGB(190, 185, 176) },
	{ 22, Enum.Material.Brick, Color3.fromRGB(158, 98, 72) },
	{ 19, Enum.Material.Slate, Color3.fromRGB(120, 115, 110) },
}
for i, anneau in ANNEAUX do
	local cfa, taillea = debout(1, anneau[1] * 2, Vector3.new(0, -0.4 + i * 0.02, 0))
	part({ Name = "Pave", CFrame = cfa, Size = taillea, Material = anneau[2], Color = anneau[3], Parent = place })
end
-- 8 rayons en brique, comme une rose des vents
for i = 0, 7 do
	local a = i / 8 * math.pi * 2
	local debut, fin = 22, RAYON_PLACE - 2
	local milieu = Vector3.new(math.sin(a), 0, math.cos(a)) * (debut + fin) / 2
	part({ Name = "Rayon", Size = Vector3.new(2.5, 1, fin - debut), CFrame = CFrame.lookAt(milieu, Vector3.zero) + Vector3.new(0, -0.4 + 0.15, 0),
		Material = Enum.Material.Brick, Color = Color3.fromRGB(158, 98, 72), Parent = place })
end
local hautPave = 0.25

-- ===== Statue : le pet le plus rare du serveur =====
local ModelesPets = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModelesPets"))

local statue = Instance.new("Model")
statue.Name = "Statue"
statue.Parent = place

-- podium propre : socle sombre, colonne en marbre, plateau avec liseré doré
local marbre = Color3.fromRGB(236, 232, 224)
local cf, size = debout(1.2, 30, Vector3.new(0, hautPave + 0.6, 0))
part({ Name = "Base", CFrame = cf, Size = size, Material = Enum.Material.Slate, Color = Color3.fromRGB(70, 68, 72), Parent = statue })
cf, size = debout(1.2, 26, Vector3.new(0, hautPave + 1.8, 0))
part({ Name = "Marche", CFrame = cf, Size = size, Material = Enum.Material.Marble, Color = marbre, Parent = statue })
cf, size = debout(6, 18, Vector3.new(0, hautPave + 5.4, 0))
part({ Name = "Colonne", CFrame = cf, Size = size, Material = Enum.Material.Marble, Color = marbre, Parent = statue })
cf, size = debout(0.5, 18.6, Vector3.new(0, hautPave + 8.65, 0))
part({ Name = "Liseré", CFrame = cf, Size = size, Material = Enum.Material.Metal, Color = Color3.fromRGB(212, 175, 80), Parent = statue })
cf, size = debout(1, 21, Vector3.new(0, hautPave + 9.4, 0))
part({ Name = "Plateau", CFrame = cf, Size = size, Material = Enum.Material.Marble, Color = marbre, Parent = statue })
local hautSocle = hautPave + 9.9

local ECHELLE_STATUE = 4.2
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
etiquette.Size = UDim2.fromOffset(420, 150)
etiquette.StudsOffset = Vector3.new(0, 4 * ECHELLE_STATUE, 0)
etiquette.MaxDistance = 300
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
--   0° entrée principale • 90° boutique • 180° classements • 270° roulette (le boss apparaît à côté)
local BRIQUE = Color3.fromRGB(158, 98, 72)
local PIERRE = Color3.fromRGB(196, 190, 180)
local hasardDeco = Random.new(42)

local function surPlace(angle, rayon, y)
	return Vector3.new(math.sin(angle) * rayon, y or 0, math.cos(angle) * rayon)
end

-- fontaine autour du podium : un bassin d'eau entouré d'un muret en brique
do
	local cfe, taillee = debout(1, 41, Vector3.new(0, 0.8, 0))
	part({ Name = "Eau", CFrame = cfe, Size = taillee, Material = Enum.Material.Glass, Color = Color3.fromRGB(70, 150, 205),
		Transparency = 0.3, CanCollide = false, Parent = place })
	local cff, taillef = debout(0.6, 41, Vector3.new(0, 0.2, 0))
	part({ Name = "FondBassin", CFrame = cff, Size = taillef, Material = Enum.Material.Slate, Color = Color3.fromRGB(50, 70, 85), Parent = place })
	local SEGMENTS_BASSIN = 28
	for k = 0, SEGMENTS_BASSIN - 1 do
		local a = (k + 0.5) / SEGMENTS_BASSIN * math.pi * 2
		local longueur = 2 * math.pi * 21 / SEGMENTS_BASSIN + 0.4
		local cfm = CFrame.lookAt(surPlace(a, 21, 1.45), Vector3.new(0, 1.45, 0))
		part({ Name = "MuretBassin", CFrame = cfm, Size = Vector3.new(longueur, 2.4, 1.6), Material = Enum.Material.Brick, Color = BRIQUE, Parent = place })
		part({ Name = "Margelle", CFrame = cfm + Vector3.new(0, 1.35, 0), Size = Vector3.new(longueur + 0.1, 0.35, 2.2),
			Material = Enum.Material.Marble, Color = PIERRE, Parent = place })
	end
	-- 8 jets d'eau qui partent du muret vers la statue
	for k = 0, 7 do
		local a = (k + 0.5) / 8 * math.pi * 2
		local bec = part({ Name = "Jet", Size = Vector3.new(0.8, 0.8, 1.4),
			CFrame = CFrame.lookAt(surPlace(a, 20.6, 3.1), Vector3.new(0, 9, 0)), Material = Enum.Material.Marble, Color = PIERRE, Parent = place })
		local eau = Instance.new("ParticleEmitter")
		eau.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		eau.Color = ColorSequence.new(Color3.fromRGB(190, 230, 255))
		eau.LightEmission = 0.3
		eau.Size = NumberSequence.new(0.45, 0.2)
		eau.Transparency = NumberSequence.new(0.2, 0.8)
		eau.Lifetime = NumberRange.new(0.9, 1.1)
		eau.Speed = NumberRange.new(9, 10)
		eau.SpreadAngle = Vector2.new(3, 3)
		eau.Acceleration = Vector3.new(0, -20, 0)
		eau.Rate = 30
		eau.EmissionDirection = Enum.NormalId.Front
		eau.Parent = bec
	end
end

-- muret tout autour de la place, avec des entrées
local ENTREES = { 0, 45, 135, 225, 270, 315 } -- en degrés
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

-- estrade des classements : marches en marbre et murs en brique derrière les panneaux
for _, degres in { 150, 180, 210 } do
	local a = math.rad(degres)
	local position = surPlace(a, 79, 0)
	local repere = CFrame.lookAt(position, Vector3.new(0, 0, 0))
	part({ Name = "Estrade", CFrame = repere * CFrame.new(0, 0.55, 0.5), Size = Vector3.new(28, 1.1, 10), Material = Enum.Material.Marble, Color = PIERRE, Parent = place })
	part({ Name = "Marche", CFrame = repere * CFrame.new(0, 0.3, -5.5), Size = Vector3.new(28, 0.6, 2.5), Material = Enum.Material.Marble, Color = PIERRE, Parent = place })
	part({ Name = "MurClassement", CFrame = repere * CFrame.new(0, 16, 4), Size = Vector3.new(26, 32, 1.6), Material = Enum.Material.Brick, Color = BRIQUE, Parent = place })
	part({ Name = "Corniche", CFrame = repere * CFrame.new(0, 32.3, 4), Size = Vector3.new(27, 0.8, 2.4), Material = Enum.Material.Slate,
		Color = Color3.fromRGB(110, 105, 104), Parent = place })
	for _, x in { -13.5, 13.5 } do
		part({ Name = "Colonne", Shape = Enum.PartType.Cylinder, CFrame = repere * CFrame.new(x, 16.5, 3) * CFrame.Angles(0, 0, math.rad(90)),
			Size = Vector3.new(32, 2.6, 2.6), Material = Enum.Material.Marble, Color = PIERRE, Parent = place })
	end
end

-- deux petits stands vides à côté de la boutique, pour de futurs magasins
local function standVide(degres)
	local position = surPlace(math.rad(degres), 80, 0)
	local repere = CFrame.lookAt(position, Vector3.new(0, 0, 0))
	local bois = Color3.fromRGB(150, 105, 65)
	part({ Name = "Plancher", CFrame = repere * CFrame.new(0, 0.5, 0), Size = Vector3.new(12, 0.6, 9), Material = Enum.Material.WoodPlanks, Color = bois, Parent = place })
	part({ Name = "Comptoir", CFrame = repere * CFrame.new(0, 2, -3), Size = Vector3.new(10, 2.6, 1.6), Material = Enum.Material.WoodPlanks, Color = bois, Parent = place })
	for _, x in { -5.5, 5.5 } do
		for _, z in { -4, 4 } do
			part({ Name = "Poteau", CFrame = repere * CFrame.new(x, 4.5, z), Size = Vector3.new(0.7, 8, 0.7), Material = Enum.Material.Wood, Color = bois, Parent = place })
		end
	end
	part({ Name = "Toit", CFrame = repere * CFrame.new(0, 8.8, 0) * CFrame.Angles(math.rad(-10), 0, 0), Size = Vector3.new(13, 0.5, 10.5),
		Material = Enum.Material.Fabric, Color = Color3.fromRGB(80, 140, 200), Parent = place })
	local enseigne = part({ Name = "Enseigne", CFrame = repere * CFrame.new(0, 6.6, -4.2), Size = Vector3.new(8, 1.6, 0.3), Material = Enum.Material.WoodPlanks,
		Color = Color3.fromRGB(240, 225, 190), Parent = place })
	texteSurPart(enseigne, Enum.NormalId.Front, "BIENTÔT", Color3.fromRGB(90, 60, 40))
end
standVide(62)
standVide(118)

-- caisses et tonneaux autour de la boutique
for _, infos in { { 76, 88 }, { 104, 88 }, { 72, 70 }, { 108, 70 } } do
	local position = surPlace(math.rad(infos[1]), infos[2], 0)
	part({ Name = "Caisse", CFrame = CFrame.new(position + Vector3.new(0, 1.25, 0)) * CFrame.Angles(0, hasardDeco:NextNumber(0, 1), 0),
		Size = Vector3.new(2.5, 2.5, 2.5), Material = Enum.Material.WoodPlanks, Color = Color3.fromRGB(165, 120, 75), Parent = place })
	local cft, taillet = debout(3, 2.2, position + Vector3.new(2.6, 1.5, 0.5))
	part({ Name = "Tonneau", CFrame = cft, Size = taillet, Material = Enum.Material.Wood, Color = Color3.fromRGB(120, 80, 50), Parent = place })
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
	-- petites rampes en pierre à chaque entrée
	for _, e in ENTREES do
		local a = math.rad(e)
		local debut = surPlace(a, RAYON_PLACE + 4, 0)
		local longueur = 7
		local hauteurRampe = HAUT_PLACE - SOL
		local rampe = Instance.new("WedgePart")
		rampe.Name = "Rampe"
		rampe.Anchored = true
		rampe.Material = Enum.Material.Slate
		rampe.Color = Color3.fromRGB(120, 115, 112)
		rampe.Size = Vector3.new(14, hauteurRampe, longueur)
		-- la pente descend vers l'extérieur de la place
		-- (le côté haut d'un coin est à l'arrière : l'avant regarde vers l'extérieur)
		local dehors = Vector3.new(math.sin(a), 0, math.cos(a))
		local milieu = debut + Vector3.new(0, SOL + hauteurRampe / 2, 0) + dehors * (longueur / 2)
		rampe.CFrame = CFrame.lookAt(milieu, milieu + dehors)
		rampe.Parent = place
	end
end
spawn.Position = Vector3.new(0, HAUT_PLACE + 0.5, 80)
workspace:SetAttribute("HauteurPlace", HAUT_PLACE)

-- ===== Route en cercle qui relie toutes les bases =====
-- Marcher dessus fait aller plus vite (géré côté joueur).
local RAYON_ROUTE = RAYON_BASES - TAILLE_BASE / 2 - 14
local LARGEUR_ROUTE = 18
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
	t.Font = Enum.Font.FredokaOne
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
		t.Font = Enum.Font.FredokaOne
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
		prix = ligne(0.64, 0.28, 1, Color3.fromRGB(130, 255, 120)),
		icone = icone,
	}
	local bouton = Instance.new("ProximityPrompt")
	bouton.HoldDuration = 0.3
	bouton.MaxActivationDistance = 12
	bouton.RequiresLineOfSight = false
	bouton.Enabled = false
	bouton.Parent = planche
	panneau.bouton = bouton
	function panneau.afficher(titre, niveau, effet, prix)
		panneau.titre.Text = icone .. " " .. titre
		panneau.niveau.Text = niveau
		panneau.effet.Text = effet
		if prix then
			panneau.prix.Text = formaterPrix(prix)
			panneau.prix.TextColor3 = Color3.fromRGB(130, 255, 120)
			bouton.ActionText = "Acheter"
			bouton.ObjectText = titre .. " (" .. formaterPrix(prix) .. ")"
		else
			panneau.prix.Text = "MAX"
			panneau.prix.TextColor3 = Color3.fromRGB(255, 215, 80)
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

	-- panneaux d'amélioration à droite de l'entrée, tournés vers l'allée
	local versAllee = CFrame.Angles(0, math.rad(90), 0)
	local panneaux = {
		vitesse = creerPanneauAmelioration(modele, repere * CFrame.new(24, 1, -100) * versAllee, Color3.fromRGB(90, 200, 255), "⚡"),
		coin = creerPanneauAmelioration(modele, repere * CFrame.new(24, 1, -84) * versAllee, Color3.fromRGB(255, 190, 80), "⛏️"),
		enclos = creerPanneauAmelioration(modele, repere * CFrame.new(24, 1, -68) * versAllee, Color3.fromRGB(120, 230, 120), "🐾"),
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
		panneaux = panneaux, petsEnclos = petsEnclos,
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
				-- panneaux
				local nv = niveauVitesse.Value
				base.panneaux.vitesse.afficher("Vitesse de fouille", "Niveau " .. nv .. " / " .. #Config.PRIX_VITESSE,
					Config.VITESSES[nv + 1] .. " s" .. (Config.VITESSES[nv + 2] and (" ➜ " .. Config.VITESSES[nv + 2] .. " s") or ""), Config.PRIX_VITESSE[nv + 1])
				base.panneaux.vitesse.bouton.Enabled = Config.PRIX_VITESSE[nv + 1] ~= nil
				local ns = nombreSocles.Value
				base.panneaux.coin.afficher("Coins de fouille", ns .. " / " .. #SOCLES .. " débloqués",
					SOCLES[ns + 1] and ("Coin " .. (ns + 1) .. " : un pet de plus") or "Tous débloqués", SOCLES[ns + 1] and SOCLES[ns + 1].prix)
				base.panneaux.coin.bouton.Enabled = SOCLES[ns + 1] ~= nil
				local ne = niveauEnclos.Value
				base.panneaux.enclos.afficher("Enclos à pets", "Niveau " .. ne .. " / " .. #Config.PRIX_ENCLOS,
					Config.ENCLOS[ne + 1] .. " pets" .. (Config.ENCLOS[ne + 2] and (" ➜ " .. Config.ENCLOS[ne + 2] .. " pets") or ""), Config.PRIX_ENCLOS[ne + 1])
				base.panneaux.enclos.bouton.Enabled = Config.PRIX_ENCLOS[ne + 1] ~= nil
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
			table.insert(base.connexions, base.panneaux.vitesse.bouton.Triggered:Connect(function(qui)
				local prix = Config.PRIX_VITESSE[niveauVitesse.Value + 1]
				if qui == joueur and prix then
					acheter(prix, function()
						niveauVitesse.Value += 1
					end)
				end
			end))
			table.insert(base.connexions, base.panneaux.coin.bouton.Triggered:Connect(function(qui)
				local s = nombreSocles.Value + 1
				if qui == joueur and SOCLES[s] then
					acheter(SOCLES[s].prix, function()
						nombreSocles.Value = s
					end)
				end
			end))
			table.insert(base.connexions, base.panneaux.enclos.bouton.Triggered:Connect(function(qui)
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
				panneau.prix.Text = ""
				panneau.bouton.Enabled = false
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
