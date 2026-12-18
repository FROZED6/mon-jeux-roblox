-- Fenêtres de progression : Rebirth, Bonus permanents, Machine à fusion et Armurerie.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Sons = require(Shared:WaitForChild("Sons"))
local Croix = require(Shared:WaitForChild("Croix"))
local PieceP = require(Shared:WaitForChild("PieceP"))
local ModelesPets = require(Shared:WaitForChild("ModelesPets"))
local ApercuArme = require(Shared:WaitForChild("ApercuArme"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local joueur = Players.LocalPlayer

local POLICE = Enum.Font.LuckiestGuy
local ecran = Instance.new("ScreenGui")
ecran.Name = "EcranProgression"
ecran.ResetOnSpawn = false
ecran.IgnoreGuiInset = true
ecran.ScreenInsets = Enum.ScreenInsets.None
ecran.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ecran.DisplayOrder = 2
ecran.Parent = joueur:WaitForChild("PlayerGui")

-- ===== Petits outils =====
local function tween(objet, duree, props, style)
	local t = TweenService:Create(objet, TweenInfo.new(duree, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	t:Play()
	return t
end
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
local function coin(objet, r)
	ui("UICorner", objet, { CornerRadius = r or UDim.new(0, 12) })
end
local function degrade(objet, a, b, rotation)
	return ui("UIGradient", objet, { Color = ColorSequence.new(a, b), Rotation = rotation or 90 })
end
local function texte(parent, contenu, props)
	local t = ui("TextLabel", parent, { BackgroundTransparency = 1, Font = POLICE, Text = contenu, TextColor3 = Color3.new(1, 1, 1), TextScaled = true })
	ui("UIStroke", t, { Thickness = 2 })
	for cle, valeur in props or {} do
		t[cle] = valeur
	end
	return t
end
local function bouton(parent, contenu, couleur, props)
	local b = ui("TextButton", parent, { BackgroundColor3 = Color3.new(1, 1, 1), Text = "", AutoButtonColor = true })
	coin(b, UDim.new(0.3, 0))
	degrade(b, couleur:Lerp(Color3.new(1, 1, 1), 0.25), couleur:Lerp(Color3.new(0, 0, 0), 0.2))
	ui("UIStroke", b, { Color = couleur:Lerp(Color3.new(0, 0, 0), 0.55), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	local t = texte(b, contenu, { Position = UDim2.fromScale(0.06, 0.14), Size = UDim2.fromScale(0.88, 0.72) })
	for cle, valeur in props or {} do
		b[cle] = valeur
	end
	return b, t
end
local function formater(n)
	return Config.abreger(n) .. " $"
end
local function argent()
	local stats = joueur:FindFirstChild("leaderstats")
	local a = stats and stats:FindFirstChild("Argent")
	return a and a.Value or 0
end

-- portrait 3D d'un pet
local function portraitPet(parent, nomPet, z)
	local infos = Config.PETS_PAR_NOM[nomPet]
	local vue = ui("ViewportFrame", parent, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z, Ambient = Color3.fromRGB(170, 170, 180),
		LightColor = Color3.fromRGB(255, 250, 240), LightDirection = Vector3.new(-1, -1.4, -0.8) })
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

-- icône 2D d'une arme (dessinée avec des cadres)
local function iconeArme(parent, arme, z)
	local zone = ui("Frame", parent, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z, Rotation = -40 })
	local manche = Color3.fromRGB(110, 70, 40)
	local function f(pos, taille, couleur, rond)
		local c = ui("Frame", zone, { AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = taille, BackgroundColor3 = couleur, ZIndex = z })
		coin(c, rond and UDim.new(1, 0) or UDim.new(0.3, 0))
		ui("UIStroke", c, { Color = Color3.fromRGB(30, 25, 35), Thickness = 1.5 })
		return c
	end
	if arme.forme == "epee" then
		f(UDim2.fromScale(0.5, 0.38), UDim2.fromScale(0.14, 0.6), arme.couleur)
		f(UDim2.fromScale(0.5, 0.7), UDim2.fromScale(0.46, 0.08), Color3.fromRGB(220, 180, 80))
		f(UDim2.fromScale(0.5, 0.84), UDim2.fromScale(0.1, 0.2), manche)
	elseif arme.forme == "hache" then
		f(UDim2.fromScale(0.5, 0.55), UDim2.fromScale(0.1, 0.8), manche)
		f(UDim2.fromScale(0.62, 0.24), UDim2.fromScale(0.36, 0.3), arme.couleur)
	elseif arme.forme == "marteau" then
		f(UDim2.fromScale(0.5, 0.58), UDim2.fromScale(0.1, 0.75), manche)
		f(UDim2.fromScale(0.5, 0.2), UDim2.fromScale(0.56, 0.28), arme.couleur)
	else -- faux
		f(UDim2.fromScale(0.5, 0.55), UDim2.fromScale(0.08, 0.85), manche)
		f(UDim2.fromScale(0.36, 0.15), UDim2.fromScale(0.5, 0.1), arme.couleur)
	end
	return zone
end

-- ===== Fenêtre générique =====
local fenetres = {}
local function fenetre(nom, titre, couleur)
	local cadre = ui("Frame", ecran, { Name = nom, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.62, 0.72),
		BackgroundColor3 = Color3.new(1, 1, 1), Visible = false, ZIndex = 20 })
	coin(cadre, UDim.new(0, 20))
	degrade(cadre, couleur:Lerp(Color3.fromRGB(20, 18, 32), 0.7), Color3.fromRGB(18, 16, 28))
	ui("UIStroke", cadre, { Color = couleur, Thickness = 3 })
	ui("UIAspectRatioConstraint", cadre, { AspectRatio = 1.5 })
	local echelle = ui("UIScale", cadre)
	local entete = ui("Frame", cadre, { Size = UDim2.fromScale(1, 0.13), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 21 })
	coin(entete, UDim.new(0, 20))
	degrade(entete, couleur:Lerp(Color3.new(1, 1, 1), 0.2), couleur:Lerp(Color3.new(0, 0, 0), 0.25))
	texte(entete, titre, { Position = UDim2.fromScale(0.03, 0.15), Size = UDim2.fromScale(0.6, 0.7), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 22 })
	local fermer = bouton(entete, "X", Color3.fromRGB(235, 75, 75), { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.985, 0.5),
		Size = UDim2.fromScale(0.08, 0.72), ZIndex = 22 })
	ui("UIAspectRatioConstraint", fermer, { AspectRatio = 1 })
	for _, d in fermer:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 23
		end
	end
	Croix.poser(fermer)
	local contenu = ui("Frame", cadre, { Position = UDim2.fromScale(0.03, 0.16), Size = UDim2.fromScale(0.94, 0.81), BackgroundTransparency = 1, ZIndex = 21 })
	local infos = { cadre = cadre, contenu = contenu, entete = entete }
	fermer.Activated:Connect(function()
		Sons.jouer("FermerMenu")
		cadre.Visible = false
	end)
	function infos.ouvrir()
		for autre, f in fenetres do
			if autre ~= nom then
				f.cadre.Visible = false
			end
		end
		if not cadre.Visible then
			Sons.jouer("OuvrirMenu")
		end
		if infos.rafraichir then
			infos.rafraichir()
		end
		cadre.Visible = true
		echelle.Scale = 0.85
		tween(echelle, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	fenetres[nom] = infos
	return infos
end

-- ===== Rebirth =====
local rebirth = fenetre("Rebirth", "REBIRTH", Color3.fromRGB(255, 170, 60))
do
	local c = rebirth.contenu
	local etat = texte(c, "", { Position = UDim2.fromScale(0, 0.02), Size = UDim2.fromScale(1, 0.12), ZIndex = 22, TextColor3 = Color3.fromRGB(255, 220, 140) })
	local fleche = texte(c, "", { Position = UDim2.fromScale(0, 0.17), Size = UDim2.fromScale(1, 0.17), ZIndex = 22 })
	local gardes = texte(c, "", { Position = UDim2.fromScale(0.05, 0.4), Size = UDim2.fromScale(0.9, 0.07),
		ZIndex = 22, TextColor3 = Color3.fromRGB(140, 255, 150) })
	texte(c, "You lose: money, base upgrades, relics and your other pets", { Position = UDim2.fromScale(0.05, 0.49), Size = UDim2.fromScale(0.9, 0.07),
		ZIndex = 22, TextColor3 = Color3.fromRGB(255, 140, 140) })
	local barre = ui("Frame", c, { Position = UDim2.fromScale(0.1, 0.62), Size = UDim2.fromScale(0.8, 0.07), BackgroundColor3 = Color3.fromRGB(40, 36, 55), ZIndex = 22 })
	coin(barre, UDim.new(1, 0))
	local plein = ui("Frame", barre, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 23 })
	coin(plein, UDim.new(1, 0))
	degrade(plein, Color3.fromRGB(255, 220, 90), Color3.fromRGB(255, 140, 40), 0)
	local texteBarre = texte(barre, "", { Size = UDim2.fromScale(1, 1), ZIndex = 24 })
	local b, tb = bouton(c, "", Color3.fromRGB(255, 160, 50), { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.78),
		Size = UDim2.fromScale(0.5, 0.16), ZIndex = 22 })
	for _, d in b:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 23
		end
	end
	function rebirth.rafraichir()
		local stats = joueur:FindFirstChild("leaderstats")
		local fait = stats and stats:FindFirstChild("Rebirths") and stats.Rebirths.Value or 0
		local prix = Config.prixRebirth(fait)
		etat.Text = "Rebirths done: " .. fait
		local noms = Config.petsGardesRebirth(joueur)
		gardes.Text = "You keep: " .. (#noms > 0 and table.concat(noms, ", ") or "no pets") .. " (favorites first), your boosts and your index"
		fleche.Text = "Money x" .. Config.bonusRebirth(fait) .. "   >   x" .. Config.bonusRebirth(fait + 1)
		local a = argent()
		plein.Size = UDim2.fromScale(math.clamp(a / prix, 0, 1), 1)
		texteBarre.Text = formater(a) .. " / " .. formater(prix)
		tb.Text = a >= prix and "REBIRTH NOW!" or ("You need " .. formater(prix))
	end
	b.Activated:Connect(function()
		Sons.jouer("Clic")
		remotes.Rebirth:FireServer()
		task.delay(0.4, rebirth.rafraichir)
	end)
	task.spawn(function()
		while true do
			if rebirth.cadre.Visible then
				rebirth.rafraichir()
			end
			task.wait(0.5)
		end
	end)
	-- gros effet quand le rebirth est fait
	task.spawn(function()
		local stats = joueur:WaitForChild("leaderstats", math.huge)
		local valeur = stats:WaitForChild("Rebirths", 30)
		if not valeur then
			return
		end
		local avant = valeur.Value
		valeur.Changed:Connect(function(v)
			if v > avant then
				Sons.jouer("Rebirth")
				Sons.jouer("Fanfare")
				local flash = ui("Frame", ecran, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 210, 120), ZIndex = 50 })
				tween(flash, 1, { BackgroundTransparency = 1 })
				Debris:AddItem(flash, 1.1)
				local t = texte(ecran, "REBIRTH " .. v .. "!  MONEY x" .. Config.bonusRebirth(v), { AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromScale(0.7, 0.1), TextColor3 = Color3.fromRGB(255, 220, 120), ZIndex = 51 })
				local e = ui("UIScale", t, { Scale = 3 })
				tween(e, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
				task.delay(2.5, function()
					tween(t, 0.4, { TextTransparency = 1 })
					Debris:AddItem(t, 0.5)
				end)
			end
			avant = v
		end)
	end)
end

-- ===== Bonus permanents =====
local bonus = fenetre("Bonus", "PERMANENT BOOSTS", Color3.fromRGB(150, 90, 235)) -- thème mauve, comme la pièce P
-- (tout en français pour tout le monde dans cette fenêtre : avant, la traduction automatique de Roblox n'en
-- traduisait qu'une partie et ça donnait un mélange anglais / français)
bonus.cadre.AutoLocalize = false
do
	local c = bonus.contenu
	local MAUVE = Color3.fromRGB(150, 90, 235)
	ui("UIListLayout", c, { Padding = UDim.new(0.016, 0), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center })
	local lignes = {}
	local ICONES = { Gain = "$", Chance = "%", Taille = "XL", Trouvailles = "?", HorsLigne = "Zz" }
	for i, b in Config.BONUS do
		-- 5 lignes de 16 % + le solde de 8 % + les espaces : tout tient dans la fenêtre
		local ligne = ui("Frame", c, { LayoutOrder = i, Size = UDim2.fromScale(1, 0.16), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 22 })
		coin(ligne, UDim.new(0, 14))
		degrade(ligne, Color3.fromRGB(62, 44, 100), Color3.fromRGB(38, 28, 64))
		ui("UIStroke", ligne, { Color = MAUVE, Thickness = 2 })
		local rond = ui("Frame", ligne, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.02, 0.5), Size = UDim2.fromScale(0.78, 0.78),
			SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 23 })
		coin(rond, UDim.new(1, 0))
		degrade(rond, Color3.fromRGB(205, 160, 255), Color3.fromRGB(120, 64, 210))
		ui("UIStroke", rond, { Color = Color3.fromRGB(60, 30, 110), Thickness = 2 })
		texte(rond, ICONES[b.cle] or "+", { Position = UDim2.fromScale(0.15, 0.15), Size = UDim2.fromScale(0.7, 0.7), ZIndex = 24 })
		texte(ligne, b.nom, { Position = UDim2.fromScale(0.15, 0.1), Size = UDim2.fromScale(0.5, 0.45), ZIndex = 23, TextXAlignment = Enum.TextXAlignment.Left })
		local detail = texte(ligne, "", { Position = UDim2.fromScale(0.15, 0.58), Size = UDim2.fromScale(0.5, 0.3), ZIndex = 23,
			TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(220, 200, 255) })
		local acheter, texteAcheter = bouton(ligne, "", Color3.fromRGB(160, 100, 245), { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.98, 0.5),
			Size = UDim2.fromScale(0.28, 0.68), ZIndex = 23 })
		for _, d in acheter:GetDescendants() do
			if d:IsA("GuiObject") then
				d.ZIndex = 24
			end
		end
		acheter.Activated:Connect(function()
			Sons.jouer("Achat")
			remotes.AcheterBonus:FireServer(b.cle)
			task.delay(0.3, bonus.rafraichir)
		end)
		lignes[b.cle] = { detail = detail, texte = texteAcheter, def = b, bouton = acheter }
	end
	-- tes points en haut de la fenêtre, dans le même style que le compteur P du HUD :
	-- une pastille violet foncé avec un contour mauve, la pièce-chronomètre et le nombre en gros
	local soldePoints = ui("Frame", c, { LayoutOrder = 0, Size = UDim2.fromScale(1, 0.09), BackgroundTransparency = 1, ZIndex = 22 })
	local pastille = ui("Frame", soldePoints, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.3, 0.5), Size = UDim2.fromScale(0.3, 0.92),
		BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 23 })
	coin(pastille, UDim.new(1, 0))
	ui("UIGradient", pastille, { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(70, 50, 110), Color3.fromRGB(40, 28, 66)) })
	ui("UIStroke", pastille, { Color = Color3.fromRGB(170, 110, 255), Thickness = 2.5 })
	local pieceP = ui("Frame", pastille, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.53, 0), Size = UDim2.fromScale(0.8, 0.8),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = 24 })
	PieceP.dessiner(pieceP, 24) -- logo des P : pièce-chronomètre violette (les P viennent du temps de jeu)
	local texteSolde = texte(pastille, "0", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.58, 0, 0.53, 0), Size = UDim2.fromScale(0.62, 0.7), ZIndex = 25,
		TextXAlignment = Enum.TextXAlignment.Center })
	texte(soldePoints, "+1 P per minute played", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.49, 0.5), Size = UDim2.fromScale(0.48, 0.55), ZIndex = 23,
		TextColor3 = Color3.fromRGB(225, 200, 255), TextXAlignment = Enum.TextXAlignment.Left })
	local function placerPiece() end
	function bonus.rafraichir()
		local p = joueur:FindFirstChild("Points")
		texteSolde.Text = tostring(p and p.Value or 0)
		for cle, l in lignes do
			local niveau = Config.niveauBonus(joueur, cle)
			l.detail.Text = l.def.texte .. "  ·  level " .. niveau .. " / " .. l.def.max
			local prix = Config.prixBonus(cle, niveau)
			l.texte.Text = prix and (prix .. " P") or "MAX"
		end
		task.defer(placerPiece)
	end
