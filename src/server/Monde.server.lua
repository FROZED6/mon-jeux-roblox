-- Construit la carte : place centrale, statue, 8 bases de joueurs en cercle.
-- Chaque joueur reçoit une base avec un premier pet trésor qui produit de l'argent.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local RAYON_PLACE = 40
local RAYON_BASES = 110
local NOMBRE_BASES = 8
local TAILLE_BASE = 44

local GAIN_TRESOR = 1 -- argent produit à chaque fois
local DELAI_TRESOR = 2 -- secondes entre deux productions

local carte = Instance.new("Folder")
carte.Name = "Carte"
carte.Parent = workspace

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for cle, valeur in props do
		if cle ~= "Parent" then
			p[cle] = valeur
		end
	end
	p.Parent = props.Parent or carte
	return p
end

-- ===== Place centrale =====
local place = Instance.new("Model")
place.Name = "PlaceCentrale"
place.Parent = carte

part({ Name = "Sol", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, RAYON_PLACE * 2, RAYON_PLACE * 2),
	CFrame = CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)),
	Material = Enum.Material.Slate, Color = Color3.fromRGB(170, 165, 160), Parent = place })
part({ Name = "Bordure", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, RAYON_PLACE * 2 + 4, RAYON_PLACE * 2 + 4),
	CFrame = CFrame.new(0, 0.4, 0) * CFrame.Angles(0, 0, math.rad(90)),
	Material = Enum.Material.Marble, Color = Color3.fromRGB(240, 235, 225), Parent = place })

-- Statue (forme provisoire, remplacée plus tard par le vrai pet 3D)
local statue = Instance.new("Model")
statue.Name = "Statue"
statue.Parent = place
local or_ = Color3.fromRGB(255, 200, 60)
part({ Name = "Socle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, 16, 16),
	CFrame = CFrame.new(0, 3, 0) * CFrame.Angles(0, 0, math.rad(90)),
	Material = Enum.Material.Marble, Color = Color3.fromRGB(235, 230, 220), Parent = statue })
part({ Name = "Corps", Shape = Enum.PartType.Ball, Size = Vector3.new(11, 11, 11), Position = Vector3.new(0, 10, 0),
	Material = Enum.Material.Metal, Color = or_, Reflectance = 0.2, Parent = statue })
part({ Name = "Tete", Shape = Enum.PartType.Ball, Size = Vector3.new(8, 8, 8), Position = Vector3.new(0, 18, 1),
	Material = Enum.Material.Metal, Color = or_, Reflectance = 0.2, Parent = statue })
for _, x in { -2.5, 2.5 } do
	part({ Name = "Oreille", Size = Vector3.new(1.5, 5, 1.5), CFrame = CFrame.new(x, 23, 1) * CFrame.Angles(0, 0, math.rad(x * 6)),
		Material = Enum.Material.Metal, Color = or_, Reflectance = 0.2, Parent = statue })
end
local lumiere = Instance.new("PointLight")
lumiere.Color = or_
lumiere.Range = 30
lumiere.Brightness = 2
lumiere.Parent = statue.Corps

-- Point d'apparition sur la place, face à la statue
local spawn = Instance.new("SpawnLocation")
spawn.Anchored = true
spawn.Size = Vector3.new(8, 1, 8)
spawn.Position = Vector3.new(0, 1, 24)
spawn.Transparency = 1
spawn.CanCollide = false
spawn.Neutral = true
spawn.Duration = 0
spawn.Parent = place
for _, objet in workspace:GetChildren() do
	if objet:IsA("SpawnLocation") and objet ~= spawn then
		objet:Destroy()
	end
end

-- ===== Bases des joueurs =====
local bases = {} -- liste des bases, chacune avec son propriétaire

local function creerPanneauNom(baseModel, cframe)
	local panneau = part({ Name = "Panneau", Size = Vector3.new(14, 4, 0.6), CFrame = cframe,
		Material = Enum.Material.Wood, Color = Color3.fromRGB(120, 80, 45), Parent = baseModel })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = panneau
	local texte = Instance.new("TextLabel")
	texte.Name = "Texte"
	texte.Size = UDim2.fromScale(1, 1)
	texte.BackgroundTransparency = 1
	texte.Text = "Base libre"
	texte.TextColor3 = Color3.new(1, 1, 1)
	texte.TextStrokeTransparency = 0.4
	texte.Font = Enum.Font.FredokaOne
	texte.TextScaled = true
	texte.Parent = gui
	return texte
