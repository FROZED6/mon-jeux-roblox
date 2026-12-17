-- Cadeau quotidien (7 jours d'affilée) et roulette gratuite sur la place du centre.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Sons = require(Shared:WaitForChild("Sons"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local evAnnonce = remotes:WaitForChild("Annonce")
local evChat = remotes:WaitForChild("MessageChat")

local reclamer = Instance.new("RemoteFunction")
reclamer.Name = "ReclamerCadeau"
reclamer.Parent = remotes
local evGain = Instance.new("RemoteEvent")
evGain.Name = "Gain" -- serveur -> joueur : tu as gagné quelque chose
evGain.Parent = remotes

local function ajouterGeode(joueur, cle)
	local geodes = joueur:FindFirstChild("Geodes")
	if not geodes then
		return
	end
	local compteur = geodes:FindFirstChild(cle)
	if not compteur then
		compteur = Instance.new("IntValue")
		compteur.Name = cle
		compteur.Parent = geodes
	end
	compteur.Value += 1
end

local function donner(joueur, recompense)
	local morceaux = {}
	if recompense.argent then
		local stats = joueur:FindFirstChild("leaderstats")
		if stats then
			stats.Argent.Value += recompense.argent
		end
		table.insert(morceaux, "+" .. recompense.argent .. " $")
	end
	if recompense.geode then
		ajouterGeode(joueur, recompense.geode)
		table.insert(morceaux, Config.OEUFS[recompense.geode].nom)
	end
	return table.concat(morceaux, " et ")
end

-- ===== Cadeau quotidien =====
reclamer.OnServerInvoke = function(joueur)
	local maintenant = os.time()
	local dernier = joueur:GetAttribute("CadeauDernier")
	if dernier == nil then
		return false, "Chargement..."
	end
	if maintenant - dernier < Config.CADEAU_DELAI then
		return false, "Pas encore !"
	end
	local serie = joueur:GetAttribute("CadeauSerie") or 0
	if maintenant - dernier > Config.CADEAU_PERTE then
		serie = 0 -- trop longtemps sans venir : on recommence au jour 1
	end
	local jour = serie % #Config.CADEAUX + 1
	joueur:SetAttribute("CadeauSerie", serie + 1)
	joueur:SetAttribute("CadeauDernier", maintenant)
	local texte = donner(joueur, Config.CADEAUX[jour])
	evGain:FireClient(joueur, "🎁 Jour " .. jour .. " : " .. texte .. " !")
	return true, jour
end

-- ===== Roulette =====
local function hauteurPlace()
	while workspace:GetAttribute("HauteurPlace") == nil do
		task.wait(0.1)
	end
	return workspace:GetAttribute("HauteurPlace")
end

local RAYON = 9.5
local SEGMENTS = #Config.ROULETTE
local ANGLE = 360 / SEGMENTS

local sol = hauteurPlace()
local position = Vector3.new(math.sin(math.rad(247.5)) * 100, sol, math.cos(math.rad(247.5)) * 100) -- contre le muret, entre deux entrées
local repere = CFrame.lookAt(position, Vector3.new(0, sol, 0)) -- l'avant (-Z) regarde la statue
local centreRoue = repere * CFrame.new(0, 13, 0)

local modele = Instance.new("Model")
modele.Name = "Roulette"
modele.Parent = workspace

local function bloc(classe, props)
	local p = Instance.new(classe)
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for cle, valeur in props do
		p[cle] = valeur
	end
	p.Parent = modele
	return p
end

-- support : estrade, deux poteaux en bois et une enseigne
local bois = Color3.fromRGB(120, 80, 50)
bloc("Part", { Name = "Estrade", Size = Vector3.new(16, 1, 9), CFrame = repere * CFrame.new(0, 0.5, 1), Material = Enum.Material.WoodPlanks, Color = Color3.fromRGB(150, 105, 65) })
for _, x in { -6.5, 6.5 } do
	bloc("Part", { Name = "Poteau", Size = Vector3.new(1.4, 25, 1.4), CFrame = repere * CFrame.new(x, 12.5, 1.2), Material = Enum.Material.Wood, Color = bois })
end
bloc("Part", { Name = "Traverse", Size = Vector3.new(14.4, 1.2, 1.4), CFrame = repere * CFrame.new(0, 25.4, 1.2), Material = Enum.Material.Wood, Color = bois })
bloc("Part", { Name = "Axe", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.4, 1.2, 1.2), CFrame = centreRoue * CFrame.new(0, 0, 1.4) * CFrame.Angles(0, math.rad(90), 0),
	Material = Enum.Material.Metal, Color = Color3.fromRGB(80, 80, 90) })
