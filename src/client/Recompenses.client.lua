-- Fenêtre du cadeau quotidien, messages de gains et compte à rebours de la roulette.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Messages = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Messages"))
local Config = require(Shared:WaitForChild("Config"))
local Sons = require(Shared:WaitForChild("Sons"))
local Croix = require(Shared:WaitForChild("Croix"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local joueur = Players.LocalPlayer
local POLICE = Enum.Font.LuckiestGuy

local ecran = Instance.new("ScreenGui")
ecran.Name = "EcranCadeaux"
ecran.ResetOnSpawn = false
ecran.IgnoreGuiInset = true
ecran.ScreenInsets = Enum.ScreenInsets.None
ecran.DisplayOrder = 3
ecran.Parent = joueur:WaitForChild("PlayerGui")

local function ui(classe, parent, props)
	local o = Instance.new(classe)
	for cle, valeur in props do
		o[cle] = valeur
	end
	o.Parent = parent
	return o
end
local function texte(parent, contenu, props)
	local t = ui("TextLabel", parent, { BackgroundTransparency = 1, Font = POLICE, Text = contenu, TextScaled = true, TextColor3 = Color3.new(1, 1, 1) })
	local trait = ui("UIStroke", t, { Thickness = 2 })
	t:GetPropertyChangedSignal("TextTransparency"):Connect(function()
		trait.Transparency = t.TextTransparency
	end)
	for cle, valeur in props or {} do
		t[cle] = valeur
	end
	return t
end
local function tween(o, duree, props, style, direction)
	local t = TweenService:Create(o, TweenInfo.new(duree, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end
local function maintenant()
	return workspace:GetServerTimeNow()
end
local function duree(secondes)
	secondes = math.max(0, math.floor(secondes))
	return string.format("%d:%02d:%02d", secondes // 3600, secondes % 3600 // 60, secondes % 60)
end

-- ===== Messages de gain =====
remotes:WaitForChild("Gain").OnClientEvent:Connect(function(message, refus)
	Sons.jouer(refus and "Refus" or "Revelation")
	Messages.afficher(message, refus and Color3.fromRGB(255, 200, 120) or Color3.fromRGB(150, 255, 140))
end)

-- ===== Fenêtre du cadeau quotidien =====
local fenetre = ui("Frame", ecran, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.62, 0.5),
	BackgroundColor3 = Color3.new(1, 1, 1),
	Visible = false,
})
ui("UIAspectRatioConstraint", fenetre, { AspectRatio = 2.1 })
ui("UICorner", fenetre, { CornerRadius = UDim.new(0.06, 0) })
ui("UIStroke", fenetre, { Color = Color3.fromRGB(190, 130, 255), Thickness = 4 })
ui("UIGradient", fenetre, { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(70, 44, 120), Color3.fromRGB(30, 22, 50)) })
local echelleFenetre = ui("UIScale", fenetre, { Scale = 1 })
-- bandeau du titre en forme de ruban
local ruban = ui("Frame", fenetre, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.035), Size = UDim2.fromScale(0.5, 0.15),
	BackgroundColor3 = Color3.new(1, 1, 1) })
ui("UICorner", ruban, { CornerRadius = UDim.new(1, 0) })
ui("UIStroke", ruban, { Color = Color3.fromRGB(70, 30, 110), Thickness = 3 })
ui("UIGradient", ruban, { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(200, 140, 255), Color3.fromRGB(140, 80, 230)) })
texte(ruban, "CADEAU DU JOUR", { Position = UDim2.fromScale(0.06, 0.12), Size = UDim2.fromScale(0.88, 0.76) })
local sousTitre = texte(fenetre, "Reviens chaque jour pour des cadeaux de plus en plus gros !", {
	Position = UDim2.fromScale(0.1, 0.18), Size = UDim2.fromScale(0.8, 0.07), TextColor3 = Color3.fromRGB(220, 210, 230) })
local fermer = ui("TextButton", fenetre, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.97, 0.05), Size = UDim2.fromScale(0.07, 0.15),
	BackgroundColor3 = Color3.fromRGB(220, 60, 60), Text = "X", Font = POLICE, TextScaled = true, TextColor3 = Color3.new(1, 1, 1) })
ui("UIAspectRatioConstraint", fermer, { AspectRatio = 1 })
ui("UICorner", fermer, { CornerRadius = UDim.new(1, 0) })
Croix.poser(fermer)

local rangee = ui("Frame", fenetre, { Position = UDim2.fromScale(0.03, 0.3), Size = UDim2.fromScale(0.94, 0.42), BackgroundTransparency = 1 })
ui("UIListLayout", rangee, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
	Padding = UDim.new(0.012, 0), SortOrder = Enum.SortOrder.LayoutOrder })

