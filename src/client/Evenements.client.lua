-- Événements : un petit logo en haut de l'écran montre l'événement en cours (neige, pluie d'or, nuit cosmique...).
-- En passant la souris dessus (ou en touchant sur téléphone), on voit ses bonus et le temps qui reste.
-- L'événement est calculé à partir de l'heure : le même dans tous les serveurs (voir Config.evenementActuel).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Effets = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Effets"))
local Config = require(Shared:WaitForChild("Config"))
local Sons = require(Shared:WaitForChild("Sons"))
local Messages = require(Shared:WaitForChild("Messages"))
local joueur = Players.LocalPlayer

local POLICE = Enum.Font.LuckiestGuy
local CONTOUR = Color3.fromRGB(38, 30, 66)

local ecran = Instance.new("ScreenGui")
ecran.Name = "EcranEvenements"
ecran.ResetOnSpawn = false
ecran.IgnoreGuiInset = true
ecran.ScreenInsets = Enum.ScreenInsets.None
ecran.DisplayOrder = 3
ecran.Parent = joueur:WaitForChild("PlayerGui")

local function ui(classe, parent, props)
	local o = Instance.new(classe)
	for k, v in props or {} do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function tween(o, d, props, style)
	local t = TweenService:Create(o, TweenInfo.new(d, style or Enum.EasingStyle.Quad), props)
	t:Play()
	return t
end
local function texte(parent, contenu, props)
	local t = ui("TextLabel", parent, { BackgroundTransparency = 1, Font = POLICE, TextScaled = true, Text = contenu, TextColor3 = Color3.new(1, 1, 1) })
	ui("UIStroke", t, { Thickness = 2, Color = CONTOUR })
	for k, v in props or {} do
		t[k] = v
	end
	return t
end
local function rond(o)
	ui("UICorner", o, { CornerRadius = UDim.new(1, 0) })
end

-- ===== Logos dessinés =====
local DESSINS = {}
DESSINS.neige = function(z, p)
	for k = 0, 2 do
		local branche = ui("Frame", z, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.14, 0.8),
			BackgroundColor3 = Color3.new(1, 1, 1), Rotation = k * 60, ZIndex = p })
		rond(branche)
		ui("UIStroke", branche, { Color = Color3.fromRGB(80, 140, 200), Thickness = 1.5 })
	end
	local centre = ui("Frame", z, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.26, 0.26),
		BackgroundColor3 = Color3.fromRGB(200, 235, 255), ZIndex = p + 1 })
	rond(centre)
end
DESSINS["or"] = function(z, p)
	for k, d in { { 0.32, 0.6 }, { 0.62, 0.42 } } do
		local piece = ui("Frame", z, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(d[1], d[2]), Size = UDim2.fromScale(0.5, 0.5),
			BackgroundColor3 = Color3.fromRGB(255, 205, 60), ZIndex = p + k })
		rond(piece)
		ui("UIStroke", piece, { Color = Color3.fromRGB(160, 100, 10), Thickness = 2 })
		texte(piece, "$", { Size = UDim2.fromScale(0.7, 0.7), Position = UDim2.fromScale(0.15, 0.15), ZIndex = p + k, TextColor3 = Color3.fromRGB(255, 245, 200) })
	end
end
DESSINS.fouille = function(z, p)
	local manche = ui("Frame", z, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.13, 0.62),
		BackgroundColor3 = Color3.fromRGB(150, 100, 55), Rotation = 35, ZIndex = p })
	ui("UICorner", manche, { CornerRadius = UDim.new(0.4, 0) })
	ui("UIStroke", manche, { Color = CONTOUR, Thickness = 1.5 })
	local pelle = ui("Frame", z, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.33, 0.7), Size = UDim2.fromScale(0.34, 0.34),
		BackgroundColor3 = Color3.fromRGB(200, 205, 215), Rotation = 35, ZIndex = p + 1 })
	ui("UICorner", pelle, { CornerRadius = UDim.new(0.45, 0) })
	ui("UIStroke", pelle, { Color = CONTOUR, Thickness = 1.5 })
end
DESSINS.cosmos = function(z, p)
	local planete = ui("Frame", z, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.55, 0.55),
		BackgroundColor3 = Color3.fromRGB(170, 120, 255), ZIndex = p })
	rond(planete)
	ui("UIStroke", planete, { Color = CONTOUR, Thickness = 1.5 })
	local anneau = ui("Frame", z, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.95, 0.22),
		BackgroundTransparency = 1, Rotation = -20, ZIndex = p + 1 })
	rond(anneau)
	ui("UIStroke", anneau, { Color = Color3.fromRGB(255, 220, 130), Thickness = 3 })
	for _, e in { { 0.15, 0.15 }, { 0.85, 0.2 }, { 0.8, 0.85 } } do
		local etoile = ui("Frame", z, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(e[1], e[2]), Size = UDim2.fromScale(0.1, 0.1),
			BackgroundColor3 = Color3.new(1, 1, 1), Rotation = 45, ZIndex = p + 2 })
		local _ = etoile
	end
