-- Ouverture d'un coffre du boss : le coffre arrive, tremble, s'ouvre ; puis écran noir où « 1 IN ... » grimpe par
-- bonds jusqu'à la rareté de ton aura (il change de couleur et ralentit), un instant de noir, un éclair, et la
-- révélation : cercle lumineux avec le nom de l'aura, rayons et cadres qui tournent, étoiles, plaque de rareté.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Sons = require(Shared:WaitForChild("Sons"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local joueur = Players.LocalPlayer

local TITRE = Enum.Font.LuckiestGuy
local ROND = Font.new("rbxasset://fonts/families/FredokaOne.json")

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
		(o :: any)[k] = v
	end
	o.Parent = parent
	return o
end
local function couleurRarete(aura)
	local r = Config.RARETES[Config.rareteAura(aura)]
	return r and r.couleur or Color3.new(1, 1, 1)
end

-- ton modèle de coffre le plus proche de la rareté (copiés par CoffresBoss.server dans ReplicatedStorage.ModelesCoffres)
local function modeleCoffre(indice, infos)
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
	-- pas de modèle : un coffre simple en 3D, aux couleurs de la rareté
	local m = Instance.new("Model")
	local function bloc(nom, taille, cf, couleur, matiere)
		local p = Instance.new("Part")
		p.Name = nom
		p.Anchored = true
		p.Size = taille
		p.CFrame = cf
		p.Color = couleur
		p.Material = matiere
		p.Parent = m
		return p
	end
	bloc("Caisse", Vector3.new(3.6, 2, 2.4), CFrame.new(0, 1, 0), infos.couleur, Enum.Material.Wood)
	local lid = Instance.new("Model")
	lid.Name = "Lid"
	lid.Parent = m
	bloc("Couvercle", Vector3.new(3.7, 0.9, 2.5), CFrame.new(0, 2.45, 0), infos.couleur:Lerp(Color3.new(1, 1, 1), 0.15), Enum.Material.Wood).Parent = lid
	for _, x in { -1.2, 1.2 } do
		bloc("Bande", Vector3.new(0.35, 2.05, 2.45), CFrame.new(x, 1, 0), infos.metal, Enum.Material.Metal)
		bloc("BandeHaut", Vector3.new(0.35, 0.95, 2.55), CFrame.new(x, 2.45, 0), infos.metal, Enum.Material.Metal).Parent = lid
	end
	bloc("Serrure", Vector3.new(0.6, 0.7, 0.2), CFrame.new(0, 1.9, -1.3), infos.metal, Enum.Material.Metal)
	m.PrimaryPart = m:FindFirstChild("Caisse")
	return m
end

local file = {}
local enCours = false

