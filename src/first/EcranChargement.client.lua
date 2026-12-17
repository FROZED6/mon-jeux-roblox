-- Écran de chargement « Frozed Entertainment » : il s'affiche dès l'entrée dans le jeu
-- (ReplicatedFirst), pendant que la carte et les modèles se chargent, puis disparaît en fondu.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ContentProvider = game:GetService("ContentProvider")

local STUDIO = "FROZED"
local SOUS_TITRE = "ENTERTAINMENT"
local DUREE_MIN = 4 -- secondes, même si tout est déjà chargé
local DUREE_MAX = 45 -- on n'attend jamais plus longtemps
local SEUIL_CARTE = 0.9 -- part de la carte qui doit être chargée avant de pouvoir bouger

local GLACE = Color3.fromRGB(150, 225, 255)
local GLACE_CLAIRE = Color3.fromRGB(225, 248, 255)
local NUIT = Color3.fromRGB(8, 14, 32)
local NUIT2 = Color3.fromRGB(18, 38, 78)

local joueur = Players.LocalPlayer
local ecran = Instance.new("ScreenGui")
ecran.Name = "EcranChargement"
ecran.IgnoreGuiInset = true
ecran.ResetOnSpawn = false
ecran.DisplayOrder = 1000
ecran.Parent = joueur:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()

local function cadre(props, parent)
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	for k, v in props do
		(f :: any)[k] = v
	end
	f.Parent = parent
	return f
end

local function texte(props, parent)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.BorderSizePixel = 0
	for k, v in props do
		(t :: any)[k] = v
	end
	t.Parent = parent
	return t
end

-- fond : nuit bleutée en dégradé, avec une lueur au centre
local fond = cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1) }, ecran)
local degrade = Instance.new("UIGradient")
degrade.Color = ColorSequence.new(NUIT2, NUIT)
degrade.Rotation = 90
degrade.Parent = fond
local lueur = cadre({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.9, 0.9),
	BackgroundColor3 = GLACE, BackgroundTransparency = 0.82 }, fond)
Instance.new("UIAspectRatioConstraint", lueur)
Instance.new("UICorner", lueur).CornerRadius = UDim.new(1, 0)
local degradeLueur = Instance.new("UIGradient")
degradeLueur.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.6, 0.85), NumberSequenceKeypoint.new(1, 1) })
degradeLueur.Parent = lueur
-- (le dégradé radial n'existe pas : on empile quelques cercles de plus en plus petits)
for i = 1, 3 do
	local c = cadre({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1 - i * 0.22, 1 - i * 0.22),
		BackgroundColor3 = GLACE, BackgroundTransparency = 0.9 }, lueur)
	Instance.new("UICorner", c).CornerRadius = UDim.new(1, 0)
end

-- neige qui tombe doucement
local flocons = {}
local hasard = Random.new()
for i = 1, 70 do
	local taille = hasard:NextNumber(2, 6)
	local f = cadre({ Size = UDim2.fromOffset(taille, taille), BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = hasard:NextNumber(0.2, 0.7), Position = UDim2.fromScale(hasard:NextNumber(), hasard:NextNumber()) }, fond)
	Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
	flocons[i] = { f = f, x = hasard:NextNumber(), y = hasard:NextNumber(), v = hasard:NextNumber(0.03, 0.09) * (taille / 4),
		balance = hasard:NextNumber(0, math.pi * 2) }
end

-- logo : un flocon de glace dessiné (six branches avec leurs petites pointes)
local logo = cadre({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromScale(0.16, 0.16),
	BackgroundTransparency = 1 }, fond)
Instance.new("UIAspectRatioConstraint", logo)
local echelleLogo = Instance.new("UIScale")
echelleLogo.Scale = 0.6
echelleLogo.Parent = logo
local function trait(parent, longueur, epaisseur, angle, centreX, centreY)
	local t = cadre({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(centreX, centreY), Size = UDim2.fromScale(longueur, epaisseur),
		Rotation = angle, BackgroundColor3 = Color3.new(1, 1, 1) }, parent)
	Instance.new("UICorner", t).CornerRadius = UDim.new(1, 0)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(GLACE_CLAIRE, GLACE)
	g.Parent = t
	return t