end

-- ===== Machine à fusion =====
local fusion = fenetre("Fusion", "FUSION MACHINE", Color3.fromRGB(255, 110, 210))
do
	local c = fusion.contenu
	texte(c, Config.FUSION_NOMBRE .. " identical pets (same size) = 1 pet one size bigger (Mini > Normal > Big > Huge > Giant > Colossal > Titan)",
		{ Size = UDim2.fromScale(1, 0.08), ZIndex = 22, TextColor3 = Color3.fromRGB(255, 200, 240) })
	local liste = ui("ScrollingFrame", c, { Position = UDim2.fromScale(0, 0.1), Size = UDim2.fromScale(1, 0.75), BackgroundTransparency = 1,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6, ScrollBarImageColor3 = Color3.fromRGB(255, 110, 210), ZIndex = 22 })
	ui("UIGridLayout", liste, { CellSize = UDim2.new(0.235, 0, 0, 170), CellPadding = UDim2.new(0.018, 0, 0, 10), SortOrder = Enum.SortOrder.LayoutOrder })
	local vide = texte(c, "No pets to fuse yet. Open some eggs!", { Position = UDim2.fromScale(0.1, 0.4), Size = UDim2.fromScale(0.8, 0.07),
		ZIndex = 22, TextColor3 = Color3.fromRGB(220, 200, 230) })
	local tout, texteTout = bouton(c, "FUSE ALL", Color3.fromRGB(255, 110, 210), { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.88),
		Size = UDim2.fromScale(0.4, 0.11), ZIndex = 22 })
	for _, d in tout:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 23
		end
	end
	local _ = texteTout
	local function fusionnables()
		local resultat = {}
		local inventaire = joueur:FindFirstChild("Inventaire")
		for _, compteur in inventaire and inventaire:GetChildren() or {} do
			local suivant = Config.tailleSuivante(compteur.Name)
			if compteur.Value > 0 and suivant then
				table.insert(resultat, { nom = compteur.Name, nombre = compteur.Value, suivant = suivant })
			end
		end
		table.sort(resultat, function(a, b)
			if (a.nombre >= Config.FUSION_NOMBRE) ~= (b.nombre >= Config.FUSION_NOMBRE) then
				return a.nombre >= Config.FUSION_NOMBRE
			end
			return a.nombre > b.nombre
		end)
		return resultat
	end
	function fusion.rafraichir()
		for _, e in liste:GetChildren() do
			if e:IsA("GuiObject") then
				e:Destroy()
			end
		end
		local liste_ = fusionnables()
		vide.Visible = #liste_ == 0
		for i, p in liste_ do
			if i > 40 then
				break
			end
			local infos = Config.PETS_PAR_NOM[p.nom]
			local couleur = Config.RARETES[infos.rarete].couleur
			local pret = p.nombre >= Config.FUSION_NOMBRE
			local carte = ui("Frame", liste, { LayoutOrder = i, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 23 })
			coin(carte, UDim.new(0, 14))
			degrade(carte, couleur:Lerp(Color3.fromRGB(26, 22, 38), 0.5), Color3.fromRGB(26, 22, 38))
			ui("UIStroke", carte, { Color = pret and Color3.fromRGB(255, 110, 210) or couleur, Thickness = pret and 3 or 2 })
			local zone = ui("Frame", carte, { Position = UDim2.fromScale(0.15, 0.02), Size = UDim2.fromScale(0.7, 0.5), BackgroundTransparency = 1, ZIndex = 24 })
			portraitPet(zone, p.nom, 24)
			texte(carte, p.nom, { Position = UDim2.fromScale(0.04, 0.52), Size = UDim2.fromScale(0.92, 0.12), ZIndex = 24 })
			texte(carte, "> " .. (Config.PETS_PAR_NOM[p.suivant].nomTaille ~= "" and Config.PETS_PAR_NOM[p.suivant].nomTaille or "Normal"),
				{ Position = UDim2.fromScale(0.04, 0.64), Size = UDim2.fromScale(0.92, 0.09), ZIndex = 24, TextColor3 = Color3.fromRGB(255, 180, 235) })
			local barre = ui("Frame", carte, { Position = UDim2.fromScale(0.08, 0.75), Size = UDim2.fromScale(0.84, 0.07), BackgroundColor3 = Color3.fromRGB(40, 36, 55), ZIndex = 24 })
			coin(barre, UDim.new(1, 0))
			local plein = ui("Frame", barre, { Size = UDim2.fromScale(math.clamp(p.nombre / Config.FUSION_NOMBRE, 0, 1), 1), BackgroundColor3 = Color3.fromRGB(255, 110, 210), ZIndex = 25 })
			coin(plein, UDim.new(1, 0))
			texte(barre, math.min(p.nombre, 999) .. " / " .. Config.FUSION_NOMBRE, { Size = UDim2.fromScale(1, 1), ZIndex = 26 })
			local b = bouton(carte, pret and "Fuse" or "Not enough", pret and Color3.fromRGB(255, 110, 210) or Color3.fromRGB(100, 95, 110),
				{ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.97), Size = UDim2.fromScale(0.84, 0.12), ZIndex = 24 })
			for _, d in b:GetDescendants() do
				if d:IsA("GuiObject") then
					d.ZIndex = 25
				end
			end
			b.Activated:Connect(function()
				if pret then
					remotes.Fusionner:FireServer(p.nom)
				else
					Sons.jouer("Refus")
				end
			end)
		end
	end
	tout.Activated:Connect(function()
		Sons.jouer("Clic")
		task.spawn(function()
			for _ = 1, 30 do
				local trouve = false
				for _, p in fusionnables() do
					if p.nombre >= Config.FUSION_NOMBRE then
						remotes.Fusionner:FireServer(p.nom)
						trouve = true
						break
					end
				end
				if not trouve then
					break
				end
				task.wait(0.35)
			end
		end)
	end)
	-- animation quand une fusion réussit
	remotes:WaitForChild("Fusionner").OnClientEvent:Connect(function(ancien, nouveau)
		Sons.jouer("Fusion")
		Sons.jouer("Pop")
		local infos = Config.PETS_PAR_NOM[nouveau]
		local couleur = infos and Config.RARETES[infos.rarete].couleur or Color3.new(1, 1, 1)
		local vue = ui("Frame", ecran, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.3, 0.3),
			SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = 40 })
		portraitPet(vue, nouveau, 40)
		local e = ui("UIScale", vue, { Scale = 0 })
		tween(e, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		local t = texte(ecran, "FUSION! " .. nouveau, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.62), Size = UDim2.fromScale(0.5, 0.07),
			TextColor3 = couleur, ZIndex = 41 })
		task.delay(1.4, function()
			tween(e, 0.2, { Scale = 0 })
			tween(t, 0.2, { TextTransparency = 1 })
			Debris:AddItem(vue, 0.3)
			Debris:AddItem(t, 0.3)
		end)
		local _ = ancien
		if fusion.cadre.Visible then
			fusion.rafraichir()
		end
	end)
