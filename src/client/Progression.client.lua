-- Fenêtres de progression : Rebirth, Bonus permanents, Machine à fusion et Armurerie.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Sons = require(Shared:WaitForChild("Sons"))
local ModelesPets = require(Shared:WaitForChild("ModelesPets"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local joueur = Players.LocalPlayer

local POLICE = Enum.Font.LuckiestGuy
local ecran = Instance.new("ScreenGui")
ecran.Name = "EcranProgression"
ecran.ResetOnSpawn = false
ecran.IgnoreGuiInset = true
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
	local suffixes = { "", "K", "M", "B", "T", "Qa", "Qi" }
	local i = 1
	while n >= 1000 and i < #suffixes do
		n /= 1000
		i += 1
	end
	if i == 1 then
		return tostring(math.floor(n)) .. " $"
	end
	return string.format("%.2f%s $", n, suffixes[i])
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
	if arme.forme == "baton" then
		f(UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.12, 0.85), arme.couleur)
		f(UDim2.fromScale(0.5, 0.12), UDim2.fromScale(0.2, 0.14), arme.couleur:Lerp(Color3.new(0, 0, 0), 0.2), true)
	elseif arme.forme == "epee" then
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
	texte(c, "Tu gardes : tes pets, tes œufs, tes bonus et ton index", { Position = UDim2.fromScale(0.05, 0.4), Size = UDim2.fromScale(0.9, 0.07),
		ZIndex = 22, TextColor3 = Color3.fromRGB(140, 255, 150) })
	texte(c, "Tu perds : ton argent et les améliorations de ta base", { Position = UDim2.fromScale(0.05, 0.49), Size = UDim2.fromScale(0.9, 0.07),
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
		etat.Text = "Rebirths faits : " .. fait
		fleche.Text = "Argent x" .. Config.bonusRebirth(fait) .. "   >   x" .. Config.bonusRebirth(fait + 1)
		local a = argent()
		plein.Size = UDim2.fromScale(math.clamp(a / prix, 0, 1), 1)
		texteBarre.Text = formater(a) .. " / " .. formater(prix)
		tb.Text = a >= prix and "FAIRE LE REBIRTH !" or ("Il faut " .. formater(prix))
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
		local stats = joueur:WaitForChild("leaderstats")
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
				local t = texte(ecran, "REBIRTH " .. v .. " !  ARGENT x" .. Config.bonusRebirth(v), { AnchorPoint = Vector2.new(0.5, 0.5),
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
local bonus = fenetre("Bonus", "BONUS PERMANENTS", Color3.fromRGB(90, 210, 140))
do
	local c = bonus.contenu
	ui("UIListLayout", c, { Padding = UDim.new(0.02, 0), SortOrder = Enum.SortOrder.LayoutOrder })
	local lignes = {}
	local ICONES = { Gain = "$", Chance = "%", Taille = "XL", Trouvailles = "?", HorsLigne = "Zz" }
	for i, b in Config.BONUS do
		local ligne = ui("Frame", c, { LayoutOrder = i, Size = UDim2.fromScale(1, 0.18), BackgroundColor3 = Color3.fromRGB(30, 40, 44), ZIndex = 22 })
		coin(ligne, UDim.new(0, 14))
		ui("UIStroke", ligne, { Color = Color3.fromRGB(90, 210, 140), Thickness = 2 })
		local rond = ui("Frame", ligne, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.02, 0.5), Size = UDim2.fromScale(0.75, 0.75),
			SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 23 })
		coin(rond, UDim.new(1, 0))
		degrade(rond, Color3.fromRGB(140, 240, 170), Color3.fromRGB(40, 160, 90))
		texte(rond, ICONES[b.cle] or "+", { Size = UDim2.fromScale(1, 1), ZIndex = 24 })
		texte(ligne, b.nom, { Position = UDim2.fromScale(0.15, 0.1), Size = UDim2.fromScale(0.45, 0.45), ZIndex = 23, TextXAlignment = Enum.TextXAlignment.Left })
		local detail = texte(ligne, "", { Position = UDim2.fromScale(0.15, 0.56), Size = UDim2.fromScale(0.5, 0.32), ZIndex = 23,
			TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(190, 230, 200) })
		local acheter, texteAcheter = bouton(ligne, "", Color3.fromRGB(70, 200, 100), { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.98, 0.5),
			Size = UDim2.fromScale(0.3, 0.66), ZIndex = 23 })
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
		lignes[b.cle] = { detail = detail, texte = texteAcheter, def = b }
	end
	function bonus.rafraichir()
		for cle, l in lignes do
			local niveau = Config.niveauBonus(joueur, cle)
			l.detail.Text = l.def.texte .. "  ·  niveau " .. niveau .. " / " .. l.def.max
			local prix = Config.prixBonus(cle, niveau)
			l.texte.Text = prix and formater(prix) or "MAX"
		end
	end
end

-- ===== Machine à fusion =====
local fusion = fenetre("Fusion", "MACHINE À FUSION", Color3.fromRGB(255, 110, 210))
do
	local c = fusion.contenu
	texte(c, Config.FUSION_NOMBRE .. " pets pareils (même taille) = 1 pet une taille au-dessus (Mini > Normal > Grand > Énorme > Géant > Colossal > Titan)",
		{ Size = UDim2.fromScale(1, 0.08), ZIndex = 22, TextColor3 = Color3.fromRGB(255, 200, 240) })
	local liste = ui("ScrollingFrame", c, { Position = UDim2.fromScale(0, 0.1), Size = UDim2.fromScale(1, 0.75), BackgroundTransparency = 1,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6, ScrollBarImageColor3 = Color3.fromRGB(255, 110, 210), ZIndex = 22 })
	ui("UIGridLayout", liste, { CellSize = UDim2.new(0.235, 0, 0, 170), CellPadding = UDim2.new(0.018, 0, 0, 10), SortOrder = Enum.SortOrder.LayoutOrder })
	local vide = texte(c, "Aucun pet à fusionner pour l'instant. Ouvre des œufs !", { Position = UDim2.fromScale(0.1, 0.4), Size = UDim2.fromScale(0.8, 0.07),
		ZIndex = 22, TextColor3 = Color3.fromRGB(220, 200, 230) })
	local tout, texteTout = bouton(c, "TOUT FUSIONNER", Color3.fromRGB(255, 110, 210), { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.88),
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
			local b = bouton(carte, pret and "Fusionner" or "Pas assez", pret and Color3.fromRGB(255, 110, 210) or Color3.fromRGB(100, 95, 110),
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
		local t = texte(ecran, "FUSION ! " .. nouveau, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.62), Size = UDim2.fromScale(0.5, 0.07),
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

-- ===== Armurerie =====
local armurerie = fenetre("Armurerie", "ARMURERIE", Color3.fromRGB(120, 170, 255))
do
	local c = armurerie.contenu
	texte(c, "Chaque arme multiplie les dégâts que tu fais au boss. Tiens-la en main et clique sur le boss !", { Size = UDim2.fromScale(1, 0.08), ZIndex = 22,
		TextColor3 = Color3.fromRGB(200, 220, 255) })
	local liste = ui("ScrollingFrame", c, { Position = UDim2.fromScale(0, 0.1), Size = UDim2.fromScale(1, 0.9), BackgroundTransparency = 1,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6, ScrollBarImageColor3 = Color3.fromRGB(120, 170, 255), ZIndex = 22 })
	ui("UIGridLayout", liste, { CellSize = UDim2.new(0.31, 0, 0, 160), CellPadding = UDim2.new(0.02, 0, 0, 10), SortOrder = Enum.SortOrder.LayoutOrder })
	function armurerie.rafraichir()
		for _, e in liste:GetChildren() do
			if e:IsA("GuiObject") then
				e:Destroy()
			end
		end
		local possede = joueur:GetAttribute("Arme") or 1
		for i, arme in Config.ARMES do
			local etat = i <= possede and "possede" or (i == possede + 1 and "suivante" or "bloquee")
			local carte = ui("Frame", liste, { LayoutOrder = i, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 23 })
			coin(carte, UDim.new(0, 14))
			degrade(carte, arme.couleur:Lerp(Color3.fromRGB(20, 24, 38), 0.55), Color3.fromRGB(20, 24, 38))
			ui("UIStroke", carte, { Color = i == possede and Color3.fromRGB(255, 230, 120) or arme.couleur, Thickness = i == possede and 3 or 2 })
			local zone = ui("Frame", carte, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.04), Size = UDim2.fromScale(0.42, 0.42),
				SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = 24 })
			iconeArme(zone, arme, 24)
			if etat == "bloquee" then
				zone.Visible = true
				for _, d in zone:GetDescendants() do
					if d:IsA("Frame") then
						d.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
					end
				end
			end
			texte(carte, arme.nom, { Position = UDim2.fromScale(0.04, 0.48), Size = UDim2.fromScale(0.92, 0.14), ZIndex = 24 })
			texte(carte, "Dégâts x" .. arme.degats, { Position = UDim2.fromScale(0.04, 0.63), Size = UDim2.fromScale(0.92, 0.1), ZIndex = 24,
				TextColor3 = Color3.fromRGB(255, 200, 120) })
			local libelle = etat == "possede" and (i == possede and "ÉQUIPÉE" or "Possédée") or formater(arme.prix)
			local couleurBouton = etat == "suivante" and Color3.fromRGB(70, 200, 100) or (etat == "possede" and Color3.fromRGB(90, 120, 200) or Color3.fromRGB(90, 85, 100))
			local b = bouton(carte, libelle, couleurBouton, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.96), Size = UDim2.fromScale(0.84, 0.17), ZIndex = 24 })
			for _, d in b:GetDescendants() do
				if d:IsA("GuiObject") then
					d.ZIndex = 25
				end
			end
			b.Activated:Connect(function()
				if etat == "suivante" then
					Sons.jouer("Degainer")
					remotes.AcheterArme:FireServer(i)
					task.delay(0.4, armurerie.rafraichir)
				elseif etat == "bloquee" then
					Sons.jouer("Refus")
				end
			end)
		end
	end
	joueur:GetAttributeChangedSignal("Arme"):Connect(function()
		if armurerie.cadre.Visible then
			armurerie.rafraichir()
		end
	end)
