-- Données des joueurs + classements au centre de la carte.
-- Sauvegarde l'argent, les œufs ouverts et le temps de jeu,
-- et publie le top 100 mondial pour les 3 grands panneaux.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))

-- ===== Nettoyage des vieux scripts de test =====
-- Un ancien script resté dans le fichier Studio (la boule mineuse) créait un 2e « leaderstats »,
-- ce qui empêchait de dépenser son argent. On le supprime au démarrage.
local ServerScriptService = game:GetService("ServerScriptService")
local dossierServeur = script.Parent
-- si le dossier « Server » est en fait un vieux script (ancienne version), on l'arrête
if dossierServeur:IsA("BaseScript") then
	warn("Ancien script « Server » arrêté")
	dossierServeur.Enabled = false
end
for _, objet in ServerScriptService:GetDescendants() do
	if objet:IsA("BaseScript") and objet ~= dossierServeur and not objet:IsDescendantOf(dossierServeur) then
		warn("Ancien script supprimé :", objet:GetFullName())
		objet.Enabled = false
		objet:Destroy()
	end
end
-- et on supprime la boule, le rocher et le coffre dès qu'ils apparaissent
local VIEUX_OBJETS = { PetMineur = true, Rocher = true, Coffre = true }
for _, objet in workspace:GetChildren() do
	if VIEUX_OBJETS[objet.Name] then
		objet:Destroy()
	end
end
workspace.ChildAdded:Connect(function(objet)
	if VIEUX_OBJETS[objet.Name] then
		task.defer(function()
			objet:Destroy()
		end)
	end
end)

local MISE_A_JOUR = 30 -- secondes entre deux mises à jour des classements
local TAILLE_TOP = 100

local sauvegarde = DataStoreService:GetDataStore("Joueurs_v1")

