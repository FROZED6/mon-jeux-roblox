-- Parcours (obby) : un portail sur la place emmène sur une île dans le ciel avec 3 parcours.
-- Facile : un peu d'argent. Moyen : plus d'argent et un boost x2 de 5 min. Difficile : beaucoup d'argent et un boost x2 de 15 min.
-- Chaque parcours redonne sa récompense toutes les 10 minutes ; le minuteur est sauvegardé (il continue même si on quitte).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local evNotif = remotes:WaitForChild("Notification")
local evFini = remotes:FindFirstChild("ParcoursFini") or Instance.new("RemoteEvent")
evFini.Name = "ParcoursFini" -- serveur -> joueur : (clé, argent, minutes de boost, récompense donnée ?)
evFini.Parent = remotes

local ATTENTE = 600 -- 10 minutes entre deux récompenses du même parcours
local ORIGINE = CFrame.new(0, 650, 0) -- l'île des parcours, haut dans le ciel au-dessus de la carte (on voit tout le monde en bas)

local PARCOURS = {
	{ cle = "facile", nom = "FACILE", couleur = Color3.fromRGB(110, 220, 120), nombre = 14, ecart = { 4, 6 }, taille = { 9, 12 }, montee = 1,
		pieges = 0, minimum = 2000, secondes = 120, boost = 0 },
	{ cle = "moyen", nom = "MOYEN", couleur = Color3.fromRGB(255, 180, 60), nombre = 20, ecart = { 5, 7 }, taille = { 6, 9 }, montee = 1.2,
		pieges = 0.35, minimum = 10000, secondes = 300, boost = 300 },
	{ cle = "difficile", nom = "DIFFICILE", couleur = Color3.fromRGB(240, 80, 90), nombre = 26, ecart = { 6.5, 8 }, taille = { 4.5, 6.5 }, montee = 1.3,
		pieges = 0.6, minimum = 50000, secondes = 900, boost = 900 },
}

local dossier = Instance.new("Folder")
dossier.Name = "Parcours"
dossier.Parent = workspace

