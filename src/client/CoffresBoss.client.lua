-- Ton coffre personnel après un boss : il n'existe que sur TON écran (les autres joueurs ne le voient pas).
-- Il tombe du ciel dans un faisceau de lumière de sa rareté, brille et lâche des particules de sa couleur.
-- On s'approche, on le ramasse (le serveur vérifie), on le porte devant soi, il s'ouvre avec un éclat de lumière,
-- puis la roulette des auras (Auras.client) montre ce qu'on a gagné. Le résultat est tiré par le serveur.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Sons = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sons"))
local joueur = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local evApparait = remotes:WaitForChild("CoffrePersoApparait")
local evRamasser = remotes:WaitForChild("CoffrePersoRamasser")

local BLANC = Color3.new(1, 1, 1)
local coffres = {} -- [id] = { modele, centre, invite, couleur, ... }

local function tween(o, d, props, style, direction)
	local t = TweenService:Create(o, TweenInfo.new(d, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local function piece(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	for k, v in props do
		p[k] = v
	end
	return p
end

-- le modèle de coffre de cette rareté (tes modèles), sinon le plus proche ; sinon un coffre simple
local function modeleCoffre(indice)
	local dossier = ReplicatedStorage:FindFirstChild("ModelesCoffres")
	local meilleur, ecart = nil, math.huge
	for _, m in dossier and dossier:GetChildren() or {} do
		local r = m:GetAttribute("Rarete") or 1
		local e = math.abs(r - indice) + (r > indice and 0.5 or 0)
		if e < ecart then
			meilleur, ecart = m, e
		end
	end
	if meilleur then
		return meilleur:Clone()
	end
	local infos = Config.COFFRES_BOSS[indice]
	local m = Instance.new("Model")
	piece({ Name = "Caisse", Size = Vector3.new(3.6, 2, 2.4), Color = infos.couleur, Material = Enum.Material.Wood, Parent = m })
	piece({ Name = "Couvercle", Size = Vector3.new(3.7, 0.9, 2.5), Color = infos.couleur:Lerp(BLANC, 0.15), Material = Enum.Material.Wood,
		CFrame = CFrame.new(0, 1.45, 0), Parent = m })
	piece({ Name = "Serrure", Size = Vector3.new(0.6, 0.7, 0.2), Color = infos.metal, Material = Enum.Material.Metal, CFrame = CFrame.new(0, 0.9, -1.3), Parent = m })
	return m
end

-- faisceau de lumière du ciel vers le coffre, de la couleur de sa rareté (plus large et plus fort pour les rares)
local function faisceau(parent, position, couleur, force)
	local bas = piece({ Name = "BasFaisceau", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(position), Parent = parent })
	local haut = piece({ Name = "HautFaisceau", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(position + Vector3.new(0, 300, 0)), Parent = parent })
	local a0 = Instance.new("Attachment")
	a0.Parent = bas
	local a1 = Instance.new("Attachment")
	a1.Parent = haut
	local rayons = {}
	for _, f in { { 6 * force, couleur, 0.65, 2 }, { 2.6 * force, couleur:Lerp(BLANC, 0.5), 0.35, 4 }, { 0.9 * force, BLANC, 0.05, 8 } } do
		local b = Instance.new("Beam")
		b.Attachment0 = a0
		b.Attachment1 = a1
		b.Width0 = f[1]
		b.Width1 = f[1] * 1.4
		b.FaceCamera = true
		b.LightEmission = 1
		b.LightInfluence = 0
		b.Color = ColorSequence.new(f[2])
		b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, f[3]), NumberSequenceKeypoint.new(0.7, math.min(1, f[3] + 0.3)), NumberSequenceKeypoint.new(1, 1) })
		b.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		b.TextureMode = Enum.TextureMode.Wrap
		b.TextureLength = 12
		b.TextureSpeed = f[4] * 0.1
		b.Parent = bas
		table.insert(rayons, b)
	end
	return rayons
end

