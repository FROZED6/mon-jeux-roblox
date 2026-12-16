-- Boutique de géodes sur la place centrale, et ouverture des géodes.
-- Le stock change toutes les 5 minutes. Une géode achetée s'ouvre tout de suite.
-- Les géodes trouvées en fouillant vont dans le sac et s'ouvrent quand on veut.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MessagingService = game:GetService("MessagingService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local ANNONCE_SERVEUR = 5 -- Légendaire et plus : annonce à tout le serveur
local ANNONCE_TOUS_SERVEURS = 9 -- Secret : annonce dans tous les serveurs du jeu

-- ===== Événements entre le serveur et les joueurs =====
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local function evenement(nom)
	local e = Instance.new("RemoteEvent")
	e.Name = nom
	e.Parent = remotes
	return e
end
local evOeuf = evenement("OeufOuvert") -- serveur -> joueur : animation d'ouverture
local evAnnonce = evenement("Annonce") -- serveur -> tous : gros pet obtenu
local evNotif = evenement("Notification") -- serveur -> joueur : petit message
local evOuvrirBoutique = evenement("OuvrirBoutique") -- serveur -> joueur : ouvrir la fenêtre
local evAcheter = evenement("AcheterOeuf") -- joueur -> serveur : achat
local evChat = evenement("MessageChat") -- serveur -> tous : message dans le chat
local evOuvrirGeode = evenement("OuvrirGeode") -- joueur -> serveur : ouvrir une géode du sac
remotes.Parent = ReplicatedStorage

-- ===== Achats de chaque joueur pendant le cycle en cours =====
-- On les met en attributs du joueur pour que son écran affiche le stock restant.
local function remettreAZero(joueur, cycle)
	joueur:SetAttribute("CycleBoutique", cycle)
	for _, cle in Config.LISTE_OEUFS do
		joueur:SetAttribute("Achats_" .. cle, 0)
	end
end

local function verifierCycle(joueur)
	local cycle = Config.cycleActuel(workspace:GetServerTimeNow())
	if joueur:GetAttribute("CycleBoutique") ~= cycle then
		remettreAZero(joueur, cycle)
	end
	return cycle
end

Players.PlayerAdded:Connect(verifierCycle)
for _, joueur in Players:GetPlayers() do
	verifierCycle(joueur)
end

-- Remise à zéro de tout le monde à chaque nouveau cycle
task.spawn(function()
	local dernier = Config.cycleActuel(workspace:GetServerTimeNow())
	while true do
		task.wait(1)
		local cycle = Config.cycleActuel(workspace:GetServerTimeNow())
		if cycle ~= dernier then
			dernier = cycle
			for _, joueur in Players:GetPlayers() do
				remettreAZero(joueur, cycle)
			end
			evNotif:FireAllClients("💎 La boutique de géodes a un nouveau stock !")
			local stock = Config.stockDuCycle(cycle)
			local morceaux = {}
			for _, cle in Config.LISTE_OEUFS do
				if stock[cle] > 0 then
					table.insert(morceaux, Config.OEUFS[cle].nom .. " x" .. stock[cle])
				end
			end
			evChat:FireAllClients("💎 [Boutique] Nouveau stock : " .. table.concat(morceaux, ", "), stock.Cosmique > 0)
		end
	end
end)

-- ===== Annonces dans tous les serveurs =====
pcall(function()
	MessagingService:SubscribeAsync("AnnonceGlobale", function(message)
		evAnnonce:FireAllClients(message.Data.texte, message.Data.rarete)
	end)
end)

-- ===== Ouverture d'une géode =====
local occupe = {}

local function ouvrirGeode(joueur, cle)
	local geode = Config.OEUFS[cle]
	local stats = joueur:FindFirstChild("leaderstats")
	local inventaire = joueur:FindFirstChild("Inventaire")
	stats.Oeufs.Value += 1

	local pet = Config.tirer(geode)
	local compteur = inventaire:FindFirstChild(pet.nom)
	if not compteur then
		compteur = Instance.new("IntValue")
		compteur.Name = pet.nom
		compteur.Parent = inventaire
	end
	compteur.Value += 1

	evOeuf:FireClient(joueur, pet.nom, pet.rarete, cle)

	local ordre = Config.RARETES[pet.rarete].ordre
	local texte = joueur.DisplayName .. " a obtenu " .. pet.nom .. " (" .. pet.rarete .. ") !"
	if ordre >= ANNONCE_TOUS_SERVEURS then
		local ok = pcall(function()
			MessagingService:PublishAsync("AnnonceGlobale", { texte = texte, rarete = pet.rarete })
		end)
		if not ok then
			evAnnonce:FireAllClients(texte, pet.rarete)
		end
	elseif ordre >= ANNONCE_SERVEUR then
		evAnnonce:FireAllClients(texte, pet.rarete)
	end