local function ouvrir(indice, indiceCoffre, nouvelle)
	local aura = Config.AURAS[indice]
	local coffre = Config.COFFRES_BOSS[indiceCoffre] or Config.COFFRES_BOSS[1]
	if not aura then
		return
	end
	local ecran = ui("ScreenGui", joueur:WaitForChild("PlayerGui"), { Name = "OuvertureCoffre", IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, ResetOnSpawn = false, DisplayOrder = 40 })
	local fond = ui("Frame", ecran, { Position = UDim2.fromOffset(0, -60), Size = UDim2.new(1, 0, 1, 160), BackgroundColor3 = Color3.fromRGB(8, 8, 18), BackgroundTransparency = 1 })
	local teinte = ui("Frame", ecran, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = coffre.couleur, BackgroundTransparency = 1 })
	tween(fond, 0.35, { BackgroundTransparency = 0.35 })

	-- ===== le coffre =====
	local scene = ui("Frame", ecran, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.3, 0.3),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1 })
	local echelle = ui("UIScale", scene, { Scale = 0.2 })
	local nomCoffre = ui("TextLabel", ecran, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.26), Size = UDim2.fromScale(0.5, 0.07),
		BackgroundTransparency = 1, Font = TITRE, TextScaled = true, Text = string.upper(coffre.nom), TextColor3 = coffre.couleur, TextTransparency = 1 })
	local traitNom = ui("UIStroke", nomCoffre, { Color = Color3.fromRGB(20, 14, 30), Thickness = 4, Transparency = 1 })
	-- rayons de lumière derrière (cachés jusqu'à l'ouverture)
	local rayons = {}
	for k = 1, 12 do
		local bras = ui("Frame", scene, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromScale(0.09, 1.3),
			Rotation = k / 12 * 360, BackgroundColor3 = coffre.couleur:Lerp(Color3.new(1, 1, 1), 0.4), BackgroundTransparency = 1, ZIndex = 1 })
		ui("UIGradient", bras, { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.1) }) })
		table.insert(rayons, bras)
	end
	-- le vrai coffre 3D (ton modèle de la bonne rareté), dans une fenêtre 3D au milieu de l'écran
	local vue = ui("ViewportFrame", scene, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromScale(1.5, 1.5),
		BackgroundTransparency = 1, Ambient = Color3.fromRGB(170, 160, 190), LightColor = Color3.fromRGB(255, 245, 225),
		LightDirection = Vector3.new(-0.6, -1, -0.8), ZIndex = 3 })
	local monde = ui("WorldModel", vue)
	local modele = modeleCoffre(indiceCoffre, coffre)
	modele.Parent = monde
	local boite, taille = modele:GetBoundingBox()
	local base = CFrame.new(-boite.Position) * modele:GetPivot()
	local camera = ui("Camera", vue, { FieldOfView = 30 })
	vue.CurrentCamera = camera
	local rayon = math.max(taille.X, taille.Y, taille.Z)
	camera.CFrame = CFrame.lookAt(Vector3.new(0, rayon * 0.55, rayon * 2.3), Vector3.new(0, -rayon * 0.05, 0))
	-- le couvercle de ton modèle (s'il a un morceau qui s'appelle lid / top / couvercle...) pivote vers l'arrière
	local couvercle = nil
	for _, d in modele:GetDescendants() do
		local n = string.lower(d.Name)
		if (d:IsA("BasePart") or d:IsA("Model")) and (n:find("lid") or n:find("couvercle") or n:find("cover") or n == "top" or n:find("haut")) then
			couvercle = d
			break
		end
	end
	local morceauxCouvercle = {}
	if couvercle then
		local parts = couvercle:IsA("BasePart") and { couvercle } or {}
		for _, d in couvercle:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(parts, d)
			end
		end
		for _, p in parts do
			table.insert(morceauxCouvercle, { p, p.CFrame })
		end
	end
	local orientation = CFrame.Angles(0, math.rad(200), 0)
	local function poser(cf)
		modele:PivotTo(cf * base)
	end
	poser(orientation)
	local tourne3D = RunService.RenderStepped:Connect(function(dt)
		orientation = CFrame.Angles(0, dt * 0.6, 0) * orientation
	end)
	local secousse = CFrame.new()
	local suivi = RunService.RenderStepped:Connect(function()
		poser(secousse * orientation)
	end)

	Sons.jouer("OuvrirMenu")
	tween(echelle, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	tween(nomCoffre, 0.4, { TextTransparency = 0 })
	tween(traitNom, 0.4, { Transparency = 0 })
	task.wait(0.55)
	-- il tremble trois fois, de plus en plus fort
	for k = 1, 3 do
		Sons.jouer("Coffre", 0.9 + k * 0.1)
		for _ = 1, 6 do
			secousse = CFrame.Angles(0, 0, math.rad((math.random() - 0.5) * 8 * k)) * CFrame.new((math.random() - 0.5) * 0.04 * k * rayon, 0, 0)
			task.wait(0.03)
		end
		secousse = CFrame.new()
		task.wait(0.22)
	end
	-- il s'ouvre : le couvercle s'envole, flash, rayons
	Sons.jouer("Revelation")
	if #morceauxCouvercle > 0 then
		-- le couvercle bascule vers l'arrière autour de sa charnière
		suivi:Disconnect()
		tourne3D:Disconnect()
		local c: any = couvercle
		local boiteC, tailleC
		if c:IsA("Model") then
			boiteC, tailleC = c:GetBoundingBox()
		else
			boiteC, tailleC = c.CFrame, c.Size
		end
		-- charnière à l'arrière du couvercle (à l'opposé de la serrure si le modèle en a une), et il bascule
		-- vers le HAUT et l'arrière (avant, il tournait dans le mauvais sens : il s'ouvrait à l'envers)
		local cote = 1 -- +Z du couvercle = arrière (l'avant d'un modèle est son LookVector, -Z)
		for _, d in modele:GetDescendants() do
			local n = string.lower(d.Name)
			if d:IsA("BasePart") and (n:find("lock") or n:find("serrure") or n:find("keyhole") or n:find("latch") or n:find("clasp")) then
				if (d.Position - boiteC.Position):Dot(boiteC.LookVector) < 0 then
					cote = -1 -- la serrure est du côté +Z : la charnière va de l'autre côté
				end
				break
			end
		end
		local charniere = boiteC * CFrame.new(0, -tailleC.Y / 2, cote * tailleC.Z / 2)
		local angle = Instance.new("NumberValue")
		tween(angle, 0.45, { Value = 1 }, Enum.EasingStyle.Back)
		local lienCouvercle
		lienCouvercle = RunService.RenderStepped:Connect(function()
			local rot = charniere * CFrame.Angles(math.rad(cote * 105 * angle.Value), 0, 0) * charniere:Inverse()
			for _, m in morceauxCouvercle do
				m[1].CFrame = rot * m[2]
			end
		end)
		task.delay(1.2, function()
			lienCouvercle:Disconnect()
			angle:Destroy()
		end)
	end
	local flash = ui("Frame", ecran, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.2, ZIndex = 50 })
	tween(flash, 0.5, { BackgroundTransparency = 1 })
	for _, r in rayons do
		tween(r, 0.4, { BackgroundTransparency = 0.45 })
	end
	local tourne = RunService.RenderStepped:Connect(function(dt)
		for _, r in rayons do
			r.Rotation += dt * 25
		end
	end)
	task.wait(0.35)
	-- le coffre descend un peu et s'efface : la roulette prend la place
	tween(vue, 0.4, { ImageTransparency = 1 })
	task.delay(0.45, function()
		suivi:Disconnect()
		tourne3D:Disconnect()
	end)
	tween(nomCoffre, 0.3, { TextTransparency = 1 })
	tween(traitNom, 0.3, { Transparency = 1 })

	-- ===== le compteur « 1 IN ... » sur écran noir =====
	-- l'écran devient tout noir, puis le chiffre grimpe par bonds (1 IN 1, 1 IN 12, 1 IN 70...) jusqu'à la rareté
	-- de ton aura ; il change de couleur en montant et ralentit à la fin. Ensuite : écran noir, éclair, et la révélation.
	for _, r in rayons do
		tween(r, 0.25, { BackgroundTransparency = 1 })
	end
	tween(fond, 0.3, { BackgroundTransparency = 0 })
	task.wait(0.35)
	local compteur = ui("TextLabel", ecran, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromScale(0.6, 0.1),
		BackgroundTransparency = 1, FontFace = ROND, TextScaled = true, Text = "", TextColor3 = Color3.new(1, 1, 1), ZIndex = 10 })
	local traitCompteur = ui("UIStroke", compteur, { Color = Color3.fromRGB(10, 8, 18), Thickness = 3 })
	local echelleCompteur = ui("UIScale", compteur, { Scale = 1 })
	local function abrege(n)
		n = math.max(1, math.floor(n + 0.5))
		if n < 1000 then
			return tostring(n)
		end
		for _, u in { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } } do
			if n >= u[1] then
				return math.floor(n / u[1]) .. u[2]
			end
		end
		return tostring(n)
	end
	local un = math.max(1, aura.un)
	local bonds = math.clamp(math.floor(math.log10(un) * 1.7) + 3, 4, 15)
	for k = 0, bonds do
		local avance = k / bonds
		local v = k == bonds and un or un ^ avance
		compteur.Text = "1 IN " .. abrege(v)
		local c = couleurRarete({ un = v })
		compteur.TextColor3 = Color3.new(1, 1, 1):Lerp(c, math.clamp(avance * 1.3, 0, 1))
		traitCompteur.Color = c:Lerp(Color3.new(0, 0, 0), 0.75)
		echelleCompteur.Scale = 1.22
		tween(echelleCompteur, 0.12, { Scale = 1 })
		Sons.jouer("Roulette", 0.8 + avance * 0.9)
		task.wait(0.13 + avance ^ 3 * 0.32)
	end
	task.wait(0.35)
	tween(compteur, 0.15, { TextTransparency = 1 })
	tween(traitCompteur, 0.15, { Transparency = 1 })
	task.wait(0.35) -- un court instant tout noir (suspense)
	compteur:Destroy()

	-- ===== révélation =====
	local rarete = Config.rareteAura(aura)
	local couleurR = couleurRarete(aura)
	local couleurA = aura.style == "arcenciel" and Color3.fromRGB(255, 160, 230) or aura.couleur
	local ordre = (Config.RARETES[rarete] or Config.RARETES.Commun).ordre or 1
	-- fond : dégradé de la couleur de l'aura (sombre en bas)
	fond.BackgroundColor3 = Color3.new(1, 1, 1)
	ui("UIGradient", fond, { Rotation = 90, Color = ColorSequence.new(couleurA:Lerp(Color3.fromRGB(20, 20, 50), 0.45), couleurA:Lerp(Color3.fromRGB(6, 6, 20), 0.82)) })
	local flash2 = ui("Frame", ecran, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0, ZIndex = 50 })
	tween(flash2, 0.7, { BackgroundTransparency = 1 })
	local centre = ui("Frame", ecran, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.62, 0.62),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = 2 })
	local echelleCentre = ui("UIScale", centre, { Scale = 0.6 })
	tween(echelleCentre, 0.55, { Scale = 1 }, Enum.EasingStyle.Back)
	-- grands rayons qui tournent
	local rayons2 = {}
	for k = 1, 16 do
		local bras = ui("Frame", centre, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.1, 1.5),
			Rotation = k / 16 * 360, BackgroundColor3 = couleurA:Lerp(Color3.new(1, 1, 1), 0.45), BackgroundTransparency = 0.55, ZIndex = 2 })
		ui("UIGradient", bras, { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.75, 0.35), NumberSequenceKeypoint.new(1, 0.9) }) })
		table.insert(rayons2, bras)
	end
	-- cadres carrés lumineux qui tournent en spirale autour du cercle
	local carres = {}
	for k = 1, 5 do
		local c = ui("Frame", centre, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.95 + k * 0.22, 0.95 + k * 0.22),
			BackgroundTransparency = 1, Rotation = k * 11, ZIndex = 3 })
		ui("UIStroke", c, { Color = couleurA:Lerp(Color3.new(1, 1, 1), 0.3), Thickness = 6, Transparency = 0.35 + k * 0.1 })
		ui("UICorner", c, { CornerRadius = UDim.new(0.08, 0) })
		table.insert(carres, { cadre = c, vitesse = (k % 2 == 0 and -1 or 1) * (14 + k * 5) })
	end
	-- le cercle lumineux au milieu
	local halo = ui("Frame", centre, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.86),
		BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 4 })
	ui("UICorner", halo, { CornerRadius = UDim.new(1, 0) })
	ui("UIGradient", halo, { Rotation = 90, Color = ColorSequence.new(couleurA:Lerp(Color3.new(1, 1, 1), 0.35), couleurA:Lerp(Color3.new(0, 0, 0), 0.35)),
		Transparency = NumberSequence.new(0.25) })
	local anneau = ui("UIStroke", halo, { Color = couleurA:Lerp(Color3.new(1, 1, 1), 0.6), Thickness = 10 })
	local anneauOr = ui("Frame", centre, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.94, 0.94),
		BackgroundTransparency = 1, ZIndex = 5 })
	ui("UICorner", anneauOr, { CornerRadius = UDim.new(1, 0) })
	ui("UIStroke", anneauOr, { Color = Color3.fromRGB(255, 214, 110), Thickness = 4 })
	-- le nom de l'aura dans le cercle
	local nomAura = ui("TextLabel", centre, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.74, 0.3),
		BackgroundTransparency = 1, Font = TITRE, TextScaled = true, Text = string.upper(Config.en(aura.nom)), TextColor3 = Color3.new(1, 1, 1), ZIndex = 8 })
	ui("UIStroke", nomAura, { Color = couleurA:Lerp(Color3.new(0, 0, 0), 0.65), Thickness = 5 })
	if aura.style == "arcenciel" then
		local points = {}
		for k = 0, 6 do
			table.insert(points, ColorSequenceKeypoint.new(k / 6, Color3.fromHSV(k / 6, 0.55, 1)))
		end
		ui("UIGradient", nomAura, { Color = ColorSequence.new(points) })
	end
	-- petites étoiles qui scintillent tout autour
	local etoiles = {}
	for k = 1, 18 do
		local a = math.random() * math.pi * 2
		local d = 0.5 + math.random() * 0.45
		local taille = 0.05 + math.random() * 0.06
		local e = ui("ImageLabel", centre, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + math.cos(a) * d, 0.5 + math.sin(a) * d),
			Size = UDim2.fromScale(taille, taille), BackgroundTransparency = 1, Image = "rbxasset://textures/particles/sparkles_main.dds",
			ImageColor3 = Color3.new(1, 1, 1):Lerp(couleurA, 0.25), ZIndex = 6 })
		table.insert(etoiles, { image = e, phase = math.random() * 6, vitesse = 2 + math.random() * 3 })
	end
	-- la plaque en bas : rareté et « 1 IN ... » en gros, qui finit de monter
	local plaque = ui("Frame", ecran, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.8), Size = UDim2.fromScale(0.36, 0.12),
		BackgroundColor3 = Color3.fromRGB(26, 22, 44), BackgroundTransparency = 0.1, ZIndex = 9 })
	ui("UICorner", plaque, { CornerRadius = UDim.new(0.3, 0) })
	ui("UIStroke", plaque, { Color = couleurR, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	local pastille = ui("Frame", plaque, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.46, 0.36),
		BackgroundColor3 = couleurR, ZIndex = 10 })
	ui("UICorner", pastille, { CornerRadius = UDim.new(1, 0) })
	ui("UIStroke", pastille, { Color = couleurR:Lerp(Color3.new(0, 0, 0), 0.5), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	local texteRarete = ui("TextLabel", pastille, { Position = UDim2.fromScale(0.08, 0.12), Size = UDim2.fromScale(0.84, 0.76), BackgroundTransparency = 1, Font = TITRE,
		TextScaled = true, Text = string.upper(Config.en(rarete)), TextColor3 = Color3.new(1, 1, 1), ZIndex = 11 })
	ui("UIStroke", texteRarete, { Color = couleurR:Lerp(Color3.new(0, 0, 0), 0.6), Thickness = 2 })
	local chiffre = ui("TextLabel", plaque, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.6), Size = UDim2.fromScale(0.9, 0.62),
		BackgroundTransparency = 1, Font = TITRE, TextScaled = true, Text = "", TextColor3 = Color3.new(1, 1, 1), ZIndex = 10 })
	ui("UIGradient", chiffre, { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), couleurR:Lerp(Color3.new(1, 1, 1), 0.35)) })
	ui("UIStroke", chiffre, { Color = couleurR:Lerp(Color3.new(0, 0, 0), 0.7), Thickness = 4 })
	local echellePlaque = ui("UIScale", plaque, { Scale = 0.5 })
	tween(echellePlaque, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	local sousTexte = ui("TextLabel", ecran, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.885), Size = UDim2.fromScale(0.4, 0.032),
		BackgroundTransparency = 1, FontFace = ROND, TextScaled = true, Text = nouvelle and "NEW AURA!" or "Already owned", ZIndex = 10,
		TextColor3 = nouvelle and Color3.fromRGB(140, 255, 160) or Color3.fromRGB(210, 210, 225) })
	ui("UIStroke", sousTexte, { Color = Color3.fromRGB(10, 8, 18), Thickness = 2 })
	-- animation continue : rayons, carrés, anneau qui respire, étoiles qui scintillent
	local debutAnim = os.clock()
	local anime = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - debutAnim
		for _, r in rayons2 do
			r.Rotation += dt * 18
		end
		for _, c in carres do
			c.cadre.Rotation += dt * c.vitesse
		end
		anneau.Thickness = 9 + math.sin(t * 3) * 3
		for _, e in etoiles do
			local v = (math.sin(t * e.vitesse + e.phase) + 1) / 2
			e.image.ImageTransparency = 0.15 + (1 - v) * 0.8
			e.image.Rotation = t * 40 + e.phase * 50
		end
	end)
	-- le gros chiffre finit de grimper (de 1/40 à la vraie valeur), puis claque
	task.spawn(function()
		local depart = math.max(1, un / 40)
		local debut = os.clock()
		while os.clock() - debut < 0.8 and chiffre.Parent do
			local t = (os.clock() - debut) / 0.8
			local e = 1 - (1 - t) ^ 3
			chiffre.Text = "1 IN " .. abrege(math.exp(math.log(depart) + (math.log(un) - math.log(depart)) * e))
			RunService.RenderStepped:Wait()
		end
		chiffre.Text = "1 IN " .. abrege(un)
		echellePlaque.Scale = 1.12
		tween(echellePlaque, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
	-- tes sons : légendaire, mythique, secret ; sinon nos sons
	if ordre >= 9 then
		Sons.jouer("Secret")
	elseif ordre >= 6 then
		Sons.jouer("Mythique")
	elseif ordre == 5 then
		Sons.jouer("Legendaire")
	elseif ordre >= 3 then
		Sons.jouer("Rare")
	else
		Sons.jouer("Revelation")
	end
	local info = ui("TextLabel", ecran, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.06), Size = UDim2.fromScale(0.6, 0.032),
		BackgroundTransparency = 1, FontFace = ROND, TextScaled = true, TextColor3 = Color3.fromRGB(230, 230, 245), ZIndex = 10,
		Text = "Your auras are in your bag (AURAS tab). They are yours forever!" })
	ui("UIStroke", info, { Color = Color3.fromRGB(10, 8, 18), Thickness = 2 })
	local ok = ui("TextButton", ecran, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.95), Size = UDim2.fromScale(0.13, 0.06),
		BackgroundColor3 = Color3.fromRGB(90, 205, 120), Font = TITRE, TextScaled = true, Text = "AWESOME!", TextColor3 = Color3.new(1, 1, 1), ZIndex = 12 })
	ui("UICorner", ok, { CornerRadius = UDim.new(0.35, 0) })
	ui("UIStroke", ok, { Color = Color3.fromRGB(20, 70, 35), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	ui("UIPadding", ok, { PaddingTop = UDim.new(0.15, 0), PaddingBottom = UDim.new(0.15, 0) })

	local ferme = false
	local function fermer()
		if ferme then
			return
		end
		ferme = true
		for _, d in ecran:GetDescendants() do
			if d:IsA("TextLabel") or d:IsA("TextButton") then
				tween(d, 0.3, { TextTransparency = 1, BackgroundTransparency = 1 })
			elseif d:IsA("Frame") then
				tween(d, 0.3, { BackgroundTransparency = 1 })
			elseif d:IsA("UIStroke") then
				tween(d, 0.3, { Transparency = 1 })
			elseif d:IsA("ImageLabel") then
				tween(d, 0.3, { ImageTransparency = 1 })
			end
		end
		task.wait(0.35)
		anime:Disconnect()
		tourne:Disconnect()
		ecran:Destroy()
	end
	ok.Activated:Connect(function()
		Sons.jouer("Clic")
		fermer()
	end)
	task.wait(4 + math.min(4, ordre * 0.4))
	fermer()
end

remotes:WaitForChild("AuraObtenue").OnClientEvent:Connect(function(indice, indiceCoffre, nouvelle)
	table.insert(file, { indice, indiceCoffre, nouvelle })
	if enCours then
		return
	end
	enCours = true
	while #file > 0 do
		local suivant = table.remove(file, 1)
		local ok, erreur = pcall(ouvrir, suivant[1], suivant[2], suivant[3])
		if not ok then
			warn("Opening chest:", erreur)
		end
	end
	enCours = false
end)
