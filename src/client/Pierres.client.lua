-- Ouverture d'une pierre de la machine : la pierre tremble, se fissure, éclate, et l'objet apparaît
-- avec sa rareté et sa chance « 1 sur N ». Plus c'est rare, plus l'animation est grosse :
-- attente plus longue, fond plus sombre, éclairs de couleur, rayons, éclats, tremblement de l'écran.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local ModelesReliques = require(Shared:WaitForChild("ModelesReliques"))
local Sons = require(Shared:WaitForChild("Sons"))
local Effets = require(Shared:WaitForChild("Effets"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local joueur = Players.LocalPlayer

local ROND = Font.new("rbxasset://fonts/families/FredokaOne.json")
local INFOS = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)
local TITRE = Enum.Font.LuckiestGuy

local function tween(objet, duree, props, style, sens)
	local t = TweenService:Create(objet, TweenInfo.new(duree, style or Enum.EasingStyle.Quad, sens or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end
local function ui(classe, parent, props)
	local o = Instance.new(classe)
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
	end
	for k, v in props or {} do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function court(n)
	return Config.abreger(n)
end

-- caméra qui cadre tout le modèle
local function cadrer(vue, modele, recul)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 32
	local cf, taille = modele:GetBoundingBox()
	local rayon = taille.Magnitude / 2
	local distance = rayon / math.tan(math.rad(16)) * (recul or 1.15)
	camera.CFrame = CFrame.lookAt(cf.Position + Vector3.new(0, rayon * 0.25, -distance), cf.Position)
	camera.Parent = vue
	vue.CurrentCamera = camera
	return cf.Position
end

local enCours = false
local function ouvrir(rel, niveau, un, gain, vendue, special)
	if enCours then
		return
	end
	enCours = true
	local rang = rel.r or 1
	local rarete = Config.RARETES_RELIQUES[rang] or Config.RARETES_RELIQUES[1]
	local couleur = (Config.RARETES[rarete.rarete] or Config.RARETES.Commun).couleur
	local infosPierre = Config.NIVEAUX_PIERRES[niveau] or Config.NIVEAUX_PIERRES[1]
	local speciale = special and Config.PIERRES_SPECIALES_PAR_CLE[special]
	if speciale then
		-- une pierre spéciale : son nom, sa couleur et son modèle
		infosPierre = { nom = speciale.nom, couleur = speciale.couleur, chance = speciale.bonus }
	end
	local arcEnCiel = rang >= 8

	local ecran = ui("ScreenGui", joueur:WaitForChild("PlayerGui"), { Name = "OuverturePierre", IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, ResetOnSpawn = false, DisplayOrder = 30 })
	local fond = ui("Frame", ecran, { Position = UDim2.fromOffset(0, -60), Size = UDim2.new(1, 0, 1, 160), BackgroundColor3 = Color3.fromRGB(8, 8, 16), BackgroundTransparency = 1 })
	local teinte = ui("Frame", ecran, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = couleur, BackgroundTransparency = 1 })
	local racine = ui("Frame", ecran, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })

	-- scène du milieu
	local scene = ui("Frame", racine, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.42, 0.42),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1 })
	-- rayons derrière l'objet (cachés jusqu'à l'éclatement)
	local rayons = ui("Frame", scene, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(2.4, 2.4), BackgroundTransparency = 1,
		Visible = false })
	local nombreRayons = 6 + rang * 2
	for k = 1, nombreRayons do
		local bras = ui("Frame", rayons, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.035 + rang * 0.004, 0.5),
			Rotation = k / nombreRayons * 360, BackgroundTransparency = 1 })
		local trait = ui("Frame", bras, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = arcEnCiel and Color3.fromHSV(k / nombreRayons, 0.6, 1) or couleur, BackgroundTransparency = 0.55 })
		ui("UIGradient", trait, { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.2) }) })
	end
	local halo = ui("Frame", scene, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.1, 1.1), BackgroundColor3 = couleur,
		BackgroundTransparency = 1 })
	ui("UICorner", halo, { CornerRadius = UDim.new(1, 0) })

	-- la pierre en 3D : la VRAIE pierre (même modèle, mêmes couleurs que dans la machine et dans ta main),
	-- posée dans le monde juste devant la caméra. Avant, elle était dans une fenêtre 2D qui ne sait pas afficher
	-- les textures des modèles : elle devenait grise. Elle est aussi plus petite qu'avant.
	local foncer = math.max(0.2, 0.55 - rang * 0.03)
	local scene3D = Instance.new("Model")
	scene3D.Name = "OuverturePierre3D"
	local rideau = Instance.new("Part")
	rideau.Name = "Rideau"
	rideau.Anchored = true
	rideau.CanCollide = false
	rideau.CanQuery = false
	rideau.CanTouch = false
	rideau.CastShadow = false
	rideau.Material = Enum.Material.SmoothPlastic
	rideau.Color = Color3.fromRGB(8, 8, 16)
	rideau.Size = Vector3.new(120, 80, 0.2)
	rideau.Transparency = 1
	rideau.Parent = scene3D
	tween(rideau, 0.3, { Transparency = foncer })
	local pierre = Instance.new("Model")
	pierre.Name = "Pierre"
	-- la scène est tout près de la caméra (rien du décor ne peut passer devant la pierre) et réduite d'autant
	local DIST = 3.2
	local ECH = DIST / 9
	local TAILLE_PIERRE = 2.3 * ECH
	local minerais = game:GetService("ReplicatedStorage"):FindFirstChild("Minerais")
	local source = (speciale and Config.modeleSpecial(special)) or (minerais and minerais:FindFirstChild(string.format("%02d", niveau)))
	if source then
		local copie = source:Clone()
		if copie:IsA("BasePart") then
			local m = Instance.new("Model")
			copie.Parent = m
			copie = m
		end
		for _, d in copie:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
				d.CastShadow = false
			elseif d:IsA("LuaSourceContainer") or d:IsA("Sound") then
				d:Destroy()
			end
		end
		local _, taille = copie:GetBoundingBox()
		pcall(function()
			copie:ScaleTo(copie:GetScale() * TAILLE_PIERRE / math.max(taille.X, taille.Y, taille.Z, 0.05))
		end)
		copie.WorldPivot = copie:GetBoundingBox()
		copie.Parent = pierre
	else
		ui("Part", pierre, { Shape = Enum.PartType.Ball, Size = Vector3.new(2.3, 1.95, 2.1) * ECH, Material = Enum.Material.Slate, Color = infosPierre.couleur,
			Anchored = true, CanCollide = false, CanQuery = false, CastShadow = false })
	end
	pierre.WorldPivot = pierre:GetBoundingBox()
	pierre.Parent = scene3D
	-- une petite lumière douce pour bien voir ses vraies couleurs
	local lampe = Instance.new("Part")
	lampe.Anchored = true
	lampe.CanCollide = false
	lampe.CanQuery = false
	lampe.Transparency = 1
	lampe.Size = Vector3.new(0.2, 0.2, 0.2)
	lampe.Parent = scene3D
	local lumiere = Instance.new("PointLight")
	lumiere.Brightness = 1.2
	lumiere.Range = 10 * ECH
	lumiere.Color = Color3.new(1, 1, 1)
	lumiere.Parent = lampe
	scene3D.Parent = workspace
	local echelle3D = 0.3
	local secousse3D = Vector3.zero
	local angle3D = 0
	-- ton personnage est caché pendant que la pierre tremble (sinon il passe devant)
	local cache = {}
	local perso = joueur.Character
	for _, d in perso and perso:GetDescendants() or {} do
		if d:IsA("BasePart") or d:IsA("Decal") then
			table.insert(cache, d)
		end
	end
	local suivreScene = RunService.RenderStepped:Connect(function()
		for _, d in cache do
			d.LocalTransparencyModifier = 1
		end
		local camera = workspace.CurrentCamera
		if not camera or not scene3D.Parent then
			return
		end
		-- au même endroit que la scène à l'écran (un peu au-dessus du milieu)
		local hauteur = 2 * DIST * math.tan(math.rad(camera.FieldOfView / 2))
		local devant = camera.CFrame * CFrame.new(0, hauteur * 0.08, -DIST)
		rideau.CFrame = camera.CFrame * CFrame.new(0, 0, -(DIST + 1.5))
		lampe.CFrame = devant * CFrame.new(-2 * ECH, 2.5 * ECH, 3 * ECH)
		pcall(function()
			pierre:ScaleTo(math.max(0.05 * ECH, echelle3D * ECH))
		end)
		pierre:PivotTo(devant * CFrame.new(secousse3D) * CFrame.Angles(0.25, angle3D, 0))
	end)
	local apparition = Instance.new("NumberValue")
	apparition.Value = 0.3
	apparition.Changed:Connect(function(v)
		echelle3D = v
	end)
	tween(apparition, 0.35, { Value = 1 }, Enum.EasingStyle.Back)
	local function fermerScene3D()
		suivreScene:Disconnect()
		for _, d in cache do
			d.LocalTransparencyModifier = 0
		end
		scene3D:Destroy()
		apparition:Destroy()
	end
	local echellePierre = ui("UIScale", scene, { Scale = 1 })

	-- fissures lumineuses EN 3D sur la vraie pierre : des lignes brisées qui s'ouvrent à sa surface,
	-- avec une lumière de la couleur de la rareté qui monte de l'intérieur à chaque craquement
	local fissures = ui("Frame", scene, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local couleurFissure = arcEnCiel and Color3.new(1, 1, 1) or couleur:Lerp(Color3.new(1, 1, 1), 0.35)
	local coeurPierre, lumiereCoeur = nil, nil
	local traitsFissures = {}
	local function fissure(_x, _y, _l, _angle)
		local cf, taille = pierre:GetBoundingBox()
		local r = math.min(taille.X, taille.Y, taille.Z) * 0.5
		local centre = cf.Position
		if not coeurPierre then
			coeurPierre = Instance.new("Part")
			coeurPierre.Name = "Coeur"
			coeurPierre.Anchored = true
			coeurPierre.CanCollide = false
			coeurPierre.CanQuery = false
			coeurPierre.CanTouch = false
			coeurPierre.Transparency = 1
			coeurPierre.Size = Vector3.new(0.1, 0.1, 0.1)
			coeurPierre.CFrame = CFrame.new(centre)
			coeurPierre.Parent = pierre
			lumiereCoeur = Instance.new("PointLight")
			lumiereCoeur.Color = couleur
			lumiereCoeur.Range = 6 * ECH
			lumiereCoeur.Brightness = 0
			lumiereCoeur.Shadows = false
			lumiereCoeur.Parent = coeurPierre
		end
		tween(lumiereCoeur, 0.15, { Brightness = lumiereCoeur.Brightness + 1.2, Range = lumiereCoeur.Range + 1.5 * ECH })
		-- la fissure part du côté qui regarde la caméra
		local camera = workspace.CurrentCamera
		local versCamera = camera and (camera.CFrame.Position - centre).Unit or Vector3.zAxis
		local hasard = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
		local depart = (versCamera + hasard * 1.2).Unit
		local point = centre + depart * r * 1.02
		local direction = hasard:Cross(depart)
		direction = direction.Magnitude > 0.01 and direction.Unit or Vector3.xAxis
		local morceaux = 3 + math.random(0, 2)
		for k = 1, morceaux do
			-- chaque morceau tourne un peu (ligne brisée) et reste collé à la surface
			direction = (direction + depart:Cross(direction) * (math.random() - 0.5) * 1.4).Unit
			local suivant = point + direction * r * (0.22 + math.random() * 0.16)
			suivant = centre + (suivant - centre).Unit * r * 1.02
			local longueur = (suivant - point).Magnitude
			local trait = Instance.new("Part")
			trait.Name = "Fissure"
			trait.Anchored = true
			trait.CanCollide = false
			trait.CanQuery = false
			trait.CanTouch = false
			trait.CastShadow = false
			trait.Material = Enum.Material.Neon
			trait.Color = couleurFissure
			trait.Size = Vector3.new(r * 0.055, r * 0.055, longueur)
			trait.CFrame = CFrame.lookAt((point + suivant) / 2, suivant)
			trait.Transparency = 1
			trait.Parent = pierre
			table.insert(traitsFissures, trait)
			task.delay(k * 0.03, function()
				if trait.Parent then
					trait.Transparency = 0
				end
			end)
			point = suivant
		end
	end

	-- éclatement de la pierre : de vrais morceaux (même matière, même couleur) qui volent, une boule de lumière
	-- et une gerbe d'étincelles et de poussière
	local function eclaterPierre()
		local cf, taille = pierre:GetBoundingBox()
		local r = math.min(taille.X, taille.Y, taille.Z) * 0.5
		local centre = cf.Position
		local couleurPierre, matiere = infosPierre.couleur, Enum.Material.Slate
		local plusGros = 0
		for _, d in pierre:GetDescendants() do
			if d:IsA("BasePart") and d.Name ~= "Fissure" and d.Name ~= "Coeur" then
				local v = d.Size.X * d.Size.Y * d.Size.Z
				if v > plusGros then
					plusGros, couleurPierre, matiere = v, d.Color, d.Material
				end
			end
		end
		local camera = workspace.CurrentCamera
		local repere = camera and camera.CFrame.Rotation or CFrame.new()
		local morceaux = {}
		for _ = 1, math.min(28, 12 + rang * 2) do
			local m = Instance.new("Part")
			m.Anchored = true
			m.CanCollide = false
			m.CanQuery = false
			m.CanTouch = false
			m.CastShadow = false
			m.Material = matiere
			m.Color = couleurPierre:Lerp(Color3.new(0, 0, 0), math.random() * 0.25)
			local t = r * (0.22 + math.random() * 0.28)
			m.Size = Vector3.new(t, t * (0.6 + math.random() * 0.6), t * (0.6 + math.random() * 0.5))
			local sens = repere:VectorToWorldSpace(Vector3.new(math.random() - 0.5, math.random() * 0.9 - 0.25, (math.random() - 0.3) * 0.8))
			sens = sens.Magnitude > 0.01 and sens.Unit or Vector3.yAxis
			m.CFrame = CFrame.new(centre + sens * r * 0.4) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
			m.Parent = workspace
			table.insert(morceaux, { piece = m, vitesse = sens * (9 + math.random() * 9) * ECH, tourne = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 18 })
		end
		local debutEclat = os.clock()
		local lienEclat
		lienEclat = RunService.RenderStepped:Connect(function(dt)
			local t = os.clock() - debutEclat
			for _, m in morceaux do
				m.vitesse += Vector3.new(0, -32 * ECH * dt, 0)
				m.vitesse *= 1 - math.min(0.5, dt * 1.5)
				m.piece.CFrame = (m.piece.CFrame + m.vitesse * dt) * CFrame.Angles(m.tourne.X * dt, m.tourne.Y * dt, m.tourne.Z * dt)
				m.piece.Transparency = math.clamp((t - 0.35) / 0.4, 0, 1)
			end
			if t > 0.8 then
				lienEclat:Disconnect()
				for _, m in morceaux do
					m.piece:Destroy()
				end
			end
		end)
		-- boule de lumière qui grossit et s'efface
		local boule = Instance.new("Part")
		boule.Shape = Enum.PartType.Ball
		boule.Anchored = true
		boule.CanCollide = false
		boule.CanQuery = false
		boule.CanTouch = false
		boule.CastShadow = false
		boule.Material = Enum.Material.Neon
		boule.Color = couleurFissure
		boule.Size = Vector3.one * r * 1.6
		boule.CFrame = CFrame.new(centre)
		boule.Transparency = 0.1
		boule.Parent = workspace
		tween(boule, 0.3, { Size = Vector3.one * r * (5 + rang * 0.3), Transparency = 1 })
		local lumiere = Instance.new("PointLight")
		lumiere.Color = couleur
		lumiere.Range = 16 * ECH
		lumiere.Brightness = 4
		lumiere.Parent = boule
		tween(lumiere, 0.5, { Brightness = 0 })
		-- étincelles et poussière
		local etincelles = Instance.new("ParticleEmitter")
		etincelles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		etincelles.Color = arcEnCiel and ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 0.6, 1)), ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.5, 0.6, 1)), ColorSequenceKeypoint.new(1, Color3.fromHSV(0.85, 0.6, 1)) })
			or ColorSequence.new(Color3.new(1, 1, 1), couleur)
		etincelles.LightEmission = 1
		etincelles.LightInfluence = 0
		etincelles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, r * 0.35), NumberSequenceKeypoint.new(1, 0) })
		etincelles.Lifetime = NumberRange.new(0.4, 0.8)
		etincelles.Speed = NumberRange.new(8 * ECH, 16 * ECH)
		etincelles.SpreadAngle = Vector2.new(180, 180)
		etincelles.Drag = 3
		etincelles.Rate = 0
		etincelles.Parent = boule
		etincelles:Emit(25 + rang * 4)
		local poussiere = Instance.new("ParticleEmitter")
		poussiere.Texture = "rbxasset://textures/particles/smoke_main.dds"
		poussiere.Color = ColorSequence.new(couleurPierre:Lerp(Color3.new(1, 1, 1), 0.5))
		poussiere.LightInfluence = 0.3
		poussiere.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, r * 0.6), NumberSequenceKeypoint.new(1, r * 1.6) })
		poussiere.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
		poussiere.Lifetime = NumberRange.new(0.5, 0.9)
		poussiere.Speed = NumberRange.new(3 * ECH, 6 * ECH)
		poussiere.SpreadAngle = Vector2.new(180, 180)
		poussiere.Drag = 4
		poussiere.RotSpeed = NumberRange.new(-60, 60)
		poussiere.Rate = 0
		poussiere.Parent = boule
		poussiere:Emit(12)
		game:GetService("Debris"):AddItem(boule, 1.2)
		-- onde de choc : un anneau lumineux de la couleur de la rareté qui s'élargit face à la caméra
		local anneauChoc = Instance.new("Part")
		anneauChoc.Shape = Enum.PartType.Cylinder
		anneauChoc.Anchored = true
		anneauChoc.CanCollide = false
		anneauChoc.CanQuery = false
		anneauChoc.CanTouch = false
		anneauChoc.CastShadow = false
		anneauChoc.Material = Enum.Material.Neon
		anneauChoc.Color = couleurFissure
		anneauChoc.Transparency = 0.2
		anneauChoc.Size = Vector3.new(0.05, r * 1.2, r * 1.2)
		local vers = camera and camera.CFrame.LookVector or Vector3.zAxis
		anneauChoc.CFrame = CFrame.lookAt(centre, centre + vers) * CFrame.Angles(0, math.rad(90), 0)
		anneauChoc.Parent = workspace
		tween(anneauChoc, 0.45, { Size = Vector3.new(0.05, r * (6 + rang * 0.4), r * (6 + rang * 0.4)), Transparency = 1 })
		game:GetService("Debris"):AddItem(anneauChoc, 0.5)
	end

	local texteAttente = ui("TextLabel", racine, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.66), Size = UDim2.fromScale(0.5, 0.06),
		BackgroundTransparency = 1, FontFace = ROND, TextScaled = true, Text = infosPierre.nom .. "...", TextColor3 = Color3.fromRGB(230, 230, 240) })

	-- attente : la pierre tremble de plus en plus ; plus c'est rare, plus c'est long
	-- la lumière passe par les couleurs des raretés, une par craquement : gris, vert, bleu, violet, or...
	-- jusqu'à la vraie rareté de l'objet (plus c'est rare, plus il y a de craquements et de suspense)
	local paliersCouleur = {}
	for k = 1, rang do
		local info = Config.RARETES_RELIQUES[k]
		local r_ = info and Config.RARETES[info.rarete]
		table.insert(paliersCouleur, r_ and r_.couleur or couleur)
	end
	if #paliersCouleur < 2 then
		table.insert(paliersCouleur, 1, Color3.fromRGB(170, 170, 175))
	end
	local nbCraquements = math.clamp(#paliersCouleur, 2, 9)
	local attente = 0.6 + nbCraquements * 0.32 + (speciale and 0.8 or 0)
	if speciale then
		Sons.jouer("TresRare", 0.9)
		local haloSpecial = ui("Frame", scene, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.5, 1.5),
			BackgroundColor3 = speciale.couleur, BackgroundTransparency = 0.6, ZIndex = 0 })
		ui("UICorner", haloSpecial, { CornerRadius = UDim.new(1, 0) })
		ui("UIGradient", haloSpecial, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }) })
		tween(haloSpecial, attente, { Size = UDim2.fromScale(2.2, 2.2), BackgroundTransparency = 0.3 })
		task.delay(attente + 0.2, function()
			haloSpecial:Destroy()
		end)
	end
	local debut = os.clock()
	local etapes = 0
	local fini = false
	local lien = RunService.RenderStepped:Connect(function()
		local t = os.clock() - debut
		local force = math.min(1, t / attente)
		local secousse = (force ^ 2) * (0.03 + rang * 0.004)
		secousse3D = Vector3.new((math.random() - 0.5) * secousse * 6, (math.random() - 0.5) * secousse * 6, 0) * ECH
		angle3D = t * (1 + force * 4)
		if not fini and force >= (etapes + 1) / (nbCraquements + 1) and etapes < nbCraquements then
			etapes += 1
			local c = paliersCouleur[math.min(etapes, #paliersCouleur)]
			couleurFissure = arcEnCiel and etapes == nbCraquements and Color3.new(1, 1, 1) or c:Lerp(Color3.new(1, 1, 1), 0.25)
			if etapes <= 4 or etapes % 2 == 0 then
				fissure(0.5, 0.5, 0.12 + etapes * 0.05, math.random(0, 180))
			end
			-- toutes les fissures prennent la nouvelle couleur, la lumière du cœur aussi
			for _, tr in traitsFissures do
				if tr.Parent then
					tr.Color = couleurFissure
				end
			end
			if lumiereCoeur then
				lumiereCoeur.Color = c
			end
			Sons.jouer("Craquement", 0.85 + etapes * 0.06)
			-- petit éclair de la couleur à l'écran, et la pierre gonfle un instant
			teinte.BackgroundColor3 = c
			teinte.BackgroundTransparency = 0.82
			tween(teinte, 0.3, { BackgroundTransparency = 1 })
			apparition.Value = 1.12
			tween(apparition, 0.25, { Value = 1 }, Enum.EasingStyle.Back)
		end
	end)
	task.wait(attente)
	fini = true
	lien:Disconnect()
	scene.Position = UDim2.fromScale(0.5, 0.42)
	scene.Rotation = 0

	-- éclatement : flash blanc, la pierre disparaît, l'objet apparaît
	local flash = ui("Frame", ecran, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.05 })
	tween(flash, 0.45 + rang * 0.03, { BackgroundTransparency = 1 })
	-- son selon la rareté (sons « Ding Magic » et « Magic » posés dans ServerStorage s'ils sont là)
	-- tes sons pour les légendaires, mythiques et secrets ; sinon nos sons selon la rareté
	local ordreRarete = (Config.RARETES[rarete.rarete] or Config.RARETES.Commun).ordre or 1
	if ordreRarete >= 9 then
		Sons.jouer("Secret")
	elseif ordreRarete >= 6 then
		Sons.jouer("Mythique")
	elseif ordreRarete == 5 then
		Sons.jouer("Legendaire")
	else
		Sons.jouer(rang >= 3 and "Rare" or "Revelation")
	end
	if rang >= 6 then
		Sons.jouer("Basse")
	end
	-- objets très rares : des éclairs de couleur (pack « Sparkle ») crépitent derrière l'objet, devant la caméra
	local eclairs = nil
	if rang >= 6 then
		local liste = Effets.electricite()
		if #liste > 0 then
			eclairs = Instance.new("Part")
			eclairs.Name = "EclairsOuverture"
			eclairs.Anchored = true
			eclairs.CanCollide = false
			eclairs.CanQuery = false
			eclairs.CanTouch = false
			eclairs.Transparency = 1
			eclairs.Size = Vector3.new(6, 6, 1)
			for _, e in liste do
				e.Rate *= 1 + (rang - 6) * 0.5
				e.Parent = eclairs
			end
			eclairs.Parent = workspace
			local suivre
			suivre = RunService.RenderStepped:Connect(function()
				local camera = workspace.CurrentCamera
				if not eclairs or not eclairs.Parent then
					suivre:Disconnect()
				elseif camera then
					eclairs.CFrame = camera.CFrame * CFrame.new(0, 0.6, -14)
				end
			end)
		end
	end
	pcall(eclaterPierre)
	fermerScene3D()
	fond.BackgroundTransparency = foncer
	fissures:Destroy()
	texteAttente:Destroy()
	rayons.Visible = true
	halo.BackgroundTransparency = 0.82
	-- éclats qui volent dans tous les sens
	for k = 1, 8 + rang * 4 do
		local a = math.random() * math.pi * 2
		local d = 0.35 + math.random() * (0.25 + rang * 0.03)
		local t = 0.04 + math.random() * 0.03
		local eclat = ui("Frame", racine, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(t, t),
			SizeConstraint = Enum.SizeConstraint.RelativeYY, Rotation = math.random(0, 90),
			BackgroundColor3 = arcEnCiel and Color3.fromHSV(math.random(), 0.6, 1) or (k % 3 == 0 and infosPierre.couleur or couleur:Lerp(Color3.new(1, 1, 1), math.random() * 0.5)) })
		ui("UICorner", eclat, { CornerRadius = UDim.new(0.25, 0) })
		tween(eclat, 0.7 + math.random() * 0.5, { Position = UDim2.fromScale(0.5 + math.cos(a) * d * 0.6, 0.42 + math.sin(a) * d), Rotation = math.random(180, 540),
			BackgroundTransparency = 1 }, Enum.EasingStyle.Quint)
	end
	-- tremblement de tout l'écran pour les grosses raretés
	if rang >= 6 then
		task.spawn(function()
			local fin = os.clock() + 0.25 + rang * 0.06
			while os.clock() < fin and racine.Parent do
				local f = (fin - os.clock()) * 0.03 * (rang - 4)
				racine.Position = UDim2.fromScale((math.random() - 0.5) * f, (math.random() - 0.5) * f)
				task.wait()
			end
			racine.Position = UDim2.new()
		end)
	end
	if rang >= 9 then
		-- les plus rares : trois éclairs de couleur
		task.spawn(function()
			for k = 1, 3 do
				teinte.BackgroundColor3 = arcEnCiel and Color3.fromHSV(k / 3, 0.5, 1) or couleur
				teinte.BackgroundTransparency = 0.55
				tween(teinte, 0.3, { BackgroundTransparency = 1 })
				task.wait(0.32)
			end
		end)
	end

	-- l'objet en 3D qui tourne
	local vueObjet = ui("ViewportFrame", scene, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(160, 160, 170),
		LightColor = Color3.fromRGB(255, 250, 240), LightDirection = Vector3.new(-1, -1.2, -0.6) })
	local objet = ModelesReliques.creer(rel, 1)
	objet.Parent = vueObjet
	local centre = cadrer(vueObjet, objet, 1.3)
	local depart = objet:GetPivot()
	echellePierre.Scale = 0.2
	tween(echellePierre, 0.55, { Scale = 1 }, Enum.EasingStyle.Back)

	-- textes : rareté, chance, nom, poids et gain
	local bloc = ui("Frame", racine, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.64), Size = UDim2.fromScale(0.7, 0.3), BackgroundTransparency = 1 })
	local echelleBloc = ui("UIScale", bloc, { Scale = 0.5 })
	tween(echelleBloc, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	local titre = ui("TextLabel", bloc, { Size = UDim2.fromScale(1, 0.34 + math.min(rang, 11) * 0.006), BackgroundTransparency = 1, Font = TITRE, TextScaled = true,
		Text = string.upper(rarete.rarete), TextColor3 = arcEnCiel and Color3.new(1, 1, 1) or couleur })
	ui("UIStroke", titre, { Color = Color3.fromRGB(20, 16, 30), Thickness = 3 })
	if arcEnCiel then
		local degrade = ui("UIGradient", titre, { Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 120)), ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 120)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(140, 255, 160)), ColorSequenceKeypoint.new(0.75, Color3.fromRGB(130, 190, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(230, 140, 255)) }) })
		task.spawn(function()
			while degrade.Parent do
				degrade.Offset = Vector2.new(math.sin(os.clock() * 2) * 0.4, 0)
				task.wait()
			end
		end)
	end
	local chance = ui("TextLabel", bloc, { Position = UDim2.fromScale(0, 0.37), Size = UDim2.fromScale(1, 0.15), BackgroundTransparency = 1, FontFace = INFOS, TextScaled = true,
		Text = "1 sur " .. Config.formaterChance(un or rarete.un), TextColor3 = Color3.fromRGB(235, 235, 245) })
	local nom = ui("TextLabel", bloc, { Position = UDim2.fromScale(0, 0.54), Size = UDim2.fromScale(1, 0.2), BackgroundTransparency = 1, FontFace = ROND, TextScaled = true,
		Text = Config.nomRelique(rel), TextColor3 = Color3.fromRGB(255, 240, 215) })
	ui("UIStroke", nom, { Color = Color3.fromRGB(20, 16, 30), Thickness = 2 })
	local detail = vendue and ("Vendue tout de suite (en dessous de ta rareté gardée)")
		or (Config.formaterKilos(rel.p) .. "   ·   +" .. court(gain or 0) .. " $/s sur un présentoir")
	local infos = ui("TextLabel", bloc, { Position = UDim2.fromScale(0, 0.77), Size = UDim2.fromScale(1, 0.13), BackgroundTransparency = 1, FontFace = INFOS, TextScaled = true,
		Text = detail, TextColor3 = vendue and Color3.fromRGB(150, 230, 150) or Color3.fromRGB(255, 215, 110) })
	local _ = { chance, infos }

	-- tourne pendant qu'on regarde, puis se ferme toute seule
	local tourne = RunService.RenderStepped:Connect(function(dt)
		rayons.Rotation += dt * (12 + rang * 3)
		objet:PivotTo(CFrame.new(centre) * CFrame.Angles(0, os.clock() * 1.2, 0) * CFrame.new(-centre) * depart)
	end)
	local tenir = 1.3 + rang * 0.25
	local ferme = false
	-- (on ne peut pas passer l'animation : elle se ferme toute seule)
	local function fermer()
		if ferme then
			return
		end
		ferme = true
		if eclairs then
			eclairs:Destroy()
			eclairs = nil
		end
		tween(fond, 0.25, { BackgroundTransparency = 1 })
		tween(echellePierre, 0.25, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		tween(echelleBloc, 0.25, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.wait(0.28)
		tourne:Disconnect()
		ecran:Destroy()
		enCours = false
	end
	task.delay(tenir, fermer)
end

local ev = remotes:WaitForChild("PierreOuverte", 60)
if ev then
	ev.OnClientEvent:Connect(function(rel, niveau, un, gain, vendue, special)
		if typeof(rel) == "table" then
			task.spawn(ouvrir, rel, niveau, un, gain, vendue, special)
		end
	end)
end
