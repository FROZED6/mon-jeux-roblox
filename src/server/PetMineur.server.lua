-- Premier test : un pet mineur qui travaille pour toi.
-- Il va au rocher, mine, revient au coffre et te rapporte de l'argent.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local GAIN_PAR_VOYAGE = 5
local VITESSE = 8 -- studs par seconde

local function creerPart(nom, taille, couleur, position, forme)
	local p = Instance.new("Part")
	p.Name = nom
	p.Size = taille
	p.Color = couleur
	p.Position = position
	p.Anchored = true
	p.Shape = forme or Enum.PartType.Block
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = workspace
	return p
end

local function afficherGain(part, texte)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(120, 40)
	gui.StudsOffset = Vector3.new(0, 3, 0)
	gui.AlwaysOnTop = true
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = texte
	label.TextColor3 = Color3.fromRGB(255, 220, 60)
	label.TextStrokeTransparency = 0
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Parent = gui
	gui.Parent = part
	TweenService:Create(gui, TweenInfo.new(1), { StudsOffset = Vector3.new(0, 6, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(1), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1, function()
		gui:Destroy()
	end)
end

local function deplacer(part, cible)
	local duree = math.max((cible - part.Position).Magnitude / VITESSE, 0.1)
	local tween = TweenService:Create(part, TweenInfo.new(duree, Enum.EasingStyle.Sine), { Position = cible })
	tween:Play()
	tween.Completed:Wait()
end

local function sauter(part)
	local info = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true)
	local tween = TweenService:Create(part, info, { Position = part.Position + Vector3.new(0, 1.5, 0) })
	tween:Play()
	tween.Completed:Wait()
end

local nombreJoueurs = 0

local function demarrerPourJoueur(joueur)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	stats.Parent = joueur
	local argent = Instance.new("IntValue")
	argent.Name = "Argent"
	argent.Parent = stats

	nombreJoueurs += 1
	local decalage = Vector3.new((nombreJoueurs - 1) * 30, 0, 0)
	local rocher = creerPart("Rocher", Vector3.new(6, 6, 6), Color3.fromRGB(110, 110, 120), Vector3.new(0, 3, 30) + decalage)
	local coffre = creerPart("Coffre", Vector3.new(4, 3, 3), Color3.fromRGB(150, 95, 40), Vector3.new(0, 1.5, 10) + decalage)
	local pet = creerPart("PetMineur", Vector3.new(2.5, 2.5, 2.5), Color3.fromRGB(255, 170, 60), Vector3.new(0, 1.25, 13) + decalage, Enum.PartType.Ball)

	local pointMine = Vector3.new(rocher.Position.X, 1.25, rocher.Position.Z - 4.5)
	local pointCoffre = Vector3.new(coffre.Position.X, 1.25, coffre.Position.Z + 3)

	while joueur.Parent do
		deplacer(pet, pointMine)
		for _ = 1, 3 do
			sauter(pet)
		end
		deplacer(pet, pointCoffre)
		argent.Value += GAIN_PAR_VOYAGE
		afficherGain(coffre, "+" .. GAIN_PAR_VOYAGE .. " $")
	end

	rocher:Destroy()
	coffre:Destroy()
	pet:Destroy()
end

-- On démarre pour les joueurs déjà présents (important dans Studio)
-- puis pour chaque nouveau joueur qui arrive.
Players.PlayerAdded:Connect(demarrerPourJoueur)
for _, joueur in Players:GetPlayers() do
	task.spawn(demarrerPourJoueur, joueur)
end