local function apparaitre(id, indice, position)
	local infos = Config.COFFRES_BOSS[indice] or Config.COFFRES_BOSS[1]
	local couleur = infos.couleur
	local force = 0.8 + (indice - 1) * 0.35
	local dossier = Instance.new("Model")
	dossier.Name = "MonCoffreBoss"
	local modele = modeleCoffre(indice)
	local _, taille = modele:GetBoundingBox()
	pcall(function()
		modele:ScaleTo(modele:GetScale() * (2.6 + indice * 0.3) / math.max(taille.Y, 0.05))
	end)
	local boite, tailleF = modele:GetBoundingBox()
	modele.WorldPivot = boite * CFrame.new(0, -tailleF.Y / 2, 0)
	modele.Parent = dossier
	local sol = CFrame.new(position) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
	local centre = piece({ Name = "Centre", Size = Vector3.new(1, 1, 1), Transparency = 1, CFrame = sol + Vector3.new(0, tailleF.Y / 2, 0), Parent = dossier })
	-- lumière qui sort du coffre
	local lumiere = Instance.new("PointLight")
	lumiere.Color = couleur
	lumiere.Range = 10 + indice * 4
	lumiere.Brightness = 1.5 + indice * 0.4
	lumiere.Shadows = false
	lumiere.Parent = centre
	-- particules de la rareté qui montent
	local monte = Instance.new("ParticleEmitter")
	monte.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	monte.Color = ColorSequence.new(BLANC, couleur)
	monte.LightEmission = 1
	monte.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.3, 0.5 + indice * 0.12), NumberSequenceKeypoint.new(1, 0) })
	monte.Lifetime = NumberRange.new(1.2, 2.2)
	monte.Speed = NumberRange.new(1.5, 3.5)
	monte.SpreadAngle = Vector2.new(35, 35)
	monte.EmissionDirection = Enum.NormalId.Top
	monte.Rate = 6 + indice * 5
	monte.Parent = centre
	-- anneau au sol qui respire
	local anneau = piece({ Name = "AnneauCoffre", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Color = couleur, Transparency = 0.45,
		Size = Vector3.new(0.1, 7 + indice, 7 + indice), CFrame = sol * CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, math.rad(90)), Parent = dossier })
	local rayons = faisceau(dossier, position, couleur, force)
	-- invite : ramasser (seulement chez toi)
	local invite = Instance.new("ProximityPrompt")
	invite.ActionText = "Ramasser"
	invite.ObjectText = infos.nom
	invite.HoldDuration = 0.4
	invite.MaxActivationDistance = 12
	invite.RequiresLineOfSight = false
	invite.Parent = centre
	dossier.Parent = workspace

	-- il tombe du ciel dans le faisceau
	local arrivee = sol
	modele:PivotTo(arrivee + Vector3.new(0, 60, 0))
	local debut = os.clock()
	local etat = { modele = modele, dossier = dossier, centre = centre, invite = invite, couleur = couleur, indice = indice, lumiere = lumiere,
		anneau = anneau, rayons = rayons, porte = false, sol = sol, taille = tailleF }
	coffres[id] = etat
	etat.lien = RunService.RenderStepped:Connect(function()
		local t = os.clock() - debut
		if etat.porte then
			return
		end
		if t < 0.8 then
			local a = t / 0.8
			modele:PivotTo(arrivee + Vector3.new(0, 60 * (1 - a * a), 0))
		else
			if not etat.atterri then
				etat.atterri = true
				Sons.jouerSur(centre, "BossEboulement")
				local onde = piece({ Name = "Onde", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Color = couleur, Transparency = 0.2,
					Size = Vector3.new(0.1, 2, 2), CFrame = sol * CFrame.new(0, 0.15, 0) * CFrame.Angles(0, 0, math.rad(90)), Parent = workspace })
				tween(onde, 0.6, { Size = Vector3.new(0.1, 26, 26), Transparency = 1 }, Enum.EasingStyle.Quart)
				Debris:AddItem(onde, 0.7)
			end
			-- il flotte un tout petit peu et tourne doucement
			local b = t - 0.8
			modele:PivotTo(arrivee * CFrame.new(0, 0.25 + math.sin(b * 2) * 0.25, 0) * CFrame.Angles(0, b * 0.4, 0))
			anneau.Transparency = 0.45 + math.sin(b * 3) * 0.15
			lumiere.Brightness = (1.5 + indice * 0.4) * (0.85 + math.sin(b * 2.4) * 0.15)
		end
	end)
	invite.Triggered:Connect(function()
		invite.Enabled = false
		evRamasser:FireServer(id)
	end)
	Sons.jouer(indice >= 4 and "Legendaire" or "Revelation")
