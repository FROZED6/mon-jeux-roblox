-- Coffres personnels à la mort du boss.
-- Le serveur tire la rareté du coffre de chaque participant (selon sa part des dégâts) et la garde pour lui.
-- Le coffre n'apparaît QUE chez son propriétaire (dessiné par CoffresBoss.client) : il s'en approche, le ramasse,
-- le porte, il s'ouvre, puis la roulette des auras tire sa récompense (Auras.server). Une seule fois, jamais choisie
-- par le joueur. S'il ne le ramasse pas, il s'ouvre tout seul après 3 minutes (la récompense n'est jamais perdue).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local function remote(nom)
	local r = remotes:FindFirstChild(nom) or Instance.new("RemoteEvent")
	r.Name = nom
	r.Parent = remotes
	return r
end
local evApparait = remote("CoffrePersoApparait") -- serveur -> propriétaire : (id, indice du coffre, position)
local evRamasser = remote("CoffrePersoRamasser") -- propriétaire -> serveur : (id) ; serveur -> propriétaire : (id, ok)

local coffrePerso = ServerStorage:FindFirstChild("CoffrePerso") or Instance.new("BindableEvent")
coffrePerso.Name = "CoffrePerso" -- Boss.server : (joueur, indice du coffre, position au sol)
coffrePerso.Parent = ServerStorage

-- ===== Tes modèles de coffres : copiés pour les joueurs et rangés par rareté =====
local MOTS_RARETE = {
	{ "common", "commun", "basic", "wood", "bois" },
	{ "rare", "silver", "argent", "blue", "bleu" },
	{ "epic", "épique", "epique", "purple", "violet" },
	{ "legend", "légend", "gold", "or ", "golden", "doré" },
	{ "myth", "mythique", "diamond", "diamant", "red", "rouge", "royal" },
}
task.spawn(function()
	local dossier = Instance.new("Folder")
	dossier.Name = "ModelesCoffres"
	local trouves = {}
	local deja = {}
	for _, d in ServerStorage:GetDescendants() do
		local nom = string.lower(d.Name)
		if (d:IsA("Model") or d:IsA("MeshPart")) and (nom:find("chest") or nom:find("coffre") or nom:find("treasure")) then
			-- on garde le modèle le plus haut (pas ses morceaux qui s'appellent aussi « chest »)
			local parent, dansUnAutre = d.Parent, false
			while parent and parent ~= ServerStorage do
				if deja[parent] then
					dansUnAutre = true
					break
				end
				parent = parent.Parent
			end
			if not dansUnAutre and (d:FindFirstChildWhichIsA("BasePart", true) or d:IsA("MeshPart")) then
				deja[d] = true
				table.insert(trouves, d)
			end
		end
	end
	local copies = {}
	for _, source in trouves do
		local copie = source:Clone()
		if copie:IsA("BasePart") then
			local m = Instance.new("Model")
			m.Name = source.Name
			copie.Parent = m
			copie = m
		end
		for _, d in copie:GetDescendants() do
			if d:IsA("LuaSourceContainer") or d:IsA("Sound") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanTouch = false
			end
		end
		local rarete = nil
		local nom = string.lower(source.Name)
		for i, mots in MOTS_RARETE do
			for _, mot in mots do
				if nom:find(mot, 1, true) then
					rarete = i
				end
			end
		end
		table.insert(copies, { modele = copie, rarete = rarete, detail = #copie:GetDescendants() })
	end
	-- sans mot de rareté dans le nom : les plus détaillés vont aux raretés hautes
	table.sort(copies, function(a, b)
		return a.detail < b.detail
	end)
	local sansRarete = {}
	for _, c in copies do
		if not c.rarete then
			table.insert(sansRarete, c)
		end
	end
	for k, c in sansRarete do
		c.rarete = math.clamp(math.ceil(k / #sansRarete * #Config.COFFRES_BOSS), 1, #Config.COFFRES_BOSS)
	end
	for _, c in copies do
		c.modele:SetAttribute("Rarete", c.rarete)
		c.modele.Parent = dossier
		print("[Coffres] " .. c.modele.Name .. " -> " .. Config.COFFRES_BOSS[c.rarete].nom)
	end
	if #copies == 0 then
		print("[Coffres] aucun modèle de coffre trouvé (un nom avec chest / coffre / treasure dans ServerStorage)")
	end
	dossier.Parent = ReplicatedStorage
end)

-- ===== Coffres en attente =====
local enAttente = {} -- [id] = { joueur, indice, position, pris }
local function ouvrir(id)
	local c = enAttente[id]
	if not c or c.pris then
		return
	end
	c.pris = true
	enAttente[id] = nil
	local coffreAura = ServerStorage:FindFirstChild("CoffreAura")
	if coffreAura and c.joueur.Parent == Players then
		coffreAura:Fire(c.joueur, c.indice)
	end
end

coffrePerso.Event:Connect(function(joueur, indice, position)
	if not joueur or joueur.Parent ~= Players or typeof(position) ~= "Vector3" then
		return
	end
	local id = HttpService:GenerateGUID(false)
	enAttente[id] = { joueur = joueur, indice = math.clamp(tonumber(indice) or 1, 1, #Config.COFFRES_BOSS), position = position, pris = false }
	evApparait:FireClient(joueur, id, enAttente[id].indice, position)
	-- pas ramassé : il s'ouvre tout seul (la récompense n'est jamais perdue)
	task.delay(180, function()
		if enAttente[id] then
			evRamasser:FireClient(joueur, id, true)
			task.wait(1.5)
			ouvrir(id)
		end
	end)
end)

evRamasser.OnServerEvent:Connect(function(joueur, id)
	local c = typeof(id) == "string" and enAttente[id]
	if not c or c.joueur ~= joueur or c.pris then
		return
	end
	-- il faut être près de SON coffre
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	if not racine or (racine.Position - c.position).Magnitude > 16 then
		evRamasser:FireClient(joueur, id, false)
		return
	end
	evRamasser:FireClient(joueur, id, true)
	-- le temps de le porter et de l'ouvrir, puis la roulette
	task.delay(2.2, function()
		ouvrir(id)
	end)
end)

Players.PlayerRemoving:Connect(function(joueur)
	-- s'il part avant d'ouvrir : on lui donne quand même son aura (elle est sauvegardée)
	for id, c in enAttente do
		if c.joueur == joueur then
			ouvrir(id)
		end
	end
end)
