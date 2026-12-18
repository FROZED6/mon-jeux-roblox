-- Écran de chargement « Frozed Entertainment » : il s'affiche dès l'entrée dans le jeu
-- (ReplicatedFirst), pendant que la carte et les modèles se chargent, puis disparaît en fondu.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ContentProvider = game:GetService("ContentProvider")

local STUDIO = "FROZED"
local SOUS_TITRE = "ENTERTAINMENT"
local DUREE_MIN = 3 -- secondes au minimum (le temps de l'animation du logo)
local DUREE_MAX = 90 -- on n'attend jamais plus longtemps
local SEUIL_CARTE = 0.9 -- part de la carte qui doit être chargée avant de pouvoir bouger

local GLACE = Color3.fromRGB(150, 225, 255)
local GLACE_CLAIRE = Color3.fromRGB(225, 248, 255)
local NUIT = Color3.fromRGB(8, 14, 32)
local NUIT2 = Color3.fromRGB(18, 38, 78)

local joueur = Players.LocalPlayer
local ecran = Instance.new("ScreenGui")
ecran.Name = "EcranChargement"
ecran.IgnoreGuiInset = true
ecran.ScreenInsets = Enum.ScreenInsets.None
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
-- la lueur est centrée pile sur le flocon (mêmes coordonnées), des cercles concentriques, sans dégradé de côté
local CENTRE_FLOCON = 0.37
local lueur = cadre({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, CENTRE_FLOCON), Size = UDim2.fromScale(0.62, 0.62),
	BackgroundColor3 = GLACE, BackgroundTransparency = 0.93 }, fond)
Instance.new("UIAspectRatioConstraint", lueur)
Instance.new("UICorner", lueur).CornerRadius = UDim.new(1, 0)
-- (le dégradé radial n'existe pas : on empile quelques cercles de plus en plus petits)
for i = 1, 4 do
	local c = cadre({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1 - i * 0.19, 1 - i * 0.19),
		BackgroundColor3 = GLACE, BackgroundTransparency = 0.92 }, lueur)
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

-- le flocon de glace qui tourne (six branches avec leurs pointes, un cœur en cristal, un halo qui respire)
local logo = cadre({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, CENTRE_FLOCON), Size = UDim2.fromScale(0.3, 0.3),
	BackgroundTransparency = 1 }, fond)
local formeLogo = Instance.new("UIAspectRatioConstraint")
formeLogo.DominantAxis = Enum.DominantAxis.Height
formeLogo.Parent = logo
local echelleLogo = Instance.new("UIScale")
echelleLogo.Scale = 0.4
echelleLogo.Parent = logo
local halo = cadre({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.5, 1.5),
	BackgroundColor3 = GLACE, BackgroundTransparency = 0.55 }, logo)
Instance.new("UICorner", halo).CornerRadius = UDim.new(1, 0)
-- halo rond : petits cercles empilés au même centre (plus clair au milieu), au lieu d'une bande de dégradé
for i = 1, 3 do
	local c = cadre({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1 - i * 0.2, 1 - i * 0.2),
		BackgroundColor3 = GLACE, BackgroundTransparency = 0.8 }, halo)
	Instance.new("UICorner", c).CornerRadius = UDim.new(1, 0)
end
local anneau = cadre({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.12, 1.12),
	BackgroundTransparency = 1 }, logo)
Instance.new("UICorner", anneau).CornerRadius = UDim.new(1, 0)
local traitAnneau = Instance.new("UIStroke")
traitAnneau.Color = GLACE
traitAnneau.Thickness = 2
traitAnneau.Transparency = 0.5
traitAnneau.Parent = anneau
local flocon = cadre({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1 }, logo)
local function trait(parent, longueur, epaisseur, angle, centreX, centreY)
	local t = cadre({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(centreX, centreY), Size = UDim2.fromScale(longueur, epaisseur),
		Rotation = angle, BackgroundColor3 = Color3.new(1, 1, 1) }, parent)
	Instance.new("UICorner", t).CornerRadius = UDim.new(1, 0)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(Color3.new(1, 1, 1), GLACE)
	g.Parent = t
	local bord = Instance.new("UIStroke")
	bord.Color = Color3.fromRGB(60, 140, 210)
	bord.Thickness = 1.5
	bord.Transparency = 0.3
	bord.Parent = t
	return t
