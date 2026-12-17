-- Écran du joueur : boutique d'œufs, animations d'ouverture, annonces et messages.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Sons = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sons"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local joueur = Players.LocalPlayer

local ecran = Instance.new("ScreenGui")
ecran.Name = "Ecran"
ecran.ResetOnSpawn = false
ecran.IgnoreGuiInset = true
ecran.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ecran.Parent = joueur:WaitForChild("PlayerGui")

local POLICE = Enum.Font.LuckiestGuy

-- ===== Petits outils =====
local function tween(objet, duree, props, style, direction)
	local t = TweenService:Create(objet, TweenInfo.new(duree, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local function arrondir(objet, rayon)
	local coin = Instance.new("UICorner")
	coin.CornerRadius = UDim.new(0, rayon or 12)
	coin.Parent = objet
end

local function contour(objet, couleur, epaisseur)
	local trait = Instance.new("UIStroke")
	trait.Color = couleur or Color3.new(0, 0, 0)
	trait.Thickness = epaisseur or 2
	trait.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	trait.Parent = objet
	return trait
end

local function texte(parent, contenu, props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = POLICE
	t.Text = contenu
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextScaled = true
	local trait = Instance.new("UIStroke")
	trait.Thickness = 2
	trait.Parent = t
	-- le contour noir disparaît en même temps que le texte
	t:GetPropertyChangedSignal("TextTransparency"):Connect(function()
		trait.Transparency = t.TextTransparency
	end)
	for cle, valeur in props or {} do
		t[cle] = valeur
	end
	t.Parent = parent
	return t
end

local function formaterPrix(n)
	if n >= 1000000 then
		return string.format("%.1fM $", n / 1000000)
	elseif n >= 1000 then
		return string.format("%gK $", n / 1000)
	end
	return n .. " $"
end

local RunService = game:GetService("RunService")
local ModelesPets = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModelesPets"))
local function ui_carre(objet)
	local carre = Instance.new("UIAspectRatioConstraint")
	carre.Parent = objet
end

-- ===== Image 3D d'un œuf (le vrai modèle, affiché dans un cadre) =====
local ModelesOeufs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModelesOeufs"))
-- style : la matière de l'œuf (« basique », « bronze », « or »...) ou sa clé dans Config.OEUFS
local function dessinerGeode(parent, style, z)
	if typeof(style) ~= "string" then
		style = "basique"
	elseif Config.OEUFS[style] then
		style = Config.OEUFS[style].matiere
	end
	local vue = Instance.new("ViewportFrame")
	vue.AnchorPoint = Vector2.new(0.5, 0.5)
	vue.Position = UDim2.fromScale(0.5, 0.5)
	vue.Size = UDim2.fromScale(1.1, 1.1)
	vue.BackgroundTransparency = 1
	vue.ZIndex = z
	vue.Ambient = Color3.fromRGB(170, 170, 180)
	vue.LightColor = Color3.fromRGB(255, 250, 240)
	vue.LightDirection = Vector3.new(-1, -1.4, -0.8)
	vue.Parent = parent
	local modele = ModelesOeufs.creer(style, 2, CFrame.Angles(0, 0.5, 0), true)
	modele.Parent = vue
	local camera = Instance.new("Camera")
	camera.FieldOfView = 40
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 0.35, -3.6), Vector3.new(0, 0.05, 0))
	camera.Parent = vue
	vue.CurrentCamera = camera
	return vue
end

-- ===== Messages au milieu de l'écran =====
-- les anciens messages montent pour laisser la place au nouveau
local messagesAffiches = {}
local function notifier(message, couleur)
	for _, ancien in messagesAffiches do
		if ancien.Parent then
			tween(ancien, 0.2, { Position = ancien.Position - UDim2.fromScale(0, 0.055) })
		end
	end
	local t = texte(ecran, message, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.42, 0),
		Size = UDim2.new(0.5, 0, 0.05, 0),
		TextColor3 = couleur or Color3.fromRGB(255, 230, 120),
		ZIndex = 50,
	})
	table.insert(messagesAffiches, t)
	local echelle = Instance.new("UIScale")
	echelle.Scale = 0.6
	echelle.Parent = t
	tween(echelle, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(2.6, function()
		tween(t, 0.4, { TextTransparency = 1 })
		task.wait(0.45)
		local i = table.find(messagesAffiches, t)
		if i then
			table.remove(messagesAffiches, i)
		end
		t:Destroy()
	end)
end
-- prévient si la sauvegarde ne marche pas (souvent : accès aux API désactivé dans Studio)
task.delay(6, function()
	if joueur:GetAttribute("SauvegardeOff") then
		notifier("Sauvegarde désactivée : ta partie ne sera pas gardée !", Color3.fromRGB(255, 120, 110))
	end
end)
remotes:WaitForChild("Notification").OnClientEvent:Connect(function(message)
	Sons.jouer("Refus")
	notifier(message)
end)
remotes:WaitForChild("AchatReussi").OnClientEvent:Connect(function(cle)
	Sons.jouer("Achat")
	notifier("" .. Config.OEUFS[cle].nom .. " dans tes mains ! Clique pour l'ouvrir.", Color3.fromRGB(190, 255, 170))
end)

-- ===== Annonces en haut de l'écran =====
remotes:WaitForChild("Annonce").OnClientEvent:Connect(function(message, rarete)
	local couleur = Config.RARETES[rarete] and Config.RARETES[rarete].couleur or Color3.new(1, 1, 1)
	local bandeau = Instance.new("Frame")
	bandeau.AnchorPoint = Vector2.new(0.5, 0)
	bandeau.Position = UDim2.new(0.5, 0, -0.1, 0)
	bandeau.Size = UDim2.new(0.6, 0, 0.07, 0)
	bandeau.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	bandeau.BackgroundTransparency = 0.15
	bandeau.ZIndex = 60
	bandeau.Parent = ecran
	arrondir(bandeau, 14)
	contour(bandeau, couleur, 3)
	texte(bandeau, message, {
		Size = UDim2.new(0.94, 0, 0.7, 0),
		Position = UDim2.new(0.03, 0, 0.15, 0),
		TextColor3 = couleur,
		ZIndex = 61,
	})
	tween(bandeau, 0.5, { Position = UDim2.new(0.5, 0, 0.04, 0) }, Enum.EasingStyle.Back)
	task.delay(5, function()
		tween(bandeau, 0.4, { Position = UDim2.new(0.5, 0, -0.1, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(bandeau, 0.5)
	end)
end)

-- ===== Boutique d'œufs =====
local boutique = Instance.new("Frame")
boutique.Name = "Boutique"
boutique.AnchorPoint = Vector2.new(0.5, 0.5)
boutique.Position = UDim2.fromScale(0.5, 0.5)
boutique.Size = UDim2.fromScale(0.42, 0.62)
boutique.BackgroundColor3 = Color3.fromRGB(28, 26, 40)
boutique.Visible = false
boutique.ZIndex = 20
boutique.Parent = ecran
arrondir(boutique, 18)
contour(boutique, Color3.fromRGB(255, 210, 90), 3)
local ratio = Instance.new("UIAspectRatioConstraint")
ratio.AspectRatio = 0.95
ratio.Parent = boutique

texte(boutique, "BOUTIQUE D'ŒUFS", {
	Position = UDim2.fromScale(0.05, 0.03),
	Size = UDim2.fromScale(0.75, 0.09),
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 21,
})
local minuterie = texte(boutique, "", {
	Position = UDim2.fromScale(0.05, 0.12),
	Size = UDim2.fromScale(0.9, 0.05),
	TextColor3 = Color3.fromRGB(150, 220, 255),
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 21,
})

local fermer = Instance.new("TextButton")
fermer.AnchorPoint = Vector2.new(1, 0)
fermer.Position = UDim2.fromScale(0.96, 0.03)
fermer.Size = UDim2.fromScale(0.1, 0.1)
fermer.BackgroundColor3 = Color3.fromRGB(230, 70, 70)
fermer.Text = "X"
fermer.Font = POLICE
fermer.TextScaled = true
fermer.TextColor3 = Color3.new(1, 1, 1)
fermer.ZIndex = 21
fermer.Parent = boutique
arrondir(fermer, 10)
fermer.Activated:Connect(function()
	Sons.jouer("FermerMenu")
	boutique.Visible = false
end)

local liste = Instance.new("ScrollingFrame")
liste.Position = UDim2.fromScale(0.05, 0.2)
liste.Size = UDim2.fromScale(0.9, 0.76)
liste.BackgroundTransparency = 1
liste.BorderSizePixel = 0
liste.CanvasSize = UDim2.new()
liste.AutomaticCanvasSize = Enum.AutomaticSize.Y
liste.ScrollBarThickness = 8
liste.ScrollBarImageColor3 = Color3.fromRGB(255, 210, 90)
liste.ZIndex = 21
liste.Parent = boutique
local disposition = Instance.new("UIListLayout")
disposition.Padding = UDim.new(0, 8)
disposition.SortOrder = Enum.SortOrder.LayoutOrder
disposition.Parent = liste

local lignes = {}
for i, cle in Config.LISTE_OEUFS do
	local oeuf = Config.OEUFS[cle]
	local ligne = Instance.new("Frame")
	ligne.LayoutOrder = i
	ligne.Size = UDim2.new(1, -12, 0, 86)
	ligne.BackgroundColor3 = Color3.fromRGB(42, 40, 60)
	ligne.ZIndex = 22
	ligne.Parent = liste
	arrondir(ligne, 12)
	local degrade = Instance.new("UIGradient")
	degrade.Color = ColorSequence.new(oeuf.couleur:Lerp(Color3.new(0, 0, 0), 0.55), Color3.fromRGB(42, 40, 60))
	degrade.Parent = ligne

	local zoneGeode = Instance.new("Frame")
	zoneGeode.Position = UDim2.fromScale(0.03, 0.12)
	zoneGeode.Size = UDim2.fromScale(0.14, 0.76)
	zoneGeode.BackgroundTransparency = 1
	zoneGeode.ZIndex = 23
	zoneGeode.Parent = ligne
	local carreGeode = Instance.new("UIAspectRatioConstraint")
	carreGeode.Parent = zoneGeode
	dessinerGeode(zoneGeode, oeuf.matiere, 23)
	texte(ligne, oeuf.nom, {
		Position = UDim2.fromScale(0.2, 0.1),
		Size = UDim2.fromScale(0.5, 0.42),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 23,
	})
	local stockTexte = texte(ligne, "", {
		Position = UDim2.fromScale(0.2, 0.55),
		Size = UDim2.fromScale(0.5, 0.32),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 23,
	})

	local acheter = Instance.new("TextButton")
	acheter.AnchorPoint = Vector2.new(1, 0.5)
	acheter.Position = UDim2.fromScale(0.97, 0.5)
	acheter.Size = UDim2.fromScale(0.26, 0.62)
	acheter.BackgroundColor3 = Color3.fromRGB(70, 200, 90)
	acheter.Font = POLICE
	acheter.Text = formaterPrix(oeuf.prix)
	acheter.TextScaled = true
	acheter.TextColor3 = Color3.new(1, 1, 1)
	acheter.ZIndex = 23
	acheter.Parent = ligne
	arrondir(acheter, 10)
	contour(acheter, Color3.fromRGB(20, 90, 30), 2)
	acheter.Activated:Connect(function()
		Sons.jouer("Clic")
		remotes.AcheterOeuf:FireServer(cle)
		tween(acheter, 0.08, { Size = UDim2.fromScale(0.24, 0.56) }).Completed:Wait()
		tween(acheter, 0.12, { Size = UDim2.fromScale(0.26, 0.62) }, Enum.EasingStyle.Back)
	end)

	lignes[cle] = { stock = stockTexte, bouton = acheter }
end

local function rafraichirBoutique()
	local maintenant = workspace:GetServerTimeNow()
	local cycle = Config.cycleActuel(maintenant)
	local restant = math.max(0, (cycle + 1) * Config.DUREE_CYCLE - maintenant)
	minuterie.Text = string.format("Nouveau stock dans %d:%02d", math.floor(restant / 60), math.floor(restant % 60))

	local stock = Config.stockDuCycle(cycle)
	local memeCycle = joueur:GetAttribute("CycleBoutique") == cycle
	for cle, ligne in lignes do
		local achats = memeCycle and (joueur:GetAttribute("Achats_" .. cle) or 0) or 0
		local reste = math.max(0, stock[cle] - achats)
		if reste > 0 then
			ligne.stock.Text = "En stock : x" .. reste
			ligne.stock.TextColor3 = Color3.fromRGB(140, 255, 140)
			ligne.bouton.BackgroundColor3 = Color3.fromRGB(70, 200, 90)
			ligne.bouton.AutoButtonColor = true
		else
			ligne.stock.Text = "Rupture de stock"
			ligne.stock.TextColor3 = Color3.fromRGB(255, 110, 110)
			ligne.bouton.BackgroundColor3 = Color3.fromRGB(90, 90, 100)
			ligne.bouton.AutoButtonColor = false
		end
	end
end

local function ouvrirBoutique()
	Sons.jouer("OuvrirMenu")
	rafraichirBoutique()
	boutique.Visible = true
	boutique.Size = UDim2.fromScale(0.3, 0.45)
	tween(boutique, 0.25, { Size = UDim2.fromScale(0.42, 0.62) }, Enum.EasingStyle.Back)
end
remotes:WaitForChild("OuvrirBoutique").OnClientEvent:Connect(ouvrirBoutique)

-- zone dorée devant le stand : on entre dedans, la boutique s'ouvre ; on en sort, elle se ferme
task.spawn(function()
	local stand = workspace:WaitForChild("BoutiqueOeufs", 60)
	local zone = stand and stand:WaitForChild("ZoneBoutique", 30)
	if not zone then
		return
	end
	local dedans = false
	while true do
		task.wait(0.15)
		local personnage = joueur.Character
		local racine = personnage and personnage:FindFirstChild("HumanoidRootPart")
		local estDedans = false
		if racine then
			local relatif = zone.CFrame:PointToObjectSpace(racine.Position)
			-- la zone est un cylindre couché : son axe est X (la hauteur)
			local distance = Vector2.new(relatif.Y, relatif.Z).Magnitude
			estDedans = distance < zone.Size.Y / 2 + 0.5 and relatif.X > -2 and relatif.X < 6
		end
		if estDedans and not dedans then
			ouvrirBoutique()
		elseif dedans and not estDedans and boutique.Visible then
			boutique.Visible = false
		end
		dedans = estDedans
	end
end)

task.spawn(function()
	while true do
		if boutique.Visible then
			rafraichirBoutique()
		end
		task.wait(0.5)
	end
end)

-- ===== Effets spéciaux =====
local function secouerCamera(duree, force)
	local personnage = joueur.Character
	local humanoide = personnage and personnage:FindFirstChildOfClass("Humanoid")
	if not humanoide then
		return
	end
	local fin = os.clock() + duree
	while os.clock() < fin do
		humanoide.CameraOffset = Vector3.new((math.random() - 0.5) * force, (math.random() - 0.5) * force, 0)
		task.wait()
	end
	humanoide.CameraOffset = Vector3.zero
end

local function meteorite(couleur)
	local personnage = joueur.Character
	local racine = personnage and personnage:FindFirstChild("HumanoidRootPart")
	if not racine then
		return
	end
	local cible = racine.Position + racine.CFrame.LookVector * 22 - Vector3.new(0, 2.5, 0)
	local depart = cible + Vector3.new(70, 200, -50)

	local roche = Instance.new("Part")
	roche.Shape = Enum.PartType.Ball
	roche.Size = Vector3.new(7, 7, 7)
	roche.Material = Enum.Material.Neon
	roche.Color = Color3.fromRGB(255, 140, 40)
	roche.Anchored = true
	roche.CanCollide = false
	roche.Position = depart
	roche.Parent = workspace
	local feu = Instance.new("Fire")
	feu.Size = 18
	feu.Heat = 25
	feu.Color = couleur
	feu.Parent = roche
	local lumiere = Instance.new("PointLight")
	lumiere.Color = Color3.fromRGB(255, 160, 60)
	lumiere.Range = 60
	lumiere.Brightness = 5
	lumiere.Parent = roche

	Sons.jouer("Meteorite")
	local chute = tween(roche, 1.8, { Position = cible }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	chute.Completed:Wait()

	Sons.jouer("Impact", 0.7)
	local explosion = Instance.new("Explosion")
	explosion.Position = cible
	explosion.BlastPressure = 0
	explosion.BlastRadius = 0
	explosion.DestroyJointRadiusPercent = 0
	explosion.Parent = workspace

	roche.Material = Enum.Material.Basalt
	roche.Color = Color3.fromRGB(50, 40, 40)
	feu.Size = 8
	Debris:AddItem(roche, 6)
	task.spawn(secouerCamera, 0.8, 2.5)
end

-- ===== Animation d'ouverture d'un œuf =====
local function animerOuverture(nomPet, rarete, cleOeuf)
	local infos = Config.RARETES[rarete]
	local ordre = infos.ordre
	local couleur = infos.couleur
	local couleurOeuf = Config.OEUFS[cleOeuf] and Config.OEUFS[cleOeuf].couleur or Color3.new(1, 1, 1)
	boutique.Visible = false

	-- Changements du ciel pour les très gros tirages
	local effet = Instance.new("ColorCorrectionEffect")
	effet.Parent = Lighting
	local heureAvant = Lighting.ClockTime
	if ordre >= 6 then
		tween(effet, 1, { TintColor = Color3.fromRGB(255, 120, 120), Contrast = 0.2 })
	end
	if ordre >= 8 then
		tween(Lighting, 1.2, { ClockTime = 0 })
	end
	if ordre >= 7 then
		meteorite(couleur)
	end

	local fond = Instance.new("Frame")
	fond.Size = UDim2.fromScale(1, 1)
	fond.BackgroundColor3 = Color3.new(0, 0, 0)
	fond.BackgroundTransparency = 1
	fond.ZIndex = 30
	fond.Parent = ecran
	tween(fond, 0.4, { BackgroundTransparency = 0.45 })

	local oeuf = Instance.new("Frame")
	oeuf.AnchorPoint = Vector2.new(0.5, 0.5)
	oeuf.Position = UDim2.fromScale(0.5, 0.5)
	oeuf.Size = UDim2.fromScale(0.22, 0.32)
	oeuf.BackgroundTransparency = 1
	oeuf.ZIndex = 31
	oeuf.Parent = ecran
	local carre = Instance.new("UIAspectRatioConstraint")
	carre.Parent = oeuf
	dessinerGeode(oeuf, cleOeuf, 31)

	-- L'œuf tremble de plus en plus fort selon la rareté
	local secousses = 4 + ordre * 2
	for i = 1, secousses do
		local angle = (i % 2 == 0 and 1 or -1) * (6 + ordre * 2 + i)
		if i % 2 == 0 then
			Sons.jouer("Secousse", 0.9 + i * 0.03)
		end
		tween(oeuf, 0.07, { Rotation = angle }).Completed:Wait()
		if i == secousses - 2 and ordre >= 4 then
			task.spawn(secouerCamera, 0.5, 0.6 + ordre * 0.2)
		end
	end
	oeuf.Rotation = 0

	Sons.jouer("Craquement")
	task.delay(0.15, function()
		Sons.jouer("Revelation", 0.85 + ordre * 0.02)
	end)
	-- Flash à la couleur de la rareté
	local flash = Instance.new("Frame")
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = ordre >= 3 and couleur or Color3.new(1, 1, 1)
	flash.ZIndex = 32
	flash.Parent = ecran
	tween(flash, 0.8, { BackgroundTransparency = 1 })
	Debris:AddItem(flash, 1)
	oeuf:Destroy()

	-- Rayons qui tournent derrière le pet (Rare et plus)
	local rayons
	if ordre >= 3 then
		rayons = texte(ecran, "✦", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.45),
			Size = UDim2.fromScale(0.5, 0.6),
			TextColor3 = couleur,
			TextTransparency = 0.3,
			ZIndex = 31,
		})
		TweenService:Create(rayons, TweenInfo.new(4, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 }):Play()
	end

	-- le vrai pet en 3D qui apparaît et tourne sur lui-même
	local vuePet = Instance.new("ViewportFrame")
	vuePet.AnchorPoint = Vector2.new(0.5, 0.5)
	vuePet.Position = UDim2.fromScale(0.5, 0.4)
	vuePet.Size = UDim2.fromScale(0, 0)
	vuePet.BackgroundTransparency = 1
	vuePet.ZIndex = 33
	vuePet.Ambient = Color3.fromRGB(175, 175, 185)
	vuePet.LightColor = Color3.fromRGB(255, 250, 240)
	vuePet.LightDirection = Vector3.new(-1, -1.5, -1)
	vuePet.Parent = ecran
	ui_carre(vuePet)
	local infosPet = Config.PETS_PAR_NOM[nomPet]
	local modelePet = ModelesPets.creer(infosPet and infosPet.couleur or couleur, 1, infosPet and infosPet.forme or "chat")
	modelePet.Parent = vuePet
	local cameraPet = Instance.new("Camera")
	cameraPet.FieldOfView = 40
	cameraPet.CFrame = CFrame.lookAt(Vector3.new(0, 3.6, -10), Vector3.new(0, 2.6, 0))
	cameraPet.Parent = vuePet
	vuePet.CurrentCamera = cameraPet
	tween(vuePet, 0.5, { Size = UDim2.fromScale(0.4, 0.4) }, Enum.EasingStyle.Back)
	local angle = -0.6
	local rotation = RunService.RenderStepped:Connect(function(dt)
		-- il se balance doucement de gauche à droite, toujours de face, et respire
		angle += dt * 1.6
		ModelesPets.animer(modelePet, CFrame.Angles(0, math.sin(angle) * 0.7, 0), os.clock(), 0, 0)
	end)
	-- la taille du pet (Mini, Géant, Titan...) s'affiche en grand si elle est spéciale
	if infosPet and infosPet.nomTaille ~= "" then
		local grosse = infosPet.taille >= 1.8
		local texteTaille = texte(ecran, string.upper(infosPet.nomTaille), {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.2),
			Size = UDim2.fromScale(0, 0),
			TextColor3 = grosse and Color3.fromRGB(255, 120, 60) or Color3.fromRGB(180, 220, 255),
			ZIndex = 34,
		})
		tween(texteTaille, 0.5, { Size = UDim2.fromScale(grosse and 0.4 or 0.25, grosse and 0.1 or 0.07) }, Enum.EasingStyle.Back)
		if grosse then
			task.spawn(secouerCamera, 0.6, infosPet.taille)
		end
		task.delay(1.8 + ordre * 0.35, function()
			tween(texteTaille, 0.3, { TextTransparency = 1 })
			Debris:AddItem(texteTaille, 0.4)
		end)
	end

	local nom = texte(ecran, nomPet, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.64),
		Size = UDim2.fromScale(0, 0),
		ZIndex = 33,
	})
	local etiquette = texte(ecran, string.upper(rarete), {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.72),
		Size = UDim2.fromScale(0, 0),
		TextColor3 = couleur,
		ZIndex = 33,
	})
	tween(nom, 0.45, { Size = UDim2.fromScale(0.5, 0.09) }, Enum.EasingStyle.Back)
	tween(etiquette, 0.45, { Size = UDim2.fromScale(0.3, 0.055) }, Enum.EasingStyle.Back)

	task.wait(1.8 + ordre * 0.35)

	for _, objet in { nom, etiquette, rayons } do
		if objet then
			tween(objet, 0.3, { TextTransparency = 1 })
			Debris:AddItem(objet, 0.4)
		end
	end
	tween(vuePet, 0.3, { Size = UDim2.fromScale(0, 0) })
	task.delay(0.35, function()
		rotation:Disconnect()
		vuePet:Destroy()
	end)
	tween(fond, 0.4, { BackgroundTransparency = 1 })
	Debris:AddItem(fond, 0.5)
	tween(effet, 0.8, { TintColor = Color3.new(1, 1, 1), Contrast = 0 })
	Debris:AddItem(effet, 1)
	if ordre >= 8 then
		tween(Lighting, 1.5, { ClockTime = heureAvant })
	end
	task.wait(0.4)
