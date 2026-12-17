-- Machine à cash de chaque base (le petit carré vert près de l'entrée).
-- L'argent gagné par les objets posés ne va plus directement dans la poche : il s'accumule dans la machine
-- (attribut « ArgentStocke » du joueur, gardé dans la sauvegarde, gains hors ligne compris).
-- On le récupère en marchant sur la dalle verte ou avec le bouton. Le pass « Aimant à argent » le fait tout seul.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local evCash = remotes:FindFirstChild("CashRecupere") or Instance.new("RemoteEvent")
evCash.Name = "CashRecupere" -- serveur -> joueur : (montant)
evCash.Parent = remotes

local carte = workspace:WaitForChild("Carte")

local function formater(n)
	return Config.abreger(n)
end

local function recuperer(joueur, silencieux)
	local stock = math.floor(joueur:GetAttribute("ArgentStocke") or 0)
	if stock <= 0 then
		return
	end
	local stats = joueur:FindFirstChild("leaderstats")
	local argent = stats and stats:FindFirstChild("Argent")
	if not argent then
		return
	end
	joueur:SetAttribute("ArgentStocke", 0)
	joueur:SetAttribute("VersementsCash", 0)
	argent.Value += stock
	if not silencieux then
		evCash:FireClient(joueur, stock)
	end
end

local function proprietaire(base)
	for _, joueur in Players:GetPlayers() do
		if joueur:GetAttribute("Base") == base.Name then
			return joueur
		end
	end
	return nil
end

local brancheees = {}
local basPile = {} -- [pile] = CFrame du dessous de la pile (elle grandit vers le haut)
local function brancher(base)
	if brancheees[base] then
		return
	end
	local machine = base:WaitForChild("MachineCash", 30)
	if not machine then
		return
	end
	brancheees[base] = machine
	local pile = machine:WaitForChild("PileCash", 10)
	local invite = pile and pile:WaitForChild("RecupererCash", 10)
	local zone = machine:WaitForChild("ZoneCash", 10)
	if pile then
		basPile[pile] = pile.CFrame * CFrame.new(0, -pile.Size.Y / 2, 0)
	end
	if invite then
		invite.Triggered:Connect(function(joueur)
			if joueur:GetAttribute("Base") == base.Name then
				recuperer(joueur)
			end
		end)
	end
	if zone then
		zone.CanTouch = true
		zone.Touched:Connect(function(partie)
			local joueur = Players:GetPlayerFromCharacter(partie.Parent)
			if joueur and joueur:GetAttribute("Base") == base.Name then
				recuperer(joueur)
			end
		end)
	end
end

local function regarder(objet)
	if objet:IsA("Model") and objet.Name:match("^Base%d+$") then
		task.spawn(brancher, objet)
	end
end
for _, objet in carte:GetChildren() do
	regarder(objet)
end
carte.ChildAdded:Connect(regarder)

-- l'écran de chaque machine montre l'argent qui attend ; le pass ramasse tout seul
task.spawn(function()
	while true do
		task.wait(0.5)
		for base, machine in brancheees do
			local joueur = proprietaire(base)
			local ecran = machine:FindFirstChild("EcranCash")
			local gui = ecran and ecran:FindFirstChildOfClass("SurfaceGui")
			local texte = gui and gui:FindFirstChild("TexteCash")
			local stock = joueur and math.floor(joueur:GetAttribute("ArgentStocke") or 0) or 0
			if joueur and joueur:GetAttribute("PassAutoCash") and stock > 0 then
				recuperer(joueur, true) -- pass Aimant : directement dans la poche, sans effet
				stock = 0
			end
			if texte then
				texte.Text = formater(stock) .. " $"
			end
			local pile = machine:FindFirstChild("PileCash")
			if pile then
				-- la pile de billets grandit avec l'argent qui attend
				local hauteur = stock > 0 and math.clamp(0.4 + math.log10(stock + 1) * 0.35, 0.4, 3) or 0.2
				pile.Size = Vector3.new(pile.Size.X, hauteur, pile.Size.Z)
				if basPile[pile] then
					pile.CFrame = basPile[pile] * CFrame.new(0, hauteur / 2, 0)
				end
				-- ton modèle « Money » sur le plateau : caché quand il n'y a rien, puis il grossit avec l'argent
				local visuel = machine:FindFirstChild("ArgentVisuel")
				local maxi = visuel and visuel:GetAttribute("EchelleMax")
				if visuel and maxi then
					local facteur = stock > 0 and math.clamp(0.3 + math.log10(stock + 1) * 0.08, 0.3, 1) or 0.01
					if math.abs(visuel:GetScale() - maxi * facteur) > maxi * 0.01 then
						pcall(function()
							visuel:ScaleTo(maxi * facteur)
						end)
						local bas = visuel:GetAttribute("BasArgent")
						if bas then
							local boite, taille = visuel:GetBoundingBox()
							visuel:PivotTo(visuel:GetPivot() + (bas - (boite.Position - Vector3.new(0, taille.Y / 2, 0))))
						end
					end
				end
				local invite = pile:FindFirstChild("RecupererCash")
				if invite then
					invite.Enabled = stock > 0
					invite.ActionText = "Récupérer " .. formater(stock) .. " $"
				end
			end
		end
	end
end)