end
for k = 0, 5 do
	local a = k * 60
	local r = math.rad(a)
	trait(flocon, 0.5, 0.075, a, 0.5 + math.cos(r) * 0.25, 0.5 + math.sin(r) * 0.25)
	for _, distance in { 0.24, 0.36 } do
		local cx, cy = 0.5 + math.cos(r) * distance, 0.5 + math.sin(r) * distance
		local longueur = distance == 0.24 and 0.17 or 0.12
		for _, sens in { -1, 1 } do
			local b = r + sens * math.rad(45)
			trait(flocon, longueur, 0.055, math.deg(b), cx + math.cos(b) * longueur / 2, cy + math.sin(b) * longueur / 2)
		end
	end
	-- petit cristal au bout de chaque branche
	local bout = cadre({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + math.cos(r) * 0.5, 0.5 + math.sin(r) * 0.5),
		Size = UDim2.fromScale(0.07, 0.07), Rotation = 45, BackgroundColor3 = Color3.new(1, 1, 1) }, flocon)
	Instance.new("UICorner", bout).CornerRadius = UDim.new(0.3, 0)
end
local coeur = cadre({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.18, 0.18),
	BackgroundColor3 = Color3.new(1, 1, 1), Rotation = 45 }, flocon)
Instance.new("UICorner", coeur).CornerRadius = UDim.new(0.25, 0)
local degradeCoeur = Instance.new("UIGradient")
degradeCoeur.Color = ColorSequence.new(Color3.new(1, 1, 1), GLACE)
degradeCoeur.Rotation = 45
degradeCoeur.Parent = coeur
local bordCoeur = Instance.new("UIStroke")
bordCoeur.Color = Color3.fromRGB(60, 140, 210)
bordCoeur.Thickness = 2
bordCoeur.Parent = coeur