end

-- ===== Nouveau style des fenêtres (armurerie, boutique Robux) =====
-- Fond uni, ombre portée pleine, pas de dégradé ni de contour fluo. Trois polices qui vont ensemble :
-- Grenze Gotisch (titre de la forge), Fredoka One (titres et noms, rond et mignon), Builder Sans (infos et chiffres, net).
local Style = {}
Style.GOTHIQUE = Font.new("rbxasset://fonts/families/GrenzeGotisch.json", Enum.FontWeight.Bold)
Style.ROND = Font.new("rbxasset://fonts/families/FredokaOne.json")
Style.INFOS = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)
Style.INFOS_GRAS = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.ExtraBold)
Style.INFOS_FINES = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Medium)
Style.FOND = Color3.fromRGB(38, 40, 58)
Style.PANNEAU = Color3.fromRGB(50, 53, 77)
Style.CREUX = Color3.fromRGB(30, 32, 47)
Style.ENCRE = Color3.fromRGB(16, 16, 26)
Style.CREME = Color3.fromRGB(255, 236, 205)
Style.GRIS = Color3.fromRGB(165, 170, 196)
Style.OR = Color3.fromRGB(255, 200, 85)
Style.VERT = Color3.fromRGB(96, 200, 118)
-- palette « forge » de l'armurerie : bois de noyer, crème, cuivre, laiton et vert mousse (des couleurs chaudes, pas de bleu néon)
Style.FORGE = {
	FOND = Color3.fromRGB(62, 43, 35),
	PANNEAU = Color3.fromRGB(84, 59, 47),
	CREUX = Color3.fromRGB(45, 31, 25),
	ENCRE = Color3.fromRGB(28, 18, 13),
	CREME = Color3.fromRGB(255, 238, 214),
	GRIS = Color3.fromRGB(198, 168, 140),
	OR = Color3.fromRGB(236, 182, 82),
	VERT = Color3.fromRGB(118, 166, 76),
	CUIVRE = Color3.fromRGB(204, 108, 66),
	LAITON = Color3.fromRGB(178, 130, 60),
	ATTENTE = Color3.fromRGB(110, 84, 68),
	BLOQUE = Color3.fromRGB(86, 64, 53),
}

function Style.etiquette(parent, contenu, police, couleur, props)
	local t = ui("TextLabel", parent, { BackgroundTransparency = 1, FontFace = police, Text = contenu, TextColor3 = couleur, TextScaled = true })
	for cle, valeur in props or {} do
		t[cle] = valeur
	end
	return t
end
-- bouton plat avec une lèvre plus foncée en dessous (effet « posé »), qui s'enfonce quand on clique
function Style.boutonPlat(parent, couleur, props)
	local support = ui("Frame", parent, { BackgroundColor3 = couleur:Lerp(Color3.new(0, 0, 0), 0.35) })
	coin(support, UDim.new(0, 14))
	for cle, valeur in props or {} do
		support[cle] = valeur
	end
	local b = ui("TextButton", support, { Size = UDim2.new(1, 0, 1, -5), BackgroundColor3 = couleur, Text = "", AutoButtonColor = false })
	coin(b, UDim.new(0, 14))
	local t = Style.etiquette(b, "", Style.INFOS_GRAS, Color3.new(1, 1, 1), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.52) })
	b.MouseButton1Down:Connect(function()
		b.Position = UDim2.fromOffset(0, 3)
	end)
	b.MouseButton1Up:Connect(function()
		b.Position = UDim2.new()
	end)
	b.MouseLeave:Connect(function()
		b.Position = UDim2.new()
	end)
	local function colorer(c)
		b.BackgroundColor3 = c
		support.BackgroundColor3 = c:Lerp(Color3.new(0, 0, 0), 0.35)
	end
	return support, b, t, colorer
end
function Style.court(n)
	local suffixes = { "", "K", "M", "B", "T", "Qa" }
	local i = 1
	while n >= 1000 and i < #suffixes do
		n /= 1000
		i += 1
	end
	if i == 1 then
		return tostring(math.floor(n)) .. " $"
	end
	return (string.format(n < 10 and "%.1f" or "%.0f", n):gsub("%.0$", "")) .. suffixes[i] .. " $"
end
function Style.rond(parent, couleur, props)
	local f = ui("Frame", parent, { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = couleur })
	coin(f, UDim.new(1, 0))
	for cle, valeur in props or {} do
		f[cle] = valeur
	end
	return f
end