local ModelesOeufs = require(Shared:WaitForChild("ModelesOeufs"))
local RunService = game:GetService("RunService")

-- le vrai œuf 3D (le même modèle que dans le jeu) dans une petite vue qui tourne doucement
local vuesQuiTournent = {}
local function vueOeuf(parent, cle, props)
	local vue = ui("ViewportFrame", parent, { BackgroundTransparency = 1, Ambient = Color3.fromRGB(200, 195, 215),
		LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-1, -1.4, -1.2) })
	for cleP, valeur in props do
		vue[cleP] = valeur
	end
	ui("UIAspectRatioConstraint", vue, { AspectRatio = 1 })
	local monde = ui("WorldModel", vue, {})
	local oeuf = Config.OEUFS[cle]
	local ok, modele = pcall(ModelesOeufs.creer, oeuf.style, 2, CFrame.new(), true)
	if ok and modele then
		modele.Parent = monde
		local camera = ui("Camera", vue, { FieldOfView = 30 })
		local cf, taille = modele:GetBoundingBox()
		local distance = math.max(taille.X, taille.Y, taille.Z) / (2 * math.tan(math.rad(15))) * 1.15
		camera.CFrame = CFrame.lookAt(cf.Position + Vector3.new(0, taille.Y * 0.12, -distance), cf.Position)
		vue.CurrentCamera = camera
		table.insert(vuesQuiTournent, { modele = modele, centre = cf, vue = vue })
	end
	return vue
end
RunService.RenderStepped:Connect(function()
	if not fenetre.Visible then
		return
	end
	local t = os.clock()
	for i, v in vuesQuiTournent do
		v.modele:PivotTo(v.centre * CFrame.new(0, math.sin(t * 2 + i) * 0.06, 0) * CFrame.Angles(0, t * 0.9 + i, 0))
	end
end)

-- pile de pièces d'or dessinée (pour les cadeaux d'argent)
local function pileDePieces(parent, nombre)
	local zone = ui("Frame", parent, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromScale(0.62, 0.62) })
	ui("UIAspectRatioConstraint", zone, { AspectRatio = 1 })
	local piles = nombre >= 15000 and 3 or (nombre >= 3000 and 2 or 1)
	local positions = ({ { 0.5 }, { 0.36, 0.64 }, { 0.24, 0.5, 0.76 } })[piles]
	for p, x in positions do
		local hauteurPile = (p == math.ceil(piles / 2)) and 5 or 3
		for k = 0, hauteurPile - 1 do
			local piece = ui("Frame", zone, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(x, 0.92 - k * 0.1), Size = UDim2.fromScale(0.42, 0.16),
				BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 2 + k })
			ui("UICorner", piece, { CornerRadius = UDim.new(1, 0) })
			ui("UIStroke", piece, { Color = Color3.fromRGB(150, 95, 10), Thickness = 2 })
			ui("UIGradient", piece, { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 232, 120), Color3.fromRGB(235, 160, 30)) })
		end
	end
	-- la grosse pièce devant, avec le $
	local grosse = ui("Frame", zone, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 10 })
	ui("UIAspectRatioConstraint", grosse, { AspectRatio = 1 })
	ui("UICorner", grosse, { CornerRadius = UDim.new(1, 0) })
	ui("UIStroke", grosse, { Color = Color3.fromRGB(150, 95, 10), Thickness = 3 })
	ui("UIGradient", grosse, { Rotation = 45, Color = ColorSequence.new(Color3.fromRGB(255, 240, 150), Color3.fromRGB(240, 170, 40)) })
	local creux = ui("Frame", grosse, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.72, 0.72),
		BackgroundColor3 = Color3.fromRGB(245, 185, 50), ZIndex = 11 })
	ui("UICorner", creux, { CornerRadius = UDim.new(1, 0) })
	texte(creux, "$", { Position = UDim2.fromScale(0.15, 0.1), Size = UDim2.fromScale(0.7, 0.8), ZIndex = 12, TextColor3 = Color3.fromRGB(255, 250, 220) })
	return zone
end

