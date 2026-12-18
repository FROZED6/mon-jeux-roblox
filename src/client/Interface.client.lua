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
ecran.ScreenInsets = Enum.ScreenInsets.None
ecran.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ecran.Parent = joueur:WaitForChild("PlayerGui")

local POLICE = Enum.Font.LuckiestGuy
local vuePierre3D -- défini plus bas (aperçu 3D des pierres du pack Géode)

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
	return Config.abreger(n) .. " $"
end

local RunService = game:GetService("RunService")
local ModelesPets = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModelesPets"))
local function ui_carre(objet)
	local carre = Instance.new("UIAspectRatioConstraint")
	carre.Parent = objet
end

-- ===== Image 2D d'un œuf (même forme et mêmes motifs que l'œuf 3D) =====
local Oeuf2D = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Oeuf2D"))
local Croix = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Croix"))
local PieceP = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PieceP"))
-- style : la table « style » d'un œuf ou sa clé dans Config.OEUFS
local function dessinerGeode(parent, style, z)
	return Oeuf2D.dessiner(parent, style, z)
end

-- portrait 3D d'un pet (petit cadre). noir : silhouette (pet pas encore découvert)
local function portraitPet(parent, nomPet, z, noir)
	local infos = Config.PETS_PAR_NOM[nomPet]
	local vue = Instance.new("ViewportFrame")
	vue.AnchorPoint = Vector2.new(0.5, 0.5)
	vue.Position = UDim2.fromScale(0.5, 0.5)
	vue.Size = UDim2.fromScale(1, 1)
	vue.BackgroundTransparency = 1
	vue.ZIndex = z
	vue.Ambient = Color3.fromRGB(170, 170, 180)
	vue.LightColor = Color3.fromRGB(255, 250, 240)
	vue.LightDirection = Vector3.new(-1, -1.4, -0.8)
	vue.Parent = parent
	if noir then
		vue.ImageColor3 = Color3.new(0, 0, 0)
		vue.ImageTransparency = 0.15
	end
	local modele = ModelesPets.creer(infos and infos.couleur or Color3.fromRGB(200, 200, 200), 1, infos and infos.forme or "chat", infos)
	modele.Parent = vue
	ModelesPets.animer(modele, CFrame.Angles(0, 0.55, 0), 0, 0, 0)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 38
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 3.4, -9), Vector3.new(0, 2.2, 0))
	camera.Parent = vue
	vue.CurrentCamera = camera
	return vue
end

-- ===== Messages au milieu de l'écran (tous pareils, voir Messages) =====
local Messages = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Messages"))
local ApercuArme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ApercuArme"))
local function notifier(message, couleur)
	Messages.afficher(message, couleur)
end

-- petits écrans (téléphone) : les cartes faites en pixels rapetissent
local function echelleTelephone()
	local camera = workspace.CurrentCamera
	local taille = camera and camera.ViewportSize or Vector2.new(1600, 900)
	return math.clamp(math.min(taille.Y / 900, taille.X / 1500), 0.5, 1)
end

-- prévient si la sauvegarde ne marche pas (souvent : accès aux API désactivé dans Studio)
task.delay(6, function()
	if joueur:GetAttribute("SauvegardeOff") then
		notifier("Saving is off: your progress will not be kept!", Color3.fromRGB(255, 120, 110))
	end
end)
remotes:WaitForChild("Notification").OnClientEvent:Connect(function(message)
	Sons.jouer("Refus")
	notifier(message)
end)
remotes:WaitForChild("AchatReussi").OnClientEvent:Connect(function(cle)
	Sons.jouer("Achat")
	notifier("" .. Config.OEUFS[cle].nom .. " in your hands! Click to open it.", Color3.fromRGB(190, 255, 170))
end)

-- ===== Annonces : même texte simple, même taille et même endroit que les autres messages =====
-- chaque taille a son propre style : dégradé de couleurs et contour
local STYLES_TAILLES = {
	Mini = { couleur = Color3.fromRGB(220, 220, 230), couleur2 = Color3.fromRGB(170, 175, 190), contour = Color3.fromRGB(60, 60, 75) },
	Grand = { couleur = Color3.fromRGB(170, 235, 255), couleur2 = Color3.fromRGB(80, 170, 255), contour = Color3.fromRGB(20, 50, 110) },
	["Énorme"] = { couleur = Color3.fromRGB(255, 220, 120), couleur2 = Color3.fromRGB(255, 130, 40), contour = Color3.fromRGB(110, 45, 10) },
	["Géant"] = { couleur = Color3.fromRGB(255, 170, 255), couleur2 = Color3.fromRGB(160, 90, 255), contour = Color3.fromRGB(45, 15, 80) },
	Colossal = { couleur = Color3.fromRGB(255, 90, 90), couleur2 = Color3.fromRGB(255, 215, 80), contour = Color3.fromRGB(80, 15, 15) },
	Titan = { arcenciel = true, contour = Color3.fromRGB(25, 20, 40) },
}
remotes:WaitForChild("Annonce").OnClientEvent:Connect(function(message, rarete, details)
	-- réglage : on peut cacher les annonces des autres joueurs
	if joueur:GetAttribute("ReglageAnnonces") == false and not (typeof(details) == "table" and details.joueur == joueur.DisplayName) then
		return
	end
	local infos = Config.RARETES[rarete]
	local couleur = infos and infos.couleur or Color3.new(1, 1, 1)
	if typeof(details) ~= "table" or typeof(details.pet) ~= "string" then
		notifier(message, couleur)
		return
	end
	-- la rareté brille dans sa couleur avec un contour foncé de la même teinte (jamais vert sur vert)
	local h, sa, v = couleur:ToHSV()
	local clair = Color3.fromHSV(h, sa * 0.35, 1)
	local fonce = Color3.fromHSV(h, math.min(1, sa + 0.2), v * 0.3)
	local ordre = infos and infos.ordre or 1
	local morceaux = {
		{ texte = tostring(details.joueur or ""), couleur = Color3.new(1, 1, 1) },
		{ texte = "got", couleur = Color3.fromRGB(220, 220, 230) },
	}
	local style = STYLES_TAILLES[details.taille]
	if style then
		table.insert(morceaux, { texte = string.upper(details.taille), couleur = style.couleur, couleur2 = style.couleur2, contour = style.contour, arcenciel = style.arcenciel })
	end
	table.insert(morceaux, { texte = details.pet, couleur = clair, couleur2 = couleur, contour = fonce })
	table.insert(morceaux, { texte = "(" .. Config.en(rarete) .. ")", couleur = couleur, couleur2 = ordre >= 6 and clair or nil, contour = fonce,
		arcenciel = ordre >= 9 })
	Messages.afficherMorceaux(morceaux, 4)
end)

-- ===== Boutique d'œufs =====
-- Grande fenêtre : à gauche la grille des 30 œufs, à droite l'œuf choisi en grand avec ses 7 pets.
local COULEUR_FOND = Color3.fromRGB(30, 24, 46)
local boutique = Instance.new("Frame")
boutique.Name = "Boutique"
boutique.AnchorPoint = Vector2.new(0.5, 0.5)
boutique.Position = UDim2.fromScale(0.5, 0.52)
boutique.Size = UDim2.fromScale(0.86, 0.84)
boutique.BackgroundColor3 = Color3.new(1, 1, 1)
boutique.Visible = false
boutique.ZIndex = 20
boutique.Parent = ecran
arrondir(boutique, 22)
contour(boutique, Color3.fromRGB(255, 205, 90), 4)
do
	local d = Instance.new("UIGradient")
	d.Color = ColorSequence.new(Color3.fromRGB(52, 38, 82), COULEUR_FOND)
	d.Rotation = 90
	d.Parent = boutique
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = 1.7
	ratio.Parent = boutique
end
local echelleBoutique = Instance.new("UIScale")
echelleBoutique.Parent = boutique

-- en-tête façon marché : bandeau doré + auvent rayé
local entete = Instance.new("Frame")
entete.Size = UDim2.fromScale(1, 0.15)
entete.BackgroundColor3 = Color3.new(1, 1, 1)
entete.BorderSizePixel = 0
entete.ZIndex = 21
entete.Parent = boutique
arrondir(entete, 22)
do
	local d = Instance.new("UIGradient")
	d.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 196, 70)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 150, 60)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(240, 90, 110)),
	})
	d.Parent = entete
	-- auvent : festons ronds alternés sous le bandeau
	for k = 0, 23 do
		local feston = Instance.new("Frame")
		feston.AnchorPoint = Vector2.new(0, 0.5)
		feston.Position = UDim2.fromScale(k / 24, 1)
		feston.Size = UDim2.fromScale(1 / 24, 0.34)
		feston.BackgroundColor3 = k % 2 == 0 and Color3.fromRGB(255, 245, 225) or Color3.fromRGB(235, 70, 90)
		feston.BorderSizePixel = 0
		feston.ZIndex = 20
		feston.Parent = entete
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = feston
	end
end
local titreBoutique = texte(entete, "EGG SHOP", {
	Position = UDim2.fromScale(0.03, 0.1),
	Size = UDim2.fromScale(0.5, 0.72),
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 23,
})
titreBoutique.UIStroke.Thickness = 3
titreBoutique.UIStroke.Color = Color3.fromRGB(110, 40, 30)

local pastilleMinuterie = Instance.new("Frame")
pastilleMinuterie.AnchorPoint = Vector2.new(1, 0.5)
pastilleMinuterie.Position = UDim2.fromScale(0.9, 0.46)
pastilleMinuterie.Size = UDim2.fromScale(0.3, 0.5)
pastilleMinuterie.BackgroundColor3 = Color3.fromRGB(40, 24, 50)
pastilleMinuterie.BackgroundTransparency = 0.25
pastilleMinuterie.ZIndex = 22
pastilleMinuterie.Parent = entete
arrondir(pastilleMinuterie, 30)
local minuterie = texte(pastilleMinuterie, "", {
	Position = UDim2.fromScale(0.06, 0.15),
	Size = UDim2.fromScale(0.88, 0.7),
	TextColor3 = Color3.fromRGB(255, 240, 200),
	ZIndex = 23,
})

local fermer = Instance.new("TextButton")
fermer.AnchorPoint = Vector2.new(1, 0.5)
fermer.Position = UDim2.fromScale(0.985, 0.46)
fermer.Size = UDim2.fromScale(0.07, 0.62)
fermer.BackgroundColor3 = Color3.fromRGB(235, 70, 70)
fermer.Text = "X"
fermer.Font = POLICE
fermer.TextScaled = true
fermer.TextColor3 = Color3.new(1, 1, 1)
fermer.ZIndex = 23
fermer.Parent = entete
arrondir(fermer, 12)
contour(fermer, Color3.fromRGB(120, 20, 20), 2)
do
	local carre = Instance.new("UIAspectRatioConstraint")
	carre.Parent = fermer
end
Croix.poser(fermer)
fermer.Activated:Connect(function()
	Sons.jouer("FermerMenu")
	boutique.Visible = false
end)

-- grille des œufs
local liste = Instance.new("ScrollingFrame")
liste.Position = UDim2.fromScale(0.02, 0.2)
liste.Size = UDim2.fromScale(0.58, 0.77)
liste.BackgroundTransparency = 1
liste.BorderSizePixel = 0
liste.CanvasSize = UDim2.new()
liste.AutomaticCanvasSize = Enum.AutomaticSize.Y
liste.ScrollBarThickness = 8
liste.ScrollBarImageColor3 = Color3.fromRGB(255, 205, 90)
liste.ZIndex = 21
liste.Parent = boutique
local grilleOeufs = Instance.new("UIGridLayout")
grilleOeufs.CellPadding = UDim2.fromOffset(10, 10)
grilleOeufs.SortOrder = Enum.SortOrder.LayoutOrder
grilleOeufs.Parent = liste
local margeGrille = Instance.new("UIPadding")
margeGrille.PaddingTop = UDim.new(0, 4)
margeGrille.PaddingLeft = UDim.new(0, 4)
margeGrille.Parent = liste
local function tailleCases()
	local largeur = (liste.AbsoluteSize.X - 4 - 14 - 2 * 10) / 3
	grilleOeufs.CellSize = UDim2.fromOffset(math.max(40, largeur), math.max(50, largeur * 1.2))
end
liste:GetPropertyChangedSignal("AbsoluteSize"):Connect(tailleCases)
tailleCases()

-- panneau de droite : l'œuf choisi
local detail = Instance.new("Frame")
detail.Position = UDim2.fromScale(0.615, 0.2)
detail.Size = UDim2.fromScale(0.365, 0.77)
detail.BackgroundColor3 = Color3.fromRGB(20, 16, 32)
detail.BackgroundTransparency = 0.2
detail.ZIndex = 21
detail.Parent = boutique
arrondir(detail, 18)
local traitDetail = contour(detail, Color3.fromRGB(255, 205, 90), 3)
-- fond du panneau teinté par la couleur de l'œuf choisi
detail.BackgroundColor3 = Color3.new(1, 1, 1)
detail.BackgroundTransparency = 0
local degradeDetail = Instance.new("UIGradient")
degradeDetail.Rotation = 90
degradeDetail.Color = ColorSequence.new(Color3.fromRGB(60, 46, 96), Color3.fromRGB(22, 18, 36))
degradeDetail.Parent = detail
-- petites étoiles qui scintillent derrière l'œuf
for k = 1, 7 do
	local etoile = Instance.new("Frame")
	etoile.AnchorPoint = Vector2.new(0.5, 0.5)
	etoile.Position = UDim2.fromScale(0.12 + ((k * 0.37) % 0.76), 0.05 + ((k * 0.53) % 0.34))
	etoile.Size = UDim2.fromScale(0.035, 0.035)
	etoile.SizeConstraint = Enum.SizeConstraint.RelativeXX
	etoile.Rotation = 45
	etoile.BackgroundColor3 = Color3.new(1, 1, 1)
	etoile.BorderSizePixel = 0
	etoile.ZIndex = 22
	etoile.Parent = detail
	arrondir(etoile, 3)
	task.spawn(function()
		while true do
			etoile.BackgroundTransparency = 0.35 + 0.6 * (0.5 + 0.5 * math.sin(os.clock() * 2.2 + k * 1.7))
			task.wait(0.05)
		end
	end)
end

local halo = Instance.new("Frame")
halo.AnchorPoint = Vector2.new(0.5, 0.5)
halo.Position = UDim2.fromScale(0.5, 0.24)
halo.Size = UDim2.fromScale(0.62, 0.62)
halo.BackgroundColor3 = Color3.new(1, 1, 1)
halo.BackgroundTransparency = 0.2
halo.ZIndex = 22
halo.Parent = detail
do
	local carre = Instance.new("UIAspectRatioConstraint")
	carre.Parent = halo
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = halo
end
local degradeHalo = Instance.new("UIGradient")
degradeHalo.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
degradeHalo.Parent = halo
-- le halo tourne doucement
task.spawn(function()
	while true do
		degradeHalo.Rotation = (os.clock() * 40) % 360
		task.wait(0.03)
	end
end)

local zoneGrandOeuf = Instance.new("Frame")
zoneGrandOeuf.AnchorPoint = Vector2.new(0.5, 0.5)
zoneGrandOeuf.Position = UDim2.fromScale(0.5, 0.23)
zoneGrandOeuf.Size = UDim2.fromScale(0.42, 0.42)
zoneGrandOeuf.BackgroundTransparency = 1
zoneGrandOeuf.ZIndex = 23
zoneGrandOeuf.Parent = detail
do
	local carre = Instance.new("UIAspectRatioConstraint")
	carre.Parent = zoneGrandOeuf
end
-- l'œuf flotte un peu
task.spawn(function()
	while true do
		zoneGrandOeuf.Position = UDim2.fromScale(0.5, 0.23 + math.sin(os.clock() * 2) * 0.012)
		zoneGrandOeuf.Rotation = math.sin(os.clock() * 1.3) * 4
		task.wait(0.03)
	end
end)

local nomDetail = texte(detail, "", { Position = UDim2.fromScale(0.05, 0.44), Size = UDim2.fromScale(0.9, 0.075), ZIndex = 23 })
local numeroDetail = texte(detail, "", { Position = UDim2.fromScale(0.05, 0.515), Size = UDim2.fromScale(0.9, 0.04), ZIndex = 23,
	TextColor3 = Color3.fromRGB(200, 190, 230) })
local listePets = Instance.new("Frame")
listePets.Position = UDim2.fromScale(0.05, 0.565)
listePets.Size = UDim2.fromScale(0.9, 0.29)
listePets.BackgroundTransparency = 1
listePets.ZIndex = 23
listePets.Parent = detail
do
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0.01, 0)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = listePets
end

local acheterDetail = Instance.new("TextButton")
acheterDetail.AnchorPoint = Vector2.new(0.5, 1)
acheterDetail.Position = UDim2.fromScale(0.5, 0.975)
acheterDetail.Size = UDim2.fromScale(0.9, 0.1)
acheterDetail.BackgroundColor3 = Color3.new(1, 1, 1)
acheterDetail.Text = ""
acheterDetail.ZIndex = 23
acheterDetail.Parent = detail
arrondir(acheterDetail, 14)
local traitAcheter = contour(acheterDetail, Color3.fromRGB(20, 90, 30), 3)
local degradeAcheter = Instance.new("UIGradient")
degradeAcheter.Rotation = 90
degradeAcheter.Parent = acheterDetail
do
	local refletAcheter = Instance.new("Frame")
	refletAcheter.Position = UDim2.fromScale(0.04, 0.1)
	refletAcheter.Size = UDim2.fromScale(0.92, 0.3)
	refletAcheter.BackgroundColor3 = Color3.new(1, 1, 1)
	refletAcheter.BackgroundTransparency = 0.7
	refletAcheter.ZIndex = 24
	refletAcheter.Parent = acheterDetail
	arrondir(refletAcheter, 99)
end
local texteAcheter = texte(acheterDetail, "", { Position = UDim2.fromScale(0.05, 0.12), Size = UDim2.fromScale(0.9, 0.76), ZIndex = 24 })

local lignes = {}
local choisi = Config.LISTE_OEUFS[1]
local dernierStock = {}

local function pourcentage(x)
	if x >= 10 then
		return string.format("%d%%", math.floor(x + 0.5))
	elseif x >= 1 then
		return string.format("%.1f%%", x)
	elseif x >= 0.01 then
		return string.format("%.2f%%", x)
	end
	return string.format("%.4f%%", x)
end

local function montrerDetail(cle)
	choisi = cle
	local oeuf = Config.OEUFS[cle]
	for _, enfant in zoneGrandOeuf:GetChildren() do
		enfant:Destroy()
	end
	Oeuf2D.dessiner(zoneGrandOeuf, oeuf.style, 24)
	halo.BackgroundColor3 = oeuf.couleur:Lerp(Color3.new(1, 1, 1), 0.3)
	degradeDetail.Color = ColorSequence.new(oeuf.couleur:Lerp(Color3.fromRGB(30, 22, 50), 0.55), Color3.fromRGB(22, 18, 36))
	traitDetail.Color = oeuf.couleur:Lerp(Color3.new(1, 1, 1), 0.3)
	nomDetail.Text = oeuf.nom
	numeroDetail.Text = "Egg #" .. oeuf.numero .. " of " .. #Config.LISTE_OEUFS .. "  ·  7 pets"
	for _, enfant in listePets:GetChildren() do
		if enfant:IsA("GuiObject") then
			enfant:Destroy()
		end
	end
	local total = 0
	for _, pet in oeuf.pets do
		total += pet.poids
	end
	for i, pet in oeuf.pets do
		local couleurRarete = Config.RARETES[pet.rarete].couleur
		local ligne = Instance.new("Frame")
		ligne.LayoutOrder = i
		ligne.Size = UDim2.fromScale(1, 0.133)
		ligne.BackgroundColor3 = couleurRarete:Lerp(Color3.fromRGB(20, 16, 32), 0.72)
		ligne.ZIndex = 24
		ligne.Parent = listePets
		arrondir(ligne, 8)
		contour(ligne, couleurRarete:Lerp(Color3.fromRGB(20, 16, 32), 0.35), 1.5)
		local pastille = Instance.new("Frame")
		pastille.AnchorPoint = Vector2.new(0, 0.5)
		pastille.Position = UDim2.fromScale(0.02, 0.5)
		pastille.Size = UDim2.fromScale(0.7, 0.7)
		pastille.SizeConstraint = Enum.SizeConstraint.RelativeYY
		pastille.BackgroundColor3 = pet.couleur or couleurRarete
		pastille.ZIndex = 25
		pastille.Parent = ligne
		arrondir(pastille, 99)
		contour(pastille, couleurRarete, 2)
		texte(ligne, Config.nomAffiche(pet.nom), { Position = UDim2.fromScale(0.1, 0.1), Size = UDim2.fromScale(0.5, 0.8), ZIndex = 25,
			TextXAlignment = Enum.TextXAlignment.Left })
		texte(ligne, Config.en(pet.rarete), { Position = UDim2.fromScale(0.6, 0.15), Size = UDim2.fromScale(0.23, 0.7), ZIndex = 25,
			TextColor3 = couleurRarete, TextXAlignment = Enum.TextXAlignment.Left })
		texte(ligne, pourcentage(pet.poids / total * 100), { Position = UDim2.fromScale(0.82, 0.15), Size = UDim2.fromScale(0.16, 0.7), ZIndex = 25,
			TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Color3.fromRGB(230, 225, 245) })
	end
	for autre, l in lignes do
		l.trait.Color = autre == cle and Color3.new(1, 1, 1) or l.couleurTrait
		l.trait.Thickness = autre == cle and 4 or 2
	end
end

local function majBoutonAcheter()
	local oeuf = Config.OEUFS[choisi]
	local reste = dernierStock[choisi] or 0
	local requis = Config.rebirthRequis(choisi)
	if Config.rebirthsDe(joueur) < requis then
		texteAcheter.Text = "LOCKED  ·  REBIRTH " .. requis
		degradeAcheter.Color = ColorSequence.new(Color3.fromRGB(150, 110, 230), Color3.fromRGB(90, 60, 170))
		traitAcheter.Color = Color3.fromRGB(45, 25, 90)
	elseif reste > 0 then
		texteAcheter.Text = "BUY  " .. formaterPrix(oeuf.prix)
		degradeAcheter.Color = ColorSequence.new(Color3.fromRGB(110, 230, 110), Color3.fromRGB(40, 170, 70))
		traitAcheter.Color = Color3.fromRGB(20, 90, 30)
	else
		texteAcheter.Text = "SOLD OUT  ·  back soon"
		degradeAcheter.Color = ColorSequence.new(Color3.fromRGB(120, 115, 135), Color3.fromRGB(80, 75, 95))
		traitAcheter.Color = Color3.fromRGB(40, 36, 50)
	end
