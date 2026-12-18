-- Cadeau quotidien (7 jours d'affilée) et roulette gratuite sur la place du centre.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Sons = require(Shared:WaitForChild("Sons"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local Oeuf2D = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Oeuf2D"))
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
		local montant = math.floor(recompense.argent * Config.multiplicateur(joueur))
		if stats then
			stats.Argent.Value += montant
		end
		local n, suffixes, i = montant, { "", "K", "M", "B", "T" }, 1
		while n >= 1000 and i < #suffixes do
			n /= 1000
			i += 1
		end
		table.insert(morceaux, "+" .. (i == 1 and tostring(n) or string.format("%.1f%s", n, suffixes[i])) .. " $")
	end
	if recompense.boost then
		local maintenant = workspace:GetServerTimeNow()
		joueur:SetAttribute("BoostArgent", math.max(joueur:GetAttribute("BoostArgent") or 0, maintenant) + recompense.boost)
		table.insert(morceaux, "x2 money for " .. math.floor(recompense.boost / 60) .. " min")
	end
	if recompense.geode then
		ajouterGeode(joueur, recompense.geode)
		table.insert(morceaux, Config.OEUFS[recompense.geode].nom)
	end
	return table.concat(morceaux, " and ")
end

-- ===== Cadeau quotidien =====
reclamer.OnServerInvoke = function(joueur)
	local maintenant = os.time()
	local dernier = joueur:GetAttribute("CadeauDernier")
	if dernier == nil then
		return false, "Loading..."
	end
	if maintenant - dernier < Config.CADEAU_DELAI then
		return false, "Not yet!"
	end
	local serie = joueur:GetAttribute("CadeauSerie") or 0
	if maintenant - dernier > Config.CADEAU_PERTE then
		serie = 0 -- trop longtemps sans venir : on recommence au jour 1
	end
	local jour = serie % #Config.CADEAUX + 1
	joueur:SetAttribute("CadeauSerie", serie + 1)
	joueur:SetAttribute("CadeauDernier", maintenant)
	local texte = donner(joueur, Config.CADEAUX[jour])
	evGain:FireClient(joueur, "Day " .. jour .. ": " .. texte .. "!")
	return true, jour
end

-- ===== Roulette =====
local function hauteurPlace()
	while workspace:GetAttribute("HauteurPlace") == nil do
		task.wait(0.1)
	end
	return workspace:GetAttribute("HauteurPlace")
end

local RAYON = 7.5
local SEGMENTS = #Config.ROULETTE
local ANGLE = 360 / SEGMENTS

local sol = hauteurPlace()
-- entre deux entrées, à côté du portail des parcours (les deux côte à côte), avancée vers la statue
-- pour que l'estrade ne touche plus le muret
local position = Vector3.new(math.sin(math.rad(247.5)) * 72.5, sol, math.cos(math.rad(247.5)) * 72.5) -- (à l'ancienne place du portail ARENA, collée au muret)
local repere = CFrame.lookAt(position, Vector3.new(0, sol, 0)) -- l'avant (-Z) regarde la statue
local centreRoue = repere * CFrame.new(0, 10.2, 0)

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

-- support moderne : estrade ronde à deux étages, une colonne derrière la roue qui tient l'axe,
-- un grand disque de fond violet avec un anneau fixe d'ampoules qui clignotent en chenillard,
-- la flèche rouge accrochée en haut de l'anneau, et une enseigne arrondie au-dessus
local VIOLET = Color3.fromRGB(70, 44, 120)
local OR_ROUE = Color3.fromRGB(255, 205, 70)
local BLANC = Color3.fromRGB(250, 248, 255)
local function debout(cf)
	return cf * CFrame.Angles(0, 0, math.rad(90))
end
bloc("Part", { Name = "SocleEstrade", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 16, 16), CFrame = debout(repere * CFrame.new(0, 0.4, 1.5)),
	Material = Enum.Material.SmoothPlastic, Color = VIOLET })
bloc("Part", { Name = "Estrade", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 14.4, 14.4), CFrame = debout(repere * CFrame.new(0, 1.1, 1.5)),
	Material = Enum.Material.Marble, Color = BLANC })
bloc("Part", { Name = "LisereEstrade", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 14.9, 14.9), CFrame = debout(repere * CFrame.new(0, 0.85, 1.5)),
	Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 120, 200), CanCollide = false })
bloc("Part", { Name = "Colonne", Shape = Enum.PartType.Cylinder, Size = Vector3.new(9.6, 2.4, 2.4), CFrame = debout(repere * CFrame.new(0, 1.4 + 4.8, 2.6)),
	Material = Enum.Material.SmoothPlastic, Color = VIOLET })
