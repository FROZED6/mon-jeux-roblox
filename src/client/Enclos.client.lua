-- Fait vivre les pets des coins de fouille des bases.
-- Chaque joueur les affiche et les anime chez lui (plus fluide, moins lourd pour le serveur).
--   • coins de fouille : les pets se baladent sur leur carré de terre, s'arrêtent pour creuser,
--     et la trouvaille (décidée par le serveur) s'affiche au-dessus d'eux
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local ModelesPets = require(Shared:WaitForChild("ModelesPets"))
local Sons = require(Shared:WaitForChild("Sons"))

local carte = workspace:WaitForChild("Carte", math.huge)
local VITESSE = 5 -- studs par seconde (un gros pet marche un peu plus vite)
local DISTANCE_VISIBLE = 350
local POLICE = Enum.Font.LuckiestGuy

local animaux = {} -- [StringValue] = infos du pet affiché

local function pointDansZone(infos)
	if infos.zoneEnclos then
		-- enclos rectangulaire (base) : un point au hasard dedans
		local demiX, demiZ = math.max(1, infos.tailleEnclos.X / 2 - 2), math.max(1, infos.tailleEnclos.Z / 2 - 2)
		return (infos.zoneEnclos * CFrame.new(math.random() * 2 * demiX - demiX, 0, math.random() * 2 * demiZ - demiZ)).Position
	end
	if infos.centre then
		local a = math.random() * math.pi * 2
		local r = math.sqrt(math.random()) * infos.rayon
		return infos.centre + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
	end
	local zone = infos.zone
	local demiX, demiZ = zone.Size.X / 2 - 3, zone.Size.Z / 2 - 3
	return (zone.CFrame * CFrame.new(math.random() * 2 * demiX - demiX, zone.Size.Y / 2, math.random() * 2 * demiZ - demiZ)).Position
end

