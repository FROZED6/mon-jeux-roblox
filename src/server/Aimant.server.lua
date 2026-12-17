-- Pièces à ramasser + pass Robux « Aimant » (Game Pass PassAutoCash : un avantage permanent, acheté une fois).
-- Le serveur fait apparaître des pièces d'or près de chaque joueur (plus souvent pendant l'événement Pluie d'or).
-- Chaque pièce n'existe que pour son joueur (dessinée par Aimant.client) : rien n'est répliqué aux autres.
-- Sans le pass : on marche dessus. Avec le pass : toutes les pièces dans un grand rayon volent vers le joueur.
-- C'est toujours le serveur qui décide : la pièce doit exister, ne pas être expirée, et être assez près
-- (rayon de l'aimant seulement si le joueur possède vraiment le pass). Le montant vient du serveur.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local function remote(nom)
	local r = remotes:FindFirstChild(nom) or Instance.new("RemoteEvent")
	r.Name = nom
	r.Parent = remotes
	return r
end
local evApparait = remote("PieceApparait") -- serveur -> joueur : (id, position, valeur)
local evRamasser = remote("PieceRamasser") -- joueur -> serveur : (id) ; serveur -> joueur : (id, valeur ou nil si refusé)

Config.RAYON_AIMANT = Config.RAYON_AIMANT or 32
local RAYON_PIED = 7 -- sans aimant : il faut passer dessus
local MARGE = 6 -- le personnage bouge pendant le trajet du message
local MAX_PIECES = 14
local DUREE_VIE = 45
local INTERVALLE = 6
local INTERVALLE_OR = 1.2

local pieces = {} -- [joueur] = { [id] = { position, valeur, fin } }
local prochaine = {} -- [joueur] = heure de la prochaine pièce
local compteur = 0

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true

local function valeurPiece(joueur, pluieDOr)
	-- environ 4 secondes de revenu, jamais moins de 10 $ ; x3 pendant la Pluie d'or
	local gain = joueur:GetAttribute("GainReliques") or 0
	local valeur = math.max(10, math.floor(gain * 4))
	if pluieDOr then
		valeur *= 3
	end
	return valeur
end

local function nombreDe(liste)
	local n = 0
	for _ in liste do
		n += 1
	end
	return n
end

local function fairePiece(joueur, racine, pluieDOr)
	local liste = pieces[joueur]
	if not liste or nombreDe(liste) >= MAX_PIECES then
		return
	end
	local exclus = {}
	for _, j in Players:GetPlayers() do
		if j.Character then
			table.insert(exclus, j.Character)
		end
	end
	params.FilterDescendantsInstances = exclus
	-- on cherche un sol libre autour du joueur (3 essais), jamais trop près pour qu'on la voie arriver
	for _ = 1, 3 do
		local angle = math.random() * math.pi * 2
		local distance = 8 + math.random() * 26
		local depart = racine.Position + Vector3.new(math.cos(angle) * distance, 20, math.sin(angle) * distance)
		local touche = workspace:Raycast(depart, Vector3.new(0, -60, 0), params)
		if touche and touche.Instance and touche.Normal.Y > 0.6 and math.abs(touche.Position.Y - racine.Position.Y) < 16 then
			compteur += 1
			local id = compteur
			local position = touche.Position + Vector3.new(0, 1.6, 0)
			local valeur = valeurPiece(joueur, pluieDOr)
			liste[id] = { position = position, valeur = valeur, fin = os.clock() + DUREE_VIE }
			evApparait:FireClient(joueur, id, position, valeur)
			return
		end
	end
end

evRamasser.OnServerEvent:Connect(function(joueur, id)
	local liste = pieces[joueur]
	if typeof(id) ~= "number" or not liste then
		return
	end
	local p = liste[id]
	local racine = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart")
	if not p or not racine then
		evRamasser:FireClient(joueur, id, nil)
		return
	end
	if os.clock() > p.fin then
		liste[id] = nil
		evRamasser:FireClient(joueur, id, nil)
		return
	end
	local aimant = joueur:GetAttribute("PassAutoCash") == true
	local rayon = (aimant and Config.RAYON_AIMANT or RAYON_PIED) + MARGE
	local ecart = racine.Position - p.position
	if Vector2.new(ecart.X, ecart.Z).Magnitude > rayon or math.abs(ecart.Y) > 20 then
		evRamasser:FireClient(joueur, id, nil) -- trop loin : la pièce reste où elle est
		return
	end
	liste[id] = nil
	local stats = joueur:FindFirstChild("leaderstats")
	if stats and stats:FindFirstChild("Argent") then
		stats.Argent.Value += p.valeur
		Config.compterRevenu(joueur, p.valeur)
	end
	evRamasser:FireClient(joueur, id, p.valeur)
end)

Players.PlayerAdded:Connect(function(joueur)
	pieces[joueur] = {}
	prochaine[joueur] = os.clock() + 10
end)
for _, joueur in Players:GetPlayers() do
	pieces[joueur] = {}
	prochaine[joueur] = os.clock() + 10
end
Players.PlayerRemoving:Connect(function(joueur)
	pieces[joueur] = nil
	prochaine[joueur] = nil
end)

task.spawn(function()
	while true do
		task.wait(0.5)
		local e = Config.evenementActuel()
		local pluieDOr = e ~= nil and e.cle == "or"
		local maintenant = os.clock()
		for joueur, liste in pieces do
			-- les pièces trop vieilles disparaissent (le joueur les efface aussi de son côté)
			for id, p in liste do
				if maintenant > p.fin then
					liste[id] = nil
				end
			end
			local racine = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart")
			local humanoide = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
			if racine and humanoide and humanoide.Health > 0 and maintenant >= (prochaine[joueur] or 0) then
				prochaine[joueur] = maintenant + (pluieDOr and INTERVALLE_OR or INTERVALLE) * (0.8 + math.random() * 0.4)
				task.spawn(fairePiece, joueur, racine, pluieDOr)
			end
		end
	end
end)
