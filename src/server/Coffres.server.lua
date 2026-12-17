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

-- un vrai coffre au trésor : caisse creuse en planches avec coins dorés, couvercle bombé qui pivote
-- sur sa charnière à l'arrière, et un tas de pièces et de gemmes à l'intérieur.
local LARGEUR, PROFONDEUR, HAUTEUR = 4.6, 3, 2.4
local RAYON = PROFONDEUR / 2
local BOIS = Color3.fromRGB(150, 92, 48)
local BOIS_FONCE = Color3.fromRGB(110, 66, 34)
local OR = Color3.fromRGB(255, 196, 60)

-- coffre de tes packs (un modèle dont le nom contient chest / coffre / treasure) : plus de coffre fait à la main
local function chercherCoffre()
	for _, lieu in { game:GetService("ServerStorage"), ReplicatedStorage:FindFirstChild("ModelesObjets3D") } do
		if lieu then
			for _, d in lieu:GetDescendants() do
				local nom = string.lower(d.Name)
				if (d:IsA("Model") or d:IsA("MeshPart")) and (nom:find("chest") or nom:find("coffre") or nom:find("treasure")) then
					return d
				end
			end
		end
	end
	return nil
end

local function creerCoffreDuPack(source, position)
	local modele = Instance.new("Model")
	modele.Name = "CoffreTresor"
	local visuel = source:Clone()
	if visuel:IsA("BasePart") then
		visuel.Parent = modele
	else
		for _, enfant in visuel:GetChildren() do
			enfant.Parent = modele
		end
		visuel:Destroy()
	end
	for _, d in modele:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
		end
	end
	local _, taille = modele:GetBoundingBox()
	pcall(function()
		modele:ScaleTo(modele:GetScale() * 3.6 / math.max(taille.Y, 0.05))
	end)
	local cf = CFrame.new(position) * CFrame.Angles(0, hasard:NextNumber(0, math.pi * 2), 0)
	modele:PivotTo(cf * (modele:GetPivot() - modele:GetPivot().Position))
	local boite, tailleFinale = modele:GetBoundingBox()
	modele:PivotTo(modele:GetPivot() + (position - (boite.Position - Vector3.new(0, tailleFinale.Y / 2, 0))))
	boite = modele:GetBoundingBox()
	local centre = bloc(modele, { Name = "Centre", Size = Vector3.new(1, 1, 1), CFrame = boite, Transparency = 1, CanCollide = false, CanQuery = false })
	local rayon = bloc(modele, { Name = "Rayon", Shape = Enum.PartType.Cylinder, Size = Vector3.new(120, 3, 3), CFrame = CFrame.new(position) * CFrame.new(0, 62, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 220, 110), Transparency = 0.6, CanCollide = false, CanQuery = false, CastShadow = false })
	TweenService:Create(rayon, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.85 }):Play()
	local lueur = Instance.new("PointLight")
	lueur.Color = Color3.fromRGB(255, 210, 120)
	lueur.Range = 12
	lueur.Brightness = 1.2
	lueur.Parent = centre
	local invite = Instance.new("ProximityPrompt")
	invite.ActionText = "Ouvrir le coffre"
	invite.ObjectText = "Coffre au trésor"
	invite.HoldDuration = 1
	invite.MaxActivationDistance = 12
	invite.RequiresLineOfSight = false
	invite.Parent = centre
	modele.Parent = workspace
	-- le couvercle : les morceaux du haut du coffre (au-dessus de 55 % de sa hauteur).
	-- Il pivote sur sa charnière, au bord arrière du haut de la caisse.
	local boiteC, tailleC = modele:GetBoundingBox()
	local couvercle = {}
	local seuil = boiteC.Position.Y - tailleC.Y / 2 + tailleC.Y * 0.55
	for _, d in modele:GetDescendants() do
		if d:IsA("BasePart") and d ~= centre and d.Name ~= "Rayon" and d.Position.Y > seuil then
			table.insert(couvercle, d)
		end
	end
	-- côté de la charnière : à l'opposé de l'avant du coffre (on prend le côté le plus long comme largeur)
	local axeLargeur = tailleC.X >= tailleC.Z and boiteC.RightVector or boiteC.LookVector
	local versArriere = tailleC.X >= tailleC.Z and boiteC.LookVector or -boiteC.RightVector
	local profondeur = tailleC.X >= tailleC.Z and tailleC.Z or tailleC.X
	local charniere = CFrame.fromMatrix(boiteC.Position + versArriere * (profondeur / 2) + Vector3.new(0, seuil - boiteC.Position.Y, 0), axeLargeur, Vector3.yAxis)
	local positions = {}
	for _, d in couvercle do
		positions[d] = charniere:ToObjectSpace(d.CFrame)
	end
	local coffre = { modele = modele, invite = invite }
	function coffre.ouvrir()
		Sons.jouerSur(centre, "Fanfare")
		TweenService:Create(lueur, TweenInfo.new(0.5), { Brightness = 3 }):Play()
		-- petit saut du coffre, puis le couvercle s'ouvre en arrière avec un rebond
		task.spawn(function()
			local debutOuverture = os.clock()
			while true do
				local t = math.min(1, (os.clock() - debutOuverture) / 0.8)
				local e = 1 - (1 - t) ^ 3
				local rebond = math.sin(t * math.pi * 3) * (1 - t) * 0.15
				local angle = math.rad(105) * e + rebond
				local pivot = charniere * CFrame.fromAxisAngle(Vector3.xAxis, -angle) -- vers l'arrière
				for d, local_ in positions do
					d.CFrame = pivot * local_
				end
				if t >= 1 then
					break
				end
				task.wait()
			end
		end)
		-- des pièces d'or qui sautent hors du coffre
		for _ = 1, 12 do
			local p = Instance.new("Part")
			p.Name = "PieceVolante"
			p.Shape = Enum.PartType.Cylinder
			p.Size = Vector3.new(0.15, 0.7, 0.7)
			p.Material = Enum.Material.Metal
			p.Color = Color3.fromRGB(255, 215, 80)
			p.CanQuery = false
			p.CanTouch = false
			p.CFrame = CFrame.new(boiteC.Position + Vector3.new(0, tailleC.Y * 0.4, 0))
			p.Parent = workspace
			p.AssemblyLinearVelocity = Vector3.new(hasard:NextNumber(-8, 8), hasard:NextNumber(22, 32), hasard:NextNumber(-8, 8))
			p.AssemblyAngularVelocity = Vector3.new(hasard:NextNumber(-10, 10), hasard:NextNumber(-10, 10), hasard:NextNumber(-10, 10))
			task.delay(2.5, function()
				p:Destroy()
			end)
		end
		local eclat = Instance.new("ParticleEmitter")
		eclat.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		eclat.Color = ColorSequence.new(Color3.fromRGB(255, 230, 130))
		eclat.LightEmission = 1
		eclat.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
		eclat.Lifetime = NumberRange.new(0.8, 1.4)
		eclat.Speed = NumberRange.new(10, 18)
		eclat.SpreadAngle = Vector2.new(30, 30)
		eclat.Acceleration = Vector3.new(0, -20, 0)
		eclat.Rate = 0
		eclat.EmissionDirection = Enum.NormalId.Top
		eclat.Parent = centre
		eclat:Emit(45)
		TweenService:Create(rayon, TweenInfo.new(0.6), { Transparency = 1 }):Play()
	end
	return coffre
