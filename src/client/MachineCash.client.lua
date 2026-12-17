-- Quand on récupère l'argent de la machine à cash : son de caisse et gros « +X $ » qui saute à l'écran.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sons = require(Shared:WaitForChild("Sons"))
local joueur = Players.LocalPlayer
local evCash = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("CashRecupere")

local function formater(n)
	return Config.abreger(n)
end

local ecran = Instance.new("ScreenGui")
ecran.Name = "CashRecupere"
ecran.ResetOnSpawn = false
ecran.IgnoreGuiInset = true
ecran.ScreenInsets = Enum.ScreenInsets.None
ecran.DisplayOrder = 25
ecran.Parent = joueur:WaitForChild("PlayerGui")

evCash.OnClientEvent:Connect(function(montant)
	Sons.jouer("Cash")
	local texte = Instance.new("TextLabel")
	texte.AnchorPoint = Vector2.new(0.5, 0.5)
	texte.Position = UDim2.fromScale(0.5, 0.42)
	texte.Size = UDim2.fromScale(0.5, 0.11)
	texte.BackgroundTransparency = 1
	texte.Font = Enum.Font.LuckiestGuy
	texte.TextScaled = true
	texte.Text = "+" .. formater(montant) .. " $"
	texte.TextColor3 = Color3.fromRGB(120, 255, 140)
	texte.Rotation = -6
	texte.Parent = ecran
	local trait = Instance.new("UIStroke")
	trait.Thickness = 5
	trait.Color = Color3.fromRGB(20, 90, 40)
	trait.Parent = texte
	local degrade = Instance.new("UIGradient")
	degrade.Color = ColorSequence.new(Color3.fromRGB(255, 255, 200), Color3.fromRGB(90, 230, 110))
	degrade.Rotation = 90
	degrade.Parent = texte
	local echelle = Instance.new("UIScale")
	echelle.Scale = 0.2
	echelle.Parent = texte
	TweenService:Create(echelle, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(texte, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 3 }):Play()
	task.delay(0.9, function()
		TweenService:Create(texte, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = UDim2.fromScale(0.5, 0.3), TextTransparency = 1 }):Play()
		TweenService:Create(trait, TweenInfo.new(0.6), { Transparency = 1 }):Play()
		task.delay(0.65, function()
			texte:Destroy()
		end)
	end)
end)

