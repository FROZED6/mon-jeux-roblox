-- Coffres au trésor : toutes les 4 à 6 minutes, un coffre apparaît quelque part entre la place et les bases.
-- Un rayon de lumière le montre de loin. Le premier joueur qui l'ouvre gagne de l'argent ou un œuf.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Sons = require(Shared:WaitForChild("Sons"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local evNotif = remotes:WaitForChild("Notification")
local evChat = remotes:WaitForChild("MessageChat")

local hasard = Random.new()
local DUREE = 180 -- le coffre disparaît après 3 minutes

local function formater(n)
	local suffixes, i = { "", "K", "M", "B", "T", "Qa" }, 1
	while n >= 1000 and i < #suffixes do
		n /= 1000
		i += 1
	end
	return (i == 1 and tostring(math.floor(n)) or string.format("%.1f%s", n, suffixes[i])) .. " $"
end

local function bloc(modele, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	p.Parent = modele
	return p
end

-- trouve un point au sol, entre la place et les bases, loin des chemins
local function pointAuSol()
	local parametres = RaycastParams.new()
	parametres.FilterType = Enum.RaycastFilterType.Exclude
	parametres.RespectCanCollide = true -- on ignore les zones invisibles (machines, portails...)
	local exclus = {}
	for _, j in Players:GetPlayers() do
		if j.Character then
			table.insert(exclus, j.Character)
		end
	end
	parametres.FilterDescendantsInstances = exclus
	for _ = 1, 20 do
		local angle = hasard:NextNumber(0, math.pi * 2)
		local rayon = hasard:NextNumber(150, 320)
		local depart = Vector3.new(math.sin(angle) * rayon, 300, math.cos(angle) * rayon)
		local resultat = workspace:Raycast(depart, Vector3.new(0, -400, 0), parametres)
		if resultat and resultat.Normal.Y > 0.8 and resultat.Instance.Name ~= "Arbre" and not resultat.Instance:FindFirstAncestor("Arbre") then
			return resultat.Position
		end
	end
	return nil
end

local function creerCoffre(position)
	local modele = Instance.new("Model")
	modele.Name = "CoffreTresor"
	local cf = CFrame.new(position) * CFrame.Angles(0, hasard:NextNumber(0, math.pi * 2), 0)
	local caisse = bloc(modele, { Name = "Caisse", Size = Vector3.new(4, 2.6, 2.8), CFrame = cf * CFrame.new(0, 1.3, 0), Material = Enum.Material.WoodPlanks,
		Color = Color3.fromRGB(140, 90, 45) })
	local couvercle = bloc(modele, { Name = "Couvercle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4.1, 2.8, 2.8), CFrame = cf * CFrame.new(0, 2.6, 0),
		Material = Enum.Material.WoodPlanks, Color = Color3.fromRGB(160, 105, 55) })
	for _, x in { -1.6, 0, 1.6 } do
		bloc(modele, { Name = "Cerclage", Size = Vector3.new(0.3, 2.7, 2.9), CFrame = cf * CFrame.new(x, 1.3, 0), Material = Enum.Material.Metal, Color = Color3.fromRGB(255, 200, 60) })
	end
	bloc(modele, { Name = "Serrure", Size = Vector3.new(0.7, 0.8, 0.2), CFrame = cf * CFrame.new(0, 2, -1.45), Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 220, 90) })
	-- rayon de lumière visible de loin
	local rayon = bloc(modele, { Name = "Rayon", Shape = Enum.PartType.Cylinder, Size = Vector3.new(120, 3, 3), CFrame = cf * CFrame.new(0, 62, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 220, 110), Transparency = 0.6, CanCollide = false, CanQuery = false })
	TweenService:Create(rayon, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.85 }):Play()
	local etincelles = Instance.new("ParticleEmitter")
	etincelles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	etincelles.Color = ColorSequence.new(Color3.fromRGB(255, 225, 120))
	etincelles.LightEmission = 1
	etincelles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	etincelles.Lifetime = NumberRange.new(1, 1.6)
	etincelles.Rate = 12
	etincelles.Speed = NumberRange.new(2, 4)
	etincelles.SpreadAngle = Vector2.new(40, 40)
	etincelles.Parent = couvercle
	local lumiere = Instance.new("PointLight")
	lumiere.Color = Color3.fromRGB(255, 210, 120)
	lumiere.Range = 16
	lumiere.Brightness = 2
	lumiere.Parent = caisse
	local invite = Instance.new("ProximityPrompt")
	invite.ActionText = "Ouvrir le coffre"
	invite.ObjectText = "Coffre au trésor"
	invite.HoldDuration = 1
	invite.MaxActivationDistance = 12
	invite.RequiresLineOfSight = false
	invite.Parent = caisse
	modele.Parent = workspace
	return modele, invite, couvercle
end

local function recompense(joueur)
	local stats = joueur:FindFirstChild("leaderstats")
	-- 1 fois sur 4 : un œuf (souvent un des premiers, parfois un plus rare) ; sinon de l'argent
	if hasard:NextNumber() < 0.25 then
		local i = math.min(#Config.LISTE_OEUFS, 1 + math.floor((-math.log(1 - hasard:NextNumber() * 0.999)) * 1.5))
		local cle = Config.LISTE_OEUFS[i]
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
		return Config.OEUFS[cle].nom
	end
	local revenu = joueur:GetAttribute("ArgentParSeconde") or 0
	local gain = math.floor(math.max(500 * Config.multiplicateur(joueur), revenu * hasard:NextNumber(60, 180)))
	if stats and stats:FindFirstChild("Argent") then
		stats.Argent.Value += gain
	end
	return "+" .. formater(gain)
end

task.wait(60)
while true do
	local position = pointAuSol()
	if position and #Players:GetPlayers() > 0 then
		local modele, invite, couvercle = creerCoffre(position)
		evChat:FireAllClients("Un coffre au trésor est apparu entre la place et les bases ! Cherche le rayon de lumière.", Color3.fromRGB(255, 210, 90))
		for _, j in Players:GetPlayers() do
			evNotif:FireClient(j, "Un coffre au trésor est apparu ! Cherche le rayon de lumière.")
		end
		local ouvert = false
		invite.Triggered:Connect(function(joueur)
			if ouvert then
				return
			end
			ouvert = true
			invite.Enabled = false
			Sons.jouerSur(couvercle, "Fanfare")
			TweenService:Create(couvercle, TweenInfo.new(0.5, Enum.EasingStyle.Back), { CFrame = couvercle.CFrame * CFrame.new(0, 0.6, 1) * CFrame.Angles(math.rad(60), 0, 0) }):Play()
			local gain = recompense(joueur)
			evNotif:FireClient(joueur, "Coffre au trésor : " .. gain .. " !")
			evChat:FireAllClients(joueur.DisplayName .. " a trouvé le coffre au trésor (" .. gain .. ") !", Color3.fromRGB(255, 210, 90))
			task.delay(3, function()
				modele:Destroy()
			end)
		end)
		local debut = os.clock()
		while not ouvert and os.clock() - debut < DUREE do
			task.wait(1)
		end
		if not ouvert then
			modele:Destroy()
		end
	end
	task.wait(hasard:NextNumber(240, 360))
end