-- motte de terre : une poignée invisible (c'est elle qu'on déplace) et, collée dessus, une pierre de ton pack
-- « Géode » repeinte en brun terre, sans ses textures. S'il n'y a pas de pierres, une simple boule de terre.
local TERRES = { Color3.fromRGB(116, 80, 52), Color3.fromRGB(98, 66, 42), Color3.fromRGB(128, 90, 58), Color3.fromRGB(106, 74, 48), Color3.fromRGB(88, 62, 40) }
local CAILLOUX = { Color3.fromRGB(150, 146, 140), Color3.fromRGB(128, 124, 120), Color3.fromRGB(170, 162, 150) }
local HERBES = { Color3.fromRGB(96, 170, 70), Color3.fromRGB(80, 150, 60), Color3.fromRGB(120, 185, 80) }
-- une motte de terre que le pet ramasse : jamais deux pareilles (forme, couleur et petit détail au hasard)
-- variantes : motte simple, motte avec un caillou, avec une touffe d'herbe, avec une racine, ou boue plus sombre et luisante
local function motteDeTerre(taille)
	local poignee = Instance.new("Part")
	poignee.Name = "Terre"
	poignee.Anchored = true
	poignee.CanCollide = false
	poignee.CanQuery = false
	poignee.CanTouch = false
	poignee.CastShadow = false
	poignee.Size = Vector3.new(1, 0.8, 0.9) * taille
	poignee.Transparency = 1
	local function morceau(forme, tailleM, decalage, couleur, matiere, rotation)
		local p = Instance.new("Part")
		p.Name = "Motte"
		p.Shape = forme
		p.Material = matiere
		p.Color = couleur
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Massless = true
		p.Size = tailleM
		p.CFrame = poignee.CFrame * CFrame.new(decalage) * (rotation or CFrame.new())
		local soudure = Instance.new("WeldConstraint")
		soudure.Part0 = poignee
		soudure.Part1 = p
		soudure.Parent = p
		p.Parent = poignee
		return p
	end
	local variante = math.random(1, 5)
	local boue = variante == 5
	local base = TERRES[math.random(#TERRES)]
	if boue then
		base = base:Lerp(Color3.fromRGB(50, 36, 26), 0.45)
	end
	-- le corps : 4 à 7 boules de tailles différentes, un peu écrasées, autour du centre
	local nombre = math.random(4, 7)
	for k = 1, nombre do
		local t = taille * (k == 1 and math.random(70, 85) / 100 or math.random(34, 60) / 100)
		local direction = k == 1 and Vector3.zero or Vector3.new(math.random() - 0.5, (math.random() - 0.35) * 0.6, math.random() - 0.5).Unit
		local couleur = base:Lerp(TERRES[math.random(#TERRES)], 0.4):Lerp(Color3.new(0, 0, 0), math.random() * 0.12)
		morceau(Enum.PartType.Ball, Vector3.new(t, t * (0.78 + math.random() * 0.15), t), direction * taille * 0.3, couleur,
			boue and Enum.Material.Mud or Enum.Material.Ground)
	end
	-- quelques miettes qui dépassent
	for _ = 1, math.random(1, 3) do
		local t = taille * math.random(14, 22) / 100
		local d = Vector3.new(math.random() - 0.5, math.random() * 0.4 - 0.1, math.random() - 0.5).Unit * taille * 0.45
		morceau(Enum.PartType.Ball, Vector3.one * t, d, base:Lerp(Color3.new(0, 0, 0), 0.15), Enum.Material.Ground)
	end
	if variante == 2 then
		-- un petit caillou gris pris dans la terre
		local t = taille * math.random(26, 36) / 100
		morceau(Enum.PartType.Block, Vector3.new(t * 1.2, t * 0.8, t), Vector3.new(taille * 0.22, taille * 0.2, -taille * 0.18),
			CAILLOUX[math.random(#CAILLOUX)], Enum.Material.Slate, CFrame.Angles(math.random() * 2, math.random() * 3, math.random()))
	elseif variante == 3 then
		-- une touffe d'herbe sur le dessus
		local couleur = HERBES[math.random(#HERBES)]
		for k = 1, math.random(3, 5) do
			local h = taille * math.random(26, 40) / 100
			morceau(Enum.PartType.Block, Vector3.new(taille * 0.05, h, taille * 0.05), Vector3.new((math.random() - 0.5) * taille * 0.25, taille * 0.3 + h / 2, (math.random() - 0.5) * taille * 0.25),
				couleur:Lerp(Color3.new(1, 1, 1), k * 0.04), Enum.Material.Grass, CFrame.Angles((math.random() - 0.5) * 0.7, k, (math.random() - 0.5) * 0.7))
		end
	elseif variante == 4 then
		-- une petite racine qui sort de la motte
		local couleur = Color3.fromRGB(150, 110, 70)
		morceau(Enum.PartType.Cylinder, Vector3.new(taille * 0.5, taille * 0.07, taille * 0.07), Vector3.new(taille * 0.38, taille * 0.05, taille * 0.1), couleur,
			Enum.Material.Wood, CFrame.Angles(0, math.random() * 3, math.rad(-20)))
		morceau(Enum.PartType.Cylinder, Vector3.new(taille * 0.25, taille * 0.05, taille * 0.05), Vector3.new(taille * 0.55, taille * 0.12, taille * 0.18), couleur,
			Enum.Material.Wood, CFrame.Angles(0, 0.8, math.rad(25)))
	elseif boue then
		-- boue : plus sombre et un peu luisante
		for _, d in poignee:GetChildren() do
			if d:IsA("BasePart") then
				d.Reflectance = 0.08
			end
		end
	end
	return poignee
end

-- le pet gratte la terre : poussière douce + mottes de terre qui sautent en arc derrière lui et retombent
local MOTTES = { Color3.fromRGB(112, 80, 52), Color3.fromRGB(94, 66, 44), Color3.fromRGB(130, 96, 64), Color3.fromRGB(80, 74, 70) }
local function eclabousser(infos, nombre)
	if infos.poussiere then
		infos.poussiere:Emit(math.ceil(nombre / 2))
	end
	local camera = workspace.CurrentCamera
	if not camera or (camera.CFrame.Position - infos.position).Magnitude > 80 then
		return
	end
	local e = infos.echelle or 1
	local arriere = -(infos.direction.LookVector * Vector3.new(1, 0, 1))
	if arriere.Magnitude < 0.1 then
		arriere = Vector3.new(0, 0, 1)
	end
	arriere = arriere.Unit
	for _ = 1, nombre do
		local motte = Instance.new("Part")
		motte.Name = "Motte"
		motte.Anchored = true
		motte.CanCollide = false
		motte.CanQuery = false
		motte.CanTouch = false
		motte.CastShadow = false
		motte.Material = Enum.Material.Ground
		motte.Color = MOTTES[math.random(#MOTTES)]
		local t = (0.18 + math.random() * 0.22) * e
		motte.Size = Vector3.new(t, t * 0.8, t * 0.9)
		local depart = infos.position + infos.direction.LookVector * 0.6 * e + Vector3.new(0, 0.15, 0)
		local cote = Vector3.new(-arriere.Z, 0, arriere.X) * (math.random() - 0.5) * 2
		local vitesse = (arriere * (3 + math.random() * 3) + cote * 2) * e + Vector3.new(0, 6 + math.random() * 4, 0)
		local tourne = Vector3.new(math.random() * 10, math.random() * 10, math.random() * 10)
		motte.CFrame = CFrame.new(depart)
		motte.Parent = workspace
		local debut = os.clock()
		local lien
		lien = RunService.Heartbeat:Connect(function()
			local dt = os.clock() - debut
			if dt > 0.7 then
				lien:Disconnect()
				motte:Destroy()
				return
			end
			local p = depart + vitesse * dt + Vector3.new(0, -30 * dt * dt / 2, 0)
			if p.Y < depart.Y - 0.1 then
				p = Vector3.new(p.X, depart.Y - 0.1, p.Z)
			end
			motte.CFrame = CFrame.new(p) * CFrame.Angles(tourne.X * dt, tourne.Y * dt, tourne.Z * dt)
			motte.Transparency = math.max(0, (dt - 0.45) / 0.25)
		end)
	end
end

local function retirer(valeur)
	local infos = animaux[valeur]
	if infos then
		infos.modele:Destroy()
		animaux[valeur] = nil
	end
end

local function court(n)
	return Config.abreger(n)
end

-- petit texte qui monte au-dessus du pet quand il trouve quelque chose
local function montrerTrouvaille(infos, valeur)
	local corps = infos.modele.PrimaryPart
	if not corps then
		return
	end
	local tresor = tostring(valeur:GetAttribute("Tresor") or "")
	if tresor == "" then
		-- rien trouvé cette fois : juste un peu de terre qui vole
		eclabousser(infos, 5)
		return
	end
	local rareteRel = Config.RARETES_RELIQUES[valeur:GetAttribute("Rarete") or 1]
	local couleur = rareteRel and Config.RARETES[rareteRel.rarete] and Config.RARETES[rareteRel.rarete].couleur or Color3.new(1, 1, 1)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 64)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3 + corps.Size.Y, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 90
	gui.LightInfluence = 0
	gui.Parent = corps
	local function ligne(y, h, texte, couleur)
		local t = Instance.new("TextLabel")
		t.Position = UDim2.fromScale(0, y)
		t.Size = UDim2.fromScale(1, h)
		t.BackgroundTransparency = 1
		t.Font = POLICE
		t.TextScaled = true
		t.Text = texte
		t.TextColor3 = couleur
		t.TextStrokeTransparency = 0
		t.Parent = gui
		return t
	end
	local nom = ligne(0, 0.45, tresor, couleur)
	local prix = ligne(0.48, 0.52, "+" .. court(valeur:GetAttribute("Valeur")) .. " $/s", Color3.fromRGB(255, 220, 60))
	TweenService:Create(gui, TweenInfo.new(1.4), { StudsOffsetWorldSpace = Vector3.new(0, 7 + corps.Size.Y, 0) }):Play()
	for _, t in { nom, prix } do
		TweenService:Create(t, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end
	task.delay(1.5, function()
		gui:Destroy()
	end)
	eclabousser(infos, 8)
	local camera = workspace.CurrentCamera
	if camera and (camera.CFrame.Position - corps.Position).Magnitude < 70 then
		Sons.jouerSur(corps, "Trouvaille")
	end
end

local function afficher(valeur, zone, fouille)
	retirer(valeur)
	local pet = Config.PETS_PAR_NOM[valeur.Value]
	if not pet then
		return
	end
	local echelle = (fouille and 1.3 or 1.1) * (pet.taille or 1)
	local modele = ModelesPets.creer(pet.couleur or Config.RARETES[pet.rarete].couleur, echelle, pet.forme, pet)
	local infos = {
		modele = modele,
		zone = zone,
		centre = fouille and valeur:GetAttribute("Centre"),
		zoneEnclos = fouille and valeur:GetAttribute("Zone") or nil,
		tailleEnclos = fouille and valeur:GetAttribute("Taille") or nil,
		depot = fouille and valeur:GetAttribute("Depot") or nil,
		rayon = fouille and math.max(1, (valeur:GetAttribute("Rayon") or 8) - (pet.taille or 1) * 2) or nil,
		pause = math.random() * 2,
		direction = CFrame.new(),
		phase = math.random() * 10,
		vitesse = VITESSE * math.clamp(math.sqrt(pet.taille or 1), 0.8, 1.8),
		marche = 0,
		creuse = 0,
		fouilleJusqua = 0,
	}
	infos.position = pointDansZone(infos)
	infos.cible = pointDansZone(infos)
	modele:PivotTo(CFrame.new(infos.position))
	modele.Parent = workspace
	if fouille then
		-- quand le pet creuse : un petit nuage de poussière de terre (doux, pas lumineux)
		-- et des mottes de terre qui sautent derrière lui (voir eclabousser)
		local poussiere = Instance.new("ParticleEmitter")
		poussiere.Texture = "rbxasset://textures/particles/smoke_main.dds"
		poussiere.Color = ColorSequence.new(Color3.fromRGB(150, 112, 78), Color3.fromRGB(120, 92, 66))
		poussiere.LightEmission = 0
		poussiere.LightInfluence = 1
		poussiere.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5 * echelle), NumberSequenceKeypoint.new(1, 1.8 * echelle) })
		poussiere.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
		poussiere.Lifetime = NumberRange.new(0.6, 1)
		poussiere.Speed = NumberRange.new(1.5, 3.5)
		poussiere.Drag = 3
		poussiere.Acceleration = Vector3.new(0, 1, 0)
		poussiere.Rotation = NumberRange.new(0, 360)
		poussiere.RotSpeed = NumberRange.new(-40, 40)
		poussiere.SpreadAngle = Vector2.new(60, 60)
		poussiere.EmissionDirection = Enum.NormalId.Top
		poussiere.Rate = 0
		poussiere.Parent = modele.PrimaryPart
		infos.poussiere = poussiere
		infos.echelle = echelle
	end
	-- dans sa propre base : on peut reprendre le pet (il revient dans la main, ou dans le sac)
	local joueur = game:GetService("Players").LocalPlayer
	if fouille and zone.Name == joueur:GetAttribute("Base") and modele.PrimaryPart then
		local invite = Instance.new("ProximityPrompt")
		invite.ActionText = "Pick up"
		invite.ObjectText = Config.nomAffiche(pet.nom)
		invite.HoldDuration = 0.4
		invite.MaxActivationDistance = 10
		invite.RequiresLineOfSight = false
		invite.KeyboardKeyCode = Enum.KeyCode.F
		invite.Parent = modele.PrimaryPart
		invite.Triggered:Connect(function()
			local remotes = ReplicatedStorage:FindFirstChild("Remotes")
			local ev = remotes and remotes:FindFirstChild("ReprendrePetEnclos")
			if ev then
				ev:FireServer(tonumber(valeur.Name))
			end
		end)
	end
	animaux[valeur] = infos
end

local function suivre(dossier, fouille)
	local zone = dossier.Parent
	local function brancher(valeur)
		if not valeur:IsA("StringValue") then
			return
		end
		afficher(valeur, zone, fouille)
		valeur.Changed:Connect(function()
			afficher(valeur, zone, fouille)
		end)
		if fouille then
			-- le serveur compte les fouilles : à chaque nouvelle, le pet s'arrête et creuse
			valeur:GetAttributeChangedSignal("Fouilles"):Connect(function()
				local infos = animaux[valeur]
				if infos then
					infos.pause = 1.6
					infos.fouilleJusqua = os.clock() + 1.3
					-- il gratte : de la terre saute à chaque coup de patte
					for _, delai in { 0.2, 0.55, 0.9 } do
						task.delay(delai, function()
							if animaux[valeur] == infos then
								eclabousser(infos, 3)
							end
						end)
					end
					task.delay(1.1, function()
						if animaux[valeur] == infos then
							montrerTrouvaille(infos, valeur)
							if infos.depot and not infos.porte then
								-- une petite pierre au-dessus de sa tête, qu'il va déposer dans la machine
								local _, taille = infos.modele:GetBoundingBox()
								-- ce que les pets ramassent : une motte de terre, chaque fois un peu différente ;
								-- parfois quelque chose de rare brille dedans
								local caillou = motteDeTerre(1.25 * math.clamp(taille.Y / 3, 0.8, 1.6))
								if math.random() < 0.04 then
									local eclat = Instance.new("Sparkles")
									eclat.SparkleColor = Color3.fromRGB(255, 220, 120)
									eclat.TimeScale = 0.6
									eclat.Parent = caillou
								end
								caillou.Parent = infos.modele
								infos.porte = caillou
								infos.hauteurPorte = taille.Y + 0.4
								infos.cible = infos.depot
								infos.pause = 0.25
							end
						end
					end)
				end
			end)
		end
	end
	for _, valeur in dossier:GetChildren() do
		brancher(valeur)
	end
	dossier.ChildAdded:Connect(brancher)
	dossier.ChildRemoved:Connect(retirer)
end

local function regarder(objet)
	if objet.Name == "PetsFouille" then
		suivre(objet, true)
	end
end
for _, objet in carte:GetDescendants() do
	regarder(objet)
end
carte.DescendantAdded:Connect(regarder)

RunService.RenderStepped:Connect(function(dt)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local t = os.clock()
	for _, infos in animaux do
		if (infos.position - camera.CFrame.Position).Magnitude < DISTANCE_VISIBLE then
			local enMarche = false
			if infos.pause > 0 then
				infos.pause -= dt
			else
				local ecart = (infos.cible - infos.position) * Vector3.new(1, 0, 1)
				if ecart.Magnitude < (infos.porte and 1.6 or 0.5) then
					if infos.porte then
						-- arrivé à l'entrée de la machine : il lâche la pierre dedans
						local caillou = infos.porte
						infos.porte = nil
						-- la pierre part sur le tapis roulant de la machine (MachinePierres.client)
						local machine = nil
						local parent = infos.zone
						while parent and parent ~= workspace and not machine do
							machine = parent:FindFirstChild("MachinePierres")
							parent = parent.Parent
						end
						local versTapis = ReplicatedStorage:FindFirstChild("DepotMachineLocal")
						if machine and versTapis then
							versTapis:Fire(machine, caillou)
						else
							TweenService:Create(caillou, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
								{ CFrame = CFrame.new(infos.depot - Vector3.new(0, 0.6, 0)), Size = caillou.Size * 0.3 }):Play()
							task.delay(0.4, function()
								caillou:Destroy()
							end)
						end
						if (camera.CFrame.Position - infos.depot).Magnitude < 60 then
							Sons.jouerSur(infos.modele.PrimaryPart or caillou, "Clic")
						end
						infos.pause = 0.5
					else
						infos.pause = 1 + math.random() * 3
					end
					infos.cible = pointDansZone(infos)
				else
					local pas = math.min(infos.vitesse * dt, ecart.Magnitude)
					infos.position += ecart.Unit * pas
					-- il tourne doucement vers où il va
					local voulu = CFrame.lookAt(Vector3.zero, ecart.Unit)
					infos.direction = infos.direction:Lerp(voulu, math.min(1, dt * 8))
					enMarche = true
				end
			end
			-- passages en douceur entre marche, arrêt et fouille
			local creuseVoulu = t < infos.fouilleJusqua and 1 or 0
			infos.marche += ((enMarche and 1 or 0) - infos.marche) * math.min(1, dt * 8)
			infos.creuse += (creuseVoulu - infos.creuse) * math.min(1, dt * 10)
			ModelesPets.animer(infos.modele, CFrame.new(infos.position) * infos.direction, t + infos.phase, infos.marche, infos.creuse)
			if infos.porte then
				infos.porte.CFrame = CFrame.new(infos.position + Vector3.new(0, infos.hauteurPorte + math.abs(math.sin(t * 8)) * 0.15, 0))
			end
		end
	end
end)
