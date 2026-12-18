-- Reliques : les objets que les pets déterrent en fouillant.
-- Chaque relique a un type, une rareté, une taille, un poids et parfois une mutation (dorée, diamant, arc-en-ciel).
-- Posée sur un présentoir de la base, elle rapporte de l'argent chaque seconde.
-- Pour ne pas être encombré : on choisit une rareté minimum à garder (le reste est vendu tout de suite),
-- le stock est limité (la moins bonne est vendue quand c'est plein), et on peut tout vendre d'un coup.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local ModelesReliques = require(Shared:WaitForChild("ModelesReliques"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local function evenement(nom)
	local e = remotes:FindFirstChild(nom) or Instance.new("RemoteEvent")
	e.Name = nom
	e.Parent = remotes
	return e
end
local evRelique = evenement("Relique") -- joueur -> serveur : (action, id, valeur)
local evTrouvee = evenement("ReliqueTrouvee") -- serveur -> joueur : (relique, vendue, prix)
local evNotif = remotes:WaitForChild("Notification")
local evChat = remotes:WaitForChild("MessageChat")

-- les fouilles (Monde) préviennent ce script quand un pet déterre une relique
local trouver = ServerStorage:FindFirstChild("TrouverRelique") or Instance.new("BindableEvent")
trouver.Name = "TrouverRelique"
trouver.Parent = ServerStorage

local function formater(n)
	return Config.abreger(n) .. " $"
end

-- ===== Données =====
local donnees = {} -- [joueur] = { l = liste, g = rareté minimum gardée, n = prochain numéro }

local function charger(joueur)
	local valeur = joueur:WaitForChild("Reliques", 30)
	if not valeur then
		return nil
	end
	local ok, d = pcall(function()
		return HttpService:JSONDecode(valeur.Value)
	end)
	if not ok or typeof(d) ~= "table" then
		d = {}
	end
	-- ancien format : juste une liste
	if d[1] ~= nil or next(d) == nil then
		d = { l = d[1] ~= nil and d or {} }
	end
	d.l = d.l or {}
	d.g = d.g or 1
	d.n = d.n or 1
	for _, rel in d.l do
		if not rel.i then
			rel.i = d.n
			d.n += 1
		end
		-- il n'y a plus que 6 piliers : un objet posé sur un ancien 7e ou 8e revient dans le sac
		if rel.pose and rel.pose > Config.PRESENTOIRS then
			rel.pose = nil
		end
	end
	donnees[joueur] = d
	return d
end

local function enregistrer(joueur)
	local d = donnees[joueur]
	local valeur = joueur:FindFirstChild("Reliques")
	if d and valeur then
		valeur.Value = HttpService:JSONEncode(d)
	end
end

local function chercher(d, id)
	for k, rel in d.l do
		if rel.i == id then
			return rel, k
		end
	end
	return nil
end

local function multiplicateur(joueur)
	return Config.multiplicateur(joueur) * Config.bonusPetsReliques(joueur)
end

local function payer(joueur, montant)
	local stats = joueur:FindFirstChild("leaderstats")
	if stats and stats:FindFirstChild("Argent") then
		stats.Argent.Value += montant
	end
end

-- ===== Présentoirs dans chaque base =====
local galeries = {} -- [nom de la base] = { emplacements }
local carte = workspace:WaitForChild("Carte")

local function texteFlottant(partie, decalage)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(250, 84) -- plus grand : on lit mieux le nom et le gain
	gui.StudsOffset = decalage
	gui.MaxDistance = 120
	gui.LightInfluence = 0
	gui.Parent = partie
	local nom = Instance.new("TextLabel")
	nom.Name = "Nom"
	nom.Size = UDim2.fromScale(1, 0.55)
	nom.BackgroundTransparency = 1
	nom.Font = Enum.Font.LuckiestGuy
	nom.TextScaled = true
	nom.TextColor3 = Color3.new(1, 1, 1)
	nom.Parent = gui
	local trait = Instance.new("UIStroke")
	trait.Thickness = 3
	trait.Color = Color3.fromRGB(30, 25, 40)
	trait.Parent = nom
	local gain = Instance.new("TextLabel")
	gain.Name = "Gain"
	gain.Size = UDim2.fromScale(1, 0.45)
	gain.Position = UDim2.fromScale(0, 0.55)
	gain.BackgroundTransparency = 1
	gain.Font = Enum.Font.LuckiestGuy
	gain.TextScaled = true
	gain.TextColor3 = Color3.fromRGB(120, 255, 120)
	gain.Parent = gui
	local trait2 = trait:Clone()
	trait2.Parent = gain
	return nom, gain
end

local decorerRangees
-- ===== Les présentoirs ne sont plus posés seuls sur l'herbe =====
-- Chaque rangée de 3 a sa terrasse de dalles toute plate, collée au chemin de la machine, avec une bordure,
-- des fleurs de ton pack entre les présentoirs (sinon de petits buissons ronds) et deux lampadaires au fond.
local Lanterne = require(Shared:WaitForChild("Lanterne"))
local fleursPack = nil
local function fleursDuPack()
	if fleursPack then
		return fleursPack
	end
	fleursPack = {}
	for _, lieu in { ServerStorage, workspace } do
		for _, pack in lieu:GetChildren() do
			local nom = string.lower(pack.Name)
			if nom:find("fleur", 1, true) or nom:find("flower", 1, true) then
				for _, d in pack:GetDescendants() do
					if d:IsA("Model") and d:FindFirstChildWhichIsA("BasePart", true) and (d.Parent == pack or not d:FindFirstAncestorWhichIsA("Model")) then
						table.insert(fleursPack, d)
					end
				end
				if #fleursPack == 0 and pack:IsA("Model") then
					table.insert(fleursPack, pack)
				end
			end
		end
	end
	return fleursPack
end
local function piecePlate(props, parent)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	p.Parent = parent
	return p
end
local function poserFleur(source, position, hauteur, rotation, parent)
	local m = source:Clone()
	for _, d in m:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.CastShadow = false
		end
	end
	if m:IsA("BasePart") then
		local modele = Instance.new("Model")
		m.Parent = modele
		m = modele
	end
	local _, taille = m:GetBoundingBox()
	pcall(function()
		m:ScaleTo(m:GetScale() * hauteur / math.max(taille.X, taille.Y, taille.Z, 0.05))
	end)
	m:PivotTo(CFrame.new(m:GetPivot().Position) * CFrame.Angles(0, rotation, 0) * (m:GetPivot() - m:GetPivot().Position))
	local boite, t2 = m:GetBoundingBox()
	m:PivotTo(m:GetPivot() + (position - (boite.Position - Vector3.new(0, t2.Y / 2, 0))))
	m.Parent = parent
end
local hasardDeco = Random.new(7)
decorerRangees = function(places, repere, dossier)
	-- chemin de la machine : z de -71 à -61 (bordures comprises : -71.8 et -60.2)
	local BORD_CHEMIN = { [-1] = -71.8, [1] = -60.2 }
	local rangees = {}
	for _, p in places do
		local cote = p.Z < -66 and -1 or 1
		local r = rangees[cote] or { xMin = p.X, xMax = p.X, z = p.Z, xs = {} }
		r.xMin, r.xMax = math.min(r.xMin, p.X), math.max(r.xMax, p.X)
		table.insert(r.xs, p.X)
		rangees[cote] = r
	end
	local DALLE = Color3.fromRGB(168, 160, 150)
	local BORDURE = Color3.fromRGB(112, 106, 100)
	for cote, r in rangees do
		table.sort(r.xs)
		local x1, x2 = r.xMin - 4.5, r.xMax + 4.5
		local zChemin = BORD_CHEMIN[cote]
		local zFond = r.z + cote * 4.6 -- un peu derrière les présentoirs
		local profondeur = math.abs(zFond - zChemin)
		local zMilieu = (zFond + zChemin) / 2
		-- terrasse plate (à peine plus haute que l'herbe, plus basse que le chemin)
		piecePlate({ Name = "TerrassePresentoirs", Size = Vector3.new(x2 - x1, 0.14, profondeur), CFrame = repere * CFrame.new((x1 + x2) / 2, 0.03, zMilieu),
			Material = Enum.Material.Cobblestone, Color = DALLE, CanCollide = true }, dossier)
		-- bordure sur les 3 côtés qui ne touchent pas le chemin
		piecePlate({ Name = "BordTerrasse", Size = Vector3.new(x2 - x1 + 1.2, 0.2, 0.6), CFrame = repere * CFrame.new((x1 + x2) / 2, 0.06, zFond + cote * 0.3),
			Material = Enum.Material.Slate, Color = BORDURE }, dossier)
		for _, x in { x1 - 0.3, x2 + 0.3 } do
			piecePlate({ Name = "BordTerrasse", Size = Vector3.new(0.6, 0.2, profondeur), CFrame = repere * CFrame.new(x, 0.06, zMilieu),
				Material = Enum.Material.Slate, Color = BORDURE }, dossier)
		end
		-- fleurs au fond, entre les présentoirs et aux deux bouts
		local fleurs = fleursDuPack()
		local points = { x1 + 1.4, x2 - 1.4 }
		for i = 1, #r.xs - 1 do
			table.insert(points, (r.xs[i] + r.xs[i + 1]) / 2)
		end
		for _, x in points do
			for k = -1, 1 do
				local position = (repere * CFrame.new(x + k * 1.1, 0.1, zFond - cote * (1.3 + math.abs(k) * 0.5))).Position
				if #fleurs > 0 then
					poserFleur(fleurs[hasardDeco:NextInteger(1, #fleurs)], position, hasardDeco:NextNumber(1.3, 1.9), hasardDeco:NextNumber(0, 6.28), dossier)
				else
					local couleur = Color3.fromRGB(86, 150, 64):Lerp(Color3.fromRGB(120, 180, 80), hasardDeco:NextNumber())
					local taille = hasardDeco:NextNumber(1.3, 1.8)
					piecePlate({ Name = "Buisson", Shape = Enum.PartType.Ball, Size = Vector3.new(taille, taille, taille),
						CFrame = CFrame.new(position + Vector3.new(0, taille * 0.35, 0)), Material = Enum.Material.Grass, Color = couleur }, dossier)
				end
			end
		end
		-- deux lampadaires aux coins du fond
		for _, x in { x1 + 0.6, x2 - 0.6 } do
			local pied = repere * CFrame.new(x, 0, zFond - cote * 0.6)
			piecePlate({ Name = "SocleLampadaire", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 1.3, 1.3),
				CFrame = pied * CFrame.new(0, 0.3, 0) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Metal, Color = Color3.fromRGB(46, 44, 50) }, dossier)
			piecePlate({ Name = "MatLampadaire", Shape = Enum.PartType.Cylinder, Size = Vector3.new(5.4, 0.36, 0.36),
				CFrame = pied * CFrame.new(0, 3.1, 0) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Metal, Color = Color3.fromRGB(46, 44, 50) }, dossier)
			Lanterne.creer(pied * CFrame.new(0, 6.5, 0), dossier, 0.9)
		end
	end
end

local function construireGalerie(base)
	if galeries[base.Name] then
		return
	end
	local sol = base:FindFirstChild("Sol")
	if not sol then
		return
	end
	local repere = sol.CFrame * CFrame.new(0, 0.5, 0) -- dessus du sol de la base
	local dossier = Instance.new("Model")
	dossier.Name = "Galerie"
	local function bloc(nom, taille, cf, couleur, matiere, cylindre)
		local p = Instance.new("Part")
		p.Name = nom
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if cylindre then
			p.Shape = Enum.PartType.Cylinder
			p.Size = Vector3.new(taille.Y, taille.X, taille.Z)
			p.CFrame = repere * cf * CFrame.Angles(0, 0, math.rad(90))
		else
			p.Size = taille
			p.CFrame = repere * cf
		end
		p.Color = couleur
		p.Material = matiere
		p.Parent = dossier
		return p
	end
	local MARBRE = Color3.fromRGB(238, 232, 222)
	local OR = Color3.fromRGB(240, 190, 60)
	-- ton schéma (carrés blancs) : les 6 présentoirs de chaque côté du chemin de la machine à pierres,
	-- 3 entre l'enclos et le chemin, 3 de l'autre côté du chemin
	local PLACES = {
		-- (rapprochés du chemin de la machine : juste au bord de ses bordures)
		Vector3.new(19, 0, -76.3), Vector3.new(16, 0, -55.7), Vector3.new(31, 0, -76.3),
		Vector3.new(28, 0, -55.7), Vector3.new(43, 0, -76.3), Vector3.new(40, 0, -55.7),
	}
	local GRIS = Color3.fromRGB(64, 62, 72)
	local emplacements = {}
	for k = 1, Config.PRESENTOIRS do
		local cf = CFrame.new(PLACES[k] or PLACES[1])
		-- présentoir plus petit (75 %) : l'objet posé dessus se voit mieux
		-- dalle ronde sombre avec un contour doré, marche, colonne en marbre cannelée, plateau rond
		local S = 0.75
		local function b(nom, taille, y, couleur, matiere, cylindre, x, z)
			return bloc(nom, taille * S, cf * CFrame.new((x or 0) * S, y * S, (z or 0) * S), couleur, matiere, cylindre)
		end
		-- cercle au sol plus petit (il dépasse à peine de la marche)
		b("DallePresentoir", Vector3.new(7.6, 0.3, 7.6), 0.17 / S, GRIS, Enum.Material.Slate, true)
		b("BordDalle", Vector3.new(8.2, 0.24, 8.2), 0.12 / S, OR, Enum.Material.Metal, true)
		b("Marche", Vector3.new(7, 0.5, 7), 0.55, MARBRE, Enum.Material.Marble, true)
		b("Base", Vector3.new(5.2, 0.7, 5.2), 1.15, Color3.fromRGB(210, 204, 196), Enum.Material.Marble, true)
		b("Liseré", Vector3.new(5.4, 0.18, 5.4), 1.55, OR, Enum.Material.Metal, true)
		b("Colonne", Vector3.new(3.4, 2.6, 3.4), 2.9, MARBRE, Enum.Material.Marble, true)
		for a = 0, 7 do
			local angle = a / 8 * math.pi * 2
			b("Cannelure", Vector3.new(0.35, 2.6, 0.35), 2.9, Color3.fromRGB(222, 216, 206), Enum.Material.Marble, false, math.cos(angle) * 1.68, math.sin(angle) * 1.68)
		end
		b("Chapiteau", Vector3.new(4.6, 0.5, 4.6), 4.45, Color3.fromRGB(210, 204, 196), Enum.Material.Marble, true)
		b("LiseréHaut", Vector3.new(4.8, 0.16, 4.8), 4.75, OR, Enum.Material.Metal, true)
		local dessus = b("Dessus", Vector3.new(4.2, 0.3, 4.2), 4.95, Color3.fromRGB(40, 38, 52), Enum.Material.SmoothPlastic, true)
		local halo = b("Halo", Vector3.new(4.5, 0.1, 4.5), 4.86, Color3.fromRGB(120, 120, 120), Enum.Material.Neon, true)
		halo.CanCollide = false
		-- lumière douce qui éclaire l'objet par le haut
		local lumiere = Instance.new("PointLight")
		lumiere.Range = 10
		lumiere.Brightness = 1.2
		lumiere.Parent = halo
		local nom, gain = texteFlottant(dessus, Vector3.new(0, 7.8, 0))
		emplacements[k] = { cf = repere * cf * CFrame.new(0, 5.1 * S, 0), halo = halo, lumiere = lumiere, dessus = dessus, nom = nom, gain = gain, modele = nil, cle = nil }
	end
	decorerRangees(PLACES, repere, dossier)
	dossier.Parent = base
	galeries[base.Name] = emplacements
end

local brancherMachineAttente = {}
local function surveillerBase(objet)
	if objet:IsA("Model") and objet.Name:match("^Base%d+$") then
		task.defer(construireGalerie, objet)
		table.insert(brancherMachineAttente, objet)
	end
end
for _, objet in carte:GetChildren() do
	surveillerBase(objet)
end
carte.ChildAdded:Connect(surveillerBase)

local function galerieDe(joueur)
	local nomBase = joueur:GetAttribute("Base")
	if not nomBase then
		return nil
	end
	if not galeries[nomBase] then
		local base = carte:FindFirstChild(nomBase)
		if base then
			construireGalerie(base)
		end
	end
	return galeries[nomBase]
end

local function viderGalerie(emplacements)
	for _, e in emplacements do
		if e.modele then
			e.modele:Destroy()
			e.modele = nil
		end
		e.cle = nil
		e.nom.Text = ""
		e.gain.Text = ""
		e.halo.Color = Color3.fromRGB(120, 120, 120)
	end
end

-- met à jour les présentoirs de la base du joueur
local function afficher(joueur)
	local d = donnees[joueur]
	local emplacements = galerieDe(joueur)
	if not d or not emplacements then
		return
	end
	local debloques = Config.presentoirsDebloques(joueur)
	local mult = multiplicateur(joueur)
	for k, e in emplacements do
		local rel = nil
		for _, r in d.l do
			if r.pose == k then
				rel = r
				break
			end
		end
		local cle = rel and (rel.i .. "") or (k <= debloques and "vide" or "ferme")
		if e.cle ~= cle then
			e.cle = cle
			if e.modele then
				e.modele:Destroy()
				e.modele = nil
			end
			if rel then
				local modele = ModelesReliques.creer(rel, 0.9)
				-- l'objet est posé sur le plateau (pas planté dedans) et garde ses proportions :
				-- un objet large a un plateau plus large, un objet haut reste haut
				local _, taille = modele:GetBoundingBox()
				local plusGrand = math.max(taille.X, taille.Y, taille.Z, 0.05)
				-- l'objet fait toujours entre 3,9 et 5 de grand : jamais minuscule, bien visible sur le présentoir
				local cible = math.clamp(plusGrand, 3.9, 5)
				if math.abs(cible - plusGrand) > 0.01 then
					pcall(function()
						modele:ScaleTo(modele:GetScale() * cible / plusGrand)
					end)
				end
				modele:PivotTo(e.cf * (modele:GetPivot() - modele:GetPivot().Position))
				local boite, tailleFinale = modele:GetBoundingBox()
				modele:PivotTo(modele:GetPivot() + (e.cf.Position - (boite.Position - Vector3.new(0, tailleFinale.Y / 2, 0))))
				local largeur = math.clamp(math.max(tailleFinale.X, tailleFinale.Z) * 0.8, 2.8, 3.9)
				e.dessus.Size = Vector3.new(e.dessus.Size.X, largeur, largeur)
				e.halo.Size = Vector3.new(e.halo.Size.X, largeur + 0.3, largeur + 0.3)
				-- il flotte un peu au-dessus du plateau et tourne sur lui-même (animé chez chaque joueur : Flottants.client)
				modele:PivotTo(modele:GetPivot() + Vector3.new(0, 0.7, 0))
				modele:SetAttribute("Phase", k * 1.3)
				game:GetService("CollectionService"):AddTag(modele, "ObjetFlottant")
				modele.Parent = e.halo.Parent
				e.modele = modele
				local couleur = Config.RARETES[Config.RARETES_RELIQUES[rel.r].rarete].couleur
				local mutation = Config.MUTATIONS_RELIQUES[rel.m or 0]
				e.nom.Text = Config.nomRelique(rel)
				e.nom.TextColor3 = mutation and mutation.couleur or couleur
				e.halo.Color = couleur
				e.lumiere.Color = couleur
			elseif k <= debloques then
				e.nom.Text = "Empty stand"
				e.nom.TextColor3 = Color3.fromRGB(230, 230, 230)
				e.gain.Text = "Place a relic (Items menu)"
				e.halo.Color = Color3.fromRGB(160, 160, 160)
			else
				e.nom.Text = "Locked"
				e.nom.TextColor3 = Color3.fromRGB(255, 120, 120)
				e.gain.Text = "Unlocked at next rebirth"
				e.halo.Color = Color3.fromRGB(90, 40, 40)
			end
		end
		if rel then
			e.gain.Text = "+" .. formater(Config.gainRelique(rel) * mult) .. " / s"
		end
	end
end

-- ===== Gestion =====
local function changer(joueur)
	enregistrer(joueur)
	afficher(joueur)
end

-- vend la moins bonne relique non posée (quand le stock est plein)
local function vendreLaMoinsBonne(joueur, d, sauf)
	local pire, indice = nil, nil
	for k, rel in d.l do
		if not rel.pose and rel ~= sauf and (not pire or Config.gainRelique(rel) < Config.gainRelique(pire)) then
			pire, indice = rel, k
		end
	end
	if pire then
		table.remove(d.l, indice)
		payer(joueur, math.floor(Config.prixVenteRelique(pire) * Config.multiplicateur(joueur)))
		return pire
	end
	return nil
end

-- au rebirth, toutes les reliques partent
local vider = ServerStorage:FindFirstChild("ViderReliques") or Instance.new("BindableEvent")
vider.Name = "ViderReliques"
vider.Parent = ServerStorage
vider.Event:Connect(function(joueur)
	local d = donnees[joueur]
	if d then
		d.l = {}
		changer(joueur)
	end
end)

-- donne une relique au joueur : vendue si en dessous de la rareté gardée, sinon rangée et posée si elle est meilleure.
-- silencieux : pas de petite carte « relique trouvée » (l'ouverture de pierre a sa propre animation)
local function donnerRelique(joueur, rel, valeurFouille, silencieux)
	local d = donnees[joueur]
	if not d then
		return
	end
	rel.i = d.n
	d.n += 1
	-- le pet qui l'a trouvée affiche le nom et le gain au-dessus de sa tête
	if valeurFouille and valeurFouille.Parent then
		valeurFouille:SetAttribute("Tresor", Config.nomRelique(rel))
		valeurFouille:SetAttribute("Valeur", math.floor(Config.gainRelique(rel) * multiplicateur(joueur)))
		valeurFouille:SetAttribute("Rarete", rel.r)
	end
	if rel.r < d.g and (rel.m or 0) == 0 then
		-- en dessous de la rareté choisie : vendue tout de suite
		local prix = math.floor(Config.prixVenteRelique(rel) * Config.multiplicateur(joueur))
		payer(joueur, prix)
		if not silencieux then
			evTrouvee:FireClient(joueur, rel, true, prix)
		end
		return
	end
	table.insert(d.l, rel)
	if #d.l > Config.MAX_RELIQUES then
		vendreLaMoinsBonne(joueur, d, nil)
	end
	-- si elle a été vendue tout de suite (c'était la moins bonne), on le dit
	local gardee = chercher(d, rel.i) ~= nil
	if not silencieux then
		evTrouvee:FireClient(joueur, rel, not gardee, gardee and 0 or math.floor(Config.prixVenteRelique(rel) * Config.multiplicateur(joueur)))
	end
	-- pose automatique sur un présentoir libre si elle est meilleure que la moins bonne posée
	if gardee then
		local debloques = Config.presentoirsDebloques(joueur)
		local pris = {}
		local pirePosee = nil
		for _, r in d.l do
			if r.pose then
				pris[r.pose] = true
				if not pirePosee or Config.gainRelique(r) < Config.gainRelique(pirePosee) then
					pirePosee = r
				end
			end
		end
		local libre = nil
		for k = 1, debloques do
			if not pris[k] then
				libre = k
				break
			end
		end
		if libre then
			rel.pose = libre
		elseif pirePosee and Config.gainRelique(rel) > Config.gainRelique(pirePosee) then
			rel.pose = pirePosee.pose
			pirePosee.pose = nil
		end
	end
	if rel.r >= 6 or (rel.m or 0) >= 2 then
		evChat:FireAllClients(joueur.DisplayName .. " found: " .. Config.nomRelique(rel) .. " (" .. Config.en(Config.RARETES_RELIQUES[rel.r].rarete)
			.. ", 1 in " .. Config.formaterChance(Config.RARETES_RELIQUES[rel.r].un) .. ") !",
			Config.RARETES[Config.RARETES_RELIQUES[rel.r].rarete].couleur)
	end
	changer(joueur)
end

trouver.Event:Connect(function(joueur, force, valeurFouille)
	-- la chance : les pets rares (force) et le bonus Chance aident à trouver mieux
	local chance = (1 + 0.2 * math.log(math.max(1, force or 1), 2)) * (1 + Config.effetBonus(joueur, "Chance")) * (joueur:GetAttribute("PassChance") and 1.3 or 1)
	donnerRelique(joueur, Config.tirerRelique(chance), valeurFouille, false)
end)

-- ===== Pierres de la machine =====
-- La machine de la base (remplie par les pets de l'enclos) donne une pierre du niveau atteint.
-- Les pierres sont gardées dans les données (d.pi = nombre par niveau) et deviennent des objets à tenir en main.
-- Cliquer avec une pierre en main l'ouvre : tirage « 1 sur N » et animation chez le joueur.
local evPierre = evenement("PierreOuverte") -- serveur -> joueur : (relique, niveau, un, gain par seconde, vendue)
local ouverture = {} -- [joueur] = heure de fin de l'animation en cours

local function modelePierre(niveau)
	local infos = Config.NIVEAUX_PIERRES[niveau] or Config.NIVEAUX_PIERRES[1]
	-- d'abord le minerai du pack « Géode » pour ce niveau (copié dans ReplicatedStorage.Minerais)
	local minerais = game:GetService("ReplicatedStorage"):FindFirstChild("Minerais")
	local source = minerais and minerais:FindFirstChild(string.format("%02d", niveau))
	if source then
		local copie = source:Clone()
		local modele = copie
		if copie:IsA("BasePart") then
			modele = Instance.new("Model")
			copie.Parent = modele
		end
		for _, e in modele:GetDescendants() do
			if e:IsA("LuaSourceContainer") or e:IsA("Sound") then
				e:Destroy()
			end
		end
		local _, taille = modele:GetBoundingBox()
		pcall(function()
			modele:ScaleTo(modele:GetScale() * (1.5 + niveau * 0.06) / math.max(taille.X, taille.Y, taille.Z, 0.05))
		end)
		local boite, tailleFinale = modele:GetBoundingBox()
		local poignee = Instance.new("Part")
		poignee.Transparency = 1
		poignee.Size = tailleFinale
		poignee.CFrame = boite
		for _, e in modele:GetDescendants() do
			if e:IsA("BasePart") then
				e.Anchored = false
				e.CanCollide = false
				e.CanQuery = false
				e.Massless = true
				local soudure = Instance.new("WeldConstraint")
				soudure.Part0 = poignee
				soudure.Part1 = e
				soudure.Parent = e
			end
		end
		modele.Name = "Minerai"
		modele.Parent = poignee
		return poignee
	end
	-- d'abord un vrai modèle du pack de fossiles (inséré dans ServerStorage sous le nom PackFossiles)
	local pack = ServerStorage:FindFirstChild("PackFossiles")
	if pack then
		local pieces = {}
		for _, p in pack:GetDescendants() do
			if p:IsA("MeshPart") then
				table.insert(pieces, p)
			end
		end
		table.sort(pieces, function(a, b)
			return a.Name < b.Name
		end)
		local choix = pieces[((niveau - 1) * 3) % math.max(1, #pieces) + 1]
		if choix then
			local copie = choix:Clone()
			for _, e in copie:GetDescendants() do
				if e:IsA("LuaSourceContainer") then
					e:Destroy()
				end
			end
			local plusGrand = math.max(copie.Size.X, copie.Size.Y, copie.Size.Z)
			copie.Size = copie.Size * ((1.4 + niveau * 0.12) / plusGrand)
			return copie
		end
	end
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(1.5, 1.3, 1.4) * (1 + niveau * 0.08)
	p.Material = niveau >= 5 and Enum.Material.Glass or Enum.Material.Slate
	p.Color = infos.couleur
	return p
end

local function trouverOutilPierre(joueur, niveau)
	for _, endroit in { joueur:FindFirstChildOfClass("Backpack"), joueur.Character } do
		if endroit then
			for _, outil in endroit:GetChildren() do
				if outil:IsA("Tool") and outil:GetAttribute("Pierre") == niveau and not outil:GetAttribute("Speciale") then
					return outil
				end
			end
		end
	end
	return nil
end

-- poignée d'une pierre spéciale : le modèle de ton pack, soudé à une pièce invisible
local function modeleSpeciale(cle, niveau)
	local source = Config.modeleSpecial(cle)
	if not source then
		return modelePierre(niveau)
	end
	local copie = source:Clone()
	local modele = copie
	if copie:IsA("BasePart") then
		modele = Instance.new("Model")
		copie.Parent = modele
	end
	for _, e in modele:GetDescendants() do
		if e:IsA("LuaSourceContainer") or e:IsA("Sound") then
			e:Destroy()
		end
	end
	local _, taille = modele:GetBoundingBox()
	pcall(function()
		modele:ScaleTo(modele:GetScale() * 1.9 / math.max(taille.X, taille.Y, taille.Z, 0.05))
	end)
	local boite, tailleFinale = modele:GetBoundingBox()
	local poignee = Instance.new("Part")
	poignee.Transparency = 1
	poignee.Size = tailleFinale
	poignee.CFrame = boite
	for _, e in modele:GetDescendants() do
		if e:IsA("BasePart") then
			e.Anchored = false
			e.CanCollide = false
			e.CanQuery = false
			e.Massless = true
			local soudure = Instance.new("WeldConstraint")
			soudure.Part0 = poignee
			soudure.Part1 = e
			soudure.Parent = e
		end
	end
	-- elle brille de sa couleur
	local sp = Config.PIERRES_SPECIALES_PAR_CLE[cle]
	local lueur = Instance.new("PointLight")
	lueur.Color = sp and sp.couleur or Color3.new(1, 1, 1)
	lueur.Range = 7
	lueur.Brightness = 1.2
	lueur.Parent = poignee
	modele.Name = "Minerai"
	modele.Parent = poignee
	return poignee
end

local ouvrirPierre -- défini plus bas
local function synchroniserPierres(joueur)
	local d = donnees[joueur]
	local sac = joueur:FindFirstChildOfClass("Backpack")
	if not d or not sac then
		return
	end
	d.pi = d.pi or {}
	for niveau, infos in Config.NIVEAUX_PIERRES do
		local nombre = d.pi[niveau] or 0
		local outil = trouverOutilPierre(joueur, niveau)
		if nombre > 0 then
			if not outil then
				outil = Instance.new("Tool")
				outil.CanBeDropped = false
				outil.RequiresHandle = true
				outil.ToolTip = "Click to open it"
				outil:SetAttribute("Pierre", niveau)
				local poignee = modelePierre(niveau)
				poignee.Name = "Handle"
				poignee.Anchored = false
				poignee.CanCollide = false
				poignee.Massless = true
				poignee.Parent = outil
				outil.Grip = CFrame.new(0, -0.2, 0.3)
				outil.Activated:Connect(function()
					ouvrirPierre(joueur, niveau)
				end)
				outil.Parent = sac
			end
			outil.Name = infos.nom .. " x" .. nombre
		elseif outil then
			outil:Destroy()
		end
	end
	-- pierres spéciales : d.ps["niveau|clé"] = nombre
	d.ps = d.ps or {}
	local vus = {}
	for cleStockage, nombre in d.ps do
		local niveauTexte, cle = string.match(cleStockage, "^(%d+)|(%a+)$")
		local niveau = tonumber(niveauTexte)
		local sp = cle and Config.PIERRES_SPECIALES_PAR_CLE[cle]
		if niveau and sp then
			vus[cleStockage] = true
			local outil = nil
			for _, endroit in { sac, joueur.Character } do
				for _, o in endroit and endroit:GetChildren() or {} do
					if o:IsA("Tool") and o:GetAttribute("Speciale") == cleStockage then
						outil = o
					end
				end
			end
			if nombre > 0 then
				if not outil then
					outil = Instance.new("Tool")
					outil.CanBeDropped = false
					outil.RequiresHandle = true
					outil.ToolTip = "Special stone: luck x" .. sp.bonus .. ". Click to open it"
					outil:SetAttribute("Pierre", niveau)
					outil:SetAttribute("Speciale", cleStockage)
					local poignee = modeleSpeciale(cle, niveau)
					poignee.Name = "Handle"
					poignee.Anchored = false
					poignee.CanCollide = false
					poignee.Massless = true
					poignee.Parent = outil
					outil.Grip = CFrame.new(0, -0.2, 0.3)
					outil.Activated:Connect(function()
						ouvrirPierre(joueur, niveau, cle)
					end)
					outil.Parent = sac
				end
				outil.Name = sp.nom .. " (lvl " .. niveau .. ") x" .. nombre
			elseif outil then
				outil:Destroy()
			end
		end
	end
	-- on enlève les compteurs vides
	for cleStockage, nombre in d.ps do
		if nombre <= 0 or not vus[cleStockage] then
			d.ps[cleStockage] = nil
		end
	end
end

function ouvrirPierre(joueur, niveau, special)
	local d = donnees[joueur]
	local sp = special and Config.PIERRES_SPECIALES_PAR_CLE[special]
	local cleStockage = sp and (niveau .. "|" .. special)
	if not d then
		return
	end
	if sp then
		if not d.ps or (d.ps[cleStockage] or 0) <= 0 then
			return
		end
	elseif not d.pi or (d.pi[niveau] or 0) <= 0 then
		return
	end
	if (ouverture[joueur] or 0) > os.clock() then
		return
	end
	if sp then
		d.ps[cleStockage] -= 1
	else
		d.pi[niveau] -= 1
	end
	-- chance : niveau de la pierre, bonus Chance, pass Chance, pierre spéciale (l'événement est compté dans le tirage)
	local infos = Config.NIVEAUX_PIERRES[niveau] or Config.NIVEAUX_PIERRES[1]
	local chance = infos.chance * (1 + Config.effetBonus(joueur, "Chance")) * (joueur:GetAttribute("PassChance") and 1.3 or 1) * (sp and sp.bonus or 1)
	local rel = Config.tirerRelique(chance)
	local rarete = Config.RARETES_RELIQUES[rel.r] or Config.RARETES_RELIQUES[1]
	-- l'animation dure plus longtemps pour les objets rares ; on attend la fin avant d'en ouvrir une autre
	ouverture[joueur] = os.clock() + 2.2 + rel.r * 0.45
	local gain = math.floor(Config.gainRelique(rel) * multiplicateur(joueur))
	local vendue = rel.r < d.g and (rel.m or 0) == 0
	evPierre:FireClient(joueur, rel, niveau, rarete.un, gain, vendue, special)
	donnerRelique(joueur, rel, nil, true)
	synchroniserPierres(joueur)
end

local prochaineGratuite = {} -- [joueur] = moment où la prochaine pierre du tier 1 peut être prise
game:GetService("Players").PlayerRemoving:Connect(function(joueur)
	prochaineGratuite[joueur] = nil
end)

-- le bouton « Récupérer » de chaque machine (seul le propriétaire de la base peut le faire)
local function brancherMachine(base)
	local machine = base:WaitForChild("MachinePierres", 20)
	local apercu = machine and machine:WaitForChild("PierrePrete", 10)
	local invite = apercu and apercu:WaitForChild("Recuperer", 10)
	if not invite then
		return
	end
	invite.Triggered:Connect(function(joueur)
		if joueur:GetAttribute("Base") ~= base.Name then
			evNotif:FireClient(joueur, "This is not your machine!")
			return
		end
		local d = donnees[joueur]
		if not d then
			return
		end
		local niveau = math.clamp(joueur:GetAttribute("PalierMachine") or 1, 1, #Config.NIVEAUX_PIERRES)
		-- une pierre du tier 1 est toujours prête, mais une seule par minute (sinon on pourrait en prendre sans fin)
		if niveau == 1 then
			local reste = (prochaineGratuite[joueur] or 0) - os.clock()
			if reste > 0 then
				evNotif:FireClient(joueur, "Next tier 1 stone in " .. math.ceil(reste) .. " s. Fill the machine to get a better one!")
				return
			end
			prochaineGratuite[joueur] = os.clock() + Config.ATTENTE_PIERRE_TIER1
		end
		-- on récupère la pierre du palier atteint : la machine repart au tier 1
		joueur:SetAttribute("PalierMachine", 1)
		joueur:SetAttribute("LuckMachine", 0)
		-- parfois une pierre spéciale (Gemstone, magnétite, radioactive, Ninja) : sa chance est multipliée
		local special = Config.tirerSpeciale()
		if special then
			local sp = Config.PIERRES_SPECIALES_PAR_CLE[special]
			d.ps = d.ps or {}
			local cleStockage = niveau .. "|" .. special
			d.ps[cleStockage] = (d.ps[cleStockage] or 0) + 1
			evNotif:FireClient(joueur, "INCREDIBLE! " .. sp.nom .. " (luck x" .. sp.bonus .. ")! Hold it and click to open it.")
		else
			d.pi = d.pi or {}
			d.pi[niveau] = (d.pi[niveau] or 0) + 1
			evNotif:FireClient(joueur, "You collected: " .. Config.NIVEAUX_PIERRES[niveau].nom .. "! Hold it and click to open it.")
		end
		enregistrer(joueur)
		synchroniserPierres(joueur)
	end)
end

evRelique.OnServerEvent:Connect(function(joueur, action, id, valeur)
	local d = donnees[joueur]
	if not d or typeof(action) ~= "string" then
		return
	end
	if action == "garder" then
		if typeof(id) == "number" and id >= 1 and id <= #Config.RARETES_RELIQUES then
			d.g = math.floor(id)
			changer(joueur)
		end
		return
	elseif action == "vendreTout" then
		-- vend toutes les reliques qui ne sont pas posées
		local total, nombre = 0, 0
		for k = #d.l, 1, -1 do
			local rel = d.l[k]
			if not rel.pose then
				total += math.floor(Config.prixVenteRelique(rel) * Config.multiplicateur(joueur))
				nombre += 1
				table.remove(d.l, k)
			end
		end
		if nombre > 0 then
			payer(joueur, total)
			evNotif:FireClient(joueur, nombre .. " relics sold: +" .. formater(total))
		end
		changer(joueur)
		return
	end
	if typeof(id) ~= "number" or id ~= id then
		return
	end
	local rel, indice = chercher(d, id)
	if not rel then
		return
	end
	if action == "tenir" then
		-- prendre l'objet en main (ou le ranger s'il y est déjà) : il apparaît dans la barre du bas
		for _, endroit in { joueur:FindFirstChildOfClass("Backpack"), joueur.Character } do
			for _, outil in endroit and endroit:GetChildren() or {} do
				if outil:IsA("Tool") and outil:GetAttribute("Relique") == rel.i then
					outil:Destroy()
					return
				end
			end
		end
		local tenus = 0
		for _, endroit in { joueur:FindFirstChildOfClass("Backpack"), joueur.Character } do
			for _, outil in endroit and endroit:GetChildren() or {} do
				if outil:IsA("Tool") and outil:GetAttribute("Relique") then
					tenus += 1
				end
			end
		end
		if tenus >= 3 then
			evNotif:FireClient(joueur, "You can hold 3 items at once at most.")
			return
		end
		local outil = Instance.new("Tool")
		outil.Name = Config.nomRelique(rel)
		outil.CanBeDropped = false
		outil.RequiresHandle = true
		outil.ToolTip = Config.nomRelique(rel)
		outil:SetAttribute("Relique", rel.i)
		local modele = ModelesReliques.creer(rel, 0.9)
		local _, taille = modele:GetBoundingBox()
		local plusGrand = math.max(taille.X, taille.Y, taille.Z, 0.05)
		pcall(function()
			modele:ScaleTo(modele:GetScale() * math.clamp(plusGrand, 1.2, 2.2) / plusGrand)
		end)
		local boite, tailleFinale = modele:GetBoundingBox()
		local poignee = Instance.new("Part")
		poignee.Name = "Handle"
		poignee.Transparency = 1
		poignee.Size = Vector3.new(0.4, 0.4, 0.4)
		poignee.CFrame = boite - Vector3.new(0, tailleFinale.Y / 2, 0)
		poignee.CanCollide = false
		poignee.Massless = true
		poignee.Parent = outil
		for _, e in modele:GetDescendants() do
			if e:IsA("BasePart") then
				e.Anchored = false
				e.CanCollide = false
				e.CanQuery = false
				e.Massless = true
				local soudure = Instance.new("WeldConstraint")
				soudure.Part0 = poignee
				soudure.Part1 = e
				soudure.Parent = e
			elseif e:IsA("LuaSourceContainer") then
				e:Destroy()
			end
		end
		modele.Parent = outil
		-- tenu dans la main, posé sur la paume
		outil.Grip = CFrame.new(0, 0, -0.3)
		outil.Parent = joueur:FindFirstChildOfClass("Backpack")
		return
	end
	-- un objet vendu disparaît aussi de la main
	if action == "vendre" then
		for _, endroit in { joueur:FindFirstChildOfClass("Backpack"), joueur.Character } do
			for _, outil in endroit and endroit:GetChildren() or {} do
				if outil:IsA("Tool") and outil:GetAttribute("Relique") == rel.i then
					outil:Destroy()
				end
			end
		end
	end
	if action == "vendre" then
		table.remove(d.l, indice)
		local prix = math.floor(Config.prixVenteRelique(rel) * Config.multiplicateur(joueur))
		payer(joueur, prix)
		evNotif:FireClient(joueur, Config.nomRelique(rel) .. " sold: +" .. formater(prix))
	elseif action == "retirer" then
		rel.pose = nil
	elseif action == "poser" then
		local debloques = Config.presentoirsDebloques(joueur)
		-- (valeur == valeur écarte les nombres invalides envoyés par un tricheur)
		local emplacement = (typeof(valeur) == "number" and valeur == valeur) and math.floor(valeur) or nil
		if not emplacement then
			-- premier présentoir libre
			local pris = {}
			for _, r in d.l do
				if r.pose then
					pris[r.pose] = true
				end
			end
			for k = 1, debloques do
				if not pris[k] then
					emplacement = k
					break
				end
			end
		end
		if not emplacement or emplacement < 1 or emplacement > debloques then
			evNotif:FireClient(joueur, "All your stands are taken: remove a relic first.")
			return
		end
		for _, r in d.l do
			if r.pose == emplacement then
				r.pose = nil
			end
		end
		rel.pose = emplacement
	end
	changer(joueur)
end)

-- ===== Argent par seconde =====
task.spawn(function()
	while true do
		task.wait(1)
		for joueur, d in donnees do
			if joueur.Parent then
				local debloques = Config.presentoirsDebloques(joueur)
				local total = 0
				for _, rel in d.l do
					if rel.pose and rel.pose <= debloques then
						total += Config.gainRelique(rel)
					end
				end
				total = math.floor(total * multiplicateur(joueur))
				joueur:SetAttribute("GainReliques", total)
				if total > 0 then
					-- l'argent va dans la machine à cash de la base (sauf avec le pass « Aimant à argent »)
					if joueur:GetAttribute("PassAutoCash") then
						payer(joueur, total)
					else
						joueur:SetAttribute("ArgentStocke", (joueur:GetAttribute("ArgentStocke") or 0) + total)
						-- chaque versement ajoute une liasse sur la pile (le montant ne compte pas)
						joueur:SetAttribute("VersementsCash", (joueur:GetAttribute("VersementsCash") or 0) + 1)
					end
					Config.compterRevenu(joueur, total)
				end
			end
		end
	end
end)

-- les textes des présentoirs suivent les bonus (rebirth, boosts...) toutes les 5 secondes
task.spawn(function()
	while true do
		task.wait(5)
		for joueur in donnees do
			if joueur.Parent then
				afficher(joueur)
			end
		end
	end
end)

-- ===== Arrivée / départ =====
local function arrivee(joueur)
	task.spawn(function()
		if not charger(joueur) then
			return
		end
		-- la base est donnée un peu après l'arrivée
		for _ = 1, 60 do
			if joueur:GetAttribute("Base") or not joueur.Parent then
				break
			end
			task.wait(0.5)
		end
		afficher(joueur)
		local stats = joueur:WaitForChild("leaderstats", 20)
		local rebirths = stats and stats:WaitForChild("Rebirths", 10)
		if rebirths then
			rebirths.Changed:Connect(function()
				afficher(joueur)
			end)
		end
		joueur:GetAttributeChangedSignal("Base"):Connect(function()
			afficher(joueur)
		end)
	end)
end
for _, joueur in Players:GetPlayers() do
	arrivee(joueur)
end
Players.PlayerAdded:Connect(arrivee)
Players.PlayerRemoving:Connect(function(joueur)
	local emplacements = galerieDe(joueur)
	enregistrer(joueur)
	donnees[joueur] = nil
	if emplacements then
		viderGalerie(emplacements)
	end
end)

-- machines des bases (branchées une fois que tout est défini)
for _, base in brancherMachineAttente do
	task.spawn(brancherMachine, base)
end
carte.ChildAdded:Connect(function(objet)
	if objet:IsA("Model") and objet.Name:match("^Base%d+$") then
		task.spawn(brancherMachine, objet)
	end
end)
-- les pierres reviennent dans le sac à chaque réapparition
local function pierresAuSpawn(joueur)
	joueur.CharacterAdded:Connect(function()
		task.wait(1)
		synchroniserPierres(joueur)
	end)
	task.spawn(function()
		for _ = 1, 40 do
			if donnees[joueur] and joueur:FindFirstChildOfClass("Backpack") then
				synchroniserPierres(joueur)
				break
			end
			task.wait(0.5)
		end
	end)
end
for _, joueur in Players:GetPlayers() do
	pierresAuSpawn(joueur)
end
Players.PlayerAdded:Connect(pierresAuSpawn)
Players.PlayerRemoving:Connect(function(joueur)
	ouverture[joueur] = nil
end)