end

-- Les ouvertures passent une par une, même si on achète vite
local file = {}
local enCours = false
remotes:WaitForChild("OeufOuvert").OnClientEvent:Connect(function(nomPet, rarete, cleOeuf)
	table.insert(file, { nomPet, rarete, cleOeuf })
	if enCours then
		return
	end
	enCours = true
	while #file > 0 do
		local suivant = table.remove(file, 1)
		animerOuverture(suivant[1], suivant[2], suivant[3])
	end
	enCours = false
end)

-- ===== Messages dans le chat =====
local TextChatService = game:GetService("TextChatService")
remotes:WaitForChild("MessageChat").OnClientEvent:Connect(function(message, important)
	local canaux = TextChatService:FindFirstChild("TextChannels")
	local general = canaux and canaux:FindFirstChild("RBXGeneral")
	if general then
		local couleur = important and "#B48CFF" or "#FFD84A"
		general:DisplaySystemMessage('<font color="' .. couleur .. '"><b>' .. message .. "</b></font>")
	end
end)

-- ===== HUD =====
local function ui(classe, parent, props)
	local objet = Instance.new(classe)
	if objet:IsA("GuiObject") then
		objet.BorderSizePixel = 0
	end
	for cle, valeur in props or {} do
		objet[cle] = valeur
	end
	objet.Parent = parent
	return objet
