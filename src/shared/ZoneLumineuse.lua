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

-- Zone plate (2D) collée à la boutique, tout au sol (rien ne monte en hauteur) : un voile HOLOGRAPHIQUE
-- translucide de la couleur de la boutique (jaune pour les œufs, bleu pour l'armurerie : on voit le sol à travers,
-- il ondule tout seul) et l'anneau néon du rebord qui pulse, comme avant.
-- Seule la moitié avant se voit : le disque est centré sur le bord du plancher, sa moitié arrière est cachée dedans.
-- cfBord = milieu du bord avant de la boutique, le demi-cercle visible va vers l'avant (-Z de cfBord).
-- Retourne la pièce de détection (attribut DemiCercle = true : seul le côté avant compte).
function ZoneLumineuse.creerDemi(cfBord, rayon, couleur, titre, parent, nomZone)
	local modele = Instance.new("Model")
	modele.Name = "ZoneLumineuse"
	modele.Parent = parent
	local diametre = rayon * 2
	local clair = couleur:Lerp(Color3.new(1, 1, 1), 0.3) -- rebord moins blanc, moins éblouissant
	local couche = CFrame.Angles(0, 0, math.rad(90)) -- un cylindre couché devient un disque posé à plat
	-- léger voile de couleur (très transparent) + voile holographique animé (c'est la pièce de détection)
	piece(modele, { Name = "TeinteZone", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.06, diametre, diametre),
		CFrame = cfBord * CFrame.new(0, 0.08, 0) * couche, Color = couleur, Material = Enum.Material.Neon, Transparency = 0.72 }) -- couleur vive mais on voit le sol à travers
	local zone = piece(modele, { Name = nomZone, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, diametre, diametre),
		CFrame = cfBord * CFrame.new(0, 0.12, 0) * couche, Color = couleur, Material = Enum.Material.ForceField, Transparency = 0.2 })
	zone:SetAttribute("DemiCercle", true)
	-- angle 0..pi : de la droite à la gauche en passant par l'avant (-Z)
	local function surArc(r, a, y)
		return cfBord * CFrame.new(math.cos(a) * r, y, -math.sin(a) * r) * CFrame.Angles(0, a + math.pi / 2, 0)
	end
	-- anneau lumineux du rebord (moitié avant), qui pulse
	local anneau = {}
	local MORCEAUX = 20
	for k = 0, MORCEAUX - 1 do
		local a = math.pi * (k + 0.5) / MORCEAUX
		local p = piece(modele, { Name = "AnneauZone", Size = Vector3.new(math.pi * rayon / MORCEAUX + 0.08, 0.06, 0.5), CFrame = surArc(rayon, a, 0.2),
			Color = clair, Material = Enum.Material.Neon, Transparency = 0.25 })
		table.insert(anneau, p)
	end
	for _, p in anneau do
		TweenService:Create(p, TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.6 }):Play()
	end
	-- une lumière douce juste au-dessus du sol, pour que la zone brille un peu
	local lueur = piece(modele, { Name = "LueurZone", Size = Vector3.new(0.2, 0.2, 0.2), CFrame = cfBord * CFrame.new(0, 0.4, -rayon * 0.45), Transparency = 1 })
	local lumiere = Instance.new("PointLight")
	lumiere.Color = couleur
	lumiere.Range = diametre
	lumiere.Brightness = 1
	lumiere.Shadows = false
	lumiere.Parent = lueur
	-- titre en relief qui lévite juste au-dessus de la zone : plusieurs couches de texte serrées
	-- (devant blanc et couleur, derrière de plus en plus foncé) donnent l'épaisseur, et tout monte et descend doucement
	if titre then
		local LARGEUR, HAUTEUR, COUCHES = rayon * 1.05, rayon * 0.3, 6
		local fonce = couleur:Lerp(Color3.new(0, 0, 0), 0.55)
		for k = COUCHES - 1, 0, -1 do
			local cf = cfBord * CFrame.new(0, 2.4, -rayon * 0.55 + k * 0.07)
			local plaque = piece(modele, { Name = "TitreZone3D", Size = Vector3.new(LARGEUR, HAUTEUR, 0.05), CFrame = cf, Transparency = 1 })
			local gui = Instance.new("SurfaceGui")
			gui.Face = Enum.NormalId.Front
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.PixelsPerStud = 60
			gui.LightInfluence = 0
			gui.Brightness = k == 0 and 1.3 or 1
			gui.MaxDistance = 150
			gui.Parent = plaque
			local t = Instance.new("TextLabel")
			t.Size = UDim2.fromScale(1, 1)
			t.BackgroundTransparency = 1
			t.Font = Enum.Font.LuckiestGuy
			t.TextScaled = true
			t.Text = titre
			t.Parent = gui
			if k == 0 then
				t.TextColor3 = Color3.new(1, 1, 1)
				local degrade = Instance.new("UIGradient")
				degrade.Rotation = 90
				degrade.Color = ColorSequence.new(Color3.new(1, 1, 1), couleur:Lerp(Color3.new(1, 1, 1), 0.25))
				degrade.Parent = t
				local trait = Instance.new("UIStroke")
				trait.Thickness = 5
				trait.Color = fonce
				trait.Parent = t
			else
				t.TextColor3 = couleur:Lerp(Color3.new(0, 0, 0), 0.35 + k * 0.06)
				local trait = Instance.new("UIStroke")
				trait.Thickness = 5
				trait.Color = fonce:Lerp(Color3.new(0, 0, 0), k * 0.08)
				trait.Parent = t
			end
			-- (lancé un peu plus tard : la boutique est agrandie et placée après sa création)
			task.delay(3, function()
				if plaque.Parent then
					TweenService:Create(plaque, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
						{ CFrame = plaque.CFrame + Vector3.new(0, 0.45, 0) }):Play()
				end
			end)
		end
	end
	return zone
end

return ZoneLumineuse