end

-- ===== Boutique Robux =====
local MarketplaceService = game:GetService("MarketplaceService")
local robux = fenetre("Robux", "BOUTIQUE ROBUX", Color3.fromRGB(60, 200, 110))
do
	local c = robux.contenu
	local liste = ui("ScrollingFrame", c, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6, ScrollBarImageColor3 = Color3.fromRGB(60, 200, 110), ZIndex = 22 })
	ui("UIGridLayout", liste, { CellSize = UDim2.new(0.31, 0, 0, 175), CellPadding = UDim2.new(0.02, 0, 0, 10), SortOrder = Enum.SortOrder.LayoutOrder })
	local COULEURS = { PassArgent = Color3.fromRGB(255, 205, 60), PassChance = Color3.fromRGB(90, 220, 120), PassSac = Color3.fromRGB(205, 135, 75),
		PassTriple = Color3.fromRGB(190, 110, 255), Boost30 = Color3.fromRGB(80, 230, 160), Roue = Color3.fromRGB(255, 110, 120), Argent = Color3.fromRGB(255, 200, 60) }
	local SYMBOLES = { PassArgent = "x2", PassChance = "♣", PassSac = "+", PassTriple = "x3", Boost30 = "x2", Roue = "@", Argent = "$" }
	function robux.rafraichir()
		for _, e in liste:GetChildren() do
			if e:IsA("GuiObject") then
				e:Destroy()
			end
		end
		local ordre = 0
		for _, groupe in { { Config.PASS, true }, { Config.PRODUITS, false } } do
			for _, p in groupe[1] do
				ordre += 1
				local couleur = COULEURS[p.cle] or Color3.fromRGB(120, 200, 255)
				local actif = groupe[2] and joueur:GetAttribute(p.cle)
				local carte = ui("Frame", liste, { LayoutOrder = ordre, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 23 })
				coin(carte, UDim.new(0, 14))
				degrade(carte, couleur:Lerp(Color3.fromRGB(20, 26, 30), 0.55), Color3.fromRGB(20, 26, 30))
				ui("UIStroke", carte, { Color = couleur, Thickness = 2.5 })
				local rond = ui("Frame", carte, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.05), Size = UDim2.fromScale(0.36, 0.36),
					SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 24 })
				coin(rond, UDim.new(1, 0))
				degrade(rond, couleur:Lerp(Color3.new(1, 1, 1), 0.3), couleur:Lerp(Color3.new(0, 0, 0), 0.25))
				ui("UIStroke", rond, { Color = couleur:Lerp(Color3.new(0, 0, 0), 0.55), Thickness = 2.5 })
				texte(rond, SYMBOLES[p.cle] or "R$", { Position = UDim2.fromScale(0.1, 0.1), Size = UDim2.fromScale(0.8, 0.8), ZIndex = 25 })
				texte(carte, p.nom .. (groupe[2] and "" or "  (achat unique)"), { Position = UDim2.fromScale(0.04, 0.43), Size = UDim2.fromScale(0.92, 0.13), ZIndex = 24 })
				texte(carte, p.texte, { Position = UDim2.fromScale(0.04, 0.57), Size = UDim2.fromScale(0.92, 0.18), ZIndex = 24, TextWrapped = true,
					TextColor3 = Color3.fromRGB(210, 230, 215) })
				local libelle = actif and "ACTIF" or (p.id == 0 and "Bientôt" or (p.robux .. " R$"))
				local b = bouton(carte, libelle, actif and Color3.fromRGB(90, 120, 200) or Color3.fromRGB(60, 200, 110), { AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.fromScale(0.5, 0.96), Size = UDim2.fromScale(0.8, 0.17), ZIndex = 24 })
				for _, d in b:GetDescendants() do
					if d:IsA("GuiObject") then
						d.ZIndex = 25
					end
				end
				b.Activated:Connect(function()
					if actif or p.id == 0 then
						Sons.jouer("Refus")
						return
					end
					Sons.jouer("Clic")
					if groupe[2] then
						MarketplaceService:PromptGamePassPurchase(joueur, p.id)
					else
						MarketplaceService:PromptProductPurchase(joueur, p.id)
					end
				end)
			end
		end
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
local doree = fenetre("Doree", "MACHINE DORÉE", Color3.fromRGB(255, 196, 45))
do
	local c = doree.contenu
	local OR = Color3.fromRGB(255, 196, 45)
	texte(c, "Mets plusieurs fois le même pet : 1 = 20 %, 2 = 40 %, 3 = 60 %, 4 = 80 %, 5 = 100 %. Un pet doré est 3 fois plus fort !",
		{ Size = UDim2.fromScale(1, 0.07), ZIndex = 22, TextColor3 = Color3.fromRGB(255, 230, 160) })
	local liste = ui("ScrollingFrame", c, { Position = UDim2.fromScale(0, 0.09), Size = UDim2.fromScale(0.55, 0.9), BackgroundTransparency = 1,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6, ScrollBarImageColor3 = OR, ZIndex = 22 })
	ui("UIGridLayout", liste, { CellSize = UDim2.new(0.31, 0, 0, 130), CellPadding = UDim2.new(0.02, 0, 0, 8), SortOrder = Enum.SortOrder.LayoutOrder })
	local vide = texte(c, "Aucun pet à dorer pour l'instant.", { Position = UDim2.fromScale(0.02, 0.45), Size = UDim2.fromScale(0.5, 0.06), ZIndex = 22,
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
	local nomChoisi = texte(droite, "Choisis un pet", { Position = UDim2.fromScale(0.05, 0.42), Size = UDim2.fromScale(0.9, 0.07), ZIndex = 23 })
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
	local dorer, texteDorer = bouton(droite, "DORER", OR, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.8), Size = UDim2.fromScale(0.7, 0.14), ZIndex = 23 })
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
			nomChoisi.Text = "Choisis un pet à gauche"
		end
		for k, e in emplacements do
			local actif = k <= nombreChoisi
			e.bouton.BackgroundColor3 = actif and OR or Color3.fromRGB(60, 46, 20)
			e.texte.TextTransparency = (k <= possedes) and 0 or 0.6
		end
		local chance = Config.CHANCES_DORE[nombreChoisi] or 0
		tween(plein, 0.2, { Size = UDim2.fromScale(chance, 1) })
		texteChance.Text = math.floor(chance * 100 + 0.5) .. " %"
		texteDorer.Text = (choisi and nombreChoisi > 0) and ("DORER (" .. math.floor(chance * 100 + 0.5) .. " %)") or "DORER"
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
		local fond = ui("Frame", ecran, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(20, 14, 4), BackgroundTransparency = 1, ZIndex = 50 })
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
			titre = texte(ecran, "DORÉ !", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.2), Size = UDim2.fromScale(0.4, 0.1),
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
			titre = texte(ecran, "RATÉ...", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.2), Size = UDim2.fromScale(0.3, 0.09),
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
				zone = modele and modele:FindFirstChild(nomZone)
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