end
DESSINS.arcenciel = function(z, p)
	-- un vrai arc : des anneaux de couleur coupés à mi-hauteur (on ne garde que le haut), posés sur deux nuages
	local couleurs = { Color3.fromRGB(255, 85, 110), Color3.fromRGB(255, 165, 70), Color3.fromRGB(255, 225, 80), Color3.fromRGB(100, 215, 120),
		Color3.fromRGB(85, 170, 255), Color3.fromRGB(175, 120, 255) }
	local coupe = ui("Frame", z, { Position = UDim2.fromScale(0, 0.1), Size = UDim2.fromScale(1, 0.5), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = p })
	for k, c in couleurs do
		local taille = 1 - (k - 1) * 0.1
		local arc = ui("Frame", coupe, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(taille, taille * 2),
			BackgroundTransparency = 1, ZIndex = p + k })
		rond(arc)
		ui("UIStroke", arc, { Color = c, Thickness = 2.6 })
	end
	-- deux petits nuages blancs au pied de l'arc
	for _, x in { 0.12, 0.88 } do
		for _, b in { { -0.08, 0.02, 0.2 }, { 0.06, -0.03, 0.24 }, { 0.15, 0.03, 0.18 } } do
			local boule = ui("Frame", z, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x + b[1] * (x < 0.5 and 1 or -1), 0.62 + b[2]),
				Size = UDim2.fromScale(b[3], b[3]), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = p + 9 })
			rond(boule)
			ui("UIStroke", boule, { Color = Color3.fromRGB(150, 170, 210), Thickness = 1.2 })
		end
	end
end

-- ===== Le logo en haut de l'écran =====
-- en haut à gauche, sous les boutons de Roblox (en haut à droite, la liste des joueurs le cachait)
-- toujours visible : pendant un événement son logo, sinon le temps avant le prochain
-- (tout en bas à gauche de l'écran, sous les boutons du menu)
local logo = ui("TextButton", ecran, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0, 50, 1, -36), Size = UDim2.fromOffset(64, 64),
	BackgroundColor3 = Color3.new(1, 1, 1), Text = "", AutoButtonColor = false, Visible = true, ZIndex = 10 })
rond(logo)
ui("UIStroke", logo, { Color = CONTOUR, Thickness = 3.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
local degradeLogo = ui("UIGradient", logo, { Rotation = 90 })
local zoneDessin = ui("Frame", logo, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.66, 0.66),
	BackgroundTransparency = 1, ZIndex = 11 })
local minuteur = texte(ecran, "", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0, 50, 1, -12), Size = UDim2.fromOffset(120, 20), ZIndex = 10, Visible = true })

-- bulle d'information (survol ou toucher)
local bulle = ui("Frame", ecran, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 90, 1, -14), Size = UDim2.fromOffset(300, 120),
	BackgroundColor3 = Color3.fromRGB(255, 248, 236), Visible = false, ZIndex = 12 })
ui("UICorner", bulle, { CornerRadius = UDim.new(0, 18) })
ui("UIStroke", bulle, { Color = CONTOUR, Thickness = 3.5 })
local titreBulle = texte(bulle, "", { Position = UDim2.new(0.05, 0, 0, 8), Size = UDim2.new(0.9, 0, 0, 30), ZIndex = 13 })
local rareteBulle = texte(bulle, "", { Position = UDim2.new(0.05, 0, 0, 38), Size = UDim2.new(0.9, 0, 0, 18), ZIndex = 13 })
local bonusBulle = texte(bulle, "", { Position = UDim2.new(0.05, 0, 0, 60), Size = UDim2.new(0.9, 0, 0, 34), ZIndex = 13, TextColor3 = Color3.fromRGB(60, 160, 80) })
local trait = bonusBulle:FindFirstChildOfClass("UIStroke")
if trait then
	trait.Enabled = false
end
local tempsBulle = texte(bulle, "", { Position = UDim2.new(0.05, 0, 0, 96), Size = UDim2.new(0.9, 0, 0, 18), ZIndex = 13, TextColor3 = Color3.fromRGB(110, 100, 150) })
local trait2 = tempsBulle:FindFirstChildOfClass("UIStroke")
if trait2 then
	trait2.Enabled = false
end
logo.MouseEnter:Connect(function()
	bulle.Visible = true
end)
logo.MouseLeave:Connect(function()
	bulle.Visible = false
end)
logo.Activated:Connect(function()
	bulle.Visible = not bulle.Visible
end)

-- ===== Effets dans le monde =====
local effets = {}
local lumiereAvant = nil