end

local function rond(objet)
	ui("UICorner", objet, { CornerRadius = UDim.new(1, 0) })
end

local function degrade(objet, haut, bas, rotation)
	return ui("UIGradient", objet, { Color = ColorSequence.new(haut, bas), Rotation = rotation or 90 })
end

-- ----- Icônes dessinées -----
local function iconeBoutique(parent)
	local couleurs = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 120, 120) }
	for i = 0, 4 do
		local bande = ui("Frame", parent, { Position = UDim2.fromScale(0.1 + i * 0.16, 0.12), Size = UDim2.fromScale(0.16, 0.32),
			BackgroundColor3 = couleurs[i % 2 + 1] })
		ui("UICorner", bande, { CornerRadius = UDim.new(0, 3) })
		local feston = ui("Frame", parent, { Position = UDim2.fromScale(0.1 + i * 0.16, 0.36), Size = UDim2.fromScale(0.16, 0.16),
			BackgroundColor3 = couleurs[i % 2 + 1] })
		rond(feston)
	end
	local comptoir = ui("Frame", parent, { Position = UDim2.fromScale(0.16, 0.55), Size = UDim2.fromScale(0.68, 0.33),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255) })
	ui("UICorner", comptoir, { CornerRadius = UDim.new(0, 4) })
	local porte = ui("Frame", comptoir, { Position = UDim2.fromScale(0.38, 0.3), Size = UDim2.fromScale(0.24, 0.7),
		BackgroundColor3 = Color3.fromRGB(200, 60, 60) })
	ui("UICorner", porte, { CornerRadius = UDim.new(0, 3) })