-- sous le flocon : FROZED en grand, la ligne, ENTERTAINMENT
local bloc = cadre({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.7), Size = UDim2.fromScale(0.7, 0.22),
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

-- animation d'entrée
local function tween(objet, duree, props, style)
	local t = TweenService:Create(objet, TweenInfo.new(duree, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props)
	t:Play()
	return t
end
tween(echelleBloc, 1.1, { Scale = 1 }, Enum.EasingStyle.Back)
tween(echelleLogo, 1.2, { Scale = 1 }, Enum.EasingStyle.Back)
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
local passe = false -- (plus de bouton : l'écran s'en va tout seul)

-- boucle : neige, reflet, barre qui suit le VRAI chargement (jeu, fichiers, puis pièces de la carte)
local debut = os.clock()
local progression = 0
local fini = false
local avanceCarte = 0 -- part de la carte déjà arrivée (0 à 1)
local avanceDecor = 0 -- part du décor (forêt, falaises, fleurs...) arrivée, et les images/modèles affichés
local prechargesFaits, prechargesTotal = 0, 0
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
	-- le flocon tourne doucement et respire, le halo pulse, l'anneau grandit et s'efface en boucle
	flocon.Rotation = t * 14
	local souffle = 1 + math.sin(t * 2) * 0.03
	flocon.Size = UDim2.fromScale(souffle, souffle)
	halo.BackgroundTransparency = 0.78 + math.sin(t * 2) * 0.06
	local onde = (t * 0.5) % 1
	anneau.Size = UDim2.fromScale(1.05 + onde * 0.5, 1.05 + onde * 0.5)
	traitAnneau.Transparency = 0.35 + onde * 0.65
	reflet.Offset = Vector2.new(((t * 0.45) % 1.6) * 2 - 1.6, 0)
	brillance.Position = UDim2.fromScale(((t * 0.6) % 1.4) - 0.3, 0)
	-- vraie avance, jusqu'à 90 % : le jeu (15 %), les modèles et sons préchargés (35 %), la carte (40 %).
	-- Quand on juge que c'est assez chargé (90 %), la barre file à 100 % et l'écran s'en va tout seul.
	local file = ContentProvider.RequestQueueSize
	fileDepart = math.max(fileDepart, file)
	local partJeu = game:IsLoaded() and 0.15 or 0.07
	local partFichiers = 0.3 * (prechargesTotal > 0 and prechargesFaits / prechargesTotal or 0)
	local partCarte = 0.2 * avanceCarte + 0.25 * avanceDecor
	local voulu = math.min(partJeu + partFichiers + partCarte, 0.9)
	if fini then
		voulu = 1
	end
	progression += (math.max(progression, voulu) - progression) * math.min(1, dt * (fini and 5 or 3))
	barre.Size = UDim2.fromScale(math.max(progression, 0.04), 1)
	pourcent.Text = math.floor(progression * 100 + 0.5) .. " %"
	local points = string.rep(".", math.floor(t * 2) % 4)
	if fini then
		etat.Text = "C'est parti !"
	elseif not game:IsLoaded() then
		etat.Text = "Connexion au jeu" .. points
	elseif prechargesTotal == 0 or prechargesFaits < prechargesTotal then
		etat.Text = "Chargement des modèles et des sons" .. points
	elseif avanceCarte < 1 then
		etat.Text = "Chargement de la carte" .. points
	else
		etat.Text = "Chargement du décor" .. points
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
-- l'essentiel : les modèles et les sons du jeu (pets, œufs, objets, effets, sons, pierres, billets, armes, auras)
-- préchargés avec ContentProvider:PreloadAsync, dossier par dossier (la barre avance à chaque dossier)
do
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local NOMS = { "Sons3D", "ModelesPets3D", "ModelesOeufs3D", "ModelesObjets3D", "Effets3D", "Minerais", "LiasseCash", "ApercuArmes", "AurasPack",
		"ModelesCoffres", "ModelesBoss3D" }
	local liste = {}
	for _, nom in NOMS do
		local dossier = ReplicatedStorage:FindFirstChild(nom) or (nom == "Sons3D" and ReplicatedStorage:WaitForChild(nom, 3))
		if dossier then
			table.insert(liste, dossier)
		end
	end
	prechargesTotal = #liste + 1
	for _, dossier in liste do
		if passe or os.clock() - debut > DUREE_MAX then
			break
		end
		pcall(function()
			ContentProvider:PreloadAsync({ dossier })
		end)
		prechargesFaits += 1
	end
	-- le reste de la file (images de l'interface...), sans attendre trop longtemps
	local attente = os.clock()
	while ContentProvider.RequestQueueSize > 0 and os.clock() - attente < 6 and not passe do
		task.wait(0.1)
	end
	prechargesFaits = prechargesTotal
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
-- le décor : le serveur dit quand il a fini de tout construire (forêt, falaises, fleurs) et combien de pièces
-- il y a ; on attend d'en avoir reçu presque toutes, puis que les modèles et les images aient fini d'arriver
-- (la file de téléchargement reste vide un moment)
do
	while not workspace:GetAttribute("MondeComplet") and os.clock() - debut < DUREE_MAX and not passe do
		avanceDecor = math.min(avanceDecor + 0.004, 0.4)
		task.wait(0.2)
	end
	local total = workspace:GetAttribute("PiecesMonde") or 0
	while total > 0 and os.clock() - debut < DUREE_MAX and not passe do
		local recu = 0
		for _, d in workspace:GetDescendants() do
			if d:IsA("BasePart") then
				recu += 1
			end
		end
		local part = math.min(1, recu / (total * (workspace.StreamingEnabled and 0.6 or 0.95)))
		avanceDecor = math.max(avanceDecor, 0.4 + 0.4 * part)
		if part >= 1 then
			break
		end
		task.wait(0.5)
	end
	avanceDecor = math.max(avanceDecor, 0.8)
	local calme = 0
	while calme < 1.5 and os.clock() - debut < DUREE_MAX and not passe do
		if ContentProvider.RequestQueueSize == 0 then
			calme += 0.1
		else
			calme = 0
		end
		avanceDecor = math.min(1, math.max(avanceDecor, 0.8 + calme / 1.5 * 0.2))
		task.wait(0.1)
	end
	avanceDecor = 1
end
-- tout l'essentiel est là (90 %) : la barre file à 100 %, puis l'écran s'enlève tout seul
while os.clock() - debut < DUREE_MIN do
	task.wait(0.05)
end
fini = true
local attenteFin = os.clock()
while progression < 0.995 and os.clock() - attenteFin < 1.5 do
	task.wait(0.03)
end
progression = 1
barre.Size = UDim2.fromScale(1, 1)
pourcent.Text = "100 %"
lienPerso:Disconnect()
local persoFin = joueur.Character
local racineFin = persoFin and persoFin:FindFirstChild("HumanoidRootPart")
if racineFin then
	racineFin.Anchored = false
end
task.wait(0.6)

-- sortie : tout s'efface, le titre grossit un peu
tween(echelleBloc, 0.7, { Scale = 1.15 })
tween(echelleLogo, 0.7, { Scale = 1.3 })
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