end

-- porté devant soi, puis il s'ouvre
local function porterEtOuvrir(id)
	local etat = coffres[id]
	if not etat then
		return
	end
	etat.porte = true
	etat.invite:Destroy()
	for _, b in etat.rayons do
		tween(b, 0.6, { Width0 = 0, Width1 = 0 })
	end
	tween(etat.anneau, 0.4, { Transparency = 1 })
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	local debut = os.clock()
	local depart = etat.modele:GetPivot()
	local lien
	lien = RunService.RenderStepped:Connect(function()
		local t = os.clock() - debut
		racine = racine and racine.Parent and racine or nil
		if not racine then
			lien:Disconnect()
			return
		end
		-- dans les bras : devant le personnage, à hauteur de poitrine (il secoue de plus en plus avant de s'ouvrir)
		local echelle = math.clamp(t / 0.35, 0, 1)
		local tenu = racine.CFrame * CFrame.new(0, -0.6, -2.6) * CFrame.Angles(0, math.pi, 0)
		local secoue = t > 0.6 and math.sin(t * 40) * math.min(0.12, (t - 0.6) * 0.15) or 0
		local cf = depart:Lerp(tenu, echelle) * CFrame.Angles(0, 0, secoue)
		etat.modele:PivotTo(cf)
		etat.centre.CFrame = cf + Vector3.new(0, etat.taille.Y / 2, 0)
		if t > 1.9 then
			lien:Disconnect()
			-- ouverture : éclat de lumière, rayons et étincelles de la rareté
			local centre = etat.centre.Position
			local eclat = piece({ Name = "Eclat", Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, Color = etat.couleur:Lerp(BLANC, 0.4),
				Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(centre), Parent = workspace })
			tween(eclat, 0.45, { Size = Vector3.new(14, 14, 14), Transparency = 1 }, Enum.EasingStyle.Quart)
			Debris:AddItem(eclat, 0.5)
			local e = Instance.new("ParticleEmitter")
			e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			e.Color = ColorSequence.new(BLANC, etat.couleur)
			e.LightEmission = 1
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
			e.Lifetime = NumberRange.new(0.6, 1.2)
			e.Speed = NumberRange.new(12, 24)
			e.SpreadAngle = Vector2.new(180, 180)
			e.Drag = 3
			e.Rate = 0
			e.Parent = etat.centre
			e:Emit(30 + etat.indice * 12)
			tween(etat.lumiere, 0.2, { Brightness = 8, Range = 30 })
			Sons.jouerSur(etat.centre, "Coffre")
			for _, d in etat.modele:GetDescendants() do
				if d:IsA("BasePart") then
					tween(d, 0.6, { Transparency = 1 })
				end
			end
			task.delay(0.8, function()
				etat.lien:Disconnect()
				etat.dossier:Destroy()
				coffres[id] = nil
			end)
		end
	end)
end

evApparait.OnClientEvent:Connect(function(id, indice, position)
	if typeof(id) == "string" and typeof(position) == "Vector3" then
		apparaitre(id, indice, position)
	end
end)
evRamasser.OnClientEvent:Connect(function(id, ok)
	local etat = coffres[id]
	if not etat then
		return
	end
	if ok then
		porterEtOuvrir(id)
	else
		etat.invite.Enabled = true
		Sons.jouer("Refus")
	end
end)