end

acheterDetail.Activated:Connect(function()
	Sons.jouer("Clic")
	remotes.AcheterOeuf:FireServer(choisi)
	local e = acheterDetail:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", acheterDetail)
	tween(e, 0.06, { Scale = 0.92 }).Completed:Wait()
	tween(e, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
end)

for i, cle in Config.LISTE_OEUFS do
	local oeuf = Config.OEUFS[cle]
	local case = Instance.new("TextButton")
	case.LayoutOrder = i
	case.Text = ""
	case.AutoButtonColor = false
	case.BackgroundColor3 = Color3.new(1, 1, 1)
	case.ZIndex = 22
	case.Parent = liste
	arrondir(case, 16)
	local trait = contour(case, oeuf.couleur:Lerp(Color3.new(0, 0, 0), 0.2), 2)
	local d = Instance.new("UIGradient")
	d.Color = ColorSequence.new(oeuf.couleur:Lerp(Color3.fromRGB(30, 24, 46), 0.45), Color3.fromRGB(30, 24, 46))
	d.Rotation = 90
	d.Parent = case

	-- petit halo derrière l'œuf
	local lueur = Instance.new("Frame")
	lueur.AnchorPoint = Vector2.new(0.5, 0.5)
	lueur.Position = UDim2.fromScale(0.5, 0.4)
	lueur.Size = UDim2.fromScale(0.75, 0.75)
	lueur.SizeConstraint = Enum.SizeConstraint.RelativeXX
	lueur.BackgroundColor3 = oeuf.couleur:Lerp(Color3.new(1, 1, 1), 0.4)
	lueur.BackgroundTransparency = 0.75
	lueur.ZIndex = 23
	lueur.Parent = case
	arrondir(lueur, 999)

	local zone = Instance.new("Frame")
	zone.AnchorPoint = Vector2.new(0.5, 0.5)
	zone.Position = UDim2.fromScale(0.5, 0.4)
	zone.Size = UDim2.fromScale(0.72, 0.72)
	zone.SizeConstraint = Enum.SizeConstraint.RelativeXX
	zone.BackgroundTransparency = 1
	zone.ZIndex = 24
	zone.Parent = case
	Oeuf2D.dessiner(zone, oeuf.style, 24)
	-- ombre douce sous l'œuf
	local ombreOeuf = Instance.new("Frame")
	ombreOeuf.AnchorPoint = Vector2.new(0.5, 0.5)
	ombreOeuf.Position = UDim2.fromScale(0.5, 0.66)
	ombreOeuf.Size = UDim2.fromScale(0.46, 0.05)
	ombreOeuf.BackgroundColor3 = Color3.new(0, 0, 0)
	ombreOeuf.BackgroundTransparency = 0.6
	ombreOeuf.ZIndex = 23
	ombreOeuf.Parent = case
	arrondir(ombreOeuf, 999)
	-- reflet brillant en haut de la carte
	local refletCarte = Instance.new("Frame")
	refletCarte.Position = UDim2.fromScale(0.06, 0.025)
	refletCarte.Size = UDim2.fromScale(0.88, 0.16)
	refletCarte.BackgroundColor3 = Color3.new(1, 1, 1)
	refletCarte.BackgroundTransparency = 0.88
	refletCarte.ZIndex = 23
	refletCarte.Parent = case
	arrondir(refletCarte, 12)
	-- bandeau du nom aux couleurs de l'œuf
	local bandeNom = Instance.new("Frame")
	bandeNom.AnchorPoint = Vector2.new(0.5, 0)
	bandeNom.Position = UDim2.fromScale(0.5, 0.675)
	bandeNom.Size = UDim2.fromScale(0.94, 0.155)
	bandeNom.BackgroundColor3 = oeuf.couleur
	bandeNom.BackgroundTransparency = 0.55
	bandeNom.ZIndex = 29
	bandeNom.Parent = case
	arrondir(bandeNom, 10)

	texte(case, "#" .. i, { Position = UDim2.fromScale(0.09, 0.055), Size = UDim2.fromScale(0.24, 0.09), ZIndex = 30, -- (bien dans le cadre)
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(220, 210, 240) })
	local badge = Instance.new("Frame")
	badge.AnchorPoint = Vector2.new(1, 0)
	badge.Position = UDim2.fromScale(0.93, 0.055)
	badge.Size = UDim2.fromScale(0.34, 0.12)
	badge.BackgroundColor3 = Color3.fromRGB(60, 170, 80)
	badge.ZIndex = 30
	badge.Parent = case
	arrondir(badge, 99)
	badge.Visible = false
	contour(badge, Color3.fromRGB(30, 20, 40), 2)
	local stockTexte = texte(badge, "", { Position = UDim2.fromScale(0.08, 0.1), Size = UDim2.fromScale(0.84, 0.8), ZIndex = 31 })

	texte(case, oeuf.nom, { Position = UDim2.fromScale(0.05, 0.69), Size = UDim2.fromScale(0.9, 0.13), ZIndex = 30 })
	local prix = Instance.new("Frame")
	prix.AnchorPoint = Vector2.new(0.5, 1)
	prix.Position = UDim2.fromScale(0.5, 0.96)
	prix.Size = UDim2.fromScale(0.8, 0.13)
	prix.BackgroundColor3 = Color3.fromRGB(255, 200, 60)
	prix.ZIndex = 30
	prix.Parent = case
	arrondir(prix, 99)
	contour(prix, Color3.fromRGB(130, 80, 10), 2)
	texte(prix, formaterPrix(oeuf.prix), { Position = UDim2.fromScale(0.05, 0.1), Size = UDim2.fromScale(0.9, 0.8), ZIndex = 31 })

	local voile = Instance.new("Frame")
	voile.Size = UDim2.fromScale(1, 1)
	voile.BackgroundColor3 = Color3.fromRGB(10, 8, 18)
	voile.BackgroundTransparency = 0.45
	voile.ZIndex = 29
	voile.Visible = false
	voile.Parent = case
	arrondir(voile, 16)

	local echelle = Instance.new("UIScale")
	echelle.Parent = case
	case.MouseEnter:Connect(function()
		tween(echelle, 0.12, { Scale = 1.05 })
	end)
	case.MouseLeave:Connect(function()
		tween(echelle, 0.12, { Scale = 1 })
	end)
	case.Activated:Connect(function()
		Sons.jouer("Clic")
		montrerDetail(cle)
		majBoutonAcheter()
	end)

	lignes[cle] = { case = case, stock = stockTexte, badge = badge, voile = voile, trait = trait, couleurTrait = trait.Color, numero = i }
end

local function rafraichirBoutique()
	local maintenant = workspace:GetServerTimeNow()
	local cycle = Config.cycleActuel(maintenant)
	local restant = math.max(0, (cycle + 1) * Config.DUREE_CYCLE - maintenant)
	minuterie.Text = Config.STOCK_ILLIMITE and "Always in stock" or string.format("New stock: %d:%02d", math.floor(restant / 60), math.floor(restant % 60))

	local stock = Config.stockDuCycle(cycle)
	local memeCycle = joueur:GetAttribute("CycleBoutique") == cycle
	for cle, ligne in lignes do
		local achats = memeCycle and (joueur:GetAttribute("Achats_" .. cle) or 0) or 0
		local reste = math.max(0, stock[cle] - achats)
		dernierStock[cle] = reste
		-- les œufs en stock passent devant
		local requis = Config.rebirthRequis(cle)
		local bloque = Config.rebirthsDe(joueur) < requis
		ligne.case.LayoutOrder = ligne.numero + ((reste > 0 and not bloque) and 0 or (bloque and 200 or 100))
		ligne.voile.Visible = reste == 0 or bloque
		if bloque then
			ligne.stock.Text = "R" .. requis
			ligne.badge.BackgroundColor3 = Color3.fromRGB(120, 80, 200)
		elseif reste > 0 then
			-- en vente : pas de pastille (plus propre), sauf si le stock est limité
			ligne.stock.Text = reste == math.huge and "" or ("x" .. reste)
			ligne.badge.BackgroundColor3 = Color3.fromRGB(60, 170, 80)
		else
			ligne.stock.Text = "SOLD OUT"
			ligne.badge.BackgroundColor3 = Color3.fromRGB(170, 60, 70)
		end
		ligne.badge.Visible = ligne.stock.Text ~= ""
	end
	majBoutonAcheter()
end

montrerDetail(choisi)

local function ouvrirBoutique(cleVoulue)
	if not boutique.Visible then
		Sons.jouer("OuvrirMenu")
	end
	rafraichirBoutique()
	-- on montre d'abord le meilleur œuf en stock qu'on peut se payer
	local argent = joueur:FindFirstChild("leaderstats") and joueur.leaderstats:FindFirstChild("Argent")
	local meilleur = nil
	for _, cle in Config.LISTE_OEUFS do
		if (dernierStock[cle] or 0) > 0 and Config.rebirthsDe(joueur) >= Config.rebirthRequis(cle)
			and (not argent or Config.OEUFS[cle].prix <= argent.Value) then
			meilleur = cle
		end
	end
	montrerDetail((typeof(cleVoulue) == "string" and Config.OEUFS[cleVoulue] and cleVoulue) or meilleur or choisi)
	majBoutonAcheter()
	liste.CanvasPosition = Vector2.zero
	boutique.Visible = true
	echelleBoutique.Scale = 0.8
	tween(echelleBoutique, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
end
remotes:WaitForChild("OuvrirBoutique").OnClientEvent:Connect(ouvrirBoutique)

-- zone dorée devant le stand : on entre dedans, la boutique s'ouvre ; on en sort, elle se ferme
task.spawn(function()
	-- la zone est rangée dans le modèle "ZoneLumineuse" du stand : on la cherche en profondeur,
	-- et on la recherche à chaque fois qu'elle disparaît (StreamingEnabled peut la retirer puis la renvoyer)
	local zone = nil
	local dedans = false
	while true do
		task.wait(0.15)
		if not zone or not zone.Parent then
			local stand = workspace:FindFirstChild("BoutiqueOeufs")
			zone = stand and stand:FindFirstChild("ZoneBoutique", true)
			if not zone then
				dedans = false
				continue
			end
		end
		local personnage = joueur.Character
		local racine = personnage and personnage:FindFirstChild("HumanoidRootPart")
		local estDedans = false
		if racine then
			local relatif = zone.CFrame:PointToObjectSpace(racine.Position)
			-- la zone est un cylindre couché : son axe est X (la hauteur)
			local distance = Vector2.new(relatif.Y, relatif.Z).Magnitude
			estDedans = distance < zone.Size.Y / 2 + 0.5 and relatif.X > -2 and relatif.X < 6
			-- demi-cercle collé à la boutique : seul le côté avant compte
			if zone:GetAttribute("DemiCercle") and relatif.Z > 0.5 then
				estDedans = false
			end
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
-- Rapide et fluide : l'œuf bouge une fois par niveau de rareté (1 = Commun, 2 = Peu commun, 3 = Rare...),
-- et à chaque secousse sa lueur prend la couleur de la rareté atteinte. Les gros tirages ont droit au grand spectacle.
local ORDRE_NOMS = { "Commun", "Peu commun", "Rare", "Épique", "Légendaire", "Mythique", "Divin", "Céleste", "Secret" }
local COULEURS_CONFETTIS = { Color3.fromRGB(255, 90, 100), Color3.fromRGB(255, 210, 70), Color3.fromRGB(90, 220, 120),
	Color3.fromRGB(80, 170, 255), Color3.fromRGB(200, 120, 255), Color3.fromRGB(255, 255, 255) }

local function cercle(parent, z, taille, couleur, transparence)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.45)
	f.Size = UDim2.fromScale(taille, taille)
	f.SizeConstraint = Enum.SizeConstraint.RelativeYY
	f.BackgroundColor3 = couleur
	f.BackgroundTransparency = transparence
	f.BorderSizePixel = 0
	f.ZIndex = z
	f.Parent = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = f
	return f
end

-- onde de couleur qui part de l'œuf
local function onde(couleur, taille)
	local o = cercle(ecran, 31, 0.3, couleur, 1)
	local trait = Instance.new("UIStroke")
	trait.Color = couleur
	trait.Thickness = 6
	trait.Parent = o
	tween(o, 0.4, { Size = UDim2.fromScale(taille, taille) })
	tween(trait, 0.4, { Transparency = 1, Thickness = 1 })
	Debris:AddItem(o, 0.45)
end

-- pluie de confettis
local function confettis(nombre, couleurPrincipale)
	for _ = 1, nombre do
		local c = Instance.new("Frame")
		c.AnchorPoint = Vector2.new(0.5, 0.5)
		c.Position = UDim2.fromScale(math.random(), -0.05 - math.random() * 0.2)
		c.Size = UDim2.fromOffset(math.random(8, 14), math.random(14, 22))
		c.BackgroundColor3 = math.random() < 0.4 and couleurPrincipale or COULEURS_CONFETTIS[math.random(1, #COULEURS_CONFETTIS)]
		c.BorderSizePixel = 0
		c.Rotation = math.random(0, 360)
		c.ZIndex = 36
		c.Parent = ecran
		local duree = 1.6 + math.random() * 1.2
		tween(c, duree, { Position = UDim2.fromScale(c.Position.X.Scale + (math.random() - 0.5) * 0.3, 1.1), Rotation = c.Rotation + math.random(-540, 540) },
			Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		Debris:AddItem(c, duree + 0.1)
	end
end

-- éclats de coquille qui volent quand l'œuf casse
local function eclats(couleur)
	for k = 1, 12 do
		local a = k / 12 * math.pi * 2 + math.random() * 0.4
		local e = Instance.new("Frame")
		e.AnchorPoint = Vector2.new(0.5, 0.5)
		e.Position = UDim2.fromScale(0.5, 0.45)
		e.Size = UDim2.fromOffset(math.random(14, 26), math.random(10, 20))
		e.BackgroundColor3 = couleur:Lerp(Color3.new(1, 1, 1), math.random() * 0.3)
		e.BorderSizePixel = 0
		e.Rotation = math.random(0, 360)
		e.ZIndex = 34
		e.Parent = ecran
		local coin = Instance.new("UICorner")
		coin.CornerRadius = UDim.new(0.3, 0)
		coin.Parent = e
		local d = 0.18 + math.random() * 0.15
		tween(e, 0.45, { Position = UDim2.fromScale(0.5 + math.cos(a) * d, 0.45 + math.sin(a) * d * 1.6 + 0.08), Rotation = e.Rotation + math.random(-300, 300),
			BackgroundTransparency = 1 })
		Debris:AddItem(e, 0.5)
	end
end

local function animerOuverture(nomPet, rarete, cleOeuf, enAttente, supprime)
	local infos = Config.RARETES[rarete] or Config.RARETES.Commun
	local ordre = infos.ordre
	local couleur = infos.couleur
	local couleurOeuf = Config.oeufInfos(cleOeuf) and Config.oeufInfos(cleOeuf).couleur or Color3.new(1, 1, 1)
	local rapide = (enAttente or 0) > 0 -- d'autres œufs attendent : on va plus vite
	boutique.Visible = false

	-- fond sombre : un clic n'importe où passe l'animation
	local fond = Instance.new("TextButton")
	fond.Name = "RevelationPet" -- les annonces passent tout en haut pendant ce temps (le pet ne cache plus le pseudo)
	-- un peu plus grand que l'écran : le voile sombre va jusque tout en bas
	fond.Position = UDim2.fromOffset(0, -60)
	fond.Size = UDim2.new(1, 0, 1, 160)
	fond.Text = ""
	fond.AutoButtonColor = false
	fond.BackgroundColor3 = Color3.fromRGB(8, 6, 16)
	fond.BackgroundTransparency = 1
	fond.ZIndex = 30
	fond.Parent = ecran
	local passer = false -- (on ne peut plus passer l'animation en cliquant : demandé)
	tween(fond, 0.18, { BackgroundTransparency = 0.45 })

	local halo = cercle(ecran, 30, 0.42, Color3.new(1, 1, 1), 1)
	local degradeHalo = Instance.new("UIGradient")
	degradeHalo.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(1, 1) })
	degradeHalo.Parent = halo

	local oeuf = Instance.new("Frame")
	oeuf.AnchorPoint = Vector2.new(0.5, 0.5)
	oeuf.Position = UDim2.fromScale(0.5, 0.45)
	oeuf.Size = UDim2.fromScale(0.3, 0.3)
	oeuf.SizeConstraint = Enum.SizeConstraint.RelativeYY
	oeuf.BackgroundTransparency = 1
	oeuf.ZIndex = 31
	oeuf.Parent = ecran
	dessinerGeode(oeuf, cleOeuf, 31)
	local echelleOeuf = Instance.new("UIScale")
	echelleOeuf.Scale = 0
	echelleOeuf.Parent = oeuf
	Sons.jouer("Pop")
	tween(echelleOeuf, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
	task.wait(rapide and 0.12 or 0.22)

	-- une secousse par niveau de rareté
	for i = 1, ordre do
		if passer then
			break
		end
		local c = Config.RARETES[ORDRE_NOMS[i]].couleur
		Sons.jouer("Secousse", 0.9 + i * 0.03)
		Sons.note(i)
		halo.BackgroundColor3 = c
		halo.BackgroundTransparency = 0.15
		onde(c, 0.5 + i * 0.05)
		echelleOeuf.Scale = 1.12 + i * 0.015
		tween(echelleOeuf, 0.18, { Scale = 1 + i * 0.015 })
		local force = 12 + i * 2
		tween(oeuf, 0.05, { Rotation = -force }).Completed:Wait()
		tween(oeuf, 0.07, { Rotation = force }).Completed:Wait()
		tween(oeuf, 0.05, { Rotation = 0 }).Completed:Wait()
		if i >= 5 then
			task.spawn(secouerCamera, 0.2, 0.3 + i * 0.1)
		end
		-- plus on monte, plus on fait durer le suspense (un tout petit peu)
		task.wait(rapide and 0.04 or (i >= 4 and 0.16 or 0.08))
	end

	-- l'œuf casse
	Sons.jouer("Craquement")
	eclats(couleurOeuf)
	tween(echelleOeuf, 0.12, { Scale = 1.35 })
	task.delay(0.12, function()
		oeuf:Destroy()
	end)
	local flash = Instance.new("Frame")
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = ordre >= 3 and couleur or Color3.new(1, 1, 1)
	flash.BackgroundTransparency = ordre >= 5 and 0 or 0.35
	flash.BorderSizePixel = 0
	flash.ZIndex = 35
	flash.Parent = ecran
	tween(flash, ordre >= 5 and 0.7 or 0.35, { BackgroundTransparency = 1 })
	Debris:AddItem(flash, 0.8)
	halo.BackgroundColor3 = couleur
	tween(halo, 0.3, { Size = UDim2.fromScale(0.75, 0.75), BackgroundTransparency = 0.2 })

	-- le grand spectacle pour les tirages rares
	local effet = Instance.new("ColorCorrectionEffect")
	effet.Parent = Lighting
	local heureAvant = Lighting.ClockTime
	local banniere
	if ordre >= 5 then
		-- tes sons : un pour les mythiques, un pour les secrets (et plus rares) ; sinon le son de gros tirage
		-- tes sons : secret, mythique (et divin / céleste), légendaire
		local cleSon = ordre >= 9 and "Secret" or (ordre >= 6 and "Mythique" or "Legendaire")
		Sons.jouer(cleSon)
		if not Sons.aSonPerso(cleSon) then
			-- pas de son à toi : on garde le gros tirage avec la fanfare
			Sons.jouer("Basse")
			task.delay(0.1, function()
				Sons.jouer("Fanfare")
			end)
		end
		task.spawn(secouerCamera, 0.5, 1 + ordre * 0.3)
		confettis(30 + ordre * 10, couleur)
		tween(effet, 0.6, { TintColor = couleur:Lerp(Color3.new(1, 1, 1), 0.6), Contrast = 0.15, Saturation = 0.25 })
		banniere = texte(ecran, string.upper(Config.en(rarete)) .. "!", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.13),
			Size = UDim2.fromScale(0.7, 0.13),
			TextColor3 = couleur,
			ZIndex = 37,
		})
		banniere.UIStroke.Thickness = 4
		local e = Instance.new("UIScale")
		e.Scale = 3
		e.Parent = banniere
		tween(e, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		if ordre >= 7 then
			task.spawn(meteorite, couleur)
		end
		if ordre >= 8 then
			tween(Lighting, 1, { ClockTime = 0 })
		end
	elseif ordre >= 3 then
		Sons.jouer("Revelation", 0.9 + ordre * 0.03)
		if ordre == 4 then
			confettis(25, couleur)
		end
	else
		Sons.jouer("Revelation", 0.8)
	end

	-- rayons qui tournent derrière le pet (Peu commun et plus)
	local rayons = {}
	if ordre >= 2 then
		local nombre = 8 + ordre * 2
		for k = 1, nombre do
			-- chaque rayon est dans un grand cadre carré centré sur le pet : on tourne le cadre
			local support = Instance.new("Frame")
			support.AnchorPoint = Vector2.new(0.5, 0.5)
			support.Position = UDim2.fromScale(0.5, 0.45)
			support.Size = UDim2.fromScale(1.3, 1.3)
			support.SizeConstraint = Enum.SizeConstraint.RelativeYY
			support.BackgroundTransparency = 1
			support.ZIndex = 30
			support.Parent = ecran
			local r = Instance.new("Frame")
			r.AnchorPoint = Vector2.new(0.5, 0)
			r.Position = UDim2.fromScale(0.5, 0.5)
			r.Size = UDim2.new(0, 10 + ordre * 3, 0.5, 0)
			r.BackgroundColor3 = couleur
			r.BorderSizePixel = 0
			r.ZIndex = 30
			r.Parent = support
			local d = Instance.new("UIGradient")
			d.Rotation = 90
			d.Transparency = NumberSequence.new(0.35, 1)
			d.Parent = r
			table.insert(rayons, { support, k / nombre * 360, r })
		end
	end

	-- le vrai pet en 3D qui apparaît
	local vuePet = Instance.new("ViewportFrame")
	vuePet.AnchorPoint = Vector2.new(0.5, 0.5)
	vuePet.Position = UDim2.fromScale(0.5, 0.42)
	vuePet.Size = UDim2.fromScale(0, 0)
	vuePet.SizeConstraint = Enum.SizeConstraint.RelativeYY
	vuePet.BackgroundTransparency = 1
	vuePet.ZIndex = 33
	vuePet.Ambient = Color3.fromRGB(175, 175, 185)
	vuePet.LightColor = Color3.fromRGB(255, 250, 240)
	vuePet.LightDirection = Vector3.new(-1, -1.5, -1)
	vuePet.Parent = ecran
	local infosPet = Config.PETS_PAR_NOM[nomPet]
	local modelePet = ModelesPets.creer(infosPet and infosPet.couleur or couleur, 1, infosPet and infosPet.forme or "chat", infosPet)
	modelePet.Parent = vuePet
	local cameraPet = Instance.new("Camera")
	cameraPet.FieldOfView = 40
	cameraPet.CFrame = CFrame.lookAt(Vector3.new(0, 3.6, -10), Vector3.new(0, 2.6, 0))
	cameraPet.Parent = vuePet
	vuePet.CurrentCamera = cameraPet
	tween(vuePet, 0.35, { Size = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back)
	local angle = -0.6
	local animation = RunService.RenderStepped:Connect(function(dt)
		angle += dt * 1.6
		ModelesPets.animer(modelePet, CFrame.Angles(0, math.sin(angle) * 0.7, 0), os.clock(), 0, 0)
		for _, r in rayons do
			r[1].Rotation = r[2] + os.clock() * 25
		end
	end)

	-- la taille du pet (Mini, Géant, Titan...) en grand si elle est spéciale
	local texteTaille
	if infosPet and infosPet.nomTaille ~= "" then
		local grosse = infosPet.taille >= 1.8
		texteTaille = texte(ecran, string.upper(infosPet.nomTaille), {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, ordre >= 5 and 0.25 or 0.18),
			Size = UDim2.fromScale(grosse and 0.4 or 0.25, grosse and 0.09 or 0.06),
			TextColor3 = grosse and Color3.fromRGB(255, 130, 60) or Color3.fromRGB(180, 220, 255),
			ZIndex = 37,
		})
		local e = Instance.new("UIScale")
		e.Scale = 0
		e.Parent = texteTaille
		tween(e, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		if grosse then
			Sons.jouer("Basse")
			task.spawn(secouerCamera, 0.4, infosPet.taille * 0.8)
		end
	end

	local nom = texte(ecran, nomPet, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.71),
		Size = UDim2.fromScale(0.5, 0.08),
		ZIndex = 34,
	})
	local etiquette = texte(ecran, string.upper(Config.en(rarete)), {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.785),
		Size = UDim2.fromScale(0.3, 0.05),
		TextColor3 = couleur,
		ZIndex = 34,
	})
	-- pet supprimé automatiquement (réglage du Sac) : on l'écrit en rouge, l'animation est plus courte
	local texteSupprime
	if supprime then
		texteSupprime = texte(ecran, "AUTO-DELETED", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.84),
			Size = UDim2.fromScale(0.26, 0.045),
			TextColor3 = Color3.fromRGB(255, 90, 90),
			ZIndex = 34,
		})
		vuePet.ImageTransparency = 0.5
	end
	for _, t in { nom, etiquette } do
		local e = Instance.new("UIScale")
		e.Scale = 0
		e.Parent = t
		tween(e, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end

	-- temps d'affichage : court pour un commun, plus long pour un gros tirage (on ne peut pas passer)
	passer = false
	local duree = (0.9 + ordre * 0.3) * (rapide and 0.5 or 1) * (supprime and 0.6 or 1)
	local fin = os.clock() + duree
	while os.clock() < fin and not passer do
		task.wait()
	end

	-- on range tout en douceur
	for _, objet in { nom, etiquette, banniere, texteTaille, texteSupprime } do
		if objet then
			tween(objet, 0.2, { TextTransparency = 1 })
			Debris:AddItem(objet, 0.25)
		end
	end
	for _, r in rayons do
		tween(r[3], 0.2, { BackgroundTransparency = 1 })
		Debris:AddItem(r[1], 0.25)
	end
	tween(vuePet, 0.2, { Size = UDim2.fromScale(0, 0) })
	tween(halo, 0.2, { BackgroundTransparency = 1 })
	Debris:AddItem(halo, 0.25)
	task.delay(0.25, function()
		animation:Disconnect()
		vuePet:Destroy()
	end)
	tween(fond, 0.25, { BackgroundTransparency = 1 })
	Debris:AddItem(fond, 0.3)
	tween(effet, 0.6, { TintColor = Color3.new(1, 1, 1), Contrast = 0, Saturation = 0 })
	Debris:AddItem(effet, 0.7)
	if ordre >= 8 then
		tween(Lighting, 1.2, { ClockTime = heureAvant })
	end
	task.wait(0.2)
end

-- Les ouvertures passent une par une, même si on achète vite (et plus vite quand il y en a plusieurs)
local file = {}
local enCours = false
remotes:WaitForChild("OeufOuvert").OnClientEvent:Connect(function(nomPet, rarete, cleOeuf, supprime)
	table.insert(file, { nomPet, rarete, cleOeuf, supprime })
	if enCours then
		return
	end
	enCours = true
	while #file > 0 do
		local suivant = table.remove(file, 1)
		local ok, erreur = pcall(animerOuverture, suivant[1], suivant[2], suivant[3], #file, suivant[4])
		if not ok then
			warn("Animation d'ouverture :", erreur)
		end
	end
	enCours = false
end)

-- ===== Messages dans le chat =====
local TextChatService = game:GetService("TextChatService")
remotes:WaitForChild("MessageChat").OnClientEvent:Connect(function(message, important)
	local canaux = TextChatService:FindFirstChild("TextChannels")
	local general = canaux and canaux:FindFirstChild("RBXGeneral")
	if general then
		-- les serveurs envoient soit une couleur, soit « important » (vrai / faux)
		local couleur = important and "#B48CFF" or "#FFD84A"
		if typeof(important) == "Color3" then
			couleur = "#" .. important:ToHex()
		end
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
		Size = UDim2.fromScale(0.54, 0.54), Rotation = 45, BackgroundColor3 = Color3.fromRGB(235, 80, 70) })
	ui("UICorner", toit, { CornerRadius = UDim.new(0, 4) })
	local murs = ui("Frame", parent, { Position = UDim2.fromScale(0.2, 0.45), Size = UDim2.fromScale(0.6, 0.45),
		BackgroundColor3 = Color3.fromRGB(255, 240, 210) })
	ui("UICorner", murs, { CornerRadius = UDim.new(0, 4) })
	local porte = ui("Frame", murs, { Position = UDim2.fromScale(0.38, 0.38), Size = UDim2.fromScale(0.26, 0.62),
		BackgroundColor3 = Color3.fromRGB(150, 95, 55) })
	ui("UICorner", porte, { CornerRadius = UDim.new(0, 3) })
	local fenetre = ui("Frame", murs, { Position = UDim2.fromScale(0.08, 0.2), Size = UDim2.fromScale(0.22, 0.3),
		BackgroundColor3 = Color3.fromRGB(140, 215, 255) })
	ui("UICorner", fenetre, { CornerRadius = UDim.new(0, 2) })
end

-- icône du sac à dos : un vrai petit sac cartoon (contour foncé, dégradé, poche avant, bretelles, boucle dorée, reflet)
local function iconeSac(parent)
	local TRAIT = Color3.fromRGB(38, 30, 66)
	local function forme(p, props, z, coin, trait)
		props.ZIndex = z
		local f = ui("Frame", p, props)
		if coin then
			ui("UICorner", f, { CornerRadius = coin })
		end
		if trait then
			ui("UIStroke", f, { Color = TRAIT, Thickness = trait, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
		end
		return f
	end
	-- poignée du haut
	local anse = forme(parent, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.02), Size = UDim2.fromScale(0.34, 0.26),
		BackgroundTransparency = 1 }, 22, UDim.new(0.5, 0))
	ui("UIStroke", anse, { Color = TRAIT, Thickness = 5 })
	-- bretelles qui dépassent sur les côtés
	for _, x in { 0.08, 0.8 } do
		forme(parent, { Position = UDim2.fromScale(x, 0.3), Size = UDim2.fromScale(0.12, 0.5), BackgroundColor3 = Color3.fromRGB(150, 85, 45) }, 22, UDim.new(0.5, 0), 2.5)
	end
	-- le corps du sac
	local corps = forme(parent, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.18), Size = UDim2.fromScale(0.7, 0.8),
		BackgroundColor3 = Color3.new(1, 1, 1) }, 23, UDim.new(0.32, 0), 3)
	ui("UIGradient", corps, { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 190, 100), Color3.fromRGB(235, 115, 50)) })
	-- rabat arrondi en haut
	local rabat = forme(corps, { Position = UDim2.fromScale(0, 0), Size = UDim2.fromScale(1, 0.42), BackgroundColor3 = Color3.new(1, 1, 1) }, 24, UDim.new(0.45, 0), 2.5)
	ui("UIGradient", rabat, { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 215, 140), Color3.fromRGB(250, 150, 70)) })
	-- poche avant
	local poche = forme(corps, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.92), Size = UDim2.fromScale(0.72, 0.36),
		BackgroundColor3 = Color3.fromRGB(110, 200, 255) }, 24, UDim.new(0.35, 0), 2.5)
	forme(poche, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.22), Size = UDim2.fromScale(0.7, 0.1),
		BackgroundColor3 = Color3.fromRGB(50, 130, 210), BackgroundTransparency = 0.2 }, 25, UDim.new(1, 0))
	-- boucle dorée sur le rabat
	forme(corps, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.26, 0.15),
		BackgroundColor3 = Color3.fromRGB(255, 215, 80) }, 25, UDim.new(0.35, 0), 2)
	-- petit reflet
	forme(corps, { Position = UDim2.fromScale(0.14, 0.1), Size = UDim2.fromScale(0.16, 0.1), BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.35 }, 26, UDim.new(1, 0))