end
for k = 0, 5 do
	local a = k * 60
	local r = math.rad(a)
	-- branche principale
	trait(logo, 0.5, 0.075, a, 0.5 + math.cos(r) * 0.25, 0.5 + math.sin(r) * 0.25)
	-- deux paires de petites pointes en V sur chaque branche
	for _, distance in { 0.24, 0.36 } do
		local cx, cy = 0.5 + math.cos(r) * distance, 0.5 + math.sin(r) * distance
		local longueur = distance == 0.24 and 0.17 or 0.12
		for _, sens in { -1, 1 } do
			local b = r + sens * math.rad(45)
			trait(logo, longueur, 0.055, math.deg(b), cx + math.cos(b) * longueur / 2, cy + math.sin(b) * longueur / 2)
		end
	end
end
local coeur = cadre({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.16, 0.16),
	BackgroundColor3 = Color3.new(1, 1, 1), Rotation = 45 }, logo)
Instance.new("UICorner", coeur).CornerRadius = UDim.new(0.25, 0)

-- nom du studio, avec un reflet qui passe sur les lettres
local titre = texte({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.13),
	Text = STUDIO, Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), TextTransparency = 1 }, fond)
local contour = Instance.new("UIStroke")
contour.Color = Color3.fromRGB(30, 80, 150)
contour.Thickness = 3
contour.Transparency = 1
contour.Parent = titre
local reflet = Instance.new("UIGradient")
reflet.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, GLACE),
	ColorSequenceKeypoint.new(0.42, GLACE),
	ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)),
	ColorSequenceKeypoint.new(0.58, GLACE),
	ColorSequenceKeypoint.new(1, GLACE),
})
reflet.Offset = Vector2.new(-1, 0)
reflet.Rotation = 20
reflet.Parent = titre
local sousTitre = texte({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.635), Size = UDim2.fromScale(0.6, 0.04),
	Text = SOUS_TITRE, Font = Enum.Font.GothamBold, TextScaled = true, TextColor3 = GLACE_CLAIRE, TextTransparency = 1 }, fond)
-- lettres espacées à la main (le texte n'a pas d'espacement réglable)
sousTitre.Text = table.concat(string.split(SOUS_TITRE, ""), "  ")
local ligne = cadre({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.625), Size = UDim2.new(0, 0, 0, 2),
	BackgroundColor3 = GLACE }, fond)

-- barre de chargement en bas
local zoneBarre = cadre({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -60), Size = UDim2.new(0.36, 0, 0, 10),
	BackgroundColor3 = Color3.fromRGB(30, 50, 90), BackgroundTransparency = 1 }, fond)
Instance.new("UICorner", zoneBarre).CornerRadius = UDim.new(1, 0)
local barre = cadre({ Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1 }, zoneBarre)
Instance.new("UICorner", barre).CornerRadius = UDim.new(1, 0)
local degradeBarre = Instance.new("UIGradient")
degradeBarre.Color = ColorSequence.new(GLACE, GLACE_CLAIRE)
degradeBarre.Parent = barre
local etat = texte({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -78), Size = UDim2.new(0.5, 0, 0, 20),
	Text = "Chargement", Font = Enum.Font.GothamMedium, TextScaled = true, TextColor3 = GLACE_CLAIRE, TextTransparency = 1 }, fond)

