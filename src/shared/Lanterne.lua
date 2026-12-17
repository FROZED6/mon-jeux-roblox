-- Une vraie lanterne détaillée : socle et toit en métal, quatre montants, vitres,
-- une flamme qui vacille à l'intérieur et un anneau pour l'accrocher.
-- Lanterne.creer(cframe, parent, echelle) : cframe = le centre de la lanterne.
local Lanterne = {}

local METAL = Color3.fromRGB(38, 36, 40)
local LAITON = Color3.fromRGB(176, 132, 64)

local function piece(modele, nom, taille, cf, couleur, matiere, forme)
	local p = Instance.new("Part")
	p.Name = nom
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = taille
	p.CFrame = cf
	p.Color = couleur
	p.Material = matiere
	if forme then
		p.Shape = forme
	end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = modele
	return p
end

function Lanterne.creer(cf, parent, echelle)
	local e = echelle or 1
	local modele = Instance.new("Model")
	modele.Name = "Lanterne"
	local l, h = 1.1 * e, 1.5 * e -- largeur et hauteur de la cage vitrée
	-- socle en deux étages
	piece(modele, "Socle", Vector3.new(l + 0.3 * e, 0.18 * e, l + 0.3 * e), cf * CFrame.new(0, -h / 2 - 0.09 * e, 0), METAL, Enum.Material.Metal)
	piece(modele, "Socle2", Vector3.new(l * 0.7, 0.14 * e, l * 0.7), cf * CFrame.new(0, -h / 2 - 0.25 * e, 0), METAL, Enum.Material.Metal)
	-- quatre montants aux coins
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			piece(modele, "Montant", Vector3.new(0.1 * e, h, 0.1 * e), cf * CFrame.new(x * l / 2, 0, z * l / 2), METAL, Enum.Material.Metal)
		end
	end
	-- vitres légèrement teintées
	for k = 0, 3 do
		local face = cf * CFrame.Angles(0, k * math.pi / 2, 0) * CFrame.new(0, 0, l / 2)
		piece(modele, "Vitre", Vector3.new(l - 0.08 * e, h - 0.05 * e, 0.04 * e), face, Color3.fromRGB(255, 236, 200), Enum.Material.Glass).Transparency = 0.55
		-- barre horizontale au milieu de chaque vitre
		piece(modele, "Barre", Vector3.new(l, 0.06 * e, 0.06 * e), face * CFrame.new(0, h * 0.1, 0.02 * e), METAL, Enum.Material.Metal)
	end
	-- bougie et flamme
	piece(modele, "Bougie", Vector3.new(0.4 * e, 0.3 * e, 0.4 * e), cf * CFrame.new(0, -h / 2 + 0.15 * e, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(245, 238, 220), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	local flamme = piece(modele, "Flamme", Vector3.new(0.28 * e, 0.5 * e, 0.28 * e), cf * CFrame.new(0, -h / 2 + 0.6 * e, 0), Color3.fromRGB(255, 170, 60),
		Enum.Material.Neon, Enum.PartType.Ball)
	local coeur = piece(modele, "CoeurFlamme", Vector3.new(0.14 * e, 0.26 * e, 0.14 * e), cf * CFrame.new(0, -h / 2 + 0.52 * e, 0), Color3.fromRGB(255, 240, 180),
		Enum.Material.Neon, Enum.PartType.Ball)
	coeur.Transparency = 0.1
	local lumiere = Instance.new("PointLight")
	lumiere.Color = Color3.fromRGB(255, 190, 120)
	lumiere.Range = 14 * math.max(1, e)
	lumiere.Brightness = 1.1
	lumiere.Shadows = false
	lumiere.Parent = flamme
	-- toit en trois étages qui rétrécissent, petite boule et anneau en laiton
	piece(modele, "Toit1", Vector3.new(l + 0.35 * e, 0.16 * e, l + 0.35 * e), cf * CFrame.new(0, h / 2 + 0.08 * e, 0), METAL, Enum.Material.Metal)
	piece(modele, "Toit2", Vector3.new(l * 0.8, 0.2 * e, l * 0.8), cf * CFrame.new(0, h / 2 + 0.26 * e, 0), METAL, Enum.Material.Metal)
	piece(modele, "Toit3", Vector3.new(l * 0.5, 0.2 * e, l * 0.5), cf * CFrame.new(0, h / 2 + 0.46 * e, 0), METAL, Enum.Material.Metal)
	piece(modele, "Boule", Vector3.new(0.26 * e, 0.26 * e, 0.26 * e), cf * CFrame.new(0, h / 2 + 0.66 * e, 0), LAITON, Enum.Material.Metal, Enum.PartType.Ball)
	piece(modele, "Anneau", Vector3.new(0.08 * e, 0.42 * e, 0.42 * e), cf * CFrame.new(0, h / 2 + 0.95 * e, 0) * CFrame.Angles(0, math.rad(90), 0), LAITON,
		Enum.Material.Metal, Enum.PartType.Cylinder).Transparency = 0
	modele.Parent = parent
	return modele
end

return Lanterne