end

local function creerCoffre(position)
	local source = chercherCoffre()
	if source then
		return creerCoffreDuPack(source, position)
	end
	-- pas de coffre dans tes packs : pas d'événement coffre (plus de coffre fait à la main)
	if true then
		return nil
	end
	local modele = Instance.new("Model")
	modele.Name = "CoffreTresor"
	local cf = CFrame.new(position) * CFrame.Angles(0, hasard:NextNumber(0, math.pi * 2), 0)
	local function piece(props)
		props.CanCollide = props.CanCollide == true
		props.CastShadow = false
		return bloc(modele, props)
	end
	-- caisse creuse : fond, quatre parois en planches
	piece({ Name = "Fond", Size = Vector3.new(LARGEUR, 0.3, PROFONDEUR), CFrame = cf * CFrame.new(0, 0.15, 0), Material = Enum.Material.WoodPlanks, Color = BOIS_FONCE, CanCollide = true })
	for _, cote in { -1, 1 } do
		piece({ Name = "Paroi", Size = Vector3.new(LARGEUR, HAUTEUR, 0.3), CFrame = cf * CFrame.new(0, HAUTEUR / 2, cote * (PROFONDEUR / 2 - 0.15)),
			Material = Enum.Material.WoodPlanks, Color = BOIS, CanCollide = true })
		piece({ Name = "Paroi", Size = Vector3.new(0.3, HAUTEUR, PROFONDEUR - 0.6), CFrame = cf * CFrame.new(cote * (LARGEUR / 2 - 0.15), HAUTEUR / 2, 0),
			Material = Enum.Material.WoodPlanks, Color = BOIS, CanCollide = true })
	end
	-- coins en or et sangles
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			piece({ Name = "CoinOr", Size = Vector3.new(0.42, HAUTEUR + 0.1, 0.42), CFrame = cf * CFrame.new(x * (LARGEUR / 2 - 0.12), HAUTEUR / 2, z * (PROFONDEUR / 2 - 0.12)),
				Material = Enum.Material.Metal, Color = OR })
			piece({ Name = "Sangle", Size = Vector3.new(0.35, HAUTEUR - 0.2, 0.08), CFrame = cf * CFrame.new(x * 1.3, HAUTEUR / 2 + 0.05, z * (PROFONDEUR / 2 + 0.02)),
				Material = Enum.Material.Metal, Color = OR })
		end
	end
	piece({ Name = "Bordure", Size = Vector3.new(LARGEUR + 0.1, 0.2, PROFONDEUR + 0.1), CFrame = cf * CFrame.new(0, HAUTEUR - 0.1, 0), Material = Enum.Material.Metal, Color = OR })
	-- trésor à l'intérieur : un tas d'or, des pièces et des gemmes
	local tas = piece({ Name = "TasDOr", Shape = Enum.PartType.Ball, Size = Vector3.new(LARGEUR - 0.8, 1.6, PROFONDEUR - 0.8), CFrame = cf * CFrame.new(0, HAUTEUR - 0.75, 0),
		Material = Enum.Material.Metal, Color = Color3.fromRGB(255, 205, 70) })
	for _ = 1, 9 do
		piece({ Name = "Piece", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 0.6, 0.6),
			CFrame = cf * CFrame.new(hasard:NextNumber(-1.5, 1.5), HAUTEUR - 0.05 + hasard:NextNumber(-0.1, 0.15), hasard:NextNumber(-0.8, 0.8))
				* CFrame.Angles(0, hasard:NextNumber(0, 6), math.rad(90) + hasard:NextNumber(-0.5, 0.5)),
			Material = Enum.Material.Metal, Color = Color3.fromRGB(255, 215, 80) })
	end
	for k, couleur in { Color3.fromRGB(255, 70, 110), Color3.fromRGB(80, 200, 255), Color3.fromRGB(120, 255, 140) } do
		piece({ Name = "Gemme", Size = Vector3.new(0.5, 0.5, 0.5), CFrame = cf * CFrame.new(-1.4 + k * 0.7, HAUTEUR + 0.05, hasard:NextNumber(-0.5, 0.5)) * CFrame.Angles(0.6, 0.8, 0.3),
			Material = Enum.Material.Neon, Color = couleur })
	end
	local lueurTresor = Instance.new("PointLight")
	lueurTresor.Color = Color3.fromRGB(255, 210, 110)
	lueurTresor.Range = 10
	lueurTresor.Brightness = 0
	lueurTresor.Parent = tas

	-- couvercle bombé : planches en arc de cercle, flancs en demi-cercle, sangles dorées et serrure
	local charniere = cf * CFrame.new(0, HAUTEUR, RAYON) -- arête du haut, à l'arrière
	local couvercle = {} -- { partie, position par rapport à la charnière }
	local function morceauCouvercle(props, placement)
		props.CFrame = cf * placement
		local p = piece(props)
		table.insert(couvercle, { p, charniere:ToObjectSpace(p.CFrame) })
		return p
	end
	local PLANCHES = 6
	for k = 0, PLANCHES - 1 do
		local theta = (k + 0.5) / PLANCHES * math.pi
		local surArc = CFrame.new(0, HAUTEUR + RAYON * math.sin(theta), -RAYON * math.cos(theta)) * CFrame.Angles(theta - math.pi / 2, 0, 0)
		morceauCouvercle({ Name = "Planche", Size = Vector3.new(LARGEUR, 0.28, math.pi * RAYON / PLANCHES + 0.06), Material = Enum.Material.WoodPlanks,
			Color = k % 2 == 0 and BOIS or BOIS:Lerp(BOIS_FONCE, 0.3) }, surArc)
		for _, x in { -1.3, 1.3 } do
			morceauCouvercle({ Name = "SangleCouvercle", Size = Vector3.new(0.36, 0.32, math.pi * RAYON / PLANCHES + 0.08), Material = Enum.Material.Metal, Color = OR },
				surArc * CFrame.new(x, 0.03, 0))
		end
	end
	for _, x in { -1, 1 } do
		for tranche = 0, 3 do
			local yMilieu = (tranche + 0.5) / 4 * RAYON
			local largeur = 2 * math.sqrt(RAYON * RAYON - yMilieu * yMilieu)
			morceauCouvercle({ Name = "Flanc", Size = Vector3.new(0.26, RAYON / 4 + 0.02, largeur), Material = Enum.Material.WoodPlanks, Color = BOIS_FONCE },
				CFrame.new(x * (LARGEUR / 2 - 0.13), HAUTEUR + yMilieu, 0))
		end
	end
	local serrure = morceauCouvercle({ Name = "Serrure", Size = Vector3.new(0.8, 0.9, 0.22), Material = Enum.Material.Metal, Color = OR },
		CFrame.new(0, HAUTEUR - 0.05, -RAYON - 0.1))
	morceauCouvercle({ Name = "TrouSerrure", Size = Vector3.new(0.18, 0.32, 0.06), Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(40, 30, 20) },
		CFrame.new(0, HAUTEUR - 0.1, -RAYON - 0.23))

	-- rayon de lumière visible de loin
	local rayon = bloc(modele, { Name = "Rayon", Shape = Enum.PartType.Cylinder, Size = Vector3.new(120, 3, 3), CFrame = cf * CFrame.new(0, 62, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 220, 110), Transparency = 0.6, CanCollide = false, CanQuery = false, CastShadow = false })
	TweenService:Create(rayon, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.85 }):Play()
	local etincelles = Instance.new("ParticleEmitter")
	etincelles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	etincelles.Color = ColorSequence.new(Color3.fromRGB(255, 225, 120))
	etincelles.LightEmission = 1
	etincelles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	etincelles.Lifetime = NumberRange.new(1, 1.6)
	etincelles.Rate = 10
	etincelles.Speed = NumberRange.new(2, 4)
	etincelles.SpreadAngle = Vector2.new(40, 40)
	etincelles.Parent = serrure
	local invite = Instance.new("ProximityPrompt")
	invite.ActionText = "Ouvrir le coffre"
	invite.ObjectText = "Coffre au trésor"
	invite.HoldDuration = 1
	invite.MaxActivationDistance = 12
	invite.RequiresLineOfSight = false
	invite.Parent = serrure
	modele.Parent = workspace

	local coffre = { modele = modele, invite = invite }
	-- ouverture : le couvercle pivote sur sa charnière, le trésor s'illumine et des pièces jaillissent
	function coffre.ouvrir()
		Sons.jouerSur(serrure, "Fanfare")
		task.spawn(function()
			local duree = 0.7
			local debutOuverture = os.clock()
			while true do
				local t = math.min(1, (os.clock() - debutOuverture) / duree)
				local e = 1 - (1 - t) ^ 3
				local angle = math.rad(112) * e
				local pivot = charniere * CFrame.Angles(angle, 0, 0)
				for _, m in couvercle do
					m[1].CFrame = pivot * m[2]
				end
				if t >= 1 then
					break
				end
				task.wait()
			end
		end)
		TweenService:Create(lueurTresor, TweenInfo.new(0.5), { Brightness = 3 }):Play()
		local eclat = Instance.new("ParticleEmitter")
		eclat.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		eclat.Color = ColorSequence.new(Color3.fromRGB(255, 230, 130))
		eclat.LightEmission = 1
		eclat.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
		eclat.Lifetime = NumberRange.new(0.8, 1.4)
		eclat.Speed = NumberRange.new(10, 18)
		eclat.SpreadAngle = Vector2.new(30, 30)
		eclat.Acceleration = Vector3.new(0, -20, 0)
		eclat.Rate = 0
		eclat.EmissionDirection = Enum.NormalId.Top
		eclat.Parent = tas
		eclat:Emit(45)
		-- de vraies pièces qui sautent hors du coffre
		for _ = 1, 10 do
			local p = Instance.new("Part")
			p.Name = "PieceVolante"
			p.Shape = Enum.PartType.Cylinder
			p.Size = Vector3.new(0.15, 0.7, 0.7)
			p.Material = Enum.Material.Metal
			p.Color = Color3.fromRGB(255, 215, 80)
			p.CanQuery = false
			p.CanTouch = false
			p.CFrame = cf * CFrame.new(hasard:NextNumber(-1, 1), HAUTEUR + 0.6, hasard:NextNumber(-0.6, 0.6))
			p.Parent = workspace
			p.AssemblyLinearVelocity = cf.RightVector * hasard:NextNumber(-8, 8) + cf.LookVector * hasard:NextNumber(-8, 8) + Vector3.new(0, hasard:NextNumber(22, 32), 0)
			p.AssemblyAngularVelocity = Vector3.new(hasard:NextNumber(-10, 10), hasard:NextNumber(-10, 10), hasard:NextNumber(-10, 10))
			task.delay(2.5, function()
				p:Destroy()
			end)
		end
		TweenService:Create(rayon, TweenInfo.new(0.6), { Transparency = 1 }):Play()
	end
	return coffre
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
		local coffre = creerCoffre(position)
		if not coffre then
			task.wait(hasard:NextNumber(240, 360))
			continue
		end
		local modele, invite = coffre.modele, coffre.invite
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
			coffre.ouvrir()
			local gain = recompense(joueur)
			evNotif:FireClient(joueur, "Coffre au trésor : " .. gain .. " !")
			evChat:FireAllClients(joueur.DisplayName .. " a trouvé le coffre au trésor (" .. gain .. ") !", Color3.fromRGB(255, 210, 90))
			task.delay(6, function()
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