-- ===== La pile de billets sur le plateau de chaque machine à cash =====
-- Une liasse (ton modèle « Money », toujours à la même taille) par versement reçu : la pile monte vers le ciel,
-- jusqu'à environ 6 fois la taille d'un personnage. Après, elle ne grandit plus (l'argent, lui, continue de compter).
-- Les liasses sont réutilisées (jamais recréées pour rien) et chaque nouvelle tombe sur la pile avec un petit rebond.
do
	local RunService = game:GetService("RunService")
	local HAUTEUR_MAX = 30 -- 6 x la hauteur d'un personnage (environ 5 studs)
	local LIASSES_MAX = 80
	local modeleLiasse = ReplicatedStorage:WaitForChild("LiasseCash", 30)

	local function nouvelleLiasse()
		local l
		if modeleLiasse then
			l = modeleLiasse:Clone()
		else
			-- pas de modèle « Money » : une liasse simple (billets verts et bande dorée)
			l = Instance.new("Model")
			local billets = Instance.new("Part")
			billets.Size = Vector3.new(2.2, 0.5, 1.1)
			billets.Color = Color3.fromRGB(110, 200, 110)
			billets.Material = Enum.Material.SmoothPlastic
			billets.Parent = l
			local bande = Instance.new("Part")
			bande.Size = Vector3.new(0.4, 0.52, 1.12)
			bande.Color = Color3.fromRGB(240, 200, 80)
			bande.Material = Enum.Material.SmoothPlastic
			bande.Parent = l
			l.PrimaryPart = billets
		end
		for _, d in l:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
				d.CastShadow = false
			end
		end
		return l
	end

	local hauteurLiasse = 0.6
	if modeleLiasse then
		local _, taille = modeleLiasse:GetBoundingBox()
		hauteurLiasse = math.max(0.15, taille.Y * 0.96)
	end
	local maximum = math.clamp(math.floor(HAUTEUR_MAX / hauteurLiasse), 1, LIASSES_MAX)

	local piles = {} -- [machine] = { liasses = {}, visibles = 0 }
	local hasard = Random.new(7)
	local tournures = {}
	for k = 1, LIASSES_MAX do
		tournures[k] = CFrame.Angles(0, math.rad(hasard:NextNumber(-9, 9)), 0) * CFrame.new(hasard:NextNumber(-0.08, 0.08), 0, hasard:NextNumber(-0.08, 0.08))
	end

	local function placeDe(pile, k)
		local dessous = pile.CFrame * CFrame.new(0, -pile.Size.Y / 2, 0)
		return CFrame.new(dessous.Position) * (pile.CFrame - pile.CFrame.Position) * CFrame.new(0, (k - 0.5) * hauteurLiasse, 0) * tournures[k]
	end

	local function arrivee(liasse, cible)
		-- tombe de 2.5 studs plus haut et rebondit un peu
		local debut = os.clock()
		local lien
		lien = RunService.RenderStepped:Connect(function()
			local t = math.min(1, (os.clock() - debut) / 0.28)
			local chute = (1 - t) ^ 2 * 2.5
			local rebond = t >= 1 and 0 or math.sin(t * math.pi) * 0.04
			liasse:PivotTo(cible * CFrame.new(0, chute, 0) * CFrame.Angles(0, rebond, 0))
			if t >= 1 or not liasse.Parent then
				lien:Disconnect()
			end
		end)
	end

	local function mettreAJour(machine, nombre, anime)
		local pile = machine:FindFirstChild("PileCash")
		if not pile then
			return
		end
		local infos = piles[machine]
		if not infos then
			infos = { liasses = {}, visibles = 0 }
			piles[machine] = infos
		end
		nombre = math.clamp(nombre, 0, maximum)
		if nombre == infos.visibles then
			return
		end
		for k = 1, math.max(nombre, infos.visibles) do
			local liasse = infos.liasses[k]
			if k <= nombre then
				if not liasse then
					liasse = nouvelleLiasse()
					infos.liasses[k] = liasse
				end
				if liasse.Parent ~= machine then
					local cible = placeDe(pile, k)
					liasse:PivotTo(cible)
					liasse.Parent = machine
					-- seulement les dernières arrivées tombent (pas toute la pile d'un coup quand on arrive)
					if anime and k > infos.visibles and nombre - k < 3 then
						arrivee(liasse, cible)
					end
				end
			elseif liasse then
				liasse.Parent = nil
			end
		end
		infos.visibles = nombre
	end

	local carte = workspace:WaitForChild("Carte", 60)
	local premiere = {}
	while carte do
		for _, j in Players:GetPlayers() do
			local nomBase = j:GetAttribute("Base")
			local base = nomBase and carte:FindFirstChild(nomBase)
			local machine = base and base:FindFirstChild("MachineCash")
			if machine then
				mettreAJour(machine, j:GetAttribute("VersementsCash") or 0, premiere[machine] ~= nil)
				premiere[machine] = true
			end
		end
		-- machines sans propriétaire : pile vide
		for machine, infos in piles do
			if not machine.Parent then
				piles[machine] = nil
			elseif infos.visibles > 0 then
				local base = machine.Parent
				local proprio = false
				for _, j in Players:GetPlayers() do
					if base and j:GetAttribute("Base") == base.Name then
						proprio = true
					end
				end
				if not proprio then
					mettreAJour(machine, 0, false)
				end
			end
		end
		task.wait(0.25)
	end
end
