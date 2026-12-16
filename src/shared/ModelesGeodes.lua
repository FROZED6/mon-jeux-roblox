-- Modèle 3D d'une géode : une pierre rugueuse ouverte sur un cœur de cristaux.
-- Utilisée dans les mains du joueur et sur les étagères de la boutique.
local ModelesGeodes = {}

-- boules de pierre qui forment une roche irrégulière : position, taille
local ROCHE = {
	{ Vector3.new(0, 0, 0.15), 1.0 },
	{ Vector3.new(0.28, 0.12, 0.25), 0.78 },
	{ Vector3.new(-0.3, -0.05, 0.22), 0.8 },
	{ Vector3.new(0.05, 0.3, 0.3), 0.7 },
	{ Vector3.new(0, -0.28, 0.18), 0.75 },
}
-- cristaux qui sortent de l'ouverture : position, rotation (degrés), longueur, épaisseur
local CRISTAUX = {
	{ Vector3.new(0, 0.05, -0.28), Vector3.new(-70, 0, 0), 0.62, 0.2 },
	{ Vector3.new(0.16, 0.12, -0.24), Vector3.new(-60, -20, -25), 0.48, 0.16 },
	{ Vector3.new(-0.17, 0.1, -0.24), Vector3.new(-60, 20, 25), 0.5, 0.16 },
	{ Vector3.new(0.1, -0.12, -0.25), Vector3.new(-80, -15, 20), 0.42, 0.14 },
	{ Vector3.new(-0.12, -0.14, -0.25), Vector3.new(-85, 15, -20), 0.4, 0.14 },
	{ Vector3.new(0.02, 0.24, -0.2), Vector3.new(-40, 0, 0), 0.36, 0.13 },
	{ Vector3.new(0.24, -0.02, -0.2), Vector3.new(-70, -35, -40), 0.34, 0.12 },
	{ Vector3.new(-0.25, -0.02, -0.2), Vector3.new(-70, 35, 40), 0.34, 0.12 },
}

local function nouvellePiece(modele, nom, taille, cframe, couleur, matiere, ancre)
	local p = Instance.new("Part")
	p.Name = nom
	p.Size = taille
	p.CFrame = cframe
	p.Color = couleur
	p.Material = matiere
	p.Anchored = ancre
	p.CanCollide = false
	p.CanQuery = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = modele
	return p
end

-- echelle : taille de la géode en studs. ancre : true pour un décor fixe.
-- Renvoie le modèle ; sa pièce « Coeur » est au centre.
function ModelesGeodes.creer(couleur, echelle, origine, ancre)
	origine = origine or CFrame.new()
	local modele = Instance.new("Model")
	modele.Name = "Geode"

	local coeur = nouvellePiece(modele, "Coeur", Vector3.new(0.5, 0.5, 0.5) * echelle, origine, couleur:Lerp(Color3.new(0, 0, 0), 0.5),
		Enum.Material.SmoothPlastic, ancre)
	coeur.Transparency = 1
	modele.PrimaryPart = coeur

	for i, boule in ROCHE do
		local gris = Color3.fromRGB(128, 120, 112):Lerp(Color3.fromRGB(90, 84, 80), (i % 3) / 3)
		local p = nouvellePiece(modele, "Roche", Vector3.new(1, 1, 1) * boule[2] * echelle * 0.82, origine * CFrame.new(boule[1] * echelle), gris,
			Enum.Material.Slate, ancre)
		p.Shape = Enum.PartType.Ball
	end
	-- l'intérieur creux, foncé, avec une bordure blanche comme une vraie géode
	local bord = nouvellePiece(modele, "Bord", Vector3.new(0.1, 0.78, 0.78) * echelle, origine * CFrame.new(0, 0.02 * echelle, -0.27 * echelle)
		* CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(235, 232, 225), Enum.Material.Marble, ancre)
	bord.Shape = Enum.PartType.Cylinder
	local fond = nouvellePiece(modele, "Fond", Vector3.new(0.12, 0.66, 0.66) * echelle, origine * CFrame.new(0, 0.02 * echelle, -0.29 * echelle)
		* CFrame.Angles(0, math.rad(90), 0), couleur:Lerp(Color3.new(0, 0, 0), 0.55), Enum.Material.SmoothPlastic, ancre)
	fond.Shape = Enum.PartType.Cylinder

	for i, cristal in CRISTAUX do
		local rotation = cristal[2]
		local cf = origine * CFrame.new(cristal[1] * echelle)
			* CFrame.Angles(math.rad(rotation.X), math.rad(rotation.Y), math.rad(rotation.Z))
			* CFrame.new(0, cristal[3] * echelle / 2, 0)
		local teinte = couleur:Lerp(Color3.new(1, 1, 1), i % 2 == 0 and 0.35 or 0.1)
		local p = nouvellePiece(modele, "Cristal", Vector3.new(cristal[4], cristal[3], cristal[4]) * echelle, cf, teinte, Enum.Material.Glass, ancre)
		p.Transparency = 0.15
		p.Reflectance = 0.1
		-- pointe du cristal
		local pointe = nouvellePiece(modele, "Pointe", Vector3.new(cristal[4] * 0.7, cristal[4] * 0.7, cristal[4] * 0.7) * echelle,
			cf * CFrame.new(0, cristal[3] * echelle / 2, 0) * CFrame.Angles(0, math.rad(45), 0), teinte:Lerp(Color3.new(1, 1, 1), 0.3),
			Enum.Material.Glass, ancre)
		pointe.Transparency = 0.1
	end
	local lueur = Instance.new("PointLight")
	lueur.Color = couleur
	lueur.Range = 4 * echelle
	lueur.Brightness = 0.6
	lueur.Parent = coeur

	if not ancre then
		-- tout est soudé au cœur pour pouvoir le tenir en main
		for _, p in modele:GetChildren() do
			if p:IsA("BasePart") and p ~= coeur then
				local soudure = Instance.new("WeldConstraint")
				soudure.Part0 = coeur
				soudure.Part1 = p
				soudure.Parent = p
			end
		end
	end
	return modele
end

return ModelesGeodes
