-- Modèle 3D d'un pet, construit avec des formes arrondies.
-- Utilisé pour la statue du centre et pour les pets qui fouillent dans les bases.
-- Chaque pet a une forme (chat, lapin, ours, renard, oiseau, dragon, esprit) qui change
-- ses oreilles, sa queue, ses ailes... (On pourra les remplacer par des modèles Blender plus tard.)
local Effets = require(script.Parent:WaitForChild("Effets"))
local AurasPack = require(script.Parent:WaitForChild("AurasPack"))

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
	-- grands yeux brillants : fond noir, iris de la couleur du pet, deux reflets
	{ "OeilG", Vector3.new(0.6, 0.78, 0.3), Vector3.new(-0.6, 3.32, -2.0), nil, NOIR },
	{ "OeilD", Vector3.new(0.6, 0.78, 0.3), Vector3.new(0.6, 3.32, -2.0), nil, NOIR },
	{ "IrisG", Vector3.new(0.4, 0.4, 0.12), Vector3.new(-0.6, 3.19, -2.13), nil, "iris" },
	{ "IrisD", Vector3.new(0.4, 0.4, 0.12), Vector3.new(0.6, 3.19, -2.13), nil, "iris" },
	{ "RefletG", Vector3.new(0.22, 0.26, 0.1), Vector3.new(-0.5, 3.5, -2.17), nil, BLANC },
	{ "RefletD", Vector3.new(0.22, 0.26, 0.1), Vector3.new(0.7, 3.5, -2.17), nil, BLANC },
	{ "PetitRefletG", Vector3.new(0.1, 0.1, 0.08), Vector3.new(-0.72, 3.14, -2.18), nil, BLANC },
	{ "PetitRefletD", Vector3.new(0.1, 0.1, 0.08), Vector3.new(0.48, 3.14, -2.18), nil, BLANC },
	{ "JoueG", Vector3.new(0.5, 0.3, 0.2), Vector3.new(-0.95, 2.85, -1.85), Vector3.new(0, 20, 0), ROSE },
	{ "JoueD", Vector3.new(0.5, 0.3, 0.2), Vector3.new(0.95, 2.85, -1.85), Vector3.new(0, -20, 0), ROSE },
	-- vraies pattes : cuisse (qui rentre dans le corps), jambe, pied arrondi, petits doigts et coussinets roses
	-- (les noms commencent par PatteAv / PatteAr pour que l'animation les fasse marcher ; la cuisse est en premier = la hanche)
	{ "PatteAvHautG", Vector3.new(0.82, 1.05, 0.88), Vector3.new(-0.72, 1.12, -0.72), nil, "principale" },
	{ "PatteAvHautD", Vector3.new(0.82, 1.05, 0.88), Vector3.new(0.72, 1.12, -0.72), nil, "principale" },
	{ "PatteAvG", Vector3.new(0.58, 1.0, 0.62), Vector3.new(-0.72, 0.6, -0.76), nil, "principale" },
	{ "PatteAvD", Vector3.new(0.58, 1.0, 0.62), Vector3.new(0.72, 0.6, -0.76), nil, "principale" },
	{ "PatteAvPiedG", Vector3.new(0.78, 0.42, 0.98), Vector3.new(-0.72, 0.21, -0.9), nil, "principale" },
	{ "PatteAvPiedD", Vector3.new(0.78, 0.42, 0.98), Vector3.new(0.72, 0.21, -0.9), nil, "principale" },
	{ "PatteArHautG", Vector3.new(1.0, 1.2, 1.15), Vector3.new(-0.8, 1.15, 1.0), nil, "principale" },
	{ "PatteArHautD", Vector3.new(1.0, 1.2, 1.15), Vector3.new(0.8, 1.15, 1.0), nil, "principale" },
	{ "PatteArG", Vector3.new(0.6, 0.95, 0.66), Vector3.new(-0.8, 0.58, 1.05), nil, "principale" },
	{ "PatteArD", Vector3.new(0.6, 0.95, 0.66), Vector3.new(0.8, 0.58, 1.05), nil, "principale" },
	{ "PatteArPiedG", Vector3.new(0.8, 0.42, 1.0), Vector3.new(-0.8, 0.21, 0.9), nil, "principale" },
	{ "PatteArPiedD", Vector3.new(0.8, 0.42, 1.0), Vector3.new(0.8, 0.21, 0.9), nil, "principale" },
}
-- trois petits doigts clairs au bout de chaque pied
for _, pied in { { "PatteAv", -0.72, -0.9 }, { "PatteAv", 0.72, -0.9 }, { "PatteAr", -0.8, 0.9 }, { "PatteAr", 0.8, 0.9 } } do
	local cote = pied[2] < 0 and "G" or "D"
	for k = -1, 1 do
		table.insert(CORPS, { pied[1] .. "Doigt" .. cote .. (k + 2), Vector3.new(0.24, 0.2, 0.22), Vector3.new(pied[2] + k * 0.22, 0.13, pied[3] - 0.44 + math.abs(k) * 0.04), nil, "claire" })
	end
end