end

-- ----- Colonne de gauche : l'argent en haut, puis les boutons ronds en 2 colonnes -----
local TAILLE_BOUTON = 92
local ESPACE = 14
local NB_BOUTONS = 7
local RANGEES = math.ceil(NB_BOUTONS / 2)
local LARGEUR_GAUCHE = TAILLE_BOUTON * 2 + ESPACE
local HAUTEUR_BOUTONS = RANGEES * (TAILLE_BOUTON + 14) + (RANGEES - 1) * ESPACE
local gauche = ui("Frame", ecran, { Name = "Gauche", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.46, 0),
	Size = UDim2.fromOffset(LARGEUR_GAUCHE, 58 + HAUTEUR_BOUTONS + 84), BackgroundTransparency = 1, ZIndex = 20 })
-- sur petit écran (téléphone), tout rapetisse pour ne rien cacher
local echelleGauche = ui("UIScale", gauche)
local function adapterGauche()
	local camera = workspace.CurrentCamera
	if camera then
		local taille = camera.ViewportSize
		-- même place qu'avant ; on garde juste assez de marge pour les points P au-dessus et le logo des événements en bas
		echelleGauche.Scale = math.clamp(math.min((taille.Y - 230) / gauche.Size.Y.Offset, taille.X * 0.3 / LARGEUR_GAUCHE), 0.42, 1)
	end
end
adapterGauche()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(adapterGauche)

local barre = ui("Frame", gauche, { Name = "Boutons", Position = UDim2.fromOffset(0, 58),
	Size = UDim2.fromOffset(LARGEUR_GAUCHE, HAUTEUR_BOUTONS), BackgroundTransparency = 1, ZIndex = 20 })
ui("UIGridLayout", barre, { CellSize = UDim2.fromOffset(TAILLE_BOUTON, TAILLE_BOUTON + 14), CellPadding = UDim2.fromOffset(ESPACE, ESPACE),
	SortOrder = Enum.SortOrder.LayoutOrder })

-- contour sombre autour de chaque forme d'une icône : style dessin animé
local function contourIcone(zone, couleur)
	for _, objet in zone:GetDescendants() do
		if objet:IsA("Frame") and objet.BackgroundTransparency < 1 and not objet:FindFirstChildOfClass("UIStroke") then
			ui("UIStroke", objet, { Color = couleur, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
		end
	end
end

-- bouton rond et bombé : bulle colorée, anneau clair, grosse icône et nom écrit par-dessus le bas de la bulle
local function boutonHUD(ordre, nom, couleur, dessiner, action)
	local case = ui("Frame", barre, { LayoutOrder = ordre, BackgroundTransparency = 1, ZIndex = 20 })
	local bouton = ui("TextButton", case, { Size = UDim2.fromOffset(TAILLE_BOUTON, TAILLE_BOUTON), BackgroundColor3 = Color3.new(1, 1, 1),
		Text = "", AutoButtonColor = false, ZIndex = 20 })
	rond(bouton)
	local sombre = couleur:Lerp(Color3.fromRGB(10, 20, 50), 0.6)
	ui("UIGradient", bouton, { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, couleur:Lerp(Color3.new(1, 1, 1), 0.45)),
		ColorSequenceKeypoint.new(0.55, couleur),
		ColorSequenceKeypoint.new(1, couleur:Lerp(Color3.new(0, 0, 0), 0.22)),
	}) })
	ui("UIStroke", bouton, { Color = sombre, Thickness = 3.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	-- anneau intérieur plus clair
	local anneau = ui("Frame", bouton, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.86),
		BackgroundTransparency = 1, ZIndex = 20 })
	rond(anneau)
	ui("UIStroke", anneau, { Color = couleur:Lerp(Color3.new(1, 1, 1), 0.55), Thickness = 2.5, Transparency = 0.25 })
	-- reflet brillant en haut à gauche
	local reflet = ui("Frame", bouton, { Position = UDim2.fromScale(0.2, 0.1), Size = UDim2.fromScale(0.32, 0.16), Rotation = -20,
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.55, ZIndex = 21 })
	rond(reflet)
	local zone = ui("Frame", bouton, { Position = UDim2.fromScale(0.17, 0.1), Size = UDim2.fromScale(0.66, 0.66), BackgroundTransparency = 1, ZIndex = 22 })
	dessiner(zone)
	contourIcone(zone, sombre)
	for _, objet in zone:GetDescendants() do
		if objet:IsA("GuiObject") then
			objet.ZIndex = math.max(objet.ZIndex, 22)
		end
	end
	local etiquette = texte(case, nom, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, TAILLE_BOUTON - 22),
		Size = UDim2.fromOffset(TAILLE_BOUTON - 2, 30), ZIndex = 25 })
	etiquette.UIStroke.Color = sombre
	etiquette.UIStroke.Thickness = 3

	local echelle = ui("UIScale", case)
	local function survol(actif)
		tween(echelle, 0.12, { Scale = actif and 1.08 or 1 })
	end
	bouton.MouseEnter:Connect(function()
		survol(true)
	end)
	bouton.MouseLeave:Connect(function()
		survol(false)
	end)
	-- la bulle respire très doucement
	task.spawn(function()
		local decale = ordre * 0.7
		while bouton.Parent do
			anneau.Rotation = math.sin(os.clock() * 2 + decale) * 4
			zone.Position = UDim2.fromScale(0.17, 0.1 + math.sin(os.clock() * 2.2 + decale) * 0.015)
			task.wait(0.05)
		end
	end)
	bouton.Activated:Connect(function()
		Sons.jouer("Clic")
		tween(echelle, 0.06, { Scale = 0.88 }).Completed:Wait()
		tween(echelle, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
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

-- ----- Argent : en haut de la colonne de gauche, petit et bien centré -----
local barreArgent = ui("Frame", gauche, { Name = "Argent", Position = UDim2.fromOffset(0, -22), Size = UDim2.new(1, 0, 0, 44), -- (remonté : la pastille $/s ne touche plus les boutons)
	BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 20 })
ui("UICorner", barreArgent, { CornerRadius = UDim.new(1, 0) })
degrade(barreArgent, Color3.fromRGB(60, 52, 90), Color3.fromRGB(30, 26, 48))
ui("UIStroke", barreArgent, { Color = Color3.fromRGB(255, 205, 70), Thickness = 2.5 })
local piece = ui("Frame", barreArgent, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0),
	Size = UDim2.fromOffset(36, 36), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 21 })
rond(piece)
degrade(piece, Color3.fromRGB(255, 240, 150), Color3.fromRGB(220, 140, 20), 45)
ui("UIStroke", piece, { Color = Color3.fromRGB(150, 90, 10), Thickness = 2 })
local centrePiece = ui("Frame", piece, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.66, 0.66), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 22 })
rond(centrePiece)
degrade(centrePiece, Color3.fromRGB(230, 160, 30), Color3.fromRGB(255, 230, 120), 45)
texte(centrePiece, "$", { Size = UDim2.fromScale(1, 1), TextColor3 = Color3.fromRGB(255, 250, 220), ZIndex = 23 })
-- le montant est centré dans la place qui reste à droite de la pièce
local montant = texte(barreArgent, "0", { Position = UDim2.new(0, 46, 0.2, 0), Size = UDim2.new(1, -58, 0.66, 0),
	TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 21 })

-- tes points P (pièce violette) juste au-dessus de l'argent : 1 par minute de jeu, pour les bonus permanents
local badgePoints = ui("Frame", gauche, { Name = "Points", Position = UDim2.new(0, 4, 0, -60), Size = UDim2.fromOffset(96, 30),
	BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 20 })
ui("UICorner", badgePoints, { CornerRadius = UDim.new(1, 0) })
degrade(badgePoints, Color3.fromRGB(70, 50, 110), Color3.fromRGB(40, 28, 66))
ui("UIStroke", badgePoints, { Color = Color3.fromRGB(170, 110, 255), Thickness = 2 })
-- logo des P : pièce-chronomètre violette (les P viennent du temps de jeu)
local pieceP = ui("Frame", badgePoints, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 2, 0.55, 0), Size = UDim2.fromOffset(25, 25), ZIndex = 21 })
PieceP.dessiner(pieceP, 21)
local textePoints = texte(badgePoints, "0", { Position = UDim2.new(0, 30, 0.24, 0), Size = UDim2.new(1, -38, 0.62, 0), ZIndex = 21 }) -- (un peu plus bas : le chiffre était trop haut)
task.spawn(function()
	local p = joueur:WaitForChild("Points", 60)
	if p then
		textePoints.Text = tostring(p.Value)
		p.Changed:Connect(function(v)
			textePoints.Text = tostring(v)
		end)
	end
end)

-- petit badge « x2 » à côté de l'argent quand un boost est actif (roulette) ou avec le pass
local badgeBoost = ui("Frame", gauche, { Name = "Boost", Position = UDim2.new(1, 8, 0, 4), Size = UDim2.fromOffset(120, 36),
	BackgroundColor3 = Color3.new(1, 1, 1), Visible = false, ZIndex = 20 })
ui("UICorner", badgeBoost, { CornerRadius = UDim.new(1, 0) })
degrade(badgeBoost, Color3.fromRGB(110, 240, 160), Color3.fromRGB(30, 160, 90))
ui("UIStroke", badgeBoost, { Color = Color3.fromRGB(15, 80, 45), Thickness = 2.5 })
local texteBoost = texte(badgeBoost, "", { Position = UDim2.fromScale(0.06, 0.2), Size = UDim2.fromScale(0.88, 0.68), ZIndex = 21 })
task.spawn(function()
	while true do
		local fin = joueur:GetAttribute("BoostArgent") or 0
		local reste = fin - workspace:GetServerTimeNow()
		if reste > 0 then
			badgeBoost.Visible = true
			texteBoost.Text = string.format("x2 $  %d:%02d", math.floor(reste / 60), math.floor(reste % 60))
		elseif joueur:GetAttribute("PassArgent") then
			badgeBoost.Visible = true
			texteBoost.Text = "x2 $  PASS"
		else
			badgeBoost.Visible = false
		end
		task.wait(1)
	end
end)

local function formaterArgent(n)
	return Config.abreger(n)
end

task.spawn(function()
	local argent = joueur:WaitForChild("leaderstats", math.huge):WaitForChild("Argent", math.huge)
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

-- argent par seconde : petite pastille verte sous l'argent
local pastilleRevenu = ui("Frame", gauche, { Name = "Revenu", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 25),
	Size = UDim2.fromOffset(150, 27), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 22 })
ui("UICorner", pastilleRevenu, { CornerRadius = UDim.new(1, 0) })
degrade(pastilleRevenu, Color3.fromRGB(130, 240, 140), Color3.fromRGB(50, 170, 80))
ui("UIStroke", pastilleRevenu, { Color = Color3.fromRGB(20, 80, 35), Thickness = 2.5 })
-- texte bien centré, gros et blanc avec un contour vert foncé : lisible sur n'importe quel fond
local texteRevenu = texte(pastilleRevenu, "+0 $/s", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.54), Size = UDim2.fromScale(0.86, 0.8),
	TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center, TextColor3 = Color3.new(1, 1, 1), ZIndex = 23 })
do
	local contour = texteRevenu:FindFirstChildOfClass("UIStroke") or ui("UIStroke", texteRevenu, {})
	contour.Color = Color3.fromRGB(15, 70, 30)
	contour.Thickness = 2
end
local function majRevenu()
	texteRevenu.Text = "+" .. formaterArgent(joueur:GetAttribute("ArgentParSeconde") or 0) .. " $/s"
end
joueur:GetAttributeChangedSignal("ArgentParSeconde"):Connect(majRevenu)
majRevenu()

-- ----- Prochain objectif : un petit guide sous les boutons (pas une quête, juste le prochain cap) -----
local objectif = ui("Frame", gauche, { Name = "Objectif", Position = UDim2.fromOffset(0, 58 + HAUTEUR_BOUTONS + 10), Size = UDim2.new(1, 0, 0, 72),
	BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 20 })
ui("UICorner", objectif, { CornerRadius = UDim.new(0, 14) })
degrade(objectif, Color3.fromRGB(70, 60, 110), Color3.fromRGB(36, 30, 58))
local traitObjectif = ui("UIStroke", objectif, { Color = Color3.fromRGB(150, 120, 255), Thickness = 2.5 })
local titreObjectif = texte(objectif, "NEXT GOAL", { Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 13), ZIndex = 21,
	TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(190, 175, 255) })
local texteObjectif = texte(objectif, "", { Position = UDim2.fromOffset(10, 19), Size = UDim2.new(1, -20, 0, 26), ZIndex = 21,
	TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true })
local fondJauge = ui("Frame", objectif, { Position = UDim2.new(0, 10, 1, -22), Size = UDim2.new(1, -20, 0, 15),
	BackgroundColor3 = Color3.fromRGB(20, 16, 34), ZIndex = 21 })
ui("UICorner", fondJauge, { CornerRadius = UDim.new(1, 0) })
local jauge = ui("Frame", fondJauge, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 22 })
ui("UICorner", jauge, { CornerRadius = UDim.new(1, 0) })
local degradeJauge = degrade(jauge, Color3.fromRGB(255, 220, 90), Color3.fromRGB(255, 150, 40), 0)
local texteJauge = texte(fondJauge, "", { Position = UDim2.fromScale(0, 0.05), Size = UDim2.fromScale(1, 0.9), ZIndex = 23 })

