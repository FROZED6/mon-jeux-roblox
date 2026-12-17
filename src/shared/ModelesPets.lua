-- Modèle 3D d'un pet, construit avec des formes arrondies.
-- Utilisé pour la statue du centre et pour les pets qui fouillent dans les bases.
-- Chaque pet a une forme (chat, lapin, ours, renard, oiseau, dragon, esprit) qui change
-- ses oreilles, sa queue, ses ailes... (On pourra les remplacer par des modèles Blender plus tard.)
local ModelesPets = {}

local NOIR = Color3.fromRGB(25, 20, 30)
local ROSE = Color3.fromRGB(255, 150, 170)
local ORANGE = Color3.fromRGB(255, 165, 50)
local BLANC = Color3.new(1, 1, 1)

-- nom, taille, position, rotation (degrés), teinte : "principale", "claire", "foncee", ou une couleur fixe
local CORPS = {
	{ "Corps", Vector3.new(2.4, 2.2, 2.9), Vector3.new(0, 1.45, 0.25), nil, "principale" },
	{ "Ventre", Vector3.new(1.6, 1.5, 1.4), Vector3.new(0, 1.25, -0.85), nil, "claire" },
	{ "Tete", Vector3.new(2.5, 2.3, 2.3), Vector3.new(0, 3.1, -0.95), nil, "principale" },
	{ "OeilG", Vector3.new(0.5, 0.65, 0.3), Vector3.new(-0.58, 3.32, -2.0), nil, NOIR },
	{ "OeilD", Vector3.new(0.5, 0.65, 0.3), Vector3.new(0.58, 3.32, -2.0), nil, NOIR },
	{ "RefletG", Vector3.new(0.17, 0.22, 0.1), Vector3.new(-0.5, 3.48, -2.15), nil, BLANC },
	{ "RefletD", Vector3.new(0.17, 0.22, 0.1), Vector3.new(0.66, 3.48, -2.15), nil, BLANC },
	{ "JoueG", Vector3.new(0.5, 0.3, 0.2), Vector3.new(-0.95, 2.85, -1.85), Vector3.new(0, 20, 0), ROSE },
	{ "JoueD", Vector3.new(0.5, 0.3, 0.2), Vector3.new(0.95, 2.85, -1.85), Vector3.new(0, -20, 0), ROSE },
	{ "PatteAvG", Vector3.new(0.75, 0.95, 0.85), Vector3.new(-0.75, 0.48, -0.75), nil, "principale" },
	{ "PatteAvD", Vector3.new(0.75, 0.95, 0.85), Vector3.new(0.75, 0.48, -0.75), nil, "principale" },
	{ "PatteArG", Vector3.new(0.8, 0.95, 0.9), Vector3.new(-0.8, 0.48, 1.05), nil, "principale" },
	{ "PatteArD", Vector3.new(0.8, 0.95, 0.9), Vector3.new(0.8, 0.48, 1.05), nil, "principale" },
}

local MUSEAU = {
	{ "Museau", Vector3.new(1.2, 0.85, 0.8), Vector3.new(0, 2.75, -2.05), nil, "claire" },
	{ "Nez", Vector3.new(0.45, 0.32, 0.3), Vector3.new(0, 3.02, -2.45), nil, Color3.fromRGB(40, 30, 35) },
}

