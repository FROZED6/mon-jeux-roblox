-- Écran de chargement « Frozed Entertainment » : il s'affiche dès l'entrée dans le jeu
-- (ReplicatedFirst), pendant que la carte et les modèles se chargent, puis disparaît en fondu.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ContentProvider = game:GetService("ContentProvider")

local STUDIO = "FROZED"
local SOUS_TITRE = "ENTERTAINMENT"
local DUREE_MIN = 7 -- secondes, même si tout est déjà chargé (on peut PASSER)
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

-- Au centre de l'écran : FROZED en grand, la ligne, ENTERTAINMENT. Plus de flocon dessiné.
local bloc = cadre({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.44), Size = UDim2.fromScale(0.8, 0.3),
	BackgroundTransparency = 1 }, fond)
local echelleBloc = Instance.new("UIScale")
echelleBloc.Scale = 0.85
echelleBloc.Parent = bloc
local titre = texte({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.08), Size = UDim2.fromScale(1, 0.58),
	Text = STUDIO, Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), TextTransparency = 1 }, bloc)
local contour = Instance.new("UIStroke")
contour.Color = Color3.fromRGB(30, 80, 150)
contour.Thickness = 4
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
local ligne = cadre({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.72), Size = UDim2.new(0, 0, 0, 3),
	BackgroundColor3 = GLACE }, bloc)
Instance.new("UICorner", ligne).CornerRadius = UDim.new(1, 0)
local sousTitre = texte({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.78), Size = UDim2.fromScale(0.7, 0.16),
	Text = SOUS_TITRE, Font = Enum.Font.GothamBold, TextScaled = true, TextColor3 = GLACE_CLAIRE, TextTransparency = 1 }, bloc)
-- lettres espacées à la main (le texte n'a pas d'espacement réglable)
sousTitre.Text = table.concat(string.split(SOUS_TITRE, ""), "  ")

-- vraie barre de chargement : large, avec le pourcentage et ce qui se charge
local zoneBarre = cadre({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -70), Size = UDim2.new(0.46, 0, 0, 22),
	BackgroundColor3 = Color3.fromRGB(20, 36, 70), BackgroundTransparency = 1 }, fond)
Instance.new("UICorner", zoneBarre).CornerRadius = UDim.new(1, 0)
local bordBarre = Instance.new("UIStroke")
bordBarre.Color = GLACE
bordBarre.Thickness = 2
bordBarre.Transparency = 1
bordBarre.Parent = zoneBarre
local barre = cadre({ Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1 }, zoneBarre)
Instance.new("UICorner", barre).CornerRadius = UDim.new(1, 0)
local degradeBarre = Instance.new("UIGradient")
degradeBarre.Color = ColorSequence.new(GLACE, GLACE_CLAIRE)
degradeBarre.Parent = barre
-- petit reflet qui glisse sur la barre
local brillance = cadre({ Size = UDim2.fromScale(0.25, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1 }, barre)
Instance.new("UICorner", brillance).CornerRadius = UDim.new(1, 0)
local degradeBrillance = Instance.new("UIGradient")
degradeBrillance.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 1) })
degradeBrillance.Parent = brillance
local pourcent = texte({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 16),
	Text = "0 %", Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), TextTransparency = 1, ZIndex = 3 }, zoneBarre)
local contourPourcent = Instance.new("UIStroke")
contourPourcent.Color = Color3.fromRGB(20, 50, 100)
contourPourcent.Thickness = 2
contourPourcent.Transparency = 1
contourPourcent.Parent = pourcent
local etat = texte({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -100), Size = UDim2.new(0.5, 0, 0, 20),
	Text = "Chargement", Font = Enum.Font.GothamMedium, TextScaled = true, TextColor3 = GLACE_CLAIRE, TextTransparency = 1 }, fond)
local astuce = texte({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -30), Size = UDim2.new(0.6, 0, 0, 18),
	Text = "", Font = Enum.Font.Gotham, TextScaled = true, TextColor3 = Color3.fromRGB(170, 200, 235), TextTransparency = 1 }, fond)
local ASTUCES = {
	"Astuce : tes pets creusent dans l'enclos et remplissent la machine à pierres.",
	"Astuce : plus un pet est rare, plus il remplit vite la machine.",
	"Astuce : achète des piliers pour exposer plus d'objets.",
	"Astuce : le boss arrive toutes les 30 minutes au centre de la carte.",
	"Astuce : saute pour éviter l'onde de choc du boss !",
}

