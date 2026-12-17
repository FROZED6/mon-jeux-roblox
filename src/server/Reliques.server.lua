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
	local suffixes = { "", "K", "M", "B", "T", "Qa", "Qi" }
	local i = 1
	while n >= 1000 and i < #suffixes do
		n /= 1000
		i += 1
	end
	if i == 1 then
		return tostring(math.floor(n)) .. " $"
	end
	return string.format("%.1f%s $", n, suffixes[i])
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
	gui.Size = UDim2.fromOffset(190, 64)
	gui.StudsOffset = decalage
	gui.MaxDistance = 90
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
	trait.Thickness = 2.5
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
	local centre = CFrame.new(71, 0, -72)
	-- dallage en damier sous la galerie, et tapis qui mène de l'allée à la galerie
	for x = -3, 3 do
		for z = -2, 2 do
			bloc("Dalle", Vector3.new(7.9, 0.2, 7.9), centre * CFrame.new(x * 8, 0.1, z * 8),
				(x + z) % 2 == 0 and MARBRE or Color3.fromRGB(205, 196, 184), Enum.Material.Marble)
		end
	end
	-- le tapis part pile du bord de l'allée en pierre (x = 8) et s'arrête pile au bord du dallage
	local debutTapis, finTapis = 8, centre.X - 3 * 8 - 3.95
	local longueurTapis = finTapis - debutTapis
	local milieuTapis = (debutTapis + finTapis) / 2
	bloc("Tapis", Vector3.new(longueurTapis, 0.24, 5), CFrame.new(milieuTapis, 0.12, -72), Color3.fromRGB(150, 40, 60), Enum.Material.Fabric)
	for _, z in { -2.75, 2.75 } do
		bloc("BordTapis", Vector3.new(longueurTapis, 0.26, 0.5), CFrame.new(milieuTapis, 0.13, -72 + z), OR, Enum.Material.Metal)
	end
	-- panneau de la galerie : planche entre deux poteaux, sur le côté du tapis (rien devant le texte)
	local BOIS = Color3.fromRGB(90, 60, 40)
	local xPanneau, zPanneau = finTapis - 3, -80
	for _, dz in { -4.9, 4.9 } do
		bloc("PoteauPanneau", Vector3.new(0.6, 8.6, 0.6), CFrame.new(xPanneau, 4.3, zPanneau + dz), BOIS, Enum.Material.Wood)
		bloc("BoutPoteau", Vector3.new(0.8, 0.3, 0.8), CFrame.new(xPanneau, 8.75, zPanneau + dz), OR, Enum.Material.Metal)
	end
	local panneau = bloc("PanneauGalerie", Vector3.new(9.2, 3, 0.4), CFrame.new(xPanneau, 6.6, zPanneau) * CFrame.Angles(0, math.rad(90), 0),
		Color3.fromRGB(70, 45, 30), Enum.Material.Wood)
	bloc("CadrePanneau", Vector3.new(9.6, 3.4, 0.3), CFrame.new(xPanneau, 6.6, zPanneau) * CFrame.Angles(0, math.rad(90), 0), OR, Enum.Material.Metal)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0
		gui.Parent = panneau
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.LuckiestGuy
		t.TextScaled = true
		t.Text = "GALERIE DES RELIQUES"
		t.TextColor3 = Color3.fromRGB(255, 215, 90)
		t.Parent = gui
		local s = Instance.new("UIStroke")
		s.Thickness = 3
		s.Color = Color3.fromRGB(60, 30, 10)
		s.Parent = t
	end

	local emplacements = {}
	for k = 1, Config.PRESENTOIRS do
		local colonne = (k - 1) % 4
		local rangee = math.floor((k - 1) / 4)
		local cf = centre * CFrame.new(-18 + colonne * 12, 0, rangee == 0 and -10 or 10)
		bloc("Base", Vector3.new(4.4, 0.6, 4.4), cf * CFrame.new(0, 0.5, 0), Color3.fromRGB(200, 192, 180), Enum.Material.Marble, true)
		bloc("Colonne", Vector3.new(3.2, 2.6, 3.2), cf * CFrame.new(0, 2, 0), MARBRE, Enum.Material.Marble, true)
		bloc("Liseré", Vector3.new(3.5, 0.3, 3.5), cf * CFrame.new(0, 3.2, 0), OR, Enum.Material.Metal, true)
		local dessus = bloc("Dessus", Vector3.new(4, 0.4, 4), cf * CFrame.new(0, 3.5, 0), MARBRE, Enum.Material.Marble, true)
		local halo = bloc("Halo", Vector3.new(3.6, 0.08, 3.6), cf * CFrame.new(0, 3.75, 0), Color3.fromRGB(120, 120, 120), Enum.Material.Neon, true)
		halo.CanCollide = false
		local nom, gain = texteFlottant(dessus, Vector3.new(0, 7.5, 0))
		emplacements[k] = { cf = repere * cf * CFrame.new(0, 3.75, 0), halo = halo, nom = nom, gain = gain, modele = nil, cle = nil }
	end
	dossier.Parent = base
	galeries[base.Name] = emplacements