-- Tempête de neige : l'herbe (le sol et les pièces en herbe) et le vert des montagnes deviennent blancs
-- petit à petit, puis reprennent leur couleur à la fin. Seulement chez le joueur (rien n'est sauvegardé).
local NEIGE = Color3.fromRGB(236, 243, 252)
local enneige = nil -- { terrain = {[matière] = couleur}, pieces = {[pièce] = {couleur, force}} }
local tacheNeige = nil
local function estVert(c)
	local h, s = c:ToHSV()
	return h > 0.17 and h < 0.45 and s > 0.2
end
local function enneiger(actif)
	local terrain = workspace.Terrain
	if actif and not enneige then
		enneige = { terrain = {}, pieces = {} }
		for _, m in { Enum.Material.LeafyGrass, Enum.Material.Grass, Enum.Material.Ground, Enum.Material.Mud, Enum.Material.Rock, Enum.Material.Slate } do
			enneige.terrain[m] = terrain:GetMaterialColor(m)
		end
		-- toute la carte : l'herbe, les arbres, les buissons et les pentes vertes (pas les joueurs, les pets, les outils ni le néon)
		local compagnons = workspace:FindFirstChild("Compagnons")
		local IGNORES = { [Enum.Material.Neon] = true, [Enum.Material.ForceField] = true, [Enum.Material.Glass] = true }
		for _, d in workspace:GetDescendants() do
			if d:IsA("BasePart") and not IGNORES[d.Material] and d.Transparency < 0.9 and not d:FindFirstAncestorWhichIsA("Tool")
				and not (d.Parent and d.Parent:FindFirstChildOfClass("Humanoid")) and not (compagnons and d:IsDescendantOf(compagnons)) then
				if d.Material == Enum.Material.Grass or d.Material == Enum.Material.LeafyGrass then
					enneige.pieces[d] = { d.Color, 0.88 }
				elseif estVert(d.Color) then
					enneige.pieces[d] = { d.Color, 0.75 } -- feuillages, sapins, pentes d'herbe : bien enneigés
				end
			end
		end
	elseif not actif and not enneige then
		return
	end
	local etat = enneige
	if tacheNeige then
		task.cancel(tacheNeige)
	end
	tacheNeige = task.spawn(function()
		local duree = 3
		local debut = os.clock()
		while true do
			local a = math.clamp((os.clock() - debut) / duree, 0, 1)
			local force = actif and a or 1 - a
			for m, c in etat.terrain do
				local quantite = (m == Enum.Material.Grass or m == Enum.Material.LeafyGrass) and 0.92 or 0.45
				terrain:SetMaterialColor(m, c:Lerp(NEIGE, quantite * force))
			end
			for piece, infos in etat.pieces do
				if piece.Parent then
					piece.Color = infos[1]:Lerp(NEIGE, infos[2] * force)
				end
			end
			if a >= 1 then
				break
			end
			task.wait(0.1)
		end
		if not actif then
			enneige = nil
		end
		tacheNeige = nil
	end)
end

local grandeFouille -- définie plus bas
local function arreterEffets()
	enneiger(false)
	for _, e in effets do
		e:Destroy()
	end
	table.clear(effets)
	if lumiereAvant then
		tween(Lighting, 2, lumiereAvant)
		lumiereAvant = nil
	end
end

-- une part invisible qui suit la caméra : les particules (neige, or) tombent autour du joueur
local function nuage(texture, couleur, taux, vitesse, taille, effetDuPack)
	local p = Instance.new("Part")
	p.Name = "NuageEvenement"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(120, 1, 120)
	local emetteur = effetDuPack
	if emetteur then
		-- effet d'un pack (ex. « Snow ») : il garde son allure, il tombe juste partout autour du joueur
		emetteur.Rate = math.max(emetteur.Rate, taux)
	else
		emetteur = Instance.new("ParticleEmitter")
		emetteur.Texture = texture
		emetteur.Color = ColorSequence.new(couleur)
		emetteur.Rate = taux
		emetteur.Lifetime = NumberRange.new(5, 7)
		emetteur.Speed = NumberRange.new(vitesse, vitesse * 1.5)
		emetteur.EmissionDirection = Enum.NormalId.Bottom
		emetteur.SpreadAngle = Vector2.new(15, 15)
		emetteur.Size = NumberSequence.new(taille)
		emetteur.LightEmission = 0.4
	end
	emetteur.Parent = p
	p.Parent = workspace
	table.insert(effets, p)
	local connexion
	connexion = RunService.RenderStepped:Connect(function()
		if not p.Parent then
			connexion:Disconnect()
			return
		end
		local camera = workspace.CurrentCamera
		if camera then
			p.CFrame = CFrame.new(camera.CFrame.Position + Vector3.new(0, 35, 0))
		end
	end)
end

-- des particules sur TOUTE la carte (pas seulement autour de la caméra) : une grande zone fixe au-dessus de la carte
local function cielEntier(texture, couleur, taux, vitesse, taille, effetDuPack)
	local p = Instance.new("Part")
	p.Name = "CielEvenement"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(1500, 1, 1500)
	p.CFrame = CFrame.new(0, 170, 0)
	local emetteur = effetDuPack
	if emetteur then
		emetteur.Rate = taux
		emetteur.Lifetime = NumberRange.new(9, 12)
		emetteur.EmissionDirection = Enum.NormalId.Bottom
	else
		emetteur = Instance.new("ParticleEmitter")
		emetteur.Texture = texture
		emetteur.Color = ColorSequence.new(couleur)
		emetteur.Rate = taux
		emetteur.Lifetime = NumberRange.new(9, 12)
		emetteur.Speed = NumberRange.new(vitesse, vitesse * 1.4)
		emetteur.EmissionDirection = Enum.NormalId.Bottom
		emetteur.SpreadAngle = Vector2.new(12, 12)
		emetteur.Size = NumberSequence.new(taille)
		emetteur.LightEmission = 0.4
	end
	emetteur.Parent = p
	p.Parent = workspace
	table.insert(effets, p)
	return p
end

-- une brume douce qui change la couleur de l'air (rendue à la fin)
local function brume(couleur, densite, eclat)
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if not atmosphere then
		return
	end
	local avant = { Color = atmosphere.Color, Decay = atmosphere.Decay, Density = atmosphere.Density, Glare = atmosphere.Glare, Haze = atmosphere.Haze }
	tween(atmosphere, 3, { Color = couleur, Decay = couleur:Lerp(Color3.new(0, 0, 0), 0.3), Density = densite, Haze = eclat or atmosphere.Haze })
	local marqueur = Instance.new("Folder")
	marqueur.Name = "BrumeEvenement"
	marqueur.Destroying:Connect(function()
		if atmosphere.Parent then
			tween(atmosphere, 2.5, avant)
		end
	end)
	marqueur.Parent = workspace
	table.insert(effets, marqueur)
end

local function teinte(nom, couleur, saturation, luminosite)
	local c = Instance.new("ColorCorrectionEffect")
	c.Name = nom
	c.TintColor = Color3.new(1, 1, 1)
	c.Saturation = 0
	c.Brightness = 0
	c.Parent = Lighting
	tween(c, 3, { TintColor = couleur, Saturation = saturation or 0, Brightness = luminosite or 0 })
	table.insert(effets, c)
	return c
end

-- ===== Arc-en-ciel géant =====
-- Comme un vrai arc-en-ciel, il reste toujours face à toi, loin devant, et il couvre tout le ciel au-dessus de la carte.
-- Couleurs pastel tirées vers le rose, une lueur rose autour, et un deuxième arc pâle au-dessus.
local ROSE_ARC = Color3.fromRGB(255, 150, 215)
local function arcEnCielGeant()
	-- Un vrai arc lisse : chaque couleur est UN seul ruban (Beam) courbé d'un pied à l'autre, sans morceaux
	-- collés ni joints. Les deux points de contrôle montent tout droit de 4/3 du rayon : ça donne un demi-cercle.
	local modele = Instance.new("Model")
	modele.Name = "ArcEnCiel"
	local support = Instance.new("Part")
	support.Name = "Support"
	support.Anchored = true
	support.CanCollide = false
	support.CanQuery = false
	support.CanTouch = false
	support.CastShadow = false
	support.Transparency = 1
	support.Size = Vector3.new(1, 1, 1)
	support.CFrame = CFrame.new()
	support.Parent = modele
	local couleurs = { Color3.fromRGB(255, 96, 128), Color3.fromRGB(255, 160, 104), Color3.fromRGB(255, 222, 118), Color3.fromRGB(128, 222, 150),
		Color3.fromRGB(108, 184, 255), Color3.fromRGB(186, 132, 255) }
	local RAYON, LARGEUR = 860, 34
	-- les pieds se fondent doucement (ils sont derrière les montagnes), le haut est plein
	local fondu = function(base)
		return NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.1, base),
			NumberSequenceKeypoint.new(0.9, base),
			NumberSequenceKeypoint.new(1, 1),
		})
	end
	local function ruban(rayon, largeur, couleur, transparence, lumiere)
		local gauche = Instance.new("Attachment")
		gauche.CFrame = CFrame.fromMatrix(Vector3.new(-rayon, 0, 0), Vector3.yAxis, Vector3.zAxis)
		gauche.Parent = support
		local droite = Instance.new("Attachment")
		droite.CFrame = CFrame.fromMatrix(Vector3.new(rayon, 0, 0), -Vector3.yAxis, -Vector3.zAxis)
		droite.Parent = support
		local beam = Instance.new("Beam")
		beam.Attachment0 = gauche
		beam.Attachment1 = droite
		beam.CurveSize0 = rayon * 4 / 3
		beam.CurveSize1 = rayon * 4 / 3
		beam.Width0 = largeur
		beam.Width1 = largeur
		beam.Segments = 160
		beam.FaceCamera = true
		beam.Color = ColorSequence.new(couleur)
		beam.Transparency = fondu(transparence)
		beam.LightEmission = lumiere
		beam.LightInfluence = 0
		beam.Brightness = 1.4
		beam.Parent = support
		return beam
	end
	-- lueur rose large derrière, les 6 bandes (de l'extérieur vers l'intérieur), une lueur claire dedans
	ruban(RAYON + LARGEUR * 0.9, LARGEUR * 3.2, ROSE_ARC, 0.88, 0.6)
	for k, c in couleurs do
		ruban(RAYON - (k - 1) * LARGEUR, LARGEUR * 1.02, c:Lerp(ROSE_ARC, 0.18):Lerp(Color3.new(1, 1, 1), 0.1), 0.3, 0.35)
	end
	ruban(RAYON - #couleurs * LARGEUR - LARGEUR * 0.6, LARGEUR * 2.2, Color3.fromRGB(255, 228, 246), 0.86, 0.6)
	-- deuxième arc, plus grand et très pâle, couleurs inversées
	for k, c in couleurs do
		ruban(RAYON * 1.28 + (k - 1) * LARGEUR * 0.6, LARGEUR * 0.62, c:Lerp(ROSE_ARC, 0.35), 0.8, 0.4)
	end
	modele.PrimaryPart = support
	modele.Parent = workspace
	table.insert(effets, modele)
	-- posé UNE fois dans le ciel, derrière les montagnes au nord, tourné vers la place : il ne bouge plus
	local centre = Vector3.new(0, -120, -1050)
	support.CFrame = CFrame.lookAt(centre, Vector3.new(0, -120, 0))
end

-- pièces d'or qui tombent du ciel autour de toi, rebondissent au sol et disparaissent
local function _pluieDePieces(marqueur)
	task.spawn(function()
		while marqueur.Parent do
			local camera = workspace.CurrentCamera
			local perso = joueur.Character
			local centre = perso and perso:FindFirstChild("HumanoidRootPart") and perso.HumanoidRootPart.Position or (camera and camera.CFrame.Position)
			if centre then
				for _ = 1, 3 do
					local piece = Instance.new("Part")
					piece.Name = "PieceOr"
					piece.Shape = Enum.PartType.Cylinder
					piece.Size = Vector3.new(0.25, 1.3, 1.3)
					piece.Material = Enum.Material.Metal
					piece.Color = Color3.fromRGB(255, 200, 60)
					piece.Reflectance = 0.25
					piece.CanQuery = false
					piece.CanTouch = false
					piece.CastShadow = false
					local angle = math.random() * math.pi * 2
					local distance = 6 + math.random() * 45
					piece.CFrame = CFrame.new(centre + Vector3.new(math.cos(angle) * distance, 45 + math.random() * 20, math.sin(angle) * distance))
						* CFrame.Angles(math.random() * 6, math.random() * 6, 0)
					piece.Parent = workspace
					piece.AssemblyAngularVelocity = Vector3.new(math.random(-10, 10), math.random(-10, 10), math.random(-10, 10))
					local eclat = Instance.new("Sparkles")
					eclat.SparkleColor = Color3.fromRGB(255, 230, 120)
					eclat.Parent = piece
					task.delay(4, function()
						eclat.Enabled = false
						tween(piece, 0.5, { Transparency = 1 })
						task.delay(0.55, function()
							piece:Destroy()
						end)
					end)
				end
			end
			task.wait(0.35)
		end
	end)
end

-- Grande fouille : la terre se soulève tout autour du joueur. Des geysers de terre et de cailloux jaillissent du sol,
-- avec des étincelles de pierres précieuses (pack « Sparks » / « Sparkle Effect » s'ils sont là), l'image devient
-- un peu plus chaude, et le sol tremble doucement quand un geyser part près de soi.
local parametresSol = RaycastParams.new()
parametresSol.FilterType = Enum.RaycastFilterType.Exclude
local function geyser(position)
	local camera = workspace.CurrentCamera
	-- cailloux et mottes de terre qui volent puis disparaissent
	for k = 1, 9 do
		local motte = Instance.new("Part")
		motte.Name = "Motte"
		motte.Shape = k % 3 == 0 and Enum.PartType.Block or Enum.PartType.Ball
		local t = 0.5 + math.random() * 0.9
		motte.Size = Vector3.new(t, t * 0.8, t)
		motte.Material = k % 3 == 0 and Enum.Material.Slate or Enum.Material.Ground
		motte.Color = k % 4 == 0 and Color3.fromRGB(150, 145, 140) or Color3.fromRGB(110 + math.random(0, 30), 78, 48)
		motte.CanCollide = false
		motte.CanQuery = false
		motte.CanTouch = false
		motte.CastShadow = false
		motte.CFrame = CFrame.new(position + Vector3.new(0, 0.5, 0))
		motte.Parent = workspace
		local angle = math.random() * math.pi * 2
		motte.AssemblyLinearVelocity = Vector3.new(math.cos(angle) * math.random(6, 14), math.random(28, 46), math.sin(angle) * math.random(6, 14))
		motte.AssemblyAngularVelocity = Vector3.new(math.random(-12, 12), math.random(-12, 12), math.random(-12, 12))
		task.delay(1.6, function()
			tween(motte, 0.4, { Transparency = 1, Size = motte.Size * 0.3 })
			task.delay(0.45, function()
				motte:Destroy()
			end)
		end)
	end
	-- nuage de poussière qui monte en colonne
	local support = Instance.new("Part")
	support.Anchored = true
	support.CanCollide = false
	support.CanQuery = false
	support.CanTouch = false
	support.Transparency = 1
	support.Size = Vector3.new(3, 0.2, 3)
	support.CFrame = CFrame.new(position)
	support.Parent = workspace
	local poussiere = Instance.new("ParticleEmitter")
	poussiere.Texture = "rbxasset://textures/particles/smoke_main.dds"
	poussiere.Color = ColorSequence.new(Color3.fromRGB(175, 140, 100), Color3.fromRGB(215, 195, 165))
	poussiere.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 7) })
	poussiere.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	poussiere.Lifetime = NumberRange.new(1.2, 2)
	poussiere.Speed = NumberRange.new(14, 24)
	poussiere.SpreadAngle = Vector2.new(18, 18)
	poussiere.EmissionDirection = Enum.NormalId.Top
	poussiere.Rate = 0
	poussiere.Parent = support
	poussiere:Emit(22)
	Effets.jaillir("spark", position + Vector3.new(0, 1, 0), 30)
	if math.random() < 0.35 then
		Effets.jaillir("sparkle effect", position + Vector3.new(0, 3, 0), 20, Color3.fromRGB(150, 230, 255))
	end
	task.delay(2.5, function()
		support:Destroy()
	end)
	-- tremblement léger si c'est tout près
	if camera and (camera.CFrame.Position - position).Magnitude < 40 and joueur:GetAttribute("ReglageSecousses") ~= false then
		task.spawn(function()
			for k = 1, 8 do
				local force = (9 - k) * 0.0025
				camera.CFrame *= CFrame.Angles((math.random() - 0.5) * force, (math.random() - 0.5) * force, 0)
				RunService.RenderStepped:Wait()
			end
		end)
		Sons.jouerSur(support, "Craquement", 0.7)
	end