local FORMES = {
	chat = {
		{ "OreilleG", Vector3.new(0.8, 1.5, 0.45), Vector3.new(-0.75, 4.35, -0.85), Vector3.new(0, 0, 18), "principale" },
		{ "OreilleD", Vector3.new(0.8, 1.5, 0.45), Vector3.new(0.75, 4.35, -0.85), Vector3.new(0, 0, -18), "principale" },
		{ "IntOreilleG", Vector3.new(0.45, 0.95, 0.2), Vector3.new(-0.75, 4.3, -1.08), Vector3.new(0, 0, 18), "claire" },
		{ "IntOreilleD", Vector3.new(0.45, 0.95, 0.2), Vector3.new(0.75, 4.3, -1.08), Vector3.new(0, 0, -18), "claire" },
		{ "Queue", Vector3.new(0.7, 0.7, 1.7), Vector3.new(0, 2.0, 1.85), Vector3.new(-35, 0, 0), "principale" },
		{ "BoutQueue", Vector3.new(0.6, 0.6, 0.7), Vector3.new(0, 2.6, 2.55), Vector3.new(-35, 0, 0), "claire" },
	},
	lapin = {
		{ "OreilleG", Vector3.new(0.75, 2.8, 0.4), Vector3.new(-0.55, 5.1, -0.75), Vector3.new(-8, 0, 10), "principale" },
		{ "OreilleD", Vector3.new(0.75, 2.8, 0.4), Vector3.new(0.55, 5.1, -0.75), Vector3.new(-8, 0, -10), "principale" },
		{ "IntOreilleG", Vector3.new(0.42, 2.1, 0.2), Vector3.new(-0.55, 5.05, -0.97), Vector3.new(-8, 0, 10), ROSE },
		{ "IntOreilleD", Vector3.new(0.42, 2.1, 0.2), Vector3.new(0.55, 5.05, -0.97), Vector3.new(-8, 0, -10), ROSE },
		{ "Pompon", Vector3.new(1.1, 1.1, 1.1), Vector3.new(0, 1.7, 1.75), nil, "claire" },
		{ "Dents", Vector3.new(0.35, 0.3, 0.12), Vector3.new(0, 2.5, -2.4), nil, BLANC },
	},
	ours = {
		{ "OreilleG", Vector3.new(1, 1, 0.5), Vector3.new(-0.95, 4.15, -0.9), nil, "principale" },
		{ "OreilleD", Vector3.new(1, 1, 0.5), Vector3.new(0.95, 4.15, -0.9), nil, "principale" },
		{ "IntOreilleG", Vector3.new(0.55, 0.55, 0.2), Vector3.new(-0.95, 4.12, -1.12), nil, "claire" },
		{ "IntOreilleD", Vector3.new(0.55, 0.55, 0.2), Vector3.new(0.95, 4.12, -1.12), nil, "claire" },
		{ "Queue", Vector3.new(0.7, 0.7, 0.7), Vector3.new(0, 1.6, 1.75), nil, "principale" },
	},
	renard = {
		{ "OreilleG", Vector3.new(1, 2, 0.45), Vector3.new(-0.8, 4.55, -0.85), Vector3.new(0, 0, 22), "principale" },
		{ "OreilleD", Vector3.new(1, 2, 0.45), Vector3.new(0.8, 4.55, -0.85), Vector3.new(0, 0, -22), "principale" },
		{ "IntOreilleG", Vector3.new(0.55, 1.3, 0.2), Vector3.new(-0.8, 4.5, -1.08), Vector3.new(0, 0, 22), "foncee" },
		{ "IntOreilleD", Vector3.new(0.55, 1.3, 0.2), Vector3.new(0.8, 4.5, -1.08), Vector3.new(0, 0, -22), "foncee" },
		{ "Queue", Vector3.new(1.4, 1.4, 2.9), Vector3.new(0, 2.2, 2.3), Vector3.new(-40, 0, 0), "principale" },
		{ "BoutQueue", Vector3.new(1.1, 1.1, 1.1), Vector3.new(0, 3.15, 3.35), Vector3.new(-40, 0, 0), BLANC },
	},
	oiseau = {
		{ "Bec", Vector3.new(0.75, 0.45, 1), Vector3.new(0, 2.85, -2.3), Vector3.new(10, 0, 0), ORANGE },
		{ "AileG", Vector3.new(0.45, 1.6, 2.2), Vector3.new(-1.3, 1.8, 0.4), Vector3.new(-15, 0, -12), "foncee" },
		{ "AileD", Vector3.new(0.45, 1.6, 2.2), Vector3.new(1.3, 1.8, 0.4), Vector3.new(-15, 0, 12), "foncee" },
		{ "Crete1", Vector3.new(0.3, 1.1, 0.6), Vector3.new(0, 4.4, -0.9), Vector3.new(-15, 0, 0), "foncee" },
		{ "Crete2", Vector3.new(0.3, 0.9, 0.5), Vector3.new(0, 4.25, -0.3), Vector3.new(-35, 0, 0), "foncee" },
		{ "Plumes", Vector3.new(1.5, 0.3, 1.6), Vector3.new(0, 1.9, 2.0), Vector3.new(25, 0, 0), "foncee" },
	},
	dragon = {
		{ "CorneG", Vector3.new(0.4, 1.4, 0.4), Vector3.new(-0.7, 4.5, -0.5), Vector3.new(-30, 0, 15), Color3.fromRGB(250, 240, 210) },
		{ "CorneD", Vector3.new(0.4, 1.4, 0.4), Vector3.new(0.7, 4.5, -0.5), Vector3.new(-30, 0, -15), Color3.fromRGB(250, 240, 210) },
		{ "AileG", Vector3.new(0.25, 2.2, 3), Vector3.new(-1.9, 3.0, 0.6), Vector3.new(-10, 0, -40), "foncee" },
		{ "AileD", Vector3.new(0.25, 2.2, 3), Vector3.new(1.9, 3.0, 0.6), Vector3.new(-10, 0, 40), "foncee" },
		{ "Pique1", Vector3.new(0.35, 0.8, 0.7), Vector3.new(0, 2.65, 0.2), nil, "claire" },
		{ "Pique2", Vector3.new(0.35, 0.7, 0.6), Vector3.new(0, 2.55, 0.9), nil, "claire" },
		{ "Queue", Vector3.new(0.8, 0.8, 2.2), Vector3.new(0, 1.3, 2.4), Vector3.new(-12, 0, 0), "principale" },
		{ "BoutQueue", Vector3.new(0.9, 0.3, 0.9), Vector3.new(0, 1.65, 3.55), Vector3.new(0, 45, 0), "foncee" },
	},
	esprit = {
		{ "AntenneG", Vector3.new(0.2, 1.4, 0.2), Vector3.new(-0.55, 4.6, -0.9), Vector3.new(0, 0, 18), "principale" },
		{ "AntenneD", Vector3.new(0.2, 1.4, 0.2), Vector3.new(0.55, 4.6, -0.9), Vector3.new(0, 0, -18), "principale" },
		{ "LumiereG", Vector3.new(0.55, 0.55, 0.55), Vector3.new(-0.8, 5.3, -0.9), nil, "neon" },
		{ "LumiereD", Vector3.new(0.55, 0.55, 0.55), Vector3.new(0.8, 5.3, -0.9), nil, "neon" },
		{ "Halo", Vector3.new(2.2, 0.2, 2.2), Vector3.new(0, 5.6, -0.9), nil, "neon" },
	},
}