local function bloc(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	p.CastShadow = false -- pas d'ombre géante sur la carte en dessous
	for cle, valeur in props do
		p[cle] = valeur
	end
	p.Parent = p.Parent or dossier
	return p
end

local function cylindre(diametre, hauteur, cf, props)
	props.Shape = Enum.PartType.Cylinder
	props.Size = Vector3.new(hauteur, diametre, diametre)
	props.CFrame = cf * CFrame.Angles(0, 0, math.rad(90))
	return bloc(props)
end

local function panneau(partie, face, contenu, couleur)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	gui.Parent = partie
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.LuckiestGuy
	t.TextScaled = true
	t.Text = contenu
	t.TextColor3 = couleur or Color3.new(1, 1, 1)
	t.Parent = gui
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = Color3.fromRGB(30, 25, 45)
	s.Parent = t
	return t
end

local function personnageDe(partie)
	local modele = partie:FindFirstAncestorOfClass("Model")
	local humanoide = modele and modele:FindFirstChildOfClass("Humanoid")
	if not humanoide or humanoide.Health <= 0 then
		return nil
	end
	return Players:GetPlayerFromCharacter(modele), modele
end

local function teleporter(modele, cf)
	modele:PivotTo(cf + Vector3.new(0, 4, 0))
	local racine = modele:FindFirstChild("HumanoidRootPart")
	if racine then
		racine.AssemblyLinearVelocity = Vector3.zero
	end
end

-- Le serveur voit les personnages glisser d'un point à l'autre quand un joueur se téléporte
-- (bouton « Ma base »...) : il peut croire qu'ils ont touché le vide ou un piège en passant.
-- On vérifie donc, un court instant après, que le joueur est vraiment encore là.
local function vraimentLa(modele, test)
	task.wait(0.25)
	local racine = modele.Parent and modele:FindFirstChild("HumanoidRootPart")
	return racine ~= nil and test(racine.Position)
end

-- ===== L'île de départ =====
cylindre(120, 6, ORIGINE * CFrame.new(0, -3, 0), { Name = "Ile", Material = Enum.Material.Grass, Color = Color3.fromRGB(110, 200, 90) })
-- dessous de l'île : un vrai bloc de terre et de roche qui pend, en pointe, avec des racines
do
	local hasardIle = Random.new(77)
	local terre = { Color3.fromRGB(125, 90, 58), Color3.fromRGB(110, 78, 50), Color3.fromRGB(135, 100, 66) }
	local roche = { Color3.fromRGB(118, 112, 106), Color3.fromRGB(98, 94, 90), Color3.fromRGB(135, 128, 120) }
	-- bord de terre juste sous l'herbe, un peu irrégulier
	cylindre(118, 8, ORIGINE * CFrame.new(0, -9, 0), { Name = "TerreIle", Material = Enum.Material.Ground, Color = terre[1] })
	local COUCHES = 9
	for couche = 0, COUCHES - 1 do
		local f = couche / COUCHES
		local rayon = 56 * (1 - f) ^ 1.25
		local y = -13 - couche * 8.5
		-- coeur plein (caché par les rochers) pour qu'on ne voie jamais à travers
		cylindre(math.max(4, rayon * 1.6), 9, ORIGINE * CFrame.new(0, y, 0), { Name = "CoeurIle", Material = Enum.Material.Ground,
			Color = (f < 0.45 and terre[2] or roche[2]) })
		local nombre = math.max(4, math.floor(rayon / 3.2))
		for k = 1, nombre do
			local a = (k + hasardIle:NextNumber(-0.3, 0.3)) / nombre * math.pi * 2
			local r = rayon * hasardIle:NextNumber(0.78, 1.02)
			local taille = Vector3.new(hasardIle:NextNumber(7, 13), hasardIle:NextNumber(8, 12), hasardIle:NextNumber(7, 13)) * (1 - f * 0.45)
			local estRoche = hasardIle:NextNumber() < f * 1.3
			bloc({ Name = "RocheIle", Size = taille,
				CFrame = ORIGINE * CFrame.new(math.cos(a) * r, y + hasardIle:NextNumber(-2, 2), math.sin(a) * r)
					* CFrame.Angles(hasardIle:NextNumber(-0.35, 0.35), hasardIle:NextNumber(0, 6.28), hasardIle:NextNumber(-0.35, 0.35)),
				Material = estRoche and Enum.Material.Slate or Enum.Material.Ground,
				Color = (estRoche and roche or terre)[hasardIle:NextInteger(1, 3)] })
		end
	end
	-- grande pointe au bout, et des petites pointes autour
	local function pointe(position, largeur, longueur, couleur)
		for etage = 0, 3 do
			local l = largeur * (1 - etage / 4)
			bloc({ Name = "PointeIle", Size = Vector3.new(l, longueur / 4 + 0.5, l),
				CFrame = CFrame.new(position - Vector3.new(0, etage * longueur / 4, 0)) * CFrame.Angles(0, math.rad(45 * etage + 10), 0),
				Material = Enum.Material.Slate, Color = couleur })
		end
	end
	pointe((ORIGINE * CFrame.new(0, -13 - COUCHES * 8.5, 0)).Position, 9, 26, roche[2])
	for k = 1, 9 do
		local a = k / 9 * math.pi * 2 + hasardIle:NextNumber(-0.2, 0.2)
		local r = hasardIle:NextNumber(18, 42)
		local profondeur = -13 - (1 - r / 56) ^ 0.8 * COUCHES * 8.5 * 0.9
		pointe((ORIGINE * CFrame.new(math.cos(a) * r, profondeur, math.sin(a) * r)).Position, hasardIle:NextNumber(4, 6.5), hasardIle:NextNumber(10, 18),
			roche[hasardIle:NextInteger(1, 3)])
	end
	-- racines et lianes qui pendent du bord
	for k = 1, 26 do
		local a = hasardIle:NextNumber(0, math.pi * 2)
		local r = hasardIle:NextNumber(50, 58)
		local longueur = hasardIle:NextNumber(6, 18)
		local liane = hasardIle:NextNumber() < 0.5
		bloc({ Name = liane and "Liane" or "Racine", Size = Vector3.new(liane and 0.5 or 0.8, longueur, liane and 0.5 or 0.8),
			CFrame = ORIGINE * CFrame.new(math.cos(a) * r, -8 - longueur / 2, math.sin(a) * r) * CFrame.Angles(hasardIle:NextNumber(-0.15, 0.15), 0, hasardIle:NextNumber(-0.15, 0.15)),
			Material = liane and Enum.Material.Grass or Enum.Material.Wood,
			Color = liane and Color3.fromRGB(70, 150, 60) or Color3.fromRGB(95, 65, 40), CanCollide = false })
	end
	-- petite cascade qui tombe du bord de l'île
	local cascade = bloc({ Name = "Cascade", Size = Vector3.new(5, 60, 0.6), CFrame = ORIGINE * CFrame.new(0, -36, 59.5),
		Material = Enum.Material.Glass, Color = Color3.fromRGB(150, 215, 255), Transparency = 0.35, CanCollide = false })
	local ecume = Instance.new("ParticleEmitter")
	ecume.Color = ColorSequence.new(Color3.fromRGB(235, 248, 255))
	ecume.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 4) })
	ecume.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	ecume.Lifetime = NumberRange.new(1.5, 2.5)
	ecume.Speed = NumberRange.new(3, 6)
	ecume.Acceleration = Vector3.new(0, -20, 0)
	ecume.Rate = 20
	ecume.EmissionDirection = Enum.NormalId.Bottom
	ecume.Parent = cascade
	bloc({ Name = "Ruisseau", Size = Vector3.new(5, 0.2, 14), CFrame = ORIGINE * CFrame.new(0, 0.05, 53), Material = Enum.Material.Glass,
		Color = Color3.fromRGB(120, 200, 255), Transparency = 0.25, CanCollide = false })