end

for i = 1, NOMBRE_BASES do
	local angle = (i - 1) / NOMBRE_BASES * math.pi * 2
	local centre = Vector3.new(math.sin(angle) * RAYON_BASES, 0, math.cos(angle) * RAYON_BASES)
	-- orientation : l'avant de la base regarde vers la place centrale
	local repere = CFrame.lookAt(centre, Vector3.new(0, 0, 0))

	local modele = Instance.new("Model")
	modele.Name = "Base" .. i
	modele.Parent = carte

	part({ Name = "Sol", Size = Vector3.new(TAILLE_BASE, 1, TAILLE_BASE), CFrame = repere * CFrame.new(0, 0.5, 0),
		Material = Enum.Material.Grass, Color = Color3.fromRGB(110, 190, 90), Parent = modele })

	-- chemin vers la place
	local longueur = RAYON_BASES - TAILLE_BASE / 2 - RAYON_PLACE
	part({ Name = "Chemin", Size = Vector3.new(8, 0.6, longueur + 2),
		CFrame = repere * CFrame.new(0, 0.3, -(TAILLE_BASE / 2 + longueur / 2)),
		Material = Enum.Material.Cobblestone, Color = Color3.fromRGB(150, 140, 130), Parent = modele })

	-- 3 socles pour les pets trésors
	local socles = {}
	for s = -1, 1 do
		socles[#socles + 1] = part({ Name = "Socle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.5, 6, 6),
			CFrame = repere * CFrame.new(s * 12, 1.75, 8) * CFrame.Angles(0, 0, math.rad(90)),
			Material = Enum.Material.Marble, Color = Color3.fromRGB(235, 230, 220), Parent = modele })
	end

	local texteNom = creerPanneauNom(modele, repere * CFrame.new(-12, 4, -TAILLE_BASE / 2 + 2))

	bases[i] = { modele = modele, socles = socles, texteNom = texteNom, proprietaire = nil, pets = {} }
end

-- ===== Pet trésor (forme provisoire) =====
local function afficherGain(partie, texte)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(90, 36)
	gui.StudsOffset = Vector3.new(0, 2.5, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 80
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = texte
	label.TextColor3 = Color3.fromRGB(255, 220, 60)
	label.TextStrokeTransparency = 0
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Parent = gui
	gui.Parent = partie
	TweenService:Create(gui, TweenInfo.new(1), { StudsOffset = Vector3.new(0, 5, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(1), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1, function()
		gui:Destroy()
	end)
end

local function poserPetTresor(base, socle, argent)
	local position = socle.Position + Vector3.new(0, 2.6, 0)
	local pet = part({ Name = "PetTresor", Shape = Enum.PartType.Ball, Size = Vector3.new(3, 3, 3), Position = position,
		Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(255, 240, 200), Parent = base.modele })
	-- petit flottement continu
	TweenService:Create(pet, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Position = position + Vector3.new(0, 0.8, 0) }):Play()
	table.insert(base.pets, pet)

	task.spawn(function()
		while pet.Parent do
			task.wait(DELAI_TRESOR)
			if not pet.Parent then
				break
			end
			argent.Value += GAIN_TRESOR
			afficherGain(pet, "+" .. GAIN_TRESOR .. " $")
		end
	end)
end

-- ===== Attribution des bases =====
local function donnerBase(joueur)
	for _, base in bases do
		if base.proprietaire == nil then
			base.proprietaire = joueur
			base.texteNom.Text = "Base de " .. joueur.DisplayName
			joueur:SetAttribute("Base", base.modele.Name)
			local argent = joueur:WaitForChild("leaderstats"):WaitForChild("Argent")
			poserPetTresor(base, base.socles[2], argent)
			return
		end
	end
	warn("Plus de base libre pour", joueur.Name)
end

local function libererBase(joueur)
	for _, base in bases do
		if base.proprietaire == joueur then
			base.proprietaire = nil
			base.texteNom.Text = "Base libre"
			for _, pet in base.pets do
				pet:Destroy()
			end
			base.pets = {}
		end
	end
end

Players.PlayerAdded:Connect(donnerBase)
Players.PlayerRemoving:Connect(libererBase)
for _, joueur in Players:GetPlayers() do
	task.spawn(donnerBase, joueur)
end
