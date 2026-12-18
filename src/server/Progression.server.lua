-- Progression : rebirth, améliorations permanentes et machine à fusion (sur la place).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Sons = require(Shared:WaitForChild("Sons"))
local Lanterne = require(Shared:WaitForChild("Lanterne"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local function evenement(nom)
	local e = remotes:FindFirstChild(nom) or Instance.new("RemoteEvent")
	e.Name = nom
	e.Parent = remotes
	return e
end
local evRebirth = evenement("Rebirth") -- joueur -> serveur
local evBonus = evenement("AcheterBonus") -- joueur -> serveur : (clé)
local evFusion = evenement("Fusionner") -- joueur -> serveur : (nom du pet) ; serveur -> joueur : (ancien, nouveau)
local evNotif = remotes:WaitForChild("Notification")
local evChat = remotes:WaitForChild("MessageChat")

local occupe = {}
local function verrou(joueur)
	if occupe[joueur] then
		return false
	end
	occupe[joueur] = true
	task.delay(0.25, function()
		occupe[joueur] = nil
	end)
	return true
end
Players.PlayerRemoving:Connect(function(joueur)
	occupe[joueur] = nil
end)

local function formater(n)
	return Config.abreger(n) .. " $"
end

-- ===== Rebirth =====
evRebirth.OnServerEvent:Connect(function(joueur)
	if not verrou(joueur) then
		return
	end
	local stats = joueur:FindFirstChild("leaderstats")
	local ameliorations = joueur:FindFirstChild("Ameliorations")
	if not stats or not ameliorations or not stats:FindFirstChild("Rebirths") then
		return
	end
	local fait = stats.Rebirths.Value
	local prix = Config.prixRebirth(fait)
	if stats.Argent.Value < prix then
		evNotif:FireClient(joueur, "Il te faut " .. formater(prix) .. " pour faire un rebirth.")
		return
	end
	-- on repart vraiment de zéro : argent, améliorations de la base, reliques et tous les pets sauf 3
	-- (tes favoris d'abord, sinon tes meilleurs). Les œufs gagnés, les bonus permanents et l'index restent.
	stats.Argent.Value = 0
	ameliorations.Socles.Value = 1
	ameliorations.Vitesse.Value = 0
	if ameliorations:FindFirstChild("Piliers") then
		ameliorations.Piliers.Value = 1
	end
	if ameliorations:FindFirstChild("Machine") then
		ameliorations.Machine.Value = 0
	end
	local inventaire = joueur:FindFirstChild("Inventaire")
	if inventaire then
		local gardes = {}
		for _, nom in Config.petsGardesRebirth(joueur) do
			gardes[nom] = (gardes[nom] or 0) + 1
		end
		for _, compteur in inventaire:GetChildren() do
			local garde = gardes[compteur.Name] or 0
			if garde > 0 then
				compteur.Value = garde
			else
				compteur:Destroy()
			end
			Config.retirerPetsEnTrop(joueur, compteur.Name)
		end
	end
	local viderReliques = game:GetService("ServerStorage"):FindFirstChild("ViderReliques")
	if viderReliques then
		viderReliques:Fire(joueur)
	end
	stats.Rebirths.Value = fait + 1
	evChat:FireAllClients(joueur.DisplayName .. " a fait son rebirth n°" .. (fait + 1) .. " ! (x" .. Config.bonusRebirth(fait + 1) .. " d'argent)",
		Color3.fromRGB(255, 200, 90))
	-- nouveaux œufs débloqués par ce rebirth ?
	local nouveaux = {}
	for _, cle in Config.LISTE_OEUFS do
		if Config.rebirthRequis(cle) == fait + 1 then
			table.insert(nouveaux, Config.OEUFS[cle].nom)
		end
	end
	if #nouveaux > 0 then
		evNotif:FireClient(joueur, "Nouveaux œufs débloqués : " .. nouveaux[1] .. (#nouveaux > 1 and (" et " .. (#nouveaux - 1) .. " autres !") or " !"))
	end
	local perso = joueur.Character
	if perso and perso.PrimaryPart then
		Sons.jouerSur(perso.PrimaryPart, "Rebirth")
	end
end)

-- ===== Améliorations permanentes =====
evBonus.OnServerEvent:Connect(function(joueur, cle)
	if typeof(cle) ~= "string" or not Config.BONUS_PAR_CLE[cle] or not verrou(joueur) then
		return
	end
	local stats = joueur:FindFirstChild("leaderstats")
	local dossier = joueur:FindFirstChild("Ameliorations")
	local niveau = dossier and dossier:FindFirstChild(cle)
	if not stats or not niveau then
		return
	end
	local prix = Config.prixBonus(cle, niveau.Value)
	local points = joueur:FindFirstChild("Points")
	if not prix or not points then
		return
	end
	if points.Value < prix then
		evNotif:FireClient(joueur, "Pas assez de points : il te manque " .. (prix - points.Value) .. " P (1 P par minute de jeu)")
		return
	end
	points.Value -= prix
	niveau.Value += 1
end)

-- ===== Points (P) : 1 par minute de jeu =====
task.spawn(function()
	local secondes = {}
	while true do
		task.wait(1)
		for _, j in game:GetService("Players"):GetPlayers() do
			local points = j:FindFirstChild("Points")
			if points then
				secondes[j] = (secondes[j] or 0) + 1
				if secondes[j] >= 60 then
					secondes[j] = 0
					points.Value += Config.POINTS_PAR_MINUTE
				end
			end
		end
		for j in secondes do
			if not j.Parent then
				secondes[j] = nil
			end
		end
	end
end)

-- ===== Machine à fusion =====
local function fusionner(joueur, nom)
	local inventaire = joueur:FindFirstChild("Inventaire")
	local compteur = inventaire and inventaire:FindFirstChild(nom)
	local suivant = Config.tailleSuivante(nom)
	if not compteur or not suivant or compteur.Value < Config.FUSION_NOMBRE then
		return false
	end
	compteur.Value -= Config.FUSION_NOMBRE
	Config.retirerPetsEnTrop(joueur, nom)
	local nouveau = inventaire:FindFirstChild(suivant)
	if not nouveau then
		nouveau = Instance.new("IntValue")
		nouveau.Name = suivant
		nouveau.Parent = inventaire
	end
	nouveau.Value += 1
	return true, suivant
end

evFusion.OnServerEvent:Connect(function(joueur, nom)
	if typeof(nom) ~= "string" or not verrou(joueur) then
		return
	end
	if not joueur:GetAttribute("FusionDebloquee") then
		evNotif:FireClient(joueur, "Débloque d'abord la machine à fusion dans ta base.")
		return
	end
	local ok, nouveau = fusionner(joueur, nom)
	if ok then
		evFusion:FireClient(joueur, nom, nouveau)
		local infos = Config.PETS_PAR_NOM[nouveau]
		if infos and infos.taille >= 3 then
			evChat:FireAllClients(joueur.DisplayName .. " a fusionné un " .. nouveau .. " !", Color3.fromRGB(255, 140, 220))
		end
	else
		evNotif:FireClient(joueur, "Il faut " .. Config.FUSION_NOMBRE .. " pets pareils (même taille) pour fusionner.")
	end
end)

-- ===== Gestion du sac : supprimer des pets, favoris, suppression automatique =====
local evGerer = evenement("GererPets") -- joueur -> serveur : (action, nom, valeur)
local HttpService = game:GetService("HttpService")

local function lireFavoris(joueur)
	local ok, liste = pcall(function()
		return HttpService:JSONDecode(joueur:GetAttribute("Favoris") or "[]")
	end)
	local favoris = {}
	if ok and typeof(liste) == "table" then
		for _, nom in liste do
			favoris[nom] = true
		end
	end
	return favoris
end

local function ecrireFavoris(joueur, favoris)
	local liste = {}
	for nom in favoris do
		table.insert(liste, nom)
	end
	joueur:SetAttribute("Favoris", HttpService:JSONEncode(liste))
end

evGerer.OnServerEvent:Connect(function(joueur, action, nom, valeur)
	if typeof(action) ~= "string" then
		return
	end
	local inventaire = joueur:FindFirstChild("Inventaire")
	if not inventaire then
		return
	end
	if action == "favori" and typeof(nom) == "string" and Config.PETS_PAR_NOM[nom] then
		local favoris = lireFavoris(joueur)
		favoris[nom] = valeur == true or nil
		ecrireFavoris(joueur, favoris)
	elseif action == "autoSuppr" and typeof(nom) == "number" then
		-- on ne peut pas supprimer automatiquement au-dessus de Légendaire (trop risqué)
		local ordre = math.floor(nom)
		if ordre < 1 or ordre > 5 then
			return
		end
		local actuel = joueur:GetAttribute("AutoSuppr") or ","
		actuel = actuel:gsub("," .. ordre .. ",", ",")
		if valeur == true then
			actuel ..= ordre .. ","
		end
		joueur:SetAttribute("AutoSuppr", actuel)
	elseif action == "supprimer" and typeof(nom) == "string" and typeof(valeur) == "number" and valeur == valeur and valeur >= 1 then
		local compteur = inventaire:FindFirstChild(nom)
		if not compteur or compteur.Value < 1 or lireFavoris(joueur)[nom] then
			return
		end
		local nombre = math.clamp(math.floor(valeur), 1, compteur.Value)
		-- on garde toujours au moins un pet dans le sac
		if Config.nombrePets(joueur) - nombre < 1 then
			evNotif:FireClient(joueur, "Garde au moins un pet !")
			return
		end
		compteur.Value -= nombre
		if compteur.Value <= 0 then
			compteur:Destroy()
		end
		-- les pets tenus en main en trop disparaissent aussi
		Config.retirerPetsEnTrop(joueur, nom)
		evNotif:FireClient(joueur, nombre > 1 and (nombre .. " " .. nom .. " supprimés") or (nom .. " supprimé"))
	end
end)

-- ===== La machine sur la place =====
local function hauteurPlace()
	while workspace:GetAttribute("HauteurPlace") == nil do
		task.wait(0.1)
	end
	return workspace:GetAttribute("HauteurPlace")
end

-- construit la machine à l'endroit « repere » (l'avant, -Z, regarde l'allée) et la range dans « parent »
local function construireMachine(repere, parent)
	local modele = Instance.new("Model")
	modele.Name = "MachineFusion"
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
	local METAL = Color3.fromRGB(70, 74, 86)
	local CUIVRE = Color3.fromRGB(205, 130, 70)
	local ROSE = Color3.fromRGB(255, 110, 210)

	-- socle et corps de la machine
	bloc("Socle", Vector3.new(22, 1, 16), CFrame.new(0, 0.5, 2), Color3.fromRGB(110, 105, 100), Enum.Material.Slate)
	bloc("Corps", Vector3.new(14, 9, 8), CFrame.new(0, 5.5, 4), METAL, Enum.Material.DiamondPlate)
	bloc("Bandeau", Vector3.new(14.4, 1, 8.4), CFrame.new(0, 9.5, 4), CUIVRE, Enum.Material.Metal)
	bloc("Bandeau", Vector3.new(14.4, 0.6, 8.4), CFrame.new(0, 2.2, 4), CUIVRE, Enum.Material.Metal)
	-- 5 tubes en verre devant : les pets « entrent » ici
	for k = -2, 2 do
		local tube = bloc("Tube", Vector3.new(1.8, 4.4, 1.8), CFrame.new(k * 2.6, 4.9, -0.6), Color3.fromRGB(200, 240, 255), Enum.Material.Glass)
		tube.Transparency = 0.5
		bloc("Liquide", Vector3.new(1.4, 2.4, 1.4), CFrame.new(k * 2.6, 3.9, -0.6), ROSE, Enum.Material.Neon).Transparency = 0.25
		bloc("Bague", Vector3.new(2.2, 0.4, 2.2), CFrame.new(k * 2.6, 7.2, -0.6), CUIVRE, Enum.Material.Metal)
		bloc("Bague", Vector3.new(2.2, 0.4, 2.2), CFrame.new(k * 2.6, 2.6, -0.6), CUIVRE, Enum.Material.Metal)
	end
	-- grande sphère au sommet où le nouveau pet apparaît
	local sphere = bloc("Sphere", Vector3.new(7, 7, 7), CFrame.new(0, 13.5, 4), Color3.fromRGB(220, 200, 255), Enum.Material.Glass, Enum.PartType.Ball)
	sphere.Transparency = 0.45
	local coeur = bloc("CoeurSphere", Vector3.new(3, 3, 3), CFrame.new(0, 13.5, 4), ROSE, Enum.Material.Neon, Enum.PartType.Ball)
	local lumiere = Instance.new("PointLight")
	lumiere.Color = ROSE
	lumiere.Range = 22
	lumiere.Brightness = 1.6
	lumiere.Parent = coeur
	bloc("SupportSphere", Vector3.new(5, 1.4, 5), CFrame.new(0, 10.6, 4), CUIVRE, Enum.Material.Metal, Enum.PartType.Cylinder).CFrame =
		repere * CFrame.new(0, 10.6, 4) * CFrame.Angles(0, 0, math.rad(90))
	-- anneaux qui tournent autour de la sphère
	local anneaux = {}
	for k = 1, 2 do
		local a = Instance.new("Model")
		a.Name = "Anneau"
		for m = 0, 15 do
			local t = m / 16 * math.pi * 2
			local p = bloc("Morceau", Vector3.new(0.35, 0.35, 1.6), CFrame.new(0, 13.5, 4) * CFrame.new(math.cos(t) * 5, 0, math.sin(t) * 5)
				* CFrame.Angles(0, -t, 0), k == 1 and Color3.fromRGB(120, 220, 255) or ROSE, Enum.Material.Neon)
			p.CanCollide = false
			p.Parent = a
		end
		a.Parent = modele
		local centre = repere * CFrame.new(0, 13.5, 4)
		local morceaux = {}
		for _, p in a:GetChildren() do
			table.insert(morceaux, { p, centre:ToObjectSpace(p.CFrame) })
		end
		anneaux[k] = { morceaux = morceaux, centre = centre }
	end
	-- tuyaux et cheminées sur les côtés
	for _, x in { -8, 8 } do
		bloc("Tuyau", Vector3.new(1.4, 10, 1.4), CFrame.new(x, 5.5, 6), CUIVRE, Enum.Material.Metal, Enum.PartType.Cylinder).CFrame =
			repere * CFrame.new(x, 5.5, 6) * CFrame.Angles(0, 0, math.rad(90))
		local coude = bloc("Coude", Vector3.new(2, 2, 2), CFrame.new(x, 10.6, 6), CUIVRE, Enum.Material.Metal, Enum.PartType.Ball)
		local fumee = Instance.new("ParticleEmitter")
		fumee.Texture = "rbxasset://textures/particles/smoke_main.dds"
		fumee.Color = ColorSequence.new(Color3.fromRGB(255, 200, 240))
		fumee.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 3) })
		fumee.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
		fumee.Lifetime = NumberRange.new(1.5, 2.5)
		fumee.Speed = NumberRange.new(2, 3)
		fumee.Rate = 4
		fumee.EmissionDirection = Enum.NormalId.Top
		fumee.Parent = coude
		-- la lanterne repose sur une petite borne en pierre posée sur le socle (plus rien dans le sol)
		bloc("BorneLanterne", Vector3.new(1.2, 1.4, 1.2), CFrame.new(x * 1.25, 1.7, -3), Color3.fromRGB(120, 114, 108), Enum.Material.Slate)
		bloc("ChapeauBorne", Vector3.new(1.5, 0.25, 1.5), CFrame.new(x * 1.25, 2.52, -3), Color3.fromRGB(150, 144, 136), Enum.Material.Slate)
		Lanterne.creer(repere * CFrame.new(x * 1.25, 2.65 + 1.07, -3), modele, 1)
	end
	-- panneau « FUSION » écrit sur le bandeau
	local enseigne = bloc("Enseigne", Vector3.new(12, 2.6, 0.3), CFrame.new(0, 8.2, -0.1), Color3.fromRGB(30, 28, 40), Enum.Material.SmoothPlastic)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = enseigne
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.LuckiestGuy
	t.TextScaled = true
	t.Text = "FUSION"
	t.TextColor3 = ROSE
	t.Parent = gui
	local trait = Instance.new("UIStroke")
	trait.Thickness = 3
	trait.Color = Color3.fromRGB(80, 20, 60)
	trait.Parent = t

	-- zone au sol devant la machine : on entre, la fenêtre de fusion s'ouvre (côté joueur)
	local zone = bloc("ZoneMachine", Vector3.new(0.12, 8, 8), CFrame.new(0, 0.55, -6) * CFrame.Angles(0, 0, math.rad(90)), ROSE, Enum.Material.Neon,
		Enum.PartType.Cylinder)
	zone.Transparency = 0.5
	zone.CanCollide = false
	local arrivee = bloc("Arrivee", Vector3.new(4, 1, 4), CFrame.new(0, 1, -9), METAL, Enum.Material.SmoothPlastic)
	arrivee.Transparency = 1
	arrivee.CanCollide = false
	modele.Parent = parent

	-- les anneaux tournent, le cœur pulse
	task.spawn(function()
		while modele.Parent do
			local temps = os.clock()
			local liste, positions = {}, {}
			for k, a in anneaux do
				local rotation = a.centre * CFrame.Angles(k == 1 and 0.4 or -0.5, temps * (k == 1 and 1.2 or -0.9), k == 1 and 0.2 or -0.3)
				for _, m in a.morceaux do
					table.insert(liste, m[1])
					table.insert(positions, rotation * m[2])
				end
			end
			workspace:BulkMoveTo(liste, positions, Enum.BulkMoveMode.FireCFrameChanged)
			coeur.Size = Vector3.one * (3 + math.sin(temps * 3) * 0.3)
			task.wait(0.05)
		end
	end)
	return modele
end
local _ = hauteurPlace

-- ===== La machine se débloque et apparaît dans TA base =====
-- Avant : un panneau « Débloque la fusion » avec le prix. Après l'achat, la machine est construite chez toi
-- (le déblocage est gardé pour toujours, même après un rebirth).
local carte = workspace:WaitForChild("Carte")
local dansBase = {} -- [joueur] = modèle (machine ou panneau) dans sa base

local function formaterPrix(n)
	return Config.abreger(n) .. " $"
end

local function repereFusion(joueur)
	local nomBase = joueur:GetAttribute("Base")
	local base = nomBase and carte:FindFirstChild(nomBase)
	local sol = base and base:FindFirstChild("Sol")
	if not sol then
		return nil, nil
	end
	-- en haut à droite de la base (schéma) : l'avant regarde l'entrée et le chemin en travers
	local repere = sol.CFrame * CFrame.new(0, 0.5, 0) * CFrame.new(-44, 0, -8)
	return repere, base
end

local function panneauDeblocage(repere, parent, joueur)
	local modele = Instance.new("Model")
	modele.Name = "PanneauFusion"
	local function bloc(nom, taille, cf, couleur, matiere)
		local p = Instance.new("Part")
		p.Name = nom
		p.Size = taille
		p.CFrame = repere * cf
		p.Color = couleur
		p.Material = matiere
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = modele
		return p
	end
	-- emplacement réservé : dalle avec un contour rose, et un grand panneau en bois
	-- emplacement de l'incubateur : herbe plus foncée bordée de pierre (la machine apparaît ici une fois achetée)
	bloc("Dalle", Vector3.new(24, 0.16, 18), CFrame.new(0, 0.08, 2), Color3.fromRGB(52, 96, 38), Enum.Material.LeafyGrass)
	bloc("Contour", Vector3.new(25, 0.1, 19), CFrame.new(0, 0.05, 2), Color3.fromRGB(120, 116, 110), Enum.Material.Slate)
	for _, x in { -4.5, 4.5 } do
		bloc("Poteau", Vector3.new(0.8, 7, 0.8), CFrame.new(x, 3.5, 0), Color3.fromRGB(110, 75, 45), Enum.Material.Wood)
	end
	local planche = bloc("Planche", Vector3.new(11, 5, 0.5), CFrame.new(0, 6, -0.3), Color3.fromRGB(150, 100, 60), Enum.Material.WoodPlanks)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = planche
	local function ligne(texte, y, h, couleur)
		local t = Instance.new("TextLabel")
		t.Position = UDim2.fromScale(0.05, y)
		t.Size = UDim2.fromScale(0.9, h)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.LuckiestGuy
		t.TextScaled = true
		t.Text = texte
		t.TextColor3 = couleur
		t.Parent = gui
		local trait = Instance.new("UIStroke")
		trait.Thickness = 3
		trait.Color = Color3.fromRGB(50, 30, 20)
		trait.Parent = t
	end
	ligne("INCUBATEUR", 0.08, 0.3, Color3.fromRGB(255, 140, 220))
	ligne("Fusionne 5 pets pareils en un plus gros", 0.42, 0.2, Color3.new(1, 1, 1))
	ligne("Débloquer : " .. formaterPrix(Config.PRIX_FUSION), 0.66, 0.26, Color3.fromRGB(255, 220, 90))
	local invite = Instance.new("ProximityPrompt")
	invite.ActionText = "Débloquer (" .. formaterPrix(Config.PRIX_FUSION) .. ")"
	invite.ObjectText = "Incubateur"
	invite.HoldDuration = 0.5
	invite.MaxActivationDistance = 14
	invite.RequiresLineOfSight = false
	invite.Parent = planche
	invite.Triggered:Connect(function(qui)
		if qui ~= joueur or joueur:GetAttribute("FusionDebloquee") then
			return
		end
		local stats = joueur:FindFirstChild("leaderstats")
		if not stats or stats.Argent.Value < Config.PRIX_FUSION then
			evNotif:FireClient(joueur, "Il te faut " .. formaterPrix(Config.PRIX_FUSION) .. " pour débloquer l'incubateur.")
			return
		end
		stats.Argent.Value -= Config.PRIX_FUSION
		joueur:SetAttribute("FusionDebloquee", true)
		evNotif:FireClient(joueur, "Machine à fusion débloquée ! Elle est dans ta base.")
	end)
	modele.Parent = parent
	return modele
end

local function placerFusion(joueur)
	if dansBase[joueur] then
		dansBase[joueur]:Destroy()
		dansBase[joueur] = nil
	end
	local repere, base = repereFusion(joueur)
	if not repere then
		return
	end
	if joueur:GetAttribute("FusionDebloquee") then
		dansBase[joueur] = construireMachine(repere, base)
	else
		dansBase[joueur] = panneauDeblocage(repere, base, joueur)
	end
end

local function suivreFusion(joueur)
	joueur:GetAttributeChangedSignal("Base"):Connect(function()
		placerFusion(joueur)
	end)
	joueur:GetAttributeChangedSignal("FusionDebloquee"):Connect(function()
		placerFusion(joueur)
	end)
	if joueur:GetAttribute("Base") then
		placerFusion(joueur)
	end
end
for _, joueur in Players:GetPlayers() do
	task.spawn(suivreFusion, joueur)
end
Players.PlayerAdded:Connect(suivreFusion)
Players.PlayerRemoving:Connect(function(joueur)
	if dansBase[joueur] then
		dansBase[joueur]:Destroy()
		dansBase[joueur] = nil
	end
end)

-- ===== Compagnon : ton meilleur pet (ou ton favori le plus fort) te suit partout =====
-- Le serveur choisit le pet et le met dans l'attribut « Compagnon » ; chaque joueur l'affiche et l'anime chez lui.
local function choisirCompagnon(joueur)
	local inventaire = joueur:FindFirstChild("Inventaire")
	if not inventaire then
		return
	end
	local favoris = lireFavoris(joueur)
	local meilleur, meilleurFavori = nil, nil
	for _, compteur in inventaire:GetChildren() do
		local pet = Config.PETS_PAR_NOM[compteur.Name]
		if pet and compteur.Value > 0 then
			if Config.plusRare(pet, meilleur) then
				meilleur = pet
			end
			if favoris[compteur.Name] and Config.plusRare(pet, meilleurFavori) then
				meilleurFavori = pet
			end
		end
	end
	local choix = meilleurFavori or meilleur
	joueur:SetAttribute("Compagnon", choix and choix.nom or "")
end

local enAttenteCompagnon = {}
local function bientotCompagnon(joueur)
	if enAttenteCompagnon[joueur] then
		return
	end
	enAttenteCompagnon[joueur] = true
	task.delay(1, function()
		enAttenteCompagnon[joueur] = nil
		if joueur.Parent then
			choisirCompagnon(joueur)
		end
	end)
end

local function suivreCompagnon(joueur)
	task.spawn(function()
		local inventaire = joueur:WaitForChild("Inventaire", 60)
		if not inventaire then
			return
		end
		local function brancher(compteur)
			compteur.Changed:Connect(function()
				bientotCompagnon(joueur)
			end)
		end
		for _, compteur in inventaire:GetChildren() do
			brancher(compteur)
		end
		inventaire.ChildAdded:Connect(function(compteur)
			brancher(compteur)
			bientotCompagnon(joueur)
		end)
		inventaire.ChildRemoved:Connect(function()
			bientotCompagnon(joueur)
		end)
		joueur:GetAttributeChangedSignal("Favoris"):Connect(function()
			bientotCompagnon(joueur)
		end)
		choisirCompagnon(joueur)
	end)
end
for _, joueur in Players:GetPlayers() do
	suivreCompagnon(joueur)
end
Players.PlayerAdded:Connect(suivreCompagnon)
Players.PlayerRemoving:Connect(function(joueur)
	enAttenteCompagnon[joueur] = nil
end)
