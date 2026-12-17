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
-- l'île des parcours : très loin de la carte et dans le ciel, pour qu'on ne la voie jamais d'en bas
local ORIGINE = CFrame.new(6000, 600, 0)
workspace:SetAttribute("OrigineParcours", ORIGINE.Position)
local ROUGE_PIEGE = Color3.fromRGB(255, 35, 45) -- tous les pièges ont exactement ce rouge, lumineux
local evTransition = remotes:FindFirstChild("TransitionParcours") or Instance.new("RemoteEvent")
evTransition.Name = "TransitionParcours" -- serveur -> joueur : "debut" (l'écran se voile) puis "fin" (il revient)
evTransition.Parent = remotes
local evMort = remotes:FindFirstChild("ParcoursMort") or Instance.new("RemoteEvent")
evMort.Name = "ParcoursMort" -- serveur -> joueur : tu es tombé ou tu as touché un piège (bruitage)
evMort.Parent = remotes

local PARCOURS = {
	{ cle = "facile", nom = "FACILE", couleur = Color3.fromRGB(110, 220, 120), nombre = 14, ecart = { 5, 7 }, taille = { 14, 18 }, montee = 1,
		pieges = 0, minimum = 2000, secondes = 120, boost = 0 },
	{ cle = "moyen", nom = "MOYEN", couleur = Color3.fromRGB(255, 180, 60), nombre = 18, ecart = { 6, 8.5 }, taille = { 11, 14 }, montee = 1.3,
		pieges = 0.35, minimum = 10000, secondes = 300, boost = 300 },
	{ cle = "difficile", nom = "DIFFICILE", couleur = Color3.fromRGB(240, 80, 90), nombre = 22, ecart = { 7.5, 10 }, taille = { 8, 11 }, montee = 1.5,
		pieges = 0.55, minimum = 50000, secondes = 900, boost = 900 },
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
end
cylindre(30, 0.4, ORIGINE * CFrame.new(0, 0.2, 0), { Name = "Place", Material = Enum.Material.Cobblestone, Color = Color3.fromRGB(200, 195, 185) })
-- fleurs et buissons tout autour
local hasard = Random.new(7)
-- angles des chemins (les trois parcours et le portail de retour) : rien n'y pousse
local ANGLES_CHEMINS = { math.rad(40), 0, math.rad(-40), math.pi }
local function surUnCheminIle(a, r)
	for _, c in ANGLES_CHEMINS do
		local ecart = math.abs((a - c + math.pi) % (2 * math.pi) - math.pi)
		if math.sin(math.min(ecart, math.pi / 2)) * r < 9 and ecart < math.pi / 2 then
			return true
		end
	end
	return r < 18
end
for _ = 1, 60 do
	local a, r = hasard:NextNumber(0, math.pi * 2), hasard:NextNumber(18, 56)
	if surUnCheminIle(a, r) then
		continue
	end
	local position = ORIGINE * CFrame.new(math.cos(a) * r, 0, math.sin(a) * r)
	if hasard:NextNumber() < 0.5 then
		bloc({ Name = "Buisson", Shape = Enum.PartType.Ball, Size = Vector3.one * hasard:NextNumber(3, 5), CFrame = position * CFrame.new(0, 1, 0),
			Material = Enum.Material.Grass, Color = Color3.fromRGB(70, 160, 70), CanCollide = false })
	else
		bloc({ Name = "Fleur", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.9, CFrame = position * CFrame.new(0, 0.5, 0), Material = Enum.Material.SmoothPlastic,
			Color = Color3.fromHSV(hasard:NextNumber(), 0.55, 1), CanCollide = false })
	end
end
-- ===== Décor de l'île : rebord d'herbe, muret de pierre, barrière en cercle, tes fleurs, arbres et poteaux de lumière,
-- un ruisseau qui finit en cascade, et de petites îles qui flottent autour =====
cylindre(124, 1.2, ORIGINE * CFrame.new(0, -0.9, 0), { Name = "RebordHerbe", Material = Enum.Material.LeafyGrass, Color = Color3.fromRGB(88, 170, 72) })
do
	local hasardDeco = Random.new(31)
	-- petites pierres plates tout le long du bord (le bord n'est plus une coupe nette)
	for k = 0, 71 do
		local a = k / 72 * math.pi * 2
		local r = 60.3 + hasardDeco:NextNumber(-0.4, 0.4)
		bloc({ Name = "PierreBord", Size = Vector3.new(hasardDeco:NextNumber(4.2, 5.6), hasardDeco:NextNumber(1, 1.6), hasardDeco:NextNumber(2.2, 3)),
			CFrame = ORIGINE * CFrame.new(math.cos(a) * r, -0.2, math.sin(a) * r) * CFrame.Angles(0, -a + math.pi / 2, 0) * CFrame.Angles(hasardDeco:NextNumber(-0.08, 0.08), 0, 0),
			Material = Enum.Material.Slate, Color = Color3.fromRGB(150, 146, 140):Lerp(Color3.fromRGB(120, 116, 112), hasardDeco:NextNumber()) })
	end
	-- barrière en bois en cercle (ouverte aux chemins des parcours et au portail)
	local BOIS = Color3.fromRGB(140, 98, 60)
	local RAYON_BARRIERE = 56.5
	local NOMBRE = 64
	for k = 0, NOMBRE - 1 do
		local a1, a2 = k / NOMBRE * math.pi * 2, (k + 1) / NOMBRE * math.pi * 2
		local milieu = (a1 + a2) / 2
		local surRuisseau = math.abs(milieu - math.rad(90)) < 0.09
		if not surRuisseau and not surUnCheminIle(milieu, RAYON_BARRIERE) and not surUnCheminIle(a1, RAYON_BARRIERE) and not surUnCheminIle(a2, RAYON_BARRIERE) then
			local p1 = ORIGINE * Vector3.new(math.cos(a1) * RAYON_BARRIERE, 0, math.sin(a1) * RAYON_BARRIERE)
			local p2 = ORIGINE * Vector3.new(math.cos(a2) * RAYON_BARRIERE, 0, math.sin(a2) * RAYON_BARRIERE)
			for _, pt in { p1, p2 } do
				bloc({ Name = "PoteauBarriere", Size = Vector3.new(0.7, 3.6, 0.7), CFrame = CFrame.new(pt + Vector3.new(0, 1.8, 0)), Material = Enum.Material.Wood, Color = BOIS })
				bloc({ Name = "ChapeauBarriere", Size = Vector3.new(0.9, 0.3, 0.9), CFrame = CFrame.new(pt + Vector3.new(0, 3.7, 0)), Material = Enum.Material.Wood,
					Color = BOIS:Lerp(Color3.new(0, 0, 0), 0.2) })
			end
			for _, y in { 1.4, 2.9 } do
				local cf = CFrame.lookAt((p1 + p2) / 2 + Vector3.new(0, y, 0), p2 + Vector3.new(0, y, 0))
				bloc({ Name = "LisseBarriere", Size = Vector3.new(0.3, 0.45, (p2 - p1).Magnitude + 0.2), CFrame = cf, Material = Enum.Material.Wood, Color = BOIS })
			end
		end
	end

	-- tes packs (fleurs, arbres, poteaux de lumière), pris tels quels dans ServerStorage
	local function modelesPack(mots)
		local liste = {}
		for _, lieu in { game:GetService("ServerStorage"), workspace } do
			for _, pack in lieu:GetChildren() do
				local nom = string.lower(pack.Name)
				local garde = false
				for _, mot in mots do
					if nom:find(mot, 1, true) then
						garde = true
					end
				end
				if garde then
					for _, d in pack:GetDescendants() do
						if d:IsA("Model") and d:FindFirstChildWhichIsA("BasePart", true) and not d:FindFirstAncestorWhichIsA("Model") then
							table.insert(liste, d)
						elseif d:IsA("Model") and d:FindFirstChildWhichIsA("BasePart", true) and d.Parent == pack then
							table.insert(liste, d)
						end
					end
					if #liste == 0 and pack:IsA("Model") then
						table.insert(liste, pack)
					end
				end
			end
		end
		return liste
	end
	local function poser(source, position, hauteur, rotation)
		local m = source:Clone()
		for _, d in m:GetDescendants() do
			if d:IsA("LuaSourceContainer") or d:IsA("Sound") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanTouch = false
				d.CastShadow = false
			end
		end
		local _, taille = m:GetBoundingBox()
		pcall(function()
			m:ScaleTo(m:GetScale() * hauteur / math.max(taille.Y, 0.05))
		end)
		m:PivotTo(CFrame.new(m:GetPivot().Position) * CFrame.Angles(0, rotation or 0, 0) * (m:GetPivot() - m:GetPivot().Position))
		local boite, t2 = m:GetBoundingBox()
		m:PivotTo(m:GetPivot() + (position - (boite.Position - Vector3.new(0, t2.Y / 2, 0))))
		m.Parent = dossier
		return m
	end
	task.spawn(function()
		task.wait(3) -- les packs sont rangés dans ServerStorage au démarrage
		local fleurs = modelesPack({ "fleur", "flower" })
		local arbres = modelesPack({ "arbre", "tree" })
		local poteaux = modelesPack({ "lamp", "lampe", "lampadaire", "lantern", "lanterne" })
		-- massifs de fleurs le long de la barrière et autour de la place
		if #fleurs > 0 then
			for k = 1, 90 do
				local a, r = hasardDeco:NextNumber(0, math.pi * 2), (k % 3 == 0) and hasardDeco:NextNumber(17, 22) or hasardDeco:NextNumber(46, 54)
				if not surUnCheminIle(a, r) then
					poser(fleurs[hasardDeco:NextInteger(1, #fleurs)], ORIGINE * Vector3.new(math.cos(a) * r, 0, math.sin(a) * r), hasardDeco:NextNumber(1.3, 2.2),
						hasardDeco:NextNumber(0, 6.28))
				end
			end
		end
		-- quelques arbres entre les chemins
		if #arbres > 0 then
			for _, a in { math.rad(20), math.rad(-20), math.rad(70), math.rad(-70), math.rad(110), math.rad(-110), math.rad(145), math.rad(-145) } do
				local r = hasardDeco:NextNumber(38, 47)
				if not surUnCheminIle(a, r) then
					poser(arbres[hasardDeco:NextInteger(1, #arbres)], ORIGINE * Vector3.new(math.cos(a) * r, 0, math.sin(a) * r), hasardDeco:NextNumber(16, 22),
						hasardDeco:NextNumber(0, 6.28))
				end
			end
		end
		-- tes poteaux de lumière de chaque côté de chaque chemin, à l'entrée de la place
		if #poteaux > 0 then
			local k = 0
			for _, c in ANGLES_CHEMINS do
				for _, cote in { -1, 1 } do
					k += 1
					local a = c + cote * math.rad(26)
					local m = poser(poteaux[(k - 1) % #poteaux + 1], ORIGINE * Vector3.new(math.cos(a) * 24, 0, math.sin(a) * 24), 12, -a)
					for _, d in m:GetDescendants() do
						if d:IsA("Light") then
							d.Enabled = true
							d.Color = Color3.fromRGB(255, 246, 232) -- blanc, pas orange
						elseif d:IsA("BasePart") and d.Material == Enum.Material.Neon then
							d.Color = Color3.fromRGB(255, 246, 232)
						end
					end
				end
			end
		end
	end)

	-- petit ruisseau qui traverse l'herbe et tombe de l'île en cascade (côté sans chemin)
	local aEau = math.rad(90)
	local versBord = Vector3.new(math.cos(aEau), 0, math.sin(aEau))
	local EAU = Color3.fromRGB(90, 180, 255)
	bloc({ Name = "Ruisseau", Size = Vector3.new(4.5, 0.3, 30), CFrame = CFrame.lookAt(ORIGINE.Position + versBord * 46 + Vector3.new(0, 0.05, 0), ORIGINE.Position + versBord * 70),
		Material = Enum.Material.Glass, Color = EAU, Transparency = 0.25, CanCollide = false })
	for _, cote in { -1, 1 } do
		bloc({ Name = "BordRuisseau", Size = Vector3.new(1, 0.6, 30), CFrame = CFrame.lookAt(ORIGINE.Position + versBord * 46, ORIGINE.Position + versBord * 70) * CFrame.new(cote * 2.7, 0.1, 0),
			Material = Enum.Material.Slate, Color = Color3.fromRGB(130, 126, 120) })
	end
	local cascade = bloc({ Name = "Cascade", Size = Vector3.new(4.5, 70, 0.6), CFrame = CFrame.lookAt(ORIGINE.Position + versBord * 61.2 + Vector3.new(0, -35, 0),
		ORIGINE.Position + versBord * 80 + Vector3.new(0, -35, 0)), Material = Enum.Material.Glass, Color = EAU, Transparency = 0.3, CanCollide = false })
	local brume = Instance.new("ParticleEmitter")
	brume.Texture = "rbxasset://textures/particles/smoke_main.dds"
	brume.Color = ColorSequence.new(Color3.fromRGB(235, 245, 255))
	brume.Size = NumberSequence.new(3, 8)
	brume.Transparency = NumberSequence.new(0.6, 1)
	brume.Lifetime = NumberRange.new(1.5, 2.5)
	brume.Speed = NumberRange.new(2, 4)
	brume.Rate = 12
	brume.EmissionDirection = Enum.NormalId.Bottom
	brume.Parent = cascade

	-- petites îles qui flottent autour (juste pour le décor)
	for k, a in { math.rad(100), math.rad(135), math.rad(225), math.rad(260) } do
		local r = 92 + k * 6
		local centre = ORIGINE * CFrame.new(math.cos(a) * r, -6 + (k % 2) * 14, math.sin(a) * r)
		local d = 16 + (k % 2) * 6
		cylindre(d, 2.4, centre, { Name = "Ilot", Material = Enum.Material.Grass, Color = Color3.fromRGB(110, 200, 90), CanCollide = false })
		for e = 1, 4 do
			local l = d * (1 - e * 0.2)
			bloc({ Name = "DessousIlot", Size = Vector3.new(l, 4, l), CFrame = centre * CFrame.new(0, -1.2 - e * 3.4, 0) * CFrame.Angles(0, e * 0.7, 0),
				Material = e < 2 and Enum.Material.Ground or Enum.Material.Slate, Color = e < 2 and Color3.fromRGB(120, 86, 56) or Color3.fromRGB(118, 112, 106), CanCollide = false })
		end
		for _ = 1, 4 do
			bloc({ Name = "BuissonIlot", Shape = Enum.PartType.Ball, Size = Vector3.one * hasardDeco:NextNumber(2.5, 4), Material = Enum.Material.Grass,
				Color = Color3.fromRGB(70, 160, 70), CanCollide = false,
				CFrame = centre * CFrame.new(hasardDeco:NextNumber(-d / 3, d / 3), 1.6, hasardDeco:NextNumber(-d / 3, d / 3)) })
		end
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
		evMort:FireClient(joueur)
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
	-- arche colorée à l'entrée du parcours : deux piliers avec socle et chapeau, un fronton posé PILE dessus
	-- (aussi large que les piliers, il ne dépasse plus), et sous le fronton une planche suspendue avec la récompense
	local cfArche = ORIGINE * direction * CFrame.new(52, 0, 0)
	local clair = p.couleur:Lerp(Color3.new(1, 1, 1), 0.35)
	local fonce = p.couleur:Lerp(Color3.new(0, 0, 0), 0.35)
	for _, z in { -6, 6 } do
		bloc({ Name = "SoclePilierArche", Size = Vector3.new(3, 1, 3), CFrame = cfArche * CFrame.new(0, 0.5, z), Color = fonce, Material = Enum.Material.SmoothPlastic })
		bloc({ Name = "PilierArche", Size = Vector3.new(2, 12, 2), CFrame = cfArche * CFrame.new(0, 7, z), Color = p.couleur, Material = Enum.Material.SmoothPlastic })
	end
	-- fronton : de z = -7 à 7 (bords extérieurs des piliers), du haut des piliers (13) jusqu'à 17.4
	bloc({ Name = "CadreFronton", Size = Vector3.new(2.2, 4.4, 14), CFrame = cfArche * CFrame.new(0, 15.2, 0), Color = fonce, Material = Enum.Material.SmoothPlastic })
	local fronton = bloc({ Name = "Fronton", Size = Vector3.new(2.4, 3.6, 13), CFrame = cfArche * CFrame.new(0, 15.2, 0), Color = Color3.fromRGB(255, 250, 240) })
	panneau(fronton, Enum.NormalId.Left, p.nom, p.couleur)
	panneau(fronton, Enum.NormalId.Right, p.nom, p.couleur)
	bloc({ Name = "ToitFronton", Size = Vector3.new(3, 0.6, 15), CFrame = cfArche * CFrame.new(0, 17.7, 0), Color = clair, Material = Enum.Material.SmoothPlastic })
	-- planche de récompense, suspendue sous le fronton par deux chaînes (on passe dessous)
	for _, z in { -3.5, 3.5 } do
		bloc({ Name = "ChaineRecompense", Size = Vector3.new(0.25, 1.2, 0.25), CFrame = cfArche * CFrame.new(0, 12.4, z), Color = Color3.fromRGB(90, 85, 95),
			Material = Enum.Material.Metal, CanCollide = false })
	end
	bloc({ Name = "CadreRecompense", Size = Vector3.new(0.5, 2.6, 9.4), CFrame = cfArche * CFrame.new(0, 10.6, 0), Color = Color3.fromRGB(120, 80, 50),
		Material = Enum.Material.Wood, CanCollide = false })
	-- chemin de pierre de la place du milieu jusqu'à l'arche
	bloc({ Name = "Chemin", Size = Vector3.new(38, 0.3, 8), CFrame = ORIGINE * direction * CFrame.new(33, 0.15, 0), Material = Enum.Material.Cobblestone,
		Color = Color3.fromRGB(200, 195, 185) })
	bloc({ Name = "BordChemin", Size = Vector3.new(38, 0.25, 9), CFrame = ORIGINE * direction * CFrame.new(33, 0.12, 0), Color = p.couleur:Lerp(Color3.new(1, 1, 1), 0.4) })
	-- plateformes : grandes, propres (un bord plus foncé dessous), qui montent et descendent
	local position = debut
	local hauteur = 0
	local plateformes = {}
	local milieu = math.floor(p.nombre / 2)
	-- profil de hauteur : des montées, des descentes et des paliers, différent pour chaque parcours
	local pente = 0
	for k = 1, p.nombre do
		local ecart = hasardP:NextNumber(p.ecart[1], p.ecart[2])
		local taille = hasardP:NextNumber(p.taille[1], p.taille[2])
		if k % 4 == 1 then
			pente = hasardP:NextNumber(-1, 1.6) -- nouvelle section : ça monte ou ça descend
		end
		hauteur += (pente * 2.2 + hasardP:NextNumber(-0.6, 0.6)) * p.montee
		hauteur = math.clamp(hauteur, -14, 40)
		local cote = math.sin(k * 0.9 + i) * (i == 1 and 2 or 4) -- léger zigzag
		-- pièges des parcours moyen et difficile (jamais sur le drapeau ni juste à côté), choisis avant de poser la plateforme
		local piege = k > 2 and k < p.nombre - 1 and math.abs(k - milieu) > 1 and hasardP:NextNumber() < p.pieges
		local sorte = piege and hasardP:NextInteger(1, 3) or 0
		if sorte == 1 then
			-- la plateforme de la barre qui tourne est plus grande : on a la place de sauter et d'atterrir
			-- (la suite du parcours se décale toute seule, l'écart avec les voisines reste le même)
			taille += i == 3 and 6 or 4
		end
		position = position * CFrame.new(ecart + taille / 2, 0, 0)
		local cf = CFrame.new((position * CFrame.new(0, hauteur, cote)).Position) * direction
		local teinte = p.couleur:Lerp(Color3.new(1, 1, 1), (k % 2) * 0.3)
		local rond = hasardP:NextNumber() < 0.35
		local plateforme, dessous
		if rond then
			plateforme = cylindre(taille, 1.6, cf, { Name = "Plateforme", Color = teinte })
			dessous = cylindre(taille - 1.2, 1, cf * CFrame.new(0, -1.1, 0), { Name = "DessousPlateforme", Color = p.couleur:Lerp(Color3.new(0, 0, 0), 0.35), CanCollide = false })
		else
			plateforme = bloc({ Name = "Plateforme", Size = Vector3.new(taille, 1.6, taille), CFrame = cf, Color = teinte })
			dessous = bloc({ Name = "DessousPlateforme", Size = Vector3.new(taille - 1.2, 1, taille - 1.2), CFrame = cf * CFrame.new(0, -1.1, 0),
				Color = p.couleur:Lerp(Color3.new(0, 0, 0), 0.35), CanCollide = false })
		end
		table.insert(plateformes, plateforme)
		if k == 1 then
			-- en commençant un autre parcours, on oublie le drapeau de l'ancien
			plateforme.Touched:Connect(function(partie)
				local joueur = personnageDe(partie)
				if joueur and reprise[joueur] and reprise[joueur].cle ~= p.cle then
					reprise[joueur] = nil
				end
				-- anti-triche : on note quand le joueur a commencé CE parcours (il faut le faire pour gagner)
				if joueur and not (enCours[joueur] and enCours[joueur].cle == p.cle) then
					enCours[joueur] = { cle = p.cle, debut = os.clock() }
				end
			end)
		end
		position = position * CFrame.new(taille / 2, 0, 0)
		if piege then
			if sorte == 1 then
				-- barre rouge lumineuse qui tourne : il faut sauter par-dessus
				local barre = bloc({ Name = "Tourniquet", Size = Vector3.new(taille + 2, 0.9, 0.9), CFrame = cf * CFrame.new(0, 2, 0), Color = ROUGE_PIEGE,
					Material = Enum.Material.Neon, CanCollide = false })
				barre:SetAttribute("Piege", true)
				bloc({ Name = "AxeTourniquet", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.2, 1.6, 1.6), CFrame = cf * CFrame.new(0, 1.6, 0) * CFrame.Angles(0, 0, math.rad(90)),
					Color = Color3.fromRGB(60, 55, 70), Material = Enum.Material.Metal, CanCollide = false })
				local tour = TweenService:Create(barre, TweenInfo.new(i == 3 and 2.1 or 2.6, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
					{ CFrame = barre.CFrame * CFrame.Angles(0, math.rad(-179.9), 0) })
				tour:Play()
			elseif sorte == 2 then
				dessous:Destroy()
				-- plateforme de verre qui disparaît un moment
				task.spawn(function()
					task.wait(hasardP:NextNumber(0, 2))
					while plateforme.Parent do
						task.wait(2.4)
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
				dessous:Destroy()
				-- plateforme qui monte et descend (il faut sauter au bon moment)
				local va = TweenService:Create(plateforme, TweenInfo.new(i == 3 and 1.8 or 2.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
					{ CFrame = plateforme.CFrame + Vector3.new(0, i == 3 and 6 or 4, 0) })
				va:Play()
			end
		end
		-- drapeau de reprise au milieu du parcours (sur une plateforme sans piège)
		if k == milieu then
			bloc({ Name = "Mat", Size = Vector3.new(0.4, 7, 0.4), CFrame = cf * CFrame.new(-taille / 2 + 1.2, 4.3, -taille / 2 + 1.2), Color = Color3.fromRGB(240, 240, 240), CanCollide = false })
			bloc({ Name = "Drapeau", Size = Vector3.new(3, 2, 0.2), CFrame = cf * CFrame.new(-taille / 2 + 2.9, 6.6, -taille / 2 + 1.2), Color = p.couleur, CanCollide = false })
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
	-- arrivée : juste une grande zone au sol, dorée et lumineuse
	position = position * CFrame.new(12, 0, 0)
	local cfFin = CFrame.new((position * CFrame.new(0, hauteur, 0)).Position) * direction
	cylindre(20, 1.6, cfFin, { Name = "Arrivee", Color = Color3.fromRGB(255, 225, 120), Material = Enum.Material.SmoothPlastic })
	cylindre(14, 0.1, cfFin * CFrame.new(0, 0.82, 0), { Name = "CercleArrivee", Color = Color3.fromRGB(255, 210, 70), Material = Enum.Material.Neon,
		CanCollide = false, CanQuery = false })
	cylindre(12.6, 0.12, cfFin * CFrame.new(0, 0.83, 0), { Name = "CercleArrivee", Color = Color3.fromRGB(255, 235, 150), CanCollide = false, CanQuery = false })
	local zoneFin = bloc({ Name = "ZoneArrivee", Size = Vector3.new(14, 6, 14), CFrame = cfFin * CFrame.new(0, 3.5, 0), Transparency = 1, CanCollide = false })
	local dejaTouche = {}
	zoneFin.Touched:Connect(function(partie)
		local joueur, modele = personnageDe(partie)
		if not joueur or dejaTouche[joueur] then
			return
		end
		dejaTouche[joueur] = true
		-- anti-triche : pas de récompense sans être parti du début de ce parcours, ni en moins de quelques secondes
		local course = enCours[joueur]
		if course and course.cle == p.cle and os.clock() - course.debut >= p.nombre * 0.35 then
			donnerRecompense(joueur, p)
		else
			evNotif:FireClient(joueur, "Fais le parcours depuis le début pour gagner la récompense !")
		end
		reprise[joueur] = nil
		enCours[joueur] = nil
		task.delay(1.5, function()
			dejaTouche[joueur] = nil
			if modele.Parent then
				teleporter(modele, depart)
			end
		end)
	end)
	-- planche de récompense (sous le fronton de l'arche) : ce qu'on gagne au bout
	local poteau = bloc({ Name = "PanneauParcours", Size = Vector3.new(0.7, 2.2, 9), CFrame = cfArche * CFrame.new(0, 10.6, 0), Color = Color3.fromRGB(255, 250, 240),
		CanCollide = false })
	poteau:SetAttribute("Parcours", p.cle)
	local texteP = (p.boost > 0 and ("Argent + boost x2 " .. (p.boost / 60) .. " min") or "Un peu d'argent")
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
				evMort:FireClient(joueur)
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
	-- anneau bien rond : beaucoup de petits cylindres bout à bout (un vrai tube circulaire), un liseré lumineux
	-- à l'intérieur, et des gemmes régulières tout autour
	local segments = 72
	local RAYON = 6.6
	for k = 0, segments - 1 do
		local a = (k + 0.5) / segments * math.pi * 2
		local longueur = 2 * math.pi * RAYON / segments + 0.12
		local centre = cf * CFrame.new(math.cos(a) * RAYON, 8 + math.sin(a) * RAYON, 0)
		morceau({ Name = "Anneau", Shape = Enum.PartType.Cylinder, Size = Vector3.new(longueur, 1.9, 1.9), CFrame = centre * CFrame.Angles(0, 0, a + math.pi / 2),
			Material = Enum.Material.Marble, Color = Color3.fromRGB(236, 232, 245) })
		local interieur = cf * CFrame.new(math.cos(a) * (RAYON - 1), 8 + math.sin(a) * (RAYON - 1), 0)
		morceau({ Name = "Liseré", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2 * math.pi * (RAYON - 1) / segments + 0.1, 0.4, 0.4),
			CFrame = interieur * CFrame.Angles(0, 0, a + math.pi / 2), Material = Enum.Material.Neon, Color = couleur, CanCollide = false })
		if k % 9 == 0 then
			morceau({ Name = "Gemme", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.1, CFrame = centre * CFrame.new(0, 0, -1),
				Material = Enum.Material.Neon, Color = couleur:Lerp(Color3.new(1, 1, 1), 0.3), CanCollide = false })
			morceau({ Name = "Gemme", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.1, CFrame = centre * CFrame.new(0, 0, 1),
				Material = Enum.Material.Neon, Color = couleur:Lerp(Color3.new(1, 1, 1), 0.3), CanCollide = false })
		end
	end
	local disque = morceau({ Name = "Tourbillon", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 11.4, 11.4), CFrame = cf * CFrame.new(0, 8, 0) * CFrame.Angles(0, math.rad(90), 0),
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
			-- sans recharger la carte : l'écran se voile, on demande au jeu d'envoyer d'abord tout ce qui est autour
			-- de l'arrivée (StreamingEnabled), puis on téléporte, et l'écran revient quand tout est là
			evTransition:FireClient(joueur, "debut")
			task.wait(0.3)
			pcall(function()
				joueur:RequestStreamAroundAsync(cible.Position, 6)
			end)
			if modele.Parent then
				teleporter(modele, cible)
			end
			task.wait(0.15)
			evTransition:FireClient(joueur, "fin")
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