end
cylindre(30, 0.4, ORIGINE * CFrame.new(0, 0.2, 0), { Name = "Place", Material = Enum.Material.Cobblestone, Color = Color3.fromRGB(200, 195, 185) })
-- fleurs et buissons tout autour
local hasard = Random.new(7)
for _ = 1, 40 do
	local a, r = hasard:NextNumber(0, math.pi * 2), hasard:NextNumber(18, 56)
	local position = ORIGINE * CFrame.new(math.cos(a) * r, 0, math.sin(a) * r)
	if hasard:NextNumber() < 0.5 then
		bloc({ Name = "Buisson", Shape = Enum.PartType.Ball, Size = Vector3.one * hasard:NextNumber(3, 5), CFrame = position * CFrame.new(0, 1, 0),
			Material = Enum.Material.Grass, Color = Color3.fromRGB(70, 160, 70), CanCollide = false })
	else
		bloc({ Name = "Fleur", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.9, CFrame = position * CFrame.new(0, 0.5, 0), Material = Enum.Material.SmoothPlastic,
			Color = Color3.fromHSV(hasard:NextNumber(), 0.55, 1), CanCollide = false })
	end
end
local depart = ORIGINE * CFrame.new(0, 0.5, 0)

-- vide sous l'île et les parcours : on revient au dernier drapeau
local reprise = {} -- [joueur] = { cf = dernier point de reprise, cle = parcours }
local enCours = {} -- [joueur] = clé du parcours en cours
local vide = bloc({ Name = "Vide", Size = Vector3.new(2048, 4, 2048), CFrame = ORIGINE * CFrame.new(0, -90, 0), Transparency = 1, CanCollide = false })
local tombe = {}
vide.Touched:Connect(function(partie)
	local joueur, modele = personnageDe(partie)
	if not joueur or tombe[joueur] then
		return
	end
	tombe[joueur] = true
	-- vraiment en train de tomber sous l'île (et pas juste téléporté vers sa base) ?
	local hauteurVide = vide.Position.Y
	if vraimentLa(modele, function(pos)
		return pos.Y < hauteurVide + 30 and pos.Y > hauteurVide - 150
	end) then
		teleporter(modele, (reprise[joueur] and reprise[joueur].cf) or depart)
	else
		-- il a quitté le parcours autrement : on oublie son drapeau
		reprise[joueur] = nil
	end
	tombe[joueur] = nil
end)