end

local function iconeMaison(parent)
	local toit = ui("Frame", parent, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromScale(0.52, 0.52), Rotation = 45, BackgroundColor3 = Color3.fromRGB(255, 255, 255) })
	ui("UICorner", toit, { CornerRadius = UDim.new(0, 4) })
	local murs = ui("Frame", parent, { Position = UDim2.fromScale(0.2, 0.45), Size = UDim2.fromScale(0.6, 0.42),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255) })
	ui("UICorner", murs, { CornerRadius = UDim.new(0, 4) })
	local porte = ui("Frame", murs, { Position = UDim2.fromScale(0.38, 0.35), Size = UDim2.fromScale(0.26, 0.65),
		BackgroundColor3 = Color3.fromRGB(40, 110, 200) })
	ui("UICorner", porte, { CornerRadius = UDim.new(0, 3) })
end

local function iconeSac(parent)
	local anse = ui("Frame", parent, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.1),
		Size = UDim2.fromScale(0.4, 0.34), BackgroundTransparency = 1 })
	rond(anse)
	ui("UIStroke", anse, { Color = Color3.new(1, 1, 1), Thickness = 4 })
	local sac = ui("Frame", parent, { Position = UDim2.fromScale(0.16, 0.3), Size = UDim2.fromScale(0.68, 0.6),
		BackgroundColor3 = Color3.new(1, 1, 1) })
	ui("UICorner", sac, { CornerRadius = UDim.new(0.3, 0) })
	local poche = ui("Frame", sac, { Position = UDim2.fromScale(0.2, 0.45), Size = UDim2.fromScale(0.6, 0.38),
		BackgroundColor3 = Color3.fromRGB(150, 95, 230) })
	ui("UICorner", poche, { CornerRadius = UDim.new(0.3, 0) })
