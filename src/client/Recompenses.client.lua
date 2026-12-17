-- Fenêtre du cadeau quotidien, messages de gains et compte à rebours de la roulette.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Sons = require(Shared:WaitForChild("Sons"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local joueur = Players.LocalPlayer
local POLICE = Enum.Font.FredokaOne

local ecran = Instance.new("ScreenGui")
ecran.Name = "EcranCadeaux"
ecran.ResetOnSpawn = false
ecran.IgnoreGuiInset = true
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
	local t = texte(ecran, message, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.72),
		Size = UDim2.fromScale(0.55, 0.055),
		TextColor3 = refus and Color3.fromRGB(255, 200, 120) or Color3.fromRGB(150, 255, 140),
		ZIndex = 50,
	})
	local echelle = ui("UIScale", t, { Scale = 0.5 })
	tween(echelle, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(3, function()
		tween(t, 0.4, { TextTransparency = 1 })
		Debris:AddItem(t, 0.5)
	end)
end)

-- ===== Fenêtre du cadeau quotidien =====
local fenetre = ui("Frame", ecran, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.62, 0.5),
	BackgroundColor3 = Color3.fromRGB(34, 26, 48),
	Visible = false,
})
ui("UIAspectRatioConstraint", fenetre, { AspectRatio = 2.1 })
ui("UICorner", fenetre, { CornerRadius = UDim.new(0.06, 0) })
ui("UIStroke", fenetre, { Color = Color3.fromRGB(240, 90, 110), Thickness = 4 })
local echelleFenetre = ui("UIScale", fenetre, { Scale = 1 })
texte(fenetre, "🎁 CADEAU DU JOUR", { Position = UDim2.fromScale(0.05, 0.04), Size = UDim2.fromScale(0.9, 0.13), TextColor3 = Color3.fromRGB(255, 200, 210) })
local sousTitre = texte(fenetre, "Reviens chaque jour pour des cadeaux de plus en plus gros !", {
	Position = UDim2.fromScale(0.1, 0.18), Size = UDim2.fromScale(0.8, 0.07), TextColor3 = Color3.fromRGB(220, 210, 230) })
local fermer = ui("TextButton", fenetre, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.97, 0.05), Size = UDim2.fromScale(0.07, 0.15),
	BackgroundColor3 = Color3.fromRGB(220, 60, 60), Text = "X", Font = POLICE, TextScaled = true, TextColor3 = Color3.new(1, 1, 1) })
ui("UIAspectRatioConstraint", fermer, { AspectRatio = 1 })
ui("UICorner", fermer, { CornerRadius = UDim.new(1, 0) })

local rangee = ui("Frame", fenetre, { Position = UDim2.fromScale(0.03, 0.3), Size = UDim2.fromScale(0.94, 0.42), BackgroundTransparency = 1 })
ui("UIListLayout", rangee, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
	Padding = UDim.new(0.012, 0), SortOrder = Enum.SortOrder.LayoutOrder })

local cases = {}
for jour, cadeau in Config.CADEAUX do
	local case = ui("Frame", rangee, { LayoutOrder = jour, Size = UDim2.fromScale(0.13, 1), BackgroundColor3 = Color3.fromRGB(52, 42, 72) })
	ui("UICorner", case, { CornerRadius = UDim.new(0.14, 0) })
	local trait = ui("UIStroke", case, { Color = Color3.fromRGB(90, 80, 110), Thickness = 2.5 })
	texte(case, "Jour " .. jour, { Position = UDim2.fromScale(0.05, 0.04), Size = UDim2.fromScale(0.9, 0.18), TextColor3 = Color3.fromRGB(230, 220, 240) })
	local couleur = cadeau.geode and Config.OEUFS[cadeau.geode].couleur or Color3.fromRGB(255, 210, 70)
	local icone = ui("Frame", case, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.55, 0.55),
		BackgroundColor3 = couleur })
	ui("UIAspectRatioConstraint", icone, { AspectRatio = 1 })
	ui("UICorner", icone, { CornerRadius = UDim.new(cadeau.geode and 0.3 or 1, 0) })
	ui("UIStroke", icone, { Color = couleur:Lerp(Color3.new(0, 0, 0), 0.5), Thickness = 3 })
	texte(icone, cadeau.geode and "💎" or "$", { Size = UDim2.fromScale(1, 1) })
	local description = {}
	if cadeau.argent then
		table.insert(description, cadeau.argent .. " $")
	end
	if cadeau.geode then
		table.insert(description, (string.gsub(Config.OEUFS[cadeau.geode].nom, "Géode d[e']%s?", "")))
	end
	texte(case, table.concat(description, " + "), { Position = UDim2.fromScale(0.05, 0.76), Size = UDim2.fromScale(0.9, 0.2), TextColor3 = couleur })
	local coche = texte(case, "✔", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.8, 0.6),
		TextColor3 = Color3.fromRGB(120, 255, 120), Visible = false, ZIndex = 3 })
	cases[jour] = { case = case, trait = trait, coche = coche }
end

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
		c.case.BackgroundColor3 = fait and Color3.fromRGB(40, 70, 50) or Color3.fromRGB(52, 42, 72)
		local suivant = pret and jour == jourActuel
		c.trait.Color = suivant and Color3.fromRGB(255, 220, 90) or Color3.fromRGB(90, 80, 110)
		c.trait.Thickness = suivant and 4 or 2.5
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
			t.Text = "🎡 Tour gratuit prêt !"
			t.TextColor3 = Color3.fromRGB(150, 255, 140)
		else
			t.Text = "Prochain tour : " .. duree(reste)
			t.TextColor3 = Color3.fromRGB(255, 220, 150)
		end
		task.wait(1)
	end
end)