-- ===== Les 3 parcours =====
local function donnerRecompense(joueur, p)
	local fin = joueur:GetAttribute("Parcours_" .. p.cle) or 0
	local maintenant = os.time()
	if maintenant < fin then
		evFini:FireClient(joueur, p.cle, 0, 0, false, fin - maintenant)
		return
	end
	joueur:SetAttribute("Parcours_" .. p.cle, maintenant + ATTENTE)
	local revenu = joueur:GetAttribute("ArgentParSeconde") or 0
	-- l'argent par seconde compte déjà les bonus (rebirth, pass...) : on ne les remet que sur le minimum
	local gain = math.floor(math.max(p.minimum * Config.multiplicateur(joueur), revenu * p.secondes))
	local stats = joueur:FindFirstChild("leaderstats")
	if stats and stats:FindFirstChild("Argent") then
		stats.Argent.Value += gain
	end
	if p.boost > 0 then
		local actuel = math.max(joueur:GetAttribute("BoostArgent") or 0, workspace:GetServerTimeNow())
		joueur:SetAttribute("BoostArgent", actuel + p.boost)
	end
	evFini:FireClient(joueur, p.cle, gain, p.boost / 60, true, ATTENTE)
end

for i, p in PARCOURS do
	-- chaque parcours part du bord de l'île dans sa propre direction
	local angle = math.rad(-40 + (i - 1) * 40)
	local direction = CFrame.Angles(0, -angle, 0)
	local debut = ORIGINE * direction * CFrame.new(60, 0, 0)
	local hasardP = Random.new(100 + i)
	-- arche colorée à l'entrée du parcours
	for _, z in { -6, 6 } do
		bloc({ Name = "PilierArche", Size = Vector3.new(2, 14, 2), CFrame = ORIGINE * direction * CFrame.new(52, 7, z), Color = p.couleur, Material = Enum.Material.SmoothPlastic })
	end
	local fronton = bloc({ Name = "Fronton", Size = Vector3.new(2, 4, 16), CFrame = ORIGINE * direction * CFrame.new(52, 15, 0), Color = Color3.fromRGB(255, 250, 240) })
	panneau(fronton, Enum.NormalId.Left, p.nom, p.couleur)
	panneau(fronton, Enum.NormalId.Right, p.nom, p.couleur)
	-- chemin de pierre de la place du milieu jusqu'à l'arche
	bloc({ Name = "Chemin", Size = Vector3.new(38, 0.3, 8), CFrame = ORIGINE * direction * CFrame.new(33, 0.15, 0), Material = Enum.Material.Cobblestone,
		Color = Color3.fromRGB(200, 195, 185) })
	bloc({ Name = "BordChemin", Size = Vector3.new(38, 0.25, 9), CFrame = ORIGINE * direction * CFrame.new(33, 0.12, 0), Color = p.couleur:Lerp(Color3.new(1, 1, 1), 0.4) })
	-- plateformes
	local position = debut
	local hauteur = 0
	local cote = 0
	local plateformes = {}
	for k = 1, p.nombre do
		local ecart = hasardP:NextNumber(p.ecart[1], p.ecart[2])
		local taille = hasardP:NextNumber(p.taille[1], p.taille[2])
		-- parcours bien en ligne droite, d'un bout à l'autre (pas de plateforme décalée sur le côté)
		cote = 0
		hauteur += hasardP:NextNumber(-0.5, 1) * p.montee
		position = position * CFrame.new(ecart + taille / 2, 0, 0)
		local cf = CFrame.new((position * CFrame.new(0, hauteur, cote)).Position) * direction
		local teinte = p.couleur:Lerp(Color3.new(1, 1, 1), (k % 2) * 0.35)
		local plateforme
		local forme = hasardP:NextNumber()
		-- une seule ligne blanche d'un bout à l'autre, dans le sens du parcours (montre où aller)
		if forme < 0.3 then
			plateforme = cylindre(taille, 1.6, cf, { Name = "Plateforme", Color = teinte })
		else
			plateforme = bloc({ Name = "Plateforme", Size = Vector3.new(taille, 1.6, taille), CFrame = cf, Color = teinte })
		end
		bloc({ Name = "Ligne", Size = Vector3.new(taille - 0.1, 0.06, 0.7), CFrame = cf * CFrame.new(0, 0.82, 0), Color = Color3.fromRGB(255, 255, 255),
			CanCollide = false, CanQuery = false })
		table.insert(plateformes, plateforme)
		if k == 1 then
			-- en commençant un autre parcours, on oublie le drapeau de l'ancien
			plateforme.Touched:Connect(function(partie)
				local joueur = personnageDe(partie)
				if joueur and reprise[joueur] and reprise[joueur].cle ~= p.cle then
					reprise[joueur] = nil
				end
			end)
		end
		position = position * CFrame.new(taille / 2, 0, 0)
		-- pièges des parcours moyen et difficile
		local piege = k > 2 and k < p.nombre - 1 and hasardP:NextNumber() < p.pieges
		if piege then
			local sorte = hasardP:NextInteger(1, 3)
			if sorte == 1 then
				-- barre qui tourne : il faut sauter par-dessus
				local barre = bloc({ Name = "Tourniquet", Size = Vector3.new(taille + 3, 0.8, 0.8), CFrame = cf * CFrame.new(0, 1.8, 0), Color = Color3.fromRGB(255, 60, 70),
					Material = Enum.Material.Neon, CanCollide = false })
				barre:SetAttribute("Piege", true)
				local tour = TweenService:Create(barre, TweenInfo.new(i == 3 and 1.6 or 2.4, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
					{ CFrame = barre.CFrame * CFrame.Angles(0, math.rad(-179.9), 0) })
				tour:Play()
			elseif sorte == 2 then
				-- plateforme qui disparaît un moment
				task.spawn(function()
					local decalage = hasardP:NextNumber(0, 2)
					task.wait(decalage)
					while plateforme.Parent do
						task.wait(2.2)
						TweenService:Create(plateforme, TweenInfo.new(0.4), { Transparency = 0.8 }):Play()
						task.wait(0.4)
						plateforme.CanCollide = false
						task.wait(1.4)
						plateforme.CanCollide = true
						TweenService:Create(plateforme, TweenInfo.new(0.2), { Transparency = 0 }):Play()
					end
				end)
				plateforme.Material = Enum.Material.Glass
			else
				-- petits blocs de lave sur la plateforme
				for _ = 1, (i == 3 and 2 or 1) do
					local lave = bloc({ Name = "Lave", Size = Vector3.new(taille * 0.35, 0.3, taille * 0.35),
						CFrame = cf * CFrame.new(hasardP:NextNumber(-taille / 4, taille / 4), 0.9, hasardP:NextNumber(-taille / 4, taille / 4)),
						Color = Color3.fromRGB(255, 90, 30), Material = Enum.Material.Neon, CanCollide = false })
					lave:SetAttribute("Piege", true)
				end
			end
		end
		-- drapeau de reprise au milieu du parcours
		if k == math.floor(p.nombre / 2) then
			local mat = bloc({ Name = "Mat", Size = Vector3.new(0.4, 7, 0.4), CFrame = cf * CFrame.new(0, 4.3, 0), Color = Color3.fromRGB(240, 240, 240), CanCollide = false })
			local _ = mat
			local drapeau = bloc({ Name = "Drapeau", Size = Vector3.new(3, 2, 0.2), CFrame = cf * CFrame.new(1.7, 6.6, 0), Color = p.couleur, CanCollide = false })
			local _ = drapeau
			local zone = bloc({ Name = "Reprise", Size = Vector3.new(taille, 5, taille), CFrame = cf * CFrame.new(0, 3, 0), Transparency = 1, CanCollide = false })
			zone.Touched:Connect(function(partie)
				local joueur = personnageDe(partie)
				if joueur and not (reprise[joueur] and reprise[joueur].cf == cf) then
					reprise[joueur] = { cf = cf, cle = p.cle }
					evNotif:FireClient(joueur, "Drapeau atteint !")
				end
			end)
		end
	end
	-- arrivée : grand podium avec un drapeau doré
	position = position * CFrame.new(10, 0, 0)
	local cfFin = CFrame.new((position * CFrame.new(0, hauteur, 0)).Position) * direction
	cylindre(16, 2, cfFin, { Name = "Arrivee", Color = Color3.fromRGB(255, 220, 90), Material = Enum.Material.SmoothPlastic })
	cylindre(17, 0.5, cfFin * CFrame.new(0, -1.2, 0), { Name = "BordArrivee", Color = Color3.fromRGB(255, 255, 255), CanCollide = false })
	-- grand drapeau doré au centre, dans un cercle de lumière
	local or_ = Color3.fromRGB(255, 200, 50)
	cylindre(2.4, 1, cfFin * CFrame.new(0, 1.5, 0), { Name = "SocleDrapeau", Color = Color3.fromRGB(240, 235, 225) })
	cylindre(1.6, 0.6, cfFin * CFrame.new(0, 2.3, 0), { Name = "SocleDrapeau", Color = or_, Material = Enum.Material.Metal, Reflectance = 0.2 })
	bloc({ Name = "MatDore", Shape = Enum.PartType.Cylinder, Size = Vector3.new(16, 0.55, 0.55), CFrame = cfFin * CFrame.new(0, 10.5, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = or_, Material = Enum.Material.Metal, Reflectance = 0.25 })
	local boule = bloc({ Name = "BouleDrapeau", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.3, CFrame = cfFin * CFrame.new(0, 19, 0),
		Color = Color3.fromRGB(255, 230, 120), Material = Enum.Material.Neon })
	-- toile en plusieurs bandes qui ondulent (chaque bande décalée)
	local bandes = {}
	for i = 1, 6 do
		local bande = bloc({ Name = "ToileDrapeau", Size = Vector3.new(1.05, 4.2, 0.15), CFrame = cfFin * CFrame.new(0.3 + i, 16.2, 0),
			Color = (i % 2 == 0) and or_ or Color3.fromRGB(255, 215, 90), Material = Enum.Material.SmoothPlastic, CanCollide = false })
		bandes[i] = bande
	end
	local etoile = bloc({ Name = "EtoileDrapeau", Size = Vector3.new(2, 2, 0.2), CFrame = cfFin * CFrame.new(3.8, 16.2, 0) * CFrame.Angles(0, 0, math.rad(45)),
		Color = Color3.fromRGB(255, 255, 240), Material = Enum.Material.Neon, CanCollide = false })
	task.spawn(function()
		local t = 0
		while dossier.Parent do
			t += task.wait(0.05)
			for i, bande in bandes do
				local onde = math.sin(t * 4 - i * 0.8) * 0.18 * i
				bande.CFrame = cfFin * CFrame.new(0.3 + i, 16.2, onde) * CFrame.Angles(0, math.sin(t * 4 - i * 0.8) * 0.25, 0)
			end
			etoile.CFrame = cfFin * CFrame.new(3.8, 16.2, math.sin(t * 4 - 3.2) * 0.6) * CFrame.Angles(0, 0, math.rad(45))
		end
	end)
	-- cercle doré au sol qui marque la zone d'arrivée
	cylindre(13, 0.12, cfFin * CFrame.new(0, 1.06, 0), { Name = "CercleArrivee", Color = Color3.fromRGB(255, 225, 110), Material = Enum.Material.Neon,
		Transparency = 0.35, CanCollide = false })
	cylindre(11.6, 0.14, cfFin * CFrame.new(0, 1.07, 0), { Name = "CercleArrivee", Color = Color3.fromRGB(255, 220, 90), CanCollide = false })
	local halo = bloc({ Name = "HaloArrivee", Shape = Enum.PartType.Cylinder, Size = Vector3.new(10, 13, 13),
		CFrame = cfFin * CFrame.new(0, 6, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 230, 130), Material = Enum.Material.ForceField,
		Transparency = 0.2, CanCollide = false, CanQuery = false })
	local _ = halo
	local paillettes = Instance.new("ParticleEmitter")
	paillettes.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	paillettes.Color = ColorSequence.new(Color3.fromRGB(255, 225, 110))
	paillettes.LightEmission = 1
	paillettes.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
	paillettes.Lifetime = NumberRange.new(1.2, 2)
	paillettes.Speed = NumberRange.new(2, 5)
	paillettes.Rate = 25
	paillettes.SpreadAngle = Vector2.new(25, 25)
	paillettes.Parent = boule
	local lumiere = Instance.new("PointLight")
	lumiere.Color = Color3.fromRGB(255, 220, 120)
	lumiere.Range = 24
	lumiere.Brightness = 2
	lumiere.Parent = boule
	local zoneFin = bloc({ Name = "ZoneArrivee", Size = Vector3.new(14, 8, 14), CFrame = cfFin * CFrame.new(0, 4, 0), Transparency = 1, CanCollide = false })
	local dejaTouche = {}
	zoneFin.Touched:Connect(function(partie)
		local joueur, modele = personnageDe(partie)
		if not joueur or dejaTouche[joueur] then
			return
		end
		dejaTouche[joueur] = true
		donnerRecompense(joueur, p)
		reprise[joueur] = nil
		enCours[joueur] = nil
		task.delay(1.5, function()
			dejaTouche[joueur] = nil
			if modele.Parent then
				teleporter(modele, depart)
			end
		end)
	end)
	-- panneau à l'entrée avec le temps d'attente (mis à jour côté joueur)
	local repereP = ORIGINE * direction * CFrame.new(44, 0, -15)
	for _, z in { -3.2, 3.2 } do
		bloc({ Name = "PiquetPanneau", Size = Vector3.new(0.5, 5.4, 0.5), CFrame = repereP * CFrame.new(0, 2.5, z), Color = Color3.fromRGB(140, 95, 60),
			Material = Enum.Material.Wood })
	end
	bloc({ Name = "CadrePanneau", Size = Vector3.new(0.5, 3.6, 7.4), CFrame = repereP * CFrame.new(0, 3.6, 0), Color = Color3.fromRGB(120, 80, 50), Material = Enum.Material.Wood })
	local poteau = bloc({ Name = "PanneauParcours", Size = Vector3.new(0.6, 3, 6.8), CFrame = repereP * CFrame.new(0, 3.6, 0), Color = Color3.fromRGB(255, 250, 240) })
	poteau:SetAttribute("Parcours", p.cle)
	local texteP = p.nom .. "\n" .. (p.boost > 0 and ("Argent + boost x2 " .. (p.boost / 60) .. " min") or "Un peu d'argent")
	panneau(poteau, Enum.NormalId.Left, texteP, p.couleur)
	panneau(poteau, Enum.NormalId.Right, texteP, p.couleur)
end

-- pièges : on revient au dernier drapeau (ou au début du parcours)
for _, objet in dossier:GetDescendants() do
	if objet:IsA("BasePart") and objet:GetAttribute("Piege") then
		local touche = {}
		objet.Touched:Connect(function(partie)
			local joueur, modele = personnageDe(partie)
			if not joueur or touche[joueur] then
				return
			end
			touche[joueur] = true
			if vraimentLa(modele, function(pos)
				return (pos - objet.Position).Magnitude < math.max(objet.Size.X, objet.Size.Z) + 6
			end) then
				teleporter(modele, (reprise[joueur] and reprise[joueur].cf) or depart)
			end
			touche[joueur] = nil
		end)
	end
end

-- ===== Portails =====
local function hauteurPlace()
	while workspace:GetAttribute("HauteurPlace") == nil do
		task.wait(0.1)
	end
	return workspace:GetAttribute("HauteurPlace")
end

-- un beau portail rond : anneau en pierre, tourbillon lumineux, petites lumières qui tournent
local function creerPortail(cf, couleur, texte, parent)
	local modele = Instance.new("Model")
	modele.Name = "Portail"
	local function morceau(props)
		props.Parent = modele
		return bloc(props)
	end
	morceau({ Name = "Socle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 16, 16), CFrame = cf * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.Marble, Color = Color3.fromRGB(235, 230, 222) })
	local segments = 24
	for k = 0, segments - 1 do
		local a = (k + 0.5) / segments * math.pi * 2
		morceau({ Name = "Anneau", Size = Vector3.new(1.6, 2 * math.pi * 6.5 / segments + 0.15, 1.8), CFrame = cf * CFrame.new(math.cos(a) * 6.5, 8 + math.sin(a) * 6.5, 0) * CFrame.Angles(0, 0, a),
			Material = Enum.Material.Slate, Color = Color3.fromRGB(120, 115, 130) })
		if k % 3 == 0 then
			morceau({ Name = "Gemme", Size = Vector3.new(0.8, 0.8, 2), CFrame = cf * CFrame.new(math.cos(a) * 6.5, 8 + math.sin(a) * 6.5, 0) * CFrame.Angles(0, 0, a + math.pi / 4),
				Material = Enum.Material.Neon, Color = couleur, CanCollide = false })
		end
	end
	local disque = morceau({ Name = "Tourbillon", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 12, 12), CFrame = cf * CFrame.new(0, 8, 0) * CFrame.Angles(0, math.rad(90), 0),
		Material = Enum.Material.Neon, Color = couleur, Transparency = 0.35, CanCollide = false })
	local particules = Instance.new("ParticleEmitter")
	particules.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	particules.Color = ColorSequence.new(couleur:Lerp(Color3.new(1, 1, 1), 0.4))
	particules.LightEmission = 1
	particules.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	particules.Lifetime = NumberRange.new(1, 1.8)
	particules.Speed = NumberRange.new(1, 3)
	particules.Rate = 18
	particules.SpreadAngle = Vector2.new(60, 60)
	particules.Parent = disque
	local lumiere = Instance.new("PointLight")
	lumiere.Color = couleur
	lumiere.Range = 20
	lumiere.Brightness = 2
	lumiere.Parent = disque
	TweenService:Create(disque, TweenInfo.new(4, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { CFrame = disque.CFrame * CFrame.Angles(math.rad(-179.9), 0, 0) }):Play()
	local enseigne = morceau({ Name = "Enseigne", Size = Vector3.new(12, 2.6, 0.6), CFrame = cf * CFrame.new(0, 16.5, 0), Color = Color3.fromRGB(60, 45, 90) })
	panneau(enseigne, Enum.NormalId.Front, texte, couleur:Lerp(Color3.new(1, 1, 1), 0.3))
	panneau(enseigne, Enum.NormalId.Back, texte, couleur:Lerp(Color3.new(1, 1, 1), 0.3))
	local zone = morceau({ Name = "ZonePortail", Size = Vector3.new(10, 12, 3), CFrame = cf * CFrame.new(0, 8, 0), Transparency = 1, CanCollide = false })
	modele.Parent = parent or dossier
	return zone
end

task.spawn(function()
	local sol = hauteurPlace()
	-- sur le bord de la place, dans un emplacement comme les autres stands (à côté de la roue)
	local angle = math.rad(292.5)
	local position = Vector3.new(math.sin(angle) * 100, sol, math.cos(angle) * 100)
	local cfPlace = CFrame.lookAt(position, Vector3.new(0, sol, 0))
	local zoneAller = creerPortail(cfPlace, Color3.fromRGB(150, 110, 255), "PARCOURS", workspace)
	local retourPlace = cfPlace * CFrame.new(0, 1, -8)
	-- portail de retour sur l'île
	bloc({ Name = "Chemin", Size = Vector3.new(26, 0.3, 8), CFrame = ORIGINE * CFrame.new(-27, 0.15, 0), Material = Enum.Material.Cobblestone,
		Color = Color3.fromRGB(200, 195, 185) })
	bloc({ Name = "BordChemin", Size = Vector3.new(26, 0.25, 9), CFrame = ORIGINE * CFrame.new(-27, 0.12, 0), Color = Color3.fromRGB(150, 210, 255) })
	local zoneRetour = creerPortail(ORIGINE * CFrame.new(-40, 0, 0) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(90, 200, 255), "RETOUR")
	local pause = {}
	local function passage(zone, cible, message)
		zone.Touched:Connect(function(partie)
			local joueur, modele = personnageDe(partie)
			if not joueur or pause[joueur] then
				return
			end
			pause[joueur] = true
			reprise[joueur] = nil
			teleporter(modele, cible)
			if message then
				evNotif:FireClient(joueur, message)
			end
			task.delay(2, function()
				pause[joueur] = nil
			end)
		end)
	end
	passage(zoneAller, depart * CFrame.new(-20, 0, 0) * CFrame.Angles(0, math.rad(-90), 0), "Bienvenue sur l'île des parcours ! Choisis : facile, moyen ou difficile.")
	passage(zoneRetour, retourPlace, nil)
end)

Players.PlayerRemoving:Connect(function(joueur)
	reprise[joueur] = nil
	enCours[joueur] = nil
end)