local cases = {}
for jour, cadeau in Config.CADEAUX do
	local dernier = jour == #Config.CADEAUX
	local couleur = cadeau.geode and Config.OEUFS[cadeau.geode].couleur or Color3.fromRGB(255, 205, 70)
	local case = ui("Frame", rangee, { LayoutOrder = jour, Size = UDim2.fromScale(0.13, 1), BackgroundColor3 = Color3.new(1, 1, 1) })
	ui("UICorner", case, { CornerRadius = UDim.new(0.14, 0) })
	local degradeCase = ui("UIGradient", case, { Rotation = 90,
		Color = ColorSequence.new(couleur:Lerp(Color3.fromRGB(52, 42, 72), 0.55), Color3.fromRGB(40, 32, 58)) })
	local trait = ui("UIStroke", case, { Color = Color3.fromRGB(90, 80, 110), Thickness = 2.5 })
	-- bandeau « Jour N » en haut
	local bandeau = ui("Frame", case, { Position = UDim2.fromScale(0.08, 0.035), Size = UDim2.fromScale(0.84, 0.16),
		BackgroundColor3 = dernier and Color3.fromRGB(255, 190, 60) or Color3.fromRGB(150, 90, 235) })
	ui("UICorner", bandeau, { CornerRadius = UDim.new(1, 0) })
	texte(bandeau, "Jour " .. jour, { Position = UDim2.fromScale(0.08, 0.12), Size = UDim2.fromScale(0.84, 0.76) })
	-- halo doux derrière le cadeau
	local halo = ui("Frame", case, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.47), Size = UDim2.fromScale(0.8, 0.8),
		BackgroundColor3 = couleur:Lerp(Color3.new(1, 1, 1), 0.4), BackgroundTransparency = 0.78 })
	ui("UIAspectRatioConstraint", halo, { AspectRatio = 1 })
	ui("UICorner", halo, { CornerRadius = UDim.new(1, 0) })
	if cadeau.geode then
		vueOeuf(case, cadeau.geode, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.47), Size = UDim2.fromScale(0.86, 0.5), ZIndex = 2 })
		if cadeau.argent then
			-- jour 7 : l'œuf + une petite pièce dans le coin
			local petite = pileDePieces(case, 1)
			petite.Position = UDim2.fromScale(0.78, 0.6)
			petite.Size = UDim2.fromScale(0.4, 0.4)
			for _, d in petite:GetDescendants() do
				if d:IsA("GuiObject") then
					d.ZIndex += 3
				end
			end
		end
	else
		pileDePieces(case, cadeau.argent or 0)
	end
	local description = {}
	if cadeau.argent then
		table.insert(description, Config.abreger(cadeau.argent) .. " $")
	end
	if cadeau.geode then
		table.insert(description, (string.gsub(Config.OEUFS[cadeau.geode].nom, "Œuf d[e']%s?", "")))
	end
	local etiquette = texte(case, table.concat(description, " + "), { Position = UDim2.fromScale(0.06, 0.78), Size = UDim2.fromScale(0.88, 0.17),
		TextColor3 = couleur:Lerp(Color3.new(1, 1, 1), 0.35), ZIndex = 4 })
	etiquette.AutoLocalize = false
	-- déjà pris : voile sombre + grosse coche verte dessinée
	local voile = ui("Frame", case, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 30, 16), BackgroundTransparency = 0.35,
		Visible = false, ZIndex = 20 })
	ui("UICorner", voile, { CornerRadius = UDim.new(0.14, 0) })
	local rondCoche = ui("Frame", voile, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.47), Size = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(80, 210, 100), ZIndex = 21 })
	ui("UIAspectRatioConstraint", rondCoche, { AspectRatio = 1 })
	ui("UICorner", rondCoche, { CornerRadius = UDim.new(1, 0) })
	ui("UIStroke", rondCoche, { Color = Color3.fromRGB(20, 90, 40), Thickness = 3 })
	local courte = ui("Frame", rondCoche, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.36, 0.56), Size = UDim2.fromScale(0.34, 0.14),
		Rotation = 45, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 22 })
	ui("UICorner", courte, { CornerRadius = UDim.new(1, 0) })
	local longue = ui("Frame", rondCoche, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.58, 0.48), Size = UDim2.fromScale(0.56, 0.14),
		Rotation = -50, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 22 })
	ui("UICorner", longue, { CornerRadius = UDim.new(1, 0) })
	local echelleCase = ui("UIScale", case, {})
	cases[jour] = { case = case, trait = trait, coche = voile, echelle = echelleCase, degrade = degradeCase, couleur = couleur }
end

RunService.RenderStepped:Connect(function()
	if not fenetre.Visible then
		return
	end
	for _, c in cases do
		c.echelle.Scale = c.suivant and (1.05 + math.sin(os.clock() * 4) * 0.03) or 1
	end
end)

