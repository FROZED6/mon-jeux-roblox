-- Achats Robux : pass (pour toujours) et produits (achetables plusieurs fois).
-- Les numéros (ID) se mettent dans Config.PASS et Config.PRODUITS (Shared/Config).
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local evNotif = remotes:WaitForChild("Notification")

local PASS_PAR_ID, PRODUIT_PAR_ID = {}, {}
for _, p in Config.PASS do
	if p.id ~= 0 then
		PASS_PAR_ID[p.id] = p
	end
end
for _, p in Config.PRODUITS do
	if p.id ~= 0 then
		PRODUIT_PAR_ID[p.id] = p
	end
end

-- au moment où le joueur arrive : quels pass a-t-il déjà ?
local function verifierPass(joueur)
	for _, p in Config.PASS do
		if p.id ~= 0 then
			local ok, possede = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, joueur.UserId, p.id)
			if ok and possede then
				joueur:SetAttribute(p.cle, true)
			end
		end
	end
end
Players.PlayerAdded:Connect(verifierPass)
for _, j in Players:GetPlayers() do
	task.spawn(verifierPass, j)
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(joueur, id, achete)
	local p = PASS_PAR_ID[id]
	if achete and p then
		joueur:SetAttribute(p.cle, true)
		evNotif:FireClient(joueur, "Merci ! Pass « " .. p.nom .. " » activé.")
	end
end)

-- argent que les meilleurs pets rapportent en 10 minutes (pour le « Sac d'argent »)
local function gainDixMinutes(joueur)
	local liste = {}
	local inventaire = joueur:FindFirstChild("Inventaire")
	for _, c in inventaire and inventaire:GetChildren() or {} do
		local pet = Config.PETS_PAR_NOM[c.Name]
		if pet and c.Value > 0 then
			table.insert(liste, pet.puissance or 1)
		end
	end
	table.sort(liste, function(a, b)
		return a > b
	end)
	local total = 0
	for i = 1, math.min(8, #liste) do
		total += liste[i]
	end
	return math.max(10000, math.floor(total * 0.6 * 60 * Config.multiplicateur(joueur)))
end

local function donnerProduit(joueur, p)
	if p.cle == "Boost30" then
		local maintenant = workspace:GetServerTimeNow()
		joueur:SetAttribute("BoostArgent", math.max(joueur:GetAttribute("BoostArgent") or 0, maintenant) + 1800)
		return true
	elseif p.cle == "Roue" then
		joueur:SetAttribute("RouletteProchaine", 0)
		return true
	elseif p.cle == "Argent" then
		local stats = joueur:FindFirstChild("leaderstats")
		if not stats then
			return false
		end
		stats.Argent.Value += gainDixMinutes(joueur)
		return true
	end
	return false
end

MarketplaceService.ProcessReceipt = function(recu)
	local joueur = Players:GetPlayerByUserId(recu.PlayerId)
	local p = PRODUIT_PAR_ID[recu.ProductId]
	if not joueur or not p then
		-- le joueur est parti : Roblox réessaiera plus tard
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local ok, donne = pcall(donnerProduit, joueur, p)
	if ok and donne then
		evNotif:FireClient(joueur, "Merci ! « " .. p.nom .. " » reçu.")
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end