for _, y in { 2.2, 6, 9.6 } do
	bloc("Part", { Name = "BagueColonne", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.35, 2.8, 2.8), CFrame = debout(repere * CFrame.new(0, y, 2.6)),
		Material = Enum.Material.Metal, Color = OR_ROUE, CanCollide = false })
end
bloc("Part", { Name = "Axe", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.4, 1.1, 1.1), CFrame = centreRoue * CFrame.new(0, 0, 1.3) * CFrame.Angles(0, math.rad(90), 0),
	Material = Enum.Material.Metal, Color = OR_ROUE })
bloc("Part", { Name = "DosRoue", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, RAYON * 2 + 3.4, RAYON * 2 + 3.4),
	CFrame = centreRoue * CFrame.new(0, 0, 0.95) * CFrame.Angles(0, math.rad(90), 0), Material = Enum.Material.SmoothPlastic, Color = VIOLET, CanCollide = false })
-- anneau fixe autour de la roue, avec ses ampoules
local ampoulesFixes = {}
for k = 0, 47 do
	local a = math.rad(k * 7.5)
	local cf = centreRoue * CFrame.Angles(0, 0, -a) * CFrame.new(0, RAYON + 1.05, 0.2)
	bloc("Part", { Name = "Anneau", Size = Vector3.new(1.45, 0.9, 0.9), CFrame = cf, Material = Enum.Material.SmoothPlastic, Color = BLANC, CanCollide = false })
	if k % 2 == 0 then
		table.insert(ampoulesFixes, bloc("Part", { Name = "Ampoule", Shape = Enum.PartType.Ball, Size = Vector3.new(0.62, 0.62, 0.62), CFrame = cf * CFrame.new(0, 0, -0.5),
			Material = Enum.Material.Neon, Color = OR_ROUE, CanCollide = false }))
	end
end
-- chenillard : une ampoule sur trois s'allume en rose, et ça tourne
task.spawn(function()
	local pas = 0
	while modele.Parent do
		pas += 1
		for k, ampoule in ampoulesFixes do
			ampoule.Color = (k + pas) % 3 == 0 and Color3.fromRGB(255, 110, 200) or OR_ROUE
		end
		task.wait(0.18)
	end
end)
-- flèche rouge accrochée en haut de l'anneau (elle ne flotte pas)
bloc("Part", { Name = "AttacheFleche", Shape = Enum.PartType.Ball, Size = Vector3.new(1.3, 1.3, 1.3), CFrame = centreRoue * CFrame.new(0, RAYON + 1.6, -0.5),
	Material = Enum.Material.Metal, Color = OR_ROUE, CanCollide = false })
bloc("Part", { Name = "Fleche", Size = Vector3.new(1.7, 1.7, 0.5), Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(240, 50, 70), CanCollide = false,
	CFrame = centreRoue * CFrame.new(0, RAYON + 0.95, -0.75) * CFrame.Angles(0, 0, math.rad(45)) })
-- enseigne arrondie au-dessus
local enseigneRoue = bloc("Part", { Name = "Enseigne", Size = Vector3.new(11, 2.4, 0.6), CFrame = centreRoue * CFrame.new(0, RAYON + 3.8, 0.6), Material = Enum.Material.SmoothPlastic,
	Color = Color3.fromRGB(255, 120, 190), CanCollide = false })
for _, x in { -5.5, 5.5 } do
	bloc("Part", { Name = "BoutEnseigne", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 2.4, 2.4), CFrame = centreRoue * CFrame.new(x, RAYON + 3.8, 0.6) * CFrame.Angles(0, math.rad(90), 0),
		Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(255, 120, 190), CanCollide = false })
end
do
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 0
	gui.Parent = enseigneRoue
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.LuckiestGuy
	t.TextScaled = true
	t.Text = "WHEEL OF LUCK"
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Parent = gui
	local trait = Instance.new("UIStroke")
	trait.Thickness = 4
	trait.Color = Color3.fromRGB(110, 30, 80)
	trait.Parent = t