-- fenêtre : cadre + ombre + corps, titre avec ombre décalée, sous-titre, pastille d'argent, bouton fermer rond
function Style.fenetre(nom, titre, policeTitre, sousTitre, accent, theme)
	local T = theme or Style
	local infos = {}
	local cadre = ui("Frame", ecran, { Name = nom, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.74, 0.82),
		BackgroundTransparency = 1, Visible = false, ZIndex = 20 })
	ui("UIAspectRatioConstraint", cadre, { AspectRatio = 1.62 })
	local echelle = ui("UIScale", cadre)
	local ombre = ui("Frame", cadre, { Position = UDim2.fromOffset(0, 9), Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.ENCRE, BackgroundTransparency = 0.25 })
	coin(ombre, UDim.new(0, 28))
	local corps = ui("Frame", cadre, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.FOND })
	coin(corps, UDim.new(0, 28))
	ui("UIStroke", corps, { Color = T.ENCRE, Thickness = 3 })
	-- petite bande de couleur sous le titre : la seule touche de couleur de l'en-tête
	local bande = ui("Frame", corps, { Position = UDim2.fromScale(0.037, 0.2), Size = UDim2.fromScale(0.07, 0.012), BackgroundColor3 = accent or Style.OR })
	coin(bande, UDim.new(1, 0))
	Style.etiquette(corps, titre, policeTitre, T.ENCRE, { Position = UDim2.new(0.035, 3, 0.025, 4), Size = UDim2.fromScale(0.5, 0.12), TextXAlignment = Enum.TextXAlignment.Left })
	Style.etiquette(corps, titre, policeTitre, T.CREME, { Position = UDim2.fromScale(0.035, 0.025), Size = UDim2.fromScale(0.5, 0.12), TextXAlignment = Enum.TextXAlignment.Left })
	Style.etiquette(corps, sousTitre, Style.INFOS_FINES, T.GRIS, { Position = UDim2.fromScale(0.037, 0.145), Size = UDim2.fromScale(0.55, 0.042),
		TextXAlignment = Enum.TextXAlignment.Left })
	local pastille = ui("Frame", corps, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(0.86, 0.045), Size = UDim2.fromScale(0.22, 0.085), BackgroundColor3 = T.CREUX })
	coin(pastille, UDim.new(1, 0))
	local piece = Style.rond(pastille, Style.OR, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.fromScale(0.7, 0.7),
		SizeConstraint = Enum.SizeConstraint.RelativeYY })
	Style.etiquette(piece, "$", Style.INFOS_GRAS, Color3.fromRGB(120, 80, 10), { Size = UDim2.fromScale(1, 1) })
	local texteArgent = Style.etiquette(pastille, "", Style.INFOS, T.CREME, { Position = UDim2.new(0.25, 0, 0.2, 0), Size = UDim2.fromScale(0.68, 0.6),
		TextXAlignment = Enum.TextXAlignment.Right })
	local fermer = ui("TextButton", corps, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(0.97, 0.04), Size = UDim2.fromScale(0.095, 0.095),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = Color3.fromRGB(232, 92, 104), Text = "", AutoButtonColor = true })
	coin(fermer, UDim.new(1, 0))
	ui("UIStroke", fermer, { Color = T.ENCRE, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	for _, r in { 45, -45 } do
		local barre = ui("Frame", fermer, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.52, 0.12), Rotation = r,
			BackgroundColor3 = Color3.new(1, 1, 1) })
		coin(barre, UDim.new(1, 0))
	end
	local function majArgent()
		texteArgent.Text = Style.court(argent())
	end
	task.spawn(function()
		local stats = joueur:WaitForChild("leaderstats", 30)
		local a = stats and stats:WaitForChild("Argent", 30)
		if a then
			a.Changed:Connect(function()
				majArgent()
				if cadre.Visible and infos.argentChange then
					infos.argentChange()
				end
			end)
			majArgent()
		end
	end)
	infos.cadre = cadre
	infos.corps = corps
	infos.pastille = pastille
	function infos.ouvrir()
		for autre, f in fenetres do
			if autre ~= nom then
				f.cadre.Visible = false
			end
		end
		if not cadre.Visible then
			Sons.jouer("OuvrirMenu")
		end
		if infos.rafraichir then
			infos.rafraichir()
		end
		majArgent()
		cadre.Visible = true
		echelle.Scale = 0.9
		tween(echelle, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	fermer.Activated:Connect(function()
		Sons.jouer("FermerMenu")
		cadre.Visible = false
	end)
	fenetres[nom] = infos
	return infos
end

-- ===== Armurerie =====
-- Vitrine à gauche avec l'arme en 3D qui tourne, grille des 21 armes à droite (aperçus 3D du pack).
local armurerie
do
	local F = Style.FORGE
	local FOND, PANNEAU, CREUX, CREME, GRIS, OR, VERT = F.FOND, F.PANNEAU, F.CREUX, F.CREME, F.GRIS, F.OR, F.VERT
	local NOMS, INFOS = Style.ROND, Style.INFOS
	local etiquette, boutonPlat, court = Style.etiquette, Style.boutonPlat, Style.court
	local _ = FOND
	-- petit cadenas dessiné (anse + corps)
	local function cadenas(parent, taille)
		local zone = ui("Frame", parent, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(taille, taille),
			BackgroundTransparency = 1 })
		ui("UIAspectRatioConstraint", zone)
		local anse = ui("Frame", zone, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.56, 0.6), BackgroundTransparency = 1 })
		coin(anse, UDim.new(0.5, 0))
		ui("UIStroke", anse, { Color = GRIS, Thickness = 3 })
		local corps = ui("Frame", zone, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(0.82, 0.58), BackgroundColor3 = GRIS })
		coin(corps, UDim.new(0.2, 0))
		local trou = ui("Frame", corps, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromScale(0.16, 0.38), BackgroundColor3 = CREUX })
		coin(trou, UDim.new(1, 0))
		return zone
	end
	local function apercu(parent, arme, options)
		local vue = ApercuArme.creer(parent, arme, nil, options)
		if not vue then
			local icone = iconeArme(parent, arme, 1)
			if options and options.sombre then
				for _, d in icone:GetDescendants() do
					if d:IsA("Frame") then
						d.BackgroundColor3 = CREUX
					end
				end
			end
			return icone
		end
		return vue
	end

	local fenetreArmes = Style.fenetre("Armurerie", "Armory", Style.GOTHIQUE, "Hold your weapon and click the boss", F.CUIVRE, F)
	local corps = fenetreArmes.corps
	local cadre = fenetreArmes.cadre
	armurerie = fenetreArmes

	-- vitrine (gauche)
	local vitrine = ui("Frame", corps, { Position = UDim2.fromScale(0.035, 0.22), Size = UDim2.fromScale(0.37, 0.74), BackgroundColor3 = PANNEAU })
	coin(vitrine, UDim.new(0, 22))
	local halo = ui("Frame", vitrine, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromScale(0.72, 0.72), SizeConstraint = Enum.SizeConstraint.RelativeXX,
		BackgroundColor3 = OR, BackgroundTransparency = 0.86 })
	coin(halo, UDim.new(1, 0))
	local socle = ui("Frame", vitrine, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.56), Size = UDim2.fromScale(0.56, 0.045), BackgroundColor3 = CREUX })
	coin(socle, UDim.new(1, 0))
	local scene = ui("Frame", vitrine, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromScale(0.92, 0.5), BackgroundTransparency = 1 })
	local puce = ui("Frame", vitrine, { Position = UDim2.fromScale(0.05, 0.035), Size = UDim2.fromScale(0.3, 0.065), BackgroundColor3 = CREUX })
	coin(puce, UDim.new(1, 0))
	local textePuce = etiquette(puce, "", INFOS, GRIS, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.62) })
	local nomVitrine = etiquette(vitrine, "", NOMS, CREME, { Position = UDim2.fromScale(0.06, 0.6), Size = UDim2.fromScale(0.88, 0.085) })
	local function caseStat(x, titre)
		local c2 = ui("Frame", vitrine, { Position = UDim2.fromScale(x, 0.705), Size = UDim2.fromScale(0.42, 0.135), BackgroundColor3 = CREUX })
		coin(c2, UDim.new(0, 12))
		etiquette(c2, titre, INFOS, GRIS, { Position = UDim2.fromScale(0.1, 0.1), Size = UDim2.fromScale(0.8, 0.3) })
		return etiquette(c2, "", NOMS, OR, { Position = UDim2.fromScale(0.08, 0.42), Size = UDim2.fromScale(0.84, 0.48) })
	end
	local texteDegats = caseStat(0.06, "DAMAGE")
	local texteGain = caseStat(0.52, "COMPARED TO YOUR BLADE")
	local supportAchat, boutonAchat, texteAchat = boutonPlat(vitrine, VERT, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.965), Size = UDim2.fromScale(0.88, 0.1) })

	-- grille (droite)
	local liste = ui("ScrollingFrame", corps, { Position = UDim2.fromScale(0.43, 0.22), Size = UDim2.fromScale(0.54, 0.74), BackgroundTransparency = 1,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = GRIS, ScrollingDirection = Enum.ScrollingDirection.Y })
	local grille = ui("UIGridLayout", liste, { CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder })
	ui("UIPadding", liste, { PaddingRight = UDim.new(0, 10), PaddingBottom = UDim.new(0, 6) })
	local function tailleCases()
		local l = math.floor((liste.AbsoluteSize.X - 10 - 3 * 10) / 4)
		grille.CellSize = UDim2.fromOffset(math.max(l, 20), math.max(l, 20))
	end
	liste:GetPropertyChangedSignal("AbsoluteSize"):Connect(tailleCases)
	tailleCases()

	local choisie = nil
	local function etatDe(i)
		local possede = joueur:GetAttribute("Arme") or 1
		local tenue = math.clamp(joueur:GetAttribute("ArmeEquipee") or possede, 1, possede)
		if i == tenue then
			return "equipee"
		elseif i <= possede then
			return "possedee"
		elseif i == possede + 1 then
			return "suivante"
		end
		return "bloquee"
	end
	local function montrer(i)
		choisie = i
		local arme = Config.ARMES[i]
		local possede = joueur:GetAttribute("Arme") or 1
		local actuelle = Config.ARMES[math.clamp(joueur:GetAttribute("ArmeEquipee") or possede, 1, possede)] or Config.ARMES[1]
		local etat = etatDe(i)
		for _, d in scene:GetChildren() do
			d:Destroy()
		end
		apercu(scene, arme, { tourne = true, sombre = etat == "bloquee" })
		halo.BackgroundColor3 = arme.couleur:Lerp(OR, 0.3)
		textePuce.Text = "N° " .. i .. " / " .. #Config.ARMES
		nomVitrine.Text = etat == "bloquee" and "???" or arme.nom
		texteDegats.Text = arme.degats .. " damage"
		local ecart = math.floor((arme.degats / actuelle.degats - 1) * 100 + 0.5)
		texteGain.Text = ecart == 0 and "=" or ((ecart > 0 and "+" or "") .. ecart .. " %")
		texteGain.TextColor3 = ecart > 0 and VERT or (ecart < 0 and GRIS or CREME)
		local couleur, libelle = VERT, ""
		if etat == "equipee" then
			couleur, libelle = F.LAITON, "Equipped"
		elseif etat == "possedee" then
			couleur, libelle = F.CUIVRE, "Equip"
		elseif etat == "suivante" then
			if argent() >= arme.prix then
				couleur, libelle = VERT, "Buy  ·  " .. court(arme.prix)
			else
				couleur, libelle = F.ATTENTE, "Missing " .. court(arme.prix - argent())
			end
		else
			couleur, libelle = F.BLOQUE, "First buy #" .. (possede + 1)
		end
		boutonAchat.BackgroundColor3 = couleur
		supportAchat.BackgroundColor3 = couleur:Lerp(Color3.new(0, 0, 0), 0.35)
		texteAchat.Text = libelle
		for _, case in liste:GetChildren() do
			local trait = case:IsA("GuiObject") and case:FindFirstChild("Choix")
			if trait then
				trait.Enabled = case.LayoutOrder == i
			end
		end
	end
	boutonAchat.Activated:Connect(function()
		if not choisie then
			return
		end
		local etat = etatDe(choisie)
		if etat == "possedee" then
			-- reprendre une ancienne arme
			Sons.jouer("Degainer")
			remotes.AcheterArme:FireServer(choisie)
		elseif etat == "suivante" and argent() >= Config.ARMES[choisie].prix then
			Sons.jouer("Degainer")
			remotes.AcheterArme:FireServer(choisie)
		else
			Sons.jouer("Refus")
		end
	end)

	function armurerie.rafraichir()
		for _, e in liste:GetChildren() do
			if e:IsA("GuiObject") then
				e:Destroy()
			end
		end
		local possede = joueur:GetAttribute("Arme") or 1
		for i, arme in Config.ARMES do
			local etat = etatDe(i)
			local case = ui("TextButton", liste, { LayoutOrder = i, BackgroundColor3 = etat == "bloquee" and CREUX or PANNEAU, Text = "", AutoButtonColor = false })
			coin(case, UDim.new(0, 14))
			ui("UIStroke", case, { Name = "Choix", Color = CREME, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Enabled = false })
			local zone = ui("Frame", case, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.8, 0.72), BackgroundTransparency = 1 })
			apercu(zone, arme, { sombre = etat == "bloquee" })
			if etat == "bloquee" then
				cadenas(case, 0.3)
			end
			if etat == "equipee" or etat == "possedee" then
				-- coche verte en haut à droite
				local pastille = ui("Frame", case, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -5, 0, 5), Size = UDim2.fromScale(0.24, 0.24),
					BackgroundColor3 = etat == "equipee" and F.LAITON or VERT })
				coin(pastille, UDim.new(1, 0))
				local a = ui("Frame", pastille, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.36, 0.58), Size = UDim2.fromScale(0.32, 0.12), Rotation = 45,
					BackgroundColor3 = Color3.new(1, 1, 1) })
				coin(a, UDim.new(1, 0))
				local b2 = ui("Frame", pastille, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.58, 0.48), Size = UDim2.fromScale(0.52, 0.12), Rotation = -50,
					BackgroundColor3 = Color3.new(1, 1, 1) })
				coin(b2, UDim.new(1, 0))
			end
			local bas = ui("Frame", case, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -5), Size = UDim2.new(1, -10, 0.2, 0),
				BackgroundColor3 = etat == "suivante" and VERT or CREUX, BackgroundTransparency = etat == "suivante" and 0 or 0.2 })
			coin(bas, UDim.new(0, 9))
			local libelle = etat == "equipee" and "Equipped" or (etat == "possedee" and "Owned" or court(arme.prix))
			etiquette(bas, libelle, INFOS, etat == "suivante" and Color3.new(1, 1, 1) or (etat == "bloquee" and GRIS or CREME),
				{ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.9, 0.72) })
			case.Activated:Connect(function()
				Sons.jouer("Clic")
				montrer(i)
			end)
		end
		local cible = choisie
		if not cible or cible > #Config.ARMES then
			cible = math.min(possede + 1, #Config.ARMES)
		end
		montrer(cible)
	end

	function armurerie.argentChange()
		if choisie then
			montrer(choisie)
		end
	end
	joueur:GetAttributeChangedSignal("Arme"):Connect(function()
		choisie = nil
		if cadre.Visible then
			armurerie.rafraichir()
		end
	end)
	joueur:GetAttributeChangedSignal("ArmeEquipee"):Connect(function()
		if cadre.Visible then
			armurerie.rafraichir()
		end
	end)

end

-- ===== Boutique Robux =====
-- Deux rayons bien séparés : « Pour toujours » (pass) et « Coups de pouce » (achats qu'on peut refaire).
-- Grandes cartes lisibles : icône dessinée sur un fond de couleur, nom, explication, prix en Robux.
local MarketplaceService = game:GetService("MarketplaceService")
local robux = Style.fenetre("Robux", "SHOP", Style.ROND, "Super powers to go way faster!", Color3.fromRGB(255, 220, 80))
-- pas d'argent du jeu affiché dans la boutique Robux
robux.pastille.Visible = false
do
	local RunService = game:GetService("RunService")
	local corps = robux.corps
	local COULEURS = { PassArgent = Color3.fromRGB(255, 190, 60), PassChance = Color3.fromRGB(90, 220, 110), PassSac = Color3.fromRGB(235, 140, 70),
		PassHorsLigne = Color3.fromRGB(110, 120, 255), PassTriple = Color3.fromRGB(200, 100, 255), Boost30 = Color3.fromRGB(40, 215, 190),
		Roue = Color3.fromRGB(255, 90, 130), Argent = Color3.fromRGB(255, 170, 40), PassAutoCash = Color3.fromRGB(70, 220, 120) }
	local RUBANS = { PassArgent = { "POPULAR", Color3.fromRGB(255, 70, 90) }, PassAutoCash = { "NEW", Color3.fromRGB(60, 150, 255) },
		Argent = { "BEST DEAL", Color3.fromRGB(255, 70, 90) }, PassChance = { "TOP", Color3.fromRGB(150, 80, 255) } }

	-- fond vif : dégradé violet -> rose -> orange, grands rayons qui tournent lentement et petites étoiles qui scintillent
	corps.BackgroundColor3 = Color3.new(1, 1, 1)
	corps.ClipsDescendants = true
	ui("UIGradient", corps, { Rotation = 35, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(110, 60, 230)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(230, 70, 170)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 150, 60)),
	}) })
	local soleil = ui("Frame", corps, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.1), Size = UDim2.fromScale(1.6, 1.6),
		SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundTransparency = 1, ZIndex = 0 })
	for k = 1, 16 do
		local bras = ui("Frame", soleil, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.08, 0.5),
			Rotation = k / 16 * 360, BackgroundTransparency = 1, ZIndex = 0 })
		local trait = ui("Frame", bras, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.88, ZIndex = 0 })
		ui("UIGradient", trait, { Rotation = 90, Transparency = NumberSequence.new(1, 0.2) })
	end
	local etoiles = {}
	for k = 1, 14 do
		local e = ui("Frame", corps, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(math.random(), math.random()), Size = UDim2.fromScale(0.012, 0.012),
			SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundColor3 = Color3.fromRGB(255, 250, 210), Rotation = 45, ZIndex = 0 })
		table.insert(etoiles, { e, math.random() * 6, 0.8 + math.random() * 1.6 })
		local _ = k
	end
	-- tout ce qui bouge dans la boutique (icônes qui sautillent, reflets, boutons qui pulsent)
	local animes = { icones = {}, reflets = {}, boutons = {}, rubans = {} }
	RunService.RenderStepped:Connect(function()
		if not robux.cadre.Visible then
			return
		end
		local t = os.clock()
		soleil.Rotation = t * 8
		for _, e in etoiles do
			local a = (math.sin(t * e[3] + e[2]) + 1) / 2
			e[1].BackgroundTransparency = 1 - a
			e[1].Size = UDim2.fromScale(0.006 + a * 0.012, 0.006 + a * 0.012)
		end
		for k, ic in animes.icones do
			ic.Position = UDim2.fromScale(0.5, 0.5 + math.sin(t * 3 + k) * 0.04)
			ic.Rotation = math.sin(t * 2 + k * 1.3) * 6
		end
		for k, r in animes.reflets do
			-- un éclat de lumière qui traverse la carte toutes les 3 secondes
			local phase = ((t + k * 0.37) % 3) / 3
			r.Offset = Vector2.new(phase * 3.2 - 1.6, 0)
		end
		for k, e in animes.boutons do
			e.Scale = 1 + math.max(0, math.sin(t * 4 + k)) * 0.06
		end
		for k, r in animes.rubans do
			r.Rotation = 12 + math.sin(t * 5 + k) * 3
		end
	end)

	-- icônes dessinées (pas d'emoji) : chaque pass a son petit dessin
	local function piece(parent, x, y, t, texte2)
		local p = Style.rond(parent, Color3.fromRGB(255, 214, 90), { Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(t, t) })
		ui("UIStroke", p, { Color = Color3.fromRGB(150, 95, 20), Thickness = 3 })
		Style.rond(p, Color3.fromRGB(255, 232, 150), { Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.72, 0.72) })
		Style.etiquette(p, texte2 or "$", Style.INFOS_GRAS, Color3.fromRGB(150, 95, 20), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52),
			Size = UDim2.fromScale(0.62, 0.62) })
		return p
	end
	-- forme arrondie (centrée) avec dégradé, contour foncé et arrondi au choix
	local function forme(parent, couleur, x, y, l, h, arrondi, rotation)
		local f = ui("Frame", parent, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(l, h),
			BackgroundColor3 = Color3.new(1, 1, 1), Rotation = rotation or 0 })
		coin(f, UDim.new(arrondi or 0.3, 0))
		ui("UIGradient", f, { Rotation = 90, Color = ColorSequence.new(couleur:Lerp(Color3.new(1, 1, 1), 0.25), couleur:Lerp(Color3.new(0, 0, 0), 0.15)) })
		ui("UIStroke", f, { Color = couleur:Lerp(Color3.new(0, 0, 0), 0.55), Thickness = 3 })
		return f
	end
	-- un vrai sac d'argent : gros ventre rond, cou serré par une ficelle dorée, toupet de tissu qui dépasse, reflet, pièces au pied
	local function sacArgent(parent, couleur)
		forme(parent, couleur, 0.4, 0.2, 0.15, 0.2, 0.5, -28)
		forme(parent, couleur, 0.6, 0.2, 0.15, 0.2, 0.5, 28)
		forme(parent, couleur, 0.5, 0.17, 0.15, 0.22, 0.5, 0)
		forme(parent, couleur:Lerp(Color3.new(0, 0, 0), 0.15), 0.5, 0.32, 0.28, 0.13, 0.45)
		local ventre = forme(parent, couleur, 0.5, 0.63, 0.78, 0.6, 0.5)
		forme(parent, Color3.fromRGB(255, 205, 70), 0.5, 0.35, 0.36, 0.06, 1)
		local reflet = ui("Frame", ventre, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.26, 0.3), Size = UDim2.fromScale(0.16, 0.26),
			Rotation = 25, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.45 })
		coin(reflet, UDim.new(1, 0))
		Style.etiquette(ventre, "$", Style.ROND, Color3.fromRGB(255, 236, 150), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.54, 0.54),
			Size = UDim2.fromScale(0.5, 0.62) })
		piece(parent, 0.84, 0.84, 0.24)
		piece(parent, 0.16, 0.88, 0.18)
	end
	-- un vrai sac à dos : corps arrondi, rabat avec boucle dorée, poignée en anneau, poche avant, bretelles, pastille « + »
	local function sacADos(parent, couleur)
		local poignee = ui("Frame", parent, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.15), Size = UDim2.fromScale(0.26, 0.17),
			BackgroundTransparency = 1 })
		coin(poignee, UDim.new(1, 0))
		ui("UIStroke", poignee, { Color = couleur:Lerp(Color3.new(0, 0, 0), 0.45), Thickness = 5 })
		for _, x in { 0.24, 0.76 } do
			forme(parent, couleur:Lerp(Color3.new(0, 0, 0), 0.3), x, 0.58, 0.08, 0.52, 0.5)
		end
		forme(parent, couleur, 0.5, 0.58, 0.6, 0.7, 0.32)
		forme(parent, couleur:Lerp(Color3.new(0, 0, 0), 0.18), 0.5, 0.36, 0.6, 0.27, 0.42)
		forme(parent, Color3.fromRGB(255, 205, 70), 0.5, 0.48, 0.12, 0.09, 0.25)
		forme(parent, couleur:Lerp(Color3.new(1, 1, 1), 0.2), 0.5, 0.74, 0.42, 0.24, 0.3)
		ui("Frame", parent, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.69), Size = UDim2.fromScale(0.3, 0.025),
			BackgroundColor3 = couleur:Lerp(Color3.new(0, 0, 0), 0.5), BorderSizePixel = 0 })
		local plus = Style.rond(parent, Color3.fromRGB(80, 200, 100), { Position = UDim2.fromScale(0.8, 0.26), Size = UDim2.fromScale(0.26, 0.26) })
		ui("UIStroke", plus, { Color = Color3.fromRGB(25, 100, 40), Thickness = 3 })
		Style.etiquette(plus, "+", Style.ROND, Color3.new(1, 1, 1), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromScale(0.8, 0.8) })
	end
	local DESSINS = {
		PassArgent = function(z)
			piece(z, 0.36, 0.58, 0.58)
			piece(z, 0.62, 0.42, 0.62, "x2")
		end,
		PassChance = function(z)
			local vert = Color3.fromRGB(70, 175, 90)
			local tige = ui("Frame", z, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.56, 0.52), Size = UDim2.fromScale(0.08, 0.4), Rotation = 20, BackgroundColor3 = vert:Lerp(Color3.new(0, 0, 0), 0.3) })
			coin(tige, UDim.new(1, 0))
			for _, d in { { 0.5, 0.3 }, { 0.5, 0.7 }, { 0.3, 0.5 }, { 0.7, 0.5 } } do
				local f = Style.rond(z, vert, { Position = UDim2.fromScale(d[1], d[2] - 0.05), Size = UDim2.fromScale(0.38, 0.38) })
				ui("UIStroke", f, { Color = vert:Lerp(Color3.new(0, 0, 0), 0.5), Thickness = 3 })
			end
			Style.rond(z, Color3.fromRGB(150, 230, 140), { Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.16, 0.16) })
		end,
		PassSac = function(z)
			sacADos(z, Color3.fromRGB(200, 120, 70))
		end,
		PassHorsLigne = function(z)
			local lune = Style.rond(z, Color3.fromRGB(255, 230, 150), { Position = UDim2.fromScale(0.48, 0.52), Size = UDim2.fromScale(0.7, 0.7) })
			Style.rond(lune, COULEURS.PassHorsLigne, { Position = UDim2.fromScale(0.72, 0.36), Size = UDim2.fromScale(0.8, 0.8) })
			for _, e in { { 0.8, 0.2, 0.1 }, { 0.86, 0.5, 0.07 }, { 0.2, 0.18, 0.06 } } do
				Style.rond(z, Color3.new(1, 1, 1), { Position = UDim2.fromScale(e[1], e[2]), Size = UDim2.fromScale(e[3], e[3]) })
			end
		end,
		PassAutoCash = function(z)
			-- une liasse de billets avec un aimant
			for k = 0, 2 do
				local billet = ui("Frame", z, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.42 + k * 0.04, 0.62 - k * 0.08), Size = UDim2.fromScale(0.62, 0.3),
					Rotation = -12 + k * 6, BackgroundColor3 = Color3.fromRGB(120, 220, 120) })
				coin(billet, UDim.new(0.15, 0))
				ui("UIStroke", billet, { Color = Color3.fromRGB(30, 110, 50), Thickness = 3 })
				Style.etiquette(billet, "$", Style.INFOS_GRAS, Color3.fromRGB(30, 110, 50), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.5, 0.8) })
			end
			-- un vrai aimant en U : l'arche du haut (un anneau dont on ne garde que la moitié haute), deux branches
			-- rouges et les bouts blancs ; un contour foncé tout autour (dessiné derrière, un peu plus gros)
			local aimant = ui("Frame", z, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.74, 0.26), Size = UDim2.fromScale(0.32, 0.32), Rotation = 30,
				BackgroundTransparency = 1, ZIndex = 3 })
			ui("UIAspectRatioConstraint", aimant, { AspectRatio = 1 })
			local ROUGE, FONCE, BLANC = Color3.fromRGB(235, 60, 70), Color3.fromRGB(90, 20, 30), Color3.fromRGB(225, 230, 240)
			local anneaux = {}
			for passe = 1, 2 do
				local contour = passe == 1
				local couleur = contour and FONCE or ROUGE
				local anneau = ui("Frame", aimant, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42),
					Size = contour and UDim2.fromScale(0.28, 0.28) or UDim2.fromScale(0.32, 0.32), BackgroundTransparency = 1, ZIndex = contour and 3 or 4 })
				coin(anneau, UDim.new(1, 0))
				local trait = ui("UIStroke", anneau, { Color = couleur, Thickness = 6 })
				ui("UIGradient", trait, { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0),
					NumberSequenceKeypoint.new(0.501, 1), NumberSequenceKeypoint.new(1, 1) }) })
				table.insert(anneaux, { trait = trait, contour = contour })
				for _, x in { 0.19, 0.81 } do
					local marge = contour and 0.04 or 0
					local branche = ui("Frame", aimant, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(x, 0.42), Size = UDim2.fromScale(0.3 + marge * 2, 0.56 + marge),
						BackgroundColor3 = couleur, ZIndex = contour and 3 or 4 })
					coin(branche, UDim.new(0.18, 0))
					if not contour then
						ui("Frame", branche, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(1, 0.3), BackgroundColor3 = BLANC,
							ZIndex = 5 })
					end
				end
			end
			-- l'épaisseur de l'arche suit la taille réelle (même largeur que les branches)
			local function epaisseur()
				local largeur = aimant.AbsoluteSize.X
				for _, a in anneaux do
					a.trait.Thickness = math.max(2, largeur * (a.contour and 0.38 or 0.3)) -- (le trait se dessine autour de l'anneau)
				end
			end
			aimant:GetPropertyChangedSignal("AbsoluteSize"):Connect(epaisseur)
			task.defer(epaisseur)
		end,
		PassTriple = function(z)
			for k, dx in { -0.24, 0.24, 0 } do
				local oeuf = ui("Frame", z, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + dx, k == 3 and 0.5 or 0.6), Size = UDim2.fromScale(0.36, 0.48),
					BackgroundColor3 = k == 3 and Color3.fromRGB(255, 245, 230) or Color3.fromRGB(235, 220, 255) })
				coin(oeuf, UDim.new(0.5, 0))
				ui("UIStroke", oeuf, { Color = Color3.fromRGB(80, 50, 120), Thickness = 3 })
				Style.rond(oeuf, Color3.fromRGB(255, 160, 210), { Position = UDim2.fromScale(0.35, 0.55), Size = UDim2.fromScale(0.25, 0.18) })
				Style.rond(oeuf, Color3.fromRGB(140, 200, 255), { Position = UDim2.fromScale(0.68, 0.38), Size = UDim2.fromScale(0.2, 0.15) })
			end
		end,
		Boost30 = function(z)
			local cadran = Style.rond(z, Color3.new(1, 1, 1), { Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.78, 0.78) })
			ui("UIStroke", cadran, { Color = Color3.fromRGB(30, 90, 80), Thickness = 4 })
			Style.etiquette(cadran, "x2", Style.ROND, Color3.fromRGB(30, 140, 110), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.6, 0.4) })
			Style.etiquette(cadran, "30 min", Style.INFOS_GRAS, Color3.fromRGB(30, 90, 80), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.72), Size = UDim2.fromScale(0.6, 0.2) })
		end,
		Roue = function(z)
			-- les enfants d'un cadre GUI ne tournent pas avec lui : chaque morceau est placé à son angle (cos / sin)
			local bord = Style.rond(z, Color3.fromRGB(110, 30, 50), { Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromScale(0.86, 0.86) })
			local roue = Style.rond(bord, Color3.new(1, 1, 1), { Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.86) })
			local couleursRoue = { Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 200, 60), Color3.fromRGB(90, 200, 110), Color3.fromRGB(80, 160, 255),
				Color3.fromRGB(190, 110, 255), Color3.fromRGB(255, 140, 200) }
			-- six parts de couleur (une pastille par part, entre deux rayons)
			for k, c in couleursRoue do
				local a = math.rad(30 + (k - 1) * 60)
				local part = Style.rond(roue, c, { Position = UDim2.fromScale(0.5 + math.cos(a) * 0.27, 0.5 + math.sin(a) * 0.27), Size = UDim2.fromScale(0.36, 0.36) })
				ui("UIStroke", part, { Color = c:Lerp(Color3.new(0, 0, 0), 0.4), Thickness = 2 })
			end
			-- trois barres qui traversent la roue = six rayons
			for k = 0, 2 do
				ui("Frame", roue, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.04, 0.98), Rotation = k * 60,
					BackgroundColor3 = Color3.fromRGB(110, 30, 50), BorderSizePixel = 0 })
			end
			-- ampoules tout autour du bord
			for k = 0, 11 do
				local a = k / 12 * math.pi * 2
				Style.rond(bord, Color3.fromRGB(255, 240, 180), { Position = UDim2.fromScale(0.5 + math.cos(a) * 0.465, 0.5 + math.sin(a) * 0.465), Size = UDim2.fromScale(0.06, 0.06) })
			end
			local moyeu = Style.rond(roue, Color3.fromRGB(255, 214, 90), { Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.24, 0.24) })
			ui("UIStroke", moyeu, { Color = Color3.fromRGB(150, 95, 20), Thickness = 3 })
			-- flèche en haut qui pointe vers la roue
			local fleche = ui("Frame", z, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.11), Size = UDim2.fromScale(0.15, 0.15), Rotation = 45,
				BackgroundColor3 = Color3.fromRGB(255, 214, 90) })
			coin(fleche, UDim.new(0.2, 0))
			ui("UIStroke", fleche, { Color = Color3.fromRGB(110, 30, 50), Thickness = 3 })
		end,
		Argent = function(z)
			sacArgent(z, Color3.fromRGB(100, 175, 90))
		end,
	}

	local liste = ui("ScrollingFrame", corps, { Position = UDim2.fromScale(0.035, 0.22), Size = UDim2.fromScale(0.935, 0.75), BackgroundTransparency = 1,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = Style.GRIS, ScrollingDirection = Enum.ScrollingDirection.Y })
	ui("UIListLayout", liste, { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder })
	ui("UIPadding", liste, { PaddingRight = UDim.new(0, 12), PaddingBottom = UDim.new(0, 8) })

	local grilles = {}
	local function tailles()
		local largeur = liste.AbsoluteSize.X - 12
		local colonnes = largeur > 700 and 4 or 3
		local l = math.floor((largeur - (colonnes - 1) * 12) / colonnes)
		for _, g in grilles do
			g.CellSize = UDim2.fromOffset(l, math.floor(l * 1.22))
		end
	end
	liste:GetPropertyChangedSignal("AbsoluteSize"):Connect(tailles)

	local function carte(parent, ordre, p, estPass)
		local couleur = COULEURS[p.cle] or Color3.fromRGB(120, 170, 255)
		local actif = estPass and joueur:GetAttribute(p.cle)
		local ombre = ui("Frame", parent, { LayoutOrder = ordre, BackgroundTransparency = 1 })
		local fondOmbre = ui("Frame", ombre, { Position = UDim2.fromOffset(0, 6), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(40, 10, 60), BackgroundTransparency = 0.45 })
		coin(fondOmbre, UDim.new(0, 20))
		local c2 = ui("Frame", ombre, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 252, 245) })
		coin(c2, UDim.new(0, 20))
		ui("UIStroke", c2, { Color = Color3.fromRGB(40, 20, 60), Thickness = 3.5 })
		-- haut de la carte : dégradé vif de la couleur du pass, rayons, dessin qui sautille
		local haut = ui("Frame", c2, { Position = UDim2.fromOffset(7, 7), Size = UDim2.new(1, -14, 0.5, 0), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true })
		coin(haut, UDim.new(0, 15))
		ui("UIGradient", haut, { Rotation = 90, Color = ColorSequence.new(couleur:Lerp(Color3.new(1, 1, 1), 0.35), couleur:Lerp(Color3.new(0, 0, 0), 0.15)) })
		for k = 1, 8 do
			local bras = ui("Frame", haut, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.1, 1.2), Rotation = k / 8 * 360,
				BackgroundTransparency = 1 })
			local trait = ui("Frame", bras, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.8 })
			ui("UIGradient", trait, { Rotation = 90, Transparency = NumberSequence.new(1, 0.4) })
		end
		Style.rond(haut, Color3.new(1, 1, 1), { Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.66, 0.66), SizeConstraint = Enum.SizeConstraint.RelativeYY,
			BackgroundTransparency = 0.6 })
		local dessin = ui("Frame", haut, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.86), SizeConstraint = Enum.SizeConstraint.RelativeYY,
			BackgroundTransparency = 1 })
		if DESSINS[p.cle] then
			DESSINS[p.cle](dessin)
		end
		table.insert(animes.icones, dessin)
		-- éclat de lumière en diagonale qui traverse la carte
		local eclat = ui("Frame", haut, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0, ZIndex = 3 })
		local degradeEclat = ui("UIGradient", eclat, { Rotation = 25, Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(0.55, 1), NumberSequenceKeypoint.new(1, 1) }) })
		table.insert(animes.reflets, degradeEclat)
		-- ruban en coin (POPULAIRE, NOUVEAU...)
		local ruban = RUBANS[p.cle]
		if ruban and not actif then
			local r = ui("Frame", ombre, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -18, 0, 12), Size = UDim2.fromScale(0.56, 0.11), Rotation = 12,
				BackgroundColor3 = ruban[2], ZIndex = 5 })
			coin(r, UDim.new(0.3, 0))
			ui("UIStroke", r, { Color = Color3.fromRGB(40, 20, 60), Thickness = 2.5 })
			Style.etiquette(r, ruban[1], Style.ROND, Color3.new(1, 1, 1), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.9, 0.75), ZIndex = 6 })
			table.insert(animes.rubans, r)
		end
		if actif then
			local puce = ui("Frame", haut, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromScale(0.34, 0.2), BackgroundColor3 = Color3.fromRGB(40, 20, 60),
				BackgroundTransparency = 0.15, ZIndex = 4 })
			coin(puce, UDim.new(1, 0))
			Style.etiquette(puce, "ACTIVE", Style.INFOS_GRAS, Color3.fromRGB(120, 255, 140), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.62), ZIndex = 5 })
		end
		local nom = Style.etiquette(c2, string.upper(p.nom), Style.ROND, Color3.fromRGB(40, 20, 60), { Position = UDim2.fromScale(0.07, 0.535), Size = UDim2.fromScale(0.86, 0.1),
			TextXAlignment = Enum.TextXAlignment.Left })
		local _ = nom
		Style.etiquette(c2, p.texte, Style.INFOS, Color3.fromRGB(110, 90, 130), { Position = UDim2.fromScale(0.07, 0.645), Size = UDim2.fromScale(0.86, 0.15), TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top })
		local libelle = actif and "OWNED" or (p.id == 0 and "SOON" or (p.robux .. "  R$"))
		local couleurBouton = actif and Color3.fromRGB(150, 145, 170) or (p.id == 0 and Color3.fromRGB(160, 150, 185) or Color3.fromRGB(70, 210, 90))
		local support, b, t = Style.boutonPlat(c2, couleurBouton, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -9), Size = UDim2.new(1, -18, 0.15, 0) })
		t.Text = libelle
		t.FontFace = Style.ROND
		ui("UIStroke", t, { Color = Color3.fromRGB(20, 70, 30), Thickness = 2 })
		if not actif and p.id ~= 0 then
			ui("UIGradient", b, { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(150, 255, 150), Color3.fromRGB(60, 200, 80)) })
			table.insert(animes.boutons, ui("UIScale", support))
		end
		b.Activated:Connect(function()
			if actif or p.id == 0 then
				Sons.jouer("Refus")
				return
			end
			Sons.jouer("Clic")
			if estPass then
				MarketplaceService:PromptGamePassPurchase(joueur, p.id)
			else
				MarketplaceService:PromptProductPurchase(joueur, p.id)
			end
		end)
	end

	function robux.rafraichir()
		for _, e in liste:GetChildren() do
			if e:IsA("GuiObject") then
				e:Destroy()
			end
		end
		table.clear(grilles)
		table.clear(animes.icones)
		table.clear(animes.reflets)
		table.clear(animes.boutons)
		table.clear(animes.rubans)
		local ordre = 0
		for _, rayon in { { "Forever", "", Config.PASS, true }, { "Boosts", "", Config.PRODUITS, false } } do
			ordre += 1
			local titre = ui("Frame", liste, { LayoutOrder = ordre, Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1 })
			local grandTitre = Style.etiquette(titre, string.upper(rayon[1]), Style.ROND, Color3.fromRGB(255, 240, 120), { Size = UDim2.fromScale(0.4, 0.9), TextXAlignment = Enum.TextXAlignment.Left })
			ui("UIStroke", grandTitre, { Color = Color3.fromRGB(60, 20, 80), Thickness = 3 })
			ordre += 1
			local zone = ui("Frame", liste, { LayoutOrder = ordre, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 })
			local grille = ui("UIGridLayout", zone, { CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder })
			table.insert(grilles, grille)
			for k, p in rayon[3] do
				carte(zone, k, p, rayon[4])
			end
		end
		tailles()
	end
	for _, p in Config.PASS do
		joueur:GetAttributeChangedSignal(p.cle):Connect(function()
			if robux.cadre.Visible then
				robux.rafraichir()
			end
		end)
	end
