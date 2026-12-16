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
local atmosphere = Instance.new("Atmosphere")
atmosphere.Density = 0.3
atmosphere.Haze = 1.2
atmosphere.Color = Color3.fromRGB(200, 220, 255)
atmosphere.Decay = Color3.fromRGB(120, 150, 200)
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
terrain:SetMaterialColor(Enum.Material.Rock, Color3.fromRGB(120, 115, 110))
terrain:SetMaterialColor(Enum.Material.Snow, Color3.fromRGB(240, 245, 250))
terrain:FillBlock(CFrame.new(0, -6, 0), Vector3.new(TAILLE_CARTE, 12, TAILLE_CARTE), Enum.Material.LeafyGrass)

-- ===== Montagnes réalistes =====
-- Un relief calculé point par point (bruit de Perlin) tout autour de la carte,
-- avec quelques très grands sommets. Écrit d'un coup dans le terrain.
local DEBUT_MONTAGNES = RAYON_MONTAGNES[1]
local GRANDS_SOMMETS = {
	{ position = Vector3.new(0, 0, -1120), hauteur = 300, rayon = 300 },
	{ position = Vector3.new(-820, 0, -780), hauteur = 230, rayon = 250 },
	{ position = Vector3.new(860, 0, -700), hauteur = 250, rayon = 260 },
	{ position = Vector3.new(-1000, 0, 420), hauteur = 210, rayon = 230 },
	{ position = Vector3.new(950, 0, 620), hauteur = 220, rayon = 240 },
}

local function douceur(a, b, x)
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

local GRAINE = 17.3
local function hauteurMontagne(x, z)
	local distance = math.sqrt(x * x + z * z)
	local anneau = douceur(DEBUT_MONTAGNES - 60, DEBUT_MONTAGNES + 160, distance)
	-- crêtes : bruit « ridged » sur plusieurs échelles
	local crete, amplitude, frequence = 0, 1, 1 / 260
	for _ = 1, 4 do
		local n = 1 - math.abs(math.noise(x * frequence, z * frequence, GRAINE))
		crete += n * n * amplitude
		amplitude *= 0.5
		frequence *= 2.1
	end
	local h = anneau * (30 + crete * 110)
	for _, sommet in GRANDS_SOMMETS do
		local d = (Vector3.new(x, 0, z) - sommet.position).Magnitude
		local forme = math.exp(-(d / sommet.rayon) ^ 2 * 2.2)
		h += forme * sommet.hauteur * (0.75 + 0.25 * crete)
	end
	return h
end

task.spawn(function()
	task.wait(4) -- on laisse le joueur arriver avant de construire les montagnes
	local RESOLUTION = 4
	local HAUT_MAX = 360
	local TAILLE_MORCEAU = 32 -- voxels de côté par morceau (petits morceaux = pas de gros ralentissement)
	local demiCarte = TAILLE_CARTE / 2
	local nombre = math.ceil(TAILLE_CARTE / (TAILLE_MORCEAU * RESOLUTION))
	for mx = 0, nombre - 1 do
		for mz = 0, nombre - 1 do
			local x0 = -demiCarte + mx * TAILLE_MORCEAU * RESOLUTION
			local z0 = -demiCarte + mz * TAILLE_MORCEAU * RESOLUTION
			-- on saute les morceaux sans montagne (tout le centre de la carte)
			local coinLoin = math.max(Vector3.new(x0, 0, z0).Magnitude, Vector3.new(x0 + 128, 0, z0).Magnitude,
				Vector3.new(x0, 0, z0 + 128).Magnitude, Vector3.new(x0 + 128, 0, z0 + 128).Magnitude)
			if coinLoin > DEBUT_MONTAGNES - 120 then
				local hauteurs = {}
				local hMax = 0
				for ix = 1, TAILLE_MORCEAU do
					hauteurs[ix] = {}
					for iz = 1, TAILLE_MORCEAU do
						local h = hauteurMontagne(x0 + (ix - 0.5) * RESOLUTION, z0 + (iz - 0.5) * RESOLUTION)
						hauteurs[ix][iz] = h
						hMax = math.max(hMax, h)
					end
				end
				if hMax > 2 then
					local ny = math.min(math.ceil(hMax / RESOLUTION) + 1, HAUT_MAX / RESOLUTION)
					local matieres, remplissage = {}, {}
					for ix = 1, TAILLE_MORCEAU do
						matieres[ix], remplissage[ix] = {}, {}
						for iy = 1, ny do
							matieres[ix][iy], remplissage[ix][iy] = {}, {}
						end
						for iz = 1, TAILLE_MORCEAU do
							local h = hauteurs[ix][iz]
							-- pente : différence avec les voisins
							local voisin = hauteurs[math.min(ix + 1, TAILLE_MORCEAU)][iz]
							local voisin2 = hauteurs[ix][math.min(iz + 1, TAILLE_MORCEAU)]
							local pente = math.max(math.abs(voisin - h), math.abs(voisin2 - h)) / RESOLUTION
							local matiere
							if h > 170 + math.noise(ix * 0.2, iz * 0.2, mx + mz) * 30 and pente < 1.6 then
								matiere = Enum.Material.Snow
							elseif h < 35 and pente < 0.6 then
								matiere = Enum.Material.LeafyGrass
							elseif pente > 0.9 or h > 90 then
								matiere = Enum.Material.Rock
							else
								matiere = Enum.Material.Ground
							end
							for iy = 1, ny do
								local basVoxel = (iy - 1) * RESOLUTION
								local plein = math.clamp((h - basVoxel) / RESOLUTION, 0, 1)
								matieres[ix][iy][iz] = plein > 0 and matiere or Enum.Material.Air
								remplissage[ix][iy][iz] = plein
							end
						end
					end
					local region = Region3.new(Vector3.new(x0, 0, z0),
						Vector3.new(x0 + TAILLE_MORCEAU * RESOLUTION, ny * RESOLUTION, z0 + TAILLE_MORCEAU * RESOLUTION))
					terrain:WriteVoxels(region, RESOLUTION, matieres, remplissage)
					task.wait(0.05)
				end
			end
		end
	end
end)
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

