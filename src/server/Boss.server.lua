-- Boss du centre (toutes les 30 minutes) et cristaux de rareté qui apparaissent sur la place.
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
local evCristal = evenement("CristalRamasse") -- serveur -> joueur : cristal ramassé

-- État du boss visible par les joueurs (barre de vie, compte à rebours)
local etat = Instance.new("Configuration")
etat.Name = "Boss"
etat:SetAttribute("Actif", false)
etat:SetAttribute("Prochain", workspace:GetServerTimeNow() + Config.BOSS.premier)
etat.Parent = ReplicatedStorage

local BOSS = Config.BOSS
local SOL = 0.25 -- hauteur des pavés de la place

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

local function formater(n)
	n = math.floor(n)
	if n >= 1e6 then
		return string.format("%.1fM", n / 1e6)
	elseif n >= 1e3 then
		return string.format("%.1fk", n / 1e3)
	end
	return tostring(n)
end

-- ===== Modèle du boss =====
local function creerBoss(couleur)
	local modele = Instance.new("Model")
	modele.Name = "Boss"
	local pierre = Color3.fromRGB(70, 66, 78)
	local function morceau(nom, taille, cf, coul, matiere, forme)
		local p = Instance.new("Part")
		p.Name = nom
		p.Size = taille
		p.CFrame = cf
		p.Color = coul
		p.Material = matiere or Enum.Material.Slate
		p.Shape = forme or Enum.PartType.Block
		p.Anchored = true
		p.CanCollide = false
		p.CastShadow = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = modele
		return p
	end
	local boule = Enum.PartType.Ball
	local corps = morceau("Corps", Vector3.new(16, 16, 16), CFrame.new(0, 17, 0), pierre, nil, boule)
	morceau("Ventre", Vector3.new(13, 12, 13), CFrame.new(0, 11, -1), pierre:Lerp(Color3.new(0, 0, 0), 0.2), nil, boule)
	local tete = morceau("Tete", Vector3.new(9, 9, 9), CFrame.new(0, 27.5, -2), pierre, nil, boule)
	-- yeux qui brillent
	for _, x in { -2, 2 } do
		morceau("Oeil", Vector3.new(1.8, 1.4, 1), CFrame.new(x, 28.3, -6.2), couleur, Enum.Material.Neon, boule)
	end
	-- jambes
	for _, x in { -4.5, 4.5 } do
		morceau("Jambe", Vector3.new(5, 8, 5), CFrame.new(x, 4, 0), pierre, nil, Enum.PartType.Block)
		morceau("Pied", Vector3.new(6.5, 3, 7.5), CFrame.new(x, 1.5, -0.8), pierre:Lerp(Color3.new(0, 0, 0), 0.25), nil, boule)
	end
	-- bras et poings
	for _, x in { -1, 1 } do
		morceau("Epaule", Vector3.new(7, 7, 7), CFrame.new(x * 9.5, 21, 0), pierre, nil, boule)
		morceau("Bras", Vector3.new(4.5, 10, 4.5), CFrame.new(x * 11, 15, -0.5) * CFrame.Angles(0, 0, x * 0.2), pierre, nil, Enum.PartType.Block)
		morceau("Poing", Vector3.new(7, 7, 7), CFrame.new(x * 12.5, 9, -1), pierre:Lerp(Color3.new(0, 0, 0), 0.15), nil, boule)
		-- cristal sur le poing
		morceau("Cristal", Vector3.new(1.4, 4, 1.4), CFrame.new(x * 13, 12.5, -1) * CFrame.Angles(0, 0, x * -0.5), couleur, Enum.Material.Glass)
	end
	-- cristaux qui sortent du dos et de la tête
	local hasard = Random.new()
	for i = 1, 9 do
		local angle = (i / 9) * math.pi - math.pi / 2
		local hauteur = hasard:NextNumber(4, 9)
		local cf = CFrame.new(0, 19, 3) * CFrame.Angles(0, 0, angle * 0.9) * CFrame.Angles(0.5, 0, 0) * CFrame.new(0, 7 + hauteur / 2, 0)
		local c = morceau("Cristal", Vector3.new(2, hauteur, 2), cf, couleur, Enum.Material.Glass)
		c.Transparency = 0.15
		local pointe = morceau("Pointe", Vector3.new(1.2, 1.6, 1.2), cf * CFrame.new(0, hauteur / 2 + 0.6, 0) * CFrame.Angles(0, math.rad(45), 0), couleur, Enum.Material.Neon)
		pointe.Transparency = 0.2
	end
	for _, x in { -2.5, 0, 2.5 } do
		morceau("Couronne", Vector3.new(1.4, 3.5, 1.4), CFrame.new(x, 32.5, -2) * CFrame.Angles(0, 0, -x * 0.15), couleur, Enum.Material.Neon)
	end
	local lumiere = Instance.new("PointLight")
	lumiere.Color = couleur
	lumiere.Range = 40
	lumiere.Brightness = 2
	lumiere.Parent = corps
	modele.PrimaryPart = corps
	corps.PivotOffset = corps.CFrame:Inverse() -- pivot aux pieds
	-- cliquer n'importe où sur le boss = le frapper
	local clic = Instance.new("ClickDetector")
	clic.MaxActivationDistance = 90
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
	nom.Font = Enum.Font.FredokaOne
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
local function anneau(centre, rayon, couleur)
	local a = Instance.new("Part")
	a.Shape = Enum.PartType.Cylinder
	a.Anchored = true
	a.CanCollide = false
	a.CanQuery = false
	a.Material = Enum.Material.Neon
	a.Color = couleur
	a.Transparency = 0.3
	a.Size = Vector3.new(0.4, 4, 4)
	a.CFrame = CFrame.new(centre + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90))
	a.Parent = workspace
	TweenService:Create(a, TweenInfo.new(0.55, Enum.EasingStyle.Quad), { Size = Vector3.new(0.4, rayon * 2, rayon * 2), Transparency = 1 }):Play()
	Debris:AddItem(a, 0.7)