end

-- ----- Boutons à gauche -----
local barre = ui("Frame", ecran, { Name = "Boutons", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0),
	Size = UDim2.fromOffset(104, 4 * 104 + 3 * 12), BackgroundTransparency = 1, ZIndex = 20 })
ui("UIListLayout", barre, { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder })


local function boutonHUD(ordre, nom, couleur, dessiner, action)
	local bouton = ui("TextButton", barre, { LayoutOrder = ordre, Size = UDim2.fromOffset(104, 104), BackgroundColor3 = Color3.new(1, 1, 1),
		Text = "", AutoButtonColor = false, ZIndex = 20 })
	ui("UICorner", bouton, { CornerRadius = UDim.new(0.28, 0) })
	degrade(bouton, couleur:Lerp(Color3.new(1, 1, 1), 0.25), couleur:Lerp(Color3.new(0, 0, 0), 0.25))
	ui("UIStroke", bouton, { Color = couleur:Lerp(Color3.new(0, 0, 0), 0.55), Thickness = 3 })
	-- reflet en haut
	local reflet = ui("Frame", bouton, { Position = UDim2.fromScale(0.08, 0.05), Size = UDim2.fromScale(0.84, 0.3),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.82 })
	ui("UICorner", reflet, { CornerRadius = UDim.new(0.5, 0) })
	local zone = ui("Frame", bouton, { Position = UDim2.fromScale(0.18, 0.08), Size = UDim2.fromScale(0.64, 0.64), BackgroundTransparency = 1 })
	dessiner(zone)
	local etiquette = texte(bouton, nom, { Position = UDim2.fromScale(0, 0.7), Size = UDim2.fromScale(1, 0.26) })
	etiquette.UIStroke.Color = couleur:Lerp(Color3.new(0, 0, 0), 0.6)

	local echelle = ui("UIScale", bouton)
	bouton.MouseEnter:Connect(function()
		tween(echelle, 0.12, { Scale = 1.08 })
	end)
	bouton.MouseLeave:Connect(function()
		tween(echelle, 0.12, { Scale = 1 })
	end)
	bouton.Activated:Connect(function()
		Sons.jouer("Clic")
		tween(echelle, 0.06, { Scale = 0.9 }).Completed:Wait()
		tween(echelle, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
		action()
	end)
	return bouton
end

local function iconeCadeau(parent)
	local boite = ui("Frame", parent, { Position = UDim2.fromScale(0.12, 0.38), Size = UDim2.fromScale(0.76, 0.56), BackgroundColor3 = Color3.new(1, 1, 1) })
	ui("UICorner", boite, { CornerRadius = UDim.new(0.15, 0) })
	local couvercle = ui("Frame", parent, { Position = UDim2.fromScale(0.05, 0.24), Size = UDim2.fromScale(0.9, 0.2), BackgroundColor3 = Color3.new(1, 1, 1) })
	ui("UICorner", couvercle, { CornerRadius = UDim.new(0.3, 0) })
	ui("Frame", parent, { Position = UDim2.fromScale(0.43, 0.24), Size = UDim2.fromScale(0.14, 0.7), BackgroundColor3 = Color3.fromRGB(240, 80, 90), ZIndex = 3 })
	for _, x in { 0.2, 0.52 } do
		local noeud = ui("Frame", parent, { Position = UDim2.fromScale(x, 0.02), Size = UDim2.fromScale(0.28, 0.26), BackgroundTransparency = 1 })
		rond(noeud)
		ui("UIStroke", noeud, { Color = Color3.new(1, 1, 1), Thickness = 3 })
	end
end

local function teleporter(cible)
	local personnage = joueur.Character
	if personnage and cible then
		Sons.jouer("Teleport")
		personnage:PivotTo(cible.CFrame + Vector3.new(0, 4, 0))
	end
end

-- ----- Argent en bas de l'écran -----
local barreArgent = ui("Frame", ecran, { Name = "Argent", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.975),
	Size = UDim2.fromScale(0.2, 0.065), BackgroundColor3 = Color3.new(1, 1, 1) })
ui("UICorner", barreArgent, { CornerRadius = UDim.new(1, 0) })
degrade(barreArgent, Color3.fromRGB(60, 52, 90), Color3.fromRGB(30, 26, 48))
ui("UIStroke", barreArgent, { Color = Color3.fromRGB(255, 205, 70), Thickness = 3 })
local piece = ui("Frame", barreArgent, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(-0.04, 0.5),
	Size = UDim2.fromScale(1.35, 1.35), BackgroundColor3 = Color3.new(1, 1, 1) })
ui("UIAspectRatioConstraint", piece, { AspectRatio = 1 })
rond(piece)
degrade(piece, Color3.fromRGB(255, 240, 150), Color3.fromRGB(220, 140, 20), 45)
ui("UIStroke", piece, { Color = Color3.fromRGB(150, 90, 10), Thickness = 3 })
local centrePiece = ui("Frame", piece, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.66, 0.66), BackgroundColor3 = Color3.new(1, 1, 1) })
rond(centrePiece)
degrade(centrePiece, Color3.fromRGB(230, 160, 30), Color3.fromRGB(255, 230, 120), 45)
texte(centrePiece, "$", { Size = UDim2.fromScale(1, 1), TextColor3 = Color3.fromRGB(255, 250, 220) })
local montant = texte(barreArgent, "0", { Position = UDim2.fromScale(0.28, 0.12), Size = UDim2.fromScale(0.66, 0.76),
	TextXAlignment = Enum.TextXAlignment.Left })

local function formaterArgent(n)
	local suffixes = { "", "K", "M", "B", "T", "Qa", "Qi" }
	local i = 1
	while n >= 1000 and i < #suffixes do
		n /= 1000
		i += 1
	end
	if i == 1 then
		return tostring(math.floor(n))
	end
	return string.format("%.2f%s", n, suffixes[i])
end

task.spawn(function()
	local argent = joueur:WaitForChild("leaderstats"):WaitForChild("Argent")
	local echelle = ui("UIScale", barreArgent)
	local avant = argent.Value
	montant.Text = formaterArgent(argent.Value)
	argent.Changed:Connect(function(valeur)
		montant.Text = formaterArgent(valeur)
		if valeur > avant then
			echelle.Scale = 1.06
			tween(echelle, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		end
		avant = valeur
	end)
end)

-- ----- Sac à dos des pets -----
local sac = ui("Frame", ecran, { Name = "Sac", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48),
	Size = UDim2.fromScale(0.55, 0.65), BackgroundColor3 = Color3.new(1, 1, 1), Visible = false, ZIndex = 20 })
