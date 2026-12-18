-- Zone au sol pour ouvrir une boutique (armurerie, œufs...) : comme dans les grands jeux,
-- un disque coloré avec un anneau lumineux qui pulse, un mur de lumière bas, des étincelles qui montent
-- et un grand titre qui flotte au-dessus (BillboardGui : il reste toujours lisible, jamais déformé).
-- ZoneLumineuse.creer(cfSol, diametre, couleur, titre, sousTitre, parent, nomZone) -> la pièce de détection
-- (un cylindre couché : son axe X est la hauteur, comme le lisent les scripts côté joueur)
local TweenService = game:GetService("TweenService")

local ZoneLumineuse = {}

local function piece(parent, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for cle, valeur in props do
		p[cle] = valeur
	end
	p.Parent = parent
	return p
end

function ZoneLumineuse.creer(cfSol, diametre, couleur, titre, sousTitre, parent, nomZone)
	local modele = Instance.new("Model")
	modele.Name = "ZoneLumineuse"
	modele.Parent = parent
	local clair = couleur:Lerp(Color3.new(1, 1, 1), 0.55)
	local fonce = couleur:Lerp(Color3.new(0, 0, 0), 0.55)
	local couche = CFrame.Angles(0, 0, math.rad(90)) -- un cylindre couché devient un disque posé à plat
	-- disque sombre (fond), puis disque coloré un peu plus petit
	piece(modele, { Name = "FondZone", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, diametre + 0.6, diametre + 0.6), CFrame = cfSol * CFrame.new(0, 0.05, 0) * couche,
		Color = fonce, Material = Enum.Material.SmoothPlastic })
	local zone = piece(modele, { Name = nomZone, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, diametre, diametre), CFrame = cfSol * CFrame.new(0, 0.1, 0) * couche,
		Color = couleur, Material = Enum.Material.SmoothPlastic, Transparency = 0.35 })
	-- anneau lumineux du contour : 40 morceaux qui se touchent (un vrai cercle, pas un disque plein)
	local rayon = diametre / 2
	local morceaux = 40
	local longueur = 2 * math.pi * rayon / morceaux + 0.08
	local anneau = {}
	for k = 0, morceaux - 1 do
		local a = k / morceaux * math.pi * 2
		local p = piece(modele, { Name = "AnneauZone", Size = Vector3.new(longueur, 0.25, 0.5),
			CFrame = cfSol * CFrame.new(math.cos(a) * rayon, 0.2, math.sin(a) * rayon) * CFrame.Angles(0, -a + math.pi / 2, 0),
			Color = clair, Material = Enum.Material.Neon })
		table.insert(anneau, p)
	end
	-- petit cercle intérieur en pointillés
	for k = 0, 23 do
		if k % 2 == 0 then
			local a = k / 24 * math.pi * 2
			local r = rayon * 0.72
			piece(modele, { Name = "PointilleZone", Size = Vector3.new(2 * math.pi * r / 24, 0.18, 0.25),
				CFrame = cfSol * CFrame.new(math.cos(a) * r, 0.17, math.sin(a) * r) * CFrame.Angles(0, -a + math.pi / 2, 0), Color = clair, Material = Enum.Material.Neon })
		end
	end
	-- mur de lumière bas tout autour (champ de force animé)
	local mur = piece(modele, { Name = "MurLumiere", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.2, diametre, diametre), CFrame = cfSol * CFrame.new(0, 1.2, 0) * couche,
		Color = couleur, Material = Enum.Material.ForceField, Transparency = 0.2 })
	-- étincelles qui montent du disque
	local emetteur = piece(modele, { Name = "EtincellesZone", Size = Vector3.new(diametre * 0.8, 0.2, diametre * 0.8), CFrame = cfSol * CFrame.new(0, 0.3, 0), Transparency = 1 })
	local particules = Instance.new("ParticleEmitter")
	particules.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	particules.Color = ColorSequence.new(clair, Color3.new(1, 1, 1))
	particules.LightEmission = 1
	particules.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	particules.Transparency = NumberSequence.new(0.2, 1)
	particules.Lifetime = NumberRange.new(1.2, 2)
	particules.Speed = NumberRange.new(2.5, 4.5)
	particules.SpreadAngle = Vector2.new(8, 8)
	particules.EmissionDirection = Enum.NormalId.Top
	particules.Rate = 14
	particules.Parent = emetteur
	local lumiere = Instance.new("PointLight")
	lumiere.Color = couleur
	lumiere.Range = diametre
	lumiere.Brightness = 1.2
	lumiere.Parent = emetteur
	-- l'anneau et le mur pulsent doucement
	for _, p in anneau do
		TweenService:Create(p, TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.45 }):Play()
	end
	TweenService:Create(mur, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.6 }):Play()
	-- titre qui flotte au-dessus
	local titreGui = Instance.new("BillboardGui")
	titreGui.Name = "TitreZone"
	titreGui.Size = UDim2.fromOffset(300, 90)
	titreGui.StudsOffsetWorldSpace = Vector3.new(0, 5.5, 0)
	titreGui.MaxDistance = 90
	titreGui.LightInfluence = 0
	titreGui.Parent = emetteur
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 0.62)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.LuckiestGuy
	t.TextScaled = true
	t.Text = titre
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Parent = titreGui
	local trait = Instance.new("UIStroke")
	trait.Thickness = 4
	trait.Color = fonce
	trait.Parent = t
	local degrade = Instance.new("UIGradient")
	degrade.Rotation = 90
	degrade.Color = ColorSequence.new(Color3.new(1, 1, 1), clair)
	degrade.Parent = t
	if sousTitre then
		local s = Instance.new("TextLabel")
		s.Position = UDim2.fromScale(0.1, 0.64)
		s.Size = UDim2.fromScale(0.8, 0.32)
		s.BackgroundTransparency = 1
		s.Font = Enum.Font.GothamBold
		s.TextScaled = true
		s.Text = sousTitre
		s.TextColor3 = clair
		s.Parent = titreGui
		local trait2 = Instance.new("UIStroke")
		trait2.Thickness = 2
		trait2.Color = fonce
		trait2.Parent = s
	end
	return zone