-- choisit le cap le plus utile : l'œuf débloqué le moins cher qu'on ne peut pas encore se payer,
-- sinon le rebirth (qui débloque les œufs suivants)
local function majObjectif()
	local stats = joueur:FindFirstChild("leaderstats")
	local argent = stats and stats:FindFirstChild("Argent")
	if not argent then
		return
	end
	local rebirths = Config.rebirthsDe(joueur)
	local cible, nomCible, prochainBloque = nil, nil, nil
	for _, cle in Config.LISTE_OEUFS do
		local oeuf = Config.OEUFS[cle]
		if rebirths < Config.rebirthRequis(cle) then
			prochainBloque = prochainBloque or cle
		elseif oeuf.prix > argent.Value and not cible then
			cible, nomCible = oeuf.prix, "Buy: " .. oeuf.nom
		end
	end
	local prixR = Config.prixRebirth(rebirths)
	if not cible or (prochainBloque and prixR <= argent.Value) then
		cible = prixR
		if argent.Value >= prixR then
			titreObjectif.Text = "REBIRTH READY!"
		else
			titreObjectif.Text = "NEXT GOAL"
		end
		nomCible = "Rebirth " .. (rebirths + 1) .. (prochainBloque and (": unlocks " .. Config.OEUFS[prochainBloque].nom) or "")
		traitObjectif.Color = Color3.fromRGB(255, 120, 200)
		degradeJauge.Color = ColorSequence.new(Color3.fromRGB(255, 150, 220), Color3.fromRGB(200, 80, 255))
	else
		titreObjectif.Text = "NEXT GOAL"
		traitObjectif.Color = Color3.fromRGB(150, 120, 255)
		degradeJauge.Color = ColorSequence.new(Color3.fromRGB(255, 220, 90), Color3.fromRGB(255, 150, 40))
	end
	texteObjectif.Text = nomCible
	texteJauge.Text = formaterArgent(math.min(argent.Value, cible)) .. " / " .. formaterArgent(cible)
	tween(jauge, 0.3, { Size = UDim2.fromScale(math.clamp(argent.Value / cible, 0, 1), 1) })
end
task.spawn(function()
	local stats = joueur:WaitForChild("leaderstats", math.huge)
	stats:WaitForChild("Argent", math.huge).Changed:Connect(majObjectif)
	local r = stats:WaitForChild("Rebirths", 10)
	if r then
		r.Changed:Connect(majObjectif)
	end
	majObjectif()
end)

-- bon retour : ce que tes pets ont gagné pendant ton absence
task.spawn(function()
	local gain
	for _ = 1, 40 do
		gain = joueur:GetAttribute("GainHorsLigne")
		if gain then
			break
		end
		task.wait(0.5)
	end
	if not gain or gain <= 0 then
		return
	end
	task.wait(3)
	local absence = joueur:GetAttribute("AbsenceSecondes") or 0
	local heures, minutes = math.floor(absence / 3600), math.floor((absence % 3600) / 60)
	local duree = heures > 0 and (heures .. " h " .. minutes .. " min") or (minutes .. " min")
	local carteRetour = ui("Frame", ecran, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(440, 230),
		BackgroundColor3 = Color3.fromRGB(255, 248, 236), ZIndex = 70 })
	ui("UICorner", carteRetour, { CornerRadius = UDim.new(0, 26) })
	ui("UIStroke", carteRetour, { Color = Color3.fromRGB(38, 30, 66), Thickness = 5 })
	local bandeau = ui("Frame", carteRetour, { Size = UDim2.new(1, 0, 0, 64), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 71 })
	ui("UICorner", bandeau, { CornerRadius = UDim.new(0, 26) })
	degrade(bandeau, Color3.fromRGB(255, 205, 90), Color3.fromRGB(255, 150, 50))
	texte(bandeau, "WELCOME BACK!", { Position = UDim2.fromScale(0.05, 0.15), Size = UDim2.fromScale(0.9, 0.7), ZIndex = 72 })
	local t1 = texte(carteRetour, "While you were away (" .. duree .. "), your cash machine collected:", { Position = UDim2.new(0.06, 0, 0, 76), Size = UDim2.new(0.88, 0, 0, 30),
		TextColor3 = Color3.fromRGB(90, 80, 120), ZIndex = 71 })
	local trait = t1:FindFirstChildOfClass("UIStroke")
	if trait then
		trait.Enabled = false
	end
	texte(carteRetour, "+" .. formaterArgent(gain) .. " $", { Position = UDim2.new(0.1, 0, 0, 108), Size = UDim2.new(0.8, 0, 0, 52), TextColor3 = Color3.fromRGB(90, 220, 100), ZIndex = 71 })
	local ok = ui("TextButton", carteRetour, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(160, 44),
		BackgroundColor3 = Color3.fromRGB(90, 205, 120), Text = "", ZIndex = 71 })
	ui("UICorner", ok, { CornerRadius = UDim.new(0.4, 0) })
	ui("UIStroke", ok, { Color = Color3.fromRGB(38, 30, 66), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	texte(ok, "AWESOME!", { Position = UDim2.fromScale(0.08, 0.15), Size = UDim2.fromScale(0.84, 0.7), ZIndex = 72 })
	local e = ui("UIScale", carteRetour, { Scale = 0 })
	tween(e, 0.4, { Scale = echelleTelephone() }, Enum.EasingStyle.Back)
	Sons.jouer("Fanfare")
	ok.Activated:Connect(function()
		Sons.jouer("Achat")
		tween(e, 0.2, { Scale = 0 })
		Debris:AddItem(carteRetour, 0.25)
	end)
end)

-- parcours fini : récompense, ou temps à attendre avant la prochaine
remotes:WaitForChild("ParcoursFini").OnClientEvent:Connect(function(cle, gain, minutesBoost, donne, attente)
	if not donne then
		local minutes, secondes = math.floor((attente or 0) / 60), math.floor((attente or 0) % 60)
		notifier(string.format("%s obby already done: new reward in %d:%02d", Config.en(cle), minutes, secondes), Color3.fromRGB(255, 200, 120))
		return
	end
	Sons.jouer("Fanfare")
	notifier(Config.en(cle) .. " obby complete!", Color3.fromRGB(255, 215, 70))
	notifier("+" .. formaterArgent(gain) .. " $" .. ((minutesBoost or 0) > 0 and ("  and  x2 money for " .. minutesBoost .. " min") or ""),
		Color3.fromRGB(120, 255, 140))
end)

-- ----- Sac à dos : onglets Pets et Reliques, style cartoon -----
-- Pets : prendre en main, verrouiller ses favoris (un pet verrouillé ne peut pas être supprimé),
-- mode suppression, et suppression automatique de certaines raretés à l'ouverture des œufs.
-- Reliques : poser sur un présentoir, retirer, vendre, rareté minimum gardée, tout vendre.
local HttpService = game:GetService("HttpService")
local function formaterDollars(n)
	return formaterArgent(n) .. " $"
end
local ModelesReliques = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModelesReliques"))
local CONTOUR = Color3.fromRGB(38, 30, 66) -- contour foncé épais : le look « dessin animé »
local CREME = Color3.fromRGB(255, 248, 236)

local function contourCartoon(objet, epaisseur, couleur)
	return ui("UIStroke", objet, { Color = couleur or CONTOUR, Thickness = epaisseur or 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

-- petit bouton arrondi et gonflé (ombre dessous, reflet dessus)
local function boutonCartoon(parent, contenu, couleur, props)
	local b = ui("TextButton", parent, { BackgroundColor3 = couleur, Text = "", AutoButtonColor = false, ZIndex = (props and props.ZIndex) or 25 })
	for cle, valeur in props or {} do
		b[cle] = valeur
	end
	ui("UICorner", b, { CornerRadius = UDim.new(0.35, 0) })
	contourCartoon(b, 2.5)
	degrade(b, couleur:Lerp(Color3.new(1, 1, 1), 0.25), couleur:Lerp(Color3.new(0, 0, 0), 0.12))
	local reflet = ui("Frame", b, { Position = UDim2.fromScale(0.1, 0.1), Size = UDim2.fromScale(0.8, 0.28), BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.6, ZIndex = b.ZIndex + 1 })
	ui("UICorner", reflet, { CornerRadius = UDim.new(1, 0) })
	local t = texte(b, contenu, { Size = UDim2.fromScale(0.9, 0.72), Position = UDim2.fromScale(0.05, 0.14), ZIndex = b.ZIndex + 2 })
	b.MouseButton1Down:Connect(function()
		tween(b, 0.06, { Size = b.Size - UDim2.fromOffset(2, 2) })
	end)
	b.MouseButton1Up:Connect(function()
		tween(b, 0.1, { Size = b.Size + UDim2.fromOffset(2, 2) })
	end)
	return b, t
end

-- icône cadenas (favori verrouillé)
local function iconeCadenas(parent, ferme, z)
	local zone = ui("Frame", parent, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z })
	local anse = ui("Frame", zone, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(ferme and 0.5 or 0.62, 0.08), Size = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1, ZIndex = z })
	rond(anse)
	ui("UIStroke", anse, { Color = Color3.fromRGB(150, 155, 170), Thickness = 3 })
	local corps = ui("Frame", zone, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.95), Size = UDim2.fromScale(0.78, 0.55),
		BackgroundColor3 = ferme and Color3.fromRGB(255, 200, 60) or Color3.fromRGB(190, 190, 200), ZIndex = z + 1 })
	ui("UICorner", corps, { CornerRadius = UDim.new(0.25, 0) })
	contourCartoon(corps, 2)
	local trou = ui("Frame", corps, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.2, 0.36),
		BackgroundColor3 = CONTOUR, ZIndex = z + 2 })
	rond(trou)
	return zone
end

-- icône poubelle
local function iconePoubelle(parent, z)
	local zone = ui("Frame", parent, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z })
	local couvercle = ui("Frame", zone, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.1), Size = UDim2.fromScale(0.8, 0.14),
		BackgroundColor3 = Color3.fromRGB(235, 240, 250), ZIndex = z + 1 })
	ui("UICorner", couvercle, { CornerRadius = UDim.new(0.4, 0) })
	contourCartoon(couvercle, 2)
	local poignee = ui("Frame", zone, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.02), Size = UDim2.fromScale(0.3, 0.12),
		BackgroundColor3 = Color3.fromRGB(235, 240, 250), ZIndex = z })
	ui("UICorner", poignee, { CornerRadius = UDim.new(0.4, 0) })
	contourCartoon(poignee, 2)
	local bac = ui("Frame", zone, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.28), Size = UDim2.fromScale(0.64, 0.66),
		BackgroundColor3 = Color3.fromRGB(235, 240, 250), ZIndex = z + 1 })
	ui("UICorner", bac, { CornerRadius = UDim.new(0.2, 0) })
	contourCartoon(bac, 2)
	for k = 1, 3 do
		ui("Frame", bac, { Position = UDim2.fromScale(0.18 + (k - 1) * 0.27, 0.15), Size = UDim2.fromScale(0.1, 0.7), BackgroundColor3 = Color3.fromRGB(160, 170, 190),
			BorderSizePixel = 0, ZIndex = z + 2 })
	end
	return zone
end

local sac = ui("Frame", ecran, { Name = "Sac", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.6, 0.72), BackgroundColor3 = Color3.new(1, 1, 1), Visible = false, ZIndex = 20 })
ui("UICorner", sac, { CornerRadius = UDim.new(0, 28) })
degrade(sac, Color3.fromRGB(150, 215, 255), Color3.fromRGB(110, 160, 245))
contourCartoon(sac, 5)
ui("UIAspectRatioConstraint", sac, { AspectRatio = 1.45 })
-- motif de pois clairs en fond (doux et mignon)
for k = 0, 23 do
	local pois = ui("Frame", sac, { Position = UDim2.fromScale(0.04 + (k % 6) * 0.17 + (math.floor(k / 6) % 2) * 0.085, 0.2 + math.floor(k / 6) * 0.2),
		Size = UDim2.fromScale(0.035, 0.05), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.82, ZIndex = 20 })
	rond(pois)
end

-- en-tête : grosse étiquette avec le sac dessiné
local enteteSac = ui("Frame", sac, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.0), Size = UDim2.fromScale(0.42, 0.13),
	BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 26 })
ui("UICorner", enteteSac, { CornerRadius = UDim.new(0.45, 0) })
degrade(enteteSac, Color3.fromRGB(255, 205, 90), Color3.fromRGB(255, 150, 50))
contourCartoon(enteteSac, 4)
local zoneIconeSac = ui("Frame", enteteSac, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(-0.08, 0.45), Size = UDim2.fromScale(0.3, 1.5),
	BackgroundTransparency = 1, ZIndex = 27 })
ui("UIAspectRatioConstraint", zoneIconeSac, { AspectRatio = 1 })
iconeSac(zoneIconeSac)
for _, d in zoneIconeSac:GetDescendants() do
	if d:IsA("GuiObject") then
		d.ZIndex = d.ZIndex + 6 -- (on garde l'ordre des couches de l'icône)
	end
end
texte(enteteSac, "MY BAG", { Position = UDim2.fromScale(0.22, 0.12), Size = UDim2.fromScale(0.72, 0.76), ZIndex = 28 })

local fermerSac = boutonCartoon(sac, "X", Color3.fromRGB(240, 80, 90), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.985, 0.02),
	Size = UDim2.fromScale(0.075, 0.11), ZIndex = 30 })
ui("UIAspectRatioConstraint", fermerSac, { AspectRatio = 1 })
Croix.poser(fermerSac)
fermerSac.Activated:Connect(function()
	Sons.jouer("FermerMenu")
	sac.Visible = false
end)

-- onglets
local ongletActuel = "Pets"
local onglets = {}
local pages = {}
local function creerOnglet(nom, titre, couleur, x)
	local b = boutonCartoon(sac, titre, couleur, { Position = UDim2.fromScale(x, 0.085), Size = UDim2.fromScale(0.2, 0.075), ZIndex = 24 })
	onglets[nom] = { bouton = b, couleur = couleur }
	local page = ui("Frame", sac, { Position = UDim2.fromScale(0.025, 0.175), Size = UDim2.fromScale(0.95, 0.8), BackgroundColor3 = CREME, ZIndex = 21 })
	ui("UICorner", page, { CornerRadius = UDim.new(0, 20) })
	contourCartoon(page, 3.5)
	pages[nom] = page
	return page
end
local pagePets = creerOnglet("Pets", "PETS", Color3.fromRGB(255, 130, 180), 0.03)
local pageReliques = creerOnglet("Reliques", "ITEMS", Color3.fromRGB(120, 210, 140), 0.245)
local pageAuras = creerOnglet("Auras", "AURAS", Color3.fromRGB(170, 120, 255), 0.46)

-- ===== Page Auras : les 50 auras ; celles que tu as sont en couleur, tu en équipes une =====
local enteteAuras = texte(pageAuras, "", { Position = UDim2.fromScale(0.03, 0.02), Size = UDim2.fromScale(0.94, 0.07), ZIndex = 22,
	TextColor3 = Color3.fromRGB(110, 80, 170), TextXAlignment = Enum.TextXAlignment.Left })
local grilleAuras = ui("ScrollingFrame", pageAuras, { Position = UDim2.fromScale(0.015, 0.11), Size = UDim2.fromScale(0.97, 0.87), BackgroundTransparency = 1,
	ScrollBarThickness = 8, ScrollBarImageColor3 = Color3.fromRGB(170, 120, 255), AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
	ZIndex = 22 })
ui("UIGridLayout", grilleAuras, { CellSize = UDim2.new(0.185, 0, 0, 150), CellPadding = UDim2.new(0.018, 0, 0, 10), SortOrder = Enum.SortOrder.LayoutOrder })
ui("UIPadding", grilleAuras, { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 12), PaddingBottom = UDim.new(0, 8) })
local function rafraichirAuras()
	for _, enfant in grilleAuras:GetChildren() do
		if enfant:IsA("Frame") then
			enfant:Destroy()
		end
	end
	local miennes = {}
	local nombre = 0
	for nom in string.gmatch(joueur:GetAttribute("Auras") or "", "[^,]+") do
		miennes[nom] = true
		nombre += 1
	end
	local equipee = joueur:GetAttribute("AuraEquipee") or ""
	enteteAuras.Text = "MY AURAS: " .. nombre .. " / " .. #Config.AURAS .. (equipee ~= "" and ("     EQUIPPED: " .. string.upper(Config.en(equipee))) or "")
		.. "     (win chests by beating the boss)"
	for i, aura in Config.AURAS do
		local a = miennes[aura.nom]
		local rarete = Config.RARETES[Config.rareteAura(aura)]
		local couleurRarete = rarete and rarete.couleur or Color3.new(1, 1, 1)
		local carte = ui("Frame", grilleAuras, { LayoutOrder = i, BackgroundColor3 = a and Color3.new(1, 1, 1) or Color3.fromRGB(205, 200, 215), ZIndex = 23 })
		ui("UICorner", carte, { CornerRadius = UDim.new(0, 16) })
		contourCartoon(carte, aura.nom == equipee and 4 or 2.5, aura.nom == equipee and Color3.fromRGB(255, 200, 40) or nil)
		-- la bulle de couleur de l'aura (dégradé, halo)
		local bulle = ui("Frame", carte, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.06), Size = UDim2.fromScale(0.42, 0.42),
			SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 24 })
		rond(bulle)
		if a then
			if aura.style == "arcenciel" then
				local points = {}
				for k = 0, 6 do
					table.insert(points, ColorSequenceKeypoint.new(k / 6, Color3.fromHSV(k / 6, 0.6, 1)))
				end
				ui("UIGradient", bulle, { Color = ColorSequence.new(points), Rotation = 45 })
			else
				ui("UIGradient", bulle, { Color = ColorSequence.new(aura.couleur:Lerp(Color3.new(1, 1, 1), 0.55), aura.couleur), Rotation = 60 })
			end
			ui("UIStroke", bulle, { Color = couleurRarete, Thickness = 3 })
		else
			bulle.BackgroundColor3 = Color3.fromRGB(90, 85, 105)
			texte(bulle, "?", { Size = UDim2.fromScale(1, 1), ZIndex = 25 })
		end
		texte(carte, a and Config.en(aura.nom) or "???", { Position = UDim2.fromScale(0.05, 0.5), Size = UDim2.fromScale(0.9, 0.15), ZIndex = 24,
			TextColor3 = a and aura.couleur:Lerp(Color3.new(0, 0, 0), 0.25) or Color3.fromRGB(110, 105, 125) })
		texte(carte, "1 in " .. Config.abreger(aura.un), { Position = UDim2.fromScale(0.05, 0.65), Size = UDim2.fromScale(0.9, 0.1), ZIndex = 24,
			TextColor3 = couleurRarete:Lerp(Color3.new(0, 0, 0), 0.2) })
		if a then
			local estEquipee = aura.nom == equipee
			local bouton = boutonCartoon(carte, estEquipee and "REMOVE" or "EQUIP", estEquipee and Color3.fromRGB(240, 110, 110) or Color3.fromRGB(90, 205, 120),
				{ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.96), Size = UDim2.fromScale(0.8, 0.17), ZIndex = 25 })
			bouton.Activated:Connect(function()
				Sons.jouer("Clic")
				remotes:WaitForChild("EquiperAura"):FireServer(estEquipee and "" or aura.nom)
			end)
		end
	end
end

-- ===== Page Pets =====
local barreHaut = ui("Frame", pagePets, { Position = UDim2.fromScale(0.015, 0.02), Size = UDim2.fromScale(0.97, 0.1), BackgroundTransparency = 1, ZIndex = 22 })
-- jauge de capacité
local jauge = ui("Frame", barreHaut, { Position = UDim2.fromScale(0, 0.12), Size = UDim2.fromScale(0.34, 0.76), BackgroundColor3 = Color3.fromRGB(220, 214, 230), ZIndex = 22 })
ui("UICorner", jauge, { CornerRadius = UDim.new(1, 0) })
contourCartoon(jauge, 2.5)
local remplissage = ui("Frame", jauge, { Size = UDim2.fromScale(0.5, 1), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 23 })
ui("UICorner", remplissage, { CornerRadius = UDim.new(1, 0) })
local degradeJauge = degrade(remplissage, Color3.fromRGB(120, 230, 130), Color3.fromRGB(60, 180, 90))
local texteJauge = texte(jauge, "", { Size = UDim2.fromScale(0.92, 0.8), Position = UDim2.fromScale(0.04, 0.1), ZIndex = 24 })

local modeSuppression = false
local boutonSuppr = boutonCartoon(barreHaut, "", Color3.fromRGB(240, 90, 90), { Position = UDim2.fromScale(0.37, 0.05), Size = UDim2.fromScale(0.2, 0.9), ZIndex = 23 })
local iconeSuppr = ui("Frame", boutonSuppr, { Position = UDim2.fromScale(0.04, 0.12), Size = UDim2.fromScale(0.25, 0.76), BackgroundTransparency = 1, ZIndex = 26 })
ui("UIAspectRatioConstraint", iconeSuppr, { AspectRatio = 1 })
iconePoubelle(iconeSuppr, 27)
local texteSuppr = texte(boutonSuppr, "DELETE", { Position = UDim2.fromScale(0.3, 0.2), Size = UDim2.fromScale(0.66, 0.6), ZIndex = 27 })
for _, enfant in boutonSuppr:GetChildren() do
	if enfant:IsA("TextLabel") and enfant ~= texteSuppr then
		enfant:Destroy()
	end
end

local boutonAuto = boutonCartoon(barreHaut, "AUTO-DELETE", Color3.fromRGB(160, 120, 255), { Position = UDim2.fromScale(0.59, 0.05), Size = UDim2.fromScale(0.2, 0.9), ZIndex = 23 })
local texteAide = texte(barreHaut, "", { Position = UDim2.fromScale(0.81, 0.15), Size = UDim2.fromScale(0.19, 0.7), ZIndex = 23,
	TextColor3 = Color3.fromRGB(90, 80, 120) })
local traitAide = texteAide:FindFirstChildOfClass("UIStroke")
if traitAide then
	traitAide.Enabled = false
end

-- panneau de suppression automatique : une case par rareté (jusqu'à Légendaire)
local panneauAuto = ui("Frame", pagePets, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.69, 0.13), Size = UDim2.fromScale(0.42, 0.62),
	BackgroundColor3 = Color3.fromRGB(250, 244, 255), Visible = false, ZIndex = 40 })
ui("UICorner", panneauAuto, { CornerRadius = UDim.new(0, 16) })
contourCartoon(panneauAuto, 3)
texte(panneauAuto, "Delete when opening:", { Position = UDim2.fromScale(0.05, 0.03), Size = UDim2.fromScale(0.9, 0.11), ZIndex = 41,
	TextColor3 = Color3.fromRGB(120, 80, 220) })