end

-- Achat dans la boutique : la géode s'ouvre tout de suite
evAcheter.OnServerEvent:Connect(function(joueur, cle)
	if typeof(cle) ~= "string" or not Config.OEUFS[cle] or occupe[joueur] then
		return
	end
	local geode = Config.OEUFS[cle]
	local stats = joueur:FindFirstChild("leaderstats")
	if not stats or not joueur:FindFirstChild("Inventaire") then
		return
	end

	local cycle = verifierCycle(joueur)
	local stock = Config.stockDuCycle(cycle)[cle]
	local achats = joueur:GetAttribute("Achats_" .. cle) or 0
	if achats >= stock then
		evNotif:FireClient(joueur, "Plus de stock ! Reviens au prochain renouvellement.")
		return
	end
	if stats.Argent.Value < geode.prix then
		evNotif:FireClient(joueur, "Pas assez d'argent ! Il te faut " .. geode.prix .. " $")
		return
	end

	occupe[joueur] = true
	stats.Argent.Value -= geode.prix
	joueur:SetAttribute("Achats_" .. cle, achats + 1)
	ouvrirGeode(joueur, cle)
	task.delay(0.5, function()
		occupe[joueur] = nil
	end)
end)

-- Géode trouvée en fouillant, ouverte depuis le sac
evOuvrirGeode.OnServerEvent:Connect(function(joueur, cle)
	if typeof(cle) ~= "string" or not Config.OEUFS[cle] or occupe[joueur] then
		return
	end
	local geodes = joueur:FindFirstChild("Geodes")
	local compteur = geodes and geodes:FindFirstChild(cle)
	if not compteur or compteur.Value <= 0 or not joueur:FindFirstChild("Inventaire") then
		return
	end
	occupe[joueur] = true
	compteur.Value -= 1
	ouvrirGeode(joueur, cle)
	task.delay(0.5, function()
		occupe[joueur] = nil
	end)
end)

Players.PlayerRemoving:Connect(function(joueur)
	occupe[joueur] = nil
end)

-- ===== Le stand de la boutique sur la place =====
local hasardDeco = Random.new(7)