end
function grandeFouille()
	local teinte = Instance.new("ColorCorrectionEffect")
	teinte.Name = "TeinteGrandeFouille"
	teinte.TintColor = Color3.fromRGB(255, 240, 220)
	teinte.Saturation = 0.12
	teinte.Contrast = 0.05
	teinte.Parent = Lighting
	table.insert(effets, teinte)
	nuage("rbxasset://textures/particles/smoke_main.dds", Color3.fromRGB(200, 175, 140), 4, 1, 3)
	local marqueur = Instance.new("Folder")
	marqueur.Name = "GrandeFouilleActive"
	marqueur.Parent = workspace
	table.insert(effets, marqueur)
	task.spawn(function()
		while marqueur.Parent do
			local camera = workspace.CurrentCamera
			local perso = joueur.Character
			if camera then
				parametresSol.FilterDescendantsInstances = { perso, workspace:FindFirstChild("Compagnons") }
				local centre = perso and perso:FindFirstChild("HumanoidRootPart") and perso.HumanoidRootPart.Position or camera.CFrame.Position
				local angle = math.random() * math.pi * 2
				local distance = 12 + math.random() * 55
				local depart = centre + Vector3.new(math.cos(angle) * distance, 40, math.sin(angle) * distance)
				local resultat = workspace:Raycast(depart, Vector3.new(0, -120, 0), parametresSol)
				if resultat then
					geyser(resultat.Position)
				end
			end
			task.wait(0.5 + math.random() * 0.6)
		end
	end)