end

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
	local TRANCHES = 6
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
	-- étiquette du gain : une vraie icône (pièce, œuf ou boost) et un petit texte
	local etiquette = bloc("Part", { Name = "Etiquette", Size = Vector3.new(2, 3.6, 0.1), Transparency = 1, CanCollide = false })
	morceau(etiquette, CFrame.Angles(0, 0, -angle) * CFrame.new(0, RAYON * 0.6, -0.36))
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 0
	gui.Parent = etiquette
	local icone = Instance.new("Frame")
	icone.AnchorPoint = Vector2.new(0.5, 0)
	icone.Position = UDim2.fromScale(0.5, 0.06)
	icone.Size = UDim2.fromScale(0.9, 0.5)
	icone.BackgroundTransparency = 1
	icone.Parent = gui
	local carre = Instance.new("UIAspectRatioConstraint")
	carre.Parent = icone
	if prix.geode then
		Oeuf2D.dessiner(icone, prix.geode, 2)
	else
		local rondIcone = Instance.new("Frame")
		rondIcone.AnchorPoint = Vector2.new(0.5, 0.5)
		rondIcone.Position = UDim2.fromScale(0.5, 0.5)
		rondIcone.Size = UDim2.fromScale(0.9, 0.9)
		rondIcone.BackgroundColor3 = prix.boost and Color3.fromRGB(80, 230, 140) or Color3.fromRGB(255, 205, 60)
		rondIcone.Parent = icone
		Instance.new("UICorner", rondIcone).CornerRadius = UDim.new(1, 0)
		local bord = Instance.new("UIStroke")
		bord.Thickness = 3
		bord.Color = prix.boost and Color3.fromRGB(20, 110, 60) or Color3.fromRGB(150, 90, 10)
		bord.Parent = rondIcone
		local symbole = Instance.new("TextLabel")
		symbole.Size = UDim2.fromScale(1, 1)
		symbole.BackgroundTransparency = 1
		symbole.Font = Enum.Font.LuckiestGuy
		symbole.TextScaled = true
		symbole.Text = prix.boost and "x2" or "$"
		symbole.TextColor3 = Color3.new(1, 1, 1)
		symbole.Parent = rondIcone
		local trait = Instance.new("UIStroke")
		trait.Thickness = 2
		trait.Parent = symbole
	end
	local t = Instance.new("TextLabel")
	t.Position = UDim2.fromScale(0, 0.6)
	t.Size = UDim2.fromScale(1, 0.36)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.LuckiestGuy
	t.TextScaled = true
	t.Text = prix.argent and (string.gsub(prix.nom, " %$", "")) or (prix.boost and (math.floor(prix.boost / 60) .. " min") or string.gsub(prix.nom, " Egg$", ""))
	t.TextColor3 = Color3.new(1, 1, 1)
	local trait = Instance.new("UIStroke")
	trait.Thickness = 3
	trait.Parent = t
	t.Parent = gui
end
-- jante et moyeu
for k = 0, 47 do
	local a = math.rad(k * 7.5)
	local jante = bloc("Part", { Name = "Jante", Size = Vector3.new(1.3, 0.5, 0.9), Material = Enum.Material.SmoothPlastic, Color = OR_ROUE, CanCollide = false })
	morceau(jante, CFrame.Angles(0, 0, -a) * CFrame.new(0, RAYON + 0.2, -0.05))
end
local moyeu = bloc("Part", { Name = "Moyeu", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 3, 3), Material = Enum.Material.SmoothPlastic, Color = BLANC, CanCollide = false })
morceau(moyeu, CFrame.new(0, 0, -0.45) * CFrame.Angles(0, math.rad(90), 0))
local capuchon = bloc("Part", { Name = "Capuchon", Shape = Enum.PartType.Ball, Size = Vector3.new(1.8, 1.8, 1.2), Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(255, 110, 190),
	CanCollide = false })
morceau(capuchon, CFrame.new(0, 0, -0.85))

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
bouton.ActionText = "Spin the wheel"
bouton.ObjectText = "Free every 4 h"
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
		evGain:FireClient(joueur, "Next free spin in " .. formaterDuree(prochaine - maintenant), true)
		return
	end
	if enCours then
		evGain:FireClient(joueur, "The wheel is already spinning, wait for it to stop!", true)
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
			Sons.jouerSur(moyeu, "Cran", 1)
		end
		if t >= 1 then
			connexion:Disconnect()
			enCours = false
			local prix = Config.ROULETTE[gagnant]
			local texte = donner(joueur, prix)
			evGain:FireClient(joueur, "Wheel: " .. texte .. "!")
			if prix.geode == "Cosmique" then
				evAnnonce:FireAllClients(joueur.DisplayName .. " won the JACKPOT on the wheel!", "Divin")
				evChat:FireAllClients("" .. joueur.DisplayName .. " won the JACKPOT on the wheel!", true)
			end
		end
	end)
end)
