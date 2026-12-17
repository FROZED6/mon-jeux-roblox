-- Panneau admin : seulement pour le créateur du jeu (et tout le monde quand on teste dans Studio),
-- plus les UserId de Config.ADMINS. Le serveur revérifie à CHAQUE commande : un tricheur ne peut rien faire.
-- Commandes : lancer / couper un événement, lancer un boss (au hasard ou choisi), l'arrêter, le mettre presque mort,
-- se donner de l'argent, ouvrir un coffre d'aura, passer en jour / nuit, courir vite.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local evAdmin = Instance.new("RemoteEvent")
evAdmin.Name = "Admin"
evAdmin.Parent = remotes

local function estAdmin(joueur)
	if RunService:IsStudio() then
		return true
	end
	if game.CreatorType == Enum.CreatorType.User and joueur.UserId == game.CreatorId then
		return true
	end
	if game.CreatorType == Enum.CreatorType.Group then
		local ok, rang = pcall(joueur.GetRankInGroup, joueur, game.CreatorId)
		if ok and rang >= 254 then
			return true
		end
	end
	return table.find(Config.ADMINS or {}, joueur.UserId) ~= nil
end

local function notifier(joueur, texte)
	local ev = remotes:FindFirstChild("Notification")
	if ev then
		ev:FireClient(joueur, texte)
	end
end

local function journal(joueur, texte)
	print("[Admin] " .. joueur.Name .. " : " .. texte)
	notifier(joueur, texte)
end

Players.PlayerAdded:Connect(function(joueur)
	if estAdmin(joueur) then
		joueur:SetAttribute("Admin", true)
	end
end)
for _, joueur in Players:GetPlayers() do
	if estAdmin(joueur) then
		joueur:SetAttribute("Admin", true)
	end
end

local vitesses = {}

local COMMANDES = {}

COMMANDES.evenement = function(joueur, cle)
	for _, e in Config.EVENEMENTS do
		if e.cle == cle then
			ReplicatedStorage:SetAttribute("EvenementForce", cle)
			ReplicatedStorage:SetAttribute("EvenementForceFin", workspace:GetServerTimeNow() + Config.DUREE_EVENEMENT)
			journal(joueur, "Événement lancé : " .. e.nom .. " (10 minutes)")
			return
		end
	end
end

COMMANDES.evenementStop = function(joueur)
	ReplicatedStorage:SetAttribute("EvenementForce", nil)
	ReplicatedStorage:SetAttribute("EvenementForceFin", nil)
	-- s'il y a un événement normal en ce moment, on le coupe jusqu'à sa fin
	local e, fin = Config.evenementActuel(nil, true)
	if e then
		ReplicatedStorage:SetAttribute("EvenementForce", "aucun")
		ReplicatedStorage:SetAttribute("EvenementForceFin", fin)
	end
	journal(joueur, "Événement arrêté")
end

COMMANDES.boss = function(joueur, numero)
	local adminBoss = ServerStorage:FindFirstChild("AdminBoss")
	if adminBoss then
		adminBoss:Fire("lancer", tonumber(numero))
		local t = numero and Config.BOSS.types[tonumber(numero)]
		journal(joueur, "Boss lancé : " .. (t and t.nom or "au hasard"))
	end
end

COMMANDES.bossStop = function(joueur)
	local adminBoss = ServerStorage:FindFirstChild("AdminBoss")
	if adminBoss then
		adminBoss:Fire("arreter")
		journal(joueur, "Boss arrêté")
	end
end

COMMANDES.bossPresque = function(joueur)
	local adminBoss = ServerStorage:FindFirstChild("AdminBoss")
	if adminBoss then
		adminBoss:Fire("presque")
		journal(joueur, "Boss presque mort (30 PV)")
	end
end

COMMANDES.argent = function(joueur, montant)
	montant = tonumber(montant)
	local stats = joueur:FindFirstChild("leaderstats")
	local argent = stats and stats:FindFirstChild("Argent")
	if argent and montant and montant > 0 and montant <= 1e15 then
		argent.Value += montant
		journal(joueur, "+" .. Config.abreger(montant) .. " d'argent")
	end
end

COMMANDES.coffre = function(joueur, numero)
	numero = tonumber(numero)
	local coffre = ServerStorage:FindFirstChild("CoffreAura")
	if coffre and numero and Config.COFFRES_BOSS[numero] then
		coffre:Fire(joueur, numero)
		journal(joueur, "Coffre ouvert : " .. Config.COFFRES_BOSS[numero].nom)
	end
end

COMMANDES.ciel = function(joueur, moment)
	Lighting.ClockTime = moment == "nuit" and 0 or 15
	journal(joueur, moment == "nuit" and "Il fait nuit" or "Il fait jour")
end

COMMANDES.vitesse = function(joueur)
	local perso = joueur.Character
	local humanoide = perso and perso:FindFirstChildOfClass("Humanoid")
	if not humanoide then
		return
	end
	if vitesses[joueur] then
		humanoide.WalkSpeed = vitesses[joueur]
		vitesses[joueur] = nil
		journal(joueur, "Vitesse normale")
	else
		vitesses[joueur] = humanoide.WalkSpeed
		humanoide.WalkSpeed = 70
		journal(joueur, "Super vitesse")
	end
end

-- tout l'index des pets d'un coup (chaque pet de chaque œuf devient « découvert »)
COMMANDES.indexComplet = function(joueur)
	local index = joueur:FindFirstChild("Index")
	if not index then
		return
	end
	local n = 0
	for _, cle in Config.LISTE_OEUFS do
		for _, pet in Config.OEUFS[cle].pets do
			if not index:FindFirstChild(pet.nom) then
				local v = Instance.new("BoolValue")
				v.Name = pet.nom
				v.Value = true
				v.Parent = index
				n += 1
			end
		end
	end
	journal(joueur, "Index complet débloqué (+" .. n .. " pets)")
end

-- toutes les auras (gardées pour toujours, comme si on les avait gagnées dans les coffres)
COMMANDES.toutesAuras = function(joueur)
	local noms = {}
	for _, aura in Config.AURAS do
		table.insert(noms, aura.nom)
	end
	joueur:SetAttribute("Auras", table.concat(noms, ","))
	journal(joueur, "Toutes les auras débloquées (" .. #noms .. ")")
end

-- essayer le pass Aimant sans l'acheter (seulement pour l'admin, le temps de la partie)
COMMANDES.aimant = function(joueur)
	local actif = not joueur:GetAttribute("PassAutoCash")
	joueur:SetAttribute("PassAutoCash", actif)
	journal(joueur, actif and "Aimant activé (test)" or "Aimant coupé")
end

evAdmin.OnServerEvent:Connect(function(joueur, action, valeur)
	if not estAdmin(joueur) then
		return
	end
	local commande = typeof(action) == "string" and COMMANDES[action]
	if commande then
		local ok, erreur = pcall(commande, joueur, valeur)
		if not ok then
			warn("[Admin] erreur : " .. tostring(erreur))
		end
	end
end)

Players.PlayerRemoving:Connect(function(joueur)
	vitesses[joueur] = nil
end)
