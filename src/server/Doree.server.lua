-- Machine dorée : transforme un pet en sa version dorée.
-- On met de 1 à 5 exemplaires du même pet : 1 = 20 %, 2 = 40 %, 3 = 60 %, 4 = 80 %, 5 = 100 %.
-- Les exemplaires mis sont utilisés, réussite ou pas. La machine est sur la place, entre deux entrées.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Lanterne = require(Shared:WaitForChild("Lanterne"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local evDorer = remotes:FindFirstChild("Dorer") or Instance.new("RemoteEvent")
evDorer.Name = "Dorer" -- joueur -> serveur : (nom, nombre) ; serveur -> joueur : (réussi, nom, nouveau, nombre)
evDorer.Parent = remotes
local evNotif = remotes:WaitForChild("Notification")
local evChat = remotes:WaitForChild("MessageChat")

local hasard = Random.new()
local occupe = {}
Players.PlayerRemoving:Connect(function(joueur)
	occupe[joueur] = nil
end)

evDorer.OnServerEvent:Connect(function(joueur, nom, nombre)
	if typeof(nom) ~= "string" or typeof(nombre) ~= "number" or nombre ~= nombre or occupe[joueur] then
		return
	end
	nombre = math.floor(nombre)
	local chance = Config.CHANCES_DORE[nombre]
	local dore = Config.versionDoree(nom)
	local inventaire = joueur:FindFirstChild("Inventaire")
	local compteur = inventaire and inventaire:FindFirstChild(nom)
	if not chance or not dore or not compteur or compteur.Value < nombre then
		evNotif:FireClient(joueur, "Il te faut assez d'exemplaires de ce pet.")
		return
	end
	-- pendant l'animation, on ne peut pas relancer (évite les doubles clics)
	occupe[joueur] = true
	task.delay(1.2, function()
		occupe[joueur] = nil
	end)
	compteur.Value -= nombre
	Config.retirerPetsEnTrop(joueur, nom)
	local reussi = hasard:NextNumber() < chance
	if reussi then
		local nouveau = inventaire:FindFirstChild(dore)
		if not nouveau then
			nouveau = Instance.new("IntValue")
			nouveau.Name = dore
			nouveau.Parent = inventaire
		end
		nouveau.Value += 1
		local infos = Config.PETS_PAR_NOM[dore]
		if infos and Config.RARETES[infos.rarete].ordre >= 5 then
			evChat:FireAllClients(joueur.DisplayName .. " a obtenu un " .. dore .. " !", Config.COULEUR_DORE)
		end
	end
	evDorer:FireClient(joueur, reussi, nom, dore, nombre)
end)

-- ===== La machine sur la place =====
local function hauteurPlace()
	while workspace:GetAttribute("HauteurPlace") == nil do
		task.wait(0.1)
	end
	return workspace:GetAttribute("HauteurPlace")
end

local function construire()
	local sol = hauteurPlace()
	local angle = math.rad(337.5) -- entre deux entrées de la place
	local position = Vector3.new(math.sin(angle) * 102, sol, math.cos(angle) * 102)
	local repere = CFrame.lookAt(position, Vector3.new(0, sol, 0)) -- l'avant (-Z) regarde la statue

	local modele = Instance.new("Model")
	modele.Name = "MachineDoree"
	local function bloc(nom, taille, cf, couleur, matiere, forme)
		local p = Instance.new("Part")
		p.Name = nom
		p.Size = taille
		p.CFrame = repere * cf
		p.Color = couleur
		p.Material = matiere
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if forme then
			p.Shape = forme
		end
		p.Parent = modele
		return p
	end
	local function cylindre(nom, diametre, hauteur, cf, couleur, matiere)
		return bloc(nom, Vector3.new(hauteur, diametre, diametre), cf * CFrame.Angles(0, 0, math.rad(90)), couleur, matiere, Enum.PartType.Cylinder)
	end
	local OR = Color3.fromRGB(255, 196, 45)
	local OR_FONCE = Color3.fromRGB(200, 140, 30)
	local MARBRE = Color3.fromRGB(240, 236, 228)
	local MARBRE_OMBRE = Color3.fromRGB(205, 198, 188)

	-- socle en marbre sur trois niveaux, avec liserés dorés
	cylindre("Socle", 22, 1, CFrame.new(0, 0.5, 3), MARBRE_OMBRE, Enum.Material.Marble)
	cylindre("Lisere", 22.4, 0.25, CFrame.new(0, 1.05, 3), OR, Enum.Material.Metal)
	cylindre("Socle", 18, 1, CFrame.new(0, 1.6, 3), MARBRE, Enum.Material.Marble)
	cylindre("Lisere", 18.4, 0.25, CFrame.new(0, 2.15, 3), OR, Enum.Material.Metal)
	-- marches devant
	for k = 0, 1 do
		bloc("Marche", Vector3.new(8 - k * 1.5, 0.5, 2), CFrame.new(0, 0.25 + k * 0.5, -8.6 + k * 1.3), MARBRE, Enum.Material.Marble)
	end

	-- grand chaudron doré au centre, rempli d'or fondu
	local centre = CFrame.new(0, 2.2, 4)
	cylindre("PiedChaudron", 5, 1.2, centre * CFrame.new(0, 0.6, 0), OR_FONCE, Enum.Material.Metal)
	bloc("Chaudron", Vector3.new(9, 7, 9), centre * CFrame.new(0, 4, 0), OR, Enum.Material.Foil, Enum.PartType.Ball)
	cylindre("Bord", 7.6, 0.8, centre * CFrame.new(0, 6.6, 0), OR_FONCE, Enum.Material.Metal)
	local orFondu = cylindre("OrFondu", 7, 0.3, centre * CFrame.new(0, 6.95, 0), Color3.fromRGB(255, 220, 90), Enum.Material.Neon)
	-- bulles d'or fondu
	local bulles = Instance.new("ParticleEmitter")
	bulles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	bulles.Color = ColorSequence.new(Color3.fromRGB(255, 230, 120))
	bulles.LightEmission = 1
	bulles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) })
	bulles.Lifetime = NumberRange.new(1, 2)
	bulles.Speed = NumberRange.new(2, 5)
	bulles.SpreadAngle = Vector2.new(25, 25)
	bulles.Rate = 14
	bulles.EmissionDirection = Enum.NormalId.Right -- le cylindre est couché : sa face « droite » regarde en haut
	bulles.Parent = orFondu
	local lumiere = Instance.new("PointLight")
	lumiere.Color = OR
	lumiere.Range = 24
	lumiere.Brightness = 2
	lumiere.Parent = orFondu
	-- pattes de lion du chaudron
	for k = 0, 3 do
		local a = k / 4 * math.pi * 2 + math.pi / 4
		bloc("Patte", Vector3.new(1.4, 2.2, 1.4), centre * CFrame.new(math.cos(a) * 3.6, 1.2, math.sin(a) * 3.6), OR_FONCE, Enum.Material.Metal, Enum.PartType.Ball)
	end

	-- 5 petits autels en arc de cercle devant : un par exemplaire posé
	for k = 1, 5 do
		local a = math.rad(-60 + (k - 1) * 30)
		local cf = CFrame.new(math.sin(a) * 8.2, 2.2, 4 - math.cos(a) * 8.2)
		cylindre("Autel", 2.2, 1.6, cf * CFrame.new(0, 0.8, 0), MARBRE, Enum.Material.Marble)
		cylindre("DessusAutel", 2.6, 0.3, cf * CFrame.new(0, 1.75, 0), OR, Enum.Material.Metal)
		local gemme = bloc("GemmeAutel", Vector3.new(0.9, 0.9, 0.9), cf * CFrame.new(0, 2.5, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)),
			Color3.fromRGB(255, 235, 150), Enum.Material.Neon)
		gemme.CanCollide = false
		gemme.Name = "Gemme" .. k
	end

	-- deux colonnes dorées et une arche avec le nom de la machine
	for _, x in { -9.5, 9.5 } do
		cylindre("BaseColonne", 3, 1, CFrame.new(x, 2.7, 7), MARBRE_OMBRE, Enum.Material.Marble)
		cylindre("Colonne", 2.2, 12, CFrame.new(x, 9, 7), MARBRE, Enum.Material.Marble)
		for _, y in { 4, 9, 14 } do
			cylindre("BagueColonne", 2.5, 0.4, CFrame.new(x, y, 7), OR, Enum.Material.Metal)
		end
		cylindre("Chapiteau", 3.2, 1, CFrame.new(x, 15.5, 7), OR_FONCE, Enum.Material.Metal)
		local cristal = bloc("Cristal", Vector3.new(1.4, 3, 1.4), CFrame.new(x, 17.8, 7) * CFrame.Angles(0, math.rad(45), 0), Color3.fromRGB(255, 225, 120), Enum.Material.Neon)
		cristal.CanCollide = false
		-- la lanterne repose sur une borne en marbre (avant, elle était à moitié dans le sol)
		bloc("BorneLanterne", Vector3.new(1.3, 2.2, 1.3), CFrame.new(x * 1.2, 1.1, -4), MARBRE, Enum.Material.Marble)
		bloc("ChapeauBorne", Vector3.new(1.6, 0.25, 1.6), CFrame.new(x * 1.2, 2.32, -4), OR, Enum.Material.Metal)
		Lanterne.creer(repere * CFrame.new(x * 1.2, 2.45 + 1.07, -4), modele, 1)
	end
	bloc("Arche", Vector3.new(22, 2, 2.4), CFrame.new(0, 16.6, 7), MARBRE, Enum.Material.Marble)
	bloc("ListelArche", Vector3.new(22.4, 0.4, 2.6), CFrame.new(0, 15.5, 7), OR, Enum.Material.Metal)
	local enseigne = bloc("Enseigne", Vector3.new(16, 3, 0.3), CFrame.new(0, 19, 7), Color3.fromRGB(60, 40, 20), Enum.Material.SmoothPlastic)
	bloc("CadreEnseigne", Vector3.new(16.6, 3.6, 0.2), CFrame.new(0, 19, 7.1), OR, Enum.Material.Metal)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = enseigne
	local texte = Instance.new("TextLabel")
	texte.Size = UDim2.fromScale(1, 1)
	texte.BackgroundTransparency = 1
	texte.Font = Enum.Font.LuckiestGuy
	texte.TextScaled = true
	texte.Text = "MACHINE DORÉE"
	texte.TextColor3 = Color3.fromRGB(255, 220, 90)
	texte.Parent = gui
	local trait = Instance.new("UIStroke")
	trait.Thickness = 3
	trait.Color = Color3.fromRGB(110, 60, 10)
	trait.Parent = texte

	-- pièces d'or qui tournent au-dessus du chaudron
	local pieces, decalages = {}, {}
	local centrePieces = repere * centre * CFrame.new(0, 10, 0)
	for k = 1, 8 do
		local a = k / 8 * math.pi * 2
		local p = bloc("PieceOr", Vector3.new(0.3, 1.6, 1.6), centre * CFrame.new(0, 10, 0) * CFrame.new(math.cos(a) * 4.5, math.sin(a * 2) * 0.6, math.sin(a) * 4.5)
			* CFrame.Angles(0, -a, 0), OR, Enum.Material.Metal, Enum.PartType.Cylinder)
		p.CanCollide = false
		table.insert(pieces, p)
		table.insert(decalages, centrePieces:ToObjectSpace(p.CFrame))
	end

	-- zone au sol devant la machine : on entre, la fenêtre s'ouvre (côté joueur)
	local zone = bloc("ZoneDoree", Vector3.new(0.12, 8, 8), CFrame.new(0, 0.55, -12.5) * CFrame.Angles(0, 0, math.rad(90)), OR, Enum.Material.Neon,
		Enum.PartType.Cylinder)
	zone.Transparency = 0.5
	zone.CanCollide = false
	local arrivee = bloc("Arrivee", Vector3.new(4, 1, 4), CFrame.new(0, 1, -15), OR, Enum.Material.SmoothPlastic)
	arrivee.Transparency = 1
	arrivee.CanCollide = false
	modele.Parent = workspace

	task.spawn(function()
		while modele.Parent do
			local temps = os.clock()
			local rotation = centrePieces * CFrame.Angles(0, temps * 0.8, 0) * CFrame.new(0, math.sin(temps * 1.5) * 0.4, 0)
			local positions = table.create(#pieces)
			for k, d in decalages do
				positions[k] = rotation * d * CFrame.Angles(temps * 2, 0, 0)
			end
			workspace:BulkMoveTo(pieces, positions, Enum.BulkMoveMode.FireCFrameChanged)
			lumiere.Brightness = 1.8 + math.sin(temps * 2.5) * 0.4
			task.wait(0.05)
		end
	end)
end
task.spawn(construire)