local enseigne = bloc("Part", { Name = "Enseigne", Size = Vector3.new(12, 2.6, 0.5), CFrame = repere * CFrame.new(0, 27.6, 1.2), Material = Enum.Material.WoodPlanks,
	Color = Color3.fromRGB(240, 220, 180) })
do
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = enseigne
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = "🎡 ROULETTE"
	t.TextColor3 = Color3.fromRGB(200, 60, 80)
	t.Parent = gui
end
-- flèche qui montre le gain, en haut de la roue
bloc("Part", { Name = "Fleche", Size = Vector3.new(1.8, 1.8, 0.5), Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 70, 70),
	CFrame = centreRoue * CFrame.new(0, RAYON + 1.2, -0.9) * CFrame.Angles(0, 0, math.rad(45)) })

-- la roue : 8 parts triangulaires (2 coins chacune), une jante et des étiquettes
local morceauxRoue = {} -- { partie, position par rapport au centre de la roue }
local function morceau(partie, localCF)
	table.insert(morceauxRoue, { partie, localCF })
	partie.CFrame = centreRoue * localCF
end

local function triangle(o, m, p, couleur)
	-- triangle rectangle en M, dans le plan de la roue (coordonnées locales, Z = épaisseur)
	local haut = (o - m).Unit
	local arriere = -(p - m).Unit
	local cote = haut:Cross(arriere)
	local centre = m + (o - m) / 2 + (p - m) / 2
	local coin = bloc("WedgePart", { Name = "Part", Size = Vector3.new(0.6, (o - m).Magnitude, (p - m).Magnitude), Material = Enum.Material.SmoothPlastic,
		Color = couleur, CanCollide = false })
	morceau(coin, CFrame.fromMatrix(centre, cote, haut, arriere))
end

for k = 0, SEGMENTS - 1 do
	local prix = Config.ROULETTE[k + 1]
	local angle = math.rad(k * ANGLE)
	local demi = math.rad(ANGLE / 2)
	local function point(a, r)
		return Vector3.new(math.sin(a) * r, math.cos(a) * r, 0)
	end
	-- chaque case est faite de 4 petites tranches : la roue est bien ronde
	local TRANCHES = 4
	local largeur = 2 * demi / TRANCHES
	for tranche = 0, TRANCHES - 1 do
		local milieu = angle - demi + (tranche + 0.5) * largeur
		local m = point(milieu, RAYON * math.cos(largeur / 2))
		triangle(Vector3.zero, m, point(milieu - largeur / 2, RAYON), prix.couleur)
		triangle(Vector3.zero, m, point(milieu + largeur / 2, RAYON), prix.couleur)
	end
	-- séparation dorée
	local separation = bloc("Part", { Name = "Separation", Size = Vector3.new(0.2, RAYON, 0.7), Material = Enum.Material.SmoothPlastic, Color = Color3.new(1, 1, 1), CanCollide = false })
	morceau(separation, CFrame.Angles(0, 0, -(angle + demi)) * CFrame.new(0, RAYON / 2, 0))
	-- étiquette du gain
	local etiquette = bloc("Part", { Name = "Etiquette", Size = Vector3.new(2.6, 4.6, 0.1), Transparency = 1, CanCollide = false })
	morceau(etiquette, CFrame.Angles(0, 0, -angle) * CFrame.new(0, RAYON * 0.6, -0.36))
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = etiquette
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.Rotation = 0
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = string.gsub(prix.nom, " ", "\n", 1)
	t.TextColor3 = Color3.new(1, 1, 1)
	local trait = Instance.new("UIStroke")
	trait.Thickness = 3
	trait.Parent = t
	t.Parent = gui
