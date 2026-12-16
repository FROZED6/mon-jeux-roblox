-- Écran du joueur : boutique d'œufs, animations d'ouverture, annonces et messages.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local joueur = Players.LocalPlayer

local ecran = Instance.new("ScreenGui")
ecran.Name = "Ecran"
ecran.ResetOnSpawn = false
ecran.IgnoreGuiInset = true
ecran.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ecran.Parent = joueur:WaitForChild("PlayerGui")

local POLICE = Enum.Font.FredokaOne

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

-- ===== Messages en bas de l'écran =====
local function notifier(message, couleur)
	local t = texte(ecran, message, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0.88, 0),
		Size = UDim2.new(0.5, 0, 0.045, 0),
		TextColor3 = couleur or Color3.fromRGB(255, 230, 120),
		ZIndex = 50,
	})
	tween(t, 0.3, { Position = UDim2.new(0.5, 0, 0.84, 0) }, Enum.EasingStyle.Back)
	task.delay(2.5, function()
		tween(t, 0.4, { TextTransparency = 1 })
		Debris:AddItem(t, 0.5)
	end)
end
remotes:WaitForChild("Notification").OnClientEvent:Connect(notifier)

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
	texte(bandeau, "✨ " .. message .. " ✨", {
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

texte(boutique, "🥚 BOUTIQUE D'ŒUFS", {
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
	boutique.Visible = false
end)

local liste = Instance.new("Frame")
liste.Position = UDim2.fromScale(0.05, 0.2)
liste.Size = UDim2.fromScale(0.9, 0.76)
liste.BackgroundTransparency = 1
liste.ZIndex = 21
liste.Parent = boutique
local disposition = Instance.new("UIListLayout")
disposition.Padding = UDim.new(0.025, 0)
disposition.SortOrder = Enum.SortOrder.LayoutOrder
disposition.Parent = liste

local lignes = {}
for i, cle in Config.LISTE_OEUFS do
	local oeuf = Config.OEUFS[cle]
	local ligne = Instance.new("Frame")
	ligne.LayoutOrder = i
	ligne.Size = UDim2.fromScale(1, 0.23)
	ligne.BackgroundColor3 = Color3.fromRGB(42, 40, 60)
	ligne.ZIndex = 22
	ligne.Parent = liste
	arrondir(ligne, 12)
	local degrade = Instance.new("UIGradient")
	degrade.Color = ColorSequence.new(oeuf.couleur:Lerp(Color3.new(0, 0, 0), 0.55), Color3.fromRGB(42, 40, 60))
	degrade.Parent = ligne

	local icone = texte(ligne, "🥚", {
		Position = UDim2.fromScale(0.02, 0.1),
		Size = UDim2.fromScale(0.16, 0.8),
		ZIndex = 23,
	})
	icone.TextColor3 = oeuf.couleur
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

remotes:WaitForChild("OuvrirBoutique").OnClientEvent:Connect(function()
	rafraichirBoutique()
	boutique.Visible = true
	boutique.Size = UDim2.fromScale(0.3, 0.45)
	tween(boutique, 0.25, { Size = UDim2.fromScale(0.42, 0.62) }, Enum.EasingStyle.Back)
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

	local chute = tween(roche, 1.8, { Position = cible }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	chute.Completed:Wait()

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

	local oeuf = texte(ecran, "🥚", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.22, 0.32),
		TextColor3 = couleurOeuf,
		ZIndex = 31,
	})

	-- L'œuf tremble de plus en plus fort selon la rareté
	local secousses = 4 + ordre * 2
	for i = 1, secousses do
		local angle = (i % 2 == 0 and 1 or -1) * (6 + ordre * 2 + i)
		tween(oeuf, 0.07, { Rotation = angle }).Completed:Wait()
		if i == secousses - 2 and ordre >= 4 then
			task.spawn(secouerCamera, 0.5, 0.6 + ordre * 0.2)
		end
	end
	oeuf.Rotation = 0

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

	local nom = texte(ecran, nomPet, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromScale(0, 0),
		ZIndex = 33,
	})
	local etiquette = texte(ecran, string.upper(rarete), {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.56),
		Size = UDim2.fromScale(0, 0),
		TextColor3 = couleur,
		ZIndex = 33,
	})
	tween(nom, 0.45, { Size = UDim2.fromScale(0.5, 0.1) }, Enum.EasingStyle.Back)
	tween(etiquette, 0.45, { Size = UDim2.fromScale(0.3, 0.06) }, Enum.EasingStyle.Back)

	task.wait(1.8 + ordre * 0.35)

	for _, objet in { nom, etiquette, rayons } do
		if objet then
			tween(objet, 0.3, { TextTransparency = 1 })
			Debris:AddItem(objet, 0.4)
		end
	end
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

-- ===== Boutons de téléportation =====
local function teleporter(cible)
	local personnage = joueur.Character
	if personnage and cible then
		personnage:PivotTo(cible.CFrame + Vector3.new(0, 4, 0))
	end
end

local boutons = Instance.new("Frame")
boutons.Name = "Teleports"
boutons.AnchorPoint = Vector2.new(0, 0.5)
boutons.Position = UDim2.fromScale(0.012, 0.5)
boutons.Size = UDim2.fromScale(0.075, 0.26)
boutons.BackgroundTransparency = 1
boutons.Parent = ecran
local dispositionBoutons = Instance.new("UIListLayout")
dispositionBoutons.Padding = UDim.new(0.06, 0)
dispositionBoutons.Parent = boutons

local function boutonTeleport(icone, nom, couleur, trouverCible)
	local bouton = Instance.new("TextButton")
	bouton.Size = UDim2.fromScale(1, 0.47)
	bouton.BackgroundColor3 = couleur
	bouton.Text = ""
	bouton.AutoButtonColor = true
	bouton.Parent = boutons
	local carre = Instance.new("UIAspectRatioConstraint")
	carre.AspectRatio = 1
	carre.Parent = bouton
	arrondir(bouton, 16)
	contour(bouton, couleur:Lerp(Color3.new(0, 0, 0), 0.5), 3)
	local degrade = Instance.new("UIGradient")
	degrade.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 190))
	degrade.Rotation = 90
	degrade.Parent = bouton
	texte(bouton, icone, { Size = UDim2.fromScale(1, 0.62), Position = UDim2.fromScale(0, 0.05) })
	texte(bouton, nom, { Size = UDim2.fromScale(0.9, 0.26), Position = UDim2.fromScale(0.05, 0.68) })
	bouton.Activated:Connect(function()
		teleporter(trouverCible())
		tween(bouton, 0.08, { Rotation = -6 }).Completed:Wait()
		tween(bouton, 0.2, { Rotation = 0 }, Enum.EasingStyle.Back)
	end)
end

boutonTeleport("🥚", "Boutique", Color3.fromRGB(240, 90, 90), function()
	local stand = workspace:FindFirstChild("BoutiqueOeufs")
	return stand and stand:FindFirstChild("Arrivee")
end)
boutonTeleport("🏠", "Ma base", Color3.fromRGB(80, 170, 240), function()
	local nomBase = joueur:GetAttribute("Base")
	local carte = workspace:FindFirstChild("Carte")
	local base = nomBase and carte and carte:FindFirstChild(nomBase)
	return base and base:FindFirstChild("Arrivee")
end)