-- animation d'entrée
local function tween(objet, duree, props, style)
	local t = TweenService:Create(objet, TweenInfo.new(duree, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props)
	t:Play()
	return t
end
tween(echelleLogo, 1.1, { Scale = 1 }, Enum.EasingStyle.Back)
task.delay(0.35, function()
	tween(titre, 0.8, { TextTransparency = 0, Position = UDim2.fromScale(0.5, 0.49) })
	tween(contour, 0.8, { Transparency = 0 })
end)
task.delay(0.7, function()
	tween(ligne, 0.9, { Size = UDim2.new(0.3, 0, 0, 2) })
	tween(sousTitre, 0.9, { TextTransparency = 0.05 })
end)
task.delay(1, function()
	tween(zoneBarre, 0.5, { BackgroundTransparency = 0.2 })
	tween(barre, 0.5, { BackgroundTransparency = 0 })
	tween(etat, 0.5, { TextTransparency = 0.25 })
end)

-- boucle : neige, flocon qui tourne doucement, reflet, barre qui suit le vrai chargement
local debut = os.clock()
local progression = 0
local fini = false
local avanceCarte = 0 -- part de la carte déjà arrivée (0 à 1)
local connexion = RunService.RenderStepped:Connect(function(dt)
	local t = os.clock() - debut
	for _, f in flocons do
		f.y += f.v * dt
		if f.y > 1.05 then
			f.y = -0.05
			f.x = hasard:NextNumber()
		end
		f.f.Position = UDim2.fromScale(f.x + math.sin(t * 0.8 + f.balance) * 0.01, f.y)
	end
	logo.Rotation = t * 12
	reflet.Offset = Vector2.new(((t * 0.45) % 1.6) * 2 - 1.6, 0)
	-- avance : ce qui reste à télécharger, et un minimum de temps pour voir le logo
	local file = ContentProvider.RequestQueueSize
	local voulu = math.min(t / DUREE_MIN, 1, 0.15 + avanceCarte * 0.85) * (game:IsLoaded() and 1 or 0.85) * (file > 0 and 0.97 or 1)
	if fini then
		voulu = 1
	end
	progression += (math.max(progression, voulu) - progression) * math.min(1, dt * 4)
	barre.Size = UDim2.fromScale(progression, 1)
	local points = string.rep(".", math.floor(t * 2) % 4)
	etat.Text = (progression >= 0.99 and "Prêt" or "Chargement") .. (progression >= 0.99 and "" or points)
end)

-- attendre que le jeu soit chargé (sans jamais bloquer le joueur trop longtemps)
-- et que la carte soit arrivée à au moins 90 % : jusque-là, le personnage ne peut pas bouger
local function bloquer(perso)
	local racine = perso:WaitForChild("HumanoidRootPart", 10)
	if racine and not fini then
		racine.Anchored = true
	end
end
local lienPerso = joueur.CharacterAdded:Connect(bloquer)
if joueur.Character then
	task.spawn(bloquer, joueur.Character)
end
if not game:IsLoaded() then
	local attente = os.clock()
	repeat
		task.wait(0.1)
	until game:IsLoaded() or os.clock() - attente > DUREE_MAX
end
local attente = os.clock()
while ContentProvider.RequestQueueSize > 0 and os.clock() - attente < 8 do
	task.wait(0.1)
end
-- la carte : le serveur dit combien elle a de pièces ; on attend d'en avoir 90 % (ou, avec le streaming, la zone autour de soi)
local carte = workspace:WaitForChild("Carte", DUREE_MAX)
while carte and os.clock() - debut < DUREE_MAX do
	local total = carte:GetAttribute("PartiesCarte")
	if total and total > 0 then
		if workspace.StreamingEnabled then
			local perso = joueur.Character
			local racine = perso and perso:FindFirstChild("HumanoidRootPart")
			if racine then
				pcall(function()
					joueur:RequestStreamAroundAsync(racine.Position, 8)
				end)
			end
			avanceCarte = 1
			break
		end
		local recu = 0
		for _, d in carte:GetDescendants() do
			if d:IsA("BasePart") then
				recu += 1
			end
		end
		avanceCarte = math.min(1, recu / (total * SEUIL_CARTE))
		if avanceCarte >= 1 then
			break
		end
	end
	task.wait(0.4)
end
avanceCarte = 1
while os.clock() - debut < DUREE_MIN do
	task.wait(0.05)
end
fini = true
lienPerso:Disconnect()
local persoFin = joueur.Character
local racineFin = persoFin and persoFin:FindFirstChild("HumanoidRootPart")
if racineFin then
	racineFin.Anchored = false
end
task.wait(0.6)

-- sortie : tout s'efface, le logo grossit un peu
tween(echelleLogo, 0.7, { Scale = 1.25 })
for _, d in fond:GetDescendants() do
	if d:IsA("TextLabel") then
		tween(d, 0.6, { TextTransparency = 1 })
	elseif d:IsA("Frame") then
		tween(d, 0.6, { BackgroundTransparency = 1 })
	elseif d:IsA("UIStroke") then
		tween(d, 0.6, { Transparency = 1 })
	end
end
tween(fond, 0.9, { BackgroundTransparency = 1 }).Completed:Wait()
connexion:Disconnect()
ecran:Destroy()