ui("UICorner", sac, { CornerRadius = UDim.new(0, 20) })
degrade(sac, Color3.fromRGB(46, 40, 72), Color3.fromRGB(24, 20, 38))
ui("UIStroke", sac, { Color = Color3.fromRGB(160, 110, 255), Thickness = 3 })
ui("UIAspectRatioConstraint", sac, { AspectRatio = 1.45 })

local enteteSac = ui("Frame", sac, { Size = UDim2.fromScale(1, 0.13), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 21 })
ui("UICorner", enteteSac, { CornerRadius = UDim.new(0, 20) })
degrade(enteteSac, Color3.fromRGB(170, 110, 255), Color3.fromRGB(110, 60, 200))
local titreSac = texte(enteteSac, "SAC À DOS", { Position = UDim2.fromScale(0.04, 0.15), Size = UDim2.fromScale(0.5, 0.7),
	TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 22 })
local compteSac = texte(enteteSac, "", { Position = UDim2.fromScale(0.5, 0.25), Size = UDim2.fromScale(0.36, 0.5),
	TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 22, TextColor3 = Color3.fromRGB(230, 220, 255) })
local fermerSac = ui("TextButton", enteteSac, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.98, 0.5),
	Size = UDim2.fromScale(0.07, 0.75), BackgroundColor3 = Color3.fromRGB(235, 75, 75), Text = "X", Font = POLICE, TextScaled = true,
	TextColor3 = Color3.new(1, 1, 1), ZIndex = 22 })
ui("UIAspectRatioConstraint", fermerSac, { AspectRatio = 1 })
ui("UICorner", fermerSac, { CornerRadius = UDim.new(0.3, 0) })
ui("UIStroke", fermerSac, { Color = Color3.fromRGB(120, 20, 20), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
fermerSac.Activated:Connect(function()
	Sons.jouer("FermerMenu")
	sac.Visible = false
end)

-- géodes trouvées en fouillant
local rangeeGeodes = ui("Frame", sac, { Position = UDim2.fromScale(0.03, 0.155), Size = UDim2.fromScale(0.94, 0.14),
	BackgroundColor3 = Color3.fromRGB(20, 17, 32), BackgroundTransparency = 0.3, ZIndex = 21 })
ui("UICorner", rangeeGeodes, { CornerRadius = UDim.new(0, 12) })
ui("UIListLayout", rangeeGeodes, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0.015, 0),
	VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder })
ui("UIPadding", rangeeGeodes, { PaddingLeft = UDim.new(0.015, 0) })
local aucuneGeode = texte(rangeeGeodes, "Tes pets trouvent parfois des œufs en fouillant : ils apparaîtront ici !", {
	Size = UDim2.fromScale(0.95, 0.45), ZIndex = 22, TextColor3 = Color3.fromRGB(190, 180, 220) })

local grille = ui("ScrollingFrame", sac, { Position = UDim2.fromScale(0.03, 0.31), Size = UDim2.fromScale(0.94, 0.66),
	BackgroundTransparency = 1, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 8,
	ScrollBarImageColor3 = Color3.fromRGB(170, 120, 255), ZIndex = 21 })
ui("UIGridLayout", grille, { CellSize = UDim2.new(0.235, 0, 0, 150), CellPadding = UDim2.new(0.018, 0, 0, 12),
	SortOrder = Enum.SortOrder.LayoutOrder })
ui("UIPadding", grille, { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 10) })
local vide = texte(sac, "Ton sac est vide… Va à la boutique d'œufs pour obtenir ton premier pet !", { Position = UDim2.fromScale(0.1, 0.45),
	Size = UDim2.fromScale(0.8, 0.07), ZIndex = 21, TextColor3 = Color3.fromRGB(200, 190, 230) })

local function carte(nomPet, nombre)
	local infos = Config.PETS_PAR_NOM[nomPet]
	local rarete = infos and infos.rarete or "Commun"
	local donneesRarete = Config.RARETES[rarete]
	local couleur = donneesRarete.couleur

	local fond = ui("Frame", grille, { LayoutOrder = -donneesRarete.ordre * 1000, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 22 })
	ui("UICorner", fond, { CornerRadius = UDim.new(0, 14) })
	degrade(fond, couleur:Lerp(Color3.fromRGB(30, 26, 48), 0.45), Color3.fromRGB(30, 26, 48))
	ui("UIStroke", fond, { Color = couleur, Thickness = 2.5 })

	-- portrait provisoire (remplacé plus tard par une image du pet)
	local portrait = ui("Frame", fond, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.07),
		Size = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 23 })
	ui("UIAspectRatioConstraint", portrait, { AspectRatio = 1 })
	rond(portrait)
	degrade(portrait, couleur:Lerp(Color3.new(1, 1, 1), 0.4), couleur:Lerp(Color3.new(0, 0, 0), 0.2), 45)
	texte(portrait, string.sub(nomPet, 1, 1), { Size = UDim2.fromScale(1, 1), ZIndex = 24 })

	texte(fond, nomPet, { Position = UDim2.fromScale(0.05, 0.58), Size = UDim2.fromScale(0.9, 0.17), ZIndex = 23 })
	texte(fond, rarete, { Position = UDim2.fromScale(0.05, 0.76), Size = UDim2.fromScale(0.9, 0.13), TextColor3 = couleur, ZIndex = 23 })
	local quantite = ui("Frame", fond, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(0.96, 0.04),
		Size = UDim2.fromScale(0.3, 0.16), BackgroundColor3 = Color3.fromRGB(20, 18, 30), ZIndex = 24 })
	ui("UICorner", quantite, { CornerRadius = UDim.new(1, 0) })
	texte(quantite, "x" .. nombre, { Size = UDim2.fromScale(1, 1), ZIndex = 25 })
end

local function rafraichirSac()
	for _, enfant in grille:GetChildren() do
		if enfant:IsA("Frame") then
			enfant:Destroy()
		end
	end
	local inventaire = joueur:FindFirstChild("Inventaire")
	local total = 0
	if inventaire then
		for _, compteur in inventaire:GetChildren() do
			if compteur.Value > 0 then
				carte(compteur.Name, compteur.Value)
				total += compteur.Value
			end
		end
	end
	compteSac.Text = total .. " pets"
	vide.Visible = total == 0

	-- géodes
	for _, enfant in rangeeGeodes:GetChildren() do
		if enfant:IsA("Frame") then
			enfant:Destroy()
		end
	end
	local geodes = joueur:FindFirstChild("Geodes")
	local nombreGeodes = 0
	for ordre, cle in Config.LISTE_OEUFS do
		local compteur = geodes and geodes:FindFirstChild(cle)
		if compteur and compteur.Value > 0 then
			nombreGeodes += compteur.Value
			local geode = Config.OEUFS[cle]
			local puce = ui("Frame", rangeeGeodes, { LayoutOrder = ordre, Size = UDim2.fromScale(0.19, 0.82),
				BackgroundColor3 = Color3.fromRGB(45, 40, 70), ZIndex = 22 })
			ui("UICorner", puce, { CornerRadius = UDim.new(0, 10) })
			ui("UIStroke", puce, { Color = geode.couleur, Thickness = 2 })
			local zone = ui("Frame", puce, { Position = UDim2.fromScale(0.03, 0.08), Size = UDim2.fromScale(0.3, 0.84), BackgroundTransparency = 1, ZIndex = 23 })
			ui("UIAspectRatioConstraint", zone)
			dessinerGeode(zone, geode.matiere, 23)
			texte(puce, "x" .. compteur.Value, { Position = UDim2.fromScale(0.33, 0.1), Size = UDim2.fromScale(0.25, 0.8), ZIndex = 23 })
			local ouvrir = ui("TextButton", puce, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.96, 0.5),
				Size = UDim2.fromScale(0.38, 0.62), BackgroundColor3 = Color3.fromRGB(70, 200, 90), Text = "Ouvrir", Font = POLICE,
				TextScaled = true, TextColor3 = Color3.new(1, 1, 1), ZIndex = 23 })
			ui("UICorner", ouvrir, { CornerRadius = UDim.new(0.3, 0) })
			ouvrir.Activated:Connect(function()
				remotes.OuvrirGeode:FireServer(cle)
				sac.Visible = false
			end)
		end
	end
	aucuneGeode.Visible = nombreGeodes == 0
