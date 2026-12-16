-- Modèle 3D d'un pet, construit avec des formes arrondies.
-- Utilisé pour la statue du centre et pour les pets qui fouillent dans les bases.
-- (On pourra le remplacer par des modèles faits dans Blender plus tard.)
local ModelesPets = {}

-- nom, taille, position, rotation (degrés), teinte : "principale", "claire", ou une couleur fixe
local PIECES = {
	{ "Corps", Vector3.new(2.4, 2.2, 2.9), Vector3.new(0, 1.45, 0.25), nil, "principale" },
	{ "Ventre", Vector3.new(1.6, 1.5, 1.4), Vector3.new(0, 1.25, -0.85), nil, "claire" },
	{ "Tete", Vector3.new(2.5, 2.3, 2.3), Vector3.new(0, 3.1, -0.95), nil, "principale" },
	{ "Museau", Vector3.new(1.2, 0.85, 0.8), Vector3.new(0, 2.75, -2.05), nil, "claire" },
	{ "Nez", Vector3.new(0.45, 0.32, 0.3), Vector3.new(0, 3.02, -2.45), nil, Color3.fromRGB(40, 30, 35) },
	{ "OeilG", Vector3.new(0.5, 0.65, 0.3), Vector3.new(-0.58, 3.32, -2.0), nil, Color3.fromRGB(25, 20, 30) },
	{ "OeilD", Vector3.new(0.5, 0.65, 0.3), Vector3.new(0.58, 3.32, -2.0), nil, Color3.fromRGB(25, 20, 30) },
	{ "RefletG", Vector3.new(0.17, 0.22, 0.1), Vector3.new(-0.5, 3.48, -2.15), nil, Color3.new(1, 1, 1) },
	{ "RefletD", Vector3.new(0.17, 0.22, 0.1), Vector3.new(0.66, 3.48, -2.15), nil, Color3.new(1, 1, 1) },
	{ "JoueG", Vector3.new(0.5, 0.3, 0.2), Vector3.new(-0.95, 2.85, -1.85), Vector3.new(0, 20, 0), Color3.fromRGB(255, 150, 170) },
	{ "JoueD", Vector3.new(0.5, 0.3, 0.2), Vector3.new(0.95, 2.85, -1.85), Vector3.new(0, -20, 0), Color3.fromRGB(255, 150, 170) },
	{ "OreilleG", Vector3.new(0.8, 1.5, 0.45), Vector3.new(-0.75, 4.35, -0.85), Vector3.new(0, 0, 18), "principale" },
	{ "OreilleD", Vector3.new(0.8, 1.5, 0.45), Vector3.new(0.75, 4.35, -0.85), Vector3.new(0, 0, -18), "principale" },
	{ "IntOreilleG", Vector3.new(0.45, 0.95, 0.2), Vector3.new(-0.75, 4.3, -1.08), Vector3.new(0, 0, 18), "claire" },
	{ "IntOreilleD", Vector3.new(0.45, 0.95, 0.2), Vector3.new(0.75, 4.3, -1.08), Vector3.new(0, 0, -18), "claire" },
	{ "PatteAvG", Vector3.new(0.75, 0.95, 0.85), Vector3.new(-0.75, 0.48, -0.75), nil, "principale" },
	{ "PatteAvD", Vector3.new(0.75, 0.95, 0.85), Vector3.new(0.75, 0.48, -0.75), nil, "principale" },
	{ "PatteArG", Vector3.new(0.8, 0.95, 0.9), Vector3.new(-0.8, 0.48, 1.05), nil, "principale" },
	{ "PatteArD", Vector3.new(0.8, 0.95, 0.9), Vector3.new(0.8, 0.48, 1.05), nil, "principale" },
	{ "Queue", Vector3.new(0.7, 0.7, 1.7), Vector3.new(0, 2.0, 1.85), Vector3.new(-35, 0, 0), "principale" },
	{ "BoutQueue", Vector3.new(0.6, 0.6, 0.7), Vector3.new(0, 2.6, 2.55), Vector3.new(-35, 0, 0), "claire" },
}

local function teinte(code, couleur)
	if code == "principale" then
		return couleur
	elseif code == "claire" then
		return couleur:Lerp(Color3.new(1, 1, 1), 0.55)
	end
	return code
end

-- Crée un pet. Le bas des pattes est au point d'origine du modèle.
function ModelesPets.creer(couleur, echelle)
	echelle = echelle or 1
	local modele = Instance.new("Model")
	modele.Name = "Pet"
	for _, piece in PIECES do
		local p = Instance.new("Part")
		p.Name = piece[1]
		p.Size = piece[2] * echelle
		local rotation = piece[4] or Vector3.zero
		p.CFrame = CFrame.new(piece[3] * echelle) * CFrame.Angles(math.rad(rotation.X), math.rad(rotation.Y), math.rad(rotation.Z))
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = teinte(piece[5], couleur)
		if typeof(piece[5]) == "string" then
			p:SetAttribute("Teinte", piece[5])
		end
		local forme = Instance.new("SpecialMesh")
		forme.MeshType = Enum.MeshType.Sphere
		forme.Parent = p
		p.Parent = modele
		if piece[1] == "Corps" then
			modele.PrimaryPart = p
		end
	end
	-- pivot au sol, sous les pattes (sinon le pet s'enfonce à moitié dans ce qu'il touche)
	modele.PrimaryPart.PivotOffset = modele.PrimaryPart.CFrame:Inverse()
	return modele
end

-- Change la couleur d'un pet déjà créé
function ModelesPets.colorer(modele, couleur)
	for _, p in modele:GetChildren() do
		local code = p:GetAttribute("Teinte")
		if code then
			p.Color = teinte(code, couleur)
		end
	end
end

return ModelesPets
