-- Boutique d'œufs sur la place centrale.
-- Le stock change toutes les 5 minutes. Acheter un œuf l'ouvre tout de suite.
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
			evNotif:FireAllClients("🥚 La boutique d'œufs a un nouveau stock !")
			local stock = Config.stockDuCycle(cycle)
			local morceaux = {}
			for _, cle in Config.LISTE_OEUFS do
				if stock[cle] > 0 then
					table.insert(morceaux, Config.OEUFS[cle].nom .. " x" .. stock[cle])
				end
			end
			evChat:FireAllClients("🥚 [Boutique] Nouveau stock : " .. table.concat(morceaux, ", "), stock.Cosmique > 0)
		end
	end
end)

-- ===== Annonces dans tous les serveurs =====
pcall(function()
	MessagingService:SubscribeAsync("AnnonceGlobale", function(message)
		evAnnonce:FireAllClients(message.Data.texte, message.Data.rarete)
	end)
end)

-- ===== Achat et ouverture =====
local occupe = {}

evAcheter.OnServerEvent:Connect(function(joueur, cle)
	local oeuf = Config.OEUFS[cle]
	if typeof(cle) ~= "string" or not oeuf or occupe[joueur] then
		return
	end
	local stats = joueur:FindFirstChild("leaderstats")
	local inventaire = joueur:FindFirstChild("Inventaire")
	if not stats or not inventaire then
		return
	end

	local cycle = verifierCycle(joueur)
	local stock = Config.stockDuCycle(cycle)[cle]
	local achats = joueur:GetAttribute("Achats_" .. cle) or 0
	if achats >= stock then
		evNotif:FireClient(joueur, "Plus de stock ! Reviens au prochain renouvellement.")
		return
	end
	if stats.Argent.Value < oeuf.prix then
		evNotif:FireClient(joueur, "Pas assez d'argent ! Il te faut " .. oeuf.prix .. " $")
		return
	end

	occupe[joueur] = true
	stats.Argent.Value -= oeuf.prix
	stats.Oeufs.Value += 1
	joueur:SetAttribute("Achats_" .. cle, achats + 1)

	local pet = Config.tirer(oeuf)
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

	task.delay(0.5, function()
		occupe[joueur] = nil
	end)
end)

Players.PlayerRemoving:Connect(function(joueur)
	occupe[joueur] = nil
end)

-- ===== Le stand de la boutique sur la place =====
local function creerStand(position)
	local stand = Instance.new("Model")
	stand.Name = "BoutiqueOeufs"
	stand.Parent = workspace

	local function bloc(nom, taille, cframe, couleur, matiere)
		local p = Instance.new("Part")
		p.Name = nom
		p.Size = taille
		p.CFrame = cframe
		p.Anchored = true
		p.Color = couleur
		p.Material = matiere
		p.TopSurface = Enum.SurfaceType.Smooth
		p.Parent = stand
		return p
	end

	-- le stand regarde vers le point d'apparition
	local repere = CFrame.lookAt(position, Vector3.new(0, position.Y, 0))
	local bois = Color3.fromRGB(140, 95, 55)
	bloc("Comptoir", Vector3.new(14, 4, 4), repere * CFrame.new(0, 2, 0), bois, Enum.Material.Wood)
	for _, x in { -6.5, 6.5 } do
		bloc("Poteau", Vector3.new(1, 10, 1), repere * CFrame.new(x, 5, 1.5), bois, Enum.Material.Wood)
	end
	local toit = bloc("Toit", Vector3.new(16, 1, 7), repere * CFrame.new(0, 10.5, 0.5) * CFrame.Angles(math.rad(-12), 0, 0),
		Color3.fromRGB(230, 80, 80), Enum.Material.Fabric)

	-- œufs décoratifs sur le comptoir, aux couleurs de la boutique
	for i, cle in Config.LISTE_OEUFS do
		local oeuf = bloc("Oeuf" .. cle, Vector3.new(2, 2, 2), repere * CFrame.new(-4.5 + (i - 1) * 3, 5.2, 0),
			Config.OEUFS[cle].couleur, Enum.Material.SmoothPlastic)
		local forme = Instance.new("SpecialMesh")
		forme.MeshType = Enum.MeshType.Sphere
		forme.Scale = Vector3.new(1, 1.3, 1)
		forme.Parent = oeuf
	end

	local enseigne = Instance.new("BillboardGui")
	enseigne.Size = UDim2.fromOffset(260, 60)
	enseigne.StudsOffset = Vector3.new(0, 3, 0)
	enseigne.MaxDistance = 120
	enseigne.Parent = toit
	local titre = Instance.new("TextLabel")
	titre.Size = UDim2.fromScale(1, 1)
	titre.BackgroundTransparency = 1
	titre.Text = "🥚 BOUTIQUE D'ŒUFS"
	titre.TextColor3 = Color3.new(1, 1, 1)
	titre.TextStrokeTransparency = 0.2
	titre.Font = Enum.Font.FredokaOne
	titre.TextScaled = true
	titre.Parent = enseigne

	-- point d'arrivée (pour le bouton « Boutique »)
	bloc("Arrivee", Vector3.new(4, 1, 4), repere * CFrame.new(0, 1, -10), bois, Enum.Material.Wood)
	stand.Arrivee.Transparency = 1
	stand.Arrivee.CanCollide = false

	local bouton = Instance.new("ProximityPrompt")
	bouton.ActionText = "Ouvrir la boutique"
	bouton.ObjectText = "Œufs"
	bouton.MaxActivationDistance = 12
	bouton.RequiresLineOfSight = false
	bouton.Parent = stand.Comptoir
	bouton.Triggered:Connect(function(joueur)
		evOuvrirBoutique:FireClient(joueur)
	end)
end

creerStand(Vector3.new(70, 0, 0))