local function feuille(modele, position, rayon, couleur, ombre)
	part({ Name = "Feuilles", Shape = Enum.PartType.Ball, Size = Vector3.new(rayon * 2, rayon * 2, rayon * 2), Position = position,
		Material = Enum.Material.Grass, Color = couleur, CanCollide = false, CastShadow = ombre, Parent = modele })
end

-- grand feuillu : tronc, branches et grappes de feuilles
local function feuillu(position, echelle)
	local modele = Instance.new("Model")
	modele.Name = "Feuillu"
	local hauteur = 12 * echelle
	local inclinaison = CFrame.Angles(0, hasard:NextNumber(0, 6.28), 0)
	local base = CFrame.new(position) * inclinaison
	local cf, taille = debout(hauteur * 0.6, 3 * echelle, Vector3.zero)
	part({ Name = "Tronc", CFrame = base * CFrame.new(0, hauteur * 0.3, 0) * cf.Rotation, Size = taille, Material = Enum.Material.Wood, Color = BOIS, Parent = modele })
	cf, taille = debout(hauteur * 0.5, 2.1 * echelle, Vector3.zero)
	part({ Name = "Tronc", CFrame = base * CFrame.new(0, hauteur * 0.75, 0) * cf.Rotation, Size = taille, Material = Enum.Material.Wood, Color = BOIS, Parent = modele })
	-- racines
	for r = 1, 3 do
		local a = r / 3 * math.pi * 2
		part({ Name = "Racine", Size = Vector3.new(1 * echelle, 1 * echelle, 3 * echelle),
			CFrame = base * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.4 * echelle, -1.6 * echelle) * CFrame.Angles(math.rad(-25), 0, 0),
			Material = Enum.Material.Wood, Color = BOIS, Parent = modele })
	end
	local sommet = (base * CFrame.new(0, hauteur, 0)).Position
	local teinte = FEUILLES[hasard:NextInteger(1, #FEUILLES)]
	-- branches qui portent chacune une grappe de feuilles
	for b = 1, 4 do
		local a = b / 4 * math.pi * 2 + hasard:NextNumber(-0.5, 0.5)
		local depart = sommet - Vector3.new(0, 3 * echelle, 0)
		local bout = depart + Vector3.new(math.cos(a) * 5.5 * echelle, 3 * echelle, math.sin(a) * 5.5 * echelle)
		part({ Name = "Branche", Size = Vector3.new(0.9 * echelle, 0.9 * echelle, (bout - depart).Magnitude),
			CFrame = CFrame.lookAt((depart + bout) / 2, bout), Material = Enum.Material.Wood, Color = BOIS, Parent = modele })
		do
			feuille(modele, bout + Vector3.new(hasard:NextNumber(-1, 1), hasard:NextNumber(0.5, 1.5), hasard:NextNumber(-1, 1)) * echelle,
				hasard:NextNumber(4, 5.2) * echelle, teinte:Lerp(Color3.new(0.9, 1, 0.6), hasard:NextNumber(0, 0.12)), false)
		end
	end
	feuille(modele, sommet + Vector3.new(0, 3 * echelle, 0), 6 * echelle, teinte, true)
	feuille(modele, sommet + Vector3.new(0, 6.5 * echelle, 0), 4 * echelle, teinte:Lerp(Color3.new(0.9, 1, 0.6), 0.1), false)
	modele.Parent = foret
end

-- sapin : des étages de feuillage de plus en plus petits
local function sapin(position, echelle)
	local modele = Instance.new("Model")
	modele.Name = "Sapin"
	local hauteur = 16 * echelle
	local cf, taille = debout(hauteur * 0.4, 1.8 * echelle, position + Vector3.new(0, hauteur * 0.2, 0))
	part({ Name = "Tronc", CFrame = cf, Size = taille, Material = Enum.Material.Wood, Color = Color3.fromRGB(90, 62, 42), Parent = modele })
	local vert = Color3.fromRGB(40, 95, 60):Lerp(Color3.fromRGB(60, 120, 70), hasard:NextNumber())
	local etages = 5
	for k = 0, etages - 1 do
		local t = k / etages
		local largeur = (9 - 7 * t) * echelle
		local epaisseur = 3.2 * echelle
		local cfe, taillee = debout(epaisseur, largeur, position + Vector3.new(0, hauteur * 0.25 + k * 2.6 * echelle, 0))
		part({ Name = "Etage", CFrame = cfe * CFrame.Angles(math.rad(hasard:NextNumber(0, 360)), 0, 0), Size = taillee, Material = Enum.Material.Grass,
			Color = vert:Lerp(Color3.new(0, 0, 0), 0.06 * (etages - k)), CanCollide = false, CastShadow = k < 2, Parent = modele })
	end
	feuille(modele, position + Vector3.new(0, hauteur * 0.25 + etages * 2.6 * echelle, 0), 1.2 * echelle, vert, false)
	modele.Parent = foret
end

-- arbuste : petit tronc et une boule de feuilles
local function arbuste(position)
	local echelle = hasard:NextNumber(0.5, 0.8)
	local modele = Instance.new("Model")
	modele.Name = "Arbuste"
	local cf, taille = debout(5 * echelle, 1.2 * echelle, position + Vector3.new(0, 2.5 * echelle, 0))
	part({ Name = "Tronc", CFrame = cf, Size = taille, Material = Enum.Material.Wood, Color = BOIS, Parent = modele })
	local teinte = FEUILLES[hasard:NextInteger(1, #FEUILLES)]
	for _ = 1, 3 do
		feuille(modele, position + Vector3.new(hasard:NextNumber(-1.2, 1.2), 6 * echelle + hasard:NextNumber(-0.5, 1), hasard:NextNumber(-1.2, 1.2)),
			hasard:NextNumber(2.2, 3) * echelle * 1.6, teinte, false)
	end
	modele.Parent = foret
end

local function buisson(position)
	local couleur = FEUILLES[hasard:NextInteger(1, #FEUILLES)]
	for _ = 1, 4 do
		local rayon = hasard:NextNumber(1.3, 2.5)
		part({ Name = "Buisson", Shape = Enum.PartType.Ball, Size = Vector3.new(rayon * 2, rayon * 2, rayon * 2),
			Position = position + Vector3.new(hasard:NextNumber(-2, 2), rayon * 0.35, hasard:NextNumber(-2, 2)),
			Material = Enum.Material.Grass, Color = couleur:Lerp(Color3.new(1, 1, 0.7), hasard:NextNumber(0, 0.1)), CanCollide = false, Parent = foret })
	end
	-- parfois quelques fleurs
	if hasard:NextNumber() < 0.35 then
		local fleur = ({ Color3.fromRGB(255, 120, 150), Color3.fromRGB(255, 230, 90), Color3.fromRGB(255, 255, 255) })[hasard:NextInteger(1, 3)]
		for _ = 1, 4 do
			part({ Name = "Fleur", Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6),
				Position = position + Vector3.new(hasard:NextNumber(-2.5, 2.5), 2.6, hasard:NextNumber(-2.5, 2.5)),
				Material = Enum.Material.SmoothPlastic, Color = fleur, CanCollide = false, Parent = foret })
		end
	end
end

local function caillou(position)
	terrain:FillBall(position - Vector3.new(0, hasard:NextNumber(0.5, 1.5), 0), hasard:NextNumber(1.5, 3.5), Enum.Material.Rock)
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

-- les arbres sont construits petit à petit en arrière-plan, pour ne pas bloquer le jeu
task.spawn(function()
task.wait(2)
-- forêt dense
for numero = 1, 260 do
	if numero % 15 == 0 then
		task.wait()
	end
	local position = pointAuHasard(RAYON_FORET[1], RAYON_FORET[2])
	if endroitLibre(position, 10) then
		if hasard:NextNumber() < 0.4 then
			sapin(position, hasard:NextNumber(0.9, 1.8))
		else
			feuillu(position, hasard:NextNumber(0.9, 1.9))
		end
	end
end
-- arbres isolés et bosquets dans la prairie
for numero = 1, 60 do
	if numero % 15 == 0 then
		task.wait()
	end
	local position = pointAuHasard(RAYON_PLACE + 40, RAYON_FORET[1])
	if endroitLibre(position, 12) then
		local choix = hasard:NextNumber()
		if choix < 0.45 then
			feuillu(position, hasard:NextNumber(0.7, 1.4))
		elseif choix < 0.65 then
			sapin(position, hasard:NextNumber(0.7, 1.2))
		else
			arbuste(position)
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
local tete = figure:FindFirstChild("Tete")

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
