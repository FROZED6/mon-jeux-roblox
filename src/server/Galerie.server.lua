-- Galerie des boutiques : un grand demi-cercle qui traverse le mur de la place, devant l'entrée à 45°.
-- Moitié dedans (la boutique d'œufs à gauche et l'armurerie à droite, sur la place), moitié dehors :
-- une colonnade en arc avec un toit en tuiles, un sol en marbre, et les 3 ŒUFS PREMIUM (Robux) sur
-- leurs socles lumineux, avec le tableau de leurs chances exactes (transparence totale).
-- L'achat passe par Roblox (Developer Product, Robux.server) ; c'est toujours le serveur qui tire le pet.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local ModelesOeufs = require(Shared:WaitForChild("ModelesOeufs"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local G = Config.GALERIE
-- on attend que la place soit montée (sa hauteur)
local H = workspace:GetAttribute("HauteurPlace")
while not H do
	task.wait(0.2)
	H = workspace:GetAttribute("HauteurPlace")
end
local angle = math.rad(G.angle)
local dehors = Vector3.new(math.sin(angle), 0, math.cos(angle)) -- vers l'extérieur de la place
local cote = Vector3.new(dehors.Z, 0, -dehors.X)
-- l'estrade est un peu plus basse que la place (sinon elle dépasse par-dessus les pavés) : tout ce qui est posé dessus suit
local H_PLACE = H
H -= 0.15
local C = dehors * G.centre + Vector3.new(0, H, 0) -- centre du demi-cercle, sur le mur
local RG = G.rayon

local MARBRE = Color3.fromRGB(242, 238, 230)
local MARBRE_GRIS = Color3.fromRGB(205, 200, 192)
local TUILE = Color3.fromRGB(186, 106, 74) -- même terre cuite que la place
local TUILE_FONCEE = Color3.fromRGB(150, 82, 58)
local OR = Color3.fromRGB(226, 182, 84)
local BOIS = Color3.fromRGB(120, 82, 54)

local galerie = Instance.new("Model")
galerie.Name = "GalerieBoutiques"
pcall(function()
	galerie.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
end)

local function piece(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = true
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = p.Parent or galerie
	return p
end
local DEBOUT = CFrame.Angles(0, 0, math.rad(90)) -- un cylindre couché devient un disque à plat
-- point au rayon r autour du centre, à l'angle phi (0 = vers l'extérieur, + = côté droit)
local function autour(phi, r, y)
	local d = dehors * math.cos(phi) + cote * math.sin(phi)
	return C + d * r + Vector3.new(0, y or 0, 0)
end
local function dansLaPlace(p)
	return Vector3.new(p.X, 0, p.Z).Magnitude < G.centre + 1
end

-- ===== Sol : une estrade en marbre (dehors, à la hauteur de la place), avec un liseré doré =====
local EPAISSEUR = H + 2
piece({ Name = "Estrade", Shape = Enum.PartType.Cylinder, Size = Vector3.new(EPAISSEUR, RG * 2, RG * 2), Material = Enum.Material.Marble, Color = MARBRE,
	CFrame = CFrame.new(C.X, H - 0.05 - EPAISSEUR / 2, C.Z) * DEBOUT }) -- sous les pavés de la place (sinon une plateforme grise dépasse sous les boutiques)
piece({ Name = "BordEstrade", Shape = Enum.PartType.Cylinder, Size = Vector3.new(EPAISSEUR - 0.3, RG * 2 + 1.6, RG * 2 + 1.6), Material = Enum.Material.Slate,
	Color = Color3.fromRGB(110, 104, 100), CFrame = CFrame.new(C.X, H - 0.2 - EPAISSEUR / 2, C.Z) * DEBOUT })
galerie.Parent = workspace -- (déjà là pour que les dalles se posent sur l'estrade)
-- motif au sol : un grand cercle de dalles en terre cuite et des rayons, posés sur le vrai sol (place ou estrade)
local rayonSol = RaycastParams.new()
rayonSol.FilterType = Enum.RaycastFilterType.Exclude
local function hauteurSol(p)
	rayonSol.FilterDescendantsInstances = { galerie:FindFirstChild("Decor") or galerie }
	local t = workspace:Raycast(Vector3.new(p.X, H_PLACE + 6, p.Z), Vector3.new(0, -12, 0), rayonSol)
	return t and t.Position.Y or H
end
local decor = Instance.new("Model")
decor.Name = "Decor"
decor.Parent = galerie
for k = 0, 59 do
	local phi = (k + 0.5) / 60 * math.pi * 2
	local p = autour(phi, RG - 4)
	if dansLaPlace(p) then
		continue -- sur la place, ce sont la boutique d'œufs et l'armurerie
	end
	local y = hauteurSol(p)
	piece({ Name = "DalleCercle", Size = Vector3.new(2 * math.pi * (RG - 4) / 60 + 0.1, 0.12, 2.6), Material = Enum.Material.Slate,
		Color = k % 2 == 0 and TUILE or Color3.fromRGB(222, 196, 150), CFrame = CFrame.lookAt(Vector3.new(p.X, y + 0.06, p.Z), Vector3.new(C.X, y + 0.06, C.Z)),
		CanCollide = false, Parent = decor })
end

-- ===== Colonnade en arc (moitié dehors) : colonnes de marbre, arches, toit en tuiles =====
local HAUT_COLONNE = 15
local ouverture = math.rad(11) -- passage au milieu (le chemin vers la base)
local colonnes = {}
for k = -8, 8 do
	local phi = k / 8 * math.rad(86)
	if math.abs(phi) > ouverture * 0.6 then
		table.insert(colonnes, phi)
	end
end
for _, phi in colonnes do
	local p = autour(phi, RG - 1.5)
	piece({ Name = "BaseColonne", Size = Vector3.new(3.2, 1, 3.2), Material = Enum.Material.Marble, Color = MARBRE_GRIS, CFrame = CFrame.new(p + Vector3.new(0, 0.5, 0)) })
	piece({ Name = "Colonne", Shape = Enum.PartType.Cylinder, Size = Vector3.new(HAUT_COLONNE, 2.2, 2.2), Material = Enum.Material.Marble, Color = MARBRE,
		CFrame = CFrame.new(p + Vector3.new(0, 1 + HAUT_COLONNE / 2, 0)) * DEBOUT })
	-- cannelures dorées discrètes
	for b = 0, 1 do
		piece({ Name = "Bague", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.35, 2.5, 2.5), Material = Enum.Material.Metal, Color = OR,
			CFrame = CFrame.new(p + Vector3.new(0, 1.6 + b * (HAUT_COLONNE - 1.2), 0)) * DEBOUT })
	end
	piece({ Name = "Chapiteau", Size = Vector3.new(3.4, 1, 3.4), Material = Enum.Material.Marble, Color = MARBRE_GRIS,
		CFrame = CFrame.new(p + Vector3.new(0, 1.5 + HAUT_COLONNE, 0)) })
end
-- arches et toit entre deux colonnes voisines (pas au-dessus du passage)
for i = 1, #colonnes - 1 do
	local a, b = colonnes[i], colonnes[i + 1]
	local passage = a < 0 and b > 0
	local pa, pb = autour(a, RG - 1.5, 2 + HAUT_COLONNE), autour(b, RG - 1.5, 2 + HAUT_COLONNE)
	local milieu = (pa + pb) / 2
	local longueur = (pb - pa).Magnitude
	-- poutre en arc (légèrement bombée : 6 morceaux)
	local avant = nil
	for s = 0, 6 do
		local t = s / 6
		local point = pa:Lerp(pb, t) + Vector3.new(0, math.sin(t * math.pi) * (passage and 3 or 1.6), 0)
		if avant then
			piece({ Name = "Arche", Size = Vector3.new(1.6, 1.4, (point - avant).Magnitude + 0.3), Material = Enum.Material.Marble, Color = MARBRE,
				CFrame = CFrame.lookAt((point + avant) / 2, point) })
		end
		avant = point
	end
	-- toit : un pan de tuiles qui descend de la colonnade vers l'extérieur, et un autre vers l'intérieur
	local versCentre = (Vector3.new(C.X, milieu.Y, C.Z) - milieu).Unit
	local largeur = longueur + 1.2
	local repere = CFrame.lookAt(milieu, milieu + versCentre)
	local pan = piece({ Name = "Toit", Size = Vector3.new(largeur, 0.6, 10), Material = Enum.Material.Slate, Color = TUILE,
		CFrame = repere * CFrame.new(0, 2.6, -3.5) * CFrame.Angles(math.rad(-14), 0, 0) })
	for r = 0, 4 do
		piece({ Name = "RangTuiles", Size = Vector3.new(largeur + 0.1, 0.3, 0.45), Material = Enum.Material.Slate, Color = TUILE_FONCEE,
			CFrame = pan.CFrame * CFrame.new(0, 0.4, -4.5 + r * 2.2), CanCollide = false })
	end
	piece({ Name = "Corniche", Size = Vector3.new(largeur, 1, 1.2), Material = Enum.Material.Marble, Color = MARBRE_GRIS, CFrame = repere * CFrame.new(0, 1.2, 0.4) })
	piece({ Name = "FiletOr", Size = Vector3.new(largeur, 0.2, 0.2), Material = Enum.Material.Metal, Color = OR, CFrame = repere * CFrame.new(0, 0.6, -0.25), CanCollide = false })
end

-- grande enseigne au-dessus du passage
do
	local p = autour(0, RG - 1.5, 2 + HAUT_COLONNE + 5)
	local repere = CFrame.lookAt(p, Vector3.new(C.X, p.Y, C.Z))
	local panneau = piece({ Name = "Enseigne", Size = Vector3.new(22, 4.6, 0.8), Material = Enum.Material.Wood, Color = BOIS, CFrame = repere })
	piece({ Name = "CadreEnseigne", Size = Vector3.new(23, 5.4, 0.5), Material = Enum.Material.Metal, Color = OR, CFrame = repere * CFrame.new(0, 0, 0.4) })
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0
		gui.Parent = panneau
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.LuckiestGuy
		t.TextScaled = true
		t.Text = "SHOP GALLERY"
		t.TextColor3 = Color3.fromRGB(255, 236, 190)
		t.Parent = gui
		local trait = Instance.new("UIStroke")
		trait.Thickness = 5
		trait.Color = Color3.fromRGB(70, 40, 20)
		trait.Parent = t
		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0.14, 0)
		pad.PaddingBottom = UDim.new(0.14, 0)
		pad.PaddingLeft = UDim.new(0.04, 0)
		pad.PaddingRight = UDim.new(0.04, 0)
		pad.Parent = t
	end
end

-- marches au bout du passage (de l'estrade jusqu'à l'herbe)
do
	local bas = autour(0, RG + 0.8)
	local repere = CFrame.lookAt(Vector3.new(bas.X, 0, bas.Z), Vector3.new(bas.X, 0, bas.Z) + dehors)
	local nombre = math.max(1, math.ceil(H / 0.6))
	for m = 1, nombre do
		local hauteur = H - (m - 0.5) * H / nombre
		piece({ Name = "Marche", Size = Vector3.new(16, H / nombre, 1.6), Material = Enum.Material.Marble, Color = m % 2 == 0 and MARBRE or MARBRE_GRIS,
			CFrame = repere * CFrame.new(0, hauteur - H / nombre / 2 + 0.01, -(m - 1) * 1.6 - 0.8) })
	end
end

-- ===== Les œufs premium =====
local evNotif = remotes:WaitForChild("Notification")
local function estAdmin(joueur)
	return RunService:IsStudio() or joueur:GetAttribute("Admin") == true
end
local PLACES = { -math.rad(52), math.rad(52), 0 } -- Aurore à gauche, Galaxie à droite, Abysses au milieu (le plus rare)
local RAYONS = { RG * 0.62, RG * 0.62, RG * 0.4 }
for i, cle in Config.LISTE_OEUFS_PREMIUM do
	local oeuf = Config.OEUFS_PREMIUM[cle]
	local base = autour(PLACES[i], RAYONS[i])
	local repere = CFrame.lookAt(base, Vector3.new(C.X, base.Y, C.Z))
	local grand = i == 3
	local modele = Instance.new("Model")
	modele.Name = "OeufPremium_" .. cle
	modele.Parent = galerie
	local couleur = oeuf.style.couleur2 or oeuf.couleur
	-- socle rond à étages : marbre, anneau lumineux de la couleur de l'œuf, plateau
	local r = grand and 5.2 or 4.4
	piece({ Name = "Socle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, r * 2, r * 2), Material = Enum.Material.Marble, Color = MARBRE_GRIS,
		CFrame = repere * CFrame.new(0, 0.6, 0) * DEBOUT, Parent = modele })
	piece({ Name = "Socle2", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.6, r * 1.6, r * 1.6), Material = Enum.Material.Marble, Color = MARBRE,
		CFrame = repere * CFrame.new(0, 2, 0) * DEBOUT, Parent = modele })
	local anneau = piece({ Name = "AnneauLumineux", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, r * 1.7, r * 1.7), Material = Enum.Material.Neon,
		Color = couleur, CFrame = repere * CFrame.new(0, 2.85, 0) * DEBOUT, CanCollide = false, Parent = modele })
	piece({ Name = "Plateau", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, r * 1.3, r * 1.3), Material = Enum.Material.Metal, Color = OR,
		CFrame = repere * CFrame.new(0, 3.05, 0) * DEBOUT, Parent = modele })
	TweenService:Create(anneau, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.55 }):Play()
	-- l'œuf en 3D, qui flotte et tourne doucement au-dessus du socle
	local taille = grand and 6.4 or 5.2
	local origine = repere * CFrame.new(0, 3.3 + taille * 0.62, 0)
	local oeuf3D = ModelesOeufs.creer(oeuf.style, taille, origine, true)
	oeuf3D.Name = "Oeuf"
	oeuf3D.Parent = modele
	local pivot = oeuf3D:GetPivot()
	task.spawn(function()
		local t = math.random() * 6
		while oeuf3D.Parent do
			t += task.wait(1 / 20)
			oeuf3D:PivotTo(CFrame.new(pivot.Position + Vector3.new(0, math.sin(t * 1.4) * 0.5, 0)) * CFrame.Angles(0, t * 0.6, 0) * pivot.Rotation)
		end
	end)
	-- lumière, étincelles et petit rayon de la couleur de l'œuf
	local centre = piece({ Name = "CentreLumiere", Size = Vector3.new(1, 1, 1), Transparency = 1, CanCollide = false, CanQuery = false,
		CFrame = origine, Parent = modele })
	local lumiere = Instance.new("PointLight")
	lumiere.Color = couleur
	lumiere.Range = grand and 22 or 16
	lumiere.Brightness = 1.6
	lumiere.Parent = centre
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(couleur:Lerp(Color3.new(1, 1, 1), 0.4), Color3.new(1, 1, 1))
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new(0.2, 1)
	e.Lifetime = NumberRange.new(1, 1.8)
	e.Speed = NumberRange.new(1, 3)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = grand and 14 or 9
	e.Parent = centre

	-- étiquette : nom, prix, et les chances EXACTES par rareté
	local etiquette = Instance.new("BillboardGui")
	etiquette.Size = UDim2.fromOffset(240, 190)
	etiquette.StudsOffsetWorldSpace = Vector3.new(0, taille * 0.75 + 2.5, 0)
	etiquette.MaxDistance = 70
	etiquette.LightInfluence = 0
	etiquette.Parent = centre
	local fond = Instance.new("Frame")
	fond.Size = UDim2.fromScale(1, 1)
	fond.BackgroundColor3 = Color3.fromRGB(34, 26, 58)
	fond.BackgroundTransparency = 0.12
	fond.Parent = etiquette
	Instance.new("UICorner", fond).CornerRadius = UDim.new(0, 16)
	local bordure = Instance.new("UIStroke")
	bordure.Color = couleur
	bordure.Thickness = 2.5
	bordure.Parent = fond
	local liste = Instance.new("UIListLayout")
	liste.HorizontalAlignment = Enum.HorizontalAlignment.Center
	liste.Padding = UDim.new(0, 2)
	liste.SortOrder = Enum.SortOrder.LayoutOrder
	liste.Parent = fond
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = fond
	local function ligne(texte, hauteur, couleurTexte, police, ordre)
		local t = Instance.new("TextLabel")
		t.Size = UDim2.new(1, 0, 0, hauteur)
		t.BackgroundTransparency = 1
		t.Font = police or Enum.Font.GothamBold
		t.TextScaled = true
		t.Text = texte
		t.TextColor3 = couleurTexte
		t.LayoutOrder = ordre
		t.Parent = fond
		return t
	end
	ligne(string.upper(oeuf.nom), 28, Color3.new(1, 1, 1), Enum.Font.LuckiestGuy, 1)
	ligne(oeuf.id ~= 0 and (oeuf.robux .. " R$") or (oeuf.robux .. " R$  -  soon"), 20, Color3.fromRGB(120, 255, 150), Enum.Font.GothamBlack, 2)
	local chances = Config.chancesPremium(cle)
	local ordreRaretes = {}
	for rarete, pourcent in chances do
		table.insert(ordreRaretes, { rarete, pourcent })
	end
	table.sort(ordreRaretes, function(a, b)
		return Config.RARETES[a[1]].ordre < Config.RARETES[b[1]].ordre
	end)
	for k, rp in ordreRaretes do
		local pourcent = rp[2]
		local texte = pourcent >= 1 and string.format("%s : %.1f %%", rp[1], pourcent) or string.format("%s : %.2f %%", rp[1], pourcent)
		ligne(texte, 20, Config.RARETES[rp[1]].couleur, Enum.Font.GothamBold, 2 + k)
	end
	ligne(#oeuf.pets .. " possible pets", 16, Color3.fromRGB(190, 180, 230), Enum.Font.Gotham, 20)
	etiquette.Size = UDim2.fromOffset(240, 78 + #ordreRaretes * 22 + 18)

	-- achat
	local invite = Instance.new("ProximityPrompt")
	invite.ActionText = "Buy (" .. oeuf.robux .. " R$)"
	invite.ObjectText = oeuf.nom
	invite.HoldDuration = 0.3
	invite.MaxActivationDistance = 12
	invite.RequiresLineOfSight = false
	invite.Parent = centre
	invite.Triggered:Connect(function(joueur)
		if oeuf.id ~= 0 then
			MarketplaceService:PromptProductPurchase(joueur, oeuf.id)
		elseif estAdmin(joueur) then
			-- pas encore d'ID : l'admin peut l'ouvrir gratuitement pour tester (personne d'autre)
			local ev = ServerStorage:FindFirstChild("OuvrirOeufPremium")
			if ev then
				ev:Fire(joueur, cle)
				evNotif:FireClient(joueur, "Admin test: " .. oeuf.nom .. " opened for free")
			end
		else
			evNotif:FireClient(joueur, oeuf.nom .. " coming soon!")
		end
	end)
end

print("[Galerie] galerie des boutiques construite (œufs premium : " .. table.concat(Config.LISTE_OEUFS_PREMIUM, ", ") .. ")")