end

local function surveillerBase(objet)
	if objet:IsA("Model") and objet.Name:match("^Base%d+$") then
		task.defer(construireGalerie, objet)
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
				modele:PivotTo(e.cf)
				modele.Parent = e.halo.Parent
				e.modele = modele
				local couleur = Config.RARETES[Config.RARETES_RELIQUES[rel.r].rarete].couleur
				local mutation = Config.MUTATIONS_RELIQUES[rel.m or 0]
				e.nom.Text = Config.nomRelique(rel)
				e.nom.TextColor3 = mutation and mutation.couleur or couleur
				e.halo.Color = couleur
			elseif k <= debloques then
				e.nom.Text = "Présentoir libre"
				e.nom.TextColor3 = Color3.fromRGB(230, 230, 230)
				e.gain.Text = "Pose une relique (menu Reliques)"
				e.halo.Color = Color3.fromRGB(160, 160, 160)
			else
				e.nom.Text = "Verrouillé"
				e.nom.TextColor3 = Color3.fromRGB(255, 120, 120)
				e.gain.Text = "Débloqué au prochain rebirth"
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

trouver.Event:Connect(function(joueur, force, valeurFouille)
	local d = donnees[joueur]
	if not d then
		return
	end
	-- la chance : les pets rares (force) et le bonus Chance aident à trouver mieux
	local chance = (1 + 0.2 * math.log(math.max(1, force or 1), 2)) * (1 + Config.effetBonus(joueur, "Chance")) * (joueur:GetAttribute("PassChance") and 1.3 or 1)
	local rel = Config.tirerRelique(chance)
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
		evTrouvee:FireClient(joueur, rel, true, prix)
		return
	end
	table.insert(d.l, rel)
	if #d.l > Config.MAX_RELIQUES then
		vendreLaMoinsBonne(joueur, d, nil)
	end
	-- si elle a été vendue tout de suite (c'était la moins bonne), on le dit
	local gardee = chercher(d, rel.i) ~= nil
	evTrouvee:FireClient(joueur, rel, not gardee, gardee and 0 or math.floor(Config.prixVenteRelique(rel) * Config.multiplicateur(joueur)))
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
		evChat:FireAllClients(joueur.DisplayName .. " a déterré : " .. Config.nomRelique(rel) .. " (" .. Config.RARETES_RELIQUES[rel.r].rarete .. ") !",
			Config.RARETES[Config.RARETES_RELIQUES[rel.r].rarete].couleur)
	end
	changer(joueur)
end)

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
			evNotif:FireClient(joueur, nombre .. " reliques vendues : +" .. formater(total))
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
	if action == "vendre" then
		table.remove(d.l, indice)
		local prix = math.floor(Config.prixVenteRelique(rel) * Config.multiplicateur(joueur))
		payer(joueur, prix)
		evNotif:FireClient(joueur, Config.nomRelique(rel) .. " vendue : +" .. formater(prix))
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
			evNotif:FireClient(joueur, "Tous tes présentoirs sont pris : retire une relique d'abord.")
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
					payer(joueur, total)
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