local texteNoteAuto = texte(panneauAuto, "Giant and bigger are always kept", { Position = UDim2.fromScale(0.05, 0.88), Size = UDim2.fromScale(0.9, 0.08), ZIndex = 41,
	TextColor3 = Color3.fromRGB(120, 110, 150) })
local traitNote = texteNoteAuto:FindFirstChildOfClass("UIStroke")
if traitNote then
	traitNote.Enabled = false
end
local casesAuto = {}
local ORDRE_NOMS = {}
for nom, r in Config.RARETES do
	ORDRE_NOMS[r.ordre] = nom
end
for ordre = 1, 5 do
	local nomRarete = ORDRE_NOMS[ordre]
	local ligne = ui("TextButton", panneauAuto, { Position = UDim2.fromScale(0.06, 0.16 + (ordre - 1) * 0.142), Size = UDim2.fromScale(0.88, 0.12),
		BackgroundColor3 = Color3.new(1, 1, 1), Text = "", AutoButtonColor = false, ZIndex = 41 })
	ui("UICorner", ligne, { CornerRadius = UDim.new(0.4, 0) })
	contourCartoon(ligne, 2)
	local case = ui("Frame", ligne, { Position = UDim2.fromScale(0.03, 0.15), Size = UDim2.fromScale(0.1, 0.7), BackgroundColor3 = Color3.fromRGB(235, 235, 240), ZIndex = 42 })
	ui("UIAspectRatioConstraint", case, { AspectRatio = 1 })
	ui("UICorner", case, { CornerRadius = UDim.new(0.3, 0) })
	contourCartoon(case, 2)
	local coche = ui("Frame", case, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.6, 0.6),
		BackgroundColor3 = Color3.fromRGB(240, 80, 90), Visible = false, ZIndex = 43 })
	ui("UICorner", coche, { CornerRadius = UDim.new(0.3, 0) })
	texte(ligne, nomRarete, { Position = UDim2.fromScale(0.18, 0.12), Size = UDim2.fromScale(0.78, 0.76), TextColor3 = Config.RARETES[nomRarete].couleur,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 42 })
	casesAuto[ordre] = coche
	ligne.Activated:Connect(function()
		Sons.jouer("Clic")
		remotes.GererPets:FireServer("autoSuppr", ordre, not coche.Visible)
	end)
end
local function majCasesAuto()
	local reglage = joueur:GetAttribute("AutoSuppr") or ","
	for ordre, coche in casesAuto do
		coche.Visible = string.find(reglage, "," .. ordre .. ",", 1, true) ~= nil
	end
end
joueur:GetAttributeChangedSignal("AutoSuppr"):Connect(majCasesAuto)
majCasesAuto()
boutonAuto.Activated:Connect(function()
	Sons.jouer("Clic")
	panneauAuto.Visible = not panneauAuto.Visible
end)

-- œufs gagnés (boss, coffres, cadeaux)
local rangeeGeodes = ui("ScrollingFrame", pagePets, { Position = UDim2.fromScale(0.015, 0.135), Size = UDim2.fromScale(0.97, 0.13),
	BackgroundColor3 = Color3.fromRGB(236, 228, 250), ZIndex = 22, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X,
	ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 4 })
ui("UICorner", rangeeGeodes, { CornerRadius = UDim.new(0, 14) })
contourCartoon(rangeeGeodes, 2.5)
ui("UIListLayout", rangeeGeodes, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8),
	VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder })
ui("UIPadding", rangeeGeodes, { PaddingLeft = UDim.new(0, 8) })
local aucuneGeode = texte(rangeeGeodes, "Eggs you win (boss, chests, gifts) will show up here!", {
	Size = UDim2.new(0, 520, 0.5, 0), ZIndex = 23, TextColor3 = Color3.fromRGB(130, 110, 180) })
local traitGeode = aucuneGeode:FindFirstChildOfClass("UIStroke")
if traitGeode then
	traitGeode.Enabled = false
end

local grille = ui("ScrollingFrame", pagePets, { Position = UDim2.fromScale(0.015, 0.29), Size = UDim2.fromScale(0.97, 0.69),
	BackgroundTransparency = 1, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 8,
	ScrollBarImageColor3 = Color3.fromRGB(255, 130, 180), ZIndex = 22 })
ui("UIGridLayout", grille, { CellSize = UDim2.new(0.185, 0, 0, 168), CellPadding = UDim2.new(0.018, 0, 0, 12),
	SortOrder = Enum.SortOrder.LayoutOrder })
ui("UIPadding", grille, { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 12), PaddingBottom = UDim.new(0, 8) })
local vide = texte(pagePets, "Your bag is empty… Go to the egg shop to get your first pet!", { Position = UDim2.fromScale(0.1, 0.55),
	Size = UDim2.fromScale(0.8, 0.07), ZIndex = 22, TextColor3 = Color3.fromRGB(150, 130, 200) })

local function lireFavoris()
	local ok, liste = pcall(function()
		return HttpService:JSONDecode(joueur:GetAttribute("Favoris") or "[]")
	end)
	local favoris = {}
	if ok and typeof(liste) == "table" then
		for _, nom in liste do
			favoris[nom] = true
		end
	end
	return favoris
end

local rafraichirSacPlusTard
-- confirmation en deux clics : le premier clic arme le bouton, le second agit
local function deuxClics(b, t, texteNormal, action)
	local arme = false
	b.Activated:Connect(function()
		if not arme then
			arme = true
			t.Text = "SURE?"
			Sons.jouer("Refus")
			task.delay(2, function()
				if arme and t.Parent then
					arme = false
					t.Text = texteNormal
				end
			end)
			return
		end
		arme = false
		t.Text = texteNormal
		action()
	end)
end

local function carte(nomPet, nombre, favoris)
	local infos = Config.PETS_PAR_NOM[nomPet]
	local rarete = infos and infos.rarete or "Commun"
	local donneesRarete = Config.RARETES[rarete]
	local couleur = donneesRarete.couleur
	local dore = infos and infos.dore
	local favori = favoris[nomPet] == true

	local ordreTri = -donneesRarete.ordre * 100000 - (dore and 50000 or 0) - math.floor((infos and infos.taille or 1) * 1000)
	local fond = ui("Frame", grille, { LayoutOrder = ordreTri, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 23 })
	ui("UICorner", fond, { CornerRadius = UDim.new(0, 18) })
	contourCartoon(fond, 3, dore and Color3.fromRGB(200, 140, 20) or CONTOUR)
	-- haut de la carte dans la couleur de la rareté, bas crème
	local haut = ui("Frame", fond, { Size = UDim2.fromScale(1, 0.62), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 23 })
	ui("UICorner", haut, { CornerRadius = UDim.new(0, 18) })
	if dore then
		degrade(haut, Color3.fromRGB(255, 240, 150), Color3.fromRGB(240, 170, 40))
	else
		degrade(haut, couleur:Lerp(Color3.new(1, 1, 1), 0.45), couleur:Lerp(Color3.new(1, 1, 1), 0.1))
	end
	-- rayons doux derrière le pet
	local rond1 = ui("Frame", haut, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromScale(0.78, 0.78),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.55, ZIndex = 24 })
	ui("UIAspectRatioConstraint", rond1, { AspectRatio = 1 })
	rond(rond1)
	local portrait = ui("Frame", haut, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromScale(0.95, 0.95),
		BackgroundTransparency = 1, ZIndex = 25 })
	ui("UIAspectRatioConstraint", portrait, { AspectRatio = 1 })
	portraitPet(portrait, nomPet, 25)

	-- nombre d'exemplaires
	local quantite = ui("Frame", fond, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(0.97, 0.03), Size = UDim2.fromScale(0.34, 0.14),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255), ZIndex = 27 })
	ui("UICorner", quantite, { CornerRadius = UDim.new(1, 0) })
	contourCartoon(quantite, 2)
	local texteQuantite = texte(quantite, "x" .. nombre, { Size = UDim2.fromScale(0.9, 0.8), Position = UDim2.fromScale(0.05, 0.1), ZIndex = 28,
		TextColor3 = CONTOUR })
	local traitQ = texteQuantite:FindFirstChildOfClass("UIStroke")
	if traitQ then
		traitQ.Enabled = false
	end
	-- cadenas : favori verrouillé
	local boutonFavori = ui("TextButton", fond, { Position = UDim2.fromScale(0.04, 0.03), Size = UDim2.fromScale(0.2, 0.2), BackgroundTransparency = 1, Text = "", ZIndex = 27 })
	ui("UIAspectRatioConstraint", boutonFavori, { AspectRatio = 1 })
	local cadenas = iconeCadenas(boutonFavori, favori, 27)
	if not favori then
		for _, d in cadenas:GetDescendants() do
			if d:IsA("Frame") and d.BackgroundTransparency < 1 then
				d.BackgroundTransparency = 0.35
			end
		end
	end
	boutonFavori.Activated:Connect(function()
		Sons.jouer("Equiper")
		remotes.GererPets:FireServer("favori", nomPet, not favori)
	end)
	-- étiquette de taille / doré
	if (infos and infos.nomTaille ~= "") or dore then
		local etiquetteTaille = ui("Frame", fond, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.6), Size = UDim2.fromScale(0.62, 0.1),
			BackgroundColor3 = dore and Color3.fromRGB(255, 200, 50) or Color3.fromRGB(110, 170, 255), ZIndex = 27 })
		ui("UICorner", etiquetteTaille, { CornerRadius = UDim.new(1, 0) })
		contourCartoon(etiquetteTaille, 2)
		local mots = {}
		if dore then
			table.insert(mots, "GOLDEN")
		end
		if infos and infos.nomTaille ~= "" then
			table.insert(mots, string.upper(infos.nomTaille))
		end
		texte(etiquetteTaille, table.concat(mots, " "), { Size = UDim2.fromScale(0.9, 0.85), Position = UDim2.fromScale(0.05, 0.075), ZIndex = 28 })
	end
	-- le nom du modèle (sans la taille ni « doré » : l'étiquette au-dessus les montre déjà)
	local nomAffiche = Config.nomAffiche(infos and infos.base or nomPet)
	local texteNom = texte(fond, nomAffiche, { Position = UDim2.fromScale(0.05, 0.665), Size = UDim2.fromScale(0.9, 0.12), ZIndex = 24, TextColor3 = CONTOUR })
	local traitNom = texteNom:FindFirstChildOfClass("UIStroke")
	if traitNom then
		traitNom.Enabled = false
	end
	texte(fond, Config.en(rarete), { Position = UDim2.fromScale(0.05, 0.775), Size = UDim2.fromScale(0.9, 0.09), TextColor3 = couleur, ZIndex = 24 })

	if modeSuppression then
		-- mode suppression : « -1 » et « Tout » (avec confirmation) ; les favoris sont protégés
		if favori then
			local t = texte(fond, "LOCKED", { Position = UDim2.fromScale(0.1, 0.875), Size = UDim2.fromScale(0.8, 0.09), ZIndex = 25,
				TextColor3 = Color3.fromRGB(230, 170, 30) })
			local _ = t
		else
			local moins, texteMoins = boutonCartoon(fond, "-1", Color3.fromRGB(240, 90, 90), { Position = UDim2.fromScale(0.05, 0.87), Size = UDim2.fromScale(0.42, 0.11), ZIndex = 25 })
			deuxClics(moins, texteMoins, "-1", function()
				Sons.jouer("Pop")
				remotes.GererPets:FireServer("supprimer", nomPet, 1)
			end)
			local tout, texteTout = boutonCartoon(fond, "ALL", Color3.fromRGB(200, 50, 70), { Position = UDim2.fromScale(0.53, 0.87), Size = UDim2.fromScale(0.42, 0.11), ZIndex = 25 })
			deuxClics(tout, texteTout, "ALL", function()
				Sons.jouer("Pop")
				remotes.GererPets:FireServer("supprimer", nomPet, nombre)
			end)
		end
	else
		-- bouton pour le prendre dans ses mains (ou le ranger)
		local enMain = false
		for _, endroit in { joueur:FindFirstChildOfClass("Backpack"), joueur.Character } do
			for _, outil in endroit and endroit:GetChildren() or {} do
				if outil:IsA("Tool") and outil:GetAttribute("Pet") == nomPet then
					enMain = true
				end
			end
		end
		local prendre = boutonCartoon(fond, enMain and "PUT AWAY" or "HOLD", enMain and Color3.fromRGB(255, 160, 60) or Color3.fromRGB(90, 205, 120),
			{ Position = UDim2.fromScale(0.12, 0.87), Size = UDim2.fromScale(0.76, 0.11), ZIndex = 25 })
		prendre.Activated:Connect(function()
			Sons.jouer("Equiper")
			remotes.PrendrePet:FireServer(nomPet)
			task.delay(0.3, function()
				if sac.Visible then
					rafraichirSacPlusTard()
				end
			end)
		end)
	end
end

local function rafraichirPets()
	for _, enfant in grille:GetChildren() do
		if enfant:IsA("Frame") then
			enfant:Destroy()
		end
	end
	local favoris = lireFavoris()
	local inventaire = joueur:FindFirstChild("Inventaire")
	local total = 0
	if inventaire then
		for _, compteur in inventaire:GetChildren() do
			if compteur.Value > 0 then
				carte(compteur.Name, compteur.Value, favoris)
				total += compteur.Value
			end
		end
	end
	local capacite = Config.capaciteSac(joueur)
	local part = math.clamp(total / capacite, 0, 1)
	remplissage.Size = UDim2.fromScale(math.max(0.08, part), 1)
	if part >= 0.9 then
		degradeJauge.Color = ColorSequence.new(Color3.fromRGB(255, 120, 110), Color3.fromRGB(220, 60, 60))
	elseif part >= 0.7 then
		degradeJauge.Color = ColorSequence.new(Color3.fromRGB(255, 210, 90), Color3.fromRGB(240, 160, 40))
	else
		degradeJauge.Color = ColorSequence.new(Color3.fromRGB(120, 230, 130), Color3.fromRGB(60, 180, 90))
	end
	texteJauge.Text = capacite == math.huge and (total .. " pets  (unlimited bag)") or (total .. " / " .. capacite .. " pets")
	vide.Visible = total == 0
	texteSuppr.Text = modeSuppression and "DONE" or "DELETE"
	texteAide.Text = modeSuppression and "Click twice to confirm" or "Lock = protected"

	-- œufs trouvés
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
			local puce = ui("Frame", rangeeGeodes, { LayoutOrder = ordre, Size = UDim2.new(0, 190, 0.8, 0), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 23 })
			ui("UICorner", puce, { CornerRadius = UDim.new(0.3, 0) })
			contourCartoon(puce, 2.5, geode.couleur:Lerp(Color3.new(0, 0, 0), 0.3))
			local zone = ui("Frame", puce, { Position = UDim2.fromScale(0.03, 0.08), Size = UDim2.fromScale(0.3, 0.84), BackgroundTransparency = 1, ZIndex = 24 })
			ui("UIAspectRatioConstraint", zone)
			dessinerGeode(zone, geode.style, 24)
			local t = texte(puce, "x" .. compteur.Value, { Position = UDim2.fromScale(0.3, 0.15), Size = UDim2.fromScale(0.25, 0.7), ZIndex = 24, TextColor3 = CONTOUR })
			local trait = t:FindFirstChildOfClass("UIStroke")
			if trait then
				trait.Enabled = false
			end
			local ouvrir = boutonCartoon(puce, "OPEN", Color3.fromRGB(90, 205, 120), { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.96, 0.5),
				Size = UDim2.fromScale(0.42, 0.66), ZIndex = 24 })
			ouvrir.Activated:Connect(function()
				remotes.OuvrirGeode:FireServer(cle)
				sac.Visible = false
			end)
		end
	end
	aucuneGeode.Visible = nombreGeodes == 0
end

boutonSuppr.Activated:Connect(function()
	Sons.jouer("Clic")
	modeSuppression = not modeSuppression
	rafraichirPets()
end)
joueur:GetAttributeChangedSignal("Favoris"):Connect(function()
	if sac.Visible and ongletActuel == "Pets" then
		rafraichirPets()
	end
end)

-- ===== Page Reliques =====
local function lireReliques()
	local valeur = joueur:FindFirstChild("Reliques")
	local ok, d = pcall(function()
		return HttpService:JSONDecode(valeur and valeur.Value or "{}")
	end)
	if not ok or typeof(d) ~= "table" then
		d = {}
	end
	if d[1] ~= nil then
		d = { l = d }
	end
	d.l = d.l or {}
	d.g = d.g or 1
	return d
end

local barreReliques = ui("Frame", pageReliques, { Position = UDim2.fromScale(0.015, 0.02), Size = UDim2.fromScale(0.97, 0.1), BackgroundTransparency = 1, ZIndex = 22 })
local bulleGain = ui("Frame", barreReliques, { Position = UDim2.fromScale(0, 0.08), Size = UDim2.fromScale(0.27, 0.84), BackgroundColor3 = Color3.fromRGB(120, 220, 120), ZIndex = 22 })
ui("UICorner", bulleGain, { CornerRadius = UDim.new(1, 0) })
contourCartoon(bulleGain, 2.5)
degrade(bulleGain, Color3.fromRGB(150, 240, 140), Color3.fromRGB(70, 185, 90))
local texteGain = texte(bulleGain, "+0 $ / s", { Size = UDim2.fromScale(0.9, 0.72), Position = UDim2.fromScale(0.05, 0.14), ZIndex = 23 })
local textePresentoirs = texte(barreReliques, "", { Position = UDim2.fromScale(0.28, 0.2), Size = UDim2.fromScale(0.2, 0.6), ZIndex = 23, TextColor3 = Color3.fromRGB(90, 80, 120) })
local traitP = textePresentoirs:FindFirstChildOfClass("UIStroke")
if traitP then
	traitP.Enabled = false
end
local boutonGarder, texteGarder = boutonCartoon(barreReliques, "", Color3.fromRGB(110, 170, 255), { Position = UDim2.fromScale(0.49, 0.05), Size = UDim2.fromScale(0.27, 0.9), ZIndex = 23 })
local boutonVendreTout, texteVendreTout = boutonCartoon(barreReliques, "SELL ALL", Color3.fromRGB(255, 170, 60), { Position = UDim2.fromScale(0.78, 0.05), Size = UDim2.fromScale(0.22, 0.9), ZIndex = 23 })
boutonGarder.Activated:Connect(function()
	Sons.jouer("Clic")
	local d = lireReliques()
	local suivant = d.g % 5 + 1 -- on peut garder à partir de Commun jusqu'à Légendaire
	remotes.Relique:FireServer("garder", suivant)
end)
deuxClics(boutonVendreTout, texteVendreTout, "SELL ALL", function()
	Sons.jouer("Achat")
	remotes.Relique:FireServer("vendreTout")
end)
local aideReliques = texte(pageReliques, "Your pets dig up relics. Put them on the display stands in your base: they make money every second!",
	{ Position = UDim2.fromScale(0.03, 0.125), Size = UDim2.fromScale(0.94, 0.07), ZIndex = 22, TextColor3 = Color3.fromRGB(110, 100, 150) })
local traitAideR = aideReliques:FindFirstChildOfClass("UIStroke")
if traitAideR then
	traitAideR.Enabled = false
end

local grilleReliques = ui("ScrollingFrame", pageReliques, { Position = UDim2.fromScale(0.015, 0.21), Size = UDim2.fromScale(0.97, 0.77),
	BackgroundTransparency = 1, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 8,
	ScrollBarImageColor3 = Color3.fromRGB(120, 210, 140), ZIndex = 22 })
ui("UIGridLayout", grilleReliques, { CellSize = UDim2.new(0.185, 0, 0, 178), CellPadding = UDim2.new(0.018, 0, 0, 12), SortOrder = Enum.SortOrder.LayoutOrder })
ui("UIPadding", grilleReliques, { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 12), PaddingBottom = UDim.new(0, 8) })
local videReliques = texte(pageReliques, "No relics yet… Put pets to dig in your base!", { Position = UDim2.fromScale(0.1, 0.55),
	Size = UDim2.fromScale(0.8, 0.07), ZIndex = 22, TextColor3 = Color3.fromRGB(110, 170, 120) })

-- la vraie pierre du pack « Géode » (ReplicatedStorage.Minerais, ou la pierre tenue par l'outil), en 3D dans la case
vuePierre3D = function(parent, niveau, outil)
	local minerais = ReplicatedStorage:FindFirstChild("Minerais")
	local source = minerais and typeof(niveau) == "number" and minerais:FindFirstChild(string.format("%02d", niveau))
	local modele = Instance.new("Model")
	if source then
		local copie = source:Clone()
		copie.Parent = modele
	elseif outil then
		for _, d in outil:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 0.95 then
				local copie = d:Clone()
				for _, e in copie:GetChildren() do
					if not (e:IsA("DataModelMesh") or e:IsA("SurfaceAppearance") or e:IsA("Decal") or e:IsA("Texture")) then
						e:Destroy()
					end
				end
				copie.Parent = modele
			end
		end
	end
	-- une fenêtre 2D n'affiche pas les textures « SurfaceAppearance » (la pierre devenait grise) :
	-- on lui donne la vraie couleur de la pierre, en matière brillante, pour qu'elle soit belle dans la barre
	local infosNiveau = typeof(niveau) == "number" and Config.NIVEAUX_PIERRES[niveau]
	local couleurPierre = infosNiveau and infosNiveau.couleur
	local nb = 0
	for _, d in modele:GetDescendants() do
		if d:IsA("SurfaceAppearance") then
			local partie = d.Parent
			d:Destroy()
			if partie and partie:IsA("BasePart") and couleurPierre then
				partie.Color = couleurPierre
				partie.Material = Enum.Material.Glass
				partie.Reflectance = 0.15
			end
		end
	end
	for _, d in modele:GetDescendants() do
		if d:IsA("BasePart") then
			nb += 1
			d.Anchored = true
			if couleurPierre and (d.Color.R + d.Color.G + d.Color.B) / 3 > 0.35 and math.abs(d.Color.R - d.Color.G) < 0.06 and math.abs(d.Color.G - d.Color.B) < 0.06 then
				d.Color = couleurPierre -- gris uni : on prend la couleur de la pierre
			end
		elseif d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Beam") or d:IsA("Trail") then
			d:Destroy()
		end
	end
	if nb == 0 then
		modele:Destroy()
		return false
	end
	local vue = ui("ViewportFrame", parent, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3, Ambient = Color3.fromRGB(205, 200, 215),
		LightColor = Color3.fromRGB(255, 252, 245), LightDirection = Vector3.new(-1, -1.4, -0.8) })
	modele.Parent = vue
	modele:PivotTo(CFrame.Angles(0.25, 0.6, 0) * (modele:GetPivot() - modele:GetPivot().Position))
	local cadreObjet, tailleObjet = modele:GetBoundingBox()
	local rayon = math.max(0.2, tailleObjet.Magnitude / 2)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 36
	camera.CFrame = CFrame.lookAt(cadreObjet.Position + Vector3.new(0, rayon * 0.3, -rayon / math.tan(math.rad(18)) * 1.05), cadreObjet.Position)
	camera.Parent = vue
	vue.CurrentCamera = camera
	return true