end

-- ===== Nuit cosmique : un vrai ciel de nuit =====
-- Des milliers d'étoiles et une grosse lune, des étoiles brillantes qui scintillent, des aurores qui ondulent,
-- des étoiles filantes de temps en temps et des lucioles autour du joueur.
local function piecePlate(nom, taille, couleur, parent)
	local p = Instance.new("Part")
	p.Name = nom
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Shape = Enum.PartType.Ball
	p.Size = taille
	p.Color = couleur
	p.Parent = parent
	return p
end

local function cielDeNuit()
	local marqueur = Instance.new("Folder")
	marqueur.Name = "CielDeNuit"
	marqueur.Parent = workspace
	table.insert(effets, marqueur)

	-- le ciel : plein d'étoiles, grosse lune, et l'air devient clair (sinon le voile cache les étoiles)
	local ciel = Lighting:FindFirstChildOfClass("Sky")
	local cielCree = ciel == nil
	if not ciel then
		ciel = Instance.new("Sky")
		ciel.Name = "CielNuit"
		ciel.Parent = Lighting
	end
	local avantCiel = { StarCount = ciel.StarCount, MoonAngularSize = ciel.MoonAngularSize }
	ciel.StarCount = 5000
	ciel.MoonAngularSize = 24
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	local avantAir = air and { Density = air.Density, Haze = air.Haze, Color = air.Color, Decay = air.Decay }
	if air then
		tween(air, 3, { Density = 0.05, Haze = 0, Color = Color3.fromRGB(70, 60, 130), Decay = Color3.fromRGB(40, 30, 90) })
	end
	local teinte = Instance.new("ColorCorrectionEffect")
	teinte.Name = "TeinteNuit"
	teinte.TintColor = Color3.fromRGB(232, 226, 255)
	teinte.Saturation = 0.12
	teinte.Contrast = 0.06
	teinte.Parent = Lighting
	marqueur.Destroying:Connect(function()
		teinte:Destroy()
		if cielCree then
			ciel:Destroy()
		else
			ciel.StarCount = avantCiel.StarCount
			ciel.MoonAngularSize = avantCiel.MoonAngularSize
		end
		if air and avantAir then
			tween(air, 2, avantAir)
		end
	end)

	-- tout ce qui est dans le ciel suit la caméra (comme un vrai ciel, on ne s'en approche jamais)
	local voute = Instance.new("Model")
	voute.Name = "Voute"
	local centre = piecePlate("Centre", Vector3.new(1, 1, 1), Color3.new(), voute)
	centre.Transparency = 1
	voute.PrimaryPart = centre
	voute.Parent = marqueur

	-- étoiles brillantes qui scintillent (quelques-unes colorées)
	local hasard = Random.new(4242)
	local scintillantes = {}
	local TEINTES = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(210, 225, 255), Color3.fromRGB(255, 235, 200), Color3.fromRGB(225, 200, 255) }
	for k = 1, 70 do
		local azimut = hasard:NextNumber(0, math.pi * 2)
		local hauteur = math.asin(hasard:NextNumber(0.2, 0.98))
		local direction = Vector3.new(math.cos(azimut) * math.cos(hauteur), math.sin(hauteur), math.sin(azimut) * math.cos(hauteur))
		local t = hasard:NextNumber(2.2, 4.5) * (k <= 8 and 1.8 or 1)
		local etoile = piecePlate("Etoile", Vector3.new(t, t, t), TEINTES[hasard:NextInteger(1, #TEINTES)], voute)
		etoile.CFrame = CFrame.new(direction * 750)
		table.insert(scintillantes, { etoile, hasard:NextNumber(0, 6), hasard:NextNumber(1.5, 4) })
	end

	-- aurores : de grands rubans de lumière verts et violets qui ondulent tout doucement
	local rubans = {}
	local socle = piecePlate("SocleAurores", Vector3.new(1, 1, 1), Color3.new(), voute)
	socle.Transparency = 1
	local AURORES = {
		{ -700, 260, -520, 700, 300, -620, Color3.fromRGB(90, 255, 180), Color3.fromRGB(150, 110, 255) },
		{ -650, 330, -640, 640, 280, -480, Color3.fromRGB(120, 200, 255), Color3.fromRGB(220, 120, 255) },
		{ -500, 300, 560, 620, 340, 480, Color3.fromRGB(110, 255, 200), Color3.fromRGB(110, 160, 255) },
	}
	for i, a in AURORES do
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(a[1], a[2], a[3])
		a0.Parent = socle
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(a[4], a[5], a[6])
		a1.Parent = socle
		local ruban = Instance.new("Beam")
		ruban.Attachment0 = a0
		ruban.Attachment1 = a1
		ruban.Texture = "rbxasset://textures/particles/smoke_main.dds"
		ruban.TextureMode = Enum.TextureMode.Stretch
		ruban.TextureLength = 3
		ruban.TextureSpeed = 0.03 * (i % 2 == 0 and -1 or 1)
		ruban.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, a[7]),
			ColorSequenceKeypoint.new(0.5, a[7]:Lerp(a[8], 0.5)),
			ColorSequenceKeypoint.new(1, a[8]),
		})
		ruban.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, 0.45),
			NumberSequenceKeypoint.new(0.8, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		})
		ruban.LightEmission = 1
		ruban.LightInfluence = 0
		ruban.Width0 = 150
		ruban.Width1 = 110
		ruban.Segments = 60
		ruban.FaceCamera = true
		ruban.Parent = socle
		table.insert(rubans, { ruban, i * 1.7 })
	end

	local connexion
	connexion = RunService.RenderStepped:Connect(function()
		if not marqueur.Parent then
			connexion:Disconnect()
			return
		end
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		voute:PivotTo(CFrame.new(camera.CFrame.Position))
		local t = os.clock()
		for _, s in scintillantes do
			s[1].Transparency = 0.15 + (math.sin(t * s[3] + s[2]) * 0.5 + 0.5) * 0.55
		end
		for _, r in rubans do
			r[1].CurveSize0 = math.sin(t * 0.25 + r[2]) * 160
			r[1].CurveSize1 = math.cos(t * 0.2 + r[2]) * 160
		end
	end)

	-- étoiles filantes
	task.spawn(function()
		while marqueur.Parent do
			task.wait(1.5 + math.random() * 3)
			local camera = workspace.CurrentCamera
			if not (camera and marqueur.Parent) then
				continue
			end
			local azimut = math.random() * math.pi * 2
			local hauteur = math.rad(35 + math.random() * 35)
			local depart = camera.CFrame.Position + Vector3.new(math.cos(azimut) * math.cos(hauteur), math.sin(hauteur), math.sin(azimut) * math.cos(hauteur)) * 600
			local cote = Vector3.new(-math.sin(azimut), 0, math.cos(azimut)) * (math.random() < 0.5 and -1 or 1)
			local arrivee = depart + cote * 280 + Vector3.new(0, -110, 0)
			local filante = piecePlate("EtoileFilante", Vector3.new(2.4, 2.4, 2.4), Color3.fromRGB(255, 250, 235), marqueur)
			filante.CFrame = CFrame.new(depart)
			local h0 = Instance.new("Attachment")
			h0.Position = Vector3.new(0, 1, 0)
			h0.Parent = filante
			local h1 = Instance.new("Attachment")
			h1.Position = Vector3.new(0, -1, 0)
			h1.Parent = filante
			local trainee = Instance.new("Trail")
			trainee.Attachment0 = h0
			trainee.Attachment1 = h1
			trainee.Lifetime = 0.45
			trainee.FaceCamera = true
			trainee.LightEmission = 1
			trainee.LightInfluence = 0
			trainee.WidthScale = NumberSequence.new(1, 0)
			trainee.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(180, 150, 255))
			trainee.Transparency = NumberSequence.new(0, 1)
			trainee.Parent = filante
			tween(filante, 1.1, { CFrame = CFrame.new(arrivee), Size = Vector3.new(0.6, 0.6, 0.6) }, Enum.EasingStyle.Sine)
			task.delay(1.6, function()
				filante:Destroy()
			end)
		end
	end)

	-- lucioles qui flottent autour du joueur
	local zoneLucioles = Instance.new("Part")
	zoneLucioles.Name = "Lucioles"
	zoneLucioles.Anchored = true
	zoneLucioles.CanCollide = false
	zoneLucioles.CanQuery = false
	zoneLucioles.CanTouch = false
	zoneLucioles.Transparency = 1
	zoneLucioles.Size = Vector3.new(90, 12, 90)
	zoneLucioles.Parent = marqueur
	local lucioles = Instance.new("ParticleEmitter")
	lucioles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	lucioles.Shape = Enum.ParticleEmitterShape.Box
	lucioles.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	lucioles.Rate = 22
	lucioles.Lifetime = NumberRange.new(4, 7)
	lucioles.Speed = NumberRange.new(0.4, 1.4)
	lucioles.SpreadAngle = Vector2.new(180, 180)
	lucioles.RotSpeed = NumberRange.new(-40, 40)
	lucioles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.45), NumberSequenceKeypoint.new(0.8, 0.35), NumberSequenceKeypoint.new(1, 0) })
	lucioles.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.1), NumberSequenceKeypoint.new(0.75, 0.2), NumberSequenceKeypoint.new(1, 1) })
	lucioles.Color = ColorSequence.new(Color3.fromRGB(230, 255, 150), Color3.fromRGB(190, 160, 255))
	lucioles.LightEmission = 1
	lucioles.Parent = zoneLucioles
	task.spawn(function()
		while marqueur.Parent do
			local perso = joueur.Character
			local racine = perso and perso:FindFirstChild("HumanoidRootPart")
			if racine then
				zoneLucioles.CFrame = CFrame.new(racine.Position + Vector3.new(0, 3, 0))
			end
			task.wait(0.5)
		end
	end)
