-- Pièces d'or à ramasser (envoyées par Aimant.server, visibles seulement chez toi) et effet du pass « Aimant ».
-- Une pièce tourne et flotte au sol avec un petit éclat. Sans le pass : on passe dessus pour la prendre.
-- Avec le pass : dès qu'elle entre dans le rayon de l'aimant, elle s'envole vers toi en courbe avec une traînée,
-- un anneau d'aspiration se resserre autour de toi, puis « +X $ » saute au-dessus de ta tête.
-- Le serveur vérifie tout (la pièce existe, la distance, le pass) et donne l'argent : ici, ce n'est que l'image.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Sons = require(Shared:WaitForChild("Sons"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local evApparait = remotes:WaitForChild("PieceApparait")
local evRamasser = remotes:WaitForChild("PieceRamasser")
local joueur = Players.LocalPlayer

local RAYON_AIMANT = 32 -- le même que le serveur (Config.RAYON_AIMANT)
local RAYON_PIED = 5
local DUREE_VIE = 44
local OR = Color3.fromRGB(255, 200, 50)
local OR_CLAIR = Color3.fromRGB(255, 240, 150)
local OR_FONCE = Color3.fromRGB(200, 120, 20)

local dossier = Instance.new("Folder")
dossier.Name = "MesPieces"
dossier.Parent = workspace

local pieces = {} -- [id] = { modele, base, position, naissance, etat = "sol" | "vol" | "attente", depart, debutVol }

local function tween(objet, duree, props, style, sens)
	local t = TweenService:Create(objet, TweenInfo.new(duree, style or Enum.EasingStyle.Quad, sens or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local function piece(parent, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	p.Parent = parent
	return p
end

-- une belle pièce : tranche dorée, face brillante en relief, étoile au centre, petite lumière et éclats
local function creerPiece(position)
	local modele = Instance.new("Model")
	modele.Name = "Piece"
	local base = piece(modele, { Name = "Tranche", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.38, 2.3, 2.3), Color = OR_FONCE,
		Material = Enum.Material.Metal, Reflectance = 0.15, CFrame = CFrame.new(position) })
	local face = piece(modele, { Name = "Face", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.44, 1.95, 1.95), Color = OR,
		Material = Enum.Material.Metal, Reflectance = 0.3, CFrame = base.CFrame })
	local centre = piece(modele, { Name = "Centre", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 1.2, 1.2), Color = OR_CLAIR,
		Material = Enum.Material.Metal, Reflectance = 0.35, CFrame = base.CFrame })
	-- étoile en relief (5 petites branches) des deux côtés
	local branches = {}
	for cote = -1, 1, 2 do
		for k = 0, 4 do
			local a = k / 5 * math.pi * 2
			local b = piece(modele, { Name = "Etoile", Size = Vector3.new(0.08, 0.55, 0.22), Color = Color3.fromRGB(255, 250, 220), Material = Enum.Material.Neon,
				CFrame = base.CFrame })
			table.insert(branches, { b, CFrame.new(cote * 0.26, 0, 0) * CFrame.Angles(a, 0, 0) * CFrame.new(0, 0.24, 0) })
		end
	end
	local lumiere = Instance.new("PointLight")
	lumiere.Color = OR_CLAIR
	lumiere.Range = 7
	lumiere.Brightness = 0.9
	lumiere.Shadows = false
	lumiere.Parent = base
	local eclat = Instance.new("ParticleEmitter")
	eclat.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	eclat.Color = ColorSequence.new(OR_CLAIR, Color3.new(1, 1, 1))
	eclat.LightEmission = 1
	eclat.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	eclat.Transparency = NumberSequence.new(0.1, 1)
	eclat.Lifetime = NumberRange.new(0.6, 1)
	eclat.Speed = NumberRange.new(0.5, 1.5)
	eclat.SpreadAngle = Vector2.new(180, 180)
	eclat.Rate = 3
	eclat.Parent = base
	-- traînée pour le vol vers le joueur (coupée tant que la pièce est posée)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.7, 0)
	a0.Parent = base
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.7, 0)
	a1.Parent = base
	local trainee = Instance.new("Trail")
	trainee.Attachment0 = a0
	trainee.Attachment1 = a1
	trainee.Color = ColorSequence.new(OR_CLAIR, OR)
	trainee.Transparency = NumberSequence.new(0.2, 1)
	trainee.LightEmission = 1
	trainee.Lifetime = 0.25
	trainee.Enabled = false
	trainee.Parent = base
	-- ombre ronde au sol
	local ombre = piece(modele, { Name = "Ombre", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.05, 1.8, 1.8), Color = Color3.new(0, 0, 0),
		Material = Enum.Material.SmoothPlastic, Transparency = 0.7, CFrame = CFrame.new(position - Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90)) })
	modele.PrimaryPart = base
	modele.Parent = dossier
	return {
		modele = modele, base = base, face = face, centre = centre, branches = branches, ombre = ombre, trainee = trainee, eclat = eclat,
	}