local function creerStand(position)
	local stand = Instance.new("Model")
	stand.Name = "BoutiqueOeufs"
	stand.Parent = workspace

	local function bloc(nom, taille, cframe, couleur, matiere, forme)
		local p = Instance.new("Part")
		p.Name = nom
		p.Size = taille
		p.CFrame = cframe
		p.Anchored = true
		p.Color = couleur
		p.Material = matiere
		if forme then
			p.Shape = forme
		end
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = stand
		return p
	end

	-- le stand regarde vers le centre de la place
	local repere = CFrame.lookAt(position, Vector3.new(0, position.Y, 0))
	local bois = Color3.fromRGB(150, 100, 60)
	local boisFonce = Color3.fromRGB(100, 65, 40)
	local creme = Color3.fromRGB(250, 240, 220)
	local rouge = Color3.fromRGB(220, 70, 80)

	-- estrade en bois
	bloc("Estrade", Vector3.new(30, 1.2, 18), repere * CFrame.new(0, 0.6, 2), boisFonce, Enum.Material.WoodPlanks)
	-- comptoir avec un dessus clair
	local comptoir = bloc("Comptoir", Vector3.new(22, 4, 4), repere * CFrame.new(0, 3.2, -2), bois, Enum.Material.WoodPlanks)
	bloc("DessusComptoir", Vector3.new(23, 0.5, 5), repere * CFrame.new(0, 5.45, -2), creme, Enum.Material.Wood)
	-- façade du comptoir à rayures
	for i = -5, 5 do
		bloc("Rayure", Vector3.new(2, 3.6, 0.2), repere * CFrame.new(i * 2, 3.2, -4.1), i % 2 == 0 and rouge or creme, Enum.Material.SmoothPlastic)
	end
	-- poteaux
	for _, x in { -13.5, 13.5 } do
		for _, z in { -3, 8 } do
			bloc("Poteau", Vector3.new(1.2, 16, 1.2), repere * CFrame.new(x, 9, z), bois, Enum.Material.Wood)
		end
	end
	-- auvent à rayures, incliné vers l'avant
	for i = -7, 7 do
		local bande = bloc("Auvent", Vector3.new(2, 0.4, 14), repere * CFrame.new(i * 2, 17.5, 1.5) * CFrame.Angles(math.rad(14), 0, 0),
			i % 2 == 0 and rouge or creme, Enum.Material.Fabric)
		bande.CastShadow = true
	end
	-- festons au bord de l'auvent
	for i = -7, 7 do
		local feston = bloc("Feston", Vector3.new(1.9, 1.9, 0.3), repere * CFrame.new(i * 2, 15.6, -5.3), i % 2 == 0 and rouge or creme,
			Enum.Material.Fabric, Enum.PartType.Cylinder)
		feston.CFrame = feston.CFrame * CFrame.Angles(0, math.rad(90), 0)
		feston.Size = Vector3.new(0.3, 1.9, 1.9)
	end

	-- enseigne
	local enseigne = bloc("Enseigne", Vector3.new(18, 4, 0.6), repere * CFrame.new(0, 21.5, -3), boisFonce, Enum.Material.Wood)
	bloc("CadreEnseigne", Vector3.new(19, 5, 0.4), repere * CFrame.new(0, 21.5, -2.7), Color3.fromRGB(255, 200, 60), Enum.Material.Metal)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = enseigne
	local titre = Instance.new("TextLabel")
	titre.Size = UDim2.fromScale(1, 1)
	titre.BackgroundTransparency = 1
	titre.Text = "GÉODES"
	titre.TextColor3 = Color3.fromRGB(255, 225, 120)
	titre.Font = Enum.Font.FredokaOne
	titre.TextScaled = true
	local trait = Instance.new("UIStroke")
	trait.Thickness = 3
	trait.Color = Color3.fromRGB(60, 30, 10)
	trait.Parent = titre
	titre.Parent = gui

	-- lanternes
	for _, x in { -13.5, 13.5 } do
		local lanterne = bloc("Lanterne", Vector3.new(1.6, 1.6, 1.6), repere * CFrame.new(x, 14, -4.5), Color3.fromRGB(255, 210, 120),
			Enum.Material.Neon, Enum.PartType.Ball)
		local lumiere = Instance.new("PointLight")
		lumiere.Color = Color3.fromRGB(255, 200, 120)
		lumiere.Range = 18
		lumiere.Brightness = 1.5
		lumiere.Parent = lanterne
	end

	-- caisses et tonneaux
	for _, caisse in { { -11, 1.2, 5, 3.4 }, { -8, 1.2, 6, 2.8 }, { -11, 4.6, 5.5, 2.4 } } do
		bloc("Caisse", Vector3.new(caisse[4], caisse[4], caisse[4]), repere * CFrame.new(caisse[1], caisse[2] + caisse[4] / 2, caisse[3])
			* CFrame.Angles(0, math.rad(hasardDeco:NextNumber(-15, 15)), 0), bois, Enum.Material.WoodPlanks)
	end
	local tonneau = bloc("Tonneau", Vector3.new(4, 3.2, 3.2), repere * CFrame.new(10, 3.2, 6) * CFrame.Angles(0, 0, math.rad(90)),
		bois, Enum.Material.Wood, Enum.PartType.Cylinder)

	-- articles exposés sur le comptoir, aux couleurs de la boutique
	for i, cle in Config.LISTE_OEUFS do
		local x = -7.5 + (i - 1) * 5
		bloc("Coussin", Vector3.new(3, 0.6, 3), repere * CFrame.new(x, 6, -2), Color3.fromRGB(150, 40, 60), Enum.Material.Fabric)
		bloc("Article" .. cle, Vector3.new(2.6, 2.6, 2.6), repere * CFrame.new(x, 7.6, -2), Color3.fromRGB(130, 122, 115),
			Enum.Material.Rock, Enum.PartType.Ball)
		for c = 1, 3 do
			local cristal = bloc("Cristal", Vector3.new(0.6, 1.6, 0.6), repere * CFrame.new(x + (c - 2) * 0.6, 8.9, -2.6)
				* CFrame.Angles(0, 0, math.rad((c - 2) * 25)), Config.OEUFS[cle].couleur, Enum.Material.Neon)
			cristal.CanCollide = false
		end
	end

	-- point d'arrivée (pour le bouton « Boutique »)
	local arrivee = bloc("Arrivee", Vector3.new(4, 1, 4), repere * CFrame.new(0, 1, -12), bois, Enum.Material.Wood)
	arrivee.Transparency = 1
	arrivee.CanCollide = false

	local bouton = Instance.new("ProximityPrompt")
	bouton.ActionText = "Ouvrir la boutique"
	bouton.ObjectText = "Géodes"
	bouton.MaxActivationDistance = 14
	bouton.RequiresLineOfSight = false
	bouton.Parent = comptoir
	bouton.Triggered:Connect(function(joueur)
		evOuvrirBoutique:FireClient(joueur)
	end)
end

creerStand(Vector3.new(70, 0, 0))