end

local function portraitRelique(parent, rel, z)
	local vue = ui("ViewportFrame", parent, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z, Ambient = Color3.fromRGB(170, 170, 180),
		LightColor = Color3.fromRGB(255, 250, 240), LightDirection = Vector3.new(-1, -1.4, -0.8) })
	local modele = ModelesReliques.creer({ t = rel.t, r = rel.r, m = rel.m })
	modele:PivotTo(CFrame.Angles(0, 0.5, 0))
	modele.Parent = vue
	local camera = Instance.new("Camera")
	camera.FieldOfView = 40
	-- la caméra cadre l'objet tel qu'il est (petit ou grand), pour qu'on le voie toujours en entier
	local cadreObjet, tailleObjet = modele:GetBoundingBox()
	local rayon = math.max(0.5, tailleObjet.Magnitude / 2)
	local distance = rayon / math.tan(math.rad(20)) * 1.1
	camera.CFrame = CFrame.lookAt(cadreObjet.Position + Vector3.new(0, rayon * 0.35, -distance), cadreObjet.Position)
	camera.Parent = vue
	vue.CurrentCamera = camera
	return vue
end

local function rafraichirReliques()
	for _, enfant in grilleReliques:GetChildren() do
		if enfant:IsA("Frame") then
			enfant:Destroy()
		end
	end
	local d = lireReliques()
	local mult = Config.multiplicateur(joueur) * Config.bonusPetsReliques(joueur)
	local debloques = Config.presentoirsDebloques(joueur)
	local poses = 0
	for _, rel in d.l do
		if rel.pose then
			poses += 1
		end
	end
	texteGain.Text = "+" .. formaterDollars(joueur:GetAttribute("GainReliques") or 0) .. " / s"
	textePresentoirs.Text = "Stands: " .. poses .. " / " .. debloques
	texteGarder.Text = "KEEP: " .. string.upper(Config.en(Config.RARETES_RELIQUES[d.g].rarete)) .. "+"
	videReliques.Visible = #d.l == 0
	for _, rel in d.l do
		local infosRarete = Config.RARETES_RELIQUES[rel.r] or Config.RARETES_RELIQUES[1]
		local couleur = Config.RARETES[infosRarete.rarete].couleur
		local mutation = Config.MUTATIONS_RELIQUES[rel.m or 0]
		local gain = Config.gainRelique(rel)
		local fond = ui("Frame", grilleReliques, { LayoutOrder = (rel.pose and -1e12 or 0) - math.floor(gain), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 23 })
		ui("UICorner", fond, { CornerRadius = UDim.new(0, 18) })
		contourCartoon(fond, rel.pose and 4 or 3, rel.pose and Color3.fromRGB(60, 190, 90) or CONTOUR)
		local haut = ui("Frame", fond, { Size = UDim2.fromScale(1, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 23 })
		ui("UICorner", haut, { CornerRadius = UDim.new(0, 18) })
		local teinte = mutation and mutation.couleur or couleur
		degrade(haut, teinte:Lerp(Color3.new(1, 1, 1), 0.5), teinte:Lerp(Color3.new(1, 1, 1), 0.1))
		portraitRelique(haut, rel, 24)
		if mutation then
			local puce = ui("Frame", fond, { Position = UDim2.fromScale(0.04, 0.03), Size = UDim2.fromScale(0.6, 0.1), BackgroundColor3 = mutation.couleur, ZIndex = 26 })
			ui("UICorner", puce, { CornerRadius = UDim.new(1, 0) })
			contourCartoon(puce, 2)
			texte(puce, string.upper(mutation.nom), { Size = UDim2.fromScale(0.9, 0.8), Position = UDim2.fromScale(0.05, 0.1), ZIndex = 27 })
		end
		if rel.pose then
			local puce = ui("Frame", fond, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(0.96, 0.03), Size = UDim2.fromScale(0.3, 0.1),
				BackgroundColor3 = Color3.fromRGB(90, 205, 120), ZIndex = 26 })
			ui("UICorner", puce, { CornerRadius = UDim.new(1, 0) })
			contourCartoon(puce, 2)
			texte(puce, "N°" .. rel.pose, { Size = UDim2.fromScale(0.9, 0.8), Position = UDim2.fromScale(0.05, 0.1), ZIndex = 27 })
		end
		local taille = Config.TAILLES_RELIQUES[rel.s] or Config.TAILLES_RELIQUES[2]
		local t1 = texte(fond, Config.nomObjet(rel.t), { Position = UDim2.fromScale(0.05, 0.51), Size = UDim2.fromScale(0.9, 0.1), ZIndex = 24, TextColor3 = CONTOUR })
		local tr1 = t1:FindFirstChildOfClass("UIStroke")
		if tr1 then
			tr1.Enabled = false
		end
		texte(fond, Config.en(infosRarete.rarete), { Position = UDim2.fromScale(0.05, 0.6), Size = UDim2.fromScale(0.9, 0.08), TextColor3 = couleur, ZIndex = 24 })
		local t3 = texte(fond, taille.nom .. "  -  " .. Config.formaterKilos(rel.p), { Position = UDim2.fromScale(0.05, 0.68), Size = UDim2.fromScale(0.9, 0.07),
			ZIndex = 24, TextColor3 = Color3.fromRGB(120, 110, 150) })
		local tr3 = t3:FindFirstChildOfClass("UIStroke")
		if tr3 then
			tr3.Enabled = false
		end
		texte(fond, "+" .. formaterDollars(gain * mult) .. " / s", { Position = UDim2.fromScale(0.05, 0.75), Size = UDim2.fromScale(0.9, 0.09),
			TextColor3 = Color3.fromRGB(80, 210, 100), ZIndex = 24 })
		local poser = boutonCartoon(fond, rel.pose and "REMOVE" or "PLACE", rel.pose and Color3.fromRGB(255, 160, 60) or Color3.fromRGB(90, 205, 120),
			{ Position = UDim2.fromScale(0.04, 0.86), Size = UDim2.fromScale(0.3, 0.11), ZIndex = 25 })
		poser.Activated:Connect(function()
			Sons.jouer("Equiper")
			remotes.Relique:FireServer(rel.pose and "retirer" or "poser", rel.i)
		end)
		-- tenir l'objet en main (il va dans la barre du bas) ou le ranger
		local enMain = false
		for _, endroit in { joueur:FindFirstChildOfClass("Backpack"), joueur.Character } do
			for _, outil in endroit and endroit:GetChildren() or {} do
				if outil:IsA("Tool") and outil:GetAttribute("Relique") == rel.i then
					enMain = true
				end
			end
		end
		local tenir = boutonCartoon(fond, enMain and "PUT AWAY" or "HOLD", enMain and Color3.fromRGB(255, 160, 60) or Color3.fromRGB(90, 160, 240),
			{ Position = UDim2.fromScale(0.36, 0.86), Size = UDim2.fromScale(0.28, 0.11), ZIndex = 25 })
		tenir.Activated:Connect(function()
			Sons.jouer("Equiper")
			remotes.Relique:FireServer("tenir", rel.i)
			task.delay(0.3, function()
				if sac.Visible and ongletActuel == "Reliques" then
					rafraichirReliques()
				end
			end)
		end)
		local vendre, texteVendre = boutonCartoon(fond, "SELL", Color3.fromRGB(240, 90, 90), { Position = UDim2.fromScale(0.66, 0.86), Size = UDim2.fromScale(0.3, 0.11), ZIndex = 25 })
		deuxClics(vendre, texteVendre, "SELL", function()
			Sons.jouer("Achat")
			remotes.Relique:FireServer("vendre", rel.i)
		end)
	end
end

local function rafraichirSac()
	for nom, o in onglets do
		local actif = nom == ongletActuel
		pages[nom].Visible = actif
		o.bouton.Size = actif and UDim2.fromScale(0.2, 0.09) or UDim2.fromScale(0.2, 0.075)
		o.bouton.Position = UDim2.fromScale(o.bouton.Position.X.Scale, actif and 0.085 or 0.095)
		o.bouton.BackgroundTransparency = actif and 0 or 0.25
	end
	panneauAuto.Visible = false
	if ongletActuel == "Pets" then
		rafraichirPets()
	elseif ongletActuel == "Auras" then
		rafraichirAuras()
	else
		rafraichirReliques()
	end
end
for nom, o in onglets do
	o.bouton.Activated:Connect(function()
		Sons.jouer("Clic")
		ongletActuel = nom
		rafraichirSac()
	end)
end

task.spawn(function()
	local inventaire = joueur:WaitForChild("Inventaire", math.huge)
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
	inventaire.ChildRemoved:Connect(function()
		if sac.Visible then
			rafraichirSac()
		end
	end)
	local geodes = joueur:WaitForChild("Geodes", math.huge)
	for _, compteur in geodes:GetChildren() do
		surveiller(compteur)
	end
	geodes.ChildAdded:Connect(function(compteur)
		surveiller(compteur)
		notifier("New egg in your bag: " .. (Config.OEUFS[compteur.Name] and Config.OEUFS[compteur.Name].nom or "egg") .. " !")
		if sac.Visible then
			rafraichirSac()
		end
	end)
	local reliques = joueur:WaitForChild("Reliques", 30)
	if reliques then
		reliques.Changed:Connect(function()
			if sac.Visible and ongletActuel == "Reliques" then
				rafraichirReliques()
			end
		end)
	end
end)
joueur:GetAttributeChangedSignal("GainReliques"):Connect(function()
	if sac.Visible and ongletActuel == "Reliques" then
		texteGain.Text = "+" .. formaterDollars(joueur:GetAttribute("GainReliques") or 0) .. " / s"
	end
end)

rafraichirSacPlusTard = rafraichirSac
for _, attribut in { "Auras", "AuraEquipee" } do
	joueur:GetAttributeChangedSignal(attribut):Connect(function()
		if sac.Visible and ongletActuel == "Auras" then
			rafraichirAuras()
		end
	end)
end

local function ouvrirSac(onglet)
	if sac.Visible and (not onglet or onglet == ongletActuel) then
		sac.Visible = false
		return
	end
	if onglet then
		ongletActuel = onglet
	end
	boutique.Visible = false
	local fenetreIndex = ecran:FindFirstChild("Index")
	if fenetreIndex then
		fenetreIndex.Visible = false
	end
	Sons.jouer("OuvrirMenu")
	modeSuppression = false
	rafraichirSac()
	sac.Visible = true
	local echelle = sac:FindFirstChildOfClass("UIScale") or ui("UIScale", sac)
	echelle.Scale = 0.8
	tween(echelle, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- ===== Relique trouvée : petite carte qui surgit en bas de l'écran =====
local fileReliques = {}
local afficheRelique = false
local function montrerRelique(rel, vendue, prix)
	if vendue then
		return -- les ventes automatiques ne s'affichent plus (trop de cartes)
	end
	local infosRarete = Config.RARETES_RELIQUES[rel.r] or Config.RARETES_RELIQUES[1]
	local couleur = Config.RARETES[infosRarete.rarete].couleur
	local mutation = Config.MUTATIONS_RELIQUES[rel.m or 0]
	local rare = rel.r >= 5 or mutation ~= nil
	local carteR = ui("Frame", ecran, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 160), Size = UDim2.fromOffset(rare and 380 or 320, rare and 120 or 96),
		BackgroundColor3 = CREME, ZIndex = 60 })
	ui("UIScale", carteR, { Scale = echelleTelephone() * 0.85 })
	ui("UICorner", carteR, { CornerRadius = UDim.new(0, 22) })
	contourCartoon(carteR, 4, mutation and mutation.couleur:Lerp(Color3.new(0, 0, 0), 0.3) or CONTOUR)
	local bulle = ui("Frame", carteR, { Position = UDim2.new(0, 8, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.new(0, rare and 104 or 80, 0, rare and 104 or 80),
		BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 61 })
	rond(bulle)
	contourCartoon(bulle, 3)
	local teinte = mutation and mutation.couleur or couleur
	degrade(bulle, teinte:Lerp(Color3.new(1, 1, 1), 0.5), teinte)
	portraitRelique(bulle, rel, 62)
	local x = rare and 120 or 96
	local t1 = texte(carteR, vendue and "AUTO-SOLD" or "RELIC FOUND!", { Position = UDim2.new(0, x, 0.08, 0), Size = UDim2.new(1, -x - 10, 0.26, 0),
		TextColor3 = vendue and Color3.fromRGB(240, 120, 80) or Color3.fromRGB(255, 190, 50), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 61 })
	local _ = t1
	local t2 = texte(carteR, Config.nomRelique(rel), { Position = UDim2.new(0, x, 0.36, 0), Size = UDim2.new(1, -x - 10, 0.28, 0), TextColor3 = CONTOUR,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 61 })
	local tr = t2:FindFirstChildOfClass("UIStroke")
	if tr then
		tr.Enabled = false
	end
	local detail = vendue and ("+" .. formaterDollars(prix or 0)) or (infosRarete.rarete .. "  -  " .. Config.formaterKilos(rel.p))
	texte(carteR, detail, { Position = UDim2.new(0, x, 0.66, 0), Size = UDim2.new(1, -x - 10, 0.24, 0), TextColor3 = vendue and Color3.fromRGB(80, 210, 100) or couleur,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 61 })
	-- pas de son pour les reliques trouvées
	tween(carteR, 0.35, { Position = UDim2.new(0.5, 0, 0.9, -34) }, Enum.EasingStyle.Back)
	task.wait(rare and 2.6 or (vendue and 1.1 or 1.8))
	tween(carteR, 0.25, { Position = UDim2.new(0.5, 0, 1, 160) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(carteR, 0.3)
	task.wait(0.2)
end
remotes:WaitForChild("ReliqueTrouvee").OnClientEvent:Connect(function(rel, vendue, prix)
	-- les petites ventes automatiques ne s'empilent pas : on garde seulement les 3 dernières en attente
	table.insert(fileReliques, { rel, vendue, prix })
	while #fileReliques > 3 do
		table.remove(fileReliques, 1)
	end
	if afficheRelique then
		return
	end
	afficheRelique = true
	while #fileReliques > 0 do
		local r = table.remove(fileReliques, 1)
		local ok, erreur = pcall(montrerRelique, r[1], r[2], r[3])
		if not ok then
			warn("Relique :", erreur)
		end
	end
	afficheRelique = false
end)

-- ----- Index : tous les pets du jeu, découverts ou pas -----
local index = ui("Frame", ecran, { Name = "Index", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.8, 0.78), BackgroundColor3 = Color3.new(1, 1, 1), Visible = false, ZIndex = 20 })
ui("UICorner", index, { CornerRadius = UDim.new(0, 20) })
degrade(index, Color3.fromRGB(30, 56, 70), Color3.fromRGB(16, 24, 36))
ui("UIStroke", index, { Color = Color3.fromRGB(90, 220, 220), Thickness = 3 })
ui("UIAspectRatioConstraint", index, { AspectRatio = 1.75 })
local enteteIndex = ui("Frame", index, { Size = UDim2.fromScale(1, 0.13), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 21 })
ui("UICorner", enteteIndex, { CornerRadius = UDim.new(0, 20) })
degrade(enteteIndex, Color3.fromRGB(80, 220, 210), Color3.fromRGB(30, 140, 170))
texte(enteteIndex, "PET INDEX", { Position = UDim2.fromScale(0.03, 0.15), Size = UDim2.fromScale(0.45, 0.7),
	TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 22 })
local compteIndex = texte(enteteIndex, "", { Position = UDim2.fromScale(0.45, 0.25), Size = UDim2.fromScale(0.42, 0.5),
	TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 22, TextColor3 = Color3.fromRGB(220, 255, 250) })
local fermerIndex = ui("TextButton", enteteIndex, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.985, 0.5),
	Size = UDim2.fromScale(0.07, 0.72), BackgroundColor3 = Color3.fromRGB(235, 75, 75), Text = "X", Font = POLICE, TextScaled = true,
	TextColor3 = Color3.new(1, 1, 1), ZIndex = 22 })
ui("UIAspectRatioConstraint", fermerIndex, { AspectRatio = 1 })
ui("UICorner", fermerIndex, { CornerRadius = UDim.new(0.3, 0) })
Croix.poser(fermerIndex)
fermerIndex.Activated:Connect(function()
	Sons.jouer("FermerMenu")
	index.Visible = false
end)

-- à gauche : la liste des 30 œufs
local listeIndex = ui("ScrollingFrame", index, { Position = UDim2.fromScale(0.02, 0.16), Size = UDim2.fromScale(0.3, 0.81),
	BackgroundTransparency = 1, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6,
	ScrollBarImageColor3 = Color3.fromRGB(90, 220, 220), ZIndex = 21 })
ui("UIListLayout", listeIndex, { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })
ui("UIPadding", listeIndex, { PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 2) })
-- à droite : les 7 pets de l'œuf choisi
local titreOeufIndex = texte(index, "", { Position = UDim2.fromScale(0.35, 0.16), Size = UDim2.fromScale(0.62, 0.07), ZIndex = 21,
	TextXAlignment = Enum.TextXAlignment.Left })
local grilleIndex = ui("Frame", index, { Position = UDim2.fromScale(0.35, 0.25), Size = UDim2.fromScale(0.63, 0.72), BackgroundTransparency = 1, ZIndex = 21 })
ui("UIGridLayout", grilleIndex, { CellSize = UDim2.fromScale(0.235, 0.47), CellPadding = UDim2.fromScale(0.018, 0.04), SortOrder = Enum.SortOrder.LayoutOrder })

local boutonsOeufsIndex = {}
local oeufIndex = Config.LISTE_OEUFS[1]
local function montrerOeufIndex(cle)
	oeufIndex = cle
	local oeuf = Config.OEUFS[cle]
	local decouverts = joueur:FindFirstChild("Index")
	titreOeufIndex.Text = oeuf.nom
	titreOeufIndex.TextColor3 = oeuf.couleur:Lerp(Color3.new(1, 1, 1), 0.4)
	for _, enfant in grilleIndex:GetChildren() do
		if enfant:IsA("GuiObject") then
			enfant:Destroy()
		end
	end
	for i, pet in oeuf.pets do
		local connu = decouverts and decouverts:FindFirstChild(pet.nom) ~= nil
		local couleurRarete = Config.RARETES[pet.rarete].couleur
		local fond = ui("Frame", grilleIndex, { LayoutOrder = i, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 22 })
		ui("UICorner", fond, { CornerRadius = UDim.new(0, 14) })
		degrade(fond, connu and couleurRarete:Lerp(Color3.fromRGB(16, 24, 36), 0.5) or Color3.fromRGB(40, 44, 56), Color3.fromRGB(16, 24, 36))
		ui("UIStroke", fond, { Color = connu and couleurRarete or Color3.fromRGB(70, 75, 90), Thickness = 2.5 })
		local zone = ui("Frame", fond, { Position = UDim2.fromScale(0.05, 0.03), Size = UDim2.fromScale(0.9, 0.62), BackgroundTransparency = 1, ZIndex = 23 })
		portraitPet(zone, pet.nom, 23, not connu)
		texte(fond, connu and Config.nomAffiche(pet.nom) or "???", { Position = UDim2.fromScale(0.05, 0.66), Size = UDim2.fromScale(0.9, 0.15), ZIndex = 24 })
		texte(fond, Config.en(pet.rarete), { Position = UDim2.fromScale(0.05, 0.82), Size = UDim2.fromScale(0.9, 0.12), ZIndex = 24,
			TextColor3 = connu and couleurRarete or Color3.fromRGB(140, 145, 160) })
	end
	for autre, b in boutonsOeufsIndex do
		b.trait.Color = autre == cle and Color3.new(1, 1, 1) or Color3.fromRGB(60, 80, 100)
	end
end

local function rafraichirIndex()
	local decouverts = joueur:FindFirstChild("Index")
	local total, connus = 0, 0
	for i, cle in Config.LISTE_OEUFS do
		local oeuf = Config.OEUFS[cle]
		local n = 0
		for _, pet in oeuf.pets do
			total += 1
			if decouverts and decouverts:FindFirstChild(pet.nom) then
				n += 1
				connus += 1
			end
		end
		local b = boutonsOeufsIndex[cle]
		if not b then
			local bouton = ui("TextButton", listeIndex, { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = Color3.fromRGB(26, 36, 50),
				Text = "", AutoButtonColor = true, ZIndex = 22 })
			ui("UICorner", bouton, { CornerRadius = UDim.new(0, 10) })
			local trait = ui("UIStroke", bouton, { Color = Color3.fromRGB(60, 80, 100), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
			local puce = ui("Frame", bouton, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(22, 28),
				BackgroundColor3 = oeuf.couleur, ZIndex = 23 })
			ui("UICorner", puce, { CornerRadius = UDim.new(0.5, 0) })
			texte(bouton, oeuf.nom, { Position = UDim2.new(0, 38, 0.18, 0), Size = UDim2.new(0.68, -38, 0.64, 0), ZIndex = 23,
				TextXAlignment = Enum.TextXAlignment.Left })
			local compte = texte(bouton, "", { Position = UDim2.fromScale(0.7, 0.2), Size = UDim2.fromScale(0.27, 0.6), ZIndex = 23,
				TextXAlignment = Enum.TextXAlignment.Right })
			bouton.Activated:Connect(function()
				Sons.jouer("Clic")
				montrerOeufIndex(cle)
			end)
			b = { compte = compte, trait = trait }
			boutonsOeufsIndex[cle] = b
		end
		b.compte.Text = n .. "/7"
		b.compte.TextColor3 = n == 7 and Color3.fromRGB(120, 255, 140) or Color3.fromRGB(200, 210, 225)
	end
	compteIndex.Text = connus .. " / " .. total .. " discovered"
	montrerOeufIndex(oeufIndex)
end

local function ouvrirIndex()
	if index.Visible then
		index.Visible = false
		return
	end
	sac.Visible = false
	boutique.Visible = false
	Sons.jouer("OuvrirMenu")
	rafraichirIndex()
	index.Visible = true
	local echelle = index:FindFirstChildOfClass("UIScale") or ui("UIScale", index)
	echelle.Scale = 0.85
	tween(echelle, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
end

local function iconeIndex(parent)
	-- un livre ouvert
	for _, x in { 0.08, 0.5 } do
		local page = ui("Frame", parent, { Position = UDim2.fromScale(x, 0.18), Size = UDim2.fromScale(0.42, 0.66), BackgroundColor3 = Color3.new(1, 1, 1),
			Rotation = x < 0.3 and -6 or 6 })
		ui("UICorner", page, { CornerRadius = UDim.new(0.15, 0) })
		for k = 0, 2 do
			ui("Frame", page, { Position = UDim2.fromScale(0.18, 0.22 + k * 0.22), Size = UDim2.fromScale(0.64, 0.08),
				BackgroundColor3 = Color3.fromRGB(40, 150, 170) })
		end
	end
	local patte = ui("Frame", parent, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.86), Size = UDim2.fromScale(0.22, 0.22),
		BackgroundColor3 = Color3.fromRGB(255, 210, 80) })
	rond(patte)