end

task.spawn(function()
	local inventaire = joueur:WaitForChild("Inventaire")
	local function surveiller(compteur)
		compteur.Changed:Connect(function()
			if sac.Visible then
				rafraichirSac()
			end
		end)
	end
	for _, compteur in inventaire:GetChildren() do
		surveiller(compteur)
	end
	inventaire.ChildAdded:Connect(function(compteur)
		surveiller(compteur)
		if sac.Visible then
			rafraichirSac()
		end
	end)
	local geodes = joueur:WaitForChild("Geodes")
	for _, compteur in geodes:GetChildren() do
		surveiller(compteur)
	end
	geodes.ChildAdded:Connect(function(compteur)
		surveiller(compteur)
		notifier("Tes pets ont trouvé : " .. (Config.OEUFS[compteur.Name] and Config.OEUFS[compteur.Name].nom or "œuf") .. " ! Ouvre ton sac.")
		if sac.Visible then
			rafraichirSac()
		end
	end)
end)

local function ouvrirSac()
	if sac.Visible then
		sac.Visible = false
		return
	end
	boutique.Visible = false
	Sons.jouer("OuvrirMenu")
	rafraichirSac()
	sac.Visible = true
	local echelle = sac:FindFirstChildOfClass("UIScale") or ui("UIScale", sac)
	echelle.Scale = 0.85
	tween(echelle, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
end

boutonHUD(1, "Boutique", Color3.fromRGB(240, 90, 90), iconeBoutique, function()
	local stand = workspace:FindFirstChild("BoutiqueOeufs")
	teleporter(stand and stand:FindFirstChild("Arrivee"))
end)
boutonHUD(2, "Ma base", Color3.fromRGB(70, 160, 240), iconeMaison, function()
	local nomBase = joueur:GetAttribute("Base")
	local dossierCarte = workspace:FindFirstChild("Carte")
	local base = nomBase and dossierCarte and dossierCarte:FindFirstChild(nomBase)
	teleporter(base and base:FindFirstChild("Arrivee"))
end)
boutonHUD(3, "Sac", Color3.fromRGB(150, 95, 230), iconeSac, ouvrirSac)
local boutonCadeau = boutonHUD(4, "Cadeau", Color3.fromRGB(240, 90, 110), iconeCadeau, function()
	joueur:SetAttribute("OuvrirCadeau", os.clock())
end)
-- pastille rouge quand le cadeau du jour est prêt
local pastilleCadeau = ui("Frame", boutonCadeau, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.92, 0.08), Size = UDim2.fromScale(0.28, 0.28),
	BackgroundColor3 = Color3.fromRGB(255, 50, 60), ZIndex = 10, Visible = false })
rond(pastilleCadeau)
ui("UIStroke", pastilleCadeau, { Color = Color3.new(1, 1, 1), Thickness = 2 })
task.spawn(function()
	while true do
		local dernier = joueur:GetAttribute("CadeauDernier") or 0
		pastilleCadeau.Visible = joueur:GetAttribute("CadeauDernier") ~= nil and workspace:GetServerTimeNow() - dernier >= Config.CADEAU_DELAI
		task.wait(2)
	end
end)

-- ===== Grand affichage du nouveau stock =====
remotes:WaitForChild("NouveauStock").OnClientEvent:Connect(function()
	Sons.jouer("NouveauStock")
	local panneau = ui("Frame", ecran, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3),
		Size = UDim2.fromScale(0.36, 0.11), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 40 })
	ui("UIAspectRatioConstraint", panneau, { AspectRatio = 4.5 })
	ui("UICorner", panneau, { CornerRadius = UDim.new(0.25, 0) })
	degrade(panneau, Color3.fromRGB(60, 45, 100), Color3.fromRGB(26, 20, 44))
	ui("UIStroke", panneau, { Color = Color3.fromRGB(190, 140, 255), Thickness = 3 })
	local echelle = ui("UIScale", panneau, { Scale = 0 })
	texte(panneau, "NOUVEAU STOCK !", { Position = UDim2.fromScale(0.05, 0.15), Size = UDim2.fromScale(0.9, 0.7),
		ZIndex = 41, TextColor3 = Color3.fromRGB(255, 225, 120) })
	tween(echelle, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(3, function()
		tween(echelle, 0.3, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		Debris:AddItem(panneau, 0.4)
	end)
end)

-- ===== Barre d'objets maison (remplace celle de Roblox) =====
-- Les géodes achetées ou trouvées apparaissent ici. Clique (ou touche 1 à 7) pour la prendre en main,
-- puis clique dans le monde pour l'ouvrir.
local StarterGui = game:GetService("StarterGui")
task.spawn(function()
	for _ = 1, 10 do
		if pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		end) then
			break
		end
		task.wait(1)
	end
end)

local barreObjets = ui("Frame", ecran, { Name = "BarreObjets", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.895),
	Size = UDim2.fromScale(0.5, 0.085), BackgroundTransparency = 1 })
ui("UIListLayout", barreObjets, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
	VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder })

local function outilsDuJoueur()
	local liste = {}
	for _, endroit in { joueur:FindFirstChildOfClass("Backpack"), joueur.Character } do
		if endroit then
			for _, outil in endroit:GetChildren() do
				if outil:IsA("Tool") and outil:GetAttribute("Geode") then
					table.insert(liste, outil)
				end
			end
		end
	end
	table.sort(liste, function(a, b)
		return (table.find(Config.LISTE_OEUFS, a:GetAttribute("Geode")) or 99) < (table.find(Config.LISTE_OEUFS, b:GetAttribute("Geode")) or 99)
	end)
	return liste
end

local function prendreOuRanger(outil)
	local personnage = joueur.Character
	local humanoide = personnage and personnage:FindFirstChildOfClass("Humanoid")
	if not humanoide or not outil then
		return
	end
	Sons.jouer("Clic")
	if outil.Parent == personnage then
		humanoide:UnequipTools()
	else
		humanoide:EquipTool(outil)
	end
end

