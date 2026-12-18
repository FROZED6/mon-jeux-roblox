-- Boutique de géodes sur la place centrale, et ouverture des géodes.
-- Le stock change toutes les 5 minutes. Une géode achetée ou trouvée arrive dans les mains du joueur :
-- il clique pour l'ouvrir quand il veut.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local MessagingService = game:GetService("MessagingService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local ModelesOeufs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModelesOeufs"))
local Lanterne = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Lanterne"))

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
local evNouveauStock = evenement("NouveauStock") -- serveur -> tous : grand affichage du nouveau stock
local evAchatReussi = evenement("AchatReussi") -- serveur -> joueur : achat validé
local evOuvrirGeode = evenement("OuvrirGeode") -- joueur -> serveur : ouvrir une géode du sac
local evPrendrePet = evenement("PrendrePet") -- joueur -> serveur : prendre un pet du sac dans ses mains (ou le ranger)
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
			if not Config.STOCK_ILLIMITE then
				local stock = Config.stockDuCycle(cycle)
				evNouveauStock:FireAllClients(stock)
				evChat:FireAllClients("[Boutique] Nouveau stock !", false)
			end
		end
	end
end)

-- ===== Annonces dans tous les serveurs =====
pcall(function()
	MessagingService:SubscribeAsync("AnnonceGlobale", function(message)
		evAnnonce:FireAllClients(message.Data.texte, message.Data.rarete, message.Data.details)
	end)
end)

-- ===== Ouverture d'une géode =====
local occupe = {}
local donnerOutilPet -- défini plus bas (pet donné dans la barre du bas)

local function ouvrirGeode(joueur, cle)
	local geode = Config.oeufInfos(cle)
	local stats = joueur:FindFirstChild("leaderstats")
	local inventaire = joueur:FindFirstChild("Inventaire")
	stats.Oeufs.Value += 1

	local evenement = Config.evenementActuel()
	local pet = Config.tirer(geode, Config.effetBonus(joueur, "Chance") + (joueur:GetAttribute("PassChance") and 0.3 or 0) + (evenement and evenement.chanceOeufs or 0))
	-- taille au hasard : de Mini à Titan (4 fois un personnage, extrêmement rare)
	local taille = Config.tirerTaille(Config.effetBonus(joueur, "Taille"))
	local nomComplet = Config.nomAvecTaille(pet.nom, taille)
	-- suppression automatique (réglée dans le Sac) : les raretés cochées ne vont pas dans le sac,
	-- sauf les grandes tailles (Géant et plus) qu'on garde toujours. On rend un peu d'argent à la place.
	local ordreRarete = Config.RARETES[pet.rarete].ordre
	local supprime = string.find(joueur:GetAttribute("AutoSuppr") or "", "," .. ordreRarete .. ",", 1, true) ~= nil and taille.echelle < 1.8
	if supprime then
		stats.Argent.Value += math.floor((geode.prix or 0) * 0.15)
	else
		local compteur = inventaire:FindFirstChild(nomComplet)
		if not compteur then
			compteur = Instance.new("IntValue")
			compteur.Name = nomComplet
			compteur.Parent = inventaire
		end
		compteur.Value += 1
	end
	local index = joueur:FindFirstChild("Index")
	if index and not index:FindFirstChild(pet.nom) then
		local v = Instance.new("BoolValue")
		v.Name = pet.nom
		v.Value = true
		v.Parent = index
	end

	evOeuf:FireClient(joueur, nomComplet, pet.rarete, cle, supprime)
	if not supprime then
		task.delay(3.5, function()
			if joueur.Parent then
				donnerOutilPet(joueur, nomComplet, true)
			end
		end)
	end

	-- une taille énorme compte comme une rareté plus haute pour les annonces
	local ordre = Config.RARETES[pet.rarete].ordre
	if taille.echelle >= 3 then
		ordre += 3
	elseif taille.echelle >= 2.4 then
		ordre += 2
	elseif taille.echelle >= 1.8 then
		ordre += 1
	end
	local texte = joueur.DisplayName .. " a obtenu " .. Config.nomAffiche(nomComplet) .. " (" .. pet.rarete .. ") !"
	-- détails pour que chaque morceau (pet, taille, rareté) ait sa propre couleur à l'écran
	local details = { joueur = joueur.DisplayName, pet = Config.nomAffiche(pet.nom), taille = taille.nom }
	if ordre >= ANNONCE_TOUS_SERVEURS then
		local ok = pcall(function()
			MessagingService:PublishAsync("AnnonceGlobale", { texte = texte, rarete = pet.rarete, details = details })
		end)
		if not ok then
			evAnnonce:FireAllClients(texte, pet.rarete, details)
		end
	elseif ordre >= ANNONCE_SERVEUR then
		evAnnonce:FireAllClients(texte, pet.rarete, details)
	end
end

-- Œufs premium (Robux) : Robux.server (achat validé) ou la galerie (test admin) demandent l'ouverture ici
do
	local ServerStorage = game:GetService("ServerStorage")
	local evPremium = ServerStorage:FindFirstChild("OuvrirOeufPremium") or Instance.new("BindableEvent")
	evPremium.Name = "OuvrirOeufPremium"
	evPremium.Parent = ServerStorage
	evPremium.Event:Connect(function(joueur, cle)
		if typeof(cle) == "string" and Config.OEUFS_PREMIUM[cle] and joueur.Parent and joueur:FindFirstChild("Inventaire") then
			ouvrirGeode(joueur, cle)
		end
	end)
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
	-- anti-triche : on achète seulement en étant devant la boutique
	local stand = workspace:FindFirstChild("BoutiqueOeufs")
	local zone = stand and stand:FindFirstChild("ZoneBoutique", true)
	local racine = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart")
	if zone and (not racine or (racine.Position - zone.Position).Magnitude > 45) then
		return
	end

	local requis = Config.rebirthRequis(cle)
	if Config.rebirthsDe(joueur) < requis then
		evNotif:FireClient(joueur, "Cet œuf se débloque au rebirth " .. requis .. " !")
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
		local manque = geode.prix - stats.Argent.Value
		local suffixes, i = { "", "K", "M", "B", "T" }, 1
		while manque >= 1000 and i < #suffixes do
			manque /= 1000
			i += 1
		end
		evNotif:FireClient(joueur, "Pas assez d'argent ! Il te manque " .. (i == 1 and tostring(math.ceil(manque)) or string.format("%.1f%s", manque, suffixes[i])) .. " $")
		return
	end

	stats.Argent.Value -= geode.prix
	joueur:SetAttribute("Achats_" .. cle, achats + 1)
	local geodes = joueur:FindFirstChild("Geodes")
	if geodes then
		local compteur = geodes:FindFirstChild(cle)
		if not compteur then
			compteur = Instance.new("IntValue")
			compteur.Name = cle
			compteur.Parent = geodes
		end
		compteur.Value += 1
	end
	evAchatReussi:FireClient(joueur, cle)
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
	if Config.nombrePets(joueur) >= Config.capaciteSac(joueur) then
		evNotif:FireClient(joueur, "Ton sac est plein (" .. Config.capaciteSac(joueur) .. " pets) ! Fusionne ou supprime des pets (menu Sac).")
		return
	end
	occupe[joueur] = true
	compteur.Value -= 1
	ouvrirGeode(joueur, cle)
	task.delay(0.5, function()
		occupe[joueur] = nil
	end)
end)