end

-- ===== Machine dorée =====
-- On choisit un pet et combien d'exemplaires on met (1 à 5) : 20 % par exemplaire, 5 = 100 %.
local doree = fenetre("Doree", "GOLDEN MACHINE", Color3.fromRGB(255, 196, 45))
do
	local c = doree.contenu
	local OR = Color3.fromRGB(255, 196, 45)
	texte(c, "Put in copies of the same pet: 1 = 20%, 2 = 40%, 3 = 60%, 4 = 80%, 5 = 100%. A golden pet is 3 times stronger!",
		{ Size = UDim2.fromScale(1, 0.07), ZIndex = 22, TextColor3 = Color3.fromRGB(255, 230, 160) })
	local liste = ui("ScrollingFrame", c, { Position = UDim2.fromScale(0, 0.09), Size = UDim2.fromScale(0.55, 0.9), BackgroundTransparency = 1,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6, ScrollBarImageColor3 = OR, ZIndex = 22 })
	ui("UIGridLayout", liste, { CellSize = UDim2.new(0.31, 0, 0, 130), CellPadding = UDim2.new(0.02, 0, 0, 8), SortOrder = Enum.SortOrder.LayoutOrder })
	local vide = texte(c, "No pets to make golden yet.", { Position = UDim2.fromScale(0.02, 0.45), Size = UDim2.fromScale(0.5, 0.06), ZIndex = 22,
		TextColor3 = Color3.fromRGB(230, 210, 170) })

	-- panneau de droite : le pet choisi, les 5 emplacements, la chance et le bouton
	local droite = ui("Frame", c, { Position = UDim2.fromScale(0.57, 0.09), Size = UDim2.fromScale(0.43, 0.9), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 22 })
	coin(droite, UDim.new(0, 16))
	degrade(droite, Color3.fromRGB(90, 66, 24), Color3.fromRGB(40, 30, 16))
	ui("UIStroke", droite, { Color = OR, Thickness = 2.5 })
	local cercle = ui("Frame", droite, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.03), Size = UDim2.fromScale(0.55, 0.38),
		BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 23 })
	ui("UIAspectRatioConstraint", cercle, { AspectRatio = 1 })
	coin(cercle, UDim.new(1, 0))
	degrade(cercle, Color3.fromRGB(255, 240, 170), Color3.fromRGB(230, 160, 40))
	ui("UIStroke", cercle, { Color = Color3.fromRGB(120, 70, 10), Thickness = 3 })
	local zonePortrait = ui("Frame", cercle, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 24 })
	local nomChoisi = texte(droite, "Pick a pet", { Position = UDim2.fromScale(0.05, 0.42), Size = UDim2.fromScale(0.9, 0.07), ZIndex = 23 })
	local emplacements = {}
	local rangee = ui("Frame", droite, { Position = UDim2.fromScale(0.05, 0.51), Size = UDim2.fromScale(0.9, 0.13), BackgroundTransparency = 1, ZIndex = 23 })
	for k = 1, 5 do
		local b = ui("TextButton", rangee, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale((k - 0.5) / 5, 0.5), Size = UDim2.fromScale(0.17, 0.9),
			BackgroundColor3 = Color3.fromRGB(60, 46, 20), Text = "", AutoButtonColor = false, ZIndex = 24 })
		ui("UIAspectRatioConstraint", b, { AspectRatio = 1 })
		coin(b, UDim.new(1, 0))
		ui("UIStroke", b, { Color = OR, Thickness = 2 })
		local t = texte(b, tostring(k), { Size = UDim2.fromScale(0.7, 0.7), Position = UDim2.fromScale(0.15, 0.15), ZIndex = 25 })
		emplacements[k] = { bouton = b, texte = t }
	end
	local barre = ui("Frame", droite, { Position = UDim2.fromScale(0.08, 0.67), Size = UDim2.fromScale(0.84, 0.08), BackgroundColor3 = Color3.fromRGB(30, 22, 12), ZIndex = 23 })
	coin(barre, UDim.new(1, 0))
	local plein = ui("Frame", barre, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 24 })
	coin(plein, UDim.new(1, 0))
	degrade(plein, Color3.fromRGB(255, 235, 130), Color3.fromRGB(240, 160, 30), 0)
	local texteChance = texte(barre, "0 %", { Size = UDim2.fromScale(1, 1), ZIndex = 25 })
	local dorer, texteDorer = bouton(droite, "MAKE GOLDEN", OR, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.8), Size = UDim2.fromScale(0.7, 0.14), ZIndex = 23 })
	for _, d in dorer:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 24
		end
	end

	local choisi, nombreChoisi, possedes = nil, 0, 0
	local enAnimation = false
	local function majDroite()
		for _, e in zonePortrait:GetChildren() do
			e:Destroy()
		end
		if choisi then
			portraitPet(zonePortrait, choisi, 24)
			nomChoisi.Text = choisi .. "  (x" .. possedes .. ")"
		else
			nomChoisi.Text = "Pick a pet on the left"
		end
		for k, e in emplacements do
			local actif = k <= nombreChoisi
			e.bouton.BackgroundColor3 = actif and OR or Color3.fromRGB(60, 46, 20)
			e.texte.TextTransparency = (k <= possedes) and 0 or 0.6
		end
		local chance = Config.CHANCES_DORE[nombreChoisi] or 0
		tween(plein, 0.2, { Size = UDim2.fromScale(chance, 1) })
		texteChance.Text = math.floor(chance * 100 + 0.5) .. " %"
		texteDorer.Text = (choisi and nombreChoisi > 0) and ("MAKE GOLDEN (" .. math.floor(chance * 100 + 0.5) .. " %)") or "MAKE GOLDEN"
	end
	for k, e in emplacements do
		e.bouton.Activated:Connect(function()
			if not choisi then
				Sons.jouer("Refus")
				return
			end
			if k > possedes then
				Sons.jouer("Refus")
				return
			end
			Sons.note(k)
			nombreChoisi = k
			majDroite()
		end)
	end

	function doree.rafraichir()
		for _, e in liste:GetChildren() do
			if e:IsA("GuiObject") then
				e:Destroy()
			end
		end
		local inventaire = joueur:FindFirstChild("Inventaire")
		local pets = {}
		for _, compteur in inventaire and inventaire:GetChildren() or {} do
			if compteur.Value > 0 and Config.versionDoree(compteur.Name) then
				table.insert(pets, { nom = compteur.Name, nombre = compteur.Value })
			end
		end
		table.sort(pets, function(a, b)
			local ra, rb = Config.RARETES[Config.PETS_PAR_NOM[a.nom].rarete].ordre, Config.RARETES[Config.PETS_PAR_NOM[b.nom].rarete].ordre
			if ra ~= rb then
				return ra > rb
			end
			return a.nombre > b.nombre
		end)
		vide.Visible = #pets == 0
		local encore = false
		for i, p in pets do
			if i > 45 then
				break
			end
			if p.nom == choisi then
				encore = true
				possedes = p.nombre
			end
			local infos = Config.PETS_PAR_NOM[p.nom]
			local couleur = Config.RARETES[infos.rarete].couleur
			local carte = ui("TextButton", liste, { LayoutOrder = i, BackgroundColor3 = Color3.new(1, 1, 1), Text = "", AutoButtonColor = false, ZIndex = 23 })
			coin(carte, UDim.new(0, 12))
			degrade(carte, couleur:Lerp(Color3.fromRGB(40, 30, 16), 0.5), Color3.fromRGB(40, 30, 16))
			ui("UIStroke", carte, { Color = p.nom == choisi and OR or couleur, Thickness = p.nom == choisi and 3 or 1.5 })
			local zone = ui("Frame", carte, { Position = UDim2.fromScale(0.12, 0.02), Size = UDim2.fromScale(0.76, 0.62), BackgroundTransparency = 1, ZIndex = 24 })
			portraitPet(zone, p.nom, 24)
			texte(carte, p.nom, { Position = UDim2.fromScale(0.04, 0.64), Size = UDim2.fromScale(0.92, 0.16), ZIndex = 24 })
			texte(carte, "x" .. p.nombre, { Position = UDim2.fromScale(0.04, 0.8), Size = UDim2.fromScale(0.92, 0.16), ZIndex = 24, TextColor3 = OR })
			carte.Activated:Connect(function()
				Sons.jouer("Clic")
				choisi = p.nom
				possedes = p.nombre
				nombreChoisi = math.min(5, p.nombre)
				doree.rafraichir()
			end)
		end
		if not encore then
			choisi, possedes, nombreChoisi = nil, 0, 0
		end
		nombreChoisi = math.min(nombreChoisi, possedes)
		majDroite()
	end

	dorer.Activated:Connect(function()
		if enAnimation or not choisi or nombreChoisi < 1 then
			Sons.jouer("Refus")
			return
		end
		remotes.Dorer:FireServer(choisi, nombreChoisi)
	end)

	-- animation : les exemplaires tombent dans le chaudron, ça chauffe, puis réussite (pluie d'or) ou raté (fumée)
	remotes:WaitForChild("Dorer").OnClientEvent:Connect(function(reussi, ancien, nouveau, nombre)
		enAnimation = true
		local fond = ui("Frame", ecran, { Position = UDim2.fromOffset(0, -60), Size = UDim2.new(1, 0, 1, 160), BackgroundColor3 = Color3.fromRGB(20, 14, 4), BackgroundTransparency = 1, ZIndex = 50 })
		tween(fond, 0.25, { BackgroundTransparency = 0.35 })
		local halo = ui("Frame", ecran, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.34, 0.34),
			SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = Color3.fromRGB(255, 210, 80), BackgroundTransparency = 0.5, ZIndex = 51 })
		coin(halo, UDim.new(1, 0))
		local vue = ui("Frame", ecran, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.3, 0.3),
			SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = 52 })
		portraitPet(vue, ancien, 52)
		-- petites copies qui arrivent des côtés (une par exemplaire mis)
		for k = 1, nombre do
			local copie = ui("Frame", ecran, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.15 + (k - 1) * 0.175, 0.85), Size = UDim2.fromScale(0.1, 0.1),
				SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = 53 })
			portraitPet(copie, ancien, 53)
			task.delay(0.08 * k, function()
				Sons.note(k)
				tween(copie, 0.35, { Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.02, 0.02) }, Enum.EasingStyle.Back)
				Debris:AddItem(copie, 0.4)
			end)
		end
		-- ça chauffe : le halo pulse de plus en plus vite
		local debut = os.clock()
		while os.clock() - debut < 1.1 do
			local p = (os.clock() - debut) / 1.1
			halo.Size = UDim2.fromScale(0.34 + math.sin(os.clock() * (8 + p * 20)) * 0.03 * (1 + p), 0.34 + math.sin(os.clock() * (8 + p * 20)) * 0.03 * (1 + p))
			vue.Rotation = math.sin(os.clock() * 30) * 6 * p
			task.wait()
		end
		vue.Rotation = 0
		local flash = ui("Frame", ecran, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = reussi and Color3.fromRGB(255, 230, 140) or Color3.fromRGB(120, 120, 120),
			BackgroundTransparency = 0.1, ZIndex = 60 })
		tween(flash, 0.5, { BackgroundTransparency = 1 })
		Debris:AddItem(flash, 0.6)
		for _, e in vue:GetChildren() do
			e:Destroy()
		end
		local titre
		if reussi then
			Sons.jouer("GrosTirage")
			Sons.jouer("Fanfare")
			portraitPet(vue, nouveau, 52)
			local e = ui("UIScale", vue, { Scale = 0.3 })
			tween(e, 0.4, { Scale = 1.15 }, Enum.EasingStyle.Back)
			titre = texte(ecran, "GOLDEN!", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.2), Size = UDim2.fromScale(0.4, 0.1),
				TextColor3 = Color3.fromRGB(255, 215, 70), ZIndex = 55 })
			-- pluie de pièces d'or
			for _ = 1, 40 do
				local piece = ui("Frame", ecran, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(math.random(), -0.05), Size = UDim2.fromOffset(18, 18),
					BackgroundColor3 = Color3.fromRGB(255, 200 + math.random(0, 40), 50), ZIndex = 56 })
				coin(piece, UDim.new(1, 0))
				ui("UIStroke", piece, { Color = Color3.fromRGB(160, 100, 10), Thickness = 2 })
				tween(piece, 1 + math.random() * 0.8, { Position = UDim2.fromScale(piece.Position.X.Scale + (math.random() - 0.5) * 0.2, 1.1), Rotation = math.random(-360, 360) },
					Enum.EasingStyle.Quad)
				Debris:AddItem(piece, 2)
			end
		else
			Sons.jouer("Refus")
			Sons.jouer("Impact")
			titre = texte(ecran, "FAILED...", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.2), Size = UDim2.fromScale(0.3, 0.09),
				TextColor3 = Color3.fromRGB(200, 200, 210), ZIndex = 55 })
			halo.BackgroundColor3 = Color3.fromRGB(90, 90, 100)
			for _ = 1, 12 do
				local fumee = ui("Frame", ecran, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.05, 0.05),
					SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = Color3.fromRGB(150, 150, 160), BackgroundTransparency = 0.3, ZIndex = 54 })
				coin(fumee, UDim.new(1, 0))
				tween(fumee, 0.9, { Position = UDim2.fromScale(0.5 + (math.random() - 0.5) * 0.3, 0.45 + (math.random() - 0.5) * 0.3),
					Size = UDim2.fromScale(0.14, 0.14), BackgroundTransparency = 1 })
				Debris:AddItem(fumee, 1)
			end
		end
		task.wait(reussi and 2 or 1.2)
		for _, o in { fond, halo } do
			tween(o, 0.25, { BackgroundTransparency = 1 })
			Debris:AddItem(o, 0.3)
		end
		tween(titre, 0.25, { TextTransparency = 1 })
		Debris:AddItem(titre, 0.3)
		Debris:AddItem(vue, 0.05)
		enAnimation = false
		if doree.cadre.Visible then
			doree.rafraichir()
		end
	end)