local MUSEAU = {
	{ "Museau", Vector3.new(1.2, 0.85, 0.8), Vector3.new(0, 2.75, -2.05), nil, "claire" },
	{ "Nez", Vector3.new(0.45, 0.32, 0.3), Vector3.new(0, 3.02, -2.45), nil, Color3.fromRGB(40, 30, 35) },
	{ "RefletNez", Vector3.new(0.14, 0.08, 0.08), Vector3.new(-0.07, 3.11, -2.59), nil, BLANC },
	{ "BoucheG", Vector3.new(0.3, 0.08, 0.1), Vector3.new(-0.14, 2.62, -2.43), Vector3.new(0, 0, -25), Color3.fromRGB(40, 30, 35) },
	{ "BoucheD", Vector3.new(0.3, 0.08, 0.1), Vector3.new(0.14, 2.62, -2.43), Vector3.new(0, 0, 25), Color3.fromRGB(40, 30, 35) },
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


local BOIS_CLAIR = Color3.fromRGB(232, 212, 172)
local OR = Color3.fromRGB(240, 196, 80)
local ROUGE = Color3.fromRGB(205, 50, 50)

-- ajoute une paire de pièces symétriques (gauche / droite)
local function paire(liste, nom, taille, position, rotation, teinteCode)
	local rot = rotation or Vector3.zero
	table.insert(liste, { nom .. "G", taille, Vector3.new(-position.X, position.Y, position.Z), Vector3.new(rot.X, -rot.Y, -rot.Z), teinteCode })
	table.insert(liste, { nom .. "D", taille, position, rot, teinteCode })
end

local function nouvelleForme(nom, construire)
	local liste = {}
	construire(liste)
	FORMES[nom] = liste
end

nouvelleForme("taupe", function(f)
	table.insert(f, { "GrosNez", Vector3.new(0.75, 0.6, 0.55), Vector3.new(0, 2.95, -2.6), nil, ROSE })
	paire(f, "Oreille", Vector3.new(0.5, 0.45, 0.3), Vector3.new(1.05, 3.95, -0.8), nil, "principale")
	for _, x in { -0.75, 0.75 } do
		for k = -1, 1 do
			table.insert(f, { "Griffe", Vector3.new(0.16, 0.16, 0.5), Vector3.new(x + k * 0.22, 0.2, -1.45), Vector3.new(15, 0, 0), BLANC })
		end
	end
	table.insert(f, { "Queue", Vector3.new(0.35, 0.35, 0.7), Vector3.new(0, 1.3, 1.85), Vector3.new(-20, 0, 0), ROSE })
end)

nouvelleForme("hamster", function(f)
	paire(f, "Oreille", Vector3.new(0.75, 0.75, 0.35), Vector3.new(0.88, 4.05, -0.85), nil, "principale")
	paire(f, "IntOreille", Vector3.new(0.42, 0.42, 0.15), Vector3.new(0.88, 4.02, -1.03), nil, ROSE)
	paire(f, "Bajoue", Vector3.new(1.05, 0.9, 0.85), Vector3.new(0.98, 2.75, -1.5), nil, "claire")
	table.insert(f, { "Queue", Vector3.new(0.45, 0.45, 0.45), Vector3.new(0, 1.45, 1.75), nil, "claire" })
	table.insert(f, { "Tache", Vector3.new(1.2, 0.2, 1.1), Vector3.new(0, 4.2, -0.7), nil, "foncee" })
end)

nouvelleForme("tortue", function(f)
	table.insert(f, { "Carapace", Vector3.new(3.0, 1.9, 3.3), Vector3.new(0, 2.15, 0.35), nil, "foncee" })
	table.insert(f, { "BordCarapace", Vector3.new(3.2, 0.55, 3.5), Vector3.new(0, 1.55, 0.35), nil, "claire" })
	table.insert(f, { "Plaque1", Vector3.new(1.0, 0.35, 1.0), Vector3.new(0, 3.08, 0.35), nil, "sombre" })
	paire(f, "Plaque2", Vector3.new(0.85, 0.3, 0.85), Vector3.new(0.85, 2.8, -0.3), Vector3.new(0, 0, -25), "sombre")
	paire(f, "Plaque3", Vector3.new(0.85, 0.3, 0.85), Vector3.new(0.85, 2.8, 1.05), Vector3.new(0, 0, -25), "sombre")
	table.insert(f, { "Queue", Vector3.new(0.5, 0.4, 0.8), Vector3.new(0, 1.05, 2.05), Vector3.new(-15, 0, 0), "principale" })
end)

nouvelleForme("golem", function(f)
	paire(f, "Epaule", Vector3.new(1.4, 1.2, 1.3), Vector3.new(1.3, 2.35, -0.2), Vector3.new(20, 30, 15), "sombre")
	table.insert(f, { "RocDos", Vector3.new(1.4, 1.1, 1.2), Vector3.new(0, 2.75, 0.85), Vector3.new(15, 40, 0), "sombre" })
	table.insert(f, { "Sourcil", Vector3.new(2.0, 0.45, 0.6), Vector3.new(0, 3.85, -1.75), nil, "sombre" })
	paire(f, "Cristal", Vector3.new(0.38, 1.0, 0.38), Vector3.new(0.45, 3.25, 0.6), Vector3.new(-15, 0, -20), "neon")
	table.insert(f, { "Fissure1", Vector3.new(0.14, 0.9, 0.1), Vector3.new(0.45, 1.6, -1.2), Vector3.new(0, 0, 20), "neon" })
	table.insert(f, { "Fissure2", Vector3.new(0.14, 0.6, 0.1), Vector3.new(-0.5, 1.4, -1.15), Vector3.new(0, 0, -30), "neon" })
end)

nouvelleForme("loup", function(f)
	paire(f, "Oreille", Vector3.new(0.85, 1.95, 0.45), Vector3.new(0.78, 4.5, -0.75), Vector3.new(0, 0, -15), "principale")
	paire(f, "IntOreille", Vector3.new(0.45, 1.2, 0.2), Vector3.new(0.78, 4.45, -0.98), Vector3.new(0, 0, -15), "foncee")
	table.insert(f, { "Fourrure", Vector3.new(1.4, 1.1, 0.75), Vector3.new(0, 2.0, -1.6), nil, "claire" })
	table.insert(f, { "Queue", Vector3.new(1.2, 1.2, 2.6), Vector3.new(0, 2.1, 2.3), Vector3.new(-30, 0, 0), "principale" })
	table.insert(f, { "BoutQueue", Vector3.new(0.95, 0.95, 1.0), Vector3.new(0, 2.85, 3.3), Vector3.new(-30, 0, 0), "claire" })
	paire(f, "Meche", Vector3.new(0.5, 0.3, 0.6), Vector3.new(1.15, 2.95, -1.3), Vector3.new(0, 30, -30), "claire")
end)

nouvelleForme("cerf", function(f)
	paire(f, "Oreille", Vector3.new(0.5, 1.05, 0.3), Vector3.new(1.3, 3.85, -0.8), Vector3.new(0, 0, -60), "principale")
	paire(f, "Bois", Vector3.new(0.25, 1.7, 0.25), Vector3.new(0.6, 4.95, -0.8), Vector3.new(0, 0, -20), BOIS_CLAIR)
	paire(f, "Branche1", Vector3.new(0.22, 0.85, 0.22), Vector3.new(1.05, 5.25, -0.8), Vector3.new(0, 0, -60), BOIS_CLAIR)
	paire(f, "Branche2", Vector3.new(0.22, 0.75, 0.22), Vector3.new(0.6, 5.55, -0.5), Vector3.new(-35, 0, -10), BOIS_CLAIR)
	for k, pos in { Vector3.new(-0.6, 2.5, 0.0), Vector3.new(0.55, 2.55, 0.5), Vector3.new(-0.3, 2.55, 1.1), Vector3.new(0.7, 2.3, -0.4), Vector3.new(0.1, 2.6, 0.2) } do
		table.insert(f, { "Tache" .. k, Vector3.new(0.38, 0.22, 0.38), pos, nil, "claire" })
	end
	table.insert(f, { "Queue", Vector3.new(0.55, 0.65, 0.45), Vector3.new(0, 2.15, 1.72), Vector3.new(-30, 0, 0), BLANC })
end)

nouvelleForme("ecureuil", function(f)
	paire(f, "Oreille", Vector3.new(0.5, 1.0, 0.35), Vector3.new(0.72, 4.25, -0.8), Vector3.new(0, 0, -12), "principale")
	paire(f, "Plumet", Vector3.new(0.28, 0.55, 0.28), Vector3.new(0.8, 4.9, -0.8), Vector3.new(0, 0, -20), "foncee")
	table.insert(f, { "Queue1", Vector3.new(1.3, 1.3, 1.7), Vector3.new(0, 2.0, 2.0), Vector3.new(-50, 0, 0), "principale" })
	table.insert(f, { "Queue2", Vector3.new(1.5, 1.7, 1.5), Vector3.new(0, 3.35, 2.55), nil, "principale" })
	table.insert(f, { "Queue3", Vector3.new(1.3, 1.3, 1.3), Vector3.new(0, 4.4, 2.15), nil, "claire" })
	table.insert(f, { "Gland", Vector3.new(0.55, 0.65, 0.55), Vector3.new(0, 1.3, -1.6), nil, Color3.fromRGB(150, 100, 55) })
	table.insert(f, { "ChapeauGland", Vector3.new(0.62, 0.25, 0.62), Vector3.new(0, 1.62, -1.6), nil, Color3.fromRGB(95, 62, 38) })
end)

nouvelleForme("hibou", function(f)
	table.insert(f, { "Bec", Vector3.new(0.45, 0.6, 0.45), Vector3.new(0, 2.85, -2.2), Vector3.new(15, 0, 0), ORANGE })
	paire(f, "Disque", Vector3.new(1.05, 1.05, 0.25), Vector3.new(0.6, 3.3, -1.92), nil, "claire")
	paire(f, "Aigrette", Vector3.new(0.45, 1.15, 0.35), Vector3.new(0.85, 4.3, -0.8), Vector3.new(0, 0, -25), "foncee")
	paire(f, "Aile", Vector3.new(0.45, 1.7, 2.2), Vector3.new(1.3, 1.8, 0.4), Vector3.new(-15, 0, 12), "foncee")
	for k = 1, 3 do
		table.insert(f, { "Plume" .. k, Vector3.new(0.3, 0.14, 0.1), Vector3.new((k - 2) * 0.38, 1.45 - math.abs(k - 2) * 0.1, -1.55), nil, "foncee" })
	end
	table.insert(f, { "Plumes", Vector3.new(1.3, 0.3, 1.1), Vector3.new(0, 1.5, 1.85), Vector3.new(20, 0, 0), "foncee" })
end)

nouvelleForme("pingouin", function(f)
	table.insert(f, { "Plastron", Vector3.new(2.0, 2.0, 1.4), Vector3.new(0, 1.5, -0.6), nil, BLANC })
	table.insert(f, { "Masque", Vector3.new(1.9, 1.4, 0.6), Vector3.new(0, 2.95, -1.75), nil, BLANC })
	table.insert(f, { "Bec", Vector3.new(0.6, 0.35, 0.8), Vector3.new(0, 2.75, -2.3), Vector3.new(8, 0, 0), ORANGE })
	paire(f, "Nageoire", Vector3.new(0.3, 1.6, 1.0), Vector3.new(1.3, 1.8, -0.1), Vector3.new(0, 0, 20), "foncee")
	paire(f, "Pied", Vector3.new(0.8, 0.25, 1.0), Vector3.new(0.5, 0.12, -0.9), nil, ORANGE)
	table.insert(f, { "Echarpe", Vector3.new(2.2, 0.45, 2.0), Vector3.new(0, 2.2, -0.7), nil, ROUGE })
end)

nouvelleForme("chauvesouris", function(f)
	paire(f, "Oreille", Vector3.new(1.0, 1.8, 0.4), Vector3.new(0.9, 4.4, -0.8), Vector3.new(0, 0, -25), "principale")
	paire(f, "IntOreille", Vector3.new(0.55, 1.2, 0.2), Vector3.new(0.9, 4.35, -1.02), Vector3.new(0, 0, -25), ROSE)
	paire(f, "Aile", Vector3.new(0.2, 2.4, 3.4), Vector3.new(2.1, 2.8, 0.4), Vector3.new(-10, 0, 50), "sombre")
	paire(f, "Os", Vector3.new(0.18, 2.6, 0.18), Vector3.new(2.15, 2.85, 0.4), Vector3.new(-10, 0, 50), "foncee")
	paire(f, "Croc", Vector3.new(0.14, 0.26, 0.1), Vector3.new(0.2, 2.45, -2.42), nil, BLANC)
end)

nouvelleForme("grenouille", function(f)
	paire(f, "Bosse", Vector3.new(1.0, 0.95, 0.95), Vector3.new(0.62, 3.95, -1.25), nil, "principale")
	table.insert(f, { "Bouche", Vector3.new(1.7, 0.12, 0.2), Vector3.new(0, 2.6, -2.05), nil, "sombre" })
	paire(f, "GrossePatte", Vector3.new(1.2, 0.8, 1.6), Vector3.new(1.1, 0.55, 0.9), nil, "principale")
	for k, pos in { Vector3.new(-0.5, 2.5, 0.4), Vector3.new(0.6, 2.45, 0.9), Vector3.new(0.1, 2.6, -0.1) } do
		table.insert(f, { "Tache" .. k, Vector3.new(0.5, 0.2, 0.5), pos, nil, "foncee" })
	end
end)

nouvelleForme("crabe", function(f)
	paire(f, "Bras", Vector3.new(0.5, 0.5, 1.1), Vector3.new(1.45, 1.6, -1.0), Vector3.new(0, -35, 0), "principale")
	paire(f, "Pince", Vector3.new(1.05, 0.95, 0.75), Vector3.new(1.95, 1.95, -1.75), Vector3.new(0, -20, 0), "foncee")
	paire(f, "PinceHaut", Vector3.new(0.55, 0.45, 0.65), Vector3.new(2.15, 2.45, -1.95), Vector3.new(0, -20, -20), "foncee")
	for k = 1, 3 do
		paire(f, "Patte" .. k, Vector3.new(0.3, 0.3, 1.1), Vector3.new(1.4, 0.55, -0.2 + k * 0.5), Vector3.new(0, 70, -20), "foncee")
	end
end)

nouvelleForme("licorne", function(f)
	table.insert(f, { "Corne", Vector3.new(0.38, 1.7, 0.38), Vector3.new(0, 4.75, -1.55), Vector3.new(-25, 0, 0), OR })
	table.insert(f, { "AnneauCorne1", Vector3.new(0.48, 0.14, 0.48), Vector3.new(0, 4.45, -1.42), Vector3.new(-25, 0, 0), BLANC })
	table.insert(f, { "AnneauCorne2", Vector3.new(0.4, 0.12, 0.4), Vector3.new(0, 4.95, -1.65), Vector3.new(-25, 0, 0), BLANC })
	paire(f, "Oreille", Vector3.new(0.5, 1.0, 0.35), Vector3.new(0.85, 4.2, -0.75), Vector3.new(0, 0, -15), "principale")
	for k, pos in { Vector3.new(0, 4.15, -0.35), Vector3.new(0, 3.65, 0.15), Vector3.new(0, 3.05, 0.45), Vector3.new(0, 2.5, 0.6) } do
		table.insert(f, { "Criniere" .. k, Vector3.new(0.85, 0.85, 0.85), pos, nil, "neon" })
	end
	table.insert(f, { "Queue", Vector3.new(0.95, 0.95, 1.7), Vector3.new(0, 1.95, 2.1), Vector3.new(-30, 0, 0), "neon" })
end)

nouvelleForme("lion", function(f)
	for k = 0, 11 do
		local a = k / 12 * math.pi * 2
		table.insert(f, { "Criniere" .. k, Vector3.new(1.05, 1.05, 0.9), Vector3.new(math.cos(a) * 1.3, 3.1 + math.sin(a) * 1.2, -0.55), nil, "foncee" })
	end
	paire(f, "Oreille", Vector3.new(0.62, 0.62, 0.3), Vector3.new(0.85, 4.15, -1.15), nil, "principale")
	table.insert(f, { "Queue", Vector3.new(0.35, 0.35, 1.9), Vector3.new(0, 2.0, 2.05), Vector3.new(-35, 0, 0), "principale" })
	table.insert(f, { "BoutQueue", Vector3.new(0.65, 0.65, 0.65), Vector3.new(0, 2.65, 2.8), nil, "foncee" })
end)

nouvelleForme("herisson", function(f)
	local k = 0
	for rangee = 0, 3 do
		for colonne = -2, 2 do
			k += 1
			local x = colonne * 0.45
			local y = 2.4 + rangee * 0.42 - math.abs(colonne) * 0.15
			local z = 1.4 - rangee * 0.55
			table.insert(f, { "Pique" .. k, Vector3.new(0.42, 0.42, 1.2), Vector3.new(x, y, z), Vector3.new(-25 - rangee * 12, colonne * 12, 0), "foncee" })
		end
	end
	paire(f, "Oreille", Vector3.new(0.5, 0.5, 0.3), Vector3.new(0.95, 3.95, -1.1), nil, "claire")
end)

nouvelleForme("phenix", function(f)
	table.insert(f, { "Bec", Vector3.new(0.6, 0.45, 1), Vector3.new(0, 2.85, -2.3), Vector3.new(15, 0, 0), OR })
	paire(f, "Aile", Vector3.new(0.4, 1.9, 2.6), Vector3.new(1.45, 2.2, 0.4), Vector3.new(-25, 0, 25), "foncee")
	paire(f, "BoutAile", Vector3.new(0.3, 1.0, 1.4), Vector3.new(1.9, 3.1, 1.2), Vector3.new(-35, 0, 35), "neon")
	for k = -1, 1 do
		table.insert(f, { "Crete" .. k + 2, Vector3.new(0.3, 1.3, 0.5), Vector3.new(k * 0.3, 4.55, -0.8 + math.abs(k) * 0.2), Vector3.new(-20, 0, -k * 20), "neon" })
		table.insert(f, { "PlumeQueue" .. k + 2, Vector3.new(0.5, 0.3, 3.0), Vector3.new(k * 0.55, 1.9, 2.8), Vector3.new(20, k * 22, 0), k == 0 and "neon" or "foncee" })
	end
end)

nouvelleForme("champignon", function(f)
	table.insert(f, { "Chapeau", Vector3.new(3.0, 1.4, 3.0), Vector3.new(0, 4.45, -0.95), nil, ROUGE })
	for k, pos in { Vector3.new(0, 5.12, -0.95), Vector3.new(0.85, 4.85, -0.5), Vector3.new(-0.8, 4.9, -1.3), Vector3.new(-0.6, 4.8, -0.1), Vector3.new(0.6, 4.75, -1.7) } do
		table.insert(f, { "Point" .. k, Vector3.new(0.5, 0.18, 0.5), pos, nil, BLANC })
	end
end)

-- ===== Vraies ailes =====
-- Ailes à plumes : un bras (le bord de l'aile), une rangée de petites plumes de couverture,
-- puis 7 grandes plumes en éventail, de plus en plus longues vers le bout. Bout des plumes plus clair.
-- Ailes de dragon / chauve-souris : des os (bras, poignet, 3 doigts avec griffes) et une membrane tendue entre eux.
local function triangleLocal(liste, nom, a, b, c, teinteCode, epaisseur)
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
	local arriere = bc.Unit
	local hauteur = math.abs(ab:Dot(haut))
	for k, infos in { { (a + b) / 2, droite, math.abs(ab:Dot(arriere)), arriere }, { (a + c) / 2, -droite, math.abs(ac:Dot(arriere)), -arriere } } do
		local rotation = CFrame.fromMatrix(Vector3.zero, infos[2], haut, infos[4])
		table.insert(liste, { nom .. k, Vector3.new(epaisseur or 0.1, hauteur, infos[3]), infos[1], rotation, teinteCode, "coin" })
	end
end

local function segment(liste, nom, a, b, epaisseur, teinteCode)
	local milieu = (a + b) / 2
	local rotation = CFrame.lookAt(Vector3.zero, b - a).Rotation
	table.insert(liste, { nom, Vector3.new(epaisseur, epaisseur, (b - a).Magnitude + epaisseur * 0.6), milieu, rotation, teinteCode })
end

local function miroir(v)
	return Vector3.new(-v.X, v.Y, v.Z)
end

local function ailesPlumes(liste, options)
	options = options or {}
	local taille = options.taille or 1
	local bout = options.bout or "claire"
	for _, signe in { 1, -1 } do
		local cote = signe == 1 and "D" or "G"
		local function p(v)
			return signe == 1 and v or miroir(v)
		end
		local racine = Vector3.new(1.05, 2.35, 0.35)
		-- repère de l'aile : vers l'extérieur et un peu vers le haut/l'arrière, et vers l'arrière/le bas
		local u = Vector3.new(1, 0.45, 0.45).Unit
		local v = (Vector3.new(0.1, -0.5, 1) - u * Vector3.new(0.1, -0.5, 1):Dot(u)).Unit
		local n = u:Cross(v).Unit
		-- bras de l'aile
		local coude = racine + u * 1.5 * taille
		segment(liste, "AileBras" .. cote, p(racine), p(coude), 0.5 * taille, "principale")
		-- grandes plumes en éventail
		for k = 1, 7 do
			local phi = 0.05 + (k - 1) / 6 * 1.35
			local d = (u * math.cos(phi) + v * math.sin(phi)).Unit
			local depart = racine:Lerp(coude, 1 - (k - 1) / 7) + n * (k * 0.015)
			local longueur = (2.3 - (k - 1) * 0.17) * taille
			local centre = depart + d * longueur / 2
			local rotation = CFrame.lookAt(Vector3.zero, p(d), p(n)).Rotation
			table.insert(liste, { "AilePlume" .. k .. cote, Vector3.new(0.5 * taille, 0.12 * taille, longueur), p(centre), rotation, k % 2 == 0 and "foncee" or "nuance" })
			-- bout de la plume plus clair
			local pointe = depart + d * longueur * 0.86
			table.insert(liste, { "AileBout" .. k .. cote, Vector3.new(0.42 * taille, 0.13 * taille, longueur * 0.3), p(pointe), rotation, bout })
		end
		-- plumes de couverture (plus courtes et rondes, par-dessus)
		for k = 1, 4 do
			local phi = 0.2 + (k - 1) / 3 * 1.1
			local d = (u * math.cos(phi) + v * math.sin(phi)).Unit
			local depart = racine:Lerp(coude, 1 - (k - 1) / 4 * 0.9) + n * 0.14
			local longueur = 1.05 * taille
			local rotation = CFrame.lookAt(Vector3.zero, p(d), p(n)).Rotation
			table.insert(liste, { "AileCouverture" .. k .. cote, Vector3.new(0.7 * taille, 0.16 * taille, longueur), p(depart + d * longueur / 2), rotation, "principale" })
		end
	end
end

local function ailesMembrane(liste, options)
	options = options or {}
	local taille = options.taille or 1
	local membrane = options.membrane or "sombre"
	for _, signe in { 1, -1 } do
		local cote = signe == 1 and "D" or "G"
		local function p(v)
			return signe == 1 and v or miroir(v)
		end
		local racine = Vector3.new(0.95, 2.6, 0.45)
		local poignet = racine + Vector3.new(1.3, 1.0, 0.35) * taille
		local doigts = {
			poignet + Vector3.new(1.5, 0.55, 0.55) * taille,
			poignet + Vector3.new(1.3, -0.45, 1.3) * taille,
			poignet + Vector3.new(0.55, -1.25, 1.65) * taille,
		}
		local attache = racine + Vector3.new(0.15, -0.95, 1.2) * taille
		segment(liste, "AileOs" .. cote, p(racine), p(poignet), 0.26 * taille, "principale")
		for k, bout in doigts do
			segment(liste, "AileDoigt" .. k .. cote, p(poignet), p(bout), 0.17 * taille, "principale")
			table.insert(liste, { "AileGriffe" .. k .. cote, Vector3.new(0.18, 0.18, 0.34) * taille, p(bout), CFrame.lookAt(Vector3.zero, p(bout - poignet)).Rotation,
				Color3.fromRGB(250, 240, 215) })
		end
		table.insert(liste, { "AilePoignet" .. cote, Vector3.new(0.34, 0.34, 0.34) * taille, p(poignet), nil, "principale" })
		-- membrane entre les doigts (un peu en retrait pour faire une jolie courbe)
		triangleLocal(liste, "AileMembraneA" .. cote, p(poignet), p(doigts[1]), p(doigts[2]), membrane, 0.08)
		triangleLocal(liste, "AileMembraneB" .. cote, p(poignet), p(doigts[2]), p(doigts[3]), membrane, 0.08)
		triangleLocal(liste, "AileMembraneC" .. cote, p(poignet), p(doigts[3]), p(attache), membrane, 0.08)
		triangleLocal(liste, "AileMembraneD" .. cote, p(racine), p(poignet), p(attache), membrane, 0.08)
	end
end

-- on remplace les anciennes ailes (deux boules) par de vraies ailes
local function sansAnciennesAiles(nom)
	local liste = {}
	for _, piece in FORMES[nom] do
		local n = piece[1]
		if not (n:match("^Aile") or n:match("^BoutAile") or n:match("^Os[GD]$")) then
			table.insert(liste, piece)
		end
	end
	FORMES[nom] = liste
end
for _, nom in { "oiseau", "hibou", "phenix", "dragon", "chauvesouris" } do
	sansAnciennesAiles(nom)
end
ailesPlumes(FORMES.oiseau, { taille = 0.85 })
ailesPlumes(FORMES.hibou, { taille = 0.9 })
ailesPlumes(FORMES.phenix, { taille = 1.1, bout = "neon" })
ailesMembrane(FORMES.dragon, { taille = 1 })
ailesMembrane(FORMES.chauvesouris, { taille = 0.9 })

-- ===== Nouvelles espèces =====
nouvelleForme("panda", function(f)
	paire(f, "Oreille", Vector3.new(0.85, 0.85, 0.45), Vector3.new(0.95, 4.1, -0.9), nil, NOIR)
	paire(f, "TacheOeil", Vector3.new(0.85, 1.0, 0.3), Vector3.new(0.6, 3.28, -1.92), Vector3.new(0, 0, -20), NOIR)
	paire(f, "Epaule", Vector3.new(1.2, 1.0, 1.4), Vector3.new(0.75, 1.55, -0.3), nil, NOIR)
	table.insert(f, { "Bambou", Vector3.new(0.3, 0.3, 1.8), Vector3.new(0.4, 1.2, -1.6), Vector3.new(0, 70, 20), Color3.fromRGB(120, 190, 80) })
	table.insert(f, { "FeuilleBambou", Vector3.new(0.5, 0.1, 0.9), Vector3.new(1.1, 1.45, -1.9), Vector3.new(0, 40, 10), Color3.fromRGB(80, 160, 70) })
	table.insert(f, { "Queue", Vector3.new(0.6, 0.6, 0.6), Vector3.new(0, 1.6, 1.75), nil, BLANC })
end)

nouvelleForme("koala", function(f)
	paire(f, "Oreille", Vector3.new(1.25, 1.25, 0.5), Vector3.new(1.25, 3.85, -0.9), nil, "principale")
	paire(f, "IntOreille", Vector3.new(0.85, 0.85, 0.2), Vector3.new(1.25, 3.85, -1.12), nil, "claire")
	table.insert(f, { "GrosNez", Vector3.new(0.6, 0.8, 0.5), Vector3.new(0, 2.95, -2.15), nil, Color3.fromRGB(50, 45, 55) })
	table.insert(f, { "Feuille", Vector3.new(0.9, 0.1, 0.5), Vector3.new(0, 2.35, -2.15), Vector3.new(0, 20, 0), Color3.fromRGB(110, 170, 90) })
end)

nouvelleForme("singe", function(f)
	paire(f, "Oreille", Vector3.new(0.7, 0.85, 0.3), Vector3.new(1.3, 3.15, -0.9), nil, "principale")
	paire(f, "IntOreille", Vector3.new(0.45, 0.6, 0.15), Vector3.new(1.32, 3.15, -1.0), nil, "claire")
	table.insert(f, { "Visage", Vector3.new(1.8, 1.6, 0.6), Vector3.new(0, 3.0, -1.75), nil, "claire" })
	table.insert(f, { "Meche", Vector3.new(0.6, 0.5, 0.5), Vector3.new(0, 4.25, -1.3), Vector3.new(-30, 0, 0), "foncee" })
	segment(f, "Queue1", Vector3.new(0, 1.5, 1.5), Vector3.new(0, 2.6, 2.6), 0.32, "principale")
	segment(f, "Queue2", Vector3.new(0, 2.6, 2.6), Vector3.new(0, 3.5, 2.2), 0.3, "principale")
	table.insert(f, { "Banane", Vector3.new(0.3, 0.3, 1.1), Vector3.new(-0.8, 1.3, -1.6), Vector3.new(0, 30, 30), Color3.fromRGB(255, 225, 80) })
end)

nouvelleForme("cochon", function(f)
	paire(f, "Oreille", Vector3.new(0.8, 0.7, 0.3), Vector3.new(0.85, 4.0, -1.0), Vector3.new(-30, 0, -30), "principale")
	table.insert(f, { "Groin", Vector3.new(0.95, 0.75, 0.5), Vector3.new(0, 2.85, -2.25), nil, "claire" })
	paire(f, "Narine", Vector3.new(0.18, 0.26, 0.1), Vector3.new(0.18, 2.85, -2.5), nil, "sombre")
	segment(f, "Queue1", Vector3.new(0, 1.9, 1.6), Vector3.new(0.2, 2.2, 1.85), 0.2, "principale")
	segment(f, "Queue2", Vector3.new(0.2, 2.2, 1.85), Vector3.new(-0.1, 2.45, 1.9), 0.18, "principale")
end)

nouvelleForme("vache", function(f)
	paire(f, "Corne", Vector3.new(0.3, 0.75, 0.3), Vector3.new(0.7, 4.35, -0.9), Vector3.new(0, 0, -35), Color3.fromRGB(250, 240, 215))
	paire(f, "Oreille", Vector3.new(0.9, 0.45, 0.3), Vector3.new(1.35, 3.7, -0.9), Vector3.new(0, 0, -25), "principale")
	table.insert(f, { "Mufle", Vector3.new(1.5, 0.9, 0.7), Vector3.new(0, 2.7, -2.0), nil, ROSE })
	paire(f, "Narine", Vector3.new(0.2, 0.25, 0.1), Vector3.new(0.3, 2.8, -2.35), nil, "sombre")
	for k, pos in { Vector3.new(-0.6, 2.45, 0.2), Vector3.new(0.7, 2.3, 0.9), Vector3.new(0.2, 2.55, -0.3), Vector3.new(-0.9, 1.6, 1.2) } do
		table.insert(f, { "Tache" .. k, Vector3.new(0.8, 0.25, 0.7), pos, nil, NOIR })
	end
	table.insert(f, { "Cloche", Vector3.new(0.5, 0.55, 0.5), Vector3.new(0, 1.85, -1.75), nil, Color3.fromRGB(240, 196, 80) })
	segment(f, "Queue", Vector3.new(0, 2.0, 1.6), Vector3.new(0, 1.0, 2.0), 0.15, "principale")
end)

nouvelleForme("poussin", function(f)
	table.insert(f, { "Bec", Vector3.new(0.6, 0.35, 0.6), Vector3.new(0, 2.85, -2.2), Vector3.new(10, 0, 0), ORANGE })
	for k = -1, 1 do
		table.insert(f, { "Houppe" .. k + 2, Vector3.new(0.22, 0.8, 0.22), Vector3.new(k * 0.2, 4.45, -1.0), Vector3.new(0, 0, -k * 25), "principale" })
	end
	paire(f, "Pied", Vector3.new(0.7, 0.2, 0.9), Vector3.new(0.5, 0.1, -0.9), nil, ORANGE)
	table.insert(f, { "Coquille", Vector3.new(2.6, 1.0, 3.0), Vector3.new(0, 0.6, 0.25), nil, Color3.fromRGB(250, 246, 235) })
end)
ailesPlumes(FORMES.poussin, { taille = 0.55 })

nouvelleForme("axolotl", function(f)
	for _, signe in { 1, -1 } do
		for k = 1, 3 do
			local y = 3.5 + (k - 2) * 0.45
			table.insert(f, { "Branchie" .. k .. (signe == 1 and "D" or "G"), Vector3.new(0.3, 0.3, 1.0), Vector3.new(signe * 1.45, y, -0.9),
				Vector3.new(0, signe * 50, signe * (k - 2) * -25), "neon" })
		end
	end
	table.insert(f, { "Sourire", Vector3.new(1.3, 0.1, 0.15), Vector3.new(0, 2.65, -2.07), nil, "sombre" })
	table.insert(f, { "Queue", Vector3.new(0.5, 1.2, 2.6), Vector3.new(0, 1.5, 2.3), Vector3.new(-10, 0, 0), "principale" })
	table.insert(f, { "Nageoire", Vector3.new(0.15, 0.9, 2.4), Vector3.new(0, 2.3, 0.6), nil, "claire" })
end)

nouvelleForme("raton", function(f)
	paire(f, "Oreille", Vector3.new(0.8, 1.1, 0.4), Vector3.new(0.9, 4.25, -0.85), Vector3.new(0, 0, -18), "principale")
	paire(f, "IntOreille", Vector3.new(0.45, 0.65, 0.2), Vector3.new(0.9, 4.2, -1.06), Vector3.new(0, 0, -18), BLANC)
	table.insert(f, { "Bandeau", Vector3.new(2.2, 0.75, 0.4), Vector3.new(0, 3.3, -1.85), nil, "sombre" })
	table.insert(f, { "Queue", Vector3.new(1.0, 1.0, 2.6), Vector3.new(0, 2.0, 2.2), Vector3.new(-35, 0, 0), "principale" })
	for k = 1, 3 do
		table.insert(f, { "AnneauQueue" .. k, Vector3.new(1.05, 1.05, 0.35), Vector3.new(0, 1.7 + k * 0.42, 1.85 + k * 0.6), Vector3.new(-35, 0, 0), "sombre" })
	end
end)

nouvelleForme("tigre", function(f)
	paire(f, "Oreille", Vector3.new(0.75, 0.8, 0.4), Vector3.new(0.9, 4.15, -0.95), nil, "principale")
	paire(f, "IntOreille", Vector3.new(0.4, 0.45, 0.2), Vector3.new(0.9, 4.12, -1.15), nil, BLANC)
	for i, z in { -0.4, 0.2, 0.8, 1.3 } do
		table.insert(f, { "Rayure" .. i, Vector3.new(2.3, 0.3, 0.26), Vector3.new(0, 2.5 - math.abs(z) * 0.1, z), Vector3.new(0, 0, 0), NOIR })
	end
	for i, x in { -0.5, 0, 0.5 } do
		table.insert(f, { "RayureTete" .. i, Vector3.new(0.18, 0.55, 0.2), Vector3.new(x, 4.15, -1.3), Vector3.new(-30, 0, 0), NOIR })
	end
	table.insert(f, { "Queue", Vector3.new(0.4, 0.4, 2.0), Vector3.new(0, 2.0, 2.05), Vector3.new(-35, 0, 0), "principale" })
	table.insert(f, { "BoutQueue", Vector3.new(0.45, 0.45, 0.6), Vector3.new(0, 2.65, 2.85), Vector3.new(-35, 0, 0), NOIR })
end)

nouvelleForme("griffon", function(f)
	table.insert(f, { "Bec", Vector3.new(0.6, 0.55, 1.0), Vector3.new(0, 2.9, -2.3), Vector3.new(25, 0, 0), OR })
	paire(f, "Aigrette", Vector3.new(0.4, 1.0, 0.35), Vector3.new(0.8, 4.3, -0.8), Vector3.new(-20, 0, -20), "claire")
	table.insert(f, { "Collerette", Vector3.new(2.3, 1.0, 1.4), Vector3.new(0, 2.25, -1.2), nil, "claire" })
	table.insert(f, { "Queue", Vector3.new(0.35, 0.35, 1.9), Vector3.new(0, 2.0, 2.05), Vector3.new(-35, 0, 0), "principale" })
	table.insert(f, { "BoutQueue", Vector3.new(0.65, 0.65, 0.65), Vector3.new(0, 2.65, 2.8), nil, "foncee" })
end)
ailesPlumes(FORMES.griffon, { taille = 1.05 })

nouvelleForme("pegase", function(f)
	paire(f, "Oreille", Vector3.new(0.5, 1.0, 0.35), Vector3.new(0.85, 4.2, -0.75), Vector3.new(0, 0, -15), "principale")
	for k, pos in { Vector3.new(0, 4.15, -0.35), Vector3.new(0, 3.65, 0.15), Vector3.new(0, 3.05, 0.45), Vector3.new(0, 2.5, 0.6) } do
		table.insert(f, { "Criniere" .. k, Vector3.new(0.8, 0.8, 0.8), pos, nil, "claire" })
	end
	table.insert(f, { "Queue", Vector3.new(0.9, 0.9, 1.7), Vector3.new(0, 1.95, 2.1), Vector3.new(-30, 0, 0), "claire" })
end)
ailesPlumes(FORMES.pegase, { taille = 1.1, bout = BLANC })

nouvelleForme("kitsune", function(f)
	paire(f, "Oreille", Vector3.new(1, 2, 0.45), Vector3.new(0.8, 4.55, -0.85), Vector3.new(0, 0, -22), "principale")
	paire(f, "IntOreille", Vector3.new(0.55, 1.3, 0.2), Vector3.new(0.8, 4.5, -1.08), Vector3.new(0, 0, -22), "claire")
	for k = -1, 1 do
		table.insert(f, { "Queue" .. k + 2, Vector3.new(1.1, 1.1, 2.6), Vector3.new(k * 0.9, 2.4, 2.2), Vector3.new(-45, k * 28, 0), "principale" })
		table.insert(f, { "BoutQueue" .. k + 2, Vector3.new(0.9, 0.9, 0.9), Vector3.new(k * 1.45, 3.35, 3.1), nil, "neon" })
	end
	table.insert(f, { "Marque", Vector3.new(0.3, 0.6, 0.15), Vector3.new(0, 3.95, -1.95), nil, "neon" })
end)

nouvelleForme("lezard", function(f)
	table.insert(f, { "Museau", Vector3.new(1.3, 0.7, 1.3), Vector3.new(0, 2.75, -2.2), nil, "principale" })
	paire(f, "Narine", Vector3.new(0.12, 0.12, 0.1), Vector3.new(0.25, 3.0, -2.85), nil, "sombre")
	for k = 1, 4 do
		table.insert(f, { "Ecaille" .. k, Vector3.new(0.3, 0.55, 0.45), Vector3.new(0, 2.6, -0.2 + k * 0.5), Vector3.new(-20, 0, 0), "foncee" })
	end
	segment(f, "Queue1", Vector3.new(0, 1.4, 1.5), Vector3.new(0, 0.9, 2.9), 0.7, "principale")
	segment(f, "Queue2", Vector3.new(0, 0.9, 2.9), Vector3.new(0.4, 0.6, 3.9), 0.45, "principale")
end)

nouvelleForme("crocodile", function(f)
	table.insert(f, { "Machoire", Vector3.new(1.5, 0.6, 2.0), Vector3.new(0, 2.7, -2.5), nil, "principale" })
	table.insert(f, { "MachoireBas", Vector3.new(1.4, 0.45, 1.8), Vector3.new(0, 2.3, -2.4), nil, "claire" })
	for k = 1, 4 do
		paire(f, "Dent" .. k, Vector3.new(0.13, 0.22, 0.13), Vector3.new(0.62, 2.48, -1.8 - k * 0.38), nil, BLANC)
	end
	paire(f, "Narine", Vector3.new(0.2, 0.2, 0.2), Vector3.new(0.3, 3.05, -3.35), nil, "foncee")
	for k = 1, 5 do
		paire(f, "Ecaille" .. k, Vector3.new(0.35, 0.3, 0.4), Vector3.new(0.4, 2.6, -0.4 + k * 0.42), nil, "foncee")
	end
	segment(f, "Queue1", Vector3.new(0, 1.3, 1.5), Vector3.new(0, 0.8, 3.1), 0.8, "principale")
	segment(f, "Queue2", Vector3.new(0, 0.8, 3.1), Vector3.new(0, 0.5, 4.2), 0.5, "principale")
end)

nouvelleForme("scarabee", function(f)
	paire(f, "Elytre", Vector3.new(1.35, 1.0, 2.7), Vector3.new(0.62, 2.35, 0.4), Vector3.new(0, 0, -10), "foncee")
	table.insert(f, { "Ligne", Vector3.new(0.08, 1.0, 2.6), Vector3.new(0, 2.85, 0.4), nil, "sombre" })
	table.insert(f, { "Corne", Vector3.new(0.35, 1.5, 0.35), Vector3.new(0, 4.4, -1.5), Vector3.new(-40, 0, 0), "sombre" })
	paire(f, "Antenne", Vector3.new(0.12, 1.0, 0.12), Vector3.new(0.5, 4.35, -1.4), Vector3.new(-25, 0, -25), "sombre")
	for k = 1, 3 do
		paire(f, "PattePlus" .. k, Vector3.new(0.18, 0.18, 0.9), Vector3.new(1.3, 0.7, -0.6 + k * 0.6), Vector3.new(0, 70, -25), "sombre")
	end
	paire(f, "Tache", Vector3.new(0.4, 0.15, 0.4), Vector3.new(0.65, 2.95, 0.6), nil, "neon")
end)

nouvelleForme("robot", function(f)
	table.insert(f, { "Antenne", Vector3.new(0.15, 1.0, 0.15), Vector3.new(0, 4.6, -0.95), nil, Color3.fromRGB(120, 125, 135) })
	table.insert(f, { "LumiereAntenne", Vector3.new(0.45, 0.45, 0.45), Vector3.new(0, 5.15, -0.95), nil, "neon" })
	paire(f, "Boulon", Vector3.new(0.5, 0.5, 0.5), Vector3.new(1.3, 3.1, -0.95), nil, Color3.fromRGB(150, 155, 165))
	table.insert(f, { "Ecran", Vector3.new(1.2, 0.8, 0.2), Vector3.new(0, 1.6, -1.45), nil, "neon" })
	for k = 1, 3 do
		table.insert(f, { "Vis" .. k, Vector3.new(0.2, 0.2, 0.12), Vector3.new((k - 2) * 0.6, 2.4, -1.3), nil, Color3.fromRGB(150, 155, 165) })
	end
	table.insert(f, { "Cle", Vector3.new(0.25, 1.1, 0.25), Vector3.new(0, 2.5, 1.85), Vector3.new(0, 0, 90), Color3.fromRGB(150, 155, 165) })
end)

nouvelleForme("fantome", function(f)
	table.insert(f, { "Drap", Vector3.new(3.0, 2.6, 3.2), Vector3.new(0, 1.6, 0.2), nil, "claire" })
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		table.insert(f, { "Frange" .. k, Vector3.new(0.9, 0.9, 0.9), Vector3.new(math.cos(a) * 1.25, 0.45, 0.2 + math.sin(a) * 1.3), nil, "claire" })
	end
	table.insert(f, { "Bouche", Vector3.new(0.45, 0.55, 0.15), Vector3.new(0, 2.5, -2.07), nil, NOIR })
	table.insert(f, { "Halo", Vector3.new(1.8, 0.18, 1.8), Vector3.new(0, 4.6, -0.9), nil, "neon" })
end)

nouvelleForme("alien", function(f)
	paire(f, "Antenne", Vector3.new(0.15, 1.3, 0.15), Vector3.new(0.6, 4.6, -0.9), Vector3.new(0, 0, -25), "principale")
	paire(f, "BouleAntenne", Vector3.new(0.5, 0.5, 0.5), Vector3.new(0.9, 5.25, -0.9), nil, "neon")
	table.insert(f, { "TroisiemeOeil", Vector3.new(0.5, 0.6, 0.2), Vector3.new(0, 3.95, -1.85), nil, NOIR })
	table.insert(f, { "RefletTroisieme", Vector3.new(0.16, 0.2, 0.08), Vector3.new(0.08, 4.05, -1.95), nil, BLANC })
	table.insert(f, { "Ceinture", Vector3.new(2.6, 0.3, 3.1), Vector3.new(0, 1.35, 0.25), nil, "neon" })
end)

nouvelleForme("demon", function(f)
	paire(f, "Corne", Vector3.new(0.4, 1.3, 0.4), Vector3.new(0.75, 4.45, -0.7), Vector3.new(-20, 0, -30), Color3.fromRGB(40, 30, 40))
	paire(f, "Croc", Vector3.new(0.14, 0.28, 0.1), Vector3.new(0.25, 2.45, -2.42), nil, BLANC)
	segment(f, "Queue1", Vector3.new(0, 1.6, 1.5), Vector3.new(0, 2.6, 2.8), 0.22, "foncee")
	table.insert(f, { "BoutQueue", Vector3.new(0.6, 0.6, 0.15), Vector3.new(0, 2.75, 3.0), Vector3.new(0, 0, 45), "foncee" })
end)
ailesMembrane(FORMES.demon, { taille = 0.75 })


-- formes sans museau (elles ont un bec, une grande bouche...)
local SANS_MUSEAU = { oiseau = true, hibou = true, pingouin = true, phenix = true, grenouille = true, poussin = true, griffon = true, axolotl = true,
	lezard = true, crocodile = true, scarabee = true, robot = true, fantome = true, alien = true, koala = true, cochon = true, vache = true, panda = false }

ModelesPets.LISTE_FORMES = {}
for nom in FORMES do
	table.insert(ModelesPets.LISTE_FORMES, nom)
end
table.sort(ModelesPets.LISTE_FORMES)

-- rang de chaque rareté (même ordre que Config.RARETES)
local ORDRE = {
	["Commun"] = 1, ["Peu commun"] = 2, ["Rare"] = 3, ["Épique"] = 4, ["Légendaire"] = 5,
	["Mythique"] = 6, ["Divin"] = 7, ["Céleste"] = 8, ["Secret"] = 9,
}

local function teinte(code, couleur)
	if code == "principale" then
		return couleur
	elseif code == "claire" then
		return couleur:Lerp(Color3.new(1, 1, 1), 0.55)
	elseif code == "foncee" then
		return couleur:Lerp(Color3.new(0, 0, 0), 0.3)
	elseif code == "neon" then
		return couleur:Lerp(Color3.new(1, 1, 1), 0.3)
	elseif code == "sombre" then
		return couleur:Lerp(Color3.new(0, 0, 0), 0.5)
	elseif code == "iris" then
		return couleur:Lerp(Color3.new(0, 0, 0), 0.15)
	elseif code == "nuance" then
		-- une teinte voisine, un peu plus chaude : donne du relief aux motifs
		local h, s, v = couleur:ToHSV()
		return Color3.fromHSV((h + 0.06) % 1, math.clamp(s * 1.1, 0, 1), math.clamp(v * 0.85, 0, 1))
	end
	return code
end

-- Matières des pets : chaque pet a un « grain » qui lui est propre.
-- vinyle : plastique doux et un peu brillant ; peluche : tissu tout doux ; satin : corps lisse, parties claires en tissu
-- verni : très brillant ; cristal : verre (pour les plus rares)
local GRAINS = { "vinyle", "peluche", "satin", "verni" }

-- Peau de chaque famille d'animaux : des matières avec une vraie texture, qui vont avec l'animal.
-- fourrure : poils (Carpet) et ventre tout doux (Fabric) ; plumes : plumage doux et ailes en tissu ;
-- ecailles : cuir écailleux (Leather) et ventre lisse ; lisse : peau mouillée et brillante (grenouille, axolotl) ;
-- carapace : coque brillante et dessous en cuir ; metal : robot ; magique : peau lisse et nacrée.
local FAMILLES = {
	oiseau = "plumes", hibou = "plumes", pingouin = "plumes", phenix = "plumes", poussin = "plumes", griffon = "plumes",
	dragon = "ecailles", lezard = "ecailles", crocodile = "ecailles", demon = "ecailles", chauvesouris = "fourrure",
	grenouille = "lisse", axolotl = "lisse",
	tortue = "carapace", scarabee = "carapace", crabe = "carapace",
	robot = "metal", golem = "pierre", champignon = "champignon",
	esprit = "magique", fantome = "magique", alien = "magique",
	cochon = "peau", 
}
local familleCourante = "fourrure"

-- matières bien texturées par famille et par partie (principale = le pelage, claire = ventre et museau, foncee = taches, ailes...)
local PEAUX = {
	fourrure = { principale = Enum.Material.Carpet, foncee = Enum.Material.Carpet, nuance = Enum.Material.Carpet, sombre = Enum.Material.Fabric, claire = Enum.Material.Fabric },
	plumes = { principale = Enum.Material.Fabric, foncee = Enum.Material.Carpet, nuance = Enum.Material.Fabric, sombre = Enum.Material.Fabric, claire = Enum.Material.Carpet },
	ecailles = { principale = Enum.Material.Leather, foncee = Enum.Material.Leather, nuance = Enum.Material.Leather, sombre = Enum.Material.Leather, claire = Enum.Material.Rubber },
	lisse = { principale = Enum.Material.SmoothPlastic, foncee = Enum.Material.Rubber, nuance = Enum.Material.SmoothPlastic, sombre = Enum.Material.Rubber, claire = Enum.Material.Rubber },
	carapace = { principale = Enum.Material.Leather, foncee = Enum.Material.Plastic, nuance = Enum.Material.Leather, sombre = Enum.Material.Plastic, claire = Enum.Material.Leather },
	metal = { principale = Enum.Material.Metal, foncee = Enum.Material.DiamondPlate, nuance = Enum.Material.Metal, sombre = Enum.Material.CorrodedMetal, claire = Enum.Material.SmoothPlastic },
	pierre = { principale = Enum.Material.Slate, foncee = Enum.Material.Basalt, nuance = Enum.Material.Rock, sombre = Enum.Material.Basalt, claire = Enum.Material.Limestone },
	champignon = { principale = Enum.Material.Plaster, foncee = Enum.Material.Plaster, nuance = Enum.Material.Plaster, sombre = Enum.Material.Fabric, claire = Enum.Material.Fabric },
	magique = { principale = Enum.Material.SmoothPlastic, foncee = Enum.Material.Glass, nuance = Enum.Material.SmoothPlastic, sombre = Enum.Material.Glass, claire = Enum.Material.Fabric },
	peau = { principale = Enum.Material.Plaster, foncee = Enum.Material.Plaster, nuance = Enum.Material.Plaster, sombre = Enum.Material.Fabric, claire = Enum.Material.Fabric },
}
local REFLETS = { lisse = 0.12, carapace = 0.1, metal = 0.08, magique = 0.1 }

local function matiere(code, grain)
	if code == "neon" or code == "iris" then
		return Enum.Material.Neon, 0
	end
	if typeof(code) ~= "string" then
		-- couleurs fixes : yeux, nez, cornes...
		return Enum.Material.SmoothPlastic, (code == NOIR) and 0.3 or 0.05
	end
	-- raretés spéciales : or et cristal par-dessus la peau
	if grain == "dore" then
		if code == "principale" or code == "foncee" or code == "sombre" then
			return Enum.Material.Foil, 0.1
		end
		return Enum.Material.SmoothPlastic, 0.2
	elseif grain == "cristal" then
		if code == "principale" or code == "foncee" then
			return Enum.Material.Glass, 0.2
		end
		return Enum.Material.SmoothPlastic, 0.12
	end
	local peau = PEAUX[familleCourante] or PEAUX.fourrure
	local m = peau[code] or Enum.Material.SmoothPlastic
	-- un pet « verni » garde un pelage un peu brillant : le corps lisse, mais le ventre et les taches texturés
	if grain == "verni" and code == "principale" and familleCourante == "fourrure" then
		return Enum.Material.SmoothPlastic, 0.1
	end
	-- un pet « peluche » est tout en tissu doux
	if grain == "peluche" and familleCourante == "fourrure" then
		return Enum.Material.Fabric, 0
	end
	return m, REFLETS[familleCourante] or 0
end

-- tout le pet est monté un peu plus haut pour qu'on voie ses pattes ; les pièces posées au sol ne bougent pas
local LEVEE = 0.45
local function auSol(nom)
	return nom:match("^PatteAv") or nom:match("^PatteAr") or nom:match("^Pied") or nom:match("^Griffe") or nom:match("^GrossePatte") or nom:match("^Doigt")
end

local function ajouter(modele, piece, couleur, echelle, grain)
	local p = Instance.new(piece[6] == "coin" and "WedgePart" or "Part")
	p.Name = piece[1]
	p.Size = piece[2] * echelle
	local rotation = piece[4] or Vector3.zero
	local position = piece[3]
	if not auSol(piece[1]) then
		position += Vector3.new(0, LEVEE, 0)
	end
	if typeof(rotation) == "CFrame" then
		p.CFrame = CFrame.new(position * echelle) * rotation
	else
		p.CFrame = CFrame.new(position * echelle) * CFrame.Angles(math.rad(rotation.X), math.rad(rotation.Y), math.rad(rotation.Z))
	end
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = echelle > 0.6
	local mat, reflet = matiere(piece[5], grain)
	p.Material = mat
	p.Reflectance = reflet
	p.Color = teinte(piece[5], couleur)
	if typeof(piece[5]) == "string" then
		p:SetAttribute("Teinte", piece[5])
	end
	if piece[6] ~= "coin" then
		local forme = Instance.new("SpecialMesh")
		forme.MeshType = Enum.MeshType.Sphere
		forme.Parent = p
	end
	p.Parent = modele
	return p
end

-- point à la surface d'une boule (centre, demi-tailles) dans une direction, et l'orientation qui « colle » à la surface
local function surBoule(centre, demi, direction)
	local d = direction.Unit
	local k = 1 / math.sqrt((d.X / demi.X) ^ 2 + (d.Y / demi.Y) ^ 2 + (d.Z / demi.Z) ^ 2)
	local point = d * k
	local normale = Vector3.new(point.X / demi.X ^ 2, point.Y / demi.Y ^ 2, point.Z / demi.Z ^ 2).Unit
	local haut = math.abs(normale.Y) > 0.95 and Vector3.zAxis or Vector3.yAxis
	local orientation = CFrame.lookAt(Vector3.zero, normale, haut).Rotation
	return centre + point - normale * 0.06, orientation
end

local CENTRE_CORPS, DEMI_CORPS = Vector3.new(0, 1.45, 0.25), Vector3.new(1.2, 1.1, 1.45)
local CENTRE_TETE, DEMI_TETE = Vector3.new(0, 3.1, -0.95), Vector3.new(1.25, 1.15, 1.15)

-- Motifs du pelage : taches, rayures, chaussettes, masque, ventre étoilé... (chaque pet a le sien)
local MOTIFS = {
	aucun = function() end,
	taches = function(liste, hasard)
		for i = 1, hasard:NextInteger(4, 6) do
			local direction = Vector3.new(hasard:NextNumber(-1, 1), hasard:NextNumber(0.1, 1), hasard:NextNumber(-0.2, 1))
			local position, orientation = surBoule(CENTRE_CORPS, DEMI_CORPS, direction)
			local taille = hasard:NextNumber(0.45, 0.85)
			table.insert(liste, { "Motif" .. i, Vector3.new(taille, taille * hasard:NextNumber(0.8, 1.2), 0.22), position, orientation, "foncee" })
		end
		local position, orientation = surBoule(CENTRE_TETE, DEMI_TETE, Vector3.new(hasard:NextNumber(-0.8, 0.8), 1, 0.3))
		table.insert(liste, { "MotifTete", Vector3.new(0.7, 0.6, 0.2), position, orientation, "foncee" })
	end,
	rayures = function(liste)
		for i, z in { -0.35, 0.3, 0.95 } do
			local position, orientation = surBoule(CENTRE_CORPS, DEMI_CORPS, Vector3.new(0, 1, z))
			table.insert(liste, { "Motif" .. i, Vector3.new(2.0 - i * 0.15, 0.36, 0.25), position, orientation, "foncee" })
		end
		for i, x in { -0.45, 0, 0.45 } do
			local position, orientation = surBoule(CENTRE_TETE, DEMI_TETE, Vector3.new(x, 1, 0.25))
			table.insert(liste, { "MotifTete" .. i, Vector3.new(0.22, 0.6, 0.2), position, orientation, "foncee" })
		end
	end,
	chaussettes = function(liste)
		for _, patte in { { "PatteAvBoutG", -0.72, -0.9 }, { "PatteAvBoutD", 0.72, -0.9 }, { "PatteArBoutG", -0.8, 0.9 }, { "PatteArBoutD", 0.8, 0.9 } } do
			table.insert(liste, { patte[1], Vector3.new(0.84, 0.5, 1.04), Vector3.new(patte[2], 0.24, patte[3]), nil, "claire" })
		end
		local position, orientation = surBoule(CENTRE_CORPS, DEMI_CORPS, Vector3.new(0, 0.2, -1))
		table.insert(liste, { "MotifPlastron", Vector3.new(1.3, 1.5, 0.25), position, orientation, "claire" })
	end,
	masque = function(liste)
		table.insert(liste, { "MasqueG", Vector3.new(0.95, 1.05, 0.3), Vector3.new(-0.6, 3.3, -1.93), Vector3.new(0, 0, 12), "foncee" })
		table.insert(liste, { "MasqueD", Vector3.new(0.95, 1.05, 0.3), Vector3.new(0.6, 3.3, -1.93), Vector3.new(0, 0, -12), "foncee" })
		local position, orientation = surBoule(CENTRE_CORPS, DEMI_CORPS, Vector3.new(0, 1, 0.5))
		table.insert(liste, { "MotifDos", Vector3.new(1.4, 1.8, 0.24), position, orientation, "nuance" })
	end,
	degrade = function(liste)
		-- le dos et le dessus de la tête prennent une teinte voisine : effet dégradé
		local position, orientation = surBoule(CENTRE_CORPS, DEMI_CORPS, Vector3.new(0, 1, 0.35))
		table.insert(liste, { "MotifDos", Vector3.new(2.1, 2.4, 0.5), position, orientation, "nuance" })
		position, orientation = surBoule(CENTRE_TETE, DEMI_TETE, Vector3.new(0, 1, 0.4))
		table.insert(liste, { "MotifTete", Vector3.new(2.0, 1.7, 0.45), position, orientation, "nuance" })
	end,
	etoiles = function(liste, hasard)
		for i = 1, 5 do
			local direction = Vector3.new(hasard:NextNumber(-1, 1), hasard:NextNumber(0, 1), hasard:NextNumber(-0.3, 1))
			local position, orientation = surBoule(CENTRE_CORPS, DEMI_CORPS, direction)
			table.insert(liste, { "Motif" .. i, Vector3.new(0.3, 0.3, 0.16), position, orientation, "neon" })
		end
	end,
}
local LISTE_MOTIFS = { "aucun", "taches", "rayures", "chaussettes", "masque", "degrade", "aucun", "degrade" }

local function graineDe(texte)
	local n = 7
	for i = 1, #texte do
		n = (n * 31 + string.byte(texte, i)) % 2147483647
	end
	return n
end

-- ===== Pets en vrais modèles 3D (packs « Pets petit / moyen / grand ») =====
-- Le serveur copie les packs dans ReplicatedStorage/ModelesPets3D/<Petit|Moyen|Grand>.
-- Un pet du jeu utilise un modèle du pack quand :
--   * son nom (sans taille) est dans CORRESPONDANCES : [nom du pet] = "nom du modèle dans le pack"
--   * ou quand un modèle du pack porte exactement le même nom (majuscules et accents ignorés).
-- Sinon il garde son modèle fait à la main. Le modèle 3D est mis à la bonne hauteur
-- (une version plus grosse est agrandie si le pack n'a pas de version « grand »).
ModelesPets.CORRESPONDANCES = {}

local HAUTEUR_3D = 4.4 -- hauteur d'un pet de taille normale

local function normaliser(texte)
	texte = string.lower(texte)
	for avant, apres in pairs({ ["é"] = "e", ["è"] = "e", ["ê"] = "e", ["ë"] = "e", ["à"] = "a", ["â"] = "a", ["î"] = "i", ["ï"] = "i",
		["ô"] = "o", ["û"] = "u", ["ù"] = "u", ["ç"] = "c", ["œ"] = "oe", ["É"] = "e" }) do
		texte = texte:gsub(avant, apres)
	end
	return (texte:gsub("[%s%p_]", ""))
end

local function chercherDans(dossier, cible)
	if not dossier then
		return nil
	end
	local direct = dossier:FindFirstChild(cible)
	if direct then
		return direct
	end
	local n = normaliser(cible)
	for _, enfant in dossier:GetChildren() do
		if normaliser(enfant.Name) == n then
			return enfant
		end
	end
	return nil
end

-- tous les noms de modèles des packs de pets (sans doublon), triés : « Pet2 » avant « Pet10 »
local cacheNoms, cacheCompte = {}, -1
local function _nomsDuPack(dossier)
	local compte = 0
	for _, sous in dossier:GetChildren() do
		compte += #sous:GetChildren()
	end
	if compte == cacheCompte then
		return cacheNoms
	end
	local function cle(nom)
		return (string.lower(nom):gsub("%d+", function(n)
			return string.format("%08d", tonumber(n))
		end))
	end
	-- petits pets d'abord (premiers œufs), puis les moyens, puis les grands (œufs les plus chers)
	local vus, noms = {}, {}
	for _, nomDossier in { "Petit", "Moyen", "Grand" } do
		local sous = dossier:FindFirstChild(nomDossier)
		if sous then
			local liste = {}
			for _, m in sous:GetChildren() do
				if not vus[m.Name] then
					vus[m.Name] = true
					table.insert(liste, m.Name)
				end
			end
			table.sort(liste, function(a, b)
				return cle(a) < cle(b)
			end)
			for _, nom in liste do
				table.insert(noms, nom)
			end
		end
	end
	cacheNoms, cacheCompte = noms, compte
	return noms
end

-- Tes packs ont souvent le MÊME pet en 3 versions : « Chat », « Chat 2 », « Chat 3 » (ou Small/Big/Huge...).
-- Ce ne sont pas 3 pets différents : la 1 est le pet normal, la 2 sa version Géant, la 3 sa version Titan.
local MOTS_TAILLE = { small = 1, mini = 1, baby = 1, normal = 1, petit = 1, medium = 2, big = 2, large = 2, moyen = 2, grand = 2,
	huge = 3, giant = 3, titan = 3, mega = 3, geant = 3, ["géant"] = 3 }
function ModelesPets.variante(nomModele)
	local n = string.lower(nomModele)
	local base, numero = n:match("^(.-)[%s_%-]*%(?(%d+)%)?$")
	if base and base ~= "" and tonumber(numero) and tonumber(numero) <= 9 then
		return base, tonumber(numero)
	end
	local avant, mot = n:match("^(.-)[%s_%-]+(%a+)$")
	if avant and avant ~= "" and MOTS_TAILLE[mot] then
		return avant, MOTS_TAILLE[mot]
	end
	local mot2, apres = n:match("^(%a+)[%s_%-]+(.+)$")
	if apres and MOTS_TAILLE[mot2] then
		return apres, MOTS_TAILLE[mot2]
	end
	return n, 1
end
local cacheVariantes = {} -- [espèce] = { [1] = nom du modèle normal, [2] = Géant, [3] = Titan }

-- ===== Pets rangés par rareté et par avancée des œufs =====
-- Prestige d'un pet : sa rareté compte le plus, puis le numéro de son œuf (un Commun de l'œuf 25 passe
-- devant un Rare de l'œuf 1, mais un Secret passe devant tout). Les modèles sont triés par leur note,
-- et chaque pet reçoit le modèle à la même place dans la liste. Jamais deux fois le même modèle dans un œuf.
local cacheRang, cacheRangCompte = nil, -1
local cacheTours, cacheTourPet = {}, {}
function ModelesPets._tour(nomPet, nomModele)
	if cacheRang and cacheRang[nomPet] == nomModele then
		return cacheTourPet[nomPet] or 0
	end
	return 0
end
function ModelesPets.modeleParRang(dossier, nomPet)
	local compte = 0
	for _, sous in dossier:GetChildren() do
		compte += #sous:GetChildren()
	end
	if not cacheRang or compte ~= cacheRangCompte then
		cacheRangCompte = compte
		cacheRang = {}
		table.clear(cacheTours)
		table.clear(cacheTourPet)
		local Config = require(script.Parent:WaitForChild("Config"))
		-- les modèles, du plus simple au plus impressionnant
		local modeles, vus, especes = {}, {}, {}
		table.clear(cacheVariantes)
		for _, nomDossier in { "Petit", "Moyen", "Grand" } do
			local sous = dossier:FindFirstChild(nomDossier)
			for _, m in sous and sous:GetChildren() or {} do
				if not vus[m.Name] then
					vus[m.Name] = true
					local espece, numero = ModelesPets.variante(m.Name)
					cacheVariantes[espece] = cacheVariantes[espece] or {}
					local deja = cacheVariantes[espece][numero]
					if not deja then
						cacheVariantes[espece][numero] = m.Name
					end
					local note = tonumber(m:GetAttribute("Note")) or 0
					local e = especes[espece]
					if not e then
						e = { nom = m.Name, note = note, numero = numero }
						especes[espece] = e
						table.insert(modeles, e)
					elseif numero < e.numero then
						-- le pet de la liste est toujours la version normale (la plus petite)
						e.nom, e.numero = m.Name, numero
					end
					e.note = math.max(e.note, note)
				end
			end
		end
		-- une espèce dont il manque la version 1 : ses versions sont renumérotées à partir de 1
		for _, variantes in cacheVariantes do
			local nums = {}
			for k in variantes do
				table.insert(nums, k)
			end
			table.sort(nums)
			if nums[1] and nums[1] ~= 1 then
				local copie = {}
				for i, k in nums do
					copie[i] = variantes[k]
				end
				table.clear(variantes)
				for i, v in copie do
					variantes[i] = v
				end
			end
		end
		table.sort(modeles, function(a, b)
			if a.note ~= b.note then
				return a.note < b.note
			end
			return a.nom < b.nom
		end)
		if #modeles == 0 then
			return nil
		end
		-- CHAQUE MODÈLE N'EST UTILISÉ QU'UNE SEULE FOIS (plus de « II », « III ») et seulement sa version normale.
		-- On part de l'œuf basique et on monte : l'œuf 1 reçoit les 7 modèles les plus simples, l'œuf 2 les 7 suivants...
		-- Dans un œuf, le pet le plus rare reçoit le modèle le plus impressionnant de son groupe.
		-- Quand il n'y a plus de modèles, les pets des œufs suivants gardent leur pet fait à la main (en attendant d'autres packs).
		local oeufsTries = {}
		for _, oeuf in Config.OEUFS do
			table.insert(oeufsTries, oeuf)
		end
		table.sort(oeufsTries, function(a, b)
			return a.numero < b.numero
		end)
		local suivant, dernierOeuf = 1, 0
		for _, oeuf in oeufsTries do
			local liste = {}
			for _, p in oeuf.pets do
				table.insert(liste, p)
			end
			table.sort(liste, function(a, b)
				local ra = Config.RARETES[a.rarete] and Config.RARETES[a.rarete].ordre or 1
				local rb = Config.RARETES[b.rarete] and Config.RARETES[b.rarete].ordre or 1
				if ra ~= rb then
					return ra < rb
				end
				return (a.indice or 0) < (b.indice or 0)
			end)
			if suivant + #liste - 1 > #modeles then
				break -- pas assez de modèles pour tout l'œuf : on ne le remplit pas à moitié
			end
			for _, p in liste do
				cacheRang[p.nom] = modeles[suivant].nom
				cacheTourPet[p.nom] = 0
				suivant += 1
			end
			dernierOeuf = oeuf.numero
		end
		if game:GetService("RunService"):IsServer() then
			print(("[Pets] %d modèles (version normale seulement) : œufs 1 à %d en modèles 3D, chacun une seule fois"):format(#modeles, dernierOeuf))
		end
	end
	return cacheRang[nomPet]
end

-- la version du modèle qui va avec la taille du pet : normale, Géant (2,4 et plus) ou Titan (3,8 et plus)
function ModelesPets.versionPourTaille(nomModele, taille)
	local espece = ModelesPets.variante(nomModele)
	local variantes = cacheVariantes[espece]
	if not variantes then
		return nomModele
	end
	-- seulement la version normale (Géant et Titan = la même, en plus gros)
	local voulu = 1
	for k = voulu, 1, -1 do
		if variantes[k] then
			return variantes[k]
		end
	end
	return nomModele
end

local function trouver3D(pet, echelle)
	if not pet then
		return nil
	end
	local dossier = game:GetService("ReplicatedStorage"):FindFirstChild("ModelesPets3D")
	if not dossier then
		return nil
	end
	local base = pet.base or pet.nom
	local cible = ModelesPets.CORRESPONDANCES[base] or base
	local taille = pet.taille or echelle or 1
	local ordre
	if taille >= 2.4 then
		ordre = { "Grand", "Moyen", "Petit" }
	elseif taille >= 1.35 then
		ordre = { "Moyen", "Grand", "Petit" }
	else
		ordre = { "Petit", "Moyen", "Grand" }
	end
	for _, nomDossier in ordre do
		local trouve = chercherDans(dossier:FindFirstChild(nomDossier), cible)
		if trouve then
			return trouve
		end
	end
	local direct = chercherDans(dossier, cible)
	if direct then
		return direct
	end
	-- pas de modèle au même nom : chaque pet du jeu reçoit un modèle de tes packs SELON SON RANG :
	-- les pets basiques des premiers œufs ont les modèles simples, les plus rares et les œufs les plus loin
	-- ont les modèles qui ont le plus l'air rare (note calculée par Modeles3D.server)
	local nomModele = ModelesPets.modeleParRang(dossier, base)
	if not nomModele then
		return nil
	end
	-- toujours la version normale du pet (les versions 2 et 3 du pack ne servent plus)
	nomModele = ModelesPets.versionPourTaille(nomModele, taille)
	for _, nomDossier in ordre do
		local trouve = dossier:FindFirstChild(nomDossier) and dossier[nomDossier]:FindFirstChild(nomModele)
		if trouve then
			return trouve
		end
	end
	return nil
end

-- direction de l'avant d'un modèle (axe le plus proche) : d'après les yeux / le museau / la tête,
-- sinon la pièce principale. nil si on ne sait pas (on le laisse comme il est).
local MOTS_VISAGE = { "eye", "oeil", "yeux", "pupil", "nose", "nez", "mouth", "bouche", "beak", "bec", "snout", "museau", "face", "visage" }
local function directionAvant(visuel)
	local cadre, taille = visuel:GetBoundingBox()
	local centre = cadre.Position
	local seuil = math.max(taille.X, taille.Z) * 0.08
	local function horizontal(v)
		return Vector3.new(v.X, 0, v.Z)
	end
	local somme, n = Vector3.zero, 0
	local tete = nil
	for _, d in visuel:GetDescendants() do
		if d:IsA("BasePart") then
			local nom = string.lower(d.Name)
			for _, mot in MOTS_VISAGE do
				if nom:find(mot, 1, true) then
					somme += d.Position
					n += 1
					break
				end
			end
			if not tete and (nom == "head" or nom == "tete" or nom == "tête") then
				tete = d
			end
		end
	end
	-- un visage dessiné (Decal sur une face d'une pièce) : l'avant est la face où il est collé
	local visage = nil
	for _, d in visuel:GetDescendants() do
		if d:IsA("Decal") and d.Parent and d.Parent:IsA("BasePart") then
			local nom = string.lower(d.Name .. " " .. d.Parent.Name)
			if nom:find("face", 1, true) or nom:find("eye", 1, true) or nom:find("visage", 1, true) or nom:find("head", 1, true) then
				visage = horizontal(d.Parent.CFrame:VectorToWorldSpace(Vector3.FromNormalId(d.Face)))
				break
			end
		end
	end
	-- la plus grosse pièce (souvent le pet tout entier, en une seule pièce)
	local plusGrosse, volume = nil, 0
	for _, d in visuel:GetDescendants() do
		if d:IsA("BasePart") then
			local v = d.Size.X * d.Size.Y * d.Size.Z
			if v > volume then
				plusGrosse, volume = d, v
			end
		end
	end
	local dir = nil
	if visage and visage.Magnitude > 0.5 then
		dir = visage
	elseif n > 0 and horizontal(somme / n - centre).Magnitude > seuil then
		dir = horizontal(somme / n - centre)
	elseif tete and horizontal(tete.Position - centre).Magnitude > seuil then
		dir = horizontal(tete.Position - centre)
	elseif visuel.PrimaryPart then
		dir = horizontal(visuel.PrimaryPart.CFrame.LookVector)
	elseif plusGrosse then
		dir = horizontal(plusGrosse.CFrame.LookVector)
	end
	if not dir or dir.Magnitude < 0.01 then
		return nil
	end
	if math.abs(dir.X) > math.abs(dir.Z) then
		return Vector3.new(math.sign(dir.X), 0, 0)
	end
	return Vector3.new(0, 0, math.sign(dir.Z))
end

-- nom du modèle de ton pack utilisé par ce pet (et combien de fois la liste a déjà été utilisée : 0, 1, 2...)
function ModelesPets.nomModele(pet)
	local source = trouver3D(pet)
	if not source then
		return nil, 0
	end
	-- même modèle pour plusieurs pets : « II », « III »... dans l'ordre de prestige
	local dossier = game:GetService("ReplicatedStorage"):FindFirstChild("ModelesPets3D")
	local tour = 0
	if dossier then
		ModelesPets.modeleParRang(dossier, pet.base or pet.nom)
		tour = ModelesPets._tour(pet.base or pet.nom, source.Name)
	end
	return source.Name, tour
end

local function creer3D(source, echelle)
	local modele = Instance.new("Model")
	modele.Name = "Pet"
	modele:SetAttribute("Modele3D", source.Name)
	modele:SetAttribute("Forme", "modele3D")
	local racine = Instance.new("Part")
	racine.Name = "Corps"
	racine.Size = Vector3.new(0.4, 0.4, 0.4)
	racine.Transparency = 1
	racine.Anchored = true
	racine.CanCollide = false
	racine.CanQuery = false
	racine.CanTouch = false
	racine.CFrame = CFrame.new()
	racine.Parent = modele
	modele.PrimaryPart = racine

	local visuel = source:Clone()
	visuel.Name = "Visuel"
	if visuel:IsA("Model") then
		-- pas d'effets du pack sur le pet (certains sont énormes) : il a ses propres effets de rareté
		for _, d in visuel:GetDescendants() do
			if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Sparkles") then
				d:Destroy()
			end
		end
		local _, taille = visuel:GetBoundingBox()
		if taille.Y > 0.01 then
			visuel:ScaleTo(visuel:GetScale() * (HAUTEUR_3D * echelle) / taille.Y)
		end
		-- on le tourne pour que son avant regarde -Z : il marche toujours tête devant, jamais de côté
		local avant = directionAvant(visuel)
		if avant then
			local angle = math.atan2(-avant.X, -avant.Z)
			visuel:PivotTo(CFrame.Angles(0, -angle, 0) * visuel:GetPivot())
		end
		-- correction à la main pour un modèle précis (Config.TOURNER_PETS["Nom du modèle"] = 90, -90 ou 180)
		local Config = require(script.Parent:WaitForChild("Config"))
		local correction = Config.TOURNER_PETS and Config.TOURNER_PETS[source.Name]
		if correction then
			visuel:PivotTo(CFrame.Angles(0, math.rad(correction), 0) * visuel:GetPivot())
		end
		local cadre, nouvelle = visuel:GetBoundingBox()
		local bas = cadre.Position - Vector3.new(0, nouvelle.Y / 2, 0)
		visuel:PivotTo(CFrame.new(-bas) * visuel:GetPivot())
	end
	for _, d in visuel:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	visuel.Parent = modele
	return modele, racine
end

-- Crée un pet. Le bas des pattes est au point d'origine du modèle.
-- forme : "chat", "lapin", "ours", "renard", "oiseau", "dragon", "esprit"...
-- pet (facultatif) : la fiche du pet (Config.PETS_PAR_NOM) ; elle choisit son motif, sa matière et ses effets de rareté
function ModelesPets.creer(couleur, echelle, forme, pet)
	echelle = echelle or 1
	local source = trouver3D(pet, echelle)
	if source then
		local modele, corps = creer3D(source, echelle)
		ModelesPets._effets(modele, corps, couleur, echelle, pet and ORDRE[pet.rarete] or 1, pet and pet.dore)
		modele:SetAttribute("Echelle", echelle)
		return modele
	end
	forme = FORMES[forme] and forme or "chat"
	local modele = Instance.new("Model")
	modele.Name = "Pet"
	modele:SetAttribute("Forme", forme)
	familleCourante = FAMILLES[forme] or "fourrure"
	local ordre = pet and ORDRE[pet.rarete] or 1
	local hasard = Random.new(graineDe(pet and (pet.base or pet.nom) or forme))
	local grain = GRAINS[hasard:NextInteger(1, #GRAINS)]
	if ordre >= 8 then
		grain = "cristal"
	elseif ordre >= 5 and grain == "peluche" then
		grain = "verni"
	end
	if pet and pet.dore then
		grain = "dore"
	end
	local motif = pet and LISTE_MOTIFS[hasard:NextInteger(1, #LISTE_MOTIFS)] or "aucun"
	if pet and ordre >= 7 and hasard:NextNumber() < 0.6 then
		motif = "etoiles"
	end
	modele:SetAttribute("Grain", grain)
	modele:SetAttribute("Motif", motif)

	for _, piece in CORPS do
		local p = ajouter(modele, piece, couleur, echelle, grain)
		if piece[1] == "Corps" then
			modele.PrimaryPart = p
		end
	end
	if not SANS_MUSEAU[forme] then
		for _, piece in MUSEAU do
			ajouter(modele, piece, couleur, echelle, grain)
		end
	end
	for _, piece in FORMES[forme] do
		ajouter(modele, piece, couleur, echelle, grain)
	end
	local motifs = {}
	MOTIFS[motif](motifs, hasard)
	for _, piece in motifs do
		ajouter(modele, piece, couleur, echelle, grain)
	end

	-- effets selon la rareté
	if ordre >= 5 then
		-- gemme brillante sur le front
		local position, orientation = surBoule(CENTRE_TETE, DEMI_TETE, Vector3.new(0, 0.85, -0.6))
		ajouter(modele, { "Gemme", Vector3.new(0.42, 0.52, 0.26), position, orientation, "neon" }, couleur, echelle, grain)
	end
	if ordre >= 7 then
		-- petites orbes qui tournent autour du pet
		for i = 1, 5 do
			local angle = (i / 5) * math.pi * 2
			ajouter(modele, { "Orbe" .. i, Vector3.new(0.38, 0.38, 0.38), Vector3.new(math.cos(angle) * 2.2, 2.6 + math.sin(angle * 2) * 0.25, 0.1 + math.sin(angle) * 2.2), nil, "neon" }, couleur, echelle, grain)
		end
	end
	ModelesPets._effets(modele, modele.PrimaryPart, couleur, echelle, ordre, pet and pet.dore)
	-- pivot au sol, sous les pattes (sinon le pet s'enfonce à moitié dans ce qu'il touche)
	local corps = modele.PrimaryPart
	corps.PivotOffset = corps.CFrame:Inverse()
	modele:SetAttribute("Echelle", echelle)
	return modele
end

-- l'aura du pack qui va avec la rareté d'un pet (toujours la même pour un même pet)
local NOMS_ORDRE = { "Commun", "Peu commun", "Rare", "Épique", "Légendaire", "Mythique", "Divin", "Céleste", "Secret" }
local ORDRE_NOM = {}
for i, nom in NOMS_ORDRE do
	ORDRE_NOM[nom] = i
end
function ModelesPets._auraPack(ordre, nomPet)
	local meilleures, meilleurOrdre = {}, 0
	for _, unite in AurasPack.liste() do
		local o = ORDRE_NOM[unite:GetAttribute("Rarete") or ""]
		if o and o <= ordre and o >= 4 then
			if o > meilleurOrdre then
				meilleures, meilleurOrdre = { unite }, o
			elseif o == meilleurOrdre then
				table.insert(meilleures, unite)
			end
		end
	end
	if #meilleures == 0 then
		return nil
	end
	local h = 0
	for k = 1, #nomPet do
		h = (h * 31 + string.byte(nomPet, k)) % 100003
	end
	return meilleures[h % #meilleures + 1]
end

-- Les effets des packs sont faits pour des personnages (5 studs) : sur un pet ils étaient trop gros et trop lumineux.
-- On les ramène à la taille du pet : particules au plus ~1/5 de sa hauteur, peu nombreuses, lueur douce.
function ModelesPets._adoucir(racine, echelle)
	local maxTaille = 0.85 * echelle
	local liste = racine:GetDescendants()
	if racine:IsA("ParticleEmitter") or racine:IsA("Light") then
		table.insert(liste, racine)
	end
	for _, d in liste do
		if d:IsA("ParticleEmitter") then
			local plusGrand = 0
			for _, k in d.Size.Keypoints do
				plusGrand = math.max(plusGrand, k.Value + k.Envelope)
			end
			if plusGrand > maxTaille then
				local f = maxTaille / plusGrand
				local points = {}
				for _, k in d.Size.Keypoints do
					table.insert(points, NumberSequenceKeypoint.new(k.Time, k.Value * f, k.Envelope * f))
				end
				d.Size = NumberSequence.new(points)
			end
			local transparences = {}
			for _, k in d.Transparency.Keypoints do
				table.insert(transparences, NumberSequenceKeypoint.new(k.Time, math.max(k.Value, 0.35), math.min(k.Envelope, 1 - math.max(k.Value, 0.35))))
			end
			d.Transparency = NumberSequence.new(transparences)
			d.Brightness = math.min(d.Brightness, 0.8)
			d.LightEmission = math.min(d.LightEmission, 0.3)
			d.Rate = math.min(d.Rate, 6)
			local vitesse = 2.5 * echelle
			d.Speed = NumberRange.new(math.min(d.Speed.Min, vitesse), math.min(d.Speed.Max, vitesse))
			d.Lifetime = NumberRange.new(math.min(d.Lifetime.Min, 1.5), math.min(d.Lifetime.Max, 1.8))
		elseif d:IsA("Light") then
			d.Brightness = math.min(d.Brightness, 0.45)
			d.Range = math.min(d.Range, 5 * echelle)
		elseif d:IsA("Beam") then
			d.Width0 = math.min(d.Width0, echelle)
			d.Width1 = math.min(d.Width1, echelle)
			d.Brightness = math.min(d.Brightness, 1)
			d.LightEmission = math.min(d.LightEmission, 0.3)
		elseif d:IsA("Trail") then
			d.WidthScale = NumberSequence.new(math.min(d.WidthScale.Keypoints[1].Value, 0.6))
			d.Brightness = math.min(d.Brightness, 1)
			d.LightEmission = math.min(d.LightEmission, 0.3)
		elseif d:IsA("Fire") then
			d.Size = math.min(d.Size, 1.5 * echelle)
			d.Heat = math.min(d.Heat, 3)
		elseif d:IsA("Sparkles") then
			d.Enabled = false
		end
	end
end

-- étincelles et lumière selon la rareté (pets faits à la main et modèles 3D)
function ModelesPets._effets(modele, corps, couleur, echelle, ordre, dore)
	if ordre >= 3 or dore then
		local etincelles = Effets.etincelles()
		if not etincelles then
			etincelles = Instance.new("ParticleEmitter")
			etincelles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			etincelles.LightEmission = 1
			etincelles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.35 * echelle), NumberSequenceKeypoint.new(1, 0) })
			etincelles.Lifetime = NumberRange.new(0.8, 1.4)
			etincelles.Speed = NumberRange.new(0.5, 1.5)
			etincelles.SpreadAngle = Vector2.new(180, 180)
		end
		etincelles.Name = "Etincelles"
		etincelles.Color = ColorSequence.new(dore and Color3.fromRGB(255, 235, 150) or couleur:Lerp(Color3.new(1, 1, 1), 0.4))
		etincelles.Rate = dore and 3 or (0.6 + (ordre - 3) * 0.6)
		ModelesPets._adoucir(etincelles, echelle * 0.5)
		etincelles.Rate = dore and 3 or (0.6 + (ordre - 3) * 0.6)
		etincelles.Parent = corps
	end
	-- pets Légendaire et plus rares : une aura de TON pack, de la même rareté que le pet (voir AurasPack),
	-- dans une pièce invisible au milieu du corps ; elle bouge avec le pet comme toutes ses autres pièces.
	-- Sans pack d'auras, les pets Divin et plus gardent l'aura de lumière (pack « Light »).
	local unite = ordre >= 5 and ModelesPets._auraPack(ordre, modele.Name) or nil
	if unite then
		local aura = Instance.new("Part")
		aura.Name = "Aura"
		aura.Transparency = 1
		aura.Anchored = true
		aura.CanCollide = false
		aura.CanQuery = false
		aura.CanTouch = false
		aura.Massless = true
		aura.Size = Vector3.new(2.6, 2.6, 2.6) * echelle
		aura.CFrame = corps.CFrame * CFrame.new(0, (modele:GetAttribute("Modele3D") and 2.2 or 0.4) * echelle, 0)
		AurasPack.surPiece(unite, aura, echelle, ordre >= 7 and 0.5 or 0.35)
		ModelesPets._adoucir(aura, echelle)
		aura.Parent = modele
	elseif ordre >= 7 then
		local liste = Effets.aura()
		if #liste > 0 then
			local aura = Instance.new("Part")
			aura.Name = "Aura"
			aura.Transparency = 1
			aura.Anchored = true
			aura.CanCollide = false
			aura.CanQuery = false
			aura.CanTouch = false
			aura.Massless = true
			aura.Size = Vector3.new(2.6, 2.6, 2.6) * echelle
			aura.CFrame = corps.CFrame * CFrame.new(0, (modele:GetAttribute("Modele3D") and 2.2 or 0.4) * echelle, 0)
			for _, e in liste do
				if e:IsA("ParticleEmitter") then
					e.Color = ColorSequence.new(dore and Color3.fromRGB(255, 220, 120) or couleur:Lerp(Color3.new(1, 1, 1), 0.25))
				end
				e.Parent = aura
			end
			ModelesPets._adoucir(aura, echelle)
			aura.Parent = modele
		end
	end
	if ordre >= 6 then
		local lumiere = Instance.new("PointLight")
		lumiere.Color = couleur
		lumiere.Range = 5 * echelle
		lumiere.Brightness = 0.35
		lumiere.Shadows = false
		lumiere.Parent = corps
	end
end

-- ===== Animation : marche, fouille et repos =====
-- Chaque pièce appartient à un groupe (patte avant gauche, queue, tête...) qui bouge à sa façon.
local repos = setmetatable({}, { __mode = "k" }) -- [modele] = positions de repos des pièces

local TETE = {
	Tete = true, Museau = true, Nez = true, RefletNez = true, Bec = true, Masque = true, Disque = true, Moustache = true, Dents = true,
	Sourcil = true, Bouche = true, GrosNez = true, Chapeau = true, Corne = true, Halo = true, Lumiere = true, Antenne = true,
	Gemme = true,
}
local function groupeDe(p, local_, e)
	local nom = p.Name
	local x = local_.Position.X
	local cote = x < 0 and "G" or "D"
	if nom:match("^PatteAv") or nom:match("^Doigt") or nom:match("^Griffe") then
		return "avant" .. cote
	elseif nom:match("^PatteAr") or nom:match("^GrossePatte") or nom:match("^Pied") then
		return "arriere" .. cote
	elseif nom:match("^Queue") or nom:match("^BoutQueue") or nom:match("^Pompon") or nom:match("^Plumes") or nom:match("^PlumeQueue") then
		return "queue"
	elseif nom:match("^Aile") or nom:match("^BoutAile") or nom:match("^Os") or nom:match("^Nageoire") then
		return "aile" .. cote
	elseif nom:match("^Orbe") then
		return "orbite"
	elseif nom:match("Oreille") then
		return "oreille" .. cote
	elseif nom:match("^Oeil") or nom:match("^Iris") or nom:match("Reflet[GD]$") then
		return "tete"
	elseif nom:match("^MotifTete") then
		return "tete"
	elseif nom:match("^Motif") then
		return "corps"
	end
	local racine = nom:gsub("[GD]$", ""):gsub("%d+$", "")
	if TETE[racine] or racine:match("^Oeil") or racine:match("^Iris") or racine:match("Reflet") or racine:match("^Joue")
		or racine:match("^Aigrette") or racine:match("^Crete") or racine:match("^Bois") or racine:match("^Branche")
		or racine:match("^Criniere") or racine:match("^Bosse") or racine:match("^Bajoue") or racine:match("^Plumet") or racine:match("^AnneauCorne")
		or racine:match("^Croc") or racine:match("^Meche") then
		return "tete"
	end
	-- ce qui est haut et devant appartient à la tête
	if local_.Position.Y > (2.5 + LEVEE) * e and local_.Position.Z < -0.3 * e and not racine:match("^Crin") then
		return "tete"
	end
	return "corps"
end

local function preparer(modele)
	local e = modele:GetAttribute("Echelle") or 1
	local pivot = modele:GetPivot()
	local infos = { e = e, pieces = {}, decalages = {}, groupes = {}, hanches = {}, pivots = {}, yeux = {}, pupilles = {} }
	for _, p in modele:GetChildren() do
		if p:IsA("BasePart") then
			local local_ = pivot:ToObjectSpace(p.CFrame)
			table.insert(infos.pieces, p)
			table.insert(infos.decalages, local_)
			local groupe = groupeDe(p, local_, e)
			table.insert(infos.groupes, groupe)
			-- point d'attache de chaque patte (le haut de la patte)
			-- (on garde la pièce la plus haute : la cuisse, pas le pied ni les doigts)
			if p.Name:match("^PatteAv") or p.Name:match("^PatteAr") or p.Name:match("^GrossePatte") then
				local hanche = local_.Position + Vector3.new(0, p.Size.Y * 0.4, 0)
				local actuelle = infos.hanches[groupe]
				if not actuelle or hanche.Y > actuelle.Position.Y then
					infos.hanches[groupe] = CFrame.new(hanche)
				end
			end
			-- les oreilles pivotent autour de leur base
			if groupe:match("^oreille") then
				infos.pivots[#infos.pieces] = CFrame.new(local_.Position - local_.UpVector * p.Size.Y * 0.45)
			end
			-- yeux (pour cligner)
			if p.Name == "OeilG" or p.Name == "OeilD" then
				table.insert(infos.yeux, { p, p.Size })
			elseif p.Name:match("^Iris") or p.Name:match("^Reflet[GD]$") or p.Name:match("^PetitReflet") then
				table.insert(infos.pupilles, p)
			end
		end
	end
	for _, nom in { "avantG", "avantD", "arriereG", "arriereD" } do
		infos.hanches[nom] = infos.hanches[nom] or CFrame.new((nom:match("G$") and -0.75 or 0.75) * e, 0.9 * e, (nom:match("^avant") and -0.75 or 1.05) * e)
	end
	infos.cou = CFrame.new(0, (2.3 + LEVEE) * e, -0.6 * e)
	infos.baseQueue = CFrame.new(0, (1.6 + LEVEE) * e, 1.5 * e)
	infos.epaules = { aileG = CFrame.new(-1.1 * e, (2.1 + LEVEE) * e, 0.2 * e), aileD = CFrame.new(1.1 * e, (2.1 + LEVEE) * e, 0.2 * e) }
	infos.avant = CFrame.new(0, 0, -1 * e)
	infos.centre = CFrame.new(0, (1.4 + LEVEE) * e, 0.2 * e)
	infos.axeOrbite = CFrame.new(0, 0, 0.1 * e)
	-- chaque pet cligne des yeux à son rythme (jamais à t = 0 : les portraits ont les yeux ouverts)
	infos.rythme = 3.2 + math.random() * 1.6
	infos.decalageCligne = 0.5 + math.random() * 2.4
	infos.cligne = false
	repos[modele] = infos
	return infos
end

local function tourner(point, rotation)
	return point * rotation * point:Inverse()
end

local function cligner(infos, ferme)
	if infos.cligne == ferme then
		return
	end
	infos.cligne = ferme
	for _, oeil in infos.yeux do
		local taille = oeil[2]
		oeil[1].Size = ferme and Vector3.new(taille.X * 1.1, taille.Y * 0.14, taille.Z) or taille
	end
	for _, p in infos.pupilles do
		p.Transparency = ferme and 1 or 0
	end
end

-- Place le pet à « base » et l'anime.
-- t : le temps ; marche : 0 (arrêté) à 1 (marche) ; creuse : 0 à 1 (le pet gratte le sol)
-- La marche suit un vrai pas « en diagonale » : patte avant gauche avec arrière droite, puis l'inverse.
-- La patte qui avance se lève, le corps se balance et rebondit à chaque pas, la tête compense.
local function preparer3D(modele)
	local pivot = modele:GetPivot()
	local infos = { e = modele:GetAttribute("Echelle") or 1, pieces = {}, decalages = {}, modele3D = true }
	for _, p in modele:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(infos.pieces, p)
			table.insert(infos.decalages, pivot:ToObjectSpace(p.CFrame))
		end
	end
	repos[modele] = infos
	return infos
end

-- modèle 3D d'un pack : petits bonds en marchant, se penche pour creuser, respire au repos
local function animer3D(infos, base, t, marche, creuse)
	local e = infos.e
	local pas = t * 8.5
	local bond = math.abs(math.sin(pas)) * 0.45 * e * marche
	local respire = math.sin(t * 2.2) * 0.04 * e * (1 - marche)
	local roulis = math.sin(pas) * 0.09 * marche + math.sin(t * 1.1) * 0.02 * (1 - marche)
	local tangage = -math.cos(pas * 2) * 0.05 * marche - 0.3 * creuse + math.sin(t * 22) * 0.05 * creuse
	local racine = base * CFrame.new(0, bond + respire, 0) * CFrame.Angles(tangage, math.sin(t * 0.7) * 0.08 * (1 - marche), roulis)
	local cframes = table.create(#infos.pieces)
	for i, decalage in infos.decalages do
		cframes[i] = racine * decalage
	end
	workspace:BulkMoveTo(infos.pieces, cframes, Enum.BulkMoveMode.FireCFrameChanged)
end

function ModelesPets.animer(modele, base, t, marche, creuse)
	if modele:GetAttribute("Modele3D") then
		animer3D(repos[modele] or preparer3D(modele), base, t, marche or 0, creuse or 0)
		return
	end
	local infos = repos[modele] or preparer(modele)
	local e = infos.e
	marche = marche or 0
	creuse = creuse or 0
	local pas = t * 8.5
	local s, c = math.sin(pas), math.cos(pas)
	local amplitude = 0.62 * marche
	-- deux petits rebonds par cycle (un à chaque pas)
	local rebond = (1 - math.abs(c)) * 0.16 * e * marche
	local respire = math.sin(t * 2.2) * 0.025 * e * (1 - marche)
	local roulis = s * 0.07 * marche
	local lacet = s * 0.05 * marche
	-- en creusant, le pet se penche vers l'avant et gratte vite avec les pattes avant
	local penche = -0.32 * creuse - 0.05 * marche
	local gratte = math.sin(t * 24) * 0.9 * creuse
	local racine = base * CFrame.new(0, rebond + respire, 0) * tourner(infos.avant, CFrame.Angles(penche, 0, 0))
		* tourner(infos.centre, CFrame.Angles(0, lacet, roulis))
	-- angle de chaque patte et hauteur quand elle avance (la patte en appui reste au sol)
	local leve = 0.3 * e * marche
	local pattes = {
		avantG = { s * amplitude + gratte, math.max(0, c) * leve },
		arriereD = { s * amplitude, math.max(0, c) * leve },
		avantD = { -s * amplitude - gratte, math.max(0, -c) * leve },
		arriereG = { -s * amplitude, math.max(0, -c) * leve },
	}
	local vitesseQueue = marche > 0.1 and 11 or 4
	local queue = CFrame.Angles(math.sin(t * vitesseQueue * 0.5) * 0.12 * marche - 0.1 * marche, math.sin(t * vitesseQueue) * (0.25 + 0.25 * marche), 0)
	-- la tête compense le balancement du corps (elle reste presque droite) et regarde autour au repos
	local tete = CFrame.Angles(
		math.sin(pas * 2) * 0.05 * marche - 0.18 * creuse + math.sin(t * 1.3) * 0.03 * (1 - marche),
		-lacet * 0.8 + math.sin(t * 0.7) * 0.14 * (1 - marche),
		-roulis * 0.7 + math.sin(t * 0.5) * 0.04 * (1 - marche)
	)
	local cadreTete = racine * tourner(infos.cou, tete)
	local flop = math.sin(pas * 2 + 0.8) * 0.16 * marche + math.sin(t * 1.7) * 0.05 * (1 - marche)
	local battement = math.sin(t * 16) * 0.45 * marche + math.sin(t * 3) * 0.06
	local orbite = CFrame.Angles(0, t * 1.4, 0)
	local cframes = table.create(#infos.pieces)
	for i, decalage in infos.decalages do
		local groupe = infos.groupes[i]
		local patte = pattes[groupe]
		local cf
		if patte then
			cf = racine * CFrame.new(0, patte[2], 0) * tourner(infos.hanches[groupe], CFrame.Angles(patte[1], 0, 0)) * decalage
		elseif groupe == "tete" then
			cf = cadreTete * decalage
		elseif groupe == "oreilleG" then
			cf = cadreTete * tourner(infos.pivots[i], CFrame.Angles(0, 0, flop)) * decalage
		elseif groupe == "oreilleD" then
			cf = cadreTete * tourner(infos.pivots[i], CFrame.Angles(0, 0, -flop)) * decalage
		elseif groupe == "queue" then
			cf = racine * tourner(infos.baseQueue, queue) * decalage
		elseif groupe == "aileG" then
			cf = racine * tourner(infos.epaules.aileG, CFrame.Angles(0, 0, battement)) * decalage
		elseif groupe == "aileD" then
			cf = racine * tourner(infos.epaules.aileD, CFrame.Angles(0, 0, -battement)) * decalage
		elseif groupe == "orbite" then
			cf = base * tourner(infos.axeOrbite, orbite) * CFrame.new(0, math.sin(t * 2 + i) * 0.15 * e, 0) * decalage
		else
			cf = racine * decalage
		end
		cframes[i] = cf
	end
	workspace:BulkMoveTo(infos.pieces, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	-- clignement des yeux : un court instant toutes les quelques secondes
	if #infos.yeux > 0 then
		cligner(infos, t > 0 and ((t + infos.decalageCligne) % infos.rythme) < 0.12)
	end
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