end

boutonHUD(1, "Shop", Color3.fromRGB(255, 178, 60), iconeBoutique, function()
	local stand = workspace:FindFirstChild("BoutiqueOeufs")
	teleporter(stand and stand:FindFirstChild("Arrivee"))
end)
boutonHUD(2, "My Base", Color3.fromRGB(80, 175, 245), iconeMaison, function()
	local nomBase = joueur:GetAttribute("Base")
	local dossierCarte = workspace:FindFirstChild("Carte")
	local base = nomBase and dossierCarte and dossierCarte:FindFirstChild(nomBase)
	teleporter(base and base:FindFirstChild("Arrivee"))
end)
boutonHUD(3, "Bag", Color3.fromRGB(80, 175, 245), iconeSac, ouvrirSac)
boutonHUD(4, "Index", Color3.fromRGB(80, 175, 245), iconeIndex, ouvrirIndex)

local function demanderFenetre(nom)
	sac.Visible = false
	index.Visible = false
	joueur:SetAttribute("OuvrirFenetre", nom .. os.clock())
end
local function iconeBonus(parent)
	-- une flèche verte qui monte
	local tige = ui("Frame", parent, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.28, 0.5),
		BackgroundColor3 = Color3.fromRGB(90, 220, 110) })
	ui("UICorner", tige, { CornerRadius = UDim.new(0.2, 0) })
	local pointe = ui("Frame", parent, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromScale(0.5, 0.5),
		Rotation = 45, BackgroundColor3 = Color3.fromRGB(90, 220, 110) })
	ui("UICorner", pointe, { CornerRadius = UDim.new(0.15, 0) })
	local etoile = ui("Frame", parent, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.82, 0.18), Size = UDim2.fromScale(0.2, 0.2),
		Rotation = 45, BackgroundColor3 = Color3.fromRGB(255, 225, 90) })
	ui("UICorner", etoile, { CornerRadius = UDim.new(0.2, 0) })
end
local function iconeRebirth(parent)
	-- deux flèches en cercle autour d'une étoile
	local cercleRebirth = ui("Frame", parent, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.82, 0.82),
		BackgroundTransparency = 1 })
	rond(cercleRebirth)
	ui("UIStroke", cercleRebirth, { Color = Color3.fromRGB(255, 200, 70), Thickness = 6 })
	for _, p in { { 0.86, 0.22, 20 }, { 0.14, 0.78, 200 } } do
		local f = ui("Frame", parent, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(p[1], p[2]), Size = UDim2.fromScale(0.26, 0.26),
			Rotation = p[3] + 45, BackgroundColor3 = Color3.fromRGB(255, 200, 70) })
		ui("UICorner", f, { CornerRadius = UDim.new(0.15, 0) })
	end
	local centre = ui("Frame", parent, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.34, 0.34),
		Rotation = 45, BackgroundColor3 = Color3.fromRGB(255, 255, 255) })
	ui("UICorner", centre, { CornerRadius = UDim.new(0.2, 0) })
end
boutonHUD(5, "Boosts", Color3.fromRGB(80, 175, 245), iconeBonus, function()
	demanderFenetre("Bonus")
end)
boutonHUD(6, "Rebirth", Color3.fromRGB(255, 150, 70), iconeRebirth, function()
	demanderFenetre("Rebirth")
end)


-- ===== Réglages =====
-- Volume des menus et pop-ups, des sons du jeu et de l'ambiance ; annonces des autres ; secousses de l'écran.
-- Gardés dans la sauvegarde (le serveur les reçoit et les remet à la prochaine connexion).
local function iconeReglages(parent)
	-- roue dentée : un rond avec 8 dents et un trou au milieu
	for k = 0, 7 do
		local dent = ui("Frame", parent, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + math.cos(k * math.pi / 4) * 0.36, 0.5 + math.sin(k * math.pi / 4) * 0.36),
			Size = UDim2.fromScale(0.22, 0.22), Rotation = k * 45, BackgroundColor3 = Color3.fromRGB(235, 238, 248) })
		ui("UICorner", dent, { CornerRadius = UDim.new(0.25, 0) })
	end
	local roue = ui("Frame", parent, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.72, 0.72),
		BackgroundColor3 = Color3.fromRGB(235, 238, 248) })
	rond(roue)
	local trou = ui("Frame", parent, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.3, 0.3),
		BackgroundColor3 = Color3.fromRGB(120, 130, 160) })
	rond(trou)
end

local REGLAGES = {
	{ cle = "VolumeMusique", nom = "Music", type = "volume", defaut = 0.5 },
	{ cle = "VolumeInterface", nom = "Menus", type = "volume", defaut = 1 },
	{ cle = "VolumeMonde", nom = "Game Sounds", type = "volume", defaut = 1 },
	{ cle = "VolumeAmbiance", nom = "Ambience", type = "volume", defaut = 1 },
	{ cle = "Annonces", nom = "Announcements", type = "oui", defaut = true },
	{ cle = "Secousses", nom = "Screen Shake", type = "oui", defaut = true },
	{ cle = "Performance", nom = "Performance Mode", type = "oui", defaut = false },
}
-- ===== Mode performance (seulement chez ce joueur) : pas d'ombres ni d'effets de lumière, pas de particules du décor,
-- et le petit décor lointain (fleurs, arbres et rochers des montagnes) est caché. On remet tout quand on l'enlève.
local modePerformance = { actif = false, caches = {}, effets = {}, particules = {} }
local function appliquerPerformance(actif)
	local Lighting = game:GetService("Lighting")
	if actif then
		modePerformance.actif = true
		if modePerformance.ombres == nil then
			modePerformance.ombres = Lighting.GlobalShadows
		end
		Lighting.GlobalShadows = false
		for _, effet in Lighting:GetChildren() do
			if (effet:IsA("BloomEffect") or effet:IsA("SunRaysEffect") or effet:IsA("DepthOfFieldEffect") or effet:IsA("BlurEffect")) and effet.Enabled then
				effet.Enabled = false
				table.insert(modePerformance.effets, effet)
			end
		end
		local carte = workspace:FindFirstChild("Carte")
		local foret = carte and carte:FindFirstChild("Foret") or workspace:FindFirstChild("Foret")
		for _, groupe in { foret and foret:FindFirstChild("Fleurs"), workspace:FindFirstChild("ForetMontagne"), workspace:FindFirstChild("DetailsMontagne") } do
			if groupe and groupe.Parent then
				table.insert(modePerformance.caches, { objet = groupe, parent = groupe.Parent })
				groupe.Parent = nil -- caché chez moi seulement
			end
		end
		for _, d in workspace:GetDescendants() do
			if d:IsA("ParticleEmitter") and d.Enabled and not d:FindFirstAncestorWhichIsA("Tool") then
				local modele = d:FindFirstAncestorWhichIsA("Model")
				if not (modele and modele:FindFirstChildOfClass("Humanoid")) then
					d.Enabled = false
					table.insert(modePerformance.particules, d)
				end
			end
		end
	elseif modePerformance.actif then
		modePerformance.actif = false
		if modePerformance.ombres ~= nil then
			Lighting.GlobalShadows = modePerformance.ombres
		end
		for _, effet in modePerformance.effets do
			effet.Enabled = true
		end
		for _, c in modePerformance.caches do
			if c.parent and c.parent.Parent then
				c.objet.Parent = c.parent
			end
		end
		for _, d in modePerformance.particules do
			if d.Parent then
				d.Enabled = true
			end
		end
		table.clear(modePerformance.effets)
		table.clear(modePerformance.caches)
		table.clear(modePerformance.particules)
	end
end
local valeursReglages = {}
local function appliquerReglages()
	Sons.groupe("Musique").Volume = valeursReglages.VolumeMusique
	Sons.groupe("Interface").Volume = valeursReglages.VolumeInterface
	Sons.groupe("Monde").Volume = valeursReglages.VolumeMonde
	Sons.groupe("Ambiance").Volume = valeursReglages.VolumeAmbiance
	joueur:SetAttribute("ReglageAnnonces", valeursReglages.Annonces)
	joueur:SetAttribute("ReglageSecousses", valeursReglages.Secousses)
	if (valeursReglages.Performance == true) ~= modePerformance.actif then
		appliquerPerformance(valeursReglages.Performance == true)
	end
end
-- le décor se construit après l'arrivée du joueur : quand il est fini, le mode performance s'y applique aussi
workspace:GetAttributeChangedSignal("MondeComplet"):Connect(function()
	if modePerformance.actif then
		appliquerPerformance(false)
		appliquerPerformance(true)
	end
end)
do
	local HttpService = game:GetService("HttpService")
	-- les réglages sauvegardés arrivent avec le reste des données (juste après « ArgentStocke »)
	local debutAttente = os.clock()
	while joueur:GetAttribute("ArgentStocke") == nil and os.clock() - debutAttente < 6 do
		task.wait(0.2)
	end
	local ok, sauves = pcall(function()
		return HttpService:JSONDecode(joueur:GetAttribute("Reglages") or "{}")
	end)
	for _, r in REGLAGES do
		local v = ok and type(sauves) == "table" and sauves[r.cle]
		if r.type == "volume" then
			valeursReglages[r.cle] = type(v) == "number" and math.clamp(v, 0, 1) or r.defaut
		else
			valeursReglages[r.cle] = type(v) == "boolean" and v or (v == nil and r.defaut) or false
		end
	end
	appliquerReglages()
	-- les sons du monde (créés par le serveur ou par les scripts) passent dans le groupe « Monde »
	local groupeMonde = Sons.groupe("Monde")
	workspace.DescendantAdded:Connect(function(objet)
		if objet:IsA("Sound") and not objet.SoundGroup then
			objet.SoundGroup = groupeMonde
		end
	end)
end

-- La fenêtre : elle tombe du haut de l'écran avec un petit rebond, des cartes blanches bien rangées en deux parties
-- (SONS et JEU), une icône dessinée pour chaque réglage, des curseurs dégradés et de vrais interrupteurs qui glissent.
local VIOLET = Color3.fromRGB(110, 90, 200)
local ouvrirReglages, fermerReglages
-- (plus petite et un peu plus bas qu'avant : elle ne touche plus le haut de l'écran)
local fenetreReglages = ui("Frame", ecran, { Name = "Reglages", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromScale(0.46, 0.68),
	BackgroundColor3 = Color3.new(1, 1, 1), Visible = false, ZIndex = 40 })
ui("UIAspectRatioConstraint", fenetreReglages, { AspectRatio = 1.02 })
ui("UISizeConstraint", fenetreReglages, { MinSize = Vector2.new(340, 330), MaxSize = Vector2.new(640, 630) })
ui("UICorner", fenetreReglages, { CornerRadius = UDim.new(0, 26) })
contourCartoon(fenetreReglages, 5)
degrade(fenetreReglages, Color3.fromRGB(255, 250, 240), Color3.fromRGB(232, 224, 255))
local echelleReglages = ui("UIScale", fenetreReglages)
-- ombre douce sous la fenêtre
local ombreReglages = ui("Frame", ecran, { Name = "OmbreReglages", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 6, 0.5, 10),
	Size = UDim2.fromScale(0.6, 0.86), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.7, Visible = false, ZIndex = 39 })
ui("UIAspectRatioConstraint", ombreReglages, { AspectRatio = 1.02 })
ui("UISizeConstraint", ombreReglages, { MinSize = Vector2.new(380, 370), MaxSize = Vector2.new(900, 880) })
ui("UICorner", ombreReglages, { CornerRadius = UDim.new(0, 26) })

-- petites icônes dessinées (dans une bulle de couleur)
local ICONES = {}
local function piece2D(parent, x, y, l, h, couleur, rotation, arrondi)
	local f = ui("Frame", parent, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(l, h), Rotation = rotation or 0,
		BackgroundColor3 = couleur or Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = parent.ZIndex + 1 })
	if arrondi ~= false then
		ui("UICorner", f, { CornerRadius = arrondi or UDim.new(1, 0) })
	end
	return f
end
ICONES.musique = function(z)
	piece2D(z, 0.38, 0.68, 0.3, 0.24)
	piece2D(z, 0.5, 0.42, 0.08, 0.52, nil, 0, UDim.new(0.3, 0))
	piece2D(z, 0.62, 0.24, 0.26, 0.1, nil, 25, UDim.new(0.5, 0))
end
ICONES.menus = function(z)
	piece2D(z, 0.5, 0.52, 0.62, 0.5, nil, 0, UDim.new(0.18, 0))
	local barre = piece2D(z, 0.5, 0.33, 0.62, 0.13, Color3.fromRGB(255, 220, 120), 0, UDim.new(0.4, 0))
	barre.ZIndex += 1
end
ICONES.jeu = function(z)
	piece2D(z, 0.32, 0.5, 0.2, 0.26, nil, 0, UDim.new(0.2, 0))
	piece2D(z, 0.44, 0.5, 0.26, 0.26, nil, 45, UDim.new(0.15, 0))
	piece2D(z, 0.68, 0.5, 0.08, 0.3, nil, 0)
	piece2D(z, 0.8, 0.5, 0.08, 0.46, nil, 0)
end
ICONES.ambiance = function(z)
	piece2D(z, 0.46, 0.32, 0.55, 0.1)
	piece2D(z, 0.54, 0.5, 0.62, 0.1)
	piece2D(z, 0.42, 0.68, 0.45, 0.1)
end
ICONES.annonces = function(z)
	piece2D(z, 0.5, 0.45, 0.66, 0.46, nil, 0, UDim.new(0.35, 0))
	piece2D(z, 0.36, 0.68, 0.16, 0.16, nil, 45, UDim.new(0.1, 0))
	for k = -1, 1 do
		piece2D(z, 0.5 + k * 0.16, 0.45, 0.09, 0.09, VIOLET).ZIndex += 1
	end
end
ICONES.performance = function(z)
	-- un éclair
	piece2D(z, 0.56, 0.3, 0.14, 0.42, nil, 25, UDim.new(0.2, 0))
	piece2D(z, 0.5, 0.5, 0.42, 0.12, nil, -10, UDim.new(0.3, 0))
	piece2D(z, 0.44, 0.7, 0.14, 0.42, nil, 25, UDim.new(0.2, 0))
end
ICONES.secousses = function(z)
	for k = 0, 3 do
		piece2D(z, 0.24 + k * 0.17, 0.5, 0.08, 0.42, nil, k % 2 == 0 and 30 or -30)
	end
end

local REGLAGES_VUE = {
	VolumeMusique = { icone = "musique", couleur = Color3.fromRGB(255, 120, 170) },
	VolumeInterface = { icone = "menus", couleur = Color3.fromRGB(120, 170, 255) },
	VolumeMonde = { icone = "jeu", couleur = Color3.fromRGB(110, 205, 130) },
	VolumeAmbiance = { icone = "ambiance", couleur = Color3.fromRGB(120, 210, 230) },
	Annonces = { icone = "annonces", couleur = Color3.fromRGB(255, 180, 80) },
	Secousses = { icone = "secousses", couleur = Color3.fromRGB(240, 110, 110) },
	Performance = { icone = "performance", couleur = Color3.fromRGB(110, 200, 120) },
}

do
	local bandeau = ui("Frame", fenetreReglages, { Size = UDim2.fromScale(1, 0.14), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 41 })
	ui("UICorner", bandeau, { CornerRadius = UDim.new(0, 26) })
	degrade(bandeau, Color3.fromRGB(150, 165, 255), Color3.fromRGB(115, 90, 230))
	-- coins du bas carrés (le bandeau se colle au contenu)
	local bas = ui("Frame", bandeau, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.4), BorderSizePixel = 0,
		BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 41 })
	degrade(bas, Color3.fromRGB(128, 115, 240), Color3.fromRGB(115, 90, 230))
	local reflet = ui("Frame", bandeau, { Position = UDim2.fromScale(0.03, 0.1), Size = UDim2.fromScale(0.94, 0.22), BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.75, ZIndex = 42 })
	ui("UICorner", reflet, { CornerRadius = UDim.new(1, 0) })
	local roue = ui("Frame", bandeau, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.04, 0.5), Size = UDim2.fromScale(0.62, 0.62),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = 43 })
	iconeReglages(roue)
	for _, enfant in roue:GetDescendants() do
		if enfant:IsA("GuiObject") then
			enfant.ZIndex = 43
		end
	end
	task.spawn(function()
		-- la roue dentée tourne doucement tant que la fenêtre est ouverte
		while true do
			if fenetreReglages.Visible then
				for _, enfant in roue:GetChildren() do
					if enfant:IsA("GuiObject") then
						local angle = math.rad(1.5)
						local p = enfant.Position
						local dx, dy = p.X.Scale - 0.5, p.Y.Scale - 0.5
						enfant.Position = UDim2.fromScale(0.5 + dx * math.cos(angle) - dy * math.sin(angle), 0.5 + dx * math.sin(angle) + dy * math.cos(angle))
						enfant.Rotation += 1.5
					end
				end
			end
			task.wait(1 / 30)
		end
	end)
	texte(bandeau, "SETTINGS", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.2), Size = UDim2.fromScale(0.56, 0.6), Font = Enum.Font.FredokaOne, ZIndex = 43 })
	local fermer = boutonCartoon(bandeau, "X", Color3.fromRGB(240, 90, 100), { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.96, 0.5),
		Size = UDim2.fromScale(0.68, 0.68), SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = 44 })
	Croix.poser(fermer)
	fermer.Activated:Connect(function()
		fermerReglages()
	end)

	local liste = ui("ScrollingFrame", fenetreReglages, { Position = UDim2.fromScale(0.04, 0.16), Size = UDim2.fromScale(0.92, 0.82), BackgroundTransparency = 1,
		BorderSizePixel = 0, ScrollBarThickness = 5, ScrollBarImageColor3 = VIOLET, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 41 })
	-- hauteur de défilement calculée à la main : la taille auto se trompait et coupait le bas (section JEU)
	liste.AutomaticCanvasSize = Enum.AutomaticSize.None
	local dispositionReglages = ui("UIListLayout", liste, { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder })
	ui("UIPadding", liste, { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 10) })
	local function hauteurReglages()
		liste.CanvasSize = UDim2.fromOffset(0, dispositionReglages.AbsoluteContentSize.Y + 24)
	end
	dispositionReglages:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(hauteurReglages)
	hauteurReglages()

	local HttpService = game:GetService("HttpService")
	local UserInputService = game:GetService("UserInputService")
	local evReglages = remotes:WaitForChild("Reglages", 20)
	local envoi = nil
	local function sauver()
		appliquerReglages()
		-- on attend un peu avant d'envoyer (un curseur qu'on glisse envoie une seule fois)
		if envoi then
			task.cancel(envoi)
		end
		envoi = task.delay(1, function()
			envoi = nil
			if evReglages then
				evReglages:FireServer(HttpService:JSONEncode(valeursReglages))
			end
		end)
	end

	local ordre = 0
	local function titreSection(contenu)
		ordre += 1
		local t = texte(liste, contenu, { LayoutOrder = ordre, Size = UDim2.fromScale(1, 0.05), TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = VIOLET, Font = Enum.Font.FredokaOne, ZIndex = 42 })
		local trait = t:FindFirstChildOfClass("UIStroke")
		if trait then
			trait.Enabled = false
		end
		ui("UIAspectRatioConstraint", t, { AspectRatio = 16, AspectType = Enum.AspectType.ScaleWithParentSize, DominantAxis = Enum.DominantAxis.Width })
	end

	for k, r in REGLAGES do
		if k == 1 then
			titreSection("SOUND")
		elseif r.type == "oui" and REGLAGES[k - 1].type ~= "oui" then
			titreSection("GAME")
		end
		local vue = REGLAGES_VUE[r.cle] or { icone = "menus", couleur = VIOLET }
		ordre += 1
		local carte = ui("Frame", liste, { LayoutOrder = ordre, Size = UDim2.fromScale(1, 0.12), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 42 })
		ui("UIAspectRatioConstraint", carte, { AspectRatio = 6.2, AspectType = Enum.AspectType.ScaleWithParentSize, DominantAxis = Enum.DominantAxis.Width })
		ui("UICorner", carte, { CornerRadius = UDim.new(0.28, 0) })
		contourCartoon(carte, 2.5, Color3.fromRGB(70, 58, 120))
		-- bulle de couleur avec son icône
		local bulle = ui("Frame", carte, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.025, 0.5), Size = UDim2.fromScale(0.72, 0.72),
			SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = vue.couleur, ZIndex = 43 })
		rond(bulle)
		contourCartoon(bulle, 2, vue.couleur:Lerp(Color3.new(0, 0, 0), 0.35))
		degrade(bulle, vue.couleur:Lerp(Color3.new(1, 1, 1), 0.3), vue.couleur:Lerp(Color3.new(0, 0, 0), 0.1))
		local dessin = ui("Frame", bulle, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.78, 0.78),
			BackgroundTransparency = 1, ZIndex = 43 })
		ICONES[vue.icone](dessin)
		local nom = texte(carte, r.nom, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.15, 0.5), Size = UDim2.fromScale(0.34, 0.42), TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = CONTOUR, Font = Enum.Font.FredokaOne, ZIndex = 43 })
		local trait = nom:FindFirstChildOfClass("UIStroke")
		if trait then
			trait.Enabled = false
		end

		if r.type == "volume" then
			-- curseur : on clique ou on glisse sur la barre
			local rail = ui("TextButton", carte, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.535, 0.5), Size = UDim2.fromScale(0.31, 0.2),
				BackgroundColor3 = Color3.fromRGB(222, 216, 240), Text = "", AutoButtonColor = false, ZIndex = 43 })
			ui("UICorner", rail, { CornerRadius = UDim.new(1, 0) })
			ui("UIStroke", rail, { Color = Color3.fromRGB(180, 170, 210), Thickness = 1.5 })
			local plein = ui("Frame", rail, { Size = UDim2.fromScale(valeursReglages[r.cle], 1), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 44 })
			ui("UICorner", plein, { CornerRadius = UDim.new(1, 0) })
			degrade(plein, vue.couleur:Lerp(Color3.new(1, 1, 1), 0.2), vue.couleur, 0)
			local poignee = ui("Frame", rail, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(valeursReglages[r.cle], 0.5), Size = UDim2.fromScale(2.3, 2.3),
				SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 45 })
			rond(poignee)
			contourCartoon(poignee, 2.5)
			local point = ui("Frame", poignee, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.38, 0.38),
				BackgroundColor3 = vue.couleur, ZIndex = 46 })
			rond(point)
			local pastille = ui("Frame", carte, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.975, 0.5), Size = UDim2.fromScale(0.1, 0.5),
				BackgroundColor3 = Color3.fromRGB(244, 240, 255), ZIndex = 43 })
			ui("UICorner", pastille, { CornerRadius = UDim.new(1, 0) })
			local pourcent = texte(pastille, math.floor(valeursReglages[r.cle] * 100) .. "%", { Position = UDim2.fromScale(0.08, 0.15), Size = UDim2.fromScale(0.84, 0.7),
				ZIndex = 44, TextColor3 = VIOLET, Font = Enum.Font.FredokaOne })
			local tp = pourcent:FindFirstChildOfClass("UIStroke")
			if tp then
				tp.Enabled = false
			end
			local glisse = false
			local function regler(x)
				local v = math.clamp((x - rail.AbsolutePosition.X) / math.max(rail.AbsoluteSize.X, 1), 0, 1)
				v = math.floor(v * 20 + 0.5) / 20
				valeursReglages[r.cle] = v
				plein.Size = UDim2.fromScale(v, 1)
				poignee.Position = UDim2.fromScale(v, 0.5)
				pourcent.Text = math.floor(v * 100) .. "%"
				sauver()
			end
			rail.InputBegan:Connect(function(entree)
				if entree.UserInputType == Enum.UserInputType.MouseButton1 or entree.UserInputType == Enum.UserInputType.Touch then
					glisse = true
					tween(poignee, 0.1, { Size = UDim2.fromScale(2.7, 2.7) })
					regler(entree.Position.X)
				end
			end)
			UserInputService.InputChanged:Connect(function(entree)
				if glisse and (entree.UserInputType == Enum.UserInputType.MouseMovement or entree.UserInputType == Enum.UserInputType.Touch) then
					regler(entree.Position.X)
				end
			end)
			UserInputService.InputEnded:Connect(function(entree)
				if entree.UserInputType == Enum.UserInputType.MouseButton1 or entree.UserInputType == Enum.UserInputType.Touch then
					if glisse then
						Sons.jouer("Clic")
						tween(poignee, 0.15, { Size = UDim2.fromScale(2.3, 2.3) }, Enum.EasingStyle.Back)
					end
					glisse = false
				end
			end)
		else
			-- interrupteur : une pilule où le rond glisse à droite (OUI, vert) ou à gauche (NON, gris)
			local pilule = ui("TextButton", carte, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.975, 0.5), Size = UDim2.fromScale(0.22, 0.56),
				BackgroundColor3 = Color3.new(1, 1, 1), Text = "", AutoButtonColor = false, ZIndex = 43 })
			ui("UICorner", pilule, { CornerRadius = UDim.new(1, 0) })
			contourCartoon(pilule, 2.5)
			local mot = texte(pilule, "", { Size = UDim2.fromScale(0.5, 0.62), Font = Enum.Font.FredokaOne, ZIndex = 44 })
			local rondInter = ui("Frame", pilule, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.8), SizeConstraint = Enum.SizeConstraint.RelativeYY,
				BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 45 })
			rond(rondInter)
			contourCartoon(rondInter, 2)
			local function afficherInter(anime)
				local actif = valeursReglages[r.cle]
				local couleur = actif and Color3.fromRGB(95, 205, 115) or Color3.fromRGB(175, 170, 190)
				local position = UDim2.fromScale(actif and 0.78 or 0.22, 0.5)
				mot.Text = actif and "ON" or "OFF"
				mot.Position = UDim2.fromScale(actif and 0.1 or 0.42, 0.19)
				if anime then
					tween(pilule, 0.18, { BackgroundColor3 = couleur })
					tween(rondInter, 0.22, { Position = position }, Enum.EasingStyle.Back)
				else
					pilule.BackgroundColor3 = couleur
					rondInter.Position = position
				end
			end
			afficherInter(false)
			pilule.Activated:Connect(function()
				Sons.jouer("Clic")
				valeursReglages[r.cle] = not valeursReglages[r.cle]
				afficherInter(true)
				sauver()
			end)
		end
	end