end

-- ===== Boutons du HUD (dans Interface) : ils demandent une fenêtre par un attribut =====
joueur:GetAttributeChangedSignal("OuvrirFenetre"):Connect(function()
	local demande = joueur:GetAttribute("OuvrirFenetre")
	local nom = typeof(demande) == "string" and string.match(demande, "^(%a+)")
	local f = nom and fenetres[nom]
	if f then
		if f.cadre.Visible then
			f.cadre.Visible = false
		else
			f.ouvrir()
		end
	end
end)

-- ===== Zones au sol devant la machine et l'armurerie : on entre, la fenêtre s'ouvre =====
-- nomModele : un nom (modèle dans workspace) ou une fonction qui renvoie le modèle (ex. la machine de sa base)
local function surveillerZone(nomModele, nomZone, nomFenetre)
	task.spawn(function()
		local zone = nil
		local dedans = false
		while true do
			task.wait(0.15)
			if not zone or not zone.Parent then
				local modele
				if typeof(nomModele) == "function" then
					modele = nomModele()
				else
					modele = workspace:FindFirstChild(nomModele)
				end
				zone = modele and modele:FindFirstChild(nomZone, true) -- la zone peut être rangée dans un sous-modèle
				if not zone then
					dedans = false
					continue
				end
			end
			local perso = joueur.Character
			local racine = perso and perso:FindFirstChild("HumanoidRootPart")
			local estDedans = false
			if racine then
				local relatif = zone.CFrame:PointToObjectSpace(racine.Position)
				estDedans = Vector2.new(relatif.Y, relatif.Z).Magnitude < zone.Size.Y / 2 + 0.5 and relatif.X > -2 and relatif.X < 6
				-- demi-cercle collé à la boutique : seul le côté avant compte
				if zone:GetAttribute("DemiCercle") and relatif.Z > 0.5 then
					estDedans = false
				end
			end
			if estDedans and not dedans then
				fenetres[nomFenetre].ouvrir()
			elseif dedans and not estDedans then
				fenetres[nomFenetre].cadre.Visible = false
			end
			dedans = estDedans
		end
	end)
end
surveillerZone(function()
	local nomBase = joueur:GetAttribute("Base")
	local carte = workspace:FindFirstChild("Carte")
	local base = nomBase and carte and carte:FindFirstChild(nomBase)
	return base and base:FindFirstChild("MachineFusion")
end, "ZoneMachine", "Fusion")
surveillerZone("Armurerie", "ZoneArmes", "Armurerie")
surveillerZone("MachineDoree", "ZoneDoree", "Doree")
