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

-- Zone collée à la boutique, dans le même style que la zone ronde d'origine (disques lisses, anneau néon qui pulse,
-- pointillés, mur de lumière bas, étincelles), mais seulement la moitié avant se voit : le disque est centré
-- sur le bord du plancher, sa moitié arrière est cachée dans le plancher de la boutique.
-- cfBord = milieu du bord avant de la boutique, le demi-cercle visible va vers l'avant (-Z de cfBord).
-- Retourne la pièce de détection (attribut DemiCercle = true : seul le côté avant compte).
function ZoneLumineuse.creerDemi(cfBord, rayon, couleur, _titre, parent, nomZone)
	local modele = Instance.new("Model")
	modele.Name = "ZoneLumineuse"
	modele.Parent = parent
	local diametre = rayon * 2
	local clair = couleur:Lerp(Color3.new(1, 1, 1), 0.55)
	local fonce = couleur:Lerp(Color3.new(0, 0, 0), 0.55)
	local couche = CFrame.Angles(0, 0, math.rad(90)) -- un cylindre couché devient un disque posé à plat
	-- disque sombre (bord), puis disque coloré : des cylindres lisses, pas de triangles
	piece(modele, { Name = "FondZone", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, diametre + 0.6, diametre + 0.6),
		CFrame = cfBord * CFrame.new(0, 0.05, 0) * couche, Color = fonce, Material = Enum.Material.SmoothPlastic })
	local zone = piece(modele, { Name = nomZone, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, diametre, diametre),
		CFrame = cfBord * CFrame.new(0, 0.12, 0) * couche, Color = couleur, Material = Enum.Material.SmoothPlastic, Transparency = 0.35 })
	zone:SetAttribute("DemiCercle", true)
	-- angle 0..pi : de la droite à la gauche en passant par l'avant (-Z)
	local function surArc(r, a, y)
		return cfBord * CFrame.new(math.cos(a) * r, y, -math.sin(a) * r) * CFrame.Angles(0, a + math.pi / 2, 0)
	end
	-- anneau lumineux du contour (moitié avant), qui pulse
	local anneau = {}
	local MORCEAUX = 20
	for k = 0, MORCEAUX - 1 do
		local a = math.pi * (k + 0.5) / MORCEAUX
		local p = piece(modele, { Name = "AnneauZone", Size = Vector3.new(math.pi * rayon / MORCEAUX + 0.08, 0.25, 0.5), CFrame = surArc(rayon, a, 0.2),
			Color = clair, Material = Enum.Material.Neon })
		table.insert(anneau, p)
	end
	-- petit arc intérieur en pointillés
	for k = 0, 11 do
		if k % 2 == 0 then
			local r = rayon * 0.72
			local a = math.pi * (k + 0.5) / 12
			piece(modele, { Name = "PointilleZone", Size = Vector3.new(math.pi * r / 12, 0.18, 0.25), CFrame = surArc(r, a, 0.17),
				Color = clair, Material = Enum.Material.Neon })
		end
	end
	-- mur de lumière bas le long de l'arc (champ de force animé)
	local murs = {}
	for k = 0, MORCEAUX - 1 do
		local a = math.pi * (k + 0.5) / MORCEAUX
		local m = piece(modele, { Name = "MurLumiere", Size = Vector3.new(math.pi * rayon / MORCEAUX + 0.05, 2.2, 0.12), CFrame = surArc(rayon, a, 1.2),
			Color = couleur, Material = Enum.Material.ForceField, Transparency = 0.2 })
		table.insert(murs, m)
	end
	-- étincelles qui montent du demi-disque, et une lumière douce
	local emetteur = piece(modele, { Name = "EtincellesZone", Size = Vector3.new(diametre * 0.8, 0.2, rayon * 0.8),
		CFrame = cfBord * CFrame.new(0, 0.3, -rayon * 0.45), Transparency = 1 })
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
	for _, p in anneau do
		TweenService:Create(p, TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.45 }):Play()
	end
	for _, m in murs do
		TweenService:Create(m, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.6 }):Play()
	end
	return zone
end

return ZoneLumineuse