-- ===== Géodes dans les mains =====
-- Chaque sorte de géode possédée devient un objet tenu en main (dans la barre d'objets).
-- Cliquer avec la géode en main l'ouvre.
local function ouvrirDepuisLaMain(joueur, cle)
	if occupe[joueur] then
		return
	end
	local geodes = joueur:FindFirstChild("Geodes")
	local compteur = geodes and geodes:FindFirstChild(cle)
	if not compteur or compteur.Value <= 0 then
		return
	end
	local place = Config.capaciteSac(joueur) - Config.nombrePets(joueur)
	if place <= 0 then
		evNotif:FireClient(joueur, "Ton sac est plein (" .. Config.capaciteSac(joueur) .. " pets) ! Fusionne ou supprime des pets (menu Sac).")
		return
	end
	occupe[joueur] = true
	-- avec le pass « Triple œuf », on en ouvre jusqu'à 3 d'un coup
	local nombre = math.min(joueur:GetAttribute("PassTriple") and 3 or 1, compteur.Value, place)
	for _ = 1, nombre do
		compteur.Value -= 1
		ouvrirGeode(joueur, cle)
	end
	task.delay(0.8, function()
		occupe[joueur] = nil
	end)
end

local function creerOutil(joueur, cle)
	local geode = Config.OEUFS[cle]
	local outil = Instance.new("Tool")
	outil.Name = geode.nom
	outil.CanBeDropped = false
	outil.RequiresHandle = true
	outil.ToolTip = "Clique pour ouvrir"
	outil:SetAttribute("Geode", cle)
	local modele = ModelesOeufs.creer(geode.style, 1.8, nil, false)
	local poignee = modele.PrimaryPart
	poignee.Name = "Handle"
	for _, morceau in modele:GetChildren() do
		morceau.Parent = outil
	end
	modele:Destroy()
	outil.Grip = CFrame.new(0, -0.3, 0.4) * CFrame.Angles(0, math.rad(180), 0)
	outil.Activated:Connect(function()
		ouvrirDepuisLaMain(joueur, cle)
	end)
	outil.Parent = joueur:FindFirstChildOfClass("Backpack")
	return outil
end

local function trouverOutil(joueur, cle)
	for _, endroit in { joueur:FindFirstChildOfClass("Backpack"), joueur.Character } do
		if endroit then
			for _, outil in endroit:GetChildren() do
				if outil:IsA("Tool") and outil:GetAttribute("Geode") == cle then
					return outil
				end
			end
		end
	end
end

local function synchroniserOutils(joueur)
	local geodes = joueur:FindFirstChild("Geodes")
	if not geodes or not joueur:FindFirstChildOfClass("Backpack") then
		return
	end
	for _, cle in Config.LISTE_OEUFS do
		local compteur = geodes:FindFirstChild(cle)
		local nombre = compteur and compteur.Value or 0
		local outil = trouverOutil(joueur, cle)
		if nombre > 0 then
			outil = outil or creerOutil(joueur, cle)
			outil.Name = Config.OEUFS[cle].nom .. " x" .. nombre
		elseif outil then
			outil:Destroy()
		end
	end
end

local function surveillerGeodes(joueur)
	local geodes = joueur:WaitForChild("Geodes", 30)
	if not geodes then
		return
	end
	local function suivre(compteur)
		compteur.Changed:Connect(function()
			synchroniserOutils(joueur)
		end)
	end
	for _, compteur in geodes:GetChildren() do
		suivre(compteur)
	end
	geodes.ChildAdded:Connect(function(compteur)
		suivre(compteur)
		synchroniserOutils(joueur)
	end)
	joueur.CharacterAdded:Connect(function()
		task.wait(0.5)
		synchroniserOutils(joueur)
	end)
	synchroniserOutils(joueur)
end

Players.PlayerAdded:Connect(surveillerGeodes)

-- ===== Prendre un pet dans ses mains =====
-- Depuis le sac, le joueur prend un pet : il le tient en 3D dans ses mains (il est dans la barre du bas).
-- Redemander le même pet le range dans le sac.
local ModelesPets = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModelesPets"))
local MAX_PETS_EN_MAIN = 3
local function outilsPets(joueur)
	local liste = {}
	for _, endroit in { joueur:FindFirstChildOfClass("Backpack"), joueur.Character } do
		if endroit then
			for _, outil in endroit:GetChildren() do
				if outil:IsA("Tool") and outil:GetAttribute("Pet") then
					table.insert(liste, outil)
				end
			end
		end
	end
	return liste
end
-- donne le pet « nom » dans la barre du bas (outil tenu en main). Renvoie l'outil, ou nil s'il n'y a pas de place.
function donnerOutilPet(joueur, nom, silencieux)
	local infos = Config.PETS_PAR_NOM[nom]
	local inventaire = joueur:FindFirstChild("Inventaire")
	local compteur = inventaire and inventaire:FindFirstChild(nom)
	if not infos or not compteur or compteur.Value <= 0 then
		return nil
	end
	-- pas plus d'outils de ce pet que d'exemplaires libres (ceux posés dans l'enclos ne comptent pas)
	local poses = 0
	local dossierPoses = joueur:FindFirstChild("PetsEnclos")
	for _, v in dossierPoses and dossierPoses:GetChildren() or {} do
		if v.Value == nom then
			poses += 1
		end
	end
	local deja = outilsPets(joueur)
	local memes = 0
	for _, outil in deja do
		if outil:GetAttribute("Pet") == nom then
			memes += 1
		end
	end
	if memes + poses >= compteur.Value then
		if not silencieux then
			evNotif:FireClient(joueur, "Tous tes « " .. nom .. " » sont déjà sortis.")
		end
		return nil
	end
	if #deja >= MAX_PETS_EN_MAIN then
		if not silencieux then
			evNotif:FireClient(joueur, "Tu peux tenir " .. MAX_PETS_EN_MAIN .. " pets à la fois au maximum.")
		end
		return nil
	end
	local outil = Instance.new("Tool")
	outil.Name = nom
	outil.CanBeDropped = false
	outil.RequiresHandle = true
	outil.ToolTip = "Clique dans ton enclos pour le poser"
	outil:SetAttribute("Pet", nom)
	-- dans les mains, un pet garde une taille raisonnable (même un Titan)
	local echelle = math.clamp(0.45 * infos.taille, 0.3, 0.9)
	local modele = ModelesPets.creer(infos.couleur or Config.RARETES[infos.rarete].couleur, echelle, infos.forme, infos)
	local corps = modele.PrimaryPart
	corps.Name = "Handle"
	for _, morceau in modele:GetDescendants() do
		if morceau:IsA("BasePart") then
			morceau.Anchored = false
			morceau.CanCollide = false
			morceau.Massless = true
			if morceau ~= corps then
				local soudure = Instance.new("WeldConstraint")
				soudure.Part0 = corps
				soudure.Part1 = morceau
				soudure.Parent = morceau
			end
		end
	end
	for _, morceau in modele:GetChildren() do
		morceau.Parent = outil
	end
	modele:Destroy()
	-- tenu devant soi, au même endroit qu'avant, mais retourné : il regarde dans la même direction que toi
	-- (dos contre toi, la tête vers l'avant), plus face à toi
	outil.Grip = CFrame.new(0, -0.2, -0.6 * echelle)
	-- cliquer avec le pet en main : on le pose dans son enclos (seulement là)
	outil.Activated:Connect(function()
		local poser = ServerStorage:FindFirstChild("PoserPetEnclos")
		if not poser then
			return
		end
		local ok, message = poser:Invoke(joueur, nom)
		if ok then
			outil:Destroy()
		elseif message then
			evNotif:FireClient(joueur, message)
		end
	end)
	outil.Parent = joueur:FindFirstChildOfClass("Backpack")
	-- s'il n'en a plus (vendu, échangé...), l'outil disparaît
	compteur.Changed:Connect(function(v)
		if v <= 0 and outil.Parent then
			outil:Destroy()
		end
	end)
	return outil
end

-- les autres scripts (enclos : « reprendre » un pet) donnent un pet en main par ici
local donnerEnMain = ServerStorage:FindFirstChild("DonnerPetEnMain") or Instance.new("BindableFunction")
donnerEnMain.Name = "DonnerPetEnMain"
donnerEnMain.OnInvoke = function(joueur, nom)
	return donnerOutilPet(joueur, nom, true) ~= nil
end
donnerEnMain.Parent = ServerStorage

evPrendrePet.OnServerEvent:Connect(function(joueur, nom)
	if typeof(nom) ~= "string" then
		return
	end
	-- redemander un pet qu'on tient déjà le range dans le sac
	for _, outil in outilsPets(joueur) do
		if outil:GetAttribute("Pet") == nom then
			outil:Destroy()
			return
		end
	end
	donnerOutilPet(joueur, nom, false)
end)
for _, joueur in Players:GetPlayers() do
	task.spawn(surveillerGeodes, joueur)
end

Players.PlayerRemoving:Connect(function(joueur)
	occupe[joueur] = nil
end)

-- ===== Le stand de la boutique sur la place =====
-- ===== Pépin, le gnome des géodes (marchand fait de formes arrondies, animé) =====
local RunService = game:GetService("RunService")

local function creerMarchand(repere, parent)
	local modele = Instance.new("Model")
	modele.Name = "Marchand"
	local morceaux = {} -- { partie, groupe, position locale }
	local PEAU = Color3.fromRGB(240, 190, 150)
	local BARBE = Color3.fromRGB(245, 245, 240)
	local CHAPEAU = Color3.fromRGB(110, 60, 180)
	local TUNIQUE = Color3.fromRGB(60, 120, 90)
	local TABLIER = Color3.fromRGB(150, 100, 60)
	local CUIR = Color3.fromRGB(80, 50, 35)

	local function piece(nom, groupe, taille, position, couleur, options)
		options = options or {}
		local p = Instance.new("Part")
		p.Name = nom
		p.Size = taille
		p.Color = couleur
		p.Material = options.matiere or Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CastShadow = options.ombre ~= false
		p.Transparency = options.transparence or 0
		if options.forme ~= "bloc" and options.forme ~= "cylindre" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = options.forme == "cone" and Enum.MeshType.FileMesh or Enum.MeshType.Sphere
			if options.forme == "cone" then
				mesh.MeshId = "rbxasset://fonts/rightarm.mesh"
			end
			mesh.Parent = p
		elseif options.forme == "cylindre" then
			p.Shape = Enum.PartType.Cylinder
		end
		p.Parent = modele
		local rotation = options.rotation or Vector3.zero
		table.insert(morceaux, { p, groupe, CFrame.new(position) * CFrame.Angles(math.rad(rotation.X), math.rad(rotation.Y), math.rad(rotation.Z)) })
		return p
	end

	-- jambes et bottes
	for _, x in { -0.8, 0.8 } do
		piece("Botte", "corps", Vector3.new(1.3, 1, 1.8), Vector3.new(x, 0.5, -0.2), CUIR)
		piece("Jambe", "corps", Vector3.new(1, 1.6, 1), Vector3.new(x, 1.5, 0), Color3.fromRGB(70, 60, 90))
	end
	-- gros ventre, tunique, tablier et ceinture
	piece("Ventre", "corps", Vector3.new(3.4, 3.4, 3), Vector3.new(0, 3.6, 0), TUNIQUE)
	piece("Tablier", "corps", Vector3.new(2.6, 2.8, 1), Vector3.new(0, 3.3, -1.15), TABLIER)
	piece("Ceinture", "corps", Vector3.new(3.45, 0.45, 3.05), Vector3.new(0, 3.3, 0), CUIR)
	piece("Boucle", "corps", Vector3.new(0.7, 0.55, 0.3), Vector3.new(0, 3.3, -1.55), Color3.fromRGB(230, 190, 70), { forme = "bloc", matiere = Enum.Material.Metal })
	piece("Poche", "corps", Vector3.new(0.9, 0.7, 0.3), Vector3.new(0.6, 2.7, -1.62), TABLIER:Lerp(Color3.new(0, 0, 0), 0.2))
	piece("Gemme", "corps", Vector3.new(0.35, 0.5, 0.35), Vector3.new(0.6, 3.1, -1.65), Color3.fromRGB(180, 120, 255), { matiere = Enum.Material.Neon })
	-- tête
	piece("Tete", "tete", Vector3.new(2.6, 2.4, 2.4), Vector3.new(0, 0, 0), PEAU)
	piece("Nez", "tete", Vector3.new(0.9, 0.8, 0.9), Vector3.new(0, -0.15, -1.25), Color3.fromRGB(240, 150, 130))
	for _, x in { -0.55, 0.55 } do
		piece("Oeil", "tete", Vector3.new(0.38, 0.5, 0.2), Vector3.new(x, 0.35, -1.12), Color3.fromRGB(25, 20, 30))
		piece("Reflet", "tete", Vector3.new(0.12, 0.15, 0.1), Vector3.new(x + 0.07, 0.45, -1.22), Color3.new(1, 1, 1))
		piece("Sourcil", "tete", Vector3.new(0.7, 0.22, 0.3), Vector3.new(x * 1.1, 0.75, -1.05), BARBE, { rotation = Vector3.new(0, 0, -x * 18) })
		piece("Oreille", "tete", Vector3.new(0.4, 0.8, 0.6), Vector3.new(x * 2.45, 0.1, 0), PEAU, { rotation = Vector3.new(0, 0, -x * 30) })
	end
	-- grande barbe et moustache
	piece("Barbe", "tete", Vector3.new(2.6, 2.6, 1.4), Vector3.new(0, -1.3, -0.75), BARBE)
	piece("BoutBarbe", "tete", Vector3.new(1.5, 1.6, 1), Vector3.new(0, -2.4, -0.85), BARBE)
	piece("MoustacheG", "tete", Vector3.new(1.2, 0.45, 0.5), Vector3.new(-0.55, -0.55, -1.2), BARBE, { rotation = Vector3.new(0, 0, 15) })
	piece("MoustacheD", "tete", Vector3.new(1.2, 0.45, 0.5), Vector3.new(0.55, -0.55, -1.2), BARBE, { rotation = Vector3.new(0, 0, -15) })
	-- chapeau pointu avec une améthyste qui brille au bout
	piece("BordChapeau", "tete", Vector3.new(3.2, 0.5, 3.2), Vector3.new(0, 1.0, 0), CHAPEAU:Lerp(Color3.new(0, 0, 0), 0.2), { forme = "cylindre", rotation = Vector3.new(0, 0, 90) })
	piece("Chapeau1", "tete", Vector3.new(2.6, 1.4, 2.6), Vector3.new(0, 1.7, 0.1), CHAPEAU, { forme = "cylindre", rotation = Vector3.new(0, 0, 90) })
	piece("Chapeau2", "tete", Vector3.new(1.9, 1.3, 1.9), Vector3.new(0, 2.85, 0.35), CHAPEAU, { forme = "cylindre", rotation = Vector3.new(-8, 0, 90) })
	piece("Chapeau3", "tete", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 3.9, 0.75), CHAPEAU, { forme = "cylindre", rotation = Vector3.new(-18, 0, 90) })
	piece("Chapeau4", "tete", Vector3.new(0.6, 1, 0.6), Vector3.new(0, 4.75, 1.25), CHAPEAU, { forme = "cylindre", rotation = Vector3.new(-30, 0, 90) })
	piece("Ruban", "tete", Vector3.new(0.45, 2.65, 2.65), Vector3.new(0, 1.45, 0.1), Color3.fromRGB(230, 190, 70), { forme = "cylindre", rotation = Vector3.new(0, 0, 90) })
	local pierreChapeau = piece("Amethyste", "tete", Vector3.new(0.7, 0.9, 0.7), Vector3.new(0, 5.35, 1.6), Color3.fromRGB(200, 130, 255), { matiere = Enum.Material.Neon })
	local lumiere = Instance.new("PointLight")
	lumiere.Color = Color3.fromRGB(200, 140, 255)
	lumiere.Range = 10
	lumiere.Brightness = 1
	lumiere.Parent = pierreChapeau
	-- bras : le gauche tient une géode qui brille, le droit fait coucou
	piece("Epaule", "brasG", Vector3.new(1.1, 1.1, 1.1), Vector3.new(0, 0, 0), TUNIQUE)
	piece("Bras", "brasG", Vector3.new(0.9, 1.8, 0.9), Vector3.new(0, -0.9, -0.3), TUNIQUE, { rotation = Vector3.new(30, 0, 0) })
	piece("Main", "brasG", Vector3.new(0.9, 0.9, 0.9), Vector3.new(0, -1.7, -0.9), PEAU)
	piece("GeodeMain", "brasG", Vector3.new(1.3, 1.3, 1.3), Vector3.new(0, -1.25, -1.5), Color3.fromRGB(110, 105, 115), { matiere = Enum.Material.Slate })
	piece("CristalMain", "brasG", Vector3.new(0.5, 0.9, 0.5), Vector3.new(0, -0.6, -1.55), Color3.fromRGB(120, 220, 255), { matiere = Enum.Material.Neon })
	piece("Epaule", "brasD", Vector3.new(1.1, 1.1, 1.1), Vector3.new(0, 0, 0), TUNIQUE)
	piece("Bras", "brasD", Vector3.new(0.9, 1.8, 0.9), Vector3.new(0, -0.9, 0), TUNIQUE)
	piece("Main", "brasD", Vector3.new(0.95, 0.95, 0.95), Vector3.new(0, -1.85, 0), PEAU)

	modele.Parent = parent

	-- nom au-dessus de la tête
	local tete = modele:FindFirstChild("Tete")
	local etiquette = Instance.new("BillboardGui")
	etiquette.Size = UDim2.fromOffset(240, 60)
	etiquette.StudsOffset = Vector3.new(0, 6.6, 0)
	etiquette.MaxDistance = 80
	etiquette.Parent = tete
	local nom = Instance.new("TextLabel")
	nom.Size = UDim2.fromScale(1, 0.6)
	nom.BackgroundTransparency = 1
	nom.Font = Enum.Font.LuckiestGuy
	nom.TextScaled = true
	nom.Text = "Pépin"
	nom.TextColor3 = Color3.fromRGB(220, 180, 255)
	nom.TextStrokeTransparency = 0
	nom.Parent = etiquette
	local titre = nom:Clone()
	titre.Position = UDim2.fromScale(0, 0.6)
	titre.Size = UDim2.fromScale(1, 0.4)
	titre.Text = "Gnome des œufs"
	titre.TextColor3 = Color3.fromRGB(255, 230, 160)
	titre.Parent = etiquette

	-- animation : il respire, regarde le joueur le plus proche et fait coucou de temps en temps
	local POSITION_TETE = Vector3.new(0, 6.6, -0.1)
	local POSITION_BRAS_G = Vector3.new(-2, 4.6, -0.2)
	local POSITION_BRAS_D = Vector3.new(2, 4.6, -0.2)
	local regard = 0
	local prochainCoucou = os.clock() + 4
	local accumulateur = 0
	RunService.Heartbeat:Connect(function(dt)
		accumulateur += dt
		if accumulateur < 1 / 20 or not modele.Parent then
			return
		end
		accumulateur = 0
		local t = os.clock()
		local souffle = math.sin(t * 2) * 0.08
		-- tourner la tête vers le joueur le plus proche
		local cible, meilleure = nil, 40
		for _, joueur in Players:GetPlayers() do
			local racine = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart")
			if racine then
				local d = (racine.Position - repere.Position).Magnitude
				if d < meilleure then
					cible, meilleure = racine.Position, d
				end
			end
		end
		local voulu = 0
		if cible then
			local localCible = repere:PointToObjectSpace(cible)
			voulu = math.clamp(math.atan2(-localCible.X, -localCible.Z), -0.8, 0.8)
		end
		regard += (voulu - regard) * 0.2
		-- coucou
		local angleCoucou = 0
		local depuis = t - prochainCoucou
		if depuis > 0 then
			if depuis < 2 then
				angleCoucou = 1
			else
				prochainCoucou = t + math.random(5, 9)
			end
		end
		local corps = CFrame.new(0, souffle, 0)
		local groupes = {
			corps = corps,
			tete = corps * CFrame.new(POSITION_TETE) * CFrame.Angles(math.sin(t * 1.3) * 0.04, regard, math.sin(t * 0.9) * 0.05),
			brasG = corps * CFrame.new(POSITION_BRAS_G) * CFrame.Angles(math.rad(-25) + math.sin(t * 2) * 0.05, 0, math.rad(-8)),
			brasD = corps * CFrame.new(POSITION_BRAS_D) * CFrame.Angles(0, 0, angleCoucou * (math.rad(150) + math.sin(t * 10) * 0.35) + math.rad(8)),
		}
		local liste, cframes = {}, {}
		for _, m in morceaux do
			table.insert(liste, m[1])
			table.insert(cframes, repere * groupes[m[2]] * m[3])
		end
		workspace:BulkMoveTo(liste, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end)
	return modele
end

-- habits et accessoires du marchand, faits en pièces et soudés au corps
-- (chapeau à large bord, grande barbe, tablier de cuir, ceinture, sacoche, pendentif en cristal)
local function habillerMarchand(marchand)
	local tete = marchand:FindFirstChild("Head")
	local torse = marchand:FindFirstChild("UpperTorso")
	local bas = marchand:FindFirstChild("LowerTorso")
	if not (tete and torse and bas) then
		return
	end
	local function piece(nom, taille, cf, couleur, matiere, accroche, forme)
		local p = Instance.new("Part")
		p.Name = nom
		p.Size = taille
		p.CFrame = cf
		p.Color = couleur
		p.Material = matiere or Enum.Material.SmoothPlastic
		if forme then
			p.Shape = forme
		end
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.Anchored = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		local soudure = Instance.new("WeldConstraint")
		soudure.Part0 = accroche
		soudure.Part1 = p
		soudure.Parent = p
		p.Parent = marchand
		return p
	end
	local h = tete.Size
	local cfT = tete.CFrame
	local couche = CFrame.Angles(0, 0, math.rad(90)) -- pour poser un cylindre à plat
	local FEUTRE = Color3.fromRGB(60, 40, 75)
	local OR = Color3.fromRGB(225, 185, 80)
	local BARBE = Color3.fromRGB(235, 232, 225)
	-- chapeau
	piece("BordChapeau", Vector3.new(0.18, h.X * 2.3, h.X * 2.3), cfT * CFrame.new(0, h.Y * 0.42, 0) * couche, FEUTRE, Enum.Material.Fabric, tete, Enum.PartType.Cylinder)
	piece("Chapeau", Vector3.new(h.Y * 0.85, h.X * 1.15, h.X * 1.15), cfT * CFrame.new(0, h.Y * 0.85, 0) * couche, FEUTRE, Enum.Material.Fabric, tete, Enum.PartType.Cylinder)
	piece("RubanChapeau", Vector3.new(0.22, h.X * 1.18, h.X * 1.18), cfT * CFrame.new(0, h.Y * 0.56, 0) * couche, OR, Enum.Material.Metal, tete, Enum.PartType.Cylinder)
	piece("CristalChapeau", Vector3.new(0.3, 0.3, 0.12), cfT * CFrame.new(0, h.Y * 0.56, -h.Z * 0.6) * CFrame.Angles(0, 0, math.rad(45)),
		Color3.fromRGB(160, 110, 245), Enum.Material.Neon, tete)
	-- barbe et moustache
	piece("Barbe", Vector3.new(h.X * 0.8, h.Y * 0.75, h.Z * 0.35), cfT * CFrame.new(0, -h.Y * 0.45, -h.Z * 0.42), BARBE, Enum.Material.Fabric, tete)
	piece("PointeBarbe", Vector3.new(h.X * 0.5, h.Y * 0.4, h.Z * 0.28), cfT * CFrame.new(0, -h.Y * 0.95, -h.Z * 0.4), BARBE, Enum.Material.Fabric, tete)
	piece("Moustache", Vector3.new(h.X * 0.75, h.Y * 0.14, h.Z * 0.18), cfT * CFrame.new(0, -h.Y * 0.1, -h.Z * 0.55), BARBE, Enum.Material.Fabric, tete)
	-- tablier de cuir, ceinture et boucle dorée
	local t = torse.Size
	piece("Tablier", Vector3.new(t.X * 0.8, t.Y * 0.95, 0.12), torse.CFrame * CFrame.new(0, -t.Y * 0.05, -t.Z / 2 - 0.06), Color3.fromRGB(130, 85, 50), Enum.Material.Leather, torse)
	piece("Ceinture", Vector3.new(t.X * 1.04, 0.3, t.Z * 1.06), torse.CFrame * CFrame.new(0, -t.Y * 0.45, 0), Color3.fromRGB(45, 30, 22), Enum.Material.Leather, torse)
	piece("Boucle", Vector3.new(0.4, 0.34, 0.1), torse.CFrame * CFrame.new(0, -t.Y * 0.45, -t.Z * 0.55), OR, Enum.Material.Metal, torse)
	-- pendentif en cristal
	piece("Pendentif", Vector3.new(0.32, 0.32, 0.12), torse.CFrame * CFrame.new(0, t.Y * 0.2, -t.Z / 2 - 0.15) * CFrame.Angles(0, 0, math.rad(45)),
		Color3.fromRGB(90, 200, 255), Enum.Material.Neon, torse)
	-- sacoche sur la hanche
	local b = bas.Size
	piece("Sacoche", Vector3.new(0.5, 0.8, 0.9), bas.CFrame * CFrame.new(b.X / 2 + 0.25, -0.1, 0), Color3.fromRGB(110, 70, 40), Enum.Material.Leather, bas)
	piece("RabatSacoche", Vector3.new(0.55, 0.3, 0.95), bas.CFrame * CFrame.new(b.X / 2 + 0.27, 0.25, 0), Color3.fromRGB(85, 55, 32), Enum.Material.Leather, bas)
end

local function creerStand(position)
	local stand = Instance.new("Model")
	stand.Name = "BoutiqueOeufs"
	stand.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- toujours chez le joueur : bouton Boutique et zone marchent de loin
	stand.Parent = workspace

	-- le stand regarde vers le centre de la place : l'avant est vers -Z
	local repere = CFrame.lookAt(position, Vector3.new(0, position.Y, 0))

	local function bloc(nom, taille, cframeLocal, couleur, matiere, forme)
		local p = Instance.new("Part")
		p.Name = nom
		p.Size = taille
		p.CFrame = repere * cframeLocal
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

	local bois = Color3.fromRGB(170, 120, 75)
	local boisFonce = Color3.fromRGB(110, 72, 45)
	local toitCouleur = Color3.fromRGB(90, 55, 140)
	local violet = Color3.fromRGB(150, 90, 230)
	local blanc = Color3.fromRGB(248, 244, 236)

	-- structure : plancher, murs et toit qui se touchent exactement
	bloc("Plancher", Vector3.new(24, 1, 16), CFrame.new(0, 0.5, 0), boisFonce, Enum.Material.WoodPlanks)
	bloc("MurFond", Vector3.new(24, 12, 1), CFrame.new(0, 7, 7.5), bois, Enum.Material.WoodPlanks)
	bloc("MurGauche", Vector3.new(1, 12, 15), CFrame.new(-11.5, 7, -0.5), bois, Enum.Material.WoodPlanks)
	bloc("MurDroit", Vector3.new(1, 12, 15), CFrame.new(11.5, 7, -0.5), bois, Enum.Material.WoodPlanks)
	bloc("Toit", Vector3.new(26, 1, 18), CFrame.new(0, 13.5, -0.5), toitCouleur, Enum.Material.SmoothPlastic)
	bloc("BordToit", Vector3.new(26.4, 1.4, 0.6), CFrame.new(0, 13.5, -9.6), boisFonce, Enum.Material.Wood)

	-- comptoir entre les deux murs
	local comptoir = bloc("Comptoir", Vector3.new(22, 4, 2), CFrame.new(0, 3, -6.5), bois, Enum.Material.WoodPlanks)
	bloc("DessusComptoir", Vector3.new(22, 0.5, 2.8), CFrame.new(0, 5.25, -6.6), blanc, Enum.Material.Marble)
	bloc("Plinthe", Vector3.new(22, 0.6, 0.3), CFrame.new(0, 1.3, -7.6), boisFonce, Enum.Material.Wood)

	-- petit auvent court d'une seule couleur, avec un liseré doré
	local debutAuvent, finAuvent = Vector3.new(0, 13, -9.9), Vector3.new(0, 12, -12.2)
	local longueur = (finAuvent - debutAuvent).Magnitude
	local milieuAuvent = (debutAuvent + finAuvent) / 2
	bloc("Auvent", Vector3.new(26, 0.3, longueur), CFrame.lookAt(milieuAuvent, finAuvent), violet:Lerp(Color3.new(0, 0, 0), 0.2), Enum.Material.Fabric)
	bloc("BordAuvent", Vector3.new(26, 0.5, 0.3), CFrame.new(finAuvent + Vector3.new(0, -0.2, 0)), Color3.fromRGB(230, 185, 70), Enum.Material.Metal)

	-- socle en pierre sous le stand, avec une marche devant
	bloc("Socle", Vector3.new(30, 0.8, 24), CFrame.new(0, 0.1, -2), Color3.fromRGB(150, 146, 140), Enum.Material.Slate)
	bloc("Marche", Vector3.new(26, 0.4, 3), CFrame.new(0, -0.1, -15.2), Color3.fromRGB(150, 146, 140), Enum.Material.Slate)
	-- barrière invisible : on ne peut pas entrer derrière le comptoir
	local barriere = bloc("Barriere", Vector3.new(24, 14, 16.5), CFrame.new(0, 7.5, -0.5), blanc, Enum.Material.SmoothPlastic)
	barriere.Transparency = 1
	barriere.CanQuery = false

	-- enseigne posée sur le toit : grand panneau arrondi en haut (comme un œuf), cadre doré avec des ampoules,
	-- fond violet, « ŒUFS » en grand et « BOUTIQUE » dessous, deux beaux œufs sur des socles dorés de chaque côté
	local OR_E = Color3.fromRGB(240, 192, 70)
	local VIOLET_E = Color3.fromRGB(88, 50, 150)
	for _, x in { -6, 6 } do
		bloc("PiedEnseigne", Vector3.new(0.8, 2.6, 0.8), CFrame.new(x, 15.1, -8.4), boisFonce, Enum.Material.Wood)
	end
	local enseigne = bloc("Enseigne", Vector3.new(18, 5, 0.6), CFrame.new(0, 18.4, -8.6), VIOLET_E, Enum.Material.SmoothPlastic)
	-- haut arrondi : un demi-disque couché derrière le panneau (dépasse au-dessus)
	bloc("ArcEnseigne", Vector3.new(0.6, 9, 9), CFrame.new(0, 20.6, -8.6) * CFrame.Angles(0, math.rad(90), 0), VIOLET_E, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	bloc("CadreEnseigne", Vector3.new(19, 6, 0.4), CFrame.new(0, 18.4, -8.25), OR_E, Enum.Material.Metal)
	bloc("CadreArc", Vector3.new(0.4, 10, 10), CFrame.new(0, 20.6, -8.25) * CFrame.Angles(0, math.rad(90), 0), OR_E, Enum.Material.Metal, Enum.PartType.Cylinder)
	-- ampoules tout autour (bas et côtés du panneau, puis le long de l'arc)
	local function ampoule(x, y)
		local a = bloc("Ampoule", Vector3.new(0.45, 0.45, 0.45), CFrame.new(x, y, -8.95), Color3.fromRGB(255, 236, 170), Enum.Material.Neon, Enum.PartType.Ball)
		a.CanCollide = false
	end
	for k = 0, 10 do
		ampoule(-8.6 + k * 1.72, 16.15)
	end
	for _, x in { -9.1, 9.1 } do
		for k = 0, 2 do
			ampoule(x, 16.9 + k * 1.3)
		end
	end
	for k = 1, 9 do
		local a = math.rad(k * 18)
		ampoule(math.cos(a) * 4.75, 20.6 + math.sin(a) * 4.75)
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = enseigne
	local titre = Instance.new("TextLabel")
	titre.Size = UDim2.fromScale(0.9, 0.7)
	titre.Position = UDim2.fromScale(0.05, 0.02)
	titre.BackgroundTransparency = 1
	titre.Text = "ŒUFS"
	titre.TextColor3 = Color3.new(1, 1, 1)
	titre.Font = Enum.Font.LuckiestGuy
	titre.TextScaled = true
	local degrade = Instance.new("UIGradient")
	degrade.Rotation = 90
	degrade.Color = ColorSequence.new(Color3.fromRGB(255, 245, 200), Color3.fromRGB(255, 196, 70))
	degrade.Parent = titre
	local trait = Instance.new("UIStroke")
	trait.Thickness = 4
	trait.Color = Color3.fromRGB(50, 20, 80)
	trait.Parent = titre
	titre.Parent = gui
	local sous = Instance.new("TextLabel")
	sous.Size = UDim2.fromScale(0.6, 0.24)
	sous.Position = UDim2.fromScale(0.2, 0.72)
	sous.BackgroundTransparency = 1
	sous.Text = "BOUTIQUE"
	sous.TextColor3 = Color3.fromRGB(220, 200, 255)
	sous.Font = Enum.Font.LuckiestGuy
	sous.TextScaled = true
	local traitSous = Instance.new("UIStroke")
	traitSous.Thickness = 2.5
	traitSous.Color = Color3.fromRGB(40, 15, 70)
	traitSous.Parent = sous
	sous.Parent = gui
	-- un œuf dessiné dans l'arc (au-dessus du titre)
	local guiArc = Instance.new("SurfaceGui")
	guiArc.Face = Enum.NormalId.Left
	guiArc.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	guiArc.PixelsPerStud = 30
	guiArc.LightInfluence = 0
	local arc = stand:FindFirstChild("ArcEnseigne")
	if arc then
		guiArc.Parent = arc
		local oeuf = Instance.new("Frame")
		oeuf.AnchorPoint = Vector2.new(0.5, 0.5)
		oeuf.Position = UDim2.fromScale(0.5, 0.26)
		oeuf.Size = UDim2.fromScale(0.2, 0.26)
		oeuf.BackgroundColor3 = Color3.fromRGB(255, 240, 215)
		oeuf.Parent = guiArc
		local rond = Instance.new("UICorner")
		rond.CornerRadius = UDim.new(0.5, 0)
		rond.Parent = oeuf
		local traitOeuf = Instance.new("UIStroke")
		traitOeuf.Thickness = 3
		traitOeuf.Color = OR_E
		traitOeuf.Parent = oeuf
		for _, tache in { { 0.35, 0.55, Color3.fromRGB(255, 140, 200) }, { 0.66, 0.35, Color3.fromRGB(120, 200, 255) }, { 0.6, 0.72, Color3.fromRGB(140, 230, 140) } } do
			local f = Instance.new("Frame")
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Position = UDim2.fromScale(tache[1], tache[2])
			f.Size = UDim2.fromScale(0.24, 0.17)
			f.BackgroundColor3 = tache[3]
			f.Parent = oeuf
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(1, 0)
			c.Parent = f
		end
	end
	-- deux beaux œufs sur des socles dorés, de chaque côté de l'enseigne
	for i, x in { -11.6, 11.6 } do
		bloc("SocleOeufToit", Vector3.new(1.2, 2.6, 2.6), CFrame.new(x, 14.6, -8.2) * CFrame.Angles(0, 0, math.rad(90)), OR_E, Enum.Material.Metal, Enum.PartType.Cylinder)
		local cle = Config.LISTE_OEUFS[i == 1 and 8 or 16]
		if cle and Config.OEUFS[cle] then
			ModelesOeufs.creer(Config.OEUFS[cle].style, 3.2, repere * CFrame.new(x, 17, -8.2), true).Parent = stand
		end
	end

	-- étagères au fond avec des géodes exposées
	local function geodeDeco(cframeLocal, matiere, taille)
		local modele = ModelesOeufs.creer(matiere, taille, repere * cframeLocal, true)
		modele.Parent = stand
	end
	-- 2 étagères de 7 œufs : les 14 premiers œufs de la boutique
	for rang, hauteur in { 6.5, 10 } do
		bloc("Etagere", Vector3.new(21, 0.5, 2.4), CFrame.new(0, hauteur, 5.8), boisFonce, Enum.Material.Wood)
		for i = 1, 7 do
			local cle = Config.LISTE_OEUFS[(rang - 1) * 7 + i]
			if cle then
				geodeDeco(CFrame.new(-8.4 + (i - 1) * 2.8, hauteur + 1.1, 5.8), Config.OEUFS[cle].style, 1.6)
			end
		end
	end
	-- deux belles géodes aux bouts du comptoir (le milieu reste libre pour voir le marchand)
	for i, cle in { Config.LISTE_OEUFS[1], Config.LISTE_OEUFS[#Config.LISTE_OEUFS] } do
		local x = i == 1 and -8 or 8
		bloc("Coussin", Vector3.new(3, 0.5, 2.4), CFrame.new(x, 5.75, -6.6), Color3.fromRGB(120, 40, 70), Enum.Material.Fabric)
		geodeDeco(CFrame.new(x, 7.4, -6.6), Config.OEUFS[cle].style, 2.6)
	end

	-- le marchand derrière le comptoir : un vrai personnage Roblox (le gnome si ça ne marche pas)
	local okPersonnage = pcall(function()
		-- un personnage à nous (pas l'avatar par défaut) : peau, manches violettes, pantalon brun
		local description = Instance.new("HumanoidDescription")
		local PEAU = Color3.fromRGB(234, 184, 146)
		description.HeadColor = PEAU
		description.TorsoColor = Color3.fromRGB(88, 52, 120)
		description.LeftArmColor = Color3.fromRGB(110, 66, 150)
		description.RightArmColor = Color3.fromRGB(110, 66, 150)
		description.LeftLegColor = Color3.fromRGB(78, 56, 40)
		description.RightLegColor = Color3.fromRGB(78, 56, 40)
		description.HeightScale = 1.08
		description.WidthScale = 1.05
		description.DepthScale = 1.05
		local marchand = Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
		marchand.Name = "Marchand"
		local humanoide = marchand:FindFirstChildOfClass("Humanoid")
		humanoide.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		marchand.HumanoidRootPart.Anchored = true
		-- il se tient sur une petite estrade derrière le comptoir, pour qu'on le voie bien
		bloc("EstradeMarchand", Vector3.new(8, 2.2, 4), CFrame.new(0, 1.6, -3.4), boisFonce, Enum.Material.WoodPlanks)
		marchand:PivotTo(repere * CFrame.new(0, 2.7 + humanoide.HipHeight + marchand.HumanoidRootPart.Size.Y / 2, -3.4))
		habillerMarchand(marchand)
		marchand.Parent = stand
		local animateur = humanoide:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoide)
		local repos = Instance.new("Animation")
		repos.AnimationId = "rbxassetid://507766388"
		local piste = animateur:LoadAnimation(repos)
		piste.Looped = true
		piste:Play()
		-- nom au-dessus de la tête
		local etiquette = Instance.new("BillboardGui")
		etiquette.Size = UDim2.fromOffset(240, 46)
		etiquette.StudsOffset = Vector3.new(0, 3.2, 0)
		etiquette.MaxDistance = 80
		etiquette.Parent = marchand:FindFirstChild("Head")
		local nom = Instance.new("TextLabel")
		nom.Size = UDim2.fromScale(1, 1)
		nom.BackgroundTransparency = 1
		nom.Font = Enum.Font.LuckiestGuy
		nom.TextScaled = true
		nom.Text = "Le marchand d'œufs"
		nom.TextColor3 = Color3.fromRGB(255, 230, 160)
		nom.TextStrokeTransparency = 0
		nom.Parent = etiquette
	end)
	if not okPersonnage then
		creerMarchand(repere * CFrame.new(0, 1, 2), stand)
	end

	-- lanternes suspendues aux coins du toit
	for _, x in { -12, 12 } do
		bloc("Chaine", Vector3.new(0.2, 1.5, 0.2), CFrame.new(x, 12.25, -9.3), Color3.fromRGB(50, 50, 55), Enum.Material.Metal)
		Lanterne.creer(repere * CFrame.new(x, 10.4, -9.3), stand, 1)
	end

	-- point d'arrivée (pour le bouton « Boutique »)
	local arrivee = bloc("Arrivee", Vector3.new(4, 1, 4), CFrame.new(0, 1, -14), bois, Enum.Material.Wood)
	arrivee.Transparency = 1
	arrivee.CanCollide = false

	-- zone au sol devant le comptoir, grande et lumineuse : on marche dedans et la boutique s'ouvre (géré côté joueur)
	local ZoneLumineuse = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ZoneLumineuse"))
	ZoneLumineuse.creer(repere * CFrame.new(0, 0.5, -15.5), 11, Color3.fromRGB(255, 190, 60), "BOUTIQUE", "Entre dans le cercle", stand, "ZoneBoutique")

	-- guirlande de fanions colorés sous l'auvent
	local FANIONS = { Color3.fromRGB(240, 80, 90), Color3.fromRGB(255, 200, 70), Color3.fromRGB(90, 200, 120), Color3.fromRGB(80, 160, 240), Color3.fromRGB(190, 110, 240) }
	for k = 0, 14 do
		local xa, xb = -12 + k * 1.6, -12 + (k + 1) * 1.6
		local ya, yb = 12.3 - math.sin(k / 15 * math.pi) * 0.7, 12.3 - math.sin((k + 1) / 15 * math.pi) * 0.7
		local a, b = Vector3.new(xa, ya, -12.15), Vector3.new(xb, yb, -12.15)
		local corde = bloc("Corde", Vector3.new(0.1, 0.1, (b - a).Magnitude + 0.05), CFrame.lookAt((a + b) / 2, b), Color3.fromRGB(90, 70, 50), Enum.Material.Fabric)
		corde.CanCollide = false
	end
	for k = 0, 15 do
		local x = -12 + k * 1.6
		local fanion = bloc("Fanion", Vector3.new(1.1, 1.1, 0.08), CFrame.new(x, 11.55 - math.sin(k / 15 * math.pi) * 0.7, -12.15) * CFrame.Angles(0, 0, math.rad(45)),
			FANIONS[k % #FANIONS + 1], Enum.Material.Fabric)
		fanion.CanCollide = false
	end
	-- caisses d'œufs de chaque côté du comptoir
	for _, x in { -14.2, 14.2 } do
		bloc("Caisse", Vector3.new(3.4, 2.4, 3.4), CFrame.new(x, 1.7, -10.5) * CFrame.Angles(0, math.rad(x > 0 and 8 or -8), 0), boisFonce, Enum.Material.WoodPlanks)
		bloc("Paille", Vector3.new(3, 0.3, 3), CFrame.new(x, 2.95, -10.5), Color3.fromRGB(220, 190, 110), Enum.Material.Fabric)
		for k = 0, 2 do
			local cle = Config.LISTE_OEUFS[(x > 0 and 4 or 1) + k]
			geodeDeco(CFrame.new(x - 0.9 + k * 0.9, 3.75, -10.5 + (k % 2) * 0.6), Config.OEUFS[cle].style, 1.3)
		end
	end
	-- deux grands œufs rares qui tournent sur des colonnes, de chaque côté du stand
	local grandsOeufs = {}
	for i, x in { -16.5, 16.5 } do
		bloc("Colonne", Vector3.new(3, 3.2, 3), CFrame.new(x, 1.9, -5), Color3.fromRGB(225, 220, 210), Enum.Material.Marble)
		bloc("ChapeauColonne", Vector3.new(3.6, 0.5, 3.6), CFrame.new(x, 3.75, -5), Color3.fromRGB(230, 185, 70), Enum.Material.Metal)
		local cle = Config.LISTE_OEUFS[i == 1 and #Config.LISTE_OEUFS or 23]
		local modele = ModelesOeufs.creer(Config.OEUFS[cle].style, 4.2, repere * CFrame.new(x, 6.4, -5), true)
		modele.Parent = stand
		table.insert(grandsOeufs, modele)
	end

	-- tout le stand est 30 % plus grand (il faisait petit et vide sur la grande place)
	stand.WorldPivot = repere
	pcall(function()
		stand:ScaleTo(1.3)
	end)
	task.spawn(function()
		local bases = {}
		for k, m in grandsOeufs do
			bases[k] = m:GetPivot()
		end
		while true do
			local t = os.clock()
			for k, m in grandsOeufs do
				m:PivotTo(bases[k] * CFrame.new(0, math.sin(t * 1.5 + k) * 0.4, 0) * CFrame.Angles(0, t * 0.8, 0))
			end
			task.wait(0.05)
		end
	end)
end

-- hauteur du dessus de la place (donnée par le script Monde une fois la place construite)
local function hauteurPlace()
	while workspace:GetAttribute("HauteurPlace") == nil do
		task.wait(0.1)
	end
	return workspace:GetAttribute("HauteurPlace")
end
-- entre deux entrées de la place (angle 67,5°), pour ne pas boucher un chemin
creerStand(Vector3.new(math.sin(math.rad(67.5)) * 102, hauteurPlace() - 0.25, math.cos(math.rad(67.5)) * 102))

-- ===== Gradins des œufs =====
-- Dehors, juste à côté de la boutique : trois marches en pierre sombre, et sur chaque marche dix socles
-- avec l'œuf qui flotte et tourne au-dessus, et une plaque avec son prix. On s'approche d'un socle
-- et la boutique s'ouvre directement sur cet œuf.
task.spawn(function()
	local CollectionService = game:GetService("CollectionService")
	local V = Config.VITRINE_OEUFS
	local a = math.rad(V.angle)
	local avant = Vector3.new(math.sin(a), 0, math.cos(a)) * V.rayon
	-- -Z du repère regarde la place ; +Z part vers l'extérieur (les marches montent en s'éloignant)
	local repere = CFrame.lookAt(avant, Vector3.new(0, 0, 0)) * CFrame.Angles(0, math.pi, 0)
	local vitrine = Instance.new("Model")
	vitrine.Name = "GradinsOeufs"
	pcall(function()
		vitrine.LevelOfDetail = Enum.ModelLevelOfDetail.StreamingMesh
	end)
	vitrine.Parent = workspace
	local function bloc(nom, taille, cf, couleur, matiere, forme)
		local p = Instance.new("Part")
		p.Name = nom
		p.Anchored = true
		p.Size = taille
		p.CFrame = repere * cf
		p.Color = couleur
		p.Material = matiere or Enum.Material.SmoothPlastic
		if forme then
			p.Shape = forme
		end
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = vitrine
		return p
	end
	local MARCHE = Color3.fromRGB(88, 92, 112)
	local MARCHE_CLAIR = Color3.fromRGB(122, 128, 150)
	local SOCLE = Color3.fromRGB(56, 58, 74)
	local SOCLE_CLAIR = Color3.fromRGB(96, 100, 124)
	local PAR_RANG, ECART, PROF, HAUT = 10, 6.2, 7.6, 1.7
	local largeur = PAR_RANG * ECART + 4
	for rang = 0, 2 do
		local hauteur = HAUT * (rang + 1)
		local z = PROF / 2 + rang * PROF
		bloc("Marche", Vector3.new(largeur, hauteur, PROF), CFrame.new(0, hauteur / 2, z), MARCHE, Enum.Material.Slate)
		bloc("BordMarche", Vector3.new(largeur + 0.1, 0.35, 0.6), CFrame.new(0, hauteur - 0.1, z - PROF / 2 + 0.25), MARCHE_CLAIR, Enum.Material.Slate)
	end
	-- l'arrière fermé, un peu plus haut, et une grande enseigne
	bloc("Fond", Vector3.new(largeur, HAUT * 3 + 2.4, 1.4), CFrame.new(0, (HAUT * 3 + 2.4) / 2, PROF * 3 + 0.7), MARCHE, Enum.Material.Slate)
	local enseigne = bloc("EnseigneOeufs", Vector3.new(26, 4.2, 0.6), CFrame.new(0, HAUT * 3 + 6.2, PROF * 3 + 0.7) * CFrame.Angles(0, math.pi, 0),
		Color3.fromRGB(58, 44, 100))
	for _, x in { -12.5, 12.5 } do
		bloc("PiedEnseigne", Vector3.new(0.8, 4.2, 0.8), CFrame.new(x, HAUT * 3 + 4.1, PROF * 3 + 0.7), Color3.fromRGB(226, 164, 86), Enum.Material.Metal)
	end
	do
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 30
		gui.LightInfluence = 0
		gui.Parent = enseigne
		local fond = Instance.new("Frame")
		fond.Size = UDim2.fromScale(1, 1)
		fond.BackgroundColor3 = Color3.new(1, 1, 1)
		fond.Parent = gui
		local degrade = Instance.new("UIGradient")
		degrade.Rotation = 90
		degrade.Color = ColorSequence.new(Color3.fromRGB(122, 92, 200), Color3.fromRGB(64, 46, 120))
		degrade.Parent = fond
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(0.9, 0.76)
		t.Position = UDim2.fromScale(0.05, 0.12)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.LuckiestGuy
		t.TextScaled = true
		t.Text = "TOUS LES ŒUFS"
		t.TextColor3 = Color3.fromRGB(255, 236, 180)
		t.Parent = fond
		local trait = Instance.new("UIStroke")
		trait.Thickness = 4
		trait.Color = Color3.fromRGB(40, 24, 70)
		trait.Parent = t
	end
	for numero, cle in Config.LISTE_OEUFS do
		local infos = Config.OEUFS[cle]
		local rang = math.floor((numero - 1) / PAR_RANG)
		if infos and rang <= 2 then
			local x = ((numero - 1) % PAR_RANG - (PAR_RANG - 1) / 2) * ECART
			local dessus = HAUT * (rang + 1)
			local z = PROF / 2 + rang * PROF - 0.4
			-- socle : pied large, corps rond, rebord clair en haut
			bloc("PiedSocle", Vector3.new(3.8, 0.5, 3.8), CFrame.new(x, dessus + 0.25, z), SOCLE, Enum.Material.Slate)
			local corps = bloc("CorpsSocle", Vector3.new(1.6, 3.2, 3.2), CFrame.new(x, dessus + 1.3, z) * CFrame.Angles(0, 0, math.rad(90)), SOCLE, Enum.Material.Slate,
				Enum.PartType.Cylinder)
			bloc("RebordSocle", Vector3.new(0.35, 3.6, 3.6), CFrame.new(x, dessus + 2.2, z) * CFrame.Angles(0, 0, math.rad(90)), SOCLE_CLAIR, Enum.Material.Metal,
				Enum.PartType.Cylinder)
			local lueur = bloc("LueurSocle", Vector3.new(0.08, 2.8, 2.8), CFrame.new(x, dessus + 2.4, z) * CFrame.Angles(0, 0, math.rad(90)),
				infos.couleur or Color3.new(1, 1, 1), Enum.Material.Neon, Enum.PartType.Cylinder)
			lueur.Transparency = 0.4
			lueur.CanCollide = false
			-- plaque du prix, sur le devant du socle
			local plaque = bloc("PlaquePrix", Vector3.new(2.7, 0.9, 0.2), CFrame.new(x, dessus + 1.15, z - 1.62), Color3.fromRGB(40, 40, 54))
			plaque.CanCollide = false
			local gui = Instance.new("SurfaceGui")
			gui.Face = Enum.NormalId.Front
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.PixelsPerStud = 60
			gui.LightInfluence = 0
			gui.Parent = plaque
			local fondPlaque = Instance.new("Frame")
			fondPlaque.Size = UDim2.fromScale(1, 1)
			fondPlaque.BackgroundColor3 = Color3.fromRGB(32, 32, 44)
			fondPlaque.Parent = gui
			Instance.new("UICorner", fondPlaque).CornerRadius = UDim.new(0.3, 0)
			local piece = Instance.new("Frame")
			piece.AnchorPoint = Vector2.new(0, 0.5)
			piece.Position = UDim2.fromScale(0.08, 0.5)
			piece.Size = UDim2.fromScale(0.24, 0.62)
			piece.SizeConstraint = Enum.SizeConstraint.RelativeYY
			piece.BackgroundColor3 = Color3.fromRGB(255, 205, 60)
			piece.Parent = fondPlaque
			Instance.new("UICorner", piece).CornerRadius = UDim.new(1, 0)
			local prix = Instance.new("TextLabel")
			prix.Position = UDim2.fromScale(0.32, 0.12)
			prix.Size = UDim2.fromScale(0.62, 0.76)
			prix.BackgroundTransparency = 1
			prix.Font = Enum.Font.FredokaOne
			prix.TextScaled = true
			prix.Text = Config.abreger(infos.prix)
			prix.TextColor3 = Color3.new(1, 1, 1)
			prix.Parent = fondPlaque
			-- l'œuf qui flotte et tourne au-dessus (animé chez chaque joueur)
			local oeuf = ModelesOeufs.creer(infos.style, 2.7, repere * CFrame.new(x, dessus + 4.2, z) * CFrame.Angles(0, math.pi, 0), true)
			oeuf.Name = "Oeuf_" .. cle
			oeuf:SetAttribute("Phase", numero * 0.7)
			oeuf.Parent = vitrine
			CollectionService:AddTag(oeuf, "ObjetFlottant")
			-- on s'approche : la boutique s'ouvre sur cet œuf
			local invite = Instance.new("ProximityPrompt")
			invite.ActionText = "Voir"
			invite.ObjectText = infos.nom
			invite.HoldDuration = 0
			invite.MaxActivationDistance = 8
			invite.RequiresLineOfSight = false
			invite.Parent = corps
			invite.Triggered:Connect(function(joueur)
				evOuvrirBoutique:FireClient(joueur, cle)
			end)
		end
	end
end)
