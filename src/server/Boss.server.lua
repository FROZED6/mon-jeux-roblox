-- Boss du centre (toutes les 30 minutes).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Sons = require(Shared:WaitForChild("Sons"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local evAnnonce = remotes:WaitForChild("Annonce")
local evChat = remotes:WaitForChild("MessageChat")

local function evenement(nom)
	local ev = Instance.new("RemoteEvent")
	ev.Name = nom
	ev.Parent = remotes
	return ev
end
local evTouche = evenement("BossTouche") -- serveur -> joueur : tes dégâts
local evOnde = evenement("BossOnde") -- serveur -> tous : onde de choc (saute pour l'éviter !)
local evResultat = evenement("BossResultat") -- serveur -> joueur : récompenses
local evCoup = evenement("BossCoup") -- serveur -> joueur : tu as été touché par une attaque (projeté et sonné)
local evEffet = evenement("BossEffet") -- serveur -> tous : les beaux effets des attaques (dessinés par chaque joueur)

-- État du boss visible par les joueurs (barre de vie, compte à rebours)
local etat = Instance.new("Configuration")
etat.Name = "Boss"
etat:SetAttribute("Actif", false)
etat:SetAttribute("Prochain", workspace:GetServerTimeNow() + Config.BOSS.premier)
etat.Parent = ReplicatedStorage

local BOSS = Config.BOSS

-- ===== Limites de l'arène : les attaques ne sortent JAMAIS du sol de combat =====
-- (mêmes valeurs que Parcours.server.lua : sol de 76 studs de rayon, arrivée du portail à 64 studs du centre)
local RAYON_ARENE = 76
local ARRIVEE_ARENE = BOSS.position + Vector3.new(RAYON_ARENE - 12, 0, 0)
local RAYON_ABRI = 12 -- autour de l'arrivée : on ne peut ni être touché ni frapper
local function dansArene(position)
	local ecart = Vector3.new(position.X - BOSS.position.X, 0, position.Z - BOSS.position.Z)
	return ecart.Magnitude < RAYON_ARENE + 4 and math.abs(position.Y - BOSS.position.Y) < 60
end
local function dansAbri(position)
	return Vector3.new(position.X - ARRIVEE_ARENE.X, 0, position.Z - ARRIVEE_ARENE.Z).Magnitude < RAYON_ABRI
end
-- l'abri se voit : un disque vert tout plat posé sur le sol de l'arène
do
	local abri = Instance.new("Part")
	abri.Name = "AbriArene"
	abri.Shape = Enum.PartType.Cylinder
	abri.Size = Vector3.new(0.05, RAYON_ABRI * 2, RAYON_ABRI * 2)
	abri.CFrame = CFrame.new(ARRIVEE_ARENE + Vector3.new(0, 0.16, 0)) * CFrame.Angles(0, 0, math.rad(90))
	abri.Material = Enum.Material.Neon
	abri.Color = Color3.fromRGB(120, 255, 150)
	abri.Transparency = 0.7
	abri.Anchored = true
	abri.CanCollide = false
	abri.CanQuery = false
	abri.CanTouch = false
	abri.CastShadow = false
	abri.Parent = workspace
end

-- ===== Outils =====
local function argentDe(joueur)
	local stats = joueur:FindFirstChild("leaderstats")
	return stats and stats:FindFirstChild("Argent")
end

local function ajouterGeode(joueur, cle)
	local geodes = joueur:FindFirstChild("Geodes")
	if not geodes then
		return
	end
	local compteur = geodes:FindFirstChild(cle)
	if not compteur then
		compteur = Instance.new("IntValue")
		compteur.Name = cle
		compteur.Parent = geodes
	end
	compteur.Value += 1
end

-- Force de frappe : vient des 5 meilleurs pets du joueur
local function puissance(joueur)
	local forces = {}
	local inventaire = joueur:FindFirstChild("Inventaire")
	if inventaire then
		for _, compteur in inventaire:GetChildren() do
			local pet = Config.PETS_PAR_NOM[compteur.Name]
			if pet and compteur.Value > 0 then
				for _ = 1, math.min(compteur.Value, 5) do
					table.insert(forces, Config.RARETES[pet.rarete].force)
				end
			end
		end
	end
	table.sort(forces, function(a, b)
		return a > b
	end)
	local total = 0
	for i = 1, math.min(5, #forces) do
		total += forces[i]
	end
	return math.floor(5 + 3 * math.sqrt(total))
end

-- ===== Modèle du boss =====
-- Le boss est fait de membres articulés : chaque membre est relié par une articulation (Motor6D)
-- à son parent (le torse, la hanche...). Le serveur ne bouge que la « Racine » (déplacement),
-- et chaque joueur anime les articulations chez lui (script Boss côté joueur) : c'est fluide
-- et ça ne charge pas le réseau.
-- modèle 3D d'un boss (copié par Modeles3D.server.lua dans ServerStorage/ModelesBoss3D)
local function modeleBoss(motCle)
	local dossier = game:GetService("ServerStorage"):FindFirstChild("ModelesBoss3D")
	if not dossier or not motCle then
		return nil
	end
	for _, m in dossier:GetChildren() do
		if string.lower(m.Name):find(motCle, 1, true) then
			return m
		end
	end
	return nil
end

local function creerBoss(couleur, forme, source3D, hauteur3D)
	local modele = Instance.new("Model")
	modele.Name = "Boss"
	modele:SetAttribute("Forme", forme)
	local pierre = Color3.fromRGB(78, 72, 86)
	local boule = Enum.PartType.Ball
	local cylindre = Enum.PartType.Cylinder

	local racine = Instance.new("Part")
	racine.Name = "Racine"
	racine.Size = Vector3.new(1, 1, 1)
	racine.Transparency = 1
	racine.Anchored = true
	racine.CanCollide = false
	racine.CanQuery = false
	racine.CFrame = CFrame.new()
	racine.Parent = modele

	-- une articulation : point de pivot « pivot » (dans le repère du boss), rattaché à « parent »
	local function groupe(nom, parent, pivot)
		local g = Instance.new("Part")
		g.Name = "G_" .. nom
		g.Size = Vector3.new(0.2, 0.2, 0.2)
		g.Transparency = 1
		g.CanCollide = false
		g.CanQuery = false
		g.CanTouch = false
		g.Massless = true
		g.CFrame = pivot
		g.Parent = modele
		local m = Instance.new("Motor6D")
		m.Name = nom
		m.Part0 = parent
		m.Part1 = g
		m.C0 = parent.CFrame:Inverse() * pivot
		m.C1 = CFrame.new()
		m.Parent = g
		return g
	end
	-- une pièce visible, soudée à son membre
	local function morceau(nom, taille, cf, coul, matiere, formeP, membre)
		local p = Instance.new("Part")
		p.Name = nom
		p.Size = taille
		p.CFrame = cf
		p.Color = coul
		p.Material = matiere or Enum.Material.Slate
		p.Shape = formeP or Enum.PartType.Block
		p.Anchored = false
		p.CanCollide = false
		p.CanTouch = false
		p.Massless = true
		p.CastShadow = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = modele
		-- soudure avec un décalage écrit en dur (une WeldConstraint se cale au moment où elle s'active,
		-- et le boss se retrouvait sous la carte, au centre)
		local s = Instance.new("Weld")
		s.Part0 = membre
		s.Part1 = p
		s.C0 = membre.CFrame:Inverse() * p.CFrame
		s.C1 = CFrame.new()
		s.Parent = p
		return p
	end
	-- segment entre deux points (pattes, bras)
	local function segment(nom, a, b, epaisseur, coul, matiere, membre)
		local longueur = (b - a).Magnitude
		return morceau(nom, Vector3.new(epaisseur, epaisseur, longueur), CFrame.lookAt((a + b) / 2, b), coul, matiere, nil, membre)
	end
	local hasard = Random.new()
	local corps, tete

	if source3D then
		-- vrai modèle 3D : mis à la bonne taille, tourné face à l'avant, posé au sol.
		-- S'il a un squelette (Motor6D), on le garde et le joueur anime ses membres ;
		-- sinon tout est soudé au corps, qui marche, se balance et se penche pour attaquer.
		local gCorps = groupe("Corps", racine, CFrame.new())
		corps = gCorps
		local visuel = source3D:Clone()
		visuel.Name = "Visuel"
		for _, d in visuel:GetDescendants() do
			if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("Humanoid") or d:IsA("AnimationController") then
				d:Destroy()
			end
		end
		local racineVisuel = visuel:FindFirstChild("HumanoidRootPart", true) or visuel.PrimaryPart
		-- face à l'avant (-Z), comme les autres boss
		if racineVisuel then
			local regard = racineVisuel.CFrame.LookVector * Vector3.new(1, 0, 1)
			if regard.Magnitude > 0.1 then
				local angle = math.atan2(-regard.X, -regard.Z)
				visuel:PivotTo(CFrame.Angles(0, -angle, 0) * visuel:GetPivot())
			end
		end
		local _, taille = visuel:GetBoundingBox()
		if taille.Y > 0.1 then
			pcall(function()
				visuel:ScaleTo(visuel:GetScale() * hauteur3D / taille.Y)
			end)
		end
		local cadre, tailleFinale = visuel:GetBoundingBox()
		local bas = Vector3.new(cadre.Position.X, cadre.Position.Y - tailleFinale.Y / 2, cadre.Position.Z)
		visuel:PivotTo(CFrame.new(-bas) * visuel:GetPivot())
		-- pièces reliées par des articulations du modèle
		local aMoteurs = visuel:FindFirstChildWhichIsA("Motor6D", true) ~= nil and racineVisuel ~= nil
		local reliees = {}
		if aMoteurs then
			for _, d in visuel:GetDescendants() do
				if d:IsA("JointInstance") or d:IsA("WeldConstraint") then
					if d.Part0 then
						reliees[d.Part0] = true
					end
					if d.Part1 then
						reliees[d.Part1] = true
					end
				end
			end
		end
		for _, d in visuel:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = false
				d.CanCollide = false
				d.CanTouch = false
				d.Massless = true
				if d.Name == "HumanoidRootPart" then
					d.Transparency = 1
				end
				if not aMoteurs or d == racineVisuel or not reliees[d] then
					local s = Instance.new("Weld")
					s.Part0 = gCorps
					s.Part1 = d
					s.C0 = gCorps.CFrame:Inverse() * d.CFrame
					s.C1 = CFrame.new()
					s.Parent = d
				end
			end
		end
		visuel.Parent = modele
		-- point invisible en haut, pour le nom et la barre de vie
		tete = morceau("Tete", Vector3.new(1, 1, 1), CFrame.new(0, tailleFinale.Y - 8, 0), couleur, nil, nil, gCorps)
		tete.Transparency = 1
		tete.CanQuery = false
	elseif forme == "araignee" then
		-- araignée géante : abdomen à motifs, thorax, tête aux 8 yeux, crochets qui claquent,
		-- 8 pattes en deux morceaux avec poils et griffes, cristaux sur le dos
		local carapace = pierre:Lerp(couleur, 0.18)
		local fonce = carapace:Lerp(Color3.new(0, 0, 0), 0.35)
		local gCorps = groupe("Corps", racine, CFrame.new(0, 12, -4))
		corps = morceau("Abdomen", Vector3.new(18, 14, 22), CFrame.new(0, 14, 8) * CFrame.Angles(0.25, 0, 0), carapace, Enum.Material.Basalt, boule, gCorps)
		-- motif lumineux en chevrons sur l'abdomen
		for k = 0, 3 do
			morceau("Motif", Vector3.new(7 - k * 1.3, 0.8, 2.2), CFrame.new(0, 20.6 - k * 0.6, 3 + k * 3.6) * CFrame.Angles(0.25 + k * 0.12, 0, 0),
				couleur, Enum.Material.Neon, nil, gCorps)
		end
		for _, x in { -1, 1 } do
			morceau("Tache", Vector3.new(3, 3, 3), CFrame.new(x * 6.5, 15, 12), couleur, Enum.Material.Neon, boule, gCorps)
		end
		morceau("Filiere", Vector3.new(3, 3, 3), CFrame.new(0, 10, 18.6), fonce, Enum.Material.Basalt, boule, gCorps)
		morceau("Thorax", Vector3.new(12, 9, 12), CFrame.new(0, 11.5, -5), carapace, Enum.Material.Basalt, boule, gCorps)
		morceau("Plaque", Vector3.new(1.2, 8, 8), CFrame.new(0, 15.8, -5) * CFrame.Angles(0, 0, math.rad(90)), fonce, Enum.Material.Basalt, cylindre, gCorps)
		local gTete = groupe("Tete", gCorps, CFrame.new(0, 11.5, -10))
		tete = morceau("Tete", Vector3.new(8, 7, 8), CFrame.new(0, 11.5, -12.5), fonce, Enum.Material.Basalt, boule, gTete)
		for k = 0, 7 do
			local x = (k % 4 - 1.5) * 1.7
			local y = 13 + (k < 4 and 1.1 or -0.4)
			local gros = (k == 1 or k == 2)
			morceau("Oeil", Vector3.one * (gros and 1.6 or 1.05), CFrame.new(x, y, -16.1 + (gros and 0.2 or 0.4)), couleur, Enum.Material.Neon, boule, gTete)
		end
		for _, x in { -1, 1 } do
			local gCroc = groupe(x < 0 and "CrocG" or "CrocD", gTete, CFrame.new(x * 1.6, 9.8, -15))
			morceau("Chelicere", Vector3.new(2, 2.6, 2), CFrame.new(x * 1.6, 9.2, -15.4), carapace, Enum.Material.Basalt, boule, gCroc)
			morceau("Croc", Vector3.new(0.9, 3.4, 0.9), CFrame.new(x * 1.4, 7.4, -15.9) * CFrame.Angles(0.25, 0, -x * 0.25), Color3.fromRGB(235, 228, 210),
				Enum.Material.Marble, nil, gCroc)
		end
		for cote = -1, 1, 2 do
			for k = 0, 3 do
				local z = -9 + k * 3.2
				local hanche = Vector3.new(cote * 5, 12, z)
				local genou = Vector3.new(cote * 15, 21, z + (k - 1.5) * 3.5)
				local pied = Vector3.new(cote * 23, 0.6, z + (k - 1.5) * 7)
				local nom = (cote < 0 and "G" or "D") .. k
				local gHanche = groupe("Hanche" .. nom, gCorps, CFrame.new(hanche))
				segment("Cuisse", hanche, genou, 2.6, carapace, Enum.Material.Basalt, gHanche)
				-- poils sur la cuisse
				for p = 1, 3 do
					local point = hanche:Lerp(genou, p / 4)
					morceau("Poil", Vector3.new(0.35, 1.8, 0.35), CFrame.new(point + Vector3.new(0, 1.4, 0)) * CFrame.Angles(0, 0, cote * -0.4), fonce,
						Enum.Material.Basalt, nil, gHanche)
				end
				local gGenou = groupe("Genou" .. nom, gHanche, CFrame.new(genou))
				morceau("Articulation", Vector3.one * 3.2, CFrame.new(genou), couleur, Enum.Material.Neon, boule, gGenou)
				segment("Tibia", genou, pied + Vector3.new(0, 1.6, 0), 2, carapace, Enum.Material.Basalt, gGenou)
				morceau("Griffe", Vector3.new(1.2, 2.4, 1.2), CFrame.new(pied + Vector3.new(0, 0.6, 0)), fonce, Enum.Material.Basalt, nil, gGenou)
			end
		end
		for i = 1, 7 do
			local c = morceau("Cristal", Vector3.new(1.5, 4 + (i % 3), 1.5), CFrame.new((i - 4) * 2.2, 21, 7 + (i % 2) * 3) * CFrame.Angles(0.5, 0, (i - 4) * 0.18),
				couleur, Enum.Material.Glass, nil, gCorps)
			c.Transparency = 0.15
		end
	elseif forme == "slime" then
		-- roi slime : gelée transparente en plusieurs couches, cœur qui bat, gros yeux, bouche,
		-- gouttes qui pendent, petits slimes qui tournent autour, couronne dorée qui penche
		local gCorps = groupe("Corps", racine, CFrame.new(0, 0, 0))
		corps = morceau("Corps", Vector3.new(26, 20, 26), CFrame.new(0, 10, 0), couleur, Enum.Material.Glass, boule, gCorps)
		corps.Transparency = 0.35
		local dessous = morceau("Base", Vector3.new(30, 6, 30), CFrame.new(0, 3, 0), couleur:Lerp(Color3.new(0, 0, 0), 0.1), Enum.Material.Glass, boule, gCorps)
		dessous.Transparency = 0.3
		local reflet = morceau("Reflet", Vector3.new(6, 3, 2), CFrame.new(-6, 16.5, -8.5) * CFrame.Angles(0.6, 0.4, 0.3), Color3.new(1, 1, 1),
			Enum.Material.SmoothPlastic, boule, gCorps)
		reflet.Transparency = 0.4
		local gCoeur = groupe("Coeur", gCorps, CFrame.new(0, 9, 0))
		morceau("Coeur", Vector3.new(8, 8, 8), CFrame.new(0, 9, 0), couleur:Lerp(Color3.new(1, 1, 1), 0.35), Enum.Material.Neon, boule, gCoeur)
		for k = 1, 10 do
			local b = morceau("Bulle", Vector3.one * hasard:NextNumber(0.8, 2.2), CFrame.new(hasard:NextNumber(-8, 8), hasard:NextNumber(4, 16), hasard:NextNumber(-8, 8)),
				Color3.new(1, 1, 1), Enum.Material.Glass, boule, k % 2 == 0 and gCoeur or gCorps)
			b.Transparency = 0.5
		end
		local gVisage = groupe("Visage", gCorps, CFrame.new(0, 11, -11))
		for _, x in { -4.6, 4.6 } do
			morceau("Oeil", Vector3.new(5, 6.2, 2), CFrame.new(x, 13, -11.6), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, boule, gVisage)
			morceau("Pupille", Vector3.new(2.6, 3.4, 1), CFrame.new(x * 0.95, 12.6, -12.7), Color3.fromRGB(20, 20, 30), Enum.Material.SmoothPlastic, boule, gVisage)
			morceau("Eclat", Vector3.new(0.9, 0.9, 0.4), CFrame.new(x * 0.95 - 0.6, 13.6, -13.2), Color3.new(1, 1, 1), Enum.Material.Neon, boule, gVisage)
			morceau("Joue", Vector3.new(3, 1.6, 0.6), CFrame.new(x * 1.35, 9.5, -12.2), Color3.fromRGB(255, 140, 170), Enum.Material.SmoothPlastic, boule, gVisage)
		end
		morceau("Bouche", Vector3.new(6, 2.6, 1), CFrame.new(0, 7.8, -12.4), Color3.fromRGB(40, 20, 45), Enum.Material.SmoothPlastic, boule, gVisage)
		morceau("Langue", Vector3.new(3, 1.2, 0.6), CFrame.new(0, 7.1, -12.8), Color3.fromRGB(255, 110, 140), Enum.Material.SmoothPlastic, boule, gVisage)
		-- gouttes qui pendent du bord
		for k = 0, 7 do
			local a = k / 8 * math.pi * 2 + 0.3
			local g = morceau("Goutte", Vector3.new(2.2, 3.4, 2.2), CFrame.new(math.cos(a) * 13.5, 4.5, math.sin(a) * 13.5), couleur, Enum.Material.Glass, boule, gCorps)
			g.Transparency = 0.3
		end
		local gCouronne = groupe("Couronne", gCorps, CFrame.new(0, 20, 0))
		tete = morceau("Tete", Vector3.new(1.4, 10, 10), CFrame.new(0, 20.3, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(230, 185, 70),
			Enum.Material.Metal, cylindre, gCouronne)
		for k = 0, 6 do
			local a = k / 7 * math.pi * 2
			morceau("Pointe", Vector3.new(1.6, 4, 1.6), CFrame.new(math.cos(a) * 4.3, 22.6, math.sin(a) * 4.3) * CFrame.Angles(0, -a, 0), Color3.fromRGB(240, 200, 80),
				Enum.Material.Metal, nil, gCouronne)
			morceau("Joyau", Vector3.one * 1.2, CFrame.new(math.cos(a) * 4.3, 25, math.sin(a) * 4.3), couleur:Lerp(Color3.new(1, 0.2, 0.4), 0.5), Enum.Material.Neon,
				boule, gCouronne)
		end
		-- petits slimes qui tournent autour du roi
		local gOrbite = groupe("Orbite", racine, CFrame.new(0, 3, 0))
		for k = 0, 3 do
			local a = k / 4 * math.pi * 2
			local petit = morceau("PetitSlime", Vector3.new(4, 3.2, 4), CFrame.new(math.cos(a) * 21, 1.6, math.sin(a) * 21), couleur, Enum.Material.Glass, boule, gOrbite)
			petit.Transparency = 0.25
			for _, dx in { -0.8, 0.8 } do
				local direction = Vector3.new(-math.sin(a), 0, math.cos(a))
				local cote = Vector3.new(math.cos(a), 0, math.sin(a))
				morceau("OeilPetit", Vector3.one * 0.7, CFrame.new(petit.Position + direction * 1.9 + cote * dx + Vector3.new(0, 0.5, 0)), Color3.fromRGB(20, 20, 30),
					Enum.Material.SmoothPlastic, boule, gOrbite)
			end
		end
	else
		-- golem de pierre : plaques de roche, fissures lumineuses, mousse, cristaux sur le dos,
		-- bras en deux morceaux avec gros poings de pierre et doigts, jambes avec genoux
		local mousse = Color3.fromRGB(90, 140, 70)
		local fonce = pierre:Lerp(Color3.new(0, 0, 0), 0.25)
		local gBassin = groupe("Bassin", racine, CFrame.new(0, 10, 0))
		morceau("Bassin", Vector3.new(13, 6, 9), CFrame.new(0, 10.5, 0), fonce, nil, nil, gBassin)
		local gTorse = groupe("Torse", gBassin, CFrame.new(0, 12, 0))
		corps = morceau("Corps", Vector3.new(17, 15, 15), CFrame.new(0, 18, 0), pierre, nil, boule, gTorse)
		morceau("Ventre", Vector3.new(13, 11, 12), CFrame.new(0, 13.5, -1.5), fonce, nil, boule, gTorse)
		-- plaques de pierre sur la poitrine et les épaules
		for _, d in { { -3.6, 20.5, -6.6, 0.15 }, { 3.6, 20.5, -6.6, -0.15 }, { 0, 16, -7.2, 0 } } do
			morceau("Plaque", Vector3.new(6.5, 5, 2), CFrame.new(d[1], d[2], d[3]) * CFrame.Angles(0.15, d[4], 0), pierre:Lerp(Color3.new(1, 1, 1), 0.08), nil, nil, gTorse)
		end
		-- fissures lumineuses
		for _, f in { { 0, 18.5, -8.1, 0.5, 6, 0.2 }, { -2.2, 16.5, -8.3, 0.4, 3, 0.9 }, { 2.4, 21, -7.8, 0.4, 3.2, -0.8 } } do
			morceau("Fissure", Vector3.new(f[4], f[5], 0.4), CFrame.new(f[1], f[2], f[3]) * CFrame.Angles(0, 0, f[6]), couleur, Enum.Material.Neon, nil, gTorse)
		end
		morceau("Coeur", Vector3.new(3, 3, 1.2), CFrame.new(0, 19, -8.4), couleur, Enum.Material.Neon, boule, gTorse)
		-- mousse
		for _ = 1, 6 do
			local a = hasard:NextNumber(0, math.pi * 2)
			morceau("Mousse", Vector3.new(hasard:NextNumber(3, 5), 1.2, hasard:NextNumber(3, 5)),
				CFrame.new(math.cos(a) * 5, 24.5 + hasard:NextNumber(-1, 0.5), math.sin(a) * 5) * CFrame.Angles(math.cos(a) * 0.4, 0, math.sin(a) * 0.4), mousse,
				Enum.Material.Grass, boule, gTorse)
		end
		-- cristaux du dos
		for i = 1, 9 do
			local angle = (i / 9) * math.pi - math.pi / 2
			local hauteur = hasard:NextNumber(4, 9)
			local cf = CFrame.new(0, 19, 3) * CFrame.Angles(0, 0, angle * 0.9) * CFrame.Angles(0.5, 0, 0) * CFrame.new(0, 7 + hauteur / 2, 0)
			local c = morceau("Cristal", Vector3.new(2, hauteur, 2), cf, couleur, Enum.Material.Glass, nil, gTorse)
			c.Transparency = 0.15
			morceau("Pointe", Vector3.new(1.2, 1.6, 1.2), cf * CFrame.new(0, hauteur / 2 + 0.6, 0) * CFrame.Angles(0, math.rad(45), 0), couleur, Enum.Material.Neon, nil, gTorse)
		end
		-- tête
		local gTete = groupe("Tete", gTorse, CFrame.new(0, 25, -1.5))
		tete = morceau("Tete", Vector3.new(9, 8.5, 9), CFrame.new(0, 28, -2.5), pierre, nil, boule, gTete)
		morceau("Machoire", Vector3.new(7, 3, 6), CFrame.new(0, 25.6, -4.2), fonce, nil, nil, gTete)
		morceau("Sourcil", Vector3.new(7.5, 1.4, 2.4), CFrame.new(0, 30, -6.3) * CFrame.Angles(-0.2, 0, 0), fonce, nil, nil, gTete)
		for _, x in { -2, 2 } do
			morceau("Oeil", Vector3.new(1.9, 1.3, 1), CFrame.new(x, 28.8, -6.9), couleur, Enum.Material.Neon, boule, gTete)
		end
		for _, x in { -2.5, 0, 2.5 } do
			morceau("Couronne", Vector3.new(1.4, 3.5, 1.4), CFrame.new(x, 33, -2.5) * CFrame.Angles(0, 0, -x * 0.15), couleur, Enum.Material.Neon, nil, gTete)
		end
		-- bras : épaule, bras, avant-bras et poing avec doigts
		for _, x in { -1, 1 } do
			local nom = x < 0 and "G" or "D"
			local gEpaule = groupe("Epaule" .. nom, gTorse, CFrame.new(x * 10, 21, 0))
			morceau("Epaule", Vector3.new(8, 8, 8), CFrame.new(x * 10, 21.5, 0), pierre, nil, boule, gEpaule)
			morceau("Mousse", Vector3.new(5, 1.4, 5), CFrame.new(x * 10.5, 25.3, 0), mousse, Enum.Material.Grass, boule, gEpaule)
			morceau("Bras", Vector3.new(4.6, 8, 4.6), CFrame.new(x * 11.5, 16.5, 0), fonce, nil, nil, gEpaule)
			local gCoude = groupe("Coude" .. nom, gEpaule, CFrame.new(x * 11.5, 12.5, 0))
			morceau("Coude", Vector3.one * 4.4, CFrame.new(x * 11.5, 12.5, 0), pierre, nil, boule, gCoude)
			morceau("AvantBras", Vector3.new(5, 6, 5), CFrame.new(x * 11.8, 9.5, -0.3), pierre, nil, nil, gCoude)
			morceau("Poing", Vector3.new(7.5, 7, 7.5), CFrame.new(x * 12, 5.5, -0.6), fonce, nil, boule, gCoude)
			for d = -1, 1 do
				morceau("Doigt", Vector3.new(1.8, 2.4, 1.8), CFrame.new(x * 12 + d * 2, 2.6, -2.8), pierre, nil, boule, gCoude)
			end
			morceau("Cristal", Vector3.new(1.4, 4, 1.4), CFrame.new(x * 13.5, 8.5, -0.6) * CFrame.Angles(0, 0, x * -0.6), couleur, Enum.Material.Glass, nil, gCoude)
		end
		-- jambes avec genoux
		for _, x in { -1, 1 } do
			local nom = x < 0 and "G" or "D"
			local gHanche = groupe("Jambe" .. nom, racine, CFrame.new(x * 4.5, 9, 0))
			morceau("Cuisse", Vector3.new(5.5, 6, 5.5), CFrame.new(x * 4.6, 6.5, 0), pierre, nil, nil, gHanche)
			morceau("Genou", Vector3.one * 4, CFrame.new(x * 4.6, 4, -1.6), fonce, nil, boule, gHanche)
			morceau("Mollet", Vector3.new(5, 3.4, 5), CFrame.new(x * 4.6, 2.6, 0), pierre, nil, nil, gHanche)
			morceau("Pied", Vector3.new(7, 2.6, 8.5), CFrame.new(x * 4.6, 1.3, -1.2), fonce, nil, boule, gHanche)
		end
	end
	local lumiere = Instance.new("PointLight")
	lumiere.Color = couleur
	lumiere.Range = 40
	lumiere.Brightness = 2
	lumiere.Parent = corps
	modele.PrimaryPart = racine
	-- cliquer n'importe où sur le boss = le frapper
	local clic = Instance.new("ClickDetector")
	clic.MaxActivationDistance = 120
	clic.Parent = modele
	-- étiquette au-dessus
	local panneau = Instance.new("BillboardGui")
	panneau.Size = UDim2.new(0, 260, 0, 60)
	panneau.StudsOffsetWorldSpace = Vector3.new(0, 11, 0)
	panneau.AlwaysOnTop = true
	panneau.MaxDistance = 400
	panneau.Adornee = tete
	panneau.Parent = tete
	local nom = Instance.new("TextLabel")
	nom.Name = "Nom"
	nom.BackgroundTransparency = 1
	nom.Size = UDim2.new(1, 0, 0.55, 0)
	nom.Font = Enum.Font.LuckiestGuy
	nom.TextScaled = true
	nom.TextColor3 = couleur
	nom.TextStrokeTransparency = 0
	nom.Parent = panneau
	local fond = Instance.new("Frame")
	fond.Position = UDim2.new(0.05, 0, 0.62, 0)
	fond.Size = UDim2.new(0.9, 0, 0.3, 0)
	fond.BackgroundColor3 = Color3.fromRGB(25, 20, 30)
	fond.BorderSizePixel = 0
	fond.Parent = panneau
	Instance.new("UICorner", fond).CornerRadius = UDim.new(1, 0)
	local barre = Instance.new("Frame")
	barre.Name = "Barre"
	barre.Size = UDim2.new(1, 0, 1, 0)
	barre.BackgroundColor3 = Color3.fromRGB(255, 70, 70)
	barre.BorderSizePixel = 0
	barre.Parent = fond
	Instance.new("UICorner", barre).CornerRadius = UDim.new(1, 0)
	return modele, clic, nom, barre
end

-- Onde de choc visible : un anneau qui s'élargit au sol
-- ===== Combat =====
local combat = nil -- infos du boss en cours
local touchePossible -- vérifie qu'un coup d'arme vise vraiment le boss (plus bas)
local anneauDecoupe -- défini plus bas (anneau lisse des attaques)
local typeForce = nil -- boss choisi depuis le panneau admin (numéro dans Config.BOSS.types)

local function partager(joueur)
	local p = puissance(joueur)
	return p * 4 * 45 -- environ 45 secondes de clics par joueur
end

local function terminerCombat(gagne)
	local c = combat
	if not c then
		return
	end
	combat = nil
	etat:SetAttribute("Actif", false)
	etat:SetAttribute("Prochain", workspace:GetServerTimeNow() + BOSS.intervalle)

	local total = math.max(1, c.pvMax - c.pv)
	local classement = {}
	for joueur, degats in c.degats do
		if joueur.Parent == Players and degats > 0 then
			table.insert(classement, { joueur = joueur, degats = degats })
		end
	end
	table.sort(classement, function(a, b)
		return a.degats > b.degats
	end)

	for rang, ligne in classement do
		local part = ligne.degats / total
		local argent = argentDe(ligne.joueur)
		-- la récompense suit où le joueur est rendu : 2 à 6 minutes de son argent par seconde
		-- (qui compte déjà ses bonus), avec un minimum pour les débutants
		local revenu = ligne.joueur:GetAttribute("ArgentParSeconde") or 0
		local minimum = 1500 * Config.multiplicateur(ligne.joueur)
		local gain = math.floor(math.max(minimum, revenu * 120 * (1 + 2 * part)) * (gagne and 1 or 0.3))
		if argent then
			argent.Value += gain
		end
		local geodes = {}
		if gagne and part >= 0.01 then
			table.insert(geodes, Config.geodeBoss(part))
			if rang == 1 then
				table.insert(geodes, Config.geodeBoss(math.min(1, part + 0.25)))
			end
			for _, cle in geodes do
				ajouterGeode(ligne.joueur, cle)
			end
		end
		-- un coffre (meilleur si tu as fait beaucoup de dégâts) : il s'ouvre et tire une aura
		-- son propre coffre apparaît au sol, chez lui seulement (CoffresBoss.server) ; la rareté est tirée ici
		if gagne and part >= 0.005 then
			local coffrePerso = game:GetService("ServerStorage"):FindFirstChild("CoffrePerso")
			if coffrePerso then
				local joueurCoffre = ligne.joueur
				local indiceCoffre = Config.coffreBoss(part)
				local angle = math.random() * math.pi * 2
				local position = c.cf.Position + Vector3.new(math.cos(angle) * 14, 0, math.sin(angle) * 14)
				task.delay(2.8, function()
					coffrePerso:Fire(joueurCoffre, indiceCoffre, position)
				end)
			end
		end
		evResultat:FireClient(ligne.joueur, gagne, part, rang, gain, geodes)
	end
	for _, joueur in Players:GetPlayers() do
		joueur:SetAttribute("DegatsBoss", nil)
	end

	if gagne then
		local podium = {}
		for i = 1, math.min(3, #classement) do
			local l = classement[i]
			table.insert(podium, i .. ". " .. l.joueur.DisplayName .. " (" .. math.floor(l.degats / total * 100 + 0.5) .. "%)")
		end
		evChat:FireAllClients("[Boss] " .. c.nom .. " is defeated! " .. table.concat(podium, "  "), true)
		evAnnonce:FireAllClients(c.nom .. " is defeated!", "Légendaire")
	else
		evChat:FireAllClients("[Boss] " .. c.nom .. " got away... Next boss in 30 minutes.", false)
	end

	-- le boss s'effondre / s'en va
	local modele = c.modele
	evEffet:FireAllClients(gagne and "mort" or "fuite", modele, c.couleur)
	Sons.jouerSur(modele.PrimaryPart, "BossMort")
	-- vaincu : il tremble et clignote un moment (les joueurs voient les explosions), puis disparaît
	task.delay(gagne and 1.3 or 0, function()
		for _, p in modele:GetDescendants() do
			if p:IsA("BasePart") then
				TweenService:Create(p, TweenInfo.new(1.2), { Transparency = 1 }):Play()
			end
		end
	end)
	Debris:AddItem(modele, gagne and 2.6 or 1.5)
end

-- effets spéciaux des boss (le Roi Slime garde son allure) : aura de particules de tes packs de VFX si le nom
-- correspond (fire / flame / lava, snow / ice / frost, magic / sparkle, poison / smoke), sinon des effets de Roblox,
-- une grande lumière de sa couleur et des braises / flocons autour de lui
local Effets = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Effets"))
local function themeBoss(choix)
	local nom = string.lower(choix.nom)
	if choix.forme == "slime" and not nom:find("lava") then
		return nil
	end
	if nom:find("lava") or nom:find("ruby") or nom:find("obsidian") then
		return "feu"
	elseif nom:find("yeti") or nom:find("crystal") then
		return "glace"
	elseif nom:find("spider") then
		return "poison"
	end
	return "magie"
end
local function ajouterAura(modele, choix)
	local theme = themeBoss(choix)
	if not theme then
		return
	end
	-- les plus grosses pièces du boss reçoivent les effets (ils suivent ses mouvements)
	local pieces = {}
	for _, p in modele:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.9 then
			table.insert(pieces, p)
		end
	end
	table.sort(pieces, function(a, b)
		return a.Size.Magnitude > b.Size.Magnitude
	end)
	local corps = pieces[1] or modele.PrimaryPart
	if not corps then
		return
	end
	local lumiere = Instance.new("PointLight")
	lumiere.Color = choix.couleur
	lumiere.Range = 40
	lumiere.Brightness = 2.5
	lumiere.Shadows = false
	lumiere.Parent = corps
	local mots = ({ feu = { "fire", "flame", "lava", "feu" }, glace = { "snow", "ice", "frost", "neige" }, poison = { "poison", "smoke", "toxic" },
		magie = { "magic", "sparkle effect", "glow", "aura" } })[theme]
	local duPack = nil
	for _, mot in mots do
		duPack = Effets.active(mot)
		if duPack then
			break
		end
	end
	for k = 1, math.min(3, #pieces) do
		local partie = pieces[k]
		if duPack then
			local copie = duPack:Clone()
			copie.Rate = math.max(copie.Rate, 25)
			copie.Parent = partie
		elseif theme == "feu" then
			local feu = Instance.new("Fire")
			feu.Size = math.clamp(partie.Size.Magnitude * 0.6, 5, 20)
			feu.Heat = 12
			feu.Color = Color3.fromRGB(255, 120, 40)
			feu.SecondaryColor = Color3.fromRGB(255, 220, 80)
			feu.Parent = partie
		elseif theme == "glace" then
			local etincelles = Instance.new("Sparkles")
			etincelles.SparkleColor = Color3.fromRGB(190, 235, 255)
			etincelles.Parent = partie
		end
	end
	-- braises, flocons, bulles ou étoiles qui tournent autour du boss
	local particules = Instance.new("ParticleEmitter")
	particules.Texture = theme == "poison" and "rbxasset://textures/particles/smoke_main.dds" or "rbxasset://textures/particles/sparkles_main.dds"
	particules.Color = ColorSequence.new(theme == "feu" and Color3.fromRGB(255, 160, 60) or theme == "glace" and Color3.fromRGB(220, 245, 255)
		or theme == "poison" and Color3.fromRGB(150, 255, 90) or choix.couleur)
	particules.LightEmission = theme == "poison" and 0.2 or 1
	particules.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, theme == "poison" and 3 or 0.8), NumberSequenceKeypoint.new(1, 0) })
	particules.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	particules.Lifetime = NumberRange.new(1.5, 2.5)
	particules.Rate = 40
	particules.Speed = NumberRange.new(4, 9)
	particules.SpreadAngle = Vector2.new(180, 180)
	particules.Acceleration = Vector3.new(0, theme == "glace" and -4 or 6, 0)
	particules.Parent = corps
end

local function lancerCombat()
	-- les boss en modèle 3D ne sortent que si leur modèle a été inséré
	local possibles = {}
	for _, t in BOSS.types do
		if not t.modele or modeleBoss(t.modele) then
			table.insert(possibles, t)
		end
	end
	local choix = possibles[math.random(#possibles)]
	if typeForce and BOSS.types[typeForce] then
		choix = BOSS.types[typeForce]
	end
	typeForce = nil
	local modele, clic, etiquette, barre = creerBoss(choix.couleur, choix.forme, choix.modele and modeleBoss(choix.modele), choix.hauteur or 40)
	local pied = BOSS.position -- au centre de l'arène
	local base = CFrame.lookAt(pied, Vector3.new(0, pied.Y, 0)) -- regarde vers la statue
	local racine = modele.PrimaryPart
	racine.CFrame = base * CFrame.new(0, 80, 0)
	modele.Parent = workspace
	ajouterAura(modele, choix)
	etiquette.Text = choix.nom

	-- le boss a toujours 1000 PV (les armes font de 3 à 30 dégâts par coup)
	local pvMax = 1000

	combat = {
		nom = choix.nom,
		couleur = choix.couleur,
		modele = modele,
		pv = pvMax,
		pvMax = pvMax,
		degats = {},
		dernierCoup = {},
		sonne = {},
		saut = 0,
		tourne = 0,
		cf = base, -- position et direction actuelles du boss (il se déplace)
		fin = workspace:GetServerTimeNow() + BOSS.duree,
	}
	local c = combat
	etat:SetAttribute("Nom", choix.nom)
	etat:SetAttribute("Couleur", choix.couleur)
	etat:SetAttribute("PVMax", pvMax)
	etat:SetAttribute("PV", pvMax)
	etat:SetAttribute("Fin", c.fin)
	etat:SetAttribute("Actif", true)

	evChat:FireAllClients("[Boss] " .. choix.nom .. " appeared in the arena! Take the ARENA portal in the plaza, then hit it with your weapon or click it. Get out of the red zones to dodge its attacks!", true)
	evAnnonce:FireAllClients("" .. choix.nom .. " appeared in the arena!", "Mythique")

	-- arrivée : il tombe du ciel
	modele:SetAttribute("Etat", "chute")
	modele:SetAttribute("EtatDebut", workspace:GetServerTimeNow())
	local chute = TweenService:Create(racine, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = base })
	Sons.jouerSur(racine, "BossRugit")
	chute:Play()
	chute.Completed:Wait()
	Sons.jouerSur(racine, "BossArrivee")
	modele:SetAttribute("Etat", "marche")
	modele:SetAttribute("EtatDebut", workspace:GetServerTimeNow())
	evEffet:FireAllClients("arrivee", base.Position, 45, choix.couleur)
	Sons.jouerSur(modele.PrimaryPart, "Impact", 0.5)
	evOnde:FireAllClients(base.Position, 30)

	-- frapper le boss (clic sur le boss, ou coup d'arme quand on en tient une)
	c.frapper = function(joueur, depuisArme)
		if combat ~= c or c.pv <= 0 then
			return
		end
		local maintenant = os.clock()
		if (c.dernierCoup[joueur] or 0) > maintenant - (depuisArme and 0.3 or 0.12) then
			return
		end
		if (c.sonne[joueur] or 0) > maintenant then
			return -- sonné par une attaque : il faut attendre un peu
		end
		c.dernierCoup[joueur] = maintenant
		local perso = joueur.Character
		local racine = perso and perso:FindFirstChild("HumanoidRootPart")
		if not racine or (racine.Position - c.cf.Position).Magnitude > (depuisArme and 45 or 100) then
			return
		end
		if dansAbri(racine.Position) then
			return -- à l'abri de l'arrivée : on ne peut pas frapper d'ici
		end
		local meilleure = joueur:GetAttribute("Arme") or 1
		local arme = Config.ARMES[math.clamp(joueur:GetAttribute("ArmeEquipee") or meilleure, 1, meilleure)] or Config.ARMES[1]
		-- dégâts de l'arme (3 à 30) ; un clic sans arme fait 1
		local degats = depuisArme and arme.degats or 1
		local critique = math.random() < 0.1
		if critique then
			degats *= 2
		end
		degats = math.min(degats, c.pv)
		c.pv -= degats
		c.degats[joueur] = (c.degats[joueur] or 0) + degats
		joueur:SetAttribute("DegatsBoss", c.degats[joueur])
		etat:SetAttribute("PV", c.pv)
		evTouche:FireClient(joueur, degats, critique)
		if c.pv <= 0 then
			terminerCombat(true)
		end
	end
	clic.MouseClick:Connect(function(joueur)
		c.frapper(joueur, false)
	end)

	-- un joueur qui arrive pendant le combat rend le boss un peu plus solide
	local arriveeJoueur = Players.PlayerAdded:Connect(function() end)

	-- déplacement : entre deux attaques, le boss marche vers le joueur le plus proche (sans quitter la prairie).
	-- Les membres sont animés par chaque joueur ; ici on ne bouge que la racine.
	local VITESSES = { golem = 7, araignee = 12, slime = 8, modele = 7 }
	local vitesse = VITESSES[choix.forme] or 8
	local ZONE = 42
	local angle = math.atan2(-base.LookVector.X, -base.LookVector.Z)
	local position = base.Position
	local connexion
	connexion = RunService.Heartbeat:Connect(function(dt)
		if combat ~= c then
			connexion:Disconnect()
			arriveeJoueur:Disconnect()
			return
		end
		local etatActuel = modele:GetAttribute("Etat")
		-- cible : le joueur le plus proche
		local cible, meilleure = nil, 160
		for _, j in Players:GetPlayers() do
			local perso = j.Character
			local r = perso and perso:FindFirstChild("HumanoidRootPart")
			if r then
				local d = (r.Position - position).Magnitude
				if d < meilleure then
					cible, meilleure = r.Position, d
				end
			end
		end
		if cible and etatActuel ~= "rayon" and etatActuel ~= "chute" then
			local ecart = Vector3.new(cible.X - position.X, 0, cible.Z - position.Z)
			if ecart.Magnitude > 0.5 then
				local voulu = math.atan2(-ecart.X, -ecart.Z)
				local diff = (voulu - angle + math.pi) % (2 * math.pi) - math.pi
				angle += math.clamp(diff, -dt * 1.6, dt * 1.6)
			end
			if etatActuel == "marche" and ecart.Magnitude > 20 then
				local pas = Vector3.new(-math.sin(angle), 0, -math.cos(angle)) * vitesse * dt
				local suivant = position + pas
				local depuisCentre = Vector3.new(suivant.X - pied.X, 0, suivant.Z - pied.Z)
				if depuisCentre.Magnitude > ZONE then
					suivant = Vector3.new(pied.X, suivant.Y, pied.Z) + depuisCentre.Unit * ZONE
				end
				position = suivant
				modele:SetAttribute("Avance", true)
			else
				modele:SetAttribute("Avance", false)
			end
		else
			modele:SetAttribute("Avance", false)
		end
		c.cf = CFrame.new(position) * CFrame.Angles(0, angle, 0)
		racine.CFrame = c.cf * CFrame.new(0, c.saut, 0)
		barre.Size = UDim2.new(math.clamp(c.pv / c.pvMax, 0, 1), 0, 1, 0)
		if workspace:GetServerTimeNow() >= c.fin then
			terminerCombat(false)
		end
	end)

	-- ===== Attaques à esquiver : une zone rouge apparaît au sol, puis le coup tombe dedans =====
	local SOL_Y = c.cf.Position.Y
	local ROUGE = Color3.fromRGB(255, 40, 40)
	local function zoneCercle(centre, rayon, duree)
		local dossier = Instance.new("Model")
		dossier.Name = "ZoneDanger"
		local function disque(nom, d, transparence, y)
			local p = Instance.new("Part")
			p.Name = nom
			p.Shape = Enum.PartType.Cylinder
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Material = Enum.Material.Neon
			p.Color = ROUGE
			p.Transparency = transparence
			p.Size = Vector3.new(0.2, d, d)
			p.CFrame = CFrame.new(centre.X, SOL_Y + y, centre.Z) * CFrame.Angles(0, 0, math.rad(90))
			p.Parent = dossier
			return p
		end
		disque("Bord", rayon * 2, 0.55, 0.25)
		local remplissage = disque("Remplissage", 0.5, 0.35, 0.3)
		dossier.Parent = workspace
		TweenService:Create(remplissage, TweenInfo.new(duree, Enum.EasingStyle.Linear), { Size = Vector3.new(0.2, rayon * 2, rayon * 2) }):Play()
		return dossier
	end
	local function zoneRectangle(depart, direction, largeur, longueur, duree)
		local dossier = Instance.new("Model")
		dossier.Name = "ZoneDanger"
		local cf = CFrame.lookAt(Vector3.new(depart.X, SOL_Y + 0.28, depart.Z), Vector3.new(depart.X, SOL_Y + 0.28, depart.Z) + direction)
		local function plaque(nom, l, transparence, y)
			local p = Instance.new("Part")
			p.Name = nom
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Material = Enum.Material.Neon
			p.Color = ROUGE
			p.Transparency = transparence
			p.Size = Vector3.new(largeur, 0.2, l)
			p.CFrame = cf * CFrame.new(0, y, -l / 2)
			p.Parent = dossier
			return p
		end
		plaque("Bord", longueur, 0.55, 0)
		local remplissage = plaque("Remplissage", 0.5, 0.35, 0.03)
		dossier.Parent = workspace
		local fin = cf * CFrame.new(0, 0.03, -longueur / 2)
		TweenService:Create(remplissage, TweenInfo.new(duree, Enum.EasingStyle.Linear), { Size = Vector3.new(largeur, 0.2, longueur), CFrame = fin }):Play()
		return dossier, cf
	end
	-- les joueurs touchés sont projetés et sonnés 2 secondes (ils ne peuvent plus frapper)
	local function toucher(test, centreCoup)
		if combat ~= c then
			return
		end
		for _, joueur in Players:GetPlayers() do
			local perso = joueur.Character
			local racine = perso and perso:FindFirstChild("HumanoidRootPart")
			if racine and dansArene(racine.Position) and not dansAbri(racine.Position) and test(racine.Position) then
				c.sonne[joueur] = os.clock() + 2
				local ecart = Vector3.new(racine.Position.X - centreCoup.X, 0, racine.Position.Z - centreCoup.Z)
				evCoup:FireClient(joueur, ecart.Magnitude > 0.1 and ecart.Unit or Vector3.new(1, 0, 0))
			end
		end
	end
	local function joueursProches(distance)
		local liste = {}
		for _, joueur in Players:GetPlayers() do
			local perso = joueur.Character
			local racine = perso and perso:FindFirstChild("HumanoidRootPart")
			if racine and (racine.Position - c.cf.Position).Magnitude < distance and dansArene(racine.Position) and not dansAbri(racine.Position) then
				table.insert(liste, racine.Position)
			end
		end
		return liste
	end
	local ATTAQUES = {}
	-- frappe au sol : grand cercle autour du boss
	ATTAQUES.frappe = function()
		local rayon = choix.forme == "slime" and 36 or 30
		local duree = 1.5
		local zone = zoneCercle(c.cf.Position, rayon, duree)
		local debutSaut = os.clock()
		-- il s'accroupit, monte doucement... puis retombe d'un coup
		evEffet:FireAllClients("envol", c.cf.Position, choix.couleur, duree)
		while os.clock() - debutSaut < duree do
			local t = (os.clock() - debutSaut) / duree
			if t < 0.15 then
				c.saut = -t / 0.15 * 1.5
			elseif t < 0.8 then
				local m = (t - 0.15) / 0.65
				c.saut = -1.5 + (1 - (1 - m) * (1 - m)) * 13.5
			else
				local d = (t - 0.8) / 0.2
				c.saut = 12 * (1 - d * d)
			end
			task.wait()
		end
		c.saut = 0
		zone:Destroy()
		evEffet:FireAllClients("seisme", c.cf.Position, rayon, choix.couleur)
		Sons.jouerSur(modele.PrimaryPart, "GrosTirage", 0.8)
		toucher(function(p)
			return Vector3.new(p.X - c.cf.Position.X, 0, p.Z - c.cf.Position.Z).Magnitude < rayon
		end, c.cf.Position)
	end
	-- pluie : des cercles sous les joueurs, puis des cristaux (ou de la gelée) tombent du ciel
	ATTAQUES.pluie = function()
		local cibles = joueursProches(130)
		for _ = 1, 4 do
			local a = math.random() * math.pi * 2
			table.insert(cibles, c.cf.Position + Vector3.new(math.cos(a), 0, math.sin(a)) * math.random(15, 45))
		end
		local zones = {}
		local points = {}
		for i, p in cibles do
			if i > 12 then
				break
			end
			local sol = Vector3.new(p.X, SOL_Y, p.Z)
			table.insert(zones, { zoneCercle(sol, 8, 1.3), sol })
			table.insert(points, sol)
		end
		-- les cristaux (ou la gelée) sont dessinés par chaque joueur : ils tombent du ciel pile à la fin du compte à rebours
		evEffet:FireAllClients("pluie", points, choix.couleur, 1.3, choix.forme)
		Sons.jouerSur(modele.PrimaryPart, "Meteorite", 1.2)
		task.wait(1.3)
		for _, z in zones do
			z[1]:Destroy()
			local centre = z[2]
			toucher(function(p)
				return Vector3.new(p.X - centre.X, 0, p.Z - centre.Z).Magnitude < 8
			end, centre)
		end
		Sons.jouerSur(modele.PrimaryPart, "Impact", 0.8)
	end
	-- rayon : une longue bande rouge vers un joueur, puis un laser qui la traverse
	ATTAQUES.rayon = function()
		local cibles = joueursProches(110)
		local cible = cibles[math.random(1, math.max(1, #cibles))] or (c.cf.Position + c.cf.LookVector * 40)
		local direction = Vector3.new(cible.X - c.cf.Position.X, 0, cible.Z - c.cf.Position.Z)
		direction = direction.Magnitude > 0.1 and direction.Unit or c.cf.LookVector
		c.tourne = 0
		local largeur, longueur = 10, 90
		-- le laser s'arrête au bord du sol de combat (il ne traverse plus toute la carte)
		local depart = Vector3.new(c.cf.Position.X - BOSS.position.X, 0, c.cf.Position.Z - BOSS.position.Z)
		local b = depart:Dot(direction)
		local reste = b * b - (depart:Dot(depart) - RAYON_ARENE * RAYON_ARENE)
		if reste > 0 then
			longueur = math.clamp(-b + math.sqrt(reste), 20, 90)
		end
		local zone, cf = zoneRectangle(c.cf.Position, direction, largeur, longueur, 1.3)
		evEffet:FireAllClients("charge", modele, choix.couleur, 1.3)
		task.wait(1.3)
		zone:Destroy()
		evEffet:FireAllClients("laser", modele, cf, longueur, largeur, choix.couleur)
		Sons.jouerSur(modele.PrimaryPart, "Fusion", 1.2)
		toucher(function(p)
			local local_ = cf:PointToObjectSpace(Vector3.new(p.X, cf.Position.Y, p.Z))
			return math.abs(local_.X) < largeur / 2 and local_.Z < 0 and local_.Z > -longueur
		end, c.cf.Position)
	end
	-- anneau : tout près du boss on est à l'abri, plus loin ça tape
	ATTAQUES.anneau = function()
		local interieur, exterieur = 20, 50
		local dossier = Instance.new("Model")
		dossier.Name = "ZoneDanger"
		-- un VRAI anneau lisse : un disque dont on a découpé le centre (plus de triangles collés les uns aux autres)
		local centreSol = CFrame.new(c.cf.Position.X, SOL_Y + 0.28, c.cf.Position.Z) * CFrame.Angles(0, 0, math.rad(90))
		local anneauLisse = anneauDecoupe(interieur, exterieur)
		if anneauLisse then
			anneauLisse.CFrame = centreSol
			anneauLisse.Parent = dossier
		else
			-- secours (découpe impossible) : disque rouge + disque « à l'abri » clair au milieu
			local function disque(d, couleur, transparence, y)
				local p = Instance.new("Part")
				p.Shape = Enum.PartType.Cylinder
				p.Anchored = true
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
				p.CastShadow = false
				p.Material = Enum.Material.Neon
				p.Color = couleur
				p.Transparency = transparence
				p.Size = Vector3.new(0.2, d, d)
				p.CFrame = centreSol + Vector3.new(0, y, 0)
				p.Parent = dossier
			end
			disque(exterieur * 2, ROUGE, 0.5, 0)
			disque(interieur * 2, Color3.fromRGB(120, 255, 170), 0.55, 0.05)
		end
		-- liserés fins (bord intérieur et extérieur) pour un contour net
		for _, r in { interieur, exterieur } do
			local bordLisse = anneauDecoupe(r - 0.6, r + 0.6)
			if bordLisse then
				bordLisse.Color = Color3.fromRGB(255, 200, 200)
				bordLisse.Transparency = 0.15
				bordLisse.CFrame = centreSol + Vector3.new(0, 0.04, 0)
				bordLisse.Name = "Bord"
				bordLisse.Parent = dossier
			end
		end
		dossier.Parent = workspace
		local debutZone = os.clock()
		while os.clock() - debutZone < 1.7 do
			-- la zone clignote de plus en plus vite
			local t = os.clock() - debutZone
			for _, p in dossier:GetChildren() do
				if p.Name ~= "Bord" then
					p.Transparency = 0.4 + math.abs(math.sin(t * (4 + t * 6))) * 0.35
				end
			end
			task.wait()
		end
		dossier:Destroy()
		evEffet:FireAllClients("onde", c.cf.Position, interieur, exterieur, choix.couleur)
		Sons.jouerSur(modele.PrimaryPart, "Impact", 0.6)
		toucher(function(p)
			local d = Vector3.new(p.X - c.cf.Position.X, 0, p.Z - c.cf.Position.Z).Magnitude
			return d > interieur and d < exterieur
		end, c.cf.Position)
	end
	local LISTE = {
		golem = { "frappe", "pluie", "anneau", "frappe" },
		araignee = { "rayon", "pluie", "rayon", "frappe" },
		slime = { "frappe", "pluie", "anneau" },
	}
	task.spawn(function()
		task.wait(3)
		while combat == c do
			local liste = LISTE[choix.forme] or LISTE.golem
			local nomAttaque = liste[math.random(1, #liste)]
			modele:SetAttribute("Etat", nomAttaque)
			modele:SetAttribute("EtatDebut", workspace:GetServerTimeNow())
			-- un bruitage pour chaque attaque (rugissement, puis le coup)
			Sons.jouerSur(modele.PrimaryPart, "BossRugit", 0.9 + math.random() * 0.2)
			evEffet:FireAllClients("rugit", modele, choix.couleur)
			Sons.jouerSur(modele.PrimaryPart, nomAttaque == "frappe" and "BossFrappe" or (nomAttaque == "anneau" and "BossOnde" or "BossTir"))
			local ok, erreur = pcall(ATTAQUES[nomAttaque])
			modele:SetAttribute("Etat", "marche")
			modele:SetAttribute("EtatDebut", workspace:GetServerTimeNow())
			if not ok then
				warn("Attaque du boss :", erreur)
			end
			-- plus le boss est blessé, plus il attaque vite
			local vie = c.pv / c.pvMax
			task.wait(2 + vie * 2.5 + math.random())
		end
	end)
end

-- Horloge des boss + annonce 1 minute avant
task.spawn(function()
	local annonce = false
	while true do
		task.wait(1)
		if not combat then
			local reste = etat:GetAttribute("Prochain") - workspace:GetServerTimeNow()
			if reste <= 60 and not annonce then
				annonce = true
				evChat:FireAllClients("[Boss] A boss arrives in the arena in 1 minute! Take the ARENA portal in the plaza.", true)
			end
			if reste <= 0 then
				annonce = false
				task.spawn(lancerCombat)
				task.wait(2)
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(joueur)
	if combat then
		combat.dernierCoup[joueur] = nil
	end
end)

-- Panneau admin : lancer un boss tout de suite, l'arrêter, ou le mettre presque mort (pour tester la fin)
local adminBoss = Instance.new("BindableEvent")
adminBoss.Name = "AdminBoss"
adminBoss.Parent = game:GetService("ServerStorage")
adminBoss.Event:Connect(function(action, valeur)
	if action == "lancer" then
		if not combat then
			typeForce = tonumber(valeur)
			etat:SetAttribute("Prochain", workspace:GetServerTimeNow())
		end
	elseif action == "arreter" then
		terminerCombat(false)
	elseif action == "presque" and combat then
		combat.pv = math.min(combat.pv, 30)
		etat:SetAttribute("PV", combat.pv)
	end
end)


-- anneau lisse (disque moins son centre, découpé une seule fois par taille puis copié)
local anneauxDecoupes = {}
anneauDecoupe = function(interieur, exterieur)
	local cle = interieur .. ":" .. exterieur
	local modeleAnneau = anneauxDecoupes[cle]
	if modeleAnneau == nil then
		local ok, resultat = pcall(function()
			local dehors = Instance.new("Part")
			dehors.Shape = Enum.PartType.Cylinder
			dehors.Size = Vector3.new(0.2, exterieur * 2, exterieur * 2)
			dehors.Anchored = true
			dehors.CFrame = CFrame.new(0, -500, 0)
			local dedans = Instance.new("Part")
			dedans.Shape = Enum.PartType.Cylinder
			dedans.Size = Vector3.new(1, interieur * 2, interieur * 2)
			dedans.Anchored = true
			dedans.CFrame = dehors.CFrame
			dehors.Parent = workspace
			dedans.Parent = workspace
			local union = dehors:SubtractAsync({ dedans }, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Precise)
			dehors:Destroy()
			dedans:Destroy()
			return union
		end)
		modeleAnneau = ok and resultat or false
		if modeleAnneau then
			modeleAnneau.UsePartColor = true
			modeleAnneau.Material = Enum.Material.Neon
			modeleAnneau.Color = Color3.fromRGB(255, 40, 40)
			modeleAnneau.Transparency = 0.5
			modeleAnneau.Anchored = true
			modeleAnneau.CanCollide = false
			modeleAnneau.CanQuery = false
			modeleAnneau.CanTouch = false
			modeleAnneau.CastShadow = false
			modeleAnneau.Name = "Anneau"
		else
			warn("[Boss] découpe de l'anneau impossible : " .. tostring(resultat))
		end
		anneauxDecoupes[cle] = modeleAnneau
	end
	return modeleAnneau and modeleAnneau:Clone() or nil
end

-- ===== Armes =====
-- Le joueur tient toujours sa meilleure arme. Clic avec l'arme près du boss = gros coup.
local evAcheterArme = evenement("AcheterArme")
-- clic avec une arme en main (en plus de « Activated », qui ne marche pas avec tous les outils)
local actionsArmes = {}
local evFrapper = evenement("FrapperArme")
-- le joueur dit ce qu'il a visé ; le serveur vérifie que c'est bien le boss, qu'il existe encore et qu'il est à portée
local PORTEE_ARME = 18
touchePossible = function(joueur, cible)
	local c = combat
	if not (c and c.modele and c.modele.Parent and c.pv > 0) then
		return false
	end
	if typeof(cible) ~= "Instance" or not cible:IsA("BasePart") or not cible:IsDescendantOf(c.modele) then
		return false
	end
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	if not racine then
		return false
	end
	-- distance jusqu'à la surface de la pièce touchée (pas jusqu'à son centre : le boss est grand)
	local relatif = cible.CFrame:PointToObjectSpace(racine.Position)
	local demi = cible.Size / 2
	local proche = Vector3.new(math.clamp(relatif.X, -demi.X, demi.X), math.clamp(relatif.Y, -demi.Y, demi.Y), math.clamp(relatif.Z, -demi.Z, demi.Z))
	return (relatif - proche).Magnitude <= PORTEE_ARME
end
evFrapper.OnServerEvent:Connect(function(joueur, cible)
	local perso = joueur.Character
	local outil = perso and perso:FindFirstChildOfClass("Tool")
	local action = outil and outil:GetAttribute("Arme") and actionsArmes[outil]
	if action then
		action(cible)
	end
end)
local evNotif = remotes:WaitForChild("Notification")

local function piece(outil, nom, taille, cf, couleur, matiere, poignee, forme)
	local p = Instance.new("Part")
	p.Name = nom
	p.Size = taille
	p.Color = couleur
	p.Material = matiere
	p.CanCollide = false
	p.Massless = true
	p.CastShadow = false
	if forme then
		p.Shape = forme
	end
	p.CFrame = poignee and (poignee.CFrame * cf) or cf
	if poignee then
		local soudure = Instance.new("WeldConstraint")
		soudure.Part0 = poignee
		soudure.Part1 = p
		soudure.Parent = p
	end
	p.Parent = outil
	return p
end

-- Les armes sont tenues lame vers le haut ; l'animation des coups est faite chez chaque joueur
-- (Armes.client) : à chaque clic, le serveur augmente l'attribut « Coup » de l'outil.
local OR_ARME = Color3.fromRGB(230, 185, 80)
local CUIR = Color3.fromRGB(80, 50, 35)
local function creerArmeMaison(joueur, numero)
	local arme = Config.ARMES[numero] or Config.ARMES[1]
	local outil = Instance.new("Tool")
	outil.Name = arme.nom
	outil.CanBeDropped = false
	outil.ToolTip = arme.degats .. " damage per hit on the boss"
	outil:SetAttribute("Arme", numero)
	outil:SetAttribute("Coup", 0)
	-- la poignée (Handle) : cuir enroulé avec des bagues
	local manche = piece(outil, "Handle", Vector3.new(0.34, 1.6, 0.34), CFrame.new(), CUIR, Enum.Material.Fabric)
	for k = -1, 1 do
		piece(outil, "Bague", Vector3.new(0.4, 0.1, 0.4), CFrame.new(0, k * 0.5, 0), CUIR:Lerp(Color3.new(0, 0, 0), 0.3), Enum.Material.Fabric, manche)
	end
	local lumineux = numero >= 6
	local matiere = lumineux and Enum.Material.Neon or Enum.Material.Metal
	local tranchant = arme.couleur:Lerp(Color3.new(1, 1, 1), 0.35)
	local bas, haut = 1, 4 -- début et bout de la partie qui frappe (pour la traînée)
	if arme.forme == "epee" then
		local bois = numero == 2
		local m = bois and Enum.Material.Wood or matiere
		-- garde avec deux bouts recourbés, pommeau, lame avec arête centrale et pointe
		piece(outil, "Garde", Vector3.new(1.7, 0.26, 0.42), CFrame.new(0, 0.9, 0), OR_ARME, Enum.Material.Metal, manche)
		for _, x in { -1, 1 } do
			piece(outil, "BoutGarde", Vector3.new(0.3, 0.3, 0.46), CFrame.new(x * 0.9, 1.0, 0) * CFrame.Angles(0, 0, x * math.rad(30)), OR_ARME, Enum.Material.Metal, manche)
		end
		piece(outil, "Gemme", Vector3.new(0.22, 0.22, 0.48), CFrame.new(0, 0.9, 0) * CFrame.Angles(0, 0, math.rad(45)), lumineux and arme.couleur or Color3.fromRGB(200, 40, 60),
			Enum.Material.Neon, manche)
		piece(outil, "Pommeau", Vector3.new(0.42, 0.42, 0.42), CFrame.new(0, -0.95, 0), OR_ARME, Enum.Material.Metal, manche, Enum.PartType.Ball)
		piece(outil, "Lame", Vector3.new(0.42, 3.4, 0.1), CFrame.new(0, 2.75, 0), arme.couleur, m, manche)
		for _, x in { -1, 1 } do
			piece(outil, "Fil", Vector3.new(0.08, 3.3, 0.06), CFrame.new(x * 0.23, 2.75, 0), bois and arme.couleur:Lerp(Color3.new(0, 0, 0), 0.15) or tranchant, m, manche)
		end
		piece(outil, "Arete", Vector3.new(0.08, 3, 0.14), CFrame.new(0, 2.6, 0), arme.couleur:Lerp(Color3.new(0, 0, 0), 0.2), m, manche)
		piece(outil, "Pointe", Vector3.new(0.32, 0.32, 0.1), CFrame.new(0, 4.45, 0) * CFrame.Angles(0, 0, math.rad(45)), arme.couleur, m, manche)
		bas, haut = 1.1, 4.5
	elseif arme.forme == "hache" then
		piece(outil, "Manche2", Vector3.new(0.3, 2.6, 0.3), CFrame.new(0, 2.1, 0), Color3.fromRGB(110, 70, 40), Enum.Material.Wood, manche)
		piece(outil, "Fer", Vector3.new(0.18, 1.6, 1.3), CFrame.new(0, 3.1, 0.75), arme.couleur, matiere, manche)
		piece(outil, "Tranchant", Vector3.new(0.12, 1.9, 0.25), CFrame.new(0, 3.1, 1.45), tranchant, matiere, manche)
		piece(outil, "Contre", Vector3.new(0.22, 0.7, 0.55), CFrame.new(0, 3.1, -0.4), arme.couleur:Lerp(Color3.new(0, 0, 0), 0.2), matiere, manche)
		piece(outil, "Bout", Vector3.new(0.4, 0.4, 0.4), CFrame.new(0, 3.5, 0), OR_ARME, Enum.Material.Metal, manche, Enum.PartType.Ball)
		bas, haut = 2.2, 3.9
	elseif arme.forme == "marteau" then
		piece(outil, "Manche2", Vector3.new(0.32, 2.6, 0.32), CFrame.new(0, 2.1, 0), Color3.fromRGB(110, 70, 40), Enum.Material.Wood, manche)
		piece(outil, "Tete", Vector3.new(1.3, 1.3, 2.4), CFrame.new(0, 3.7, 0), arme.couleur:Lerp(Color3.new(0, 0, 0), 0.35), Enum.Material.Slate, manche)
		for _, z in { -1.25, 1.25 } do
			piece(outil, "Face", Vector3.new(1.4, 1.4, 0.2), CFrame.new(0, 3.7, z), OR_ARME, Enum.Material.Metal, manche)
		end
		piece(outil, "Rune", Vector3.new(1.36, 0.3, 2.46), CFrame.new(0, 3.7, 0), arme.couleur, Enum.Material.Neon, manche)
		bas, haut = 3, 4.4
	else
		piece(outil, "Manche2", Vector3.new(0.3, 3.6, 0.3), CFrame.new(0, 2.6, 0), Color3.fromRGB(40, 30, 50), Enum.Material.Wood, manche)
		piece(outil, "Lame", Vector3.new(0.12, 0.6, 3.2), CFrame.new(0, 4.3, 1.4) * CFrame.Angles(math.rad(-15), 0, 0), arme.couleur:Lerp(Color3.fromRGB(180, 120, 255), 0.4),
			Enum.Material.Neon, manche)
		piece(outil, "Fil", Vector3.new(0.08, 0.2, 3.1), CFrame.new(0, 4.0, 1.4) * CFrame.Angles(math.rad(-15), 0, 0), Color3.fromRGB(230, 210, 255), Enum.Material.Neon, manche)
		bas, haut = 3.6, 4.6
	end
	if lumineux then
		local lueur = Instance.new("PointLight")
		lueur.Color = arme.couleur
		lueur.Range = 8
		lueur.Brightness = 1
		lueur.Parent = manche
	end
	-- traînée lumineuse pendant les coups (allumée par l'animation)
	local a0 = Instance.new("Attachment")
	a0.Name = "TraineeBas"
	a0.Position = Vector3.new(0, bas, 0)
	a0.Parent = manche
	local a1 = Instance.new("Attachment")
	a1.Name = "TraineeHaut"
	a1.Position = Vector3.new(0, haut, 0)
	a1.Parent = manche
	local trainee = Instance.new("Trail")
	trainee.Name = "Trainee"
	trainee.Attachment0 = a0
	trainee.Attachment1 = a1
	trainee.Lifetime = 0.16
	trainee.LightEmission = 0.6
	trainee.Color = ColorSequence.new(Color3.new(1, 1, 1), arme.couleur:Lerp(Color3.new(1, 1, 1), 0.3))
	trainee.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	trainee.FaceCamera = false
	trainee.Enabled = false
	trainee.Parent = manche
	-- tenue : lame vers le haut quand le bras est devant (l'attache de la main de Roblox est déjà tournée de -90°,
	-- donc sans rotation ici la lame pointe vers le haut ; l'ancienne rotation la faisait pointer vers l'arrière)
	outil.Grip = CFrame.new(0, -0.4, 0)
	local dernier = 0
	local function coup(cible)
		local maintenant = os.clock()
		if maintenant - dernier < 0.34 then
			return
		end
		dernier = maintenant
		outil:SetAttribute("Coup", (outil:GetAttribute("Coup") or 0) + 1)
		Sons.jouerSur(manche, "Epee")
		-- dégâts seulement si on a vraiment visé le boss, et qu'on est assez près de lui
		if combat and combat.frapper and touchePossible(joueur, cible) then
			combat.frapper(joueur, true)
		end
	end
	actionsArmes[outil] = coup
	outil.Destroying:Connect(function()
		actionsArmes[outil] = nil
	end)
	return outil
end

-- ===== Armes du Creator Store =====
-- Le pack d'armes est cherché une seule fois : d'abord un modèle « PackArmes » inséré depuis la Boîte à outils
-- (dans ServerStorage ou Workspace), sinon chargé directement. Sinon, on garde les armes fabriquées par le jeu.
local AssetService = game:GetService("AssetService")
local packArmes, packEssaye = nil, false
local function outilDuPack(nom)
	if not nom then
		return nil
	end
	if not packEssaye then
		packEssaye = true
		-- 1) le pack inséré à la main depuis la Boîte à outils (renommé « PackArmes », dans ServerStorage ou Workspace)
		local insere = game:GetService("ServerStorage"):FindFirstChild("PackArmes") or workspace:FindFirstChild("PackArmes")
		if insere then
			insere.Parent = game:GetService("ServerStorage")
		end
		-- 2) sinon, chargement direct depuis le Creator Store
		local ok, resultat = true, insere
		if not insere then
			ok, resultat = pcall(function()
				return AssetService:LoadAssetAsync(Config.PACK_ARMES)
			end)
		end
		if ok and resultat then
			-- par sécurité, aucun script venu de l'extérieur
			for _, d in resultat:GetDescendants() do
				if d:IsA("LuaSourceContainer") then
					d:Destroy()
				end
			end
			packArmes = resultat
		else
			warn("Pack d'armes non trouvé : insère-le depuis la Boîte à outils et renomme-le PackArmes.", resultat)
		end
	end
	if not packArmes then
		return nil
	end
	local cherche = string.lower(nom)
	local trouve = nil
	for _, d in packArmes:GetDescendants() do
		if d:IsA("Tool") and string.lower(d.Name) == cherche then
			trouve = d
			break
		end
	end
	if not trouve then
		for _, d in packArmes:GetDescendants() do
			if d:IsA("Tool") and string.find(string.lower(d.Name), cherche, 1, true) then
				trouve = d
				break
			end
		end
	end
	return trouve and trouve:Clone() or nil
end

-- ===== Ton pack « Sword » : de NOUVELLES armes, jugées et classées =====
-- Chaque épée de ton pack (un dossier ou modèle avec « sword » dans le nom, dans ServerStorage ou Workspace)
-- devient une arme EN PLUS. Chaque arme (celles du pack de 22 et les tiennes) reçoit une note de beauté
-- (nombre de pièces, couleurs, néon, textures, effets, taille, mots comme « dragon » ou « void ») et les tiennes
-- sont glissées dans la liste à la place qui va avec leur note : une épée simple arrive tôt, une épée
-- magnifique arrive tout en haut. Ensuite dégâts (3 au début) et prix sont recalculés en douceur pour toute
-- la liste. La liste finale est envoyée à tout le monde (ReplicatedStorage/ListeArmes) et écrite dans Output.
-- Les armes sont sauvegardées par leur nom : rien n'est perdu quand la liste change.
local OUTILS_SOURCE = {} -- [clé « source » d'une arme] = outil modèle de ton pack
local function noterArme(outil)
	local parts, couleurs, nbCouleurs, neon, verre, texture, effets = 0, {}, 0, 0, 0, 0, 0
	for _, d in outil:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.95 then
			parts += 1
			local c = d.Color
			local cle = math.floor(c.R * 6) .. "," .. math.floor(c.G * 6) .. "," .. math.floor(c.B * 6)
			if not couleurs[cle] then
				couleurs[cle] = true
				nbCouleurs += 1
			end
			if d.Material == Enum.Material.Neon then
				neon += 1
			elseif d.Material == Enum.Material.Glass or d.Material == Enum.Material.ForceField then
				verre += 1
			end
			if d:IsA("MeshPart") and d.TextureID ~= "" then
				texture += 1
			end
		elseif d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Fire") or d:IsA("Sparkles") or d:IsA("Light") then
			effets += 1
		elseif d:IsA("SurfaceAppearance") then
			texture += 1
		end
	end
	local taille = 0
	pcall(function()
		local _, t = outil:GetBoundingBox()
		taille = math.max(t.X, t.Y, t.Z)
	end)
	local note = math.log(1 + parts) * 5 + math.min(nbCouleurs, 10) * 1.4 + (neon > 0 and 7 or 0) + (verre > 0 and 3 or 0)
		+ (texture > 0 and 3 or 0) + math.min(effets, 6) * 2 + math.clamp(taille - 3, 0, 4)
	local n = string.lower(outil.Name)
	local bonus = 0
	for _, mot in { "divine", "celest", "galax", "cosmic", "void", "dragon", "demon", "angel", "god", "legend", "ultimate", "rainbow", "infinity", "eternal" } do
		if n:find(mot, 1, true) then
			bonus += 12
		end
	end
	for _, mot in { "crystal", "diamond", "fire", "flame", "ice", "frost", "shadow", "dark", "light", "thunder", "storm", "blood", "king", "royal", "magic", "gold", "emerald", "ruby", "sapphire", "plasma" } do
		if n:find(mot, 1, true) then
			bonus += 6
		end
	end
	note += math.min(bonus, 24)
	if bonus == 0 then
		for _, mot in { "wood", "stick", "rusty", "basic", "training", "stone", "old", "iron" } do
			if n:find(mot, 1, true) then
				note -= 6
				break
			end
		end
	end
	return math.floor(note * 10 + 0.5) / 10
end
local function couleurOutil(outil)
	local r, g, b, total = 0, 0, 0, 0
	for _, d in outil:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.9 then
			local v = d.Size.X * d.Size.Y * d.Size.Z
			r += d.Color.R * v
			g += d.Color.G * v
			b += d.Color.B * v
			total += v
		end
	end
	return total > 0 and Color3.new(r / total, g / total, b / total) or Color3.new(0.7, 0.7, 0.7)
end
-- les épées d'un pack qui ne sont pas des outils : chaque modèle (ou pièce 3D) du pack, un par un
local function objetsArme(pack)
	local liste = {}
	local function parcourir(conteneur, profondeur)
		local enfants = {}
		for _, e in conteneur:GetChildren() do
			if e:IsA("BasePart") or ((e:IsA("Model") or e:IsA("Folder")) and e:FindFirstChildWhichIsA("BasePart", true)) then
				table.insert(enfants, e)
			end
		end
		for _, e in enfants do
			if e:IsA("Folder") or (e:IsA("Model") and #enfants == 1 and profondeur < 4 and e:FindFirstChildWhichIsA("Model")) then
				parcourir(e, profondeur + 1) -- dossier, ou simple emballage autour d'autres modèles
			elseif e:IsA("Model") or e:IsA("MeshPart") or e:IsA("UnionOperation") or (e:IsA("BasePart") and e:FindFirstChildWhichIsA("DataModelMesh")) then
				table.insert(liste, e)
			end
		end
	end
	if pack:IsA("BasePart") then
		table.insert(liste, pack)
	else
		parcourir(pack, 0)
	end
	return liste
end

-- armes dont la grosse pièce est la TÊTE, au bout opposé à la main (hache, marteau, lance...) :
-- pour elles, la pièce large n'est pas une garde, on tient à l'autre bout
local MOTS_TETE = { "axe", "hammer", "mace", "club", "spear", "halberd", "staff", "trident", "scythe", "naginata", "yari", "pick", "maul", "flail",
	"glaive", "lance", "pike", "polearm", "rake", "shovel" }
local function aTeteAuBout(nom)
	nom = string.lower(nom)
	for _, mot in MOTS_TETE do
		if nom:find(mot, 1, true) then
			return true
		end
	end
	return false
end

-- sens d'une épée : renvoie l'axe qui va de la poignée vers la pointe, et où la main tient le long de cet axe
-- (depuis le centre de la boîte). pivot = point de prise venu du fichier 3D (les packs low poly le mettent à la poignée), ou nil.
local function sensEpee(pieces, boite, L, axe, pivot, teteAuBout)
	local finPoignee = -(L / 2 - L * 0.12) -- prise par défaut : à 12 % de la longueur depuis le bout de la poignée
	-- 1) le point de prise du fichier 3D, s'il est bien d'un côté de l'arme (pas au centre, pas en dehors)
	if pivot then
		local d = pivot - boite.Position
		local le_long = d:Dot(axe)
		if d.Magnitude < L * 0.6 and math.abs(le_long) > L * 0.14 then
			if le_long > 0 then
				axe = -axe -- la poignée est du côté « + » : la pointe part vers « - »
			end
			return axe, math.clamp(-math.abs(le_long), -L / 2 + L * 0.08, -L / 2 + L * 0.35)
		end
	end
	-- 2) la pièce large et courte : garde d'une épée (près de la main) ou tête d'une hache (loin de la main)
	local garde, largeurGarde = nil, 0
	for _, p in pieces do
		local a = p.CFrame:VectorToObjectSpace(axe)
		local long = math.abs(a.X) * p.Size.X + math.abs(a.Y) * p.Size.Y + math.abs(a.Z) * p.Size.Z
		local large = math.max(p.Size.X * (1 - math.abs(a.X)), p.Size.Y * (1 - math.abs(a.Y)), p.Size.Z * (1 - math.abs(a.Z)))
		if long < L * 0.4 and large > largeurGarde then
			garde, largeurGarde = p, large
		end
	end
	local positionGarde = garde and (garde.Position - boite.Position):Dot(axe) or nil
	if positionGarde and math.abs(positionGarde) > L * 0.08 then
		if teteAuBout then
			-- c'est la tête : la pointe va de son côté, on tient à l'autre bout
			if positionGarde < 0 then
				axe = -axe
			end
			return axe, finPoignee
		end
		if positionGarde > 0 then
			axe = -axe -- la garde est du côté « + » : la lame part vers « - »
			positionGarde = -positionGarde
		end
		return axe, (positionGarde + (-L / 2)) / 2 -- entre la garde et le bout de la poignée
	end
	-- 3) une seule pièce (ou garde au milieu) : la plupart des armes sont modelées pointe vers le haut
	if axe:Dot(boite.UpVector) < -0.5 or (math.abs(axe:Dot(boite.UpVector)) > 0.5 and axe.Y < 0) then
		axe = -axe
	end
	return axe, finPoignee
end

-- transforme un modèle 3D d'épée en outil qu'on tient en main : taille ramenée à environ 4,5 de long,
-- une poignée invisible (Handle) placée côté garde, la lame vers le haut, toutes les pièces soudées à la poignée
local function enOutil(objet)
	local ok, outil = pcall(function()
		local modele = Instance.new("Model")
		local copie = objet:Clone()
		copie.Parent = modele
		for _, d in modele:GetDescendants() do
			if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("Tool") or d:IsA("Humanoid") then
				d:Destroy()
			end
		end
		local _, taille = modele:GetBoundingBox()
		local longueur = math.max(taille.X, taille.Y, taille.Z)
		if longueur < 0.05 then
			return nil
		end
		-- point de prise du fichier 3D, gardé en proportion de la boîte (il suit la mise à l'échelle)
		local boite0 = modele:GetBoundingBox()
		local pivotRelatif = boite0:PointToObjectSpace(copie:GetPivot().Position) / longueur
		modele:ScaleTo(modele:GetScale() * 4.5 / longueur)
		local boite, t = modele:GetBoundingBox()
		-- axe le plus long = axe de l'épée
		local axe
		if t.X >= t.Y and t.X >= t.Z then
			axe = boite.RightVector
		elseif t.Y >= t.Z then
			axe = boite.UpVector
		else
			axe = boite.LookVector
		end
		local L = math.max(t.X, t.Y, t.Z)
		local pieces = {}
		for _, d in modele:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(pieces, d)
			end
		end
		if #pieces == 0 then
			return nil
		end
		local pivot = boite:PointToWorldSpace(pivotRelatif * L)
		local depuisCentre
		axe, depuisCentre = sensEpee(pieces, boite, L, axe, pivot, aTeteAuBout(objet.Name))
		local prise = boite.Position + axe * depuisCentre
		local cote = math.abs(axe:Dot(Vector3.yAxis)) < 0.9 and Vector3.yAxis or Vector3.xAxis
		local droite = axe:Cross(cote).Unit
		local repereMain = CFrame.fromMatrix(prise, droite, axe)
		local outil = Instance.new("Tool")
		outil.Name = objet.Name
		local manche = Instance.new("Part")
		manche.Name = "Handle"
		manche.Size = Vector3.new(0.4, 0.8, 0.4)
		manche.Transparency = 1
		manche.CanCollide = false
		manche.CFrame = repereMain
		manche.Parent = outil
		for _, p in pieces do
			p.Anchored = false
			p.CanCollide = false
			local soudure = Instance.new("Weld")
			soudure.Part0 = manche
			soudure.Part1 = p
			soudure.C0 = repereMain:Inverse() * p.CFrame
			soudure.Parent = manche
		end
		-- toutes les pièces directement dans l'outil (l'armurerie et les aperçus ne prennent que celles-là)
		for _, p in pieces do
			p.Parent = outil
		end
		modele:Destroy()
		outil.Grip = CFrame.new()
		return outil
	end)
	if ok and outil then
		return outil
	end
	return nil
end

local Noms = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Noms"))
-- noms des armes des packs low poly (« Meshes/weps2_SM_Wep_Goblin_Shiv_Stone_01 ») : on garde les vrais mots
-- et on met le type d'arme à la fin -> « Goblin Stone Shiv » (avant : « Stone III », « Wood », « Metal »...)
local TYPES_ARMES = { "greatsword", "straightsword", "sword", "greataxe", "handaxe", "axe", "hammer", "mace", "spear", "halberd", "staff", "club",
	"machete", "shiv", "dagger", "naginata", "ninjato", "katana", "odachi", "tanto", "kunai", "shuriken", "sai", "tonfa", "yari", "cutlass", "scythe",
	"blade", "saber", "trident", "spikes" }
local MOTS_VIDES = { meshes = true, weps = true, weps1 = true, weps2 = true, weapons = true, sm = true, wep = true, props = true }
local function nomArmeLowPoly(nom)
	local texte = nom:gsub("^Meshes/", ""):gsub("(%l)(%u)", "%1 %2"):gsub("[_%-/]+", " ")
	local mots, typeArme = {}, nil
	for mot in texte:gmatch("%S+") do
		local m = string.lower(mot)
		if not MOTS_VIDES[m] and not m:match("^%d+$") then
			local estType = false
			if not typeArme then
				for _, t in TYPES_ARMES do
					if m == t then
						estType = true
						break
					end
				end
			end
			if estType then
				typeArme = string.upper(m:sub(1, 1)) .. m:sub(2)
			else
				table.insert(mots, string.upper(m:sub(1, 1)) .. m:sub(2))
			end
		end
	end
	if typeArme then
		table.insert(mots, typeArme)
	end
	return #mots > 0 and table.concat(mots, " ") or nil
end
local function nomPropre(nom)
	if nom:find("SM_Wep", 1, true) then
		local lowPoly = nomArmeLowPoly(nom)
		if lowPoly then
			return lowPoly
		end
	end
	local anglais = Noms.anglais(nom)
	if anglais and anglais ~= "" then
		return (anglais:gsub("^%l", string.upper))
	end
	nom = nom:gsub("[_%-]+", " "):gsub("%s*%d+$", ""):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
	if nom == "" then
		nom = "Sword"
	end
	return (nom:gsub("^%l", string.upper))
end
do
	local HttpService = game:GetService("HttpService")
	local base = table.clone(Config.ARMES)
	local liste = {}
	local ok, erreur = pcall(function()
		-- 1) les épées de ton pack
		local outilsSword, vus = {}, {}
		local MOTS_EPEE = { "sword", "epee", "épée", "blade", "katana", "saber", "sabre", "weapon" }
		local PAS_UN_PACK = { packarmes = true, apercuarmes = true, listearmes = true }
		for _, lieu in { game:GetService("ServerStorage"), workspace } do
			for _, enfant in lieu:GetChildren() do
				local n = string.lower(enfant.Name)
				local estPack = false
				for _, mot in MOTS_EPEE do
					if n:find(mot, 1, true) then
						estPack = true
					end
				end
				if estPack and not PAS_UN_PACK[n] and not enfant:IsA("LuaSourceContainer") then
					local candidats = enfant:IsA("Tool") and { enfant } or {}
					for _, d in enfant:GetDescendants() do
						if d:IsA("Tool") and d:FindFirstChild("Handle") then
							table.insert(candidats, d)
						end
					end
					-- pas d'outils dans le pack : chaque épée est un simple modèle 3D, on en fait une arme qu'on tient
					if #candidats == 0 then
						for numeroObjet, objet in objetsArme(enfant) do
							if numeroObjet > 80 then
								break -- (pas plus de 80 épées par pack)
							end
							local outil = enOutil(objet)
							if outil then
								table.insert(candidats, outil)
							end
							if numeroObjet % 10 == 0 then
								task.wait() -- on laisse respirer le serveur
							end
						end
					end
					for _, outil in candidats do
						local nomOutil = string.lower(outil.Name)
						if nomOutil:find("nunchak") or nomOutil:find("nunchuck") or nomOutil:find("nunchuk") or nomOutil:find("nunchuc") then
							continue -- (pas de nunchaku dans l'armurerie)
						end
						-- pas des armes : un manche seul, une bannière, une boule
						if nomOutil:find("handle") or nomOutil:find("banner") or nomOutil:find("sphere") then
							continue
						end
						-- le même modèle en double (packs « Color 1 » et « Color 2 ») : une seule fois
						if vus[nomOutil] then
							continue
						end
						vus[nomOutil] = true
						if not vus[outil] then
							vus[outil] = true
							table.insert(outilsSword, outil)
						end
					end
					if lieu == workspace then
						enfant.Parent = game:GetService("ServerStorage")
					end
				end
			end
		end
		-- (une épée qui est déjà dans le pack de 22, même nom, n'est pas ajoutée deux fois)
		local dejaLa = {}
		for _, arme in base do
			dejaLa[string.lower(arme.modele or "")] = true
			dejaLa[string.lower(arme.nom)] = true
		end
		-- 2) les notes des armes du pack de 22 (dans leur ordre actuel)
		local notesBase = {}
		for i, arme in base do
			local outil = outilDuPack(arme.modele)
			if outil then
				notesBase[i] = noterArme(outil)
				outil:Destroy()
			end
		end
		-- 3) les tiennes, notées
		local nouvelles, noms = {}, {}
		for _, arme in base do
			noms[arme.nom] = true
		end
		for k, outil in outilsSword do
			if not dejaLa[string.lower(outil.Name)] then
				for _, d in outil:GetDescendants() do
					if d:IsA("LuaSourceContainer") then
						d:Destroy()
					end
				end
				local nom = nomPropre(outil.Name)
				local essai, numero = nom, 1
				-- même nom qu'une autre arme : II, III... puis 11, 12... (avant, au-delà de X, la boucle ne finissait jamais)
				while noms[essai] do
					numero += 1
					local romain = ({ "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII", "XIII", "XIV", "XV", "XVI", "XVII", "XVIII", "XIX", "XX" })[numero - 1]
					essai = nom .. " " .. (romain or tostring(numero))
				end
				noms[essai] = true
				local cle = "Sword" .. k
				OUTILS_SOURCE[cle] = outil
				table.insert(nouvelles, { nom = essai, note = noterArme(outil), couleur = couleurOutil(outil), forme = "epee", modele = "PackSword_" .. k, source = cle,
					original = outil.Name })
			end
		end
		table.sort(nouvelles, function(x, y)
			return x.note < y.note
		end)
		-- 4) place de chaque nouvelle arme : après la dernière arme de base dont la note est plus petite ou égale
		--    (sans pack de 22 chargé : réparties régulièrement selon leur rang). Jamais avant l'arme de départ.
		local nbNotes = 0
		for _ in notesBase do
			nbNotes += 1
		end
		local apres = {} -- [indice de base] = { nouvelles armes à mettre juste après }
		for r, arme in nouvelles do
			local position
			if nbNotes >= #base / 2 then
				position = 1
				for i = #base, 1, -1 do
					if notesBase[i] and notesBase[i] <= arme.note then
						position = i
						break
					end
				end
			else
				position = math.clamp(math.floor(r / (#nouvelles + 1) * #base + 0.5), 1, #base)
			end
			position = math.max(position, 1)
			apres[position] = apres[position] or {}
			table.insert(apres[position], arme)
		end
		for i, arme in base do
			table.insert(liste, { nom = arme.nom, couleur = arme.couleur, forme = arme.forme, modele = arme.modele, note = notesBase[i] })
			for _, nouvelle in apres[i] or {} do
				table.insert(liste, nouvelle)
			end
		end
		-- 5) dégâts et prix pour toute la liste : de 3 dégâts (gratuite) à 30 (ou un de plus par arme
		--    s'il y en a plus de 28) ; prix qui montent régulièrement jusqu'à celui de la meilleure arme d'avant
		local n = #liste
		local degatsMax = math.max(30, 3 + (n - 1))
		local prixMax = base[#base].prix
		for k, arme in liste do
			local t = n > 1 and (k - 1) / (n - 1) or 0
			arme.degats = math.floor(3 + (degatsMax - 3) * t + 0.5)
			if k == 1 then
				arme.prix = 0
			else
				local brut = 1000 * (prixMax / 1000) ^ ((k - 2) / math.max(1, n - 2))
				local puissance = 10 ^ math.max(0, math.floor(math.log10(brut)) - 1)
				arme.prix = math.floor(brut / puissance + 0.5) * puissance
			end
		end
		for k, arme in liste do
			print(("[Armes] %2d. %s%s  note %s  %d dégâts"):format(k, arme.nom, arme.source and (" (ton pack : « " .. arme.original .. " »)") or "",
				tostring(arme.note or "?"), arme.degats))
		end
		print(("[Armes] pack Sword : %d épées trouvées, %d ajoutées. Total : %d armes"):format(#outilsSword, #nouvelles, n))
	end)
	if not ok then
		warn("[Armes] liste de base gardée :", erreur)
		liste = {}
		for _, arme in base do
			table.insert(liste, { nom = arme.nom, couleur = arme.couleur, forme = arme.forme, modele = arme.modele, degats = arme.degats, prix = arme.prix })
		end
	end
	local donnees = {}
	for _, arme in liste do
		table.insert(donnees, { nom = arme.nom, prix = arme.prix, degats = arme.degats, r = arme.couleur.R, g = arme.couleur.G, b = arme.couleur.B,
			forme = arme.forme, modele = arme.modele, source = arme.source })
	end
	local valeur = game:GetService("ReplicatedStorage"):FindFirstChild("ListeArmes") or Instance.new("StringValue")
	valeur.Name = "ListeArmes"
	valeur.Value = HttpService:JSONEncode(donnees)
	Config.appliquerListeArmes(valeur)
	valeur.Parent = game:GetService("ReplicatedStorage")
end
local function outilPour(numero)
	local arme = Config.ARMES[numero]
	local modele = arme and arme.source and OUTILS_SOURCE[arme.source]
	if modele then
		return modele:Clone()
	end
	return arme and outilDuPack(arme.modele) or nil
end

-- Aperçus 3D pour l'armurerie et la barre d'objets : une copie de chaque arme (sans script, ancrée)
-- dans ReplicatedStorage/ApercuArmes, pour que l'écran du joueur puisse l'afficher en 3D.
task.spawn(function()
	local dossier = Instance.new("Folder")
	dossier.Name = "ApercuArmes"
	for numero, arme in Config.ARMES do
		local outil = outilPour(numero)
		if outil then
			local modele = Instance.new("Model")
			modele.Name = arme.modele
			for _, enfant in outil:GetChildren() do
				enfant.Parent = modele
			end
			outil:Destroy()
			for _, d in modele:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
					d.CanCollide = false
					d.CanQuery = false
					d.CanTouch = false
				elseif d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Light") then
					d:Destroy()
				end
			end
			modele.Parent = dossier
		end
	end
	dossier.Parent = game:GetService("ReplicatedStorage")
end)

-- toutes les armes des packs ont une taille raisonnable en main : entre 4 et 6 de long
local function normaliserTaille(outil)
	local m = Instance.new("Model")
	for _, e in outil:GetChildren() do
		e.Parent = m
	end
	pcall(function()
		local _, t = m:GetBoundingBox()
		local L = math.max(t.X, t.Y, t.Z)
		local cible = math.clamp(L, 4, 6)
		if L > 0.05 and math.abs(cible - L) > 0.05 then
			local f = cible / L
			m:ScaleTo(m:GetScale() * f)
			outil.Grip = CFrame.new(outil.Grip.Position * f) * outil.Grip.Rotation
		end
	end)
	for _, e in m:GetChildren() do
		e.Parent = outil
	end
	m:Destroy()
end

local function creerArme(joueur, numero)
	local arme = Config.ARMES[numero] or Config.ARMES[1]
	local outil = outilPour(Config.ARMES[numero] and numero or 1)
	local manche = outil and outil:FindFirstChild("Handle")
	if not outil or not manche or not manche:IsA("BasePart") then
		if outil then
			outil:Destroy()
		end
		return creerArmeMaison(joueur, numero)
	end
	-- tenue à l'envers (la main sur la lame) ? on la refait avec la poignée du bon côté
	do
		local ok, refaite = pcall(function()
			local copie = outil:Clone()
			local m = Instance.new("Model")
			for _, e in copie:GetChildren() do
				e.Parent = m
			end
			copie:Destroy()
			local pieces = {}
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") and d.Name ~= "Handle" and d.Transparency < 0.9 then
					table.insert(pieces, d)
				end
			end
			local poignee = m:FindFirstChild("Handle")
			if #pieces < 2 or not poignee then
				m:Destroy()
				return nil
			end
			local boite, t = m:GetBoundingBox()
			local L = math.max(t.X, t.Y, t.Z)
			local axe = (t.X >= t.Y and t.X >= t.Z) and boite.RightVector or ((t.Y >= t.Z) and boite.UpVector or boite.LookVector)
			local sens, positionGarde = sensEpee(pieces, boite, L, axe)
			local h = (poignee.Position - boite.Position):Dot(sens)
			local nouvelle = nil
			if positionGarde and h > positionGarde + L * 0.12 then
				if poignee.Transparency < 0.9 then
					poignee.Name = "AncienManche"
				else
					poignee:Destroy()
				end
				nouvelle = enOutil(m)
			end
			m:Destroy()
			return nouvelle
		end)
		if ok and refaite then
			refaite.Name = outil.Name
			outil:Destroy()
			outil = refaite
			manche = outil:FindFirstChild("Handle")
		end
	end
	normaliserTaille(outil)
	outil.Name = arme.nom
	outil.CanBeDropped = false
	-- certains packs coupent le clic (ManualActivationOnly) : on le rallume pour pouvoir frapper
	outil.ManualActivationOnly = false
	outil.Enabled = true
	outil.RequiresHandle = true
	outil.ToolTip = arme.degats .. " damage per hit on the boss"
	outil:SetAttribute("Arme", numero)
	outil:SetAttribute("Coup", 0)
	for _, p in outil:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.CanCollide = false
			p.Massless = true
		end
	end
	-- traînée : du milieu jusqu'au bout de l'arme (le point le plus loin de la poignée)
	local bout, distance = nil, 0
	for _, p in outil:GetDescendants() do
		if p:IsA("BasePart") and p ~= manche then
			local l = manche.CFrame:PointToObjectSpace(p.Position)
			local d = l.Magnitude + p.Size.Magnitude * 0.3
			if d > distance then
				bout, distance = l + (l.Magnitude > 0.01 and l.Unit or Vector3.yAxis) * p.Size.Magnitude * 0.3, d
			end
		end
	end
	if not bout then
		local t = manche.Size
		local axe = (t.X >= t.Y and t.X >= t.Z) and Vector3.xAxis or ((t.Y >= t.Z) and Vector3.yAxis or Vector3.zAxis)
		bout = axe * (axe:Dot(t) / 2)
	end
	local a0 = Instance.new("Attachment")
	a0.Name = "TraineeBas"
	a0.Position = bout * 0.35
	a0.Parent = manche
	local a1 = Instance.new("Attachment")
	a1.Name = "TraineeHaut"
	a1.Position = bout
	a1.Parent = manche
	local trainee = Instance.new("Trail")
	trainee.Name = "Trainee"
	trainee.Attachment0 = a0
	trainee.Attachment1 = a1
	trainee.Lifetime = 0.16
	trainee.LightEmission = 0.6
	trainee.Color = ColorSequence.new(Color3.new(1, 1, 1), arme.couleur:Lerp(Color3.new(1, 1, 1), 0.3))
	trainee.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	trainee.FaceCamera = false
	trainee.Enabled = false
	trainee.Parent = manche
	local dernier = 0
	local function coup(cible)
		local maintenant = os.clock()
		if maintenant - dernier < 0.34 then
			return
		end
		dernier = maintenant
		outil:SetAttribute("Coup", (outil:GetAttribute("Coup") or 0) + 1)
		Sons.jouerSur(manche, "Epee")
		-- dégâts seulement si on a vraiment visé le boss, et qu'on est assez près de lui
		if combat and combat.frapper and touchePossible(joueur, cible) then
			combat.frapper(joueur, true)
		end
	end
	actionsArmes[outil] = coup
	outil.Destroying:Connect(function()
		actionsArmes[outil] = nil
	end)
	return outil
end

-- numéro de l'arme tenue : celle choisie parmi les armes achetées (sinon la meilleure)
local function armeTenue(joueur)
	local meilleure = joueur:GetAttribute("Arme") or 1
	return math.clamp(joueur:GetAttribute("ArmeEquipee") or meilleure, 1, meilleure)
end

-- donne au joueur l'arme qu'il a choisie (et enlève l'ancienne)
local function donnerArme(joueur)
	local sac = joueur:FindFirstChildOfClass("Backpack")
	if not sac then
		return
	end
	for _, endroit in { sac, joueur.Character } do
		for _, outil in endroit and endroit:GetChildren() or {} do
			if outil:IsA("Tool") and outil:GetAttribute("Arme") then
				outil:Destroy()
			end
		end
	end
	creerArme(joueur, armeTenue(joueur)).Parent = sac
end

local function suivreJoueur(joueur)
	joueur.CharacterAdded:Connect(function()
		task.wait(0.5)
		donnerArme(joueur)
	end)
	joueur:GetAttributeChangedSignal("Arme"):Connect(function()
		donnerArme(joueur)
	end)
	joueur:GetAttributeChangedSignal("ArmeEquipee"):Connect(function()
		donnerArme(joueur)
	end)
	if joueur.Character then
		task.defer(donnerArme, joueur)
	end
end
Players.PlayerAdded:Connect(suivreJoueur)
for _, j in Players:GetPlayers() do
	suivreJoueur(j)
end

evAcheterArme.OnServerEvent:Connect(function(joueur, numero)
	local possede = joueur:GetAttribute("Arme") or 1
	if typeof(numero) ~= "number" or numero ~= math.floor(numero) then
		return
	end
	-- une arme déjà achetée : on la reprend en main
	if numero >= 1 and numero <= possede then
		joueur:SetAttribute("ArmeEquipee", numero)
		return
	end
	if numero ~= possede + 1 then
		return
	end
	local arme = Config.ARMES[numero]
	local argent = argentDe(joueur)
	if not arme or not argent then
		return
	end
	if argent.Value < arme.prix then
		local manque, suffixes, i = arme.prix - argent.Value, { "", "K", "M", "B", "T" }, 1
		while manque >= 1000 and i < #suffixes do
			manque /= 1000
			i += 1
		end
		local texteManque = i == 1 and tostring(math.ceil(manque)) or string.format("%.1f%s", manque, suffixes[i])
		evNotif:FireClient(joueur, "You need " .. texteManque .. " $ more for " .. arme.nom .. ".")
		return
	end
	argent.Value -= arme.prix
	joueur:SetAttribute("ArmeEquipee", numero)
	joueur:SetAttribute("Arme", numero)
	evChat:FireAllClients(joueur.DisplayName .. " bought: " .. arme.nom .. " (" .. arme.degats .. " damage)", Color3.fromRGB(140, 190, 255))
end)

-- ===== L'armurerie sur la place =====
-- Une vraie forge de marché : socle en pierre, murs à colombages, toit en tuiles, auvent rouge,
-- râteliers avec les vraies armes du jeu, forgeron derrière le comptoir, forge et cheminée, enclume, tonneaux.
local Lanterne = require(Shared:WaitForChild("Lanterne"))

-- pose une vraie arme du jeu (même modèle que dans la main) à un endroit, ancrée
local function exposerArmeBrut(numero, cf, parent)
	local outil = creerArme(nil, numero)
	local modele = Instance.new("Model")
	modele.Name = "ArmeExposee"
	for _, p in outil:GetChildren() do
		if p:IsA("BasePart") then
			p.Parent = modele
		end
	end
	outil:Destroy()
	local manche = modele:FindFirstChild("Handle")
	modele.PrimaryPart = manche
	modele:PivotTo(cf)
	for _, p in modele:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
		elseif p:IsA("WeldConstraint") then
			p:Destroy()
		end
	end
	modele.Parent = parent
	return modele
end
-- une arme qui ne se construit pas (modèle bizarre dans un pack) ne doit jamais empêcher l'armurerie d'apparaître
local function exposerArme(numero, cf, parent)
	local ok, modele = pcall(exposerArmeBrut, numero, cf, parent)
	if ok and modele then
		return modele
	end
	warn("[Armurerie] arme " .. tostring(numero) .. " pas exposée :", modele)
	local vide = Instance.new("Model")
	vide.Name = "ArmeExposee"
	vide.WorldPivot = cf
	vide.Parent = parent
	return vide
end

task.spawn(function()
	while workspace:GetAttribute("HauteurPlace") == nil do
		task.wait(0.1)
	end
	local sol = workspace:GetAttribute("HauteurPlace")
	local angle = math.rad(22.5)
	local position = Vector3.new(math.sin(angle) * 70, sol - 0.25, math.cos(angle) * 70)
	local repere = CFrame.lookAt(position, Vector3.new(0, position.Y, 0)) -- l'avant (-Z) regarde la statue
	local modele = Instance.new("Model")
	modele.Name = "Armurerie"
	modele.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- toujours chez le joueur, la zone marche même en arrivant de loin
	modele.Parent = workspace
	local function bloc(nom, taille, cf, couleur, matiere, forme)
		local p = Instance.new("Part")
		p.Name = nom
		p.Size = taille
		p.CFrame = repere * cf
		p.Color = couleur
		p.Material = matiere
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if forme then
			p.Shape = forme
		end
		p.Parent = modele
		return p
	end
	local function texteSur(partie, face, contenu, couleur, contour)
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0
		gui.Parent = partie
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.LuckiestGuy
		t.TextScaled = true
		t.Text = contenu
		t.TextColor3 = couleur
		t.Parent = gui
		local trait = Instance.new("UIStroke")
		trait.Thickness = 3
		trait.Color = contour
		trait.Parent = t
	end
	local PIERRE = Color3.fromRGB(150, 146, 140)
	local PIERRE_FONCEE = Color3.fromRGB(105, 100, 96)
	local CREPI = Color3.fromRGB(236, 226, 205)
	local BOIS = Color3.fromRGB(120, 78, 48)
	local BOIS_CLAIR = Color3.fromRGB(170, 120, 75)
	local TUILE = Color3.fromRGB(70, 95, 160)
	local ROUGE = Color3.fromRGB(200, 60, 55)
	local OR = Color3.fromRGB(230, 185, 70)
	local ACIER = Color3.fromRGB(70, 72, 80)

	-- socle en pierre avec une marche devant
	-- (plus de socle en pierre : l'armurerie est posée directement sur la place)
	bloc("Plancher", Vector3.new(24, 1, 16), CFrame.new(0, 0.5, 0), PIERRE_FONCEE, Enum.Material.Cobblestone)

	-- murs à colombages : crépi clair avec des poutres en bois apparentes
	bloc("MurFond", Vector3.new(24, 12, 1), CFrame.new(0, 7, 7.5), CREPI, Enum.Material.Plaster)
	bloc("MurGauche", Vector3.new(1, 12, 15), CFrame.new(-11.5, 7, -0.5), CREPI, Enum.Material.Plaster)
	bloc("MurDroit", Vector3.new(1, 12, 15), CFrame.new(11.5, 7, -0.5), CREPI, Enum.Material.Plaster)
	for _, x in { -11.6, 11.6 } do
		for _, z in { -7.6, 7.4 } do
			bloc("Poteau", Vector3.new(1.3, 12.2, 1.3), CFrame.new(x, 7, z), BOIS, Enum.Material.Wood)
		end
		bloc("Traverse", Vector3.new(1.3, 1, 15), CFrame.new(x, 7.5, -0.1), BOIS, Enum.Material.Wood)
		bloc("Diagonale", Vector3.new(1.25, 8.5, 0.9), CFrame.new(x, 7.2, -0.1) * CFrame.Angles(math.rad(48), 0, 0), BOIS, Enum.Material.Wood)
	end
	for _, x in { -6, 0, 6 } do
		bloc("PoutreFond", Vector3.new(0.9, 12, 1.2), CFrame.new(x, 7, 7.2), BOIS, Enum.Material.Wood)
	end
	bloc("SoubassementFond", Vector3.new(24.2, 2, 1.3), CFrame.new(0, 2, 7.6), PIERRE_FONCEE, Enum.Material.Cobblestone)

	-- toit en tuiles en deux pans, avec faîtage
	for _, cote in { -1, 1 } do
		bloc("PanToit", Vector3.new(27, 0.9, 10.5), CFrame.new(0, 15, -0.5 + cote * 4.4) * CFrame.Angles(math.rad(cote * 28), 0, 0), TUILE, Enum.Material.Slate)
		for rang = 0, 3 do
			bloc("RangTuiles", Vector3.new(27.2, 0.3, 0.5), CFrame.new(0, 15, -0.5 + cote * 4.4) * CFrame.Angles(math.rad(cote * 28), 0, 0) * CFrame.new(0, 0.55, -cote * (3.9 - rang * 2.6)),
				TUILE:Lerp(Color3.new(0, 0, 0), 0.2), Enum.Material.Slate)
		end
	end
	bloc("Faitage", Vector3.new(27.4, 0.8, 0.8), CFrame.new(0, 17.4, -0.5), BOIS, Enum.Material.Wood)
	bloc("Pignon", Vector3.new(24, 1, 15), CFrame.new(0, 13.4, -0.5), BOIS, Enum.Material.Wood)
	-- les deux triangles du pignon (sur les côtés, sous le toit) sont fermés : crépi, poutres et petite fenêtre ronde
	for _, x in { -11.5, 11.5 } do
		for _, sens in { -1, 1 } do
			local coin = Instance.new("WedgePart")
			coin.Name = "TrianglePignon"
			coin.Anchored = true
			coin.Size = Vector3.new(1, 3.9, 7.5)
			-- un coin est haut du côté +Z : celui de devant est tourné pour que les deux montent vers le faîte
			coin.CFrame = repere * CFrame.new(x, 13.9 + 1.95, -0.5 + sens * 3.75) * CFrame.Angles(0, sens < 0 and 0 or math.pi, 0)
			coin.Color = CREPI
			coin.Material = Enum.Material.Plaster
			coin.TopSurface = Enum.SurfaceType.Smooth
			coin.BottomSurface = Enum.SurfaceType.Smooth
			coin.Parent = modele
		end
		bloc("PoutrePignon", Vector3.new(1.2, 4, 0.8), CFrame.new(x, 15.9, -0.5), BOIS, Enum.Material.Wood)
		local fenetre = bloc("FenetrePignon", Vector3.new(0.3, 1.8, 1.8), CFrame.new(x + (x > 0 and 0.45 or -0.45), 15.4, -2.5) * CFrame.Angles(0, 0, 0), Color3.fromRGB(255, 210, 120),
			Enum.Material.Neon, Enum.PartType.Cylinder)
		fenetre.CanCollide = false
		bloc("CadreFenetrePignon", Vector3.new(0.25, 2.2, 2.2), CFrame.new(x + (x > 0 and 0.4 or -0.4), 15.4, -2.5), BOIS, Enum.Material.Wood, Enum.PartType.Cylinder)
	end

	-- cheminée en pierre qui fume au-dessus de la forge
	bloc("Cheminee", Vector3.new(3, 8, 3), CFrame.new(8, 17, 5), PIERRE_FONCEE, Enum.Material.Cobblestone)
	local hautCheminee = bloc("HautCheminee", Vector3.new(3.6, 0.6, 3.6), CFrame.new(8, 21.2, 5), PIERRE, Enum.Material.Slate)
	local fumee = Instance.new("ParticleEmitter")
	fumee.Texture = "rbxasset://textures/particles/smoke_main.dds"
	fumee.Color = ColorSequence.new(Color3.fromRGB(200, 200, 205))
	fumee.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 5) })
	fumee.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
	fumee.Lifetime = NumberRange.new(2, 3)
	fumee.Speed = NumberRange.new(3, 5)
	fumee.Rate = 3
	fumee.EmissionDirection = Enum.NormalId.Top
	fumee.Parent = hautCheminee

	-- auvent rayé rouge et crème, avec un liseré doré
	local debutAuvent, finAuvent = Vector3.new(0, 12.8, -8.4), Vector3.new(0, 11.4, -11.6)
	local longueur = (finAuvent - debutAuvent).Magnitude
	for k = 0, 7 do
		local x = -12 + k * 3 + 1.5
		bloc("BandeAuvent", Vector3.new(3, 0.3, longueur), CFrame.lookAt(Vector3.new(x, 0, 0) + (debutAuvent + finAuvent) / 2, Vector3.new(x, 0, 0) + finAuvent),
			k % 2 == 0 and ROUGE or CREPI, Enum.Material.Fabric)
		bloc("Feston", Vector3.new(3, 0.9, 0.2), CFrame.new(x, finAuvent.Y - 0.5, finAuvent.Z), k % 2 == 0 and ROUGE or CREPI, Enum.Material.Fabric)
	end
	bloc("BordAuvent", Vector3.new(24.2, 0.3, 0.3), CFrame.new(0, finAuvent.Y - 0.05, finAuvent.Z - 0.1), OR, Enum.Material.Metal)

	-- comptoir en bois massif avec ferrures, et la vitrine des armes dessus
	bloc("Comptoir", Vector3.new(22, 4, 2), CFrame.new(0, 3, -6.5), BOIS_CLAIR, Enum.Material.WoodPlanks)
	bloc("DessusComptoir", Vector3.new(22.4, 0.5, 2.8), CFrame.new(0, 5.25, -6.6), BOIS, Enum.Material.Wood)
	for _, x in { -10.5, -3.5, 3.5, 10.5 } do
		bloc("Ferrure", Vector3.new(0.5, 4.1, 2.1), CFrame.new(x, 3, -6.5), ACIER, Enum.Material.Metal)
	end
	bloc("Tapis", Vector3.new(9, 0.1, 2.2), CFrame.new(-5, 5.55, -6.6), ROUGE:Lerp(Color3.new(0, 0, 0), 0.3), Enum.Material.Fabric)
	exposerArme(4, repere * CFrame.new(-5, 5.85, -6.6) * CFrame.Angles(0, 0, math.rad(-90)) * CFrame.Angles(0, math.rad(90), 0), modele)
	bloc("Enclume", Vector3.new(2.6, 1, 1.3), CFrame.new(5, 6.2, -6.6), ACIER, Enum.Material.Metal)
	bloc("PiedEnclume", Vector3.new(1.2, 0.6, 1), CFrame.new(5, 5.6, -6.6), ACIER:Lerp(Color3.new(0, 0, 0), 0.2), Enum.Material.Metal)
	bloc("CorneEnclume", Vector3.new(1, 0.6, 0.8), CFrame.new(6.6, 6.4, -6.6), ACIER, Enum.Material.Metal)
	-- barrière invisible : on ne passe pas derrière le comptoir
	local barriere = bloc("Barriere", Vector3.new(24, 14, 16.5), CFrame.new(0, 7.5, -0.5), CREPI, Enum.Material.SmoothPlastic)
	barriere.Transparency = 1
	barriere.CanQuery = false

	-- râteliers au mur du fond avec toutes les armes du jeu
	for rang, hauteur in { 6.2, 10 } do
		bloc("Ratelier", Vector3.new(20, 0.5, 1.4), CFrame.new(0, hauteur - 2.4, 6.6), BOIS, Enum.Material.Wood)
		bloc("BarreRatelier", Vector3.new(20, 0.35, 0.35), CFrame.new(0, hauteur + 0.6, 6.8), ACIER, Enum.Material.Metal)
		for i = 1, 4 do
			local numero = (rang - 1) * 4 + i + 1
			if Config.ARMES[numero] then
				exposerArme(numero, repere * CFrame.new(-7.5 + (i - 1) * 5, hauteur - 1.5, 6.6) * CFrame.Angles(0, math.pi, math.rad(-12)), modele)
			end
		end
	end
	-- écus accrochés aux murs de côté
	for _, x in { -10.9, 10.9 } do
		local ecu = bloc("Ecu", Vector3.new(0.4, 3.4, 2.8), CFrame.new(x, 9, -1), ROUGE, Enum.Material.Metal)
		bloc("BordEcu", Vector3.new(0.3, 3.7, 3.1), CFrame.new(x + (x > 0 and 0.1 or -0.1), 9, -1), OR, Enum.Material.Metal)
		bloc("CroixEcu", Vector3.new(0.5, 2.6, 0.4), CFrame.new(x, 9, -1), OR, Enum.Material.Metal)
		bloc("CroixEcu", Vector3.new(0.5, 0.4, 2), CFrame.new(x, 9.4, -1), OR, Enum.Material.Metal)
		local _ = ecu
	end

	-- forge qui rougeoie au fond à droite
	bloc("Forge", Vector3.new(5, 3, 4), CFrame.new(8, 2.5, 4.6), PIERRE_FONCEE, Enum.Material.Cobblestone)
	local braises = bloc("Braises", Vector3.new(3.6, 0.4, 2.6), CFrame.new(8, 4.1, 4.6), Color3.fromRGB(255, 110, 30), Enum.Material.Neon)
	local feu = Instance.new("Fire")
	feu.Size = 4
	feu.Heat = 6
	feu.Color = Color3.fromRGB(255, 140, 50)
	feu.SecondaryColor = Color3.fromRGB(255, 220, 80)
	feu.Parent = braises
	local lueur = Instance.new("PointLight")
	lueur.Color = Color3.fromRGB(255, 140, 60)
	lueur.Range = 18
	lueur.Brightness = 1.6
	lueur.Parent = braises
	bloc("Hotte", Vector3.new(5.4, 2.4, 4.4), CFrame.new(8, 9.5, 4.8), PIERRE, Enum.Material.Cobblestone)

	-- enseigne sur le toit : cadre doré, épées croisées et texte
	local enseigne = bloc("Enseigne", Vector3.new(20, 5, 0.6), CFrame.new(0, 19.2, -8.4), BOIS, Enum.Material.WoodPlanks)
	bloc("CadreEnseigne", Vector3.new(21, 6, 0.3), CFrame.new(0, 19.2, -8.05), OR, Enum.Material.Metal)
	for _, x in { -1, 1 } do
		bloc("PiedEnseigne", Vector3.new(0.8, 3, 0.8), CFrame.new(x * 8, 16.5, -8.1), BOIS, Enum.Material.Wood)
	end
	texteSur(enseigne, Enum.NormalId.Front, "ARMORY", Color3.fromRGB(215, 230, 255), Color3.fromRGB(20, 30, 60))
	-- deux armes croisées derrière le haut de l'enseigne (un maillet et une hache), tenues par un écusson doré :
	-- elles sont fixées au panneau, plus dans le vide
	bloc("EcussonEnseigne", Vector3.new(3.2, 3.2, 0.5), CFrame.new(0, 22.4, -8.3) * CFrame.Angles(0, 0, math.rad(45)), OR, Enum.Material.Metal)
	bloc("CentreEcusson", Vector3.new(2.2, 2.2, 0.55), CFrame.new(0, 22.4, -8.3) * CFrame.Angles(0, 0, math.rad(45)), ROUGE, Enum.Material.Metal)
	for k, cote in { -1, 1 } do
		local numero = k == 1 and 3 or 8
		if Config.ARMES[numero] then
			exposerArme(numero, repere * CFrame.new(cote * 1.6, 22.6, -7.9) * CFrame.Angles(0, math.pi, math.rad(cote * -40)), modele)
		end
	end

	-- vrais tonneaux (ventre bombé, douelles, cerclages en fer, couvercle) pleins d'armes, et caisses de chaque côté.
	-- Si tu mets un modèle « Tonneau » ou « Barrel » dans ServerStorage, c'est lui qui est utilisé.
	local tonneauDuPack = nil
	-- on cherche partout dans ServerStorage (même rangé dans un dossier de pack), et on garde le modèle le plus haut
	for _, enfant in game:GetService("ServerStorage"):GetDescendants() do
		local n = string.lower(enfant.Name)
		if (n:find("tonneau") or n:find("barrel") or n:find("baril") or n:find("keg"))
			and (enfant:IsA("Model") or enfant:IsA("MeshPart") or enfant:IsA("UnionOperation"))
			and (enfant:IsA("BasePart") or enfant:FindFirstChildWhichIsA("BasePart", true)) then
			local dansUnTonneau = false
			local parent = enfant.Parent
			while parent and parent ~= game:GetService("ServerStorage") do
				local np = string.lower(parent.Name)
				if parent:IsA("Model") and (np:find("tonneau") or np:find("barrel") or np:find("baril") or np:find("keg")) then
					dansUnTonneau = true
					break
				end
				parent = parent.Parent
			end
			if not dansUnTonneau then
				tonneauDuPack = enfant
				print("[Tonneau] modèle utilisé : " .. enfant:GetFullName())
				break
			end
		end
	end
	if not tonneauDuPack then
		print("[Tonneau] aucun modèle « barrel » / « tonneau » dans ServerStorage : tonneau construit à la place")
	end
	local function tonneau(x, z)
		if tonneauDuPack then
			local m = tonneauDuPack:Clone()
			if m:IsA("BasePart") then
				local mm = Instance.new("Model")
				m.Parent = mm
				m = mm
			end
			for _, d in m:GetDescendants() do
				if d:IsA("LuaSourceContainer") or d:IsA("Sound") then
					d:Destroy()
				elseif d:IsA("BasePart") then
					d.Anchored = true
				end
			end
			local _, t = m:GetBoundingBox()
			pcall(function()
				m:ScaleTo(m:GetScale() * 3.4 / math.max(t.Y, 0.05))
			end)
			local boite, t2 = m:GetBoundingBox()
			-- un vrai tonneau : visible, à peu près 3,4 de haut et pas plus large que haut (sinon, tonneau construit)
			local visible = false
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") and d.Transparency < 0.9 then
					visible = true
					break
				end
			end
			if visible and t2.Y > 2 and t2.Y < 5 and math.max(t2.X, t2.Z) < 5 then
				m:PivotTo(m:GetPivot() + ((repere * CFrame.new(x, 0.25, z)).Position - (boite.Position - Vector3.new(0, t2.Y / 2, 0))))
				m.Parent = modele
				return
			end
			m:Destroy()
		end
		local function rondelle(nom, h, d, y, couleur, matiere)
			bloc(nom, Vector3.new(h, d, d), CFrame.new(x, y - 0.25, z) * CFrame.Angles(0, 0, math.rad(90)), couleur, matiere, Enum.PartType.Cylinder)
		end
		-- ventre bombé : plus large au milieu
		rondelle("TonneauBas", 1.05, 2.7, 1.05, BOIS_CLAIR, Enum.Material.WoodPlanks)
		rondelle("TonneauMilieu", 1.25, 3.05, 2.1, BOIS_CLAIR, Enum.Material.WoodPlanks)
		rondelle("TonneauHaut", 1.05, 2.7, 3.15, BOIS_CLAIR, Enum.Material.WoodPlanks)
		-- douelles : fines lignes sombres verticales tout autour
		for k = 0, 11 do
			local a = k / 12 * math.pi * 2
			bloc("Douelle", Vector3.new(0.08, 3.2, 0.12), CFrame.new(x + math.cos(a) * 1.45, 1.85, z + math.sin(a) * 1.45) * CFrame.Angles(0, -a, 0),
				BOIS, Enum.Material.Wood)
		end
		-- cerclages en fer
		for _, c in { { 0.75, 2.8 }, { 1.7, 3.12 }, { 2.5, 3.12 }, { 3.45, 2.8 } } do
			rondelle("Cerclage", 0.22, c[2] + 0.06, c[1], ACIER, Enum.Material.Metal)
		end
		-- couvercle en planches, un peu enfoncé
		rondelle("Couvercle", 0.15, 2.45, 3.62, BOIS, Enum.Material.WoodPlanks)
		for k = -1, 1 do
			bloc("PlancheCouvercle", Vector3.new(0.06, 0.05, 2.2), CFrame.new(x + k * 0.6, 3.46, z), BOIS:Lerp(Color3.new(0, 0, 0), 0.3), Enum.Material.Wood)
		end
	end
	for _, x in { -14.2, 14.2 } do
		tonneau(x, -10.5)
		for k = 0, 2 do
			exposerArme(2 + k, repere * CFrame.new(x - 0.6 + k * 0.6, 4.65, -10.5 + (k - 1) * 0.5) * CFrame.Angles(math.rad((k - 1) * 12), 0, math.rad((k - 1) * -10)), modele)
		end
		bloc("Caisse", Vector3.new(2.6, 2.2, 2.6), CFrame.new(x, 1.35, -6.4) * CFrame.Angles(0, math.rad(x > 0 and 10 or -10), 0), BOIS, Enum.Material.WoodPlanks)
		bloc("CadreCaisse", Vector3.new(2.7, 0.3, 2.7), CFrame.new(x, 2.3, -6.4) * CFrame.Angles(0, math.rad(x > 0 and 10 or -10), 0), BOIS:Lerp(Color3.new(0, 0, 0), 0.25), Enum.Material.Wood)
	end
	-- deux armes légendaires qui tournent sur des colonnes, de chaque côté
	local tournantes = {}
	for i, x in { -16.5, 16.5 } do
		bloc("Colonne", Vector3.new(3, 3.2, 3), CFrame.new(x, 1.9, -3), Color3.fromRGB(225, 220, 210), Enum.Material.Marble)
		bloc("ChapeauColonne", Vector3.new(3.6, 0.5, 3.6), CFrame.new(x, 3.75, -3), OR, Enum.Material.Metal)
		local numero = i == 1 and #Config.ARMES or #Config.ARMES - 1
		local base = repere * CFrame.new(x, 6.3, -3)
		table.insert(tournantes, { exposerArme(numero, base, modele), base })
	end

	-- le forgeron derrière le comptoir
	pcall(function()
		local description = Instance.new("HumanoidDescription")
		local PEAU = Color3.fromRGB(205, 150, 110)
		description.HeadColor = PEAU
		description.TorsoColor = Color3.fromRGB(90, 70, 60)
		description.LeftArmColor = PEAU
		description.RightArmColor = PEAU
		description.LeftLegColor = Color3.fromRGB(60, 50, 45)
		description.RightLegColor = Color3.fromRGB(60, 50, 45)
		description.HeightScale = 1.05
		description.WidthScale = 1.15
		description.DepthScale = 1.1
		local forgeron = Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
		forgeron.Name = "Forgeron"
		local humanoide = forgeron:FindFirstChildOfClass("Humanoid")
		humanoide.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		forgeron.HumanoidRootPart.Anchored = true
		bloc("EstradeForgeron", Vector3.new(8, 2.2, 4), CFrame.new(0, 1.6, -3.4), BOIS, Enum.Material.WoodPlanks)
		forgeron:PivotTo(repere * CFrame.new(0, 2.7 + humanoide.HipHeight + forgeron.HumanoidRootPart.Size.Y / 2, -3.4))
		-- tablier de cuir, bandeau et grosse barbe
		local torse = forgeron:FindFirstChild("UpperTorso")
		local tete = forgeron:FindFirstChild("Head")
		local function habit(nom, taille, cf, couleur, matiere, accroche)
			local p = Instance.new("Part")
			p.Name = nom
			p.Size = taille
			p.CFrame = cf
			p.Color = couleur
			p.Material = matiere
			p.CanCollide = false
			p.Massless = true
			p.Anchored = false
			local s = Instance.new("WeldConstraint")
			s.Part0 = accroche
			s.Part1 = p
			s.Parent = p
			p.Parent = forgeron
		end
		if torse and tete then
			local t, h = torse.Size, tete.Size
			habit("Tablier", Vector3.new(t.X * 0.85, t.Y * 1.3, 0.14), torse.CFrame * CFrame.new(0, -t.Y * 0.2, -t.Z / 2 - 0.07), Color3.fromRGB(95, 60, 35), Enum.Material.Leather, torse)
			habit("Bandeau", Vector3.new(h.X * 1.05, h.Y * 0.18, h.Z * 1.05), tete.CFrame * CFrame.new(0, h.Y * 0.3, 0), ROUGE, Enum.Material.Fabric, tete)
			habit("Barbe", Vector3.new(h.X * 0.85, h.Y * 0.6, h.Z * 0.35), tete.CFrame * CFrame.new(0, -h.Y * 0.4, -h.Z * 0.42), Color3.fromRGB(120, 70, 40), Enum.Material.Fabric, tete)
		end
		forgeron.Parent = modele
		local animateur = humanoide:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoide)
		local repos = Instance.new("Animation")
		repos.AnimationId = "rbxassetid://507766388"
		local piste = animateur:LoadAnimation(repos)
		piste.Looped = true
		piste:Play()
		local etiquette = Instance.new("BillboardGui")
		etiquette.Size = UDim2.fromOffset(220, 46)
		etiquette.StudsOffset = Vector3.new(0, 3.2, 0)
		etiquette.MaxDistance = 80
		etiquette.Parent = tete
		local nom = Instance.new("TextLabel")
		nom.Size = UDim2.fromScale(1, 1)
		nom.BackgroundTransparency = 1
		nom.Font = Enum.Font.LuckiestGuy
		nom.TextScaled = true
		nom.Text = "The Blacksmith"
		nom.TextColor3 = Color3.fromRGB(200, 220, 255)
		nom.TextStrokeTransparency = 0
		nom.Parent = etiquette
	end)

	-- lanternes aux coins de l'auvent
	for _, x in { -12, 12 } do
		bloc("Chaine", Vector3.new(0.2, 1.5, 0.2), CFrame.new(x, 11, -11.4), ACIER, Enum.Material.Metal)
		Lanterne.creer(repere * CFrame.new(x, 9.2, -11.4), modele, 1)
	end

	-- zone au sol, plus grande et lumineuse : on entre, l'armurerie s'ouvre (côté joueur)
	local ZoneLumineuse = require(Shared:WaitForChild("ZoneLumineuse"))
	ZoneLumineuse.creerDemi(repere * CFrame.new(0, 0.25, -8.1), 9, Color3.fromRGB(30, 120, 255), "ARMORY", modele, "ZoneArmes")
	local arrivee = bloc("Arrivee", Vector3.new(4, 1, 4), CFrame.new(0, 1, -14), BOIS, Enum.Material.Wood)
	arrivee.Transparency = 1
	arrivee.CanCollide = false

	-- tout est 30 % plus grand, comme la boutique d'œufs (l'armurerie du milieu de la place reste à la même taille)
	modele.WorldPivot = repere
	pcall(function()
		modele:ScaleTo(1.15) -- (un peu plus petite qu'avant : 1.3)
	end)
	for _, t in tournantes do
		t[2] = t[1]:GetPivot()
	end
	task.spawn(function()
		while modele.Parent do
			local temps = os.clock()
			for k, t in tournantes do
				t[1]:PivotTo(t[2] * CFrame.new(0, math.sin(temps * 1.5 + k) * 0.4, 0) * CFrame.Angles(0, temps * 0.9, 0))
			end
			task.wait(0.05)
		end
	end)
end)