-- bouton PASSER (en bas à droite), après quelques secondes
local passer = Instance.new("TextButton")
passer.AnchorPoint = Vector2.new(1, 1)
passer.Position = UDim2.new(1, -30, 1, -30)
passer.Size = UDim2.fromOffset(150, 46)
passer.BackgroundColor3 = Color3.fromRGB(235, 245, 255)
passer.BackgroundTransparency = 1
passer.AutoButtonColor = true
passer.Font = Enum.Font.FredokaOne
passer.Text = "PASSER  >>"
passer.TextSize = 22
passer.TextColor3 = Color3.fromRGB(25, 60, 120)
passer.TextTransparency = 1
passer.Visible = false
passer.Parent = fond
Instance.new("UICorner", passer).CornerRadius = UDim.new(1, 0)
local bordPasser = Instance.new("UIStroke")
bordPasser.Color = GLACE
bordPasser.Thickness = 2
bordPasser.Transparency = 1
bordPasser.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
bordPasser.Parent = passer
local passe = false
passer.Activated:Connect(function()
	passe = true
end)

-- animation d'entrée
local function tween(objet, duree, props, style)
	local t = TweenService:Create(objet, TweenInfo.new(duree, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props)
	t:Play()
	return t
end
tween(echelleBloc, 1.1, { Scale = 1 }, Enum.EasingStyle.Back)
task.delay(0.2, function()
	tween(titre, 0.8, { TextTransparency = 0, Position = UDim2.fromScale(0.5, 0) })
	tween(contour, 0.8, { Transparency = 0 })
end)
task.delay(0.6, function()
	tween(ligne, 0.9, { Size = UDim2.new(0.42, 0, 0, 3) })
	tween(sousTitre, 0.9, { TextTransparency = 0.05 })
end)
task.delay(1, function()
	tween(zoneBarre, 0.5, { BackgroundTransparency = 0.15 })
	tween(bordBarre, 0.5, { Transparency = 0.3 })
	tween(barre, 0.5, { BackgroundTransparency = 0 })
	tween(brillance, 0.5, { BackgroundTransparency = 0 })
	tween(pourcent, 0.5, { TextTransparency = 0 })
	tween(contourPourcent, 0.5, { Transparency = 0 })
	tween(etat, 0.5, { TextTransparency = 0.2 })
	tween(astuce, 0.5, { TextTransparency = 0.3 })
end)
task.delay(3, function()
	passer.Visible = true
	tween(passer, 0.4, { BackgroundTransparency = 0.1, TextTransparency = 0 })
	tween(bordPasser, 0.4, { Transparency = 0 })
end)

-- boucle : neige, reflet, barre qui suit le VRAI chargement (jeu, fichiers, puis pièces de la carte)
local debut = os.clock()
local progression = 0
local fini = false
local avanceCarte = 0 -- part de la carte déjà arrivée (0 à 1)
local fileDepart = math.max(1, ContentProvider.RequestQueueSize)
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
	reflet.Offset = Vector2.new(((t * 0.45) % 1.6) * 2 - 1.6, 0)
	brillance.Position = UDim2.fromScale(((t * 0.6) % 1.4) - 0.3, 0)
	-- vraie avance : 20 % quand le jeu est chargé, 20 % pour les fichiers (sons, images), 60 % pour la carte
	local file = ContentProvider.RequestQueueSize
	fileDepart = math.max(fileDepart, file)
	local partJeu = game:IsLoaded() and 0.2 or 0.1
	local partFichiers = 0.2 * (1 - file / fileDepart)
	local partCarte = 0.6 * avanceCarte
	local voulu = math.min(partJeu + partFichiers + partCarte, t / DUREE_MIN)
	if fini then
		voulu = 1
	end
	progression += (math.max(progression, voulu) - progression) * math.min(1, dt * 3)
	barre.Size = UDim2.fromScale(math.max(progression, 0.04), 1)
	pourcent.Text = math.floor(progression * 100 + 0.5) .. " %"
	local points = string.rep(".", math.floor(t * 2) % 4)
	if progression >= 0.99 then
		etat.Text = "Prêt !"
	elseif not game:IsLoaded() then
		etat.Text = "Connexion au jeu" .. points
	elseif avanceCarte < 0.05 and file > 0 then
		etat.Text = "Chargement des sons et des images" .. points
	else
		etat.Text = "Chargement de la carte" .. points
	end
	astuce.Text = ASTUCES[math.floor(t / 4) % #ASTUCES + 1]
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
	until game:IsLoaded() or os.clock() - attente > DUREE_MAX or passe
end
local attente = os.clock()
while ContentProvider.RequestQueueSize > 0 and os.clock() - attente < 8 and not passe do
	task.wait(0.1)
end
-- la carte : le serveur dit combien elle a de pièces ; on attend d'en avoir 90 % (ou, avec le streaming, la zone autour de soi)
local carte = workspace:WaitForChild("Carte", DUREE_MAX)
while carte and os.clock() - debut < DUREE_MAX and not passe do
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
-- (on ne compte pas les pièces si on a passé : la barre file à 100 %)
while os.clock() - debut < DUREE_MIN and not passe do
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

-- sortie : tout s'efface, le titre grossit un peu
tween(echelleBloc, 0.7, { Scale = 1.15 })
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