end

-- ouverture : la fenêtre tombe du haut et rebondit ; fermeture : elle remonte vite
local animReglages = 0
ouvrirReglages = function()
	animReglages += 1
	fenetreReglages.Visible = true
	ombreReglages.Visible = false -- (l'ombre faisait un gros rectangle noir derrière la fenêtre : retirée)
	Sons.jouer("OuvrirMenu")
	fenetreReglages.Position = UDim2.fromScale(0.5, -0.45)
	ombreReglages.Position = UDim2.new(0.5, 6, -0.45, 10)
	fenetreReglages.Rotation = 0 -- (pas de rotation : une fenêtre penchée ne coupe plus ce qui dépasse de la liste)
	echelleReglages.Scale = 1
	tween(fenetreReglages, 0.5, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back)
	tween(ombreReglages, 0.5, { Position = UDim2.new(0.5, 6, 0.5, 10) }, Enum.EasingStyle.Back)
end
fermerReglages = function()
	animReglages += 1
	local numero = animReglages
	Sons.jouer("FermerMenu")
	tween(fenetreReglages, 0.22, { Position = UDim2.fromScale(0.5, -0.45) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	tween(ombreReglages, 0.22, { Position = UDim2.new(0.5, 6, -0.45, 10) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.23, function()
		if numero == animReglages then
			fenetreReglages.Visible = false
			ombreReglages.Visible = false
		end
	end)
end
boutonHUD(7, "Settings", Color3.fromRGB(130, 140, 190), iconeReglages, function()
	sac.Visible = false
	index.Visible = false
	if fenetreReglages.Visible then
		fermerReglages()
	else
		ouvrirReglages()
	end
end)

-- ----- Cadeau : petite icône en haut à droite, de la taille des boutons de Roblox -----
local GuiService = game:GetService("GuiService")
local boutonCadeau = ui("TextButton", ecran, { Name = "Cadeau", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12),
	Size = UDim2.fromOffset(44, 44), BackgroundColor3 = Color3.fromRGB(18, 18, 22), BackgroundTransparency = 0.3, Text = "", AutoButtonColor = true,
	ZIndex = 30 })
rond(boutonCadeau)
local zoneCadeau = ui("Frame", boutonCadeau, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.56, 0.56),
	BackgroundTransparency = 1, ZIndex = 31 })
iconeCadeau(zoneCadeau)
for _, enfant in zoneCadeau:GetDescendants() do
	if enfant:IsA("GuiObject") then
		enfant.ZIndex = 32
	end
end
-- se cale à droite de la barre du haut de Roblox, à la même hauteur que ses boutons
local function placerCadeau()
	local ok, zone = pcall(function()
		return GuiService.TopbarInset
	end)
	if ok and zone and zone.Height > 0 then
		local taille = math.min(44, zone.Height - 4)
		boutonCadeau.Size = UDim2.fromOffset(taille, taille)
		boutonCadeau.Position = UDim2.fromOffset(zone.Max.X - 4, zone.Min.Y + (zone.Height - taille) / 2)
	end
end
placerCadeau()
pcall(function()
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(placerCadeau)
end)
-- bouton Boutique (Robux) juste à gauche du cadeau : une pastille verte large, bien visible, qui pulse doucement
local boutonRobux = ui("TextButton", ecran, { Name = "Robux", AnchorPoint = Vector2.new(1, 0), Size = boutonCadeau.Size,
	BackgroundColor3 = Color3.fromRGB(70, 196, 108), Text = "", AutoButtonColor = true, ZIndex = 30 })
rond(boutonRobux)
ui("UIStroke", boutonRobux, { Color = Color3.fromRGB(18, 70, 34), Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
local pastilleRobux = ui("Frame", boutonRobux, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromScale(0.8, 0.8),
	SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = Color3.fromRGB(255, 255, 255), ZIndex = 31 })
rond(pastilleRobux)
local texteR = ui("TextLabel", pastilleRobux, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "R$", TextScaled = true, ZIndex = 32,
	FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.ExtraBold), TextColor3 = Color3.fromRGB(40, 140, 70) })
ui("UIPadding", texteR, { PaddingTop = UDim.new(0.2, 0), PaddingBottom = UDim.new(0.2, 0), PaddingLeft = UDim.new(0.12, 0), PaddingRight = UDim.new(0.12, 0) })
local texteBoutique = ui("TextLabel", boutonRobux, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.new(0.62, 0, 0.5, 0),
	Text = "Shop", TextScaled = true, ZIndex = 31, FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json"), TextColor3 = Color3.new(1, 1, 1) })
local _ = texteBoutique
local echelleRobux = ui("UIScale", boutonRobux)
local function placerRobux()
	local h = boutonCadeau.Size.Y.Offset
	boutonRobux.Size = UDim2.fromOffset(math.floor(h * 2.9), h)
	boutonRobux.Position = boutonCadeau.Position - UDim2.fromOffset(boutonCadeau.Size.X.Offset + 8, 0)
end
placerRobux()
boutonCadeau:GetPropertyChangedSignal("Position"):Connect(placerRobux)
boutonCadeau:GetPropertyChangedSignal("Size"):Connect(placerRobux)
task.spawn(function()
	while boutonRobux.Parent do
		task.wait(6)
		TweenService:Create(echelleRobux, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 1, true), { Scale = 1.08 }):Play()
	end
end)
boutonRobux.Activated:Connect(function()
	Sons.jouer("Clic")
	sac.Visible = false
	index.Visible = false
	joueur:SetAttribute("OuvrirFenetre", "Robux" .. os.clock())
end)

boutonCadeau.Activated:Connect(function()
	Sons.jouer("Clic")
	joueur:SetAttribute("OuvrirCadeau", os.clock())
end)
-- pastille rouge quand le cadeau du jour est prêt
local pastilleCadeau = ui("Frame", boutonCadeau, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.88, 0.14), Size = UDim2.fromScale(0.3, 0.3),
	BackgroundColor3 = Color3.fromRGB(255, 50, 60), ZIndex = 33, Visible = false })
rond(pastilleCadeau)
ui("UIStroke", pastilleCadeau, { Color = Color3.new(1, 1, 1), Thickness = 1.5 })
task.spawn(function()
	while true do
		local dernier = joueur:GetAttribute("CadeauDernier") or 0
		pastilleCadeau.Visible = joueur:GetAttribute("CadeauDernier") ~= nil and workspace:GetServerTimeNow() - dernier >= Config.CADEAU_DELAI
		task.wait(2)
	end
end)

-- la liste des joueurs de Roblox (propre, en haut à droite) est remise
task.spawn(function()
	for _ = 1, 10 do
		if pcall(game:GetService("StarterGui").SetCoreGuiEnabled, game:GetService("StarterGui"), Enum.CoreGuiType.PlayerList, true) then
			break
		end
		task.wait(1)
	end
end)

-- ===== Dans la boutique, les autres boutons disparaissent pour laisser toute la place aux œufs =====
local function majHUD()
	local cacher = boutique.Visible
	gauche.Visible = not cacher
	boutonCadeau.Visible = not cacher
	boutonRobux.Visible = not cacher
	local barreBas = ecran:FindFirstChild("BarreObjets")
	if barreBas then
		barreBas.Visible = not cacher
	end
	local sprint = ecran:FindFirstChild("Sprint")
	if sprint then
		sprint.Visible = not cacher
	end
	if cacher then
		sac.Visible = false
		index.Visible = false
	end
end
boutique:GetPropertyChangedSignal("Visible"):Connect(majHUD)

-- ===== Nouveau stock : un message comme les autres =====
remotes:WaitForChild("NouveauStock").OnClientEvent:Connect(function()
	Sons.jouer("NouveauStock")
	notifier("New stock in the shop!", Color3.fromRGB(255, 225, 120))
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

local barreObjets = ui("Frame", ecran, { Name = "BarreObjets", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8),
	Size = UDim2.fromScale(0.5, 0.08), BackgroundTransparency = 1 })
ui("UIListLayout", barreObjets, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
	VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder })

local function outilsDuJoueur()
	local liste = {}
	for _, endroit in { joueur:FindFirstChildOfClass("Backpack"), joueur.Character } do
		if endroit then
			for _, outil in endroit:GetChildren() do
				if outil:IsA("Tool") and (outil:GetAttribute("Geode") or outil:GetAttribute("Pet") or outil:GetAttribute("Arme") or outil:GetAttribute("Pierre")) then
					table.insert(liste, outil)
				end
			end
		end
	end
	table.sort(liste, function(a, b)
		local oa = a:GetAttribute("Arme") and 0 or table.find(Config.LISTE_OEUFS, a:GetAttribute("Geode")) or 99
		local ob = b:GetAttribute("Arme") and 0 or table.find(Config.LISTE_OEUFS, b:GetAttribute("Geode")) or 99
		if oa ~= ob then
			return oa < ob
		end
		return a.Name < b.Name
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

-- petite image 2D de chaque arme, faite de formes simples avec contours (style dessin animé)
local function dessinerArme(zone, arme)
	local contour = Color3.fromRGB(30, 25, 40)
	local pivot = ui("Frame", zone, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1, Rotation = 45, ZIndex = 3 })
	local function forme(x, y, l, h, couleur, rayon, z, rotation)
		local f = ui("Frame", pivot, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(l, h),
			BackgroundColor3 = couleur, ZIndex = z or 3, Rotation = rotation or 0 })
		ui("UICorner", f, { CornerRadius = UDim.new(rayon or 0.25, 0) })
		ui("UIStroke", f, { Color = contour, Thickness = 1.6 })
		return f
	end
	local function reflet(parent)
		local r = ui("Frame", parent, { Position = UDim2.fromScale(0.15, 0.05), Size = UDim2.fromScale(0.28, 0.9), BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.45, ZIndex = (parent.ZIndex or 3) + 1 })
		ui("UICorner", r, { CornerRadius = UDim.new(0.5, 0) })
	end
	local couleur = arme.couleur
	local clair = couleur:Lerp(Color3.new(1, 1, 1), 0.45)
	local orC = Color3.fromRGB(240, 190, 70)
	local cuir = Color3.fromRGB(120, 75, 45)
	if arme.forme == "hache" or arme.forme == "faux" or arme.forme == "marteau" then
		-- long manche en bois
		local manche = forme(0.5, 0.56, 0.1, 0.8, Color3.fromRGB(150, 100, 60), 0.4, 3)
		reflet(manche)
		forme(0.5, 0.8, 0.13, 0.08, cuir, 0.3, 4)
		forme(0.5, 0.68, 0.13, 0.08, cuir, 0.3, 4)
		if arme.forme == "hache" then
			local fer = forme(0.66, 0.24, 0.32, 0.34, clair, 0.45, 5)
			local tranchant = forme(0.78, 0.24, 0.12, 0.42, couleur, 0.6, 6)
			reflet(fer)
			local _ = tranchant
			forme(0.36, 0.24, 0.14, 0.16, couleur, 0.3, 5)
		elseif arme.forme == "marteau" then
			local tete = forme(0.5, 0.2, 0.62, 0.3, couleur, 0.2, 5)
			reflet(tete)
			forme(0.5, 0.2, 0.18, 0.34, orC, 0.2, 6)
			local rune = forme(0.5, 0.2, 0.08, 0.12, clair, 0.5, 7)
			local _ = rune
		else
			local lame = forme(0.32, 0.16, 0.5, 0.12, couleur, 0.6, 5, -20)
			reflet(lame)
			forme(0.12, 0.24, 0.12, 0.1, clair, 0.6, 6, -50)
			forme(0.5, 0.16, 0.12, 0.12, orC, 0.3, 6)
		end
	else
		-- épée : lame avec arête claire et pointe, garde dorée, poignée en cuir, pommeau
		local lame = forme(0.5, 0.36, 0.16, 0.56, couleur, 0.2, 3)
		reflet(lame)
		local pointe = forme(0.5, 0.09, 0.115, 0.115, couleur, 0.15, 3, 45)
		local _ = pointe
		local arete = ui("Frame", lame, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.06), Size = UDim2.fromScale(0.14, 0.86),
			BackgroundColor3 = clair, ZIndex = 5 })
		ui("UICorner", arete, { CornerRadius = UDim.new(0.5, 0) })
		forme(0.5, 0.66, 0.46, 0.08, orC, 0.5, 6)
		forme(0.26, 0.64, 0.08, 0.1, orC, 0.5, 6)
		forme(0.74, 0.64, 0.08, 0.1, orC, 0.5, 6)
		forme(0.5, 0.66, 0.08, 0.08, Color3.fromRGB(230, 60, 80), 0.5, 7)
		forme(0.5, 0.79, 0.1, 0.18, cuir, 0.3, 4)
		forme(0.5, 0.91, 0.14, 0.09, orC, 0.5, 5)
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
		local nomPet = outil:GetAttribute("Pet")
		local infosPet = nomPet and Config.PETS_PAR_NOM[nomPet]
		local arme = outil:GetAttribute("Arme") and Config.ARMES[outil:GetAttribute("Arme")]
		local pierre = outil:GetAttribute("Pierre") and Config.NIVEAUX_PIERRES[outil:GetAttribute("Pierre")]
		local geode = Config.OEUFS[cle] or { couleur = pierre and pierre.couleur or (arme and arme.couleur) or (infosPet and Config.RARETES[infosPet.rarete].couleur) or Color3.new(1, 1, 1) }
		local enMain = outil.Parent == joueur.Character
		-- case cartoon comme les cartes d'œufs : fond dégradé de la couleur de l'objet, halo rond derrière,
		-- gros contour arrondi ; celle qu'on tient grossit un peu et a un contour blanc
		local case = ui("TextButton", barreObjets, { LayoutOrder = numero, Size = UDim2.fromScale(0.13, 1), Text = "", AutoButtonColor = false,
			BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0 })
		ui("UIAspectRatioConstraint", case, { AspectRatio = 1 })
		ui("UICorner", case, { CornerRadius = UDim.new(0.24, 0) })
		ui("UIGradient", case, { Rotation = 90, Color = ColorSequence.new(geode.couleur:Lerp(Color3.fromRGB(30, 24, 46), enMain and 0.25 or 0.45),
			Color3.fromRGB(30, 24, 46)) })
		ui("UIStroke", case, { Color = enMain and Color3.new(1, 1, 1) or geode.couleur:Lerp(Color3.new(0, 0, 0), 0.25), Thickness = enMain and 4 or 3,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
		ui("UIScale", case, { Scale = enMain and 1.1 or 1 })
		local halo = ui("Frame", case, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.74, 0.74),
			BackgroundColor3 = geode.couleur:Lerp(Color3.new(1, 1, 1), 0.4), BackgroundTransparency = 0.75, ZIndex = 1 })
		ui("UICorner", halo, { CornerRadius = UDim.new(1, 0) })
		local reflet = ui("Frame", case, { Position = UDim2.fromScale(0.1, 0.06), Size = UDim2.fromScale(0.8, 0.22), BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.88, ZIndex = 1 })
		ui("UICorner", reflet, { CornerRadius = UDim.new(1, 0) })
		local zone = ui("Frame", case, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.7, 0.7),
			BackgroundTransparency = 1 })
		if arme then
			-- la vraie arme du pack en 3D ; sinon le petit dessin 2D
			if not ApercuArme.creer(zone, arme, 3) then
				dessinerArme(zone, arme)
			end
		elseif nomPet then
			portraitPet(zone, nomPet, 2)
		elseif pierre and vuePierre3D(zone, outil:GetAttribute("Pierre"), outil) then
			-- la vraie pierre du pack « Géode » de ce niveau, en 3D (voir vuePierre3D)
		elseif pierre then
			-- (sans pack) petite pierre dessinée : caillou arrondi avec un reflet et des éclats de la couleur du niveau
			local caillou = ui("Frame", zone, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromScale(0.86, 0.7),
				BackgroundColor3 = pierre.couleur:Lerp(Color3.fromRGB(120, 115, 110), 0.45), ZIndex = 3 })
			ui("UICorner", caillou, { CornerRadius = UDim.new(0.45, 0) })
			ui("UIStroke", caillou, { Color = Color3.fromRGB(30, 25, 40), Thickness = 2 })
			for k, e in { { 0.3, 0.4, 0.22 }, { 0.62, 0.55, 0.28 }, { 0.45, 0.72, 0.16 } } do
				local eclat = ui("Frame", caillou, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(e[1], e[2]), Size = UDim2.fromScale(e[3], e[3] * 1.3),
					Rotation = 45 * k, BackgroundColor3 = pierre.couleur:Lerp(Color3.new(1, 1, 1), 0.15), ZIndex = 4 })
				ui("UICorner", eclat, { CornerRadius = UDim.new(0.2, 0) })
			end
			local reflet = ui("Frame", caillou, { Position = UDim2.fromScale(0.16, 0.1), Size = UDim2.fromScale(0.3, 0.16), BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.5, ZIndex = 5 })
			ui("UICorner", reflet, { CornerRadius = UDim.new(1, 0) })
		else
			dessinerGeode(zone, geode.style, 2)
		end
		local nombre = string.match(outil.Name, "x(%d+)$") or "1"
		if not (nomPet or arme) then
			-- petite pastille du nombre, en bas à droite
			local pastille = ui("Frame", case, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(0.96, 0.96), Size = UDim2.fromScale(0.5, 0.28),
				BackgroundColor3 = Color3.fromRGB(60, 170, 80), ZIndex = 5 })
			ui("UICorner", pastille, { CornerRadius = UDim.new(1, 0) })
			ui("UIStroke", pastille, { Color = Color3.fromRGB(20, 70, 35), Thickness = 2 })
			texte(pastille, "x" .. nombre, { Position = UDim2.fromScale(0.08, 0.08), Size = UDim2.fromScale(0.84, 0.84), ZIndex = 6 })
		end
		-- numéro de la touche, dans une petite pastille ronde en haut à gauche
		local touche = ui("Frame", case, { Position = UDim2.fromScale(0.06, 0.06), Size = UDim2.fromScale(0.3, 0.3), BackgroundColor3 = Color3.fromRGB(30, 24, 46),
			BackgroundTransparency = 0.2, ZIndex = 5 })
		ui("UICorner", touche, { CornerRadius = UDim.new(1, 0) })
		texte(touche, tostring(numero), { Position = UDim2.fromScale(0.15, 0.1), Size = UDim2.fromScale(0.7, 0.8), TextColor3 = Color3.fromRGB(235, 230, 250), ZIndex = 6 })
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

local TOUCHES = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.Six, Enum.KeyCode.Seven, Enum.KeyCode.Eight, Enum.KeyCode.Nine }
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
local BONUS_ROUTE = 1.3 -- on va un peu plus vite sur la route qui relie les bases (sans message)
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
			end
		end
	end
end)