end

local function placer(p, cf)
	p.base.CFrame = cf
	p.face.CFrame = cf
	p.centre.CFrame = cf
	for _, b in p.branches do
		b[1].CFrame = cf * b[2]
	end
end

local function supprimer(id)
	local p = pieces[id]
	if p then
		pieces[id] = nil
		p.visuel.modele:Destroy()
	end
end

-- ===== Effets =====
local function anneauAspiration(racine)
	-- un anneau doré au sol qui se resserre du bord de l'aimant jusqu'au joueur
	local anneau = piece(workspace, { Name = "AnneauAimant", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, RAYON_AIMANT * 2, RAYON_AIMANT * 2),
		Color = OR, Material = Enum.Material.ForceField, Transparency = 0.15,
		CFrame = CFrame.new(racine.Position - Vector3.new(0, 2.9, 0)) * CFrame.Angles(0, 0, math.rad(90)) })
	tween(anneau, 0.45, { Size = Vector3.new(0.15, 3, 3), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.5, function()
		anneau:Destroy()
	end)
end

local ecran = Instance.new("ScreenGui")
ecran.Name = "PiecesRamassees"
ecran.ResetOnSpawn = false
ecran.DisplayOrder = 24
ecran.Parent = joueur:WaitForChild("PlayerGui")

local function plusArgent(racine, valeur)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(160, 50)
	gui.StudsOffsetWorldSpace = Vector3.new(math.random(-10, 10) / 10, 3, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Adornee = racine
	gui.Parent = ecran
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.LuckiestGuy
	t.TextScaled = true
	t.Text = "+" .. Config.abreger(valeur) .. " $"
	t.TextColor3 = Color3.fromRGB(255, 225, 90)
	t.Parent = gui
	local trait = Instance.new("UIStroke")
	trait.Thickness = 3
	trait.Color = Color3.fromRGB(120, 70, 10)
	trait.Parent = t
	local echelle = Instance.new("UIScale")
	echelle.Scale = 0.4
	echelle.Parent = t
	tween(echelle, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	tween(gui, 0.9, { StudsOffsetWorldSpace = gui.StudsOffsetWorldSpace + Vector3.new(0, 3, 0) })
	task.delay(0.5, function()
		tween(t, 0.4, { TextTransparency = 1 })
		tween(trait, 0.4, { Transparency = 1 })
	end)
	task.delay(1, function()
		gui:Destroy()
	end)
end

local function eclatRamassage(position)
	local p = piece(workspace, { Name = "EclatPiece", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(position) })
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(OR_CLAIR, OR)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new(0, 1)
	e.Lifetime = NumberRange.new(0.3, 0.6)
	e.Speed = NumberRange.new(6, 12)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = 0
	e.Parent = p
	e:Emit(14)
	task.delay(0.8, function()
		p:Destroy()
	end)
end

-- ===== Apparition =====
evApparait.OnClientEvent:Connect(function(id, position, _valeur)
	if typeof(id) ~= "number" or typeof(position) ~= "Vector3" or pieces[id] then
		return
	end
	local visuel = creerPiece(position + Vector3.new(0, 12, 0))
	pieces[id] = { visuel = visuel, position = position, naissance = os.clock(), etat = "sol", decalage = math.random() * 6 }
	-- elle tombe du ciel avec un petit rebond
	local chute = Instance.new("NumberValue")
	chute.Value = 12
	pieces[id].chute = chute
	tween(chute, 0.6, { Value = 0 }, Enum.EasingStyle.Bounce)
	task.delay(0.7, function()
		chute:Destroy()
	end)
end)

evRamasser.OnClientEvent:Connect(function(id, valeur)
	local p = pieces[id]
	if not p then
		return
	end
	if valeur then
		local racine = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart")
		local position = p.visuel.base.Position
		supprimer(id)
		Sons.jouer("Pieces", 1 + math.random() * 0.2)
		eclatRamassage(position)
		if racine then
			plusArgent(racine, valeur)
		end
	else
		-- refusé (trop loin, expirée...) : la pièce retourne à sa place, ou disparaît si elle est trop vieille
		if os.clock() - p.naissance > DUREE_VIE then
			supprimer(id)
		else
			p.etat = "sol"
			p.visuel.trainee.Enabled = false
			p.visuel.eclat.Rate = 3
			p.visuel.ombre.Transparency = 0.7
			p.visuel.base.Size = Vector3.new(0.38, 2.3, 2.3)
			for _, morceau in p.visuel.modele:GetChildren() do
				if morceau:IsA("BasePart") then
					morceau.LocalTransparencyModifier = 0
				end
			end
		end
	end
end)

-- ===== Boucle : animation des pièces, ramassage à pied, aimant =====
RunService.RenderStepped:Connect(function()
	if next(pieces) == nil then
		return
	end
	local maintenant = os.clock()
	local racine = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart")
	local aimant = joueur:GetAttribute("PassAutoCash") == true
	local aspire = false
	for id, p in pieces do
		local age = maintenant - p.naissance
		if age > DUREE_VIE and p.etat == "sol" then
			supprimer(id)
			continue
		end
		if p.etat == "sol" then
			local hauteur = (p.chute and p.chute.Value or 0) + math.sin(maintenant * 2.4 + p.decalage) * 0.25
			local cf = CFrame.new(p.position + Vector3.new(0, hauteur, 0)) * CFrame.Angles(0, maintenant * 2.2 + p.decalage, 0)
			placer(p.visuel, cf)
			-- elle clignote juste avant de disparaître
			if age > DUREE_VIE - 5 then
				local cache = math.floor(maintenant * 8) % 2 == 0
				for _, morceau in p.visuel.modele:GetChildren() do
					if morceau:IsA("BasePart") and morceau.Name ~= "Ombre" then
						morceau.LocalTransparencyModifier = cache and 0.7 or 0
					end
				end
			end
			if racine then
				local ecart = racine.Position - p.position
				local distance = Vector2.new(ecart.X, ecart.Z).Magnitude
				if math.abs(ecart.Y) < 14 and (distance < RAYON_PIED or (aimant and distance < RAYON_AIMANT)) then
					p.etat = "vol"
					p.debutVol = maintenant
					p.depart = p.visuel.base.Position
					p.visuel.trainee.Enabled = true
					p.visuel.eclat.Rate = 25
					p.visuel.ombre.Transparency = 1
					if distance >= RAYON_PIED then
						aspire = true
					end
					evRamasser:FireServer(id)
				end
			end
		elseif p.etat == "vol" and racine then
			-- vol en courbe vers le joueur : elle monte un peu, accélère et finit dans sa poitrine
			local t = math.clamp((maintenant - p.debutVol) / 0.35, 0, 1)
			local doux = t * t * (3 - 2 * t)
			local arrivee = racine.Position + Vector3.new(0, 0.5, 0)
			local milieu = (p.depart + arrivee) / 2 + Vector3.new(0, 5, 0)
			local a = p.depart:Lerp(milieu, doux)
			local b = milieu:Lerp(arrivee, doux)
			local position = a:Lerp(b, doux)
			placer(p.visuel, CFrame.new(position) * CFrame.Angles(0, maintenant * 14, 0))
			local taille = 1 - doux * 0.5
			p.visuel.base.Size = Vector3.new(0.38, 2.3 * taille, 2.3 * taille)
			if t >= 1 then
				p.etat = "attente" -- on attend la réponse du serveur (elle reste cachée sur le joueur)
				for _, morceau in p.visuel.modele:GetChildren() do
					if morceau:IsA("BasePart") then
						morceau.LocalTransparencyModifier = 1
					end
				end
			end
		end
	end
	if aspire and racine then
		anneauAspiration(racine)
	end
end)

-- les pièces restent même si le personnage meurt ; on vide tout seulement si on quitte
joueur.AncestryChanged:Connect(function()
	if not joueur.Parent then
		dossier:Destroy()
	end
end)