end

local function lancerEffets(e)
	arreterEffets()
	if e.cle == "neige" then
		-- de gros flocons tout près de toi, et de la neige qui tombe sur toute la carte
		nuage("rbxasset://textures/particles/sparkles_main.dds", Color3.new(1, 1, 1), 160, 6, 0.5, Effets.active("snow"))
		cielEntier("rbxasset://textures/particles/sparkles_main.dds", Color3.new(1, 1, 1), 900, 10, 1.1, Effets.active("snow"))
		enneiger(true)
		brume(Color3.fromRGB(225, 235, 250), 0.42, 1.6)
		teinte("TeinteNeige", Color3.fromRGB(235, 243, 255), -0.1, 0.03)
		lumiereAvant = { Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient }
		tween(Lighting, 2, { OutdoorAmbient = Color3.fromRGB(170, 190, 215) })
	elseif e.cle == "or" then
		-- juste une lumière dorée chaude sur tout le monde (plus de pièces ni de paillettes qui tombent du ciel)
		teinte("TeinteOr", Color3.fromRGB(255, 244, 215), 0.12, 0.02)
		brume(Color3.fromRGB(255, 225, 160), 0.33, 1.2)
	elseif e.cle == "cosmos" then
		lumiereAvant = { ClockTime = Lighting.ClockTime, Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient }
		tween(Lighting, 3, { ClockTime = 0, Ambient = Color3.fromRGB(80, 60, 135), OutdoorAmbient = Color3.fromRGB(100, 85, 165) })
		nuage("rbxasset://textures/particles/sparkles_main.dds", Color3.fromRGB(200, 160, 255), 25, 2, 0.6)
		cielDeNuit()
	elseif e.cle == "arcenciel" then
		-- un arc-en-ciel géant sur tout le ciel, l'air devient rose, des paillettes pastel flottent partout
		arcEnCielGeant()
		teinte("TeinteArcEnCiel", Color3.fromRGB(255, 236, 248), 0.22, 0.03)
		brume(Color3.fromRGB(255, 200, 235), 0.32, 1.4)
		nuage("rbxasset://textures/particles/sparkles_main.dds", Color3.fromRGB(255, 180, 240), 80, 3, 0.7)
		local paillettes = cielEntier("rbxasset://textures/particles/sparkles_main.dds", Color3.fromRGB(255, 190, 235), 500, 5, 1)
		local e2 = paillettes:FindFirstChildOfClass("ParticleEmitter")
		if e2 then
			local points = {}
			for k = 0, 6 do
				table.insert(points, ColorSequenceKeypoint.new(k / 6, Color3.fromHSV(k / 6, 0.45, 1):Lerp(ROSE_ARC, 0.3)))
			end
			e2.Color = ColorSequence.new(points)
			e2.LightEmission = 1
			e2.RotSpeed = NumberRange.new(-90, 90)
		end
		lumiereAvant = { OutdoorAmbient = Lighting.OutdoorAmbient }
		tween(Lighting, 3, { OutdoorAmbient = Color3.fromRGB(190, 160, 185) })
	elseif e.cle == "fouille" then
		grandeFouille()
	end