end

-- ===== Combat =====
local combat = nil -- infos du boss en cours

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
		local gain = math.floor(puissance(ligne.joueur) * 120 * (1 + 6 * part) * (gagne and 1 or 0.3))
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
		evChat:FireAllClients("⚔️ [Boss] " .. c.nom .. " est vaincu ! " .. table.concat(podium, "  "), true)
		evAnnonce:FireAllClients(c.nom .. " est vaincu !", "Légendaire")
	else
		evChat:FireAllClients("⚔️ [Boss] " .. c.nom .. " s'est enfui... Prochain boss dans 30 minutes.", false)
	end

	-- le boss s'effondre / s'en va
	local modele = c.modele
	Sons.jouerSur(modele.PrimaryPart, "Impact", 0.6)
	for _, p in modele:GetDescendants() do
		if p:IsA("BasePart") then
			TweenService:Create(p, TweenInfo.new(1.2), { Transparency = 1 }):Play()
		end
	end
	Debris:AddItem(modele, 1.5)
end

local function lancerCombat()
	local choix = BOSS.types[math.random(#BOSS.types)]
	local modele, clic, etiquette, barre = creerBoss(choix.couleur)
	local base = CFrame.new(BOSS.position + Vector3.new(0, SOL, 0)) * CFrame.Angles(0, math.rad(-90), 0) -- regarde vers la statue
	modele:PivotTo(base * CFrame.new(0, 80, 0))
	modele.Parent = workspace
	etiquette.Text = choix.nom

	local pvMax = 0
	for _, joueur in Players:GetPlayers() do
		pvMax += partager(joueur)
	end
	pvMax = math.max(pvMax, 1500)

	combat = {
		nom = choix.nom,
		modele = modele,
		pv = pvMax,
		pvMax = pvMax,
		degats = {},
		dernierCoup = {},
		fin = workspace:GetServerTimeNow() + BOSS.duree,
	}
	local c = combat
	etat:SetAttribute("Nom", choix.nom)
	etat:SetAttribute("Couleur", choix.couleur)
	etat:SetAttribute("PVMax", pvMax)
	etat:SetAttribute("PV", pvMax)
	etat:SetAttribute("Fin", c.fin)
	etat:SetAttribute("Actif", true)

	evChat:FireAllClients("⚔️ [Boss] " .. choix.nom .. " est apparu au centre ! Clique dessus pour le frapper. Saute pour éviter ses ondes de choc !", true)
	evAnnonce:FireAllClients("⚔️ " .. choix.nom .. " est apparu au centre !", "Mythique")

	-- arrivée : il tombe du ciel
	local arrivee = Instance.new("CFrameValue")
	arrivee.Value = modele:GetPivot()
	arrivee.Changed:Connect(function(v)
		modele:PivotTo(v)
	end)
	local chute = TweenService:Create(arrivee, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Value = base })
	chute:Play()
	chute.Completed:Wait()
	arrivee:Destroy()
	anneau(base.Position, 45, choix.couleur)
	Sons.jouerSur(modele.PrimaryPart, "Impact", 0.5)
	evOnde:FireAllClients(base.Position, 30)

	-- frapper le boss
	clic.MouseClick:Connect(function(joueur)
		if combat ~= c or c.pv <= 0 then
			return
		end
		local maintenant = os.clock()
		if (c.dernierCoup[joueur] or 0) > maintenant - 0.12 then
			return
		end
		c.dernierCoup[joueur] = maintenant
		local perso = joueur.Character
		local racine = perso and perso:FindFirstChild("HumanoidRootPart")
		if not racine or (racine.Position - base.Position).Magnitude > 100 then
			return
		end
		local degats = puissance(joueur)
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
	end)

	-- un joueur qui arrive pendant le combat rend le boss un peu plus solide
	local arriveeJoueur = Players.PlayerAdded:Connect(function(joueur)
		if combat == c then
			local bonus = partager(joueur)
			c.pv += bonus
			c.pvMax += bonus
			etat:SetAttribute("PVMax", c.pvMax)
			etat:SetAttribute("PV", c.pv)
		end
	end)

	-- animation : il respire, se tourne un peu et frappe le sol de temps en temps
	local debut = os.clock()
	local prochaineOnde = os.clock() + 6
	local saut = 0 -- hauteur du saut avant l'onde
	local connexion
	connexion = RunService.Heartbeat:Connect(function()
		if combat ~= c then
			connexion:Disconnect()
			arriveeJoueur:Disconnect()
			return
		end
		local t = os.clock() - debut
		local avant = prochaineOnde - os.clock()
		if avant < 0.8 and avant > 0 then
			saut = (1 - avant / 0.8) * 7 -- il se soulève...
		elseif avant <= 0 then
			saut = 0 -- ... et retombe
			prochaineOnde = os.clock() + math.random(6, 9)
			anneau(base.Position, 34, choix.couleur)
			Sons.jouerSur(modele.PrimaryPart, "Impact", 0.7)
			evOnde:FireAllClients(base.Position, 34)
		end
		local respiration = math.sin(t * 2) * 0.4
		modele:PivotTo(base * CFrame.new(0, saut + respiration, 0) * CFrame.Angles(0, math.sin(t * 0.5) * 0.35, 0))
		barre.Size = UDim2.new(math.clamp(c.pv / c.pvMax, 0, 1), 0, 1, 0)
		if workspace:GetServerTimeNow() >= c.fin then
			terminerCombat(false)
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
				evChat:FireAllClients("⚔️ [Boss] Un boss arrive au centre dans 1 minute ! Prépare-toi.", true)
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

-- ===== Cristaux de rareté sur la place =====
local dossierCristaux = Instance.new("Folder")
dossierCristaux.Name = "CristauxPlace"
dossierCristaux.Parent = workspace

local ZONES_INTERDITES = {
	{ Vector3.new(-38, 0, -62), 16 }, -- classements
	{ Vector3.new(0, 0, -74), 16 },
	{ Vector3.new(38, 0, -62), 16 },
	{ Vector3.new(82, 0, 0), 20 }, -- boutique
	{ BOSS.position, 24 }, -- zone du boss
}

local function endroitCristal()
	for _ = 1, 30 do
		local angle = math.random() * math.pi * 2
		local rayon = 26 + math.random() * 62
		local position = Vector3.new(math.cos(angle) * rayon, 0, math.sin(angle) * rayon)
		local libre = true
		for _, zone in ZONES_INTERDITES do
			if (Vector3.new(position.X, 0, position.Z) - Vector3.new(zone[1].X, 0, zone[1].Z)).Magnitude < zone[2] then
				libre = false
				break
			end
		end
		for _, autre in dossierCristaux:GetChildren() do
			if autre.PrimaryPart and (autre.PrimaryPart.Position - position).Magnitude < 10 then
				libre = false
			end
		end
		if libre then
			return position
		end
	end
	return nil
end

local function tirerRarete()
	local total = 0
	for _, poids in Config.CRISTAUX.poids do
		total += poids
	end
	local t = math.random() * total
	for rarete, poids in Config.CRISTAUX.poids do
		t -= poids
		if t <= 0 then
			return rarete
		end
	end
	return "Commun"
end

local function creerCristal(rarete, position)
	local infos = Config.RARETES[rarete]
	local couleur = infos.couleur
	local taille = 1 + infos.ordre * 0.18
	local modele = Instance.new("Model")
	modele.Name = "Cristal_" .. rarete
	local zone = Instance.new("Part")
	zone.Name = "Zone"
	zone.Size = Vector3.new(5, 6, 5) * taille
	zone.CFrame = CFrame.new(position + Vector3.new(0, SOL + zone.Size.Y / 2, 0))
	zone.Transparency = 1
	zone.Anchored = true
	zone.CanCollide = false
	zone.Parent = modele
	modele.PrimaryPart = zone
	-- petit socle de pierre
	local socle = Instance.new("Part")
	socle.Shape = Enum.PartType.Cylinder
	socle.Size = Vector3.new(0.6, 4.2 * taille, 4.2 * taille)
	socle.CFrame = CFrame.new(position + Vector3.new(0, SOL + 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
	socle.Material = Enum.Material.Slate
	socle.Color = Color3.fromRGB(80, 76, 84)
	socle.Anchored = true
	socle.CanCollide = false
	socle.Parent = modele
	-- grappe de cristaux
	local hasard = Random.new()
	for i = 0, 4 do
		local hauteur = (i == 0 and 3.6 or hasard:NextNumber(1.6, 2.6)) * taille
		local angle = i * math.pi * 2 / 4
		local decalage = i == 0 and Vector3.zero or Vector3.new(math.cos(angle), 0, math.sin(angle)) * 0.9 * taille
		local penche = i == 0 and CFrame.new() or CFrame.Angles(math.sin(angle) * 0.45, 0, -math.cos(angle) * 0.45)
		local cf = CFrame.new(position + Vector3.new(0, SOL + 0.6, 0) + decalage) * penche * CFrame.new(0, hauteur / 2, 0)
		local c = Instance.new("Part")
		c.Size = Vector3.new(0.9, hauteur, 0.9) * Vector3.new(taille, 1, taille)
		c.CFrame = cf * CFrame.Angles(0, math.rad(45), 0)
		c.Material = Enum.Material.Glass
		c.Transparency = 0.1
		c.Color = couleur
		c.Anchored = true
		c.CanCollide = false
		c.Parent = modele
		local pointe = Instance.new("Part")
		pointe.Size = Vector3.new(0.6, 0.8, 0.6) * taille
		pointe.CFrame = cf * CFrame.new(0, hauteur / 2 + 0.3 * taille, 0) * CFrame.Angles(0, math.rad(45), 0)
		pointe.Material = Enum.Material.Neon
		pointe.Color = couleur
		pointe.Anchored = true
		pointe.CanCollide = false
		pointe.Parent = modele
	end
	local lumiere = Instance.new("PointLight")
	lumiere.Color = couleur
	lumiere.Range = 6 + infos.ordre * 2
	lumiere.Brightness = 1.2
	lumiere.Parent = zone
	if infos.ordre >= 4 then
		local brillance = Instance.new("ParticleEmitter")
		brillance.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		brillance.Color = ColorSequence.new(couleur)
		brillance.Rate = 4 + infos.ordre * 2
		brillance.Lifetime = NumberRange.new(1, 1.6)
		brillance.Speed = NumberRange.new(1, 3)
		brillance.Size = NumberSequence.new(0.5)
		brillance.SpreadAngle = Vector2.new(180, 180)
		brillance.Parent = zone
	end
	local panneau = Instance.new("BillboardGui")
	panneau.Size = UDim2.new(0, 140, 0, 30)
	panneau.StudsOffsetWorldSpace = Vector3.new(0, zone.Size.Y / 2 + 1.5, 0)
	panneau.MaxDistance = infos.ordre >= 6 and 300 or 90
	panneau.Adornee = zone
	panneau.Parent = zone
	local etiquette = Instance.new("TextLabel")
	etiquette.BackgroundTransparency = 1
	etiquette.Size = UDim2.new(1, 0, 1, 0)
	etiquette.Font = Enum.Font.FredokaOne
	etiquette.TextScaled = true
	etiquette.Text = "Cristal " .. rarete
	etiquette.TextColor3 = couleur
	etiquette.TextStrokeTransparency = 0
	etiquette.Parent = panneau
	modele.Parent = dossierCristaux

	local ramasse = false
	zone.Touched:Connect(function(touche)
		if ramasse then
			return
		end
		local joueur = Players:GetPlayerFromCharacter(touche.Parent)
		if not joueur then
			return
		end
		ramasse = true
		local argent = argentDe(joueur)
		local gain = math.floor(30 * infos.force * (0.8 + math.random() * 0.4))
		if argent then
			argent.Value += gain
		end
		local geode = nil
		local bonus = Config.CRISTAUX.geode[rarete]
		if bonus and math.random() < bonus[1] then
			geode = bonus[2]
			ajouterGeode(joueur, geode)
		end
		evCristal:FireClient(joueur, rarete, gain, geode)
		Sons.jouerSur(zone, "Trouvaille", 1.4 - infos.ordre * 0.07)
		if infos.ordre >= 6 then
			evChat:FireAllClients("💠 " .. joueur.DisplayName .. " a ramassé un Cristal " .. rarete .. " ! (+" .. formater(gain) .. " $)", infos.ordre >= 8)
		end
		modele:Destroy()
	end)
	if infos.ordre >= 6 then
		evChat:FireAllClients("💠 Un Cristal " .. rarete .. " vient d'apparaître sur la place du centre !", infos.ordre >= 8)
	end
	-- disparaît après 4 minutes s'il n'est pas ramassé
	task.delay(240, function()
		if not ramasse and modele.Parent then
			modele:Destroy()
		end
	end)
end

task.spawn(function()
	task.wait(5)
	while true do
		if #dossierCristaux:GetChildren() < Config.CRISTAUX.maximum then
			local position = endroitCristal()
			if position then
				creerCristal(tirerRarete(), position)
			end
		end
		task.wait(Config.CRISTAUX.delai)
	end
end)
