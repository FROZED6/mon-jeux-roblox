-- Achats Robux : pass (pour toujours) et produits (achetables plusieurs fois).
-- Les numéros (ID) se mettent dans Config.PASS et Config.PRODUITS (Shared/Config).
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local evNotif = remotes:WaitForChild("Notification")

local PASS_PAR_ID, PRODUIT_PAR_ID = {}, {}
-- œufs premium de la galerie : des produits comme les autres
for _, cle in Config.LISTE_OEUFS_PREMIUM do
	local oeuf = Config.OEUFS_PREMIUM[cle]
	if oeuf.id ~= 0 then
		PRODUIT_PAR_ID[oeuf.id] = { cle = "OeufPremium", oeuf = cle, id = oeuf.id, nom = oeuf.nom, robux = oeuf.robux }
	end
end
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
		evNotif:FireClient(joueur, "Thanks! Pass \"" .. p.nom .. "\" activated.")
	end
end)

-- 10 minutes de gains d'un coup (les pets ne rapportent plus : ce sont les reliques qui font l'argent)
local function gainDixMinutes(joueur)
	local parSeconde = joueur:GetAttribute("ArgentParSeconde") or 0
	return math.max(10000, math.floor(parSeconde * 600))
end

local function donnerProduit(joueur, p)
	if p.cle == "OeufPremium" then
		local ev = game:GetService("ServerStorage"):FindFirstChild("OuvrirOeufPremium")
		if not ev or not joueur:FindFirstChild("Inventaire") then
			return false
		end
		ev:Fire(joueur, p.oeuf)
		return true
	elseif p.cle == "Boost30" then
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
		evNotif:FireClient(joueur, "Thanks! \"" .. p.nom .. "\" received.")
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end