end

-- ===== Boucle =====
local actuel = false -- false : rien affiché encore (nil = pas d'événement)
local function format(secondes)
	secondes = math.max(0, math.floor(secondes))
	return string.format("%d:%02d", math.floor(secondes / 60), secondes % 60)
end

while true do
	local maintenant = workspace:GetServerTimeNow()
	local e, fin = Config.evenementActuel(maintenant)
	if e ~= actuel then
		actuel = e
		for _, enfant in zoneDessin:GetChildren() do
			enfant:Destroy()
		end
		if e then
			degradeLogo.Color = ColorSequence.new(e.couleur:Lerp(Color3.new(1, 1, 1), 0.5), e.couleur)
			local dessiner = DESSINS[e.cle]
			if dessiner then
				dessiner(zoneDessin, 12)
			end
			titreBulle.Text = string.upper(e.nom)
			titreBulle.TextColor3 = e.couleur
			rareteBulle.Text = "Événement " .. e.rarete
			rareteBulle.TextColor3 = (Config.RARETES[e.rarete] and Config.RARETES[e.rarete].couleur) or Color3.new(1, 1, 1)
			bonusBulle.Text = e.texte
			-- arrivée du logo avec un petit rebond
			local echelle = logo:FindFirstChildOfClass("UIScale") or ui("UIScale", logo)
			echelle.Scale = 0
			tween(echelle, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
			Sons.jouer("Fanfare")
			lancerEffets(e)
		else
			-- pas d'événement : logo gris avec une horloge, et le temps avant le prochain
			degradeLogo.Color = ColorSequence.new(Color3.fromRGB(200, 200, 215), Color3.fromRGB(130, 128, 150))
			local cadran = ui("Frame", zoneDessin, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.86),
				BackgroundColor3 = Color3.fromRGB(255, 250, 240), ZIndex = 12 })
			rond(cadran)
			ui("UIStroke", cadran, { Color = CONTOUR, Thickness = 2 })
			ui("Frame", cadran, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.1, 0.36),
				BackgroundColor3 = CONTOUR, BorderSizePixel = 0, ZIndex = 13 })
			ui("Frame", cadran, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.48, 0.5), Size = UDim2.fromScale(0.28, 0.1),
				BackgroundColor3 = CONTOUR, BorderSizePixel = 0, ZIndex = 13 })
			titreBulle.Text = "PROCHAIN ÉVÉNEMENT"
			titreBulle.TextColor3 = Color3.fromRGB(120, 100, 200)
			rareteBulle.Text = "Toutes les 30 minutes, pendant 10 minutes"
			rareteBulle.TextColor3 = Color3.fromRGB(150, 140, 180)
			bonusBulle.Text = "Neige, pluie d'or, grande fouille, nuit cosmique ou arc-en-ciel !"
			arreterEffets()
		end
		if e and Messages then
			Messages.afficher("Événement : " .. e.nom .. " ! " .. e.texte, e.couleur, 5)
		end
	end
	if e then
		minuteur.Text = format(fin - maintenant)
		tempsBulle.Text = "Se termine dans " .. format(fin - maintenant) .. " (tous les serveurs)"
		-- le logo respire doucement
		logo.Rotation = math.sin(os.clock() * 2) * 6
	else
		minuteur.Text = "Dans " .. format(fin - maintenant)
		tempsBulle.Text = "Commence dans " .. format(fin - maintenant) .. " (tous les serveurs)"
		logo.Rotation = 0
	end
	task.wait(0.25)
end