end
-- jante et moyeu
for k = 0, 47 do
	local a = math.rad(k * 7.5)
	local jante = bloc("Part", { Name = "Jante", Size = Vector3.new(1.35, 0.8, 1.1), Material = Enum.Material.Metal, Color = Color3.fromRGB(255, 205, 60), CanCollide = false })
	morceau(jante, CFrame.Angles(0, 0, -a) * CFrame.new(0, RAYON + 0.3, 0))
	if k % 3 == 0 then
		local ampoule = bloc("Part", { Name = "Ampoule", Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6), Material = Enum.Material.Neon,
			Color = Color3.fromRGB(255, 245, 200), CanCollide = false })
		morceau(ampoule, CFrame.Angles(0, 0, -a) * CFrame.new(0, RAYON + 0.3, -0.6))
	end
end
local moyeu = bloc("Part", { Name = "Moyeu", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 2.8, 2.8), Material = Enum.Material.SmoothPlastic, Color = Color3.new(1, 1, 1), CanCollide = false })
morceau(moyeu, CFrame.new(0, 0, -0.4) * CFrame.Angles(0, math.rad(90), 0))

local angleRoue = 0
local function placerRoue()
	local liste, positions = {}, {}
	local rotation = centreRoue * CFrame.Angles(0, 0, math.rad(angleRoue))
	for _, m in morceauxRoue do
		table.insert(liste, m[1])
		table.insert(positions, rotation * m[2])
	end
	workspace:BulkMoveTo(liste, positions, Enum.BulkMoveMode.FireCFrameChanged)
end
placerRoue()

-- bouton pour tourner
local bouton = Instance.new("ProximityPrompt")
bouton.ActionText = "Tourner la roue"
bouton.ObjectText = "Gratuit toutes les 4 h"
bouton.HoldDuration = 0.4
bouton.MaxActivationDistance = 14
bouton.RequiresLineOfSight = false
bouton.Parent = modele:FindFirstChild("Estrade")

local enCours = false
local function tirer()
	local total = 0
	for _, prix in Config.ROULETTE do
		total += prix.poids
	end
	local t = math.random() * total
	for k, prix in Config.ROULETTE do
		t -= prix.poids
		if t <= 0 then
			return k
		end
	end
	return 1
end

local function formaterDuree(secondes)
	local h = math.floor(secondes / 3600)
	local m = math.floor(secondes % 3600 / 60)
	return h > 0 and (h .. " h " .. m .. " min") or (m .. " min")
end

bouton.Triggered:Connect(function(joueur)
	local maintenant = os.time()
	local prochaine = joueur:GetAttribute("RouletteProchaine")
	if prochaine == nil then
		return
	end
	if maintenant < prochaine then
		evGain:FireClient(joueur, "⏳ Prochain tour gratuit dans " .. formaterDuree(prochaine - maintenant), true)
		return
	end
	if enCours then
		evGain:FireClient(joueur, "La roue tourne déjà, attends qu'elle s'arrête !", true)
		return
	end
	enCours = true
	joueur:SetAttribute("RouletteProchaine", maintenant + Config.ROULETTE_DELAI)
	local gagnant = tirer()
	-- la case gagnante (angle k × 45°) doit finir en haut, sous la flèche
	local depart = angleRoue % 360
	local cible = (gagnant - 1) * ANGLE + (math.random() - 0.5) * ANGLE * 0.6
	local arrivee = depart + 360 * 5 + ((cible - depart) % 360)
	local duree = 5.5
	local debut = os.clock()
	Sons.jouerSur(moyeu, "Clic", 0.8)
	local dernierCran = math.floor(depart / ANGLE)
	local connexion
	connexion = RunService.Heartbeat:Connect(function()
		local t = math.min((os.clock() - debut) / duree, 1)
		local avance = 1 - (1 - t) ^ 3
		angleRoue = depart + (arrivee - depart) * avance
		placerRoue()
		local cran = math.floor(angleRoue / ANGLE)
		if cran ~= dernierCran then
			dernierCran = cran
			Sons.jouerSur(moyeu, "Trouvaille", 1)
		end
		if t >= 1 then
			connexion:Disconnect()
			enCours = false
			local prix = Config.ROULETTE[gagnant]
			local texte = donner(joueur, prix)
			evGain:FireClient(joueur, "🎡 Roulette : " .. texte .. " !")
			if prix.geode == "Cosmique" then
				evAnnonce:FireAllClients(joueur.DisplayName .. " a gagné le JACKPOT à la roulette !", "Divin")
				evChat:FireAllClients("🎡 " .. joueur.DisplayName .. " a gagné le JACKPOT à la roulette !", true)
			end
		end
	end)
end)