local function rafraichirBarre()
	for _, enfant in barreObjets:GetChildren() do
		if enfant:IsA("GuiObject") then
			enfant:Destroy()
		end
	end
	for numero, outil in outilsDuJoueur() do
		local cle = outil:GetAttribute("Geode")
		local geode = Config.OEUFS[cle]
		local enMain = outil.Parent == joueur.Character
		local case = ui("TextButton", barreObjets, { LayoutOrder = numero, Size = UDim2.fromScale(0.13, 1), Text = "", AutoButtonColor = false,
			BackgroundColor3 = enMain and Color3.fromRGB(70, 60, 110) or Color3.fromRGB(32, 28, 48), BackgroundTransparency = 0.1 })
		ui("UIAspectRatioConstraint", case, { AspectRatio = 1 })
		ui("UICorner", case, { CornerRadius = UDim.new(0.2, 0) })
		ui("UIStroke", case, { Color = enMain and Color3.new(1, 1, 1) or geode.couleur, Thickness = enMain and 4 or 2.5,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
		local zone = ui("Frame", case, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.7, 0.7),
			BackgroundTransparency = 1 })
		dessinerGeode(zone, geode.matiere, 2)
		local nombre = string.match(outil.Name, "x(%d+)$") or "1"
		texte(case, "x" .. nombre, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(0.95, 0.98), Size = UDim2.fromScale(0.6, 0.32),
			TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 5 })
		texte(case, tostring(numero), { Position = UDim2.fromScale(0.08, 0.04), Size = UDim2.fromScale(0.3, 0.26),
			TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(200, 200, 210), ZIndex = 5 })
		case.Activated:Connect(function()
			prendreOuRanger(outil)
		end)
	end
end

local function surveillerEndroit(endroit)
	if not endroit then
		return
	end
	endroit.ChildAdded:Connect(function()
		task.defer(rafraichirBarre)
	end)
	endroit.ChildRemoved:Connect(function()
		task.defer(rafraichirBarre)
	end)
	for _, outil in endroit:GetChildren() do
		if outil:IsA("Tool") then
			outil:GetPropertyChangedSignal("Name"):Connect(rafraichirBarre)
		end
	end
	endroit.ChildAdded:Connect(function(outil)
		if outil:IsA("Tool") then
			outil:GetPropertyChangedSignal("Name"):Connect(rafraichirBarre)
		end
	end)
end
surveillerEndroit(joueur:WaitForChild("Backpack"))
joueur.ChildAdded:Connect(function(enfant)
	if enfant:IsA("Backpack") then
		surveillerEndroit(enfant)
		rafraichirBarre()
	end
end)
if joueur.Character then
	surveillerEndroit(joueur.Character)
end
joueur.CharacterAdded:Connect(function(personnage)
	surveillerEndroit(personnage)
	task.wait(0.6)
	rafraichirBarre()
end)
rafraichirBarre()

local TOUCHES = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.Six, Enum.KeyCode.Seven }
game:GetService("UserInputService").InputBegan:Connect(function(entree, traite)
	if traite then
		return
	end
	local numero = table.find(TOUCHES, entree.KeyCode)
	if numero then
		prendreOuRanger(outilsDuJoueur()[numero])
	end
end)

-- ===== Sprint : touche Maj ou bouton =====
local UserInputService = game:GetService("UserInputService")
local VITESSE_NORMALE, VITESSE_SPRINT = 16, 30
local BONUS_ROUTE = 1.7 -- on va 1,7 fois plus vite sur la route qui relie les bases
local enSprint = false
local surRoute = false

local function vitesseVoulue()
	return (enSprint and VITESSE_SPRINT or VITESSE_NORMALE) * (surRoute and BONUS_ROUTE or 1)
end

local boutonSprint = ui("TextButton", ecran, { Name = "Sprint", AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(0.985, 0.975),
	Size = UDim2.fromScale(0.07, 0.07), BackgroundColor3 = Color3.new(1, 1, 1), Text = "", AutoButtonColor = false })
ui("UIAspectRatioConstraint", boutonSprint, { AspectRatio = 1 })
ui("UICorner", boutonSprint, { CornerRadius = UDim.new(1, 0) })
local degradeSprint = degrade(boutonSprint, Color3.fromRGB(255, 190, 70), Color3.fromRGB(220, 120, 30))
local traitSprint = ui("UIStroke", boutonSprint, { Color = Color3.fromRGB(120, 60, 10), Thickness = 3 })
texte(boutonSprint, "»", { Position = UDim2.fromScale(0, 0.02), Size = UDim2.fromScale(1, 0.62) })
texte(boutonSprint, "Sprint", { Position = UDim2.fromScale(0.1, 0.62), Size = UDim2.fromScale(0.8, 0.26) })

local function appliquerSprint(actif)
	enSprint = actif
	local personnage = joueur.Character
	local humanoide = personnage and personnage:FindFirstChildOfClass("Humanoid")
	if humanoide then
		tween(humanoide, 0.25, { WalkSpeed = vitesseVoulue() })
	end
	degradeSprint.Color = actif and ColorSequence.new(Color3.fromRGB(120, 230, 120), Color3.fromRGB(40, 170, 60))
		or ColorSequence.new(Color3.fromRGB(255, 190, 70), Color3.fromRGB(220, 120, 30))
	traitSprint.Color = actif and Color3.fromRGB(20, 90, 30) or Color3.fromRGB(120, 60, 10)
	local camera = workspace.CurrentCamera
	if camera then
		tween(camera, 0.3, { FieldOfView = actif and 78 or 70 })
	end
end

boutonSprint.Activated:Connect(function()
	Sons.jouer("Sprint")
	appliquerSprint(not enSprint)
end)
UserInputService.InputBegan:Connect(function(entree, traite)
	if not traite and (entree.KeyCode == Enum.KeyCode.LeftShift or entree.KeyCode == Enum.KeyCode.RightShift) then
		appliquerSprint(true)
	end
end)
UserInputService.InputEnded:Connect(function(entree)
	if entree.KeyCode == Enum.KeyCode.LeftShift or entree.KeyCode == Enum.KeyCode.RightShift then
		appliquerSprint(false)
	end
end)
joueur.CharacterAdded:Connect(function()
	task.wait(0.5)
	appliquerSprint(enSprint)
end)

-- ===== Route rapide entre les bases =====
local parametresRayon = RaycastParams.new()
parametresRayon.FilterType = Enum.RaycastFilterType.Exclude
task.spawn(function()
	while true do
		task.wait(0.2)
		local personnage = joueur.Character
		local racine = personnage and personnage:FindFirstChild("HumanoidRootPart")
		local humanoide = personnage and personnage:FindFirstChildOfClass("Humanoid")
		if racine and humanoide then
			parametresRayon.FilterDescendantsInstances = { personnage }
			local touche = workspace:Raycast(racine.Position, Vector3.new(0, -8, 0), parametresRayon)
			local maintenant = touche ~= nil and touche.Instance.Name == "Route"
			if maintenant ~= surRoute then
				surRoute = maintenant
				tween(humanoide, 0.3, { WalkSpeed = vitesseVoulue() })
				if surRoute then
					notifier("Route rapide !", Color3.fromRGB(140, 210, 255))
				end
			end
		end
	end
end)