end

-- triangle plat fait de deux WedgePart (a, b, c : points du monde, tous à la même hauteur)
local function triangle(parent, a, b, c, epaisseur, props)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local droite = ac:Cross(ab).Unit
	local haut = bc:Cross(droite).Unit
	local fond = bc.Unit
	local hauteur = math.abs(ab:Dot(haut))
	for i, donnees in { { (a + b) / 2, droite, fond, math.abs(ab:Dot(fond)) }, { (a + c) / 2, -droite, -fond, math.abs(ac:Dot(fond)) } } do
		local w = Instance.new("WedgePart")
		w.Anchored = true
		w.CanCollide = false
		w.CanTouch = false
		w.CanQuery = false
		w.CastShadow = false
		w.TopSurface = Enum.SurfaceType.Smooth
		w.BottomSurface = Enum.SurfaceType.Smooth
		w.Size = Vector3.new(epaisseur, hauteur, donnees[4])
		w.CFrame = CFrame.fromMatrix(donnees[1], donnees[2], haut, donnees[3])
		for cle, valeur in props do
			w[cle] = valeur
		end
		w.Parent = parent
	end
end

-- demi-disque plat posé au sol, collé à la boutique : cfBord = milieu du bord droit (contre le comptoir),
-- le demi-cercle s'étend vers l'avant (-Z de cfBord). Rien en 3D : juste des couleurs au sol et un texte peint dessus.
-- Retourne la pièce de détection (cylindre couché invisible, attribut DemiCercle = true : seul le côté avant compte).
function ZoneLumineuse.creerDemi(cfBord, rayon, couleur, titre, parent, nomZone)
	local modele = Instance.new("Model")
	modele.Name = "ZoneLumineuse"
	modele.Parent = parent
	local clair = couleur:Lerp(Color3.new(1, 1, 1), 0.55)
	local fonce = couleur:Lerp(Color3.new(0, 0, 0), 0.5)
	local PARTS = 16
	local function demiDisque(r, y, props)
		local centre = (cfBord * CFrame.new(0, y, 0)).Position
		for k = 0, PARTS - 1 do
			local a1, a2 = math.pi * k / PARTS, math.pi * (k + 1) / PARTS
			local p1 = (cfBord * CFrame.new(math.cos(a1) * r, y, -math.sin(a1) * r)).Position
			local p2 = (cfBord * CFrame.new(math.cos(a2) * r, y, -math.sin(a2) * r)).Position
			triangle(modele, centre, p1, p2, 0.1, props)
		end
	end
	-- bordure foncée, puis le demi-disque coloré, puis un petit demi-disque clair au centre
	demiDisque(rayon + 0.5, 0.05, { Name = "BordZone", Color = fonce, Material = Enum.Material.SmoothPlastic })
	demiDisque(rayon, 0.1, { Name = "FondZone", Color = couleur, Material = Enum.Material.SmoothPlastic })
	demiDisque(rayon * 0.55, 0.14, { Name = "CoeurZone", Color = clair, Material = Enum.Material.SmoothPlastic })
	-- liseré lumineux le long de l'arc (à plat, il pulse doucement)
	local liseres = {}
	local r = rayon + 0.2
	for k = 0, PARTS - 1 do
		local a = math.pi * (k + 0.5) / PARTS
		local longueur = 2 * r * math.sin(math.pi / PARTS / 2) + 0.06
		local p = piece(modele, { Name = "LisereZone", Size = Vector3.new(longueur, 0.06, 0.32),
			CFrame = cfBord * CFrame.new(math.cos(a) * r, 0.17, -math.sin(a) * r) * CFrame.Angles(0, a + math.pi / 2, 0),
			Color = clair, Material = Enum.Material.Neon })
		table.insert(liseres, p)
	end
	for _, p in liseres do
		TweenService:Create(p, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.5 }):Play()
	end
	-- texte peint au sol, lisible quand on arrive devant la boutique
	if titre then
		local plaque = piece(modele, { Name = "TexteZone", Size = Vector3.new(rayon * 1.3, 0.05, rayon * 0.42),
			CFrame = cfBord * CFrame.new(0, 0.2, -rayon * 0.72), Transparency = 1 })
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Top
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0
		gui.Parent = plaque
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.LuckiestGuy
		t.TextScaled = true
		t.Text = titre
		t.TextColor3 = Color3.new(1, 1, 1)
		t.Rotation = 180 -- se lit depuis l'avant (en arrivant vers la boutique)
		t.Parent = gui
		local trait = Instance.new("UIStroke")
		trait.Thickness = 3
		trait.Color = fonce
		trait.Parent = t
	end
	-- pièce de détection : invisible, on garde la même forme qu'avant pour les scripts côté joueur
	local couche = CFrame.Angles(0, 0, math.rad(90))
	local zone = piece(modele, { Name = nomZone, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, rayon * 2, rayon * 2),
		CFrame = cfBord * CFrame.new(0, 0.1, 0) * couche, Transparency = 1 })
	zone:SetAttribute("DemiCercle", true)
	return zone
end

return ZoneLumineuse