ModelesPets.LISTE_FORMES = { "chat", "lapin", "ours", "renard", "oiseau", "dragon", "esprit" }

local function teinte(code, couleur)
	if code == "principale" then
		return couleur
	elseif code == "claire" then
		return couleur:Lerp(Color3.new(1, 1, 1), 0.55)
	elseif code == "foncee" then
		return couleur:Lerp(Color3.new(0, 0, 0), 0.3)
	elseif code == "neon" then
		return couleur:Lerp(Color3.new(1, 1, 1), 0.3)
	end
	return code
end

local function ajouter(modele, piece, couleur, echelle)
	local p = Instance.new("Part")
	p.Name = piece[1]
	p.Size = piece[2] * echelle
	local rotation = piece[4] or Vector3.zero
	p.CFrame = CFrame.new(piece[3] * echelle) * CFrame.Angles(math.rad(rotation.X), math.rad(rotation.Y), math.rad(rotation.Z))
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Material = piece[5] == "neon" and Enum.Material.Neon or Enum.Material.SmoothPlastic
	p.Color = teinte(piece[5], couleur)
	if typeof(piece[5]) == "string" then
		p:SetAttribute("Teinte", piece[5])
	end
	local forme = Instance.new("SpecialMesh")
	forme.MeshType = Enum.MeshType.Sphere
	forme.Parent = p
	p.Parent = modele
	return p
end

-- Crée un pet. Le bas des pattes est au point d'origine du modèle.
-- forme : "chat", "lapin", "ours", "renard", "oiseau", "dragon" ou "esprit"
function ModelesPets.creer(couleur, echelle, forme)
	echelle = echelle or 1
	forme = FORMES[forme] and forme or "chat"
	local modele = Instance.new("Model")
	modele.Name = "Pet"
	modele:SetAttribute("Forme", forme)
	for _, piece in CORPS do
		local p = ajouter(modele, piece, couleur, echelle)
		if piece[1] == "Corps" then
			modele.PrimaryPart = p
		end
	end
	if forme ~= "oiseau" then
		for _, piece in MUSEAU do
			ajouter(modele, piece, couleur, echelle)
		end
	end
	for _, piece in FORMES[forme] do
		ajouter(modele, piece, couleur, echelle)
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