local boutonReclamer = ui("TextButton", fenetre, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.78), Size = UDim2.fromScale(0.4, 0.15),
	BackgroundColor3 = Color3.fromRGB(80, 200, 100), Text = "", AutoButtonColor = true })
ui("UICorner", boutonReclamer, { CornerRadius = UDim.new(0.4, 0) })
ui("UIStroke", boutonReclamer, { Color = Color3.fromRGB(20, 90, 40), Thickness = 3 })
local texteBouton = texte(boutonReclamer, "Réclamer !", { Position = UDim2.fromScale(0.05, 0.12), Size = UDim2.fromScale(0.9, 0.76) })

local function etat()
	local dernier = joueur:GetAttribute("CadeauDernier") or 0
	local serie = joueur:GetAttribute("CadeauSerie") or 0
	local ecoule = maintenant() - dernier
	if dernier > 0 and ecoule > Config.CADEAU_PERTE then
		serie = 0
	end
	local pret = ecoule >= Config.CADEAU_DELAI
	-- jour qu'on peut prendre (ou le prochain)
	local jourActuel = serie % #Config.CADEAUX + 1
	local dejaPris = pret and (serie % #Config.CADEAUX) or ((serie - 1) % #Config.CADEAUX + 1)
	return pret, jourActuel, dejaPris, Config.CADEAU_DELAI - ecoule
end

local function rafraichir()
	local pret, jourActuel, dejaPris, reste = etat()
	for jour, c in cases do
		local fait = jour <= dejaPris
		c.coche.Visible = fait
		local suivant = pret and jour == jourActuel
		c.trait.Color = suivant and Color3.fromRGB(255, 220, 90) or Color3.fromRGB(90, 80, 110)
		c.trait.Thickness = suivant and 4 or 2.5
		-- le cadeau à prendre aujourd'hui respire un peu
		c.suivant = suivant
	end
	if pret then
		boutonReclamer.BackgroundColor3 = Color3.fromRGB(80, 200, 100)
		texteBouton.Text = "Réclamer le jour " .. jourActuel .. " !"
	else
		boutonReclamer.BackgroundColor3 = Color3.fromRGB(90, 90, 105)
		texteBouton.Text = "Prochain cadeau dans " .. duree(reste)
	end
end

local function ouvrir()
	rafraichir()
	fenetre.Visible = true
	echelleFenetre.Scale = 0.6
	tween(echelleFenetre, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	Sons.jouer("OuvrirMenu")
end
local function fermerFenetre()
	Sons.jouer("FermerMenu")
	fenetre.Visible = false
end
fermer.Activated:Connect(fermerFenetre)
joueur:GetAttributeChangedSignal("OuvrirCadeau"):Connect(function()
	if fenetre.Visible then
		fermerFenetre()
	else
		ouvrir()
	end
end)

local occupe = false
boutonReclamer.Activated:Connect(function()
	if occupe or not etat() then
		return
	end
	occupe = true
	local ok = remotes:WaitForChild("ReclamerCadeau"):InvokeServer()
	occupe = false
	rafraichir()
	if ok then
		task.delay(1.2, fermerFenetre)
	end
end)

task.spawn(function()
	while true do
		if fenetre.Visible then
			rafraichir()
		end
		task.wait(1)
	end
end)

-- ouvre la fenêtre tout seul à l'arrivée si un cadeau est prêt
task.spawn(function()
	while joueur:GetAttribute("CadeauDernier") == nil do
		task.wait(0.5)
	end
	task.wait(4)
	if etat() then
		ouvrir()
	end
end)

-- ===== Compte à rebours au-dessus de la roulette (différent pour chaque joueur) =====
task.spawn(function()
	local roulette = workspace:WaitForChild("Roulette", 60)
	local enseigne = roulette and roulette:WaitForChild("Enseigne", 10)
	if not enseigne then
		return
	end
	local panneau = ui("BillboardGui", ecran, { Adornee = enseigne, Size = UDim2.fromOffset(260, 44), StudsOffsetWorldSpace = Vector3.new(0, 3.2, 0),
		MaxDistance = 120 })
	local t = texte(panneau, "", { Size = UDim2.fromScale(1, 1) })
	while true do
		local prochaine = joueur:GetAttribute("RouletteProchaine") or 0
		local reste = prochaine - maintenant()
		if reste <= 0 then
			t.Text = "Tour gratuit prêt !"
			t.TextColor3 = Color3.fromRGB(150, 255, 140)
		else
			t.Text = "Prochain tour : " .. duree(reste)
			t.TextColor3 = Color3.fromRGB(255, 220, 150)
		end
		task.wait(1)
	end
end)