-- les 3 classements sont regroupés côte à côte, entre deux entrées de la place (en face du point d'apparition),
-- plus petits qu'avant, avec un liseré néon discret
local ANGLE_CLASSEMENTS, RAYON_CLASSEMENTS = 157.5, 73 -- (panneaux plus petits : les 3 tiennent entre les deux allées sans les boucher)
local ECART_CLASSEMENTS = 9.1 -- degrés entre deux panneaux (les cadres se touchent)
local CLASSEMENTS = {
	{ cle = "Temps", titre = "TOP PLAYTIME", couleur = Color3.fromRGB(90, 190, 255), cote = -1 },
	{ cle = "Argent", titre = "TOP MONEY", couleur = Color3.fromRGB(255, 200, 50), cote = 0 },
	{ cle = "Oeufs", titre = "TOP EGGS OPENED", couleur = Color3.fromRGB(190, 120, 255), cote = 1 },
}

for _, c in CLASSEMENTS do
	c.store = DataStoreService:GetOrderedDataStore("Top_" .. c.cle .. "_v1")
end

-- ===== Format des nombres =====

local function formaterNombre(n)
	return Config.abreger(n)
end

local function formaterTemps(secondes)
	local heures = math.floor(secondes / 3600)
	local minutes = math.floor((secondes % 3600) / 60)
	if heures > 0 then
		return heures .. " h " .. minutes .. " min"
	end
	return minutes .. " min"
end

local FORMATS = { Argent = formaterNombre, Temps = formaterTemps, Oeufs = formaterNombre }

-- ===== Données des joueurs =====
local tempsDeJeu = {} -- [joueur] = secondes

local chargesOk = {} -- [joueur] = true si sa sauvegarde a bien été lue

local function chargerJoueur(joueur)
	-- on essaie plusieurs fois de lire la sauvegarde
	local ok, donnees
	for essai = 1, 4 do
		ok, donnees = pcall(function()
			return sauvegarde:GetAsync(tostring(joueur.UserId))
		end)
		if ok then
			break
		end
		-- dans Studio sans l'accès aux services API : inutile de réessayer (les joueurs attendaient 10 secondes pour rien)
		local texte = string.lower(tostring(donnees))
		if texte:find("studio", 1, true) or texte:find("403", 1, true) or texte:find("access", 1, true) then
			break
		end
		task.wait(essai)
	end
	if ok then
		chargesOk[joueur] = true
	else
		-- IMPORTANT : si la lecture a échoué, on ne sauvegarde jamais ce joueur,
		-- sinon on écraserait sa vraie partie avec une partie vide.
		warn("Chargement impossible (dans Studio : Paramètres du jeu > Sécurité > Activer l'accès de Studio aux services API) :", donnees)
		joueur:SetAttribute("SauvegardeOff", true)
		donnees = nil
	end
	donnees = donnees or {}

	-- un seul leaderstats : on enlève ceux créés par d'anciens scripts
	for _, ancien in joueur:GetChildren() do
		if ancien.Name == "leaderstats" then
			ancien:Destroy()
		end
	end
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	joueur.ChildAdded:Connect(function(enfant)
		if enfant.Name == "leaderstats" and enfant ~= stats then
			task.defer(function()
				enfant:Destroy()
			end)
		end
	end)

	local argent = Instance.new("NumberValue")
	argent.Name = "Argent"
	argent.Value = donnees.Argent or 0
	argent.Parent = stats

	local oeufs = Instance.new("IntValue")
	oeufs.Name = "Oeufs"
	oeufs.Value = donnees.Oeufs or 0
	oeufs.Parent = stats

	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"
	rebirths.Value = donnees.Rebirths or 0
	rebirths.Parent = stats
	-- meilleure arme achetée (numéro dans Config.ARMES)
	-- l'arme est gardée par son nom (la liste des armes a grandi) ; les vieilles sauvegardes n'ont que l'ancien numéro
	-- la liste des armes (avec ton pack Sword) doit être prête avant de retrouver l'arme par son nom
	Config.appliquerListeArmes(game:GetService("ReplicatedStorage"):WaitForChild("ListeArmes", 20))
	local numeroArme = donnees.ArmeNom and Config.numeroArme(donnees.ArmeNom)
	if not numeroArme and donnees.Arme then
		numeroArme = Config.numeroArme(Config.ANCIENNES_ARMES[donnees.Arme] or "") or 1
	end
	joueur:SetAttribute("Arme", numeroArme or 1)
	-- arme tenue en main : n'importe laquelle de celles déjà achetées (par défaut la meilleure)
	local equipee = donnees.ArmeEquipeeNom and Config.numeroArme(donnees.ArmeEquipeeNom)
	joueur:SetAttribute("ArmeEquipee", math.clamp(equipee or numeroArme or 1, 1, numeroArme or 1))
	-- auras gagnées dans les coffres du boss (gardées pour toujours) et celle qui est équipée
	local nomsAuras = {}
	for _, nom in typeof(donnees.Auras) == "table" and donnees.Auras or {} do
		if typeof(nom) == "string" and Config.AURAS_PAR_NOM[nom] then
			table.insert(nomsAuras, nom)
		end
	end
	joueur:SetAttribute("Auras", table.concat(nomsAuras, ","))
	joueur:SetAttribute("AuraEquipee", typeof(donnees.AuraEquipee) == "string" and donnees.AuraEquipee or "")

	tempsDeJeu[joueur] = donnees.Temps or 0

	-- Inventaire des pets : un compteur par pet obtenu
	local inventaire = Instance.new("Folder")
	inventaire.Name = "Inventaire"
	-- (les pets renommés en nouvelles espèces sont convertis ici)
	local petsCharges = {}
	for nom, nombre in donnees.Pets or {} do
		local actuel = Config.nomActuel(nom)
		petsCharges[actuel] = (petsCharges[actuel] or 0) + nombre
	end
	for nom, nombre in petsCharges do
		local compteur = Instance.new("IntValue")
		compteur.Name = nom
		compteur.Value = nombre
		compteur.Parent = inventaire
	end
	-- premier pet offert aux nouveaux joueurs
	if #inventaire:GetChildren() == 0 then
		local taupe = Instance.new("IntValue")
		taupe.Name = "Petite taupe"
		taupe.Value = 1
		taupe.Parent = inventaire
	end
	inventaire.Parent = joueur

	-- Index : tous les pets déjà obtenus au moins une fois (même s'ils ne sont plus dans le sac)
	local index = Instance.new("Folder")
	index.Name = "Index"
	local function decouvrir(nom)
		local infos = Config.PETS_PAR_NOM[nom]
		local base = infos and infos.base or nom
		if not index:FindFirstChild(base) then
			local v = Instance.new("BoolValue")
			v.Name = base
			v.Value = true
			v.Parent = index
		end
	end
	for _, nom in donnees.Index or {} do
		decouvrir(Config.nomActuel(nom))
	end
	for _, compteur in inventaire:GetChildren() do
		decouvrir(compteur.Name)
	end
	index.Parent = joueur

	-- Géodes trouvées en fouillant, pas encore ouvertes
	local geodes = Instance.new("Folder")
	geodes.Name = "Geodes"
	for cle, nombre in donnees.Geodes or {} do
		local compteur = Instance.new("IntValue")
		compteur.Name = cle
		compteur.Value = nombre
		compteur.Parent = geodes
	end
	geodes.Parent = joueur

	-- Points (P) : 1 par minute de jeu, pour les bonus permanents
	local points = Instance.new("IntValue")
	points.Name = "Points"
	points.Value = math.max(0, math.floor(tonumber(donnees.Points) or 0))
	points.Parent = joueur

	-- Améliorations achetées dans la base
	local ameliorations = Instance.new("Folder")
	ameliorations.Name = "Ameliorations"
	local socles = Instance.new("IntValue")
	socles.Name = "Socles"
	socles.Value = donnees.Socles or 1
	socles.Parent = ameliorations
	local piliers = Instance.new("IntValue")
	piliers.Name = "Piliers" -- piliers (présentoirs) débloqués : 1 au départ, on achète les suivants sur le panneau
	piliers.Value = math.max(1, donnees.Piliers or 1)
	piliers.Parent = ameliorations
	local fontaine = Instance.new("BoolValue")
	fontaine.Name = "Fontaine"
	fontaine.Value = donnees.Fontaine or false
	fontaine.Parent = ameliorations
	local vitesse = Instance.new("IntValue")
	vitesse.Name = "Vitesse" -- niveau de vitesse de fouille
	vitesse.Value = donnees.Vitesse or 0
	vitesse.Parent = ameliorations
	local enclos = Instance.new("IntValue")
	enclos.Name = "Enclos" -- niveau de l'enclos (nombre de pets qui se baladent)
	enclos.Value = donnees.Enclos or 0
	enclos.Parent = ameliorations
	local niveauMachine = Instance.new("IntValue")
	niveauMachine.Name = "Machine" -- multiplicateur de la machine à pierres (jusqu'à 100 niveaux)
	niveauMachine.Value = donnees.Machine or 0
	niveauMachine.Parent = ameliorations
	-- pets posés dans l'enclos (ce sont eux qui creusent et remplissent la machine à pierres)
	local petsEnclos = Instance.new("Folder")
	petsEnclos.Name = "PetsEnclos"
	local listePoses = donnees.PetsEnclos
	if typeof(listePoses) ~= "table" then
		-- ancienne sauvegarde : on pose ses meilleurs pets pour qu'il ne perde rien
		listePoses = {}
		local tous = {}
		for _, compteur in inventaire:GetChildren() do
			local infos = Config.PETS_PAR_NOM[compteur.Name]
			if infos then
				for _ = 1, math.min(compteur.Value, 20) do
					table.insert(tous, infos)
				end
			end
		end
		table.sort(tous, function(a, b)
			return Config.plusRare(a, b)
		end)
		for k = 1, math.min(#tous, socles.Value) do
			listePoses[k] = tous[k].nom
		end
	end
	for k, nom in listePoses do
		if typeof(nom) == "string" and Config.PETS_PAR_NOM[nom] then
			local v = Instance.new("StringValue")
			v.Name = string.format("%02d", k)
			v.Value = nom
			v.Parent = petsEnclos
		end
	end
	petsEnclos.Parent = joueur
	-- améliorations permanentes (gardées après un rebirth)
	for _, b in Config.BONUS do
		local v = Instance.new("IntValue")
		v.Name = b.cle
		v.Value = (donnees.Bonus and donnees.Bonus[b.cle]) or 0
		v.Parent = ameliorations
	end
	ameliorations.Parent = joueur

	-- reliques déterrées (texte JSON : liste de { t = type, r = rareté, s = taille, p = poids, pose = présentoir })
	local reliques = Instance.new("StringValue")
	reliques.Name = "Reliques"
	reliques.Value = typeof(donnees.Reliques) == "string" and donnees.Reliques or "[]"
	reliques.Parent = joueur

	-- gains hors ligne : pendant l'absence, on gagne une partie de son argent par seconde (8 heures au maximum)
	local revenu = tonumber(donnees.Revenu) or 0
	joueur:SetAttribute("ArgentParSeconde", revenu)
	joueur:SetAttribute("RevenuCumul", 0)
	joueur:SetAttribute("ArgentStocke", tonumber(donnees.Stocke) or 0) -- argent qui attend dans la machine à cash
	joueur:SetAttribute("VersementsCash", math.max(0, math.floor(tonumber(donnees.Versements) or 0))) -- hauteur de la pile de billets
	-- machine à pierres : Luck vers le prochain palier et palier atteint (gardés à la déconnexion)
	joueur:SetAttribute("LuckMachine", math.max(0, math.floor(tonumber(donnees.LuckMachine) or 0)))
	joueur:SetAttribute("PalierMachine", math.clamp(math.floor(tonumber(donnees.PalierMachine) or 1), 1, #Config.NIVEAUX_PIERRES)) -- une pierre du tier 1 est toujours prête
	if typeof(donnees.Reglages) == "string" and #donnees.Reglages < 500 then
		joueur:SetAttribute("Reglages", donnees.Reglages)
	end
	if tonumber(donnees.BoostReste) and donnees.BoostReste > 0 then
		joueur:SetAttribute("BoostArgent", workspace:GetServerTimeNow() + donnees.BoostReste)
	end
	if donnees.Sauve and revenu > 0 then
		-- le pass « Hors ligne illimité » enlève la limite (2 h de base, 8 h avec le bonus)
		local passIllimite = false
		for _, pass in Config.PASS do
			if pass.cle == "PassHorsLigne" and pass.id ~= 0 then
				local ok, possede = pcall(function()
					return game:GetService("MarketplaceService"):UserOwnsGamePassAsync(joueur.UserId, pass.id)
				end)
				passIllimite = ok and possede == true
			end
		end
		local absence = math.max(0, math.min(os.time() - donnees.Sauve, Config.limiteHorsLigne(joueur, passIllimite)))
		local gain = math.floor(revenu * absence * Config.HORS_LIGNE_TAUX)
		if absence >= 60 and gain > 0 then
			-- les gains hors ligne attendent dans la machine à cash
			joueur:SetAttribute("ArgentStocke", (joueur:GetAttribute("ArgentStocke") or 0) + gain)
			joueur:SetAttribute("VersementsCash", (joueur:GetAttribute("VersementsCash") or 0) + 1)
			joueur:SetAttribute("GainHorsLigne", gain)
			joueur:SetAttribute("AbsenceSecondes", absence)
		end
	end
	-- parcours : moment où chaque parcours redonne sa récompense (le minuteur continue même hors du jeu)
	for _, cle in { "facile", "moyen", "difficile" } do
		joueur:SetAttribute("Parcours_" .. cle, donnees.Parcours and tonumber(donnees.Parcours[cle]) or 0)
	end

	-- favoris (pets protégés) et raretés supprimées automatiquement à l'ouverture
	local favoris = typeof(donnees.Favoris) == "string" and donnees.Favoris or "[]"
	pcall(function()
		local liste = game:GetService("HttpService"):JSONDecode(favoris)
		for k, nom in liste do
			liste[k] = Config.nomActuel(nom)
		end
		favoris = game:GetService("HttpService"):JSONEncode(liste)
	end)
	joueur:SetAttribute("Favoris", favoris)
	-- machine à fusion : elle n'apparaît qu'une fois achetée sur son panneau (nouvelle clé : tout le monde doit l'acheter)
	if donnees.FusionAchetee == true then
		joueur:SetAttribute("FusionDebloquee", true)
	end
	joueur:SetAttribute("AutoSuppr", typeof(donnees.AutoSuppr) == "string" and donnees.AutoSuppr or ",")

	-- cadeau quotidien et roulette
	joueur:SetAttribute("CadeauDernier", donnees.CadeauDernier or 0)
	joueur:SetAttribute("CadeauSerie", donnees.CadeauSerie or 0)
	joueur:SetAttribute("RouletteProchaine", donnees.RouletteProchaine or 0)
	-- achats faits à la boutique pendant le stock en cours : on les garde si on quitte et revient
	-- (le stock est le même dans tous les serveurs et change au même moment)
	if donnees.CycleBoutique and donnees.Achats then
		joueur:SetAttribute("CycleBoutique", donnees.CycleBoutique)
		for cle, nombre in donnees.Achats do
			joueur:SetAttribute("Achats_" .. cle, nombre)
		end
	end

	stats.Parent = joueur
end

local function sauverJoueur(joueur)
	local stats = joueur:FindFirstChild("leaderstats")
	if not stats or not tempsDeJeu[joueur] or not chargesOk[joueur] then
		return
	end
	local donnees = {
		Argent = stats.Argent.Value,
		Oeufs = stats.Oeufs.Value,
		Rebirths = stats:FindFirstChild("Rebirths") and stats.Rebirths.Value or 0,
		Arme = joueur:GetAttribute("Arme") or 1,
		ArmeNom = (Config.ARMES[joueur:GetAttribute("Arme") or 1] or Config.ARMES[1]).nom,
		ArmeEquipeeNom = (Config.ARMES[joueur:GetAttribute("ArmeEquipee") or joueur:GetAttribute("Arme") or 1] or Config.ARMES[1]).nom,
		Temps = tempsDeJeu[joueur],
		Pets = {},
		Auras = string.split(joueur:GetAttribute("Auras") or "", ","),
		AuraEquipee = joueur:GetAttribute("AuraEquipee") or "",
	}
	if donnees.Auras[1] == "" then
		donnees.Auras = {}
	end
	-- temps qui reste au boost x2 (roue, parcours, Robux) : il est gardé si on quitte
	donnees.BoostReste = math.max(0, (joueur:GetAttribute("BoostArgent") or 0) - workspace:GetServerTimeNow())
	-- revenu de base pour les gains hors ligne : sans le boost x2 ni le bonus d'événement (ils ne comptent pas quand on est absent)
	local evenement = Config.evenementActuel()
	donnees.Revenu = (joueur:GetAttribute("ArgentParSeconde") or 0) / (donnees.BoostReste > 0 and 2 or 1) / (evenement and evenement.argent or 1)
	donnees.Sauve = os.time()
	donnees.Stocke = math.floor(joueur:GetAttribute("ArgentStocke") or 0)
	donnees.Versements = math.min(100000, math.floor(joueur:GetAttribute("VersementsCash") or 0))
	donnees.LuckMachine = math.floor(joueur:GetAttribute("LuckMachine") or 0)
	donnees.PalierMachine = math.floor(joueur:GetAttribute("PalierMachine") or 0)
	donnees.Reglages = joueur:GetAttribute("Reglages")
	donnees.Parcours = {}
	for _, cle in { "facile", "moyen", "difficile" } do
		donnees.Parcours[cle] = joueur:GetAttribute("Parcours_" .. cle) or 0
	end
	donnees.Favoris = joueur:GetAttribute("Favoris")
	donnees.FusionAchetee = joueur:GetAttribute("FusionDebloquee") == true
	donnees.AutoSuppr = joueur:GetAttribute("AutoSuppr")
	local reliques = joueur:FindFirstChild("Reliques")
	if reliques then
		donnees.Reliques = reliques.Value
	end
	donnees.Geodes = {}
	local geodes = joueur:FindFirstChild("Geodes")
	if geodes then
		for _, compteur in geodes:GetChildren() do
			donnees.Geodes[compteur.Name] = compteur.Value
		end
	end
	local pointsJoueur = joueur:FindFirstChild("Points")
	if pointsJoueur then
		donnees.Points = pointsJoueur.Value
	end
	local ameliorations = joueur:FindFirstChild("Ameliorations")
	if ameliorations then
		donnees.Socles = ameliorations.Socles.Value
		donnees.Piliers = ameliorations.Piliers.Value
		donnees.Fontaine = ameliorations.Fontaine.Value
		donnees.Vitesse = ameliorations.Vitesse.Value
		donnees.Enclos = ameliorations.Enclos.Value
		donnees.Machine = ameliorations.Machine.Value
	end
	local petsEnclos = joueur:FindFirstChild("PetsEnclos")
	if petsEnclos then
		donnees.PetsEnclos = {}
		for _, v in petsEnclos:GetChildren() do
			table.insert(donnees.PetsEnclos, v.Value)
		end
	end
	if ameliorations then
		donnees.Bonus = {}
		for _, b in Config.BONUS do
			local v = ameliorations:FindFirstChild(b.cle)
			donnees.Bonus[b.cle] = v and v.Value or 0
		end
	end
	donnees.CadeauDernier = joueur:GetAttribute("CadeauDernier")
	donnees.CadeauSerie = joueur:GetAttribute("CadeauSerie")
	donnees.RouletteProchaine = joueur:GetAttribute("RouletteProchaine")
	donnees.CycleBoutique = joueur:GetAttribute("CycleBoutique")
	donnees.Achats = {}
	for nom, valeur in joueur:GetAttributes() do
		local cle = string.match(nom, "^Achats_(.+)$")
		if cle then
			donnees.Achats[cle] = valeur
		end
	end
	local inventaire = joueur:FindFirstChild("Inventaire")
	if inventaire then
		for _, compteur in inventaire:GetChildren() do
			-- on ne garde pas les pets à 0 (fusionnés, dorés ou supprimés)
			if compteur.Value > 0 then
				donnees.Pets[compteur.Name] = compteur.Value
			end
		end
	end
	donnees.Index = {}
	local index = joueur:FindFirstChild("Index")
	if index then
		for _, v in index:GetChildren() do
			table.insert(donnees.Index, v.Name)
		end
	end
	local ok, erreur = pcall(function()
		sauvegarde:SetAsync(tostring(joueur.UserId), donnees)
	end)
	if not ok then
		warn("Sauvegarde impossible :", erreur)
	end
	for _, c in CLASSEMENTS do
		pcall(function()
			c.store:SetAsync(tostring(joueur.UserId), math.floor(donnees[c.cle]))
		end)
	end
end

Players.PlayerAdded:Connect(chargerJoueur)
for _, joueur in Players:GetPlayers() do
	task.spawn(chargerJoueur, joueur)
end

Players.PlayerRemoving:Connect(function(joueur)
	sauverJoueur(joueur)
	tempsDeJeu[joueur] = nil
	chargesOk[joueur] = nil
end)

-- à la fermeture du serveur : on sauve tout le monde en même temps et on attend la fin
game:BindToClose(function()
	local restants = 0
	for _, joueur in Players:GetPlayers() do
		restants += 1
		task.spawn(function()
			sauverJoueur(joueur)
			restants -= 1
		end)
	end
	local debut = os.clock()
	while restants > 0 and os.clock() - debut < 25 do
		task.wait(0.1)
	end
end)

-- Compte le temps de jeu, seconde par seconde
task.spawn(function()
	while true do
		task.wait(1)
		for joueur, secondes in tempsDeJeu do
			tempsDeJeu[joueur] = secondes + 1
		end
	end
end)

-- ===== Panneaux de classement =====
-- Le serveur pose les panneaux et publie le top 100.
-- Chaque joueur dessine lui-même l'affichage (pour pouvoir le faire défiler à la souris).
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserService = game:GetService("UserService")

local dossier = Instance.new("Folder")
dossier.Name = "Classements"
dossier.Parent = workspace

local donneesTop = Instance.new("Folder")
donneesTop.Name = "Classements"
donneesTop.Parent = ReplicatedStorage

local LARGEUR, HAUTEUR = 9, 12 -- (plus petits depuis que la place a rapetissé)
for _, c in CLASSEMENTS do
	local a = math.rad(ANGLE_CLASSEMENTS + c.cote * ECART_CLASSEMENTS)
	c.position = Vector3.new(math.sin(a) * RAYON_CLASSEMENTS, HAUTEUR / 2 + 3, math.cos(a) * RAYON_CLASSEMENTS)
end

local function creerPanneau(c)
	local panneau = Instance.new("Part")
	panneau.Name = c.cle
	panneau.Size = Vector3.new(LARGEUR, HAUTEUR, 1)
	panneau.CFrame = CFrame.lookAt(c.position, Vector3.new(0, c.position.Y, 0))
	panneau.Anchored = true
	panneau.Color = Color3.fromRGB(22, 20, 32)
	panneau.Material = Enum.Material.SmoothPlastic
	panneau.Parent = dossier

	local function bloc(taille, decalage, couleur, matiere, transparence)
		local p = Instance.new("Part")
		p.Size = taille
		p.CFrame = panneau.CFrame * decalage
		p.Anchored = true
		p.Material = matiere
		p.Color = couleur
		p.Transparency = transparence or 0
		p.Parent = panneau
		return p
	end
	-- dos et cadre sombres, bien propres
	local sombre = Color3.fromRGB(32, 30, 40)
	bloc(Vector3.new(LARGEUR + 1.4, HAUTEUR + 1.4, 1.2), CFrame.new(0, 0, 0.9), sombre, Enum.Material.SmoothPlastic)
	bloc(Vector3.new(LARGEUR + 1.8, 0.6, 1.8), CFrame.new(0, HAUTEUR / 2 + 0.9, 0.6), Color3.fromRGB(55, 52, 64), Enum.Material.Metal)
	-- liseré néon discret tout autour de l'écran
	local doux = c.couleur:Lerp(Color3.new(0, 0, 0), 0.25)
	for _, bord in {
		{ Vector3.new(LARGEUR + 0.6, 0.3, 0.4), CFrame.new(0, HAUTEUR / 2 + 0.15, -0.3) },
		{ Vector3.new(LARGEUR + 0.6, 0.3, 0.4), CFrame.new(0, -HAUTEUR / 2 - 0.15, -0.3) },
		{ Vector3.new(0.3, HAUTEUR + 0.6, 0.4), CFrame.new(LARGEUR / 2 + 0.15, 0, -0.3) },
		{ Vector3.new(0.3, HAUTEUR + 0.6, 0.4), CFrame.new(-LARGEUR / 2 - 0.15, 0, -0.3) },
	} do
		bloc(bord[1], bord[2], doux, Enum.Material.Neon, 0.45)
	end
	-- cadre commun aux 3 panneaux : un mur de brique continu, des colonnes de marbre seulement aux deux bouts,
	-- une poutre dorée en haut et une estrade de marbre avec un fin trait de néon de la couleur du classement
	local sol = c.position.Y - HAUTEUR / 2 - 3 -- dessus de la place (le panneau commence 3 plus haut)
	local hauteurCadre = c.position.Y + HAUTEUR / 2 + 1.5 - sol
	local marbre = Color3.fromRGB(240, 236, 228)
	local largeurCadre = LARGEUR + 2.6
	local decale = (c.cote or 0) * 0.02 -- (les estrades voisines ne sont pas tout à fait à la même hauteur : pas de scintillement)
	bloc(Vector3.new(largeurCadre, hauteurCadre, 1.4), CFrame.new(0, sol + hauteurCadre / 2 - c.position.Y, 2.3), Color3.fromRGB(158, 98, 72), Enum.Material.Brick)
	for _, x in { -largeurCadre / 2 - 1.1, largeurCadre / 2 + 1.1 } do
		if (x < 0 and c.cote == -1) or (x > 0 and c.cote == 1) then
			local colonne = bloc(Vector3.new(hauteurCadre, 2.4, 2.4), CFrame.new(x, sol + hauteurCadre / 2 - c.position.Y, 1.6) * CFrame.Angles(0, 0, math.rad(90)),
				marbre, Enum.Material.Marble)
			colonne.Shape = Enum.PartType.Cylinder
			bloc(Vector3.new(3, 0.8, 3), CFrame.new(x, sol + hauteurCadre + 0.4 - c.position.Y, 1.6), Color3.fromRGB(222, 182, 80), Enum.Material.Metal)
		end
	end
	bloc(Vector3.new(largeurCadre + 0.1, 0.8, 3), CFrame.new(0, sol + hauteurCadre + 0.4 + decale - c.position.Y, 2), Color3.fromRGB(222, 182, 80), Enum.Material.Metal)
	bloc(Vector3.new(largeurCadre + 0.1, 0.8, 6), CFrame.new(0, sol + 0.4 + decale - c.position.Y, 0), marbre, Enum.Material.Marble)
	bloc(Vector3.new(largeurCadre + 0.1, 0.12, 0.25), CFrame.new(0, sol + 0.82 + decale - c.position.Y, -2.9), doux, Enum.Material.Neon, 0.35)
	-- deux pieds en métal sous l'écran
	for _, x in { -LARGEUR / 2 + 2, LARGEUR / 2 - 2 } do
		bloc(Vector3.new(1.2, 3, 1.2), CFrame.new(x, -HAUTEUR / 2 - 1.5, 0.9), Color3.fromRGB(55, 52, 64), Enum.Material.Metal)
	end
	local lumiere = Instance.new("SurfaceLight")
	lumiere.Face = Enum.NormalId.Front
	lumiere.Color = c.couleur
	lumiere.Brightness = 0.35
	lumiere.Range = 8
	lumiere.Parent = panneau

	local valeur = Instance.new("StringValue")
	valeur.Name = c.cle
	valeur.Value = "[]"
	valeur:SetAttribute("Titre", c.titre)
	valeur:SetAttribute("Couleur", c.couleur)
	valeur.Parent = donneesTop
	c.valeur = valeur
end

local nomsEnCache = {}
local function chargerNoms(ids)
	local manquants = {}
	for _, id in ids do
		if not nomsEnCache[id] then
			table.insert(manquants, id)
		end
	end
	if #manquants > 0 then
		local ok, infos = pcall(UserService.GetUserInfosByUserIdsAsync, UserService, manquants)
		if ok then
			for _, info in infos do
				nomsEnCache[info.Id] = info.DisplayName
			end
		end
	end
end

local function rafraichir(c)
	local ok, pages = pcall(function()
		return c.store:GetSortedAsync(false, TAILLE_TOP)
	end)
	local entrees = {}
	if ok then
		for _, entree in pages:GetCurrentPage() do
			table.insert(entrees, entree)
		end
	end
	-- on ajoute toujours les joueurs du serveur avec leurs valeurs actuelles
	-- (utile si la sauvegarde Roblox n'est pas disponible ou pas encore à jour)
	for _, joueur in Players:GetPlayers() do
		local stats = joueur:FindFirstChild("leaderstats")
		local valeur = c.cle == "Temps" and tempsDeJeu[joueur] or (stats and stats:FindFirstChild(c.cle) and stats[c.cle].Value)
		if valeur then
			local cle = tostring(joueur.UserId)
			nomsEnCache[joueur.UserId] = joueur.DisplayName
			local trouve = false
			for _, entree in entrees do
				if entree.key == cle then
					entree.value = math.max(entree.value, math.floor(valeur))
					trouve = true
				end
			end
			if not trouve then
				table.insert(entrees, { key = cle, value = math.floor(valeur) })
			end
		end
	end
	table.sort(entrees, function(a, b)
		return a.value > b.value
	end)
	while #entrees > TAILLE_TOP do
		table.remove(entrees)
	end
	local ids = {}
	for _, entree in entrees do
		table.insert(ids, tonumber(entree.key))
	end
	chargerNoms(ids)

	local top = {}
	for rang, entree in entrees do
		local userId = tonumber(entree.key)
		top[rang] = { id = userId, nom = nomsEnCache[userId] or "???", valeur = FORMATS[c.cle](entree.value) }
	end
	c.valeur.Value = HttpService:JSONEncode(top)
end

-- hauteur du dessus de la place (donnée par le script Monde une fois la place construite)
local function hauteurPlace()
	while workspace:GetAttribute("HauteurPlace") == nil do
		task.wait(0.1)
	end
	return workspace:GetAttribute("HauteurPlace")
end
local hautPlace = hauteurPlace()
for _, c in CLASSEMENTS do
	c.position += Vector3.new(0, hautPlace, 0)
	creerPanneau(c)
end

-- premier affichage rapide, puis à chaque arrivée de joueur
task.delay(4, function()
	for _, c in CLASSEMENTS do
		rafraichir(c)
	end
end)
Players.PlayerAdded:Connect(function()
	task.wait(5)
	for _, c in CLASSEMENTS do
		rafraichir(c)
	end
end)

while true do
	task.wait(MISE_A_JOUR)
	for _, joueur in Players:GetPlayers() do
		sauverJoueur(joueur)
	end
	for _, c in CLASSEMENTS do
		rafraichir(c)
	end
end

-- réglages du joueur (volumes, annonces...) : le joueur les envoie, ils sont gardés dans la sauvegarde
do
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local evReglages = remotes:FindFirstChild("Reglages") or Instance.new("RemoteEvent")
	evReglages.Name = "Reglages"
	evReglages.Parent = remotes
	evReglages.OnServerEvent:Connect(function(joueur, texte)
		if typeof(texte) == "string" and #texte < 500 then
			joueur:SetAttribute("Reglages", texte)
		end
	end)
end
