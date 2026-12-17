-- Modèles 3D des reliques que les pets déterrent (vase, crâne, coffre, couronne...).
-- Utilisé sur les présentoirs des bases (serveur) et dans les portraits de la fenêtre des reliques (joueur).
local Config = require(script.Parent:WaitForChild("Config"))
local Effets = require(script.Parent:WaitForChild("Effets"))

local ModelesReliques = {}

local function piece(modele, nom, taille, cf, couleur, matiere, forme)
	local p = Instance.new("Part")
	p.Name = nom
	p.Size = taille
	p.CFrame = cf
	p.Color = couleur
	p.Material = matiere or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if forme == "boule" then
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	elseif forme == "cylindre" then
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(taille.Y, taille.X, taille.Z)
		p.CFrame = cf * CFrame.Angles(0, 0, math.rad(90))
	elseif forme == "coin" then
		p.Shape = Enum.PartType.Wedge
	end
	p.Parent = modele
	return p
end

local function clair(c, k)
	return c:Lerp(Color3.new(1, 1, 1), k or 0.35)
end
local function fonce(c, k)
	return c:Lerp(Color3.new(0, 0, 0), k or 0.3)
end

-- chaque forme est construite autour de (0, 0, 0) = le bas de l'objet, haute d'environ 3 studs
local FORMES = {}

FORMES.vase = function(m, c, mat)
	piece(m, "Pied", Vector3.new(1.4, 0.3, 1.4), CFrame.new(0, 0.15, 0), fonce(c), mat, "cylindre")
	piece(m, "Panse", Vector3.new(2.2, 2, 2.2), CFrame.new(0, 1.2, 0), c, mat, "boule")
	piece(m, "Bande", Vector3.new(2.25, 0.3, 2.25), CFrame.new(0, 1.3, 0), Color3.fromRGB(40, 30, 30), mat, "cylindre")
	piece(m, "Col", Vector3.new(0.9, 0.9, 0.9), CFrame.new(0, 2.4, 0), c, mat, "cylindre")
	piece(m, "Levre", Vector3.new(1.3, 0.25, 1.3), CFrame.new(0, 2.9, 0), clair(c), mat, "cylindre")
	for _, x in { -1, 1 } do
		piece(m, "Anse", Vector3.new(0.25, 1.1, 0.5), CFrame.new(x * 0.75, 2.2, 0) * CFrame.Angles(0, 0, math.rad(-x * 25)), fonce(c), mat)
	end
end

FORMES.crane = function(m, c, mat)
	piece(m, "Crane", Vector3.new(2.2, 2, 2.4), CFrame.new(0, 1.5, 0.2), c, mat, "boule")
	piece(m, "Machoire", Vector3.new(1.5, 0.8, 1.2), CFrame.new(0, 0.5, -0.6), fonce(c, 0.1), mat, "boule")
	for _, x in { -0.45, 0.45 } do
		piece(m, "Orbite", Vector3.new(0.6, 0.65, 0.3), CFrame.new(x, 1.5, -0.95), Color3.fromRGB(30, 25, 25), Enum.Material.SmoothPlastic, "boule")
	end
	piece(m, "Nez", Vector3.new(0.3, 0.35, 0.2), CFrame.new(0, 1.05, -1.05), Color3.fromRGB(30, 25, 25), Enum.Material.SmoothPlastic, "boule")
	for k = -2, 2 do
		piece(m, "Dent", Vector3.new(0.18, 0.25, 0.15), CFrame.new(k * 0.2, 0.75, -1.05), Color3.new(1, 1, 1), mat)
	end
end

FORMES.coffre = function(m, c, mat)
	piece(m, "Caisse", Vector3.new(2.6, 1.5, 1.7), CFrame.new(0, 0.75, 0), c, Enum.Material.WoodPlanks)
	piece(m, "Couvercle", Vector3.new(1.7, 2.6, 1.7), CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0, math.rad(90)), clair(c, 0.1), Enum.Material.WoodPlanks, "cylindre")
	for _, x in { -1, 0, 1 } do
		piece(m, "Cerclage", Vector3.new(0.18, 1.55, 1.75), CFrame.new(x * 1.05, 0.75, 0), Color3.fromRGB(255, 200, 60), Enum.Material.Metal)
	end
	piece(m, "Serrure", Vector3.new(0.5, 0.6, 0.15), CFrame.new(0, 1.3, -0.9), Color3.fromRGB(255, 210, 70), Enum.Material.Metal)
	piece(m, "Or", Vector3.new(2, 0.4, 1.2), CFrame.new(0, 1.85, 0), Color3.fromRGB(255, 215, 70), Enum.Material.Neon, "boule")
end

FORMES.couronne = function(m, c, mat)
	piece(m, "Anneau", Vector3.new(2.4, 0.9, 2.4), CFrame.new(0, 0.45, 0), c, mat, "cylindre")
	piece(m, "Velours", Vector3.new(2, 1, 2), CFrame.new(0, 0.9, 0), Color3.fromRGB(180, 30, 60), Enum.Material.Fabric, "boule")
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		piece(m, "Pointe", Vector3.new(0.45, 1.2, 0.3), CFrame.new(math.cos(a) * 1.05, 1.3, math.sin(a) * 1.05) * CFrame.Angles(0, -a + math.pi / 2, 0), c, mat)
		piece(m, "Perle", Vector3.new(0.35, 0.35, 0.35), CFrame.new(math.cos(a) * 1.05, 2, math.sin(a) * 1.05), Color3.new(1, 1, 1), mat, "boule")
		local gemme = ({ Color3.fromRGB(240, 50, 80), Color3.fromRGB(60, 140, 255), Color3.fromRGB(60, 220, 120) })[k % 3 + 1]
		piece(m, "Gemme", Vector3.new(0.35, 0.35, 0.2), CFrame.new(math.cos(a) * 1.22, 0.45, math.sin(a) * 1.22) * CFrame.Angles(0, -a + math.pi / 2, 0), gemme, Enum.Material.Neon, "boule")
	end
end

FORMES.meteorite = function(m, c, mat)
	piece(m, "Roche", Vector3.new(2.4, 2, 2.2), CFrame.new(0, 1, 0) * CFrame.Angles(0.3, 0.5, 0.2), c, Enum.Material.Basalt, "boule")
	piece(m, "Bosse", Vector3.new(1.3, 1.2, 1.3), CFrame.new(0.7, 1.6, 0.3), fonce(c), Enum.Material.Basalt, "boule")
	piece(m, "Bosse", Vector3.new(1.1, 1, 1.1), CFrame.new(-0.8, 0.8, -0.4), fonce(c), Enum.Material.Basalt, "boule")
	for k = 1, 4 do
		local a = k * 1.7
		piece(m, "Veine", Vector3.new(0.12, 0.9, 0.12), CFrame.new(math.cos(a) * 0.95, 1 + math.sin(k) * 0.4, math.sin(a) * 0.95) * CFrame.Angles(0.4 * k, a, 0.6),
			Color3.fromRGB(120, 220, 255), Enum.Material.Neon)
	end
end

FORMES.statuette = function(m, c, mat)
	piece(m, "Socle", Vector3.new(1.6, 0.4, 1.6), CFrame.new(0, 0.2, 0), fonce(c), mat)
	piece(m, "Corps", Vector3.new(1.1, 1.5, 0.9), CFrame.new(0, 1.1, 0), c, mat, "boule")
	piece(m, "Tete", Vector3.new(1, 1, 1), CFrame.new(0, 2.15, 0), c, mat, "boule")
	for _, x in { -0.32, 0.32 } do
		piece(m, "Oreille", Vector3.new(0.35, 0.6, 0.2), CFrame.new(x, 2.7, 0) * CFrame.Angles(0, 0, math.rad(-x * 50)), c, mat, "boule")
		piece(m, "Oeil", Vector3.new(0.2, 0.22, 0.1), CFrame.new(x * 0.6, 2.2, -0.48), Color3.fromRGB(255, 220, 90), Enum.Material.Neon, "boule")
	end
end

FORMES.trophee = function(m, c, mat)
	piece(m, "Socle", Vector3.new(1.6, 0.5, 1.6), CFrame.new(0, 0.25, 0), Color3.fromRGB(60, 40, 30), Enum.Material.Wood)
	piece(m, "Tige", Vector3.new(0.4, 0.9, 0.4), CFrame.new(0, 0.9, 0), c, mat, "cylindre")
	piece(m, "Coupe", Vector3.new(1.8, 1.6, 1.8), CFrame.new(0, 2, 0), c, mat, "boule")
	piece(m, "Bord", Vector3.new(1.7, 0.2, 1.7), CFrame.new(0, 2.6, 0), clair(c), mat, "cylindre")
	for _, x in { -1, 1 } do
		piece(m, "Anse", Vector3.new(0.6, 0.9, 0.25), CFrame.new(x * 1.05, 2.1, 0), c, mat, "boule")
	end
	piece(m, "Etoile", Vector3.new(0.5, 0.5, 0.15), CFrame.new(0, 2, -0.9) * CFrame.Angles(0, 0, math.rad(45)), Color3.new(1, 1, 1), Enum.Material.Neon)
end

FORMES.lanterne = function(m, c, mat)
	piece(m, "Base", Vector3.new(1.4, 0.3, 1.4), CFrame.new(0, 0.15, 0), Color3.fromRGB(50, 45, 50), Enum.Material.Metal)
	local verre = piece(m, "Verre", Vector3.new(1.1, 1.6, 1.1), CFrame.new(0, 1.1, 0), Color3.fromRGB(255, 230, 160), Enum.Material.Glass)
	verre.Transparency = 0.35
	piece(m, "Flamme", Vector3.new(0.5, 0.8, 0.5), CFrame.new(0, 1.05, 0), c, Enum.Material.Neon, "boule")
	for _, x in { -0.6, 0.6 } do
		for _, z in { -0.6, 0.6 } do
			piece(m, "Montant", Vector3.new(0.15, 1.7, 0.15), CFrame.new(x, 1.1, z), Color3.fromRGB(50, 45, 50), Enum.Material.Metal)
		end
	end
	piece(m, "Toit", Vector3.new(1.5, 0.6, 1.5), CFrame.new(0, 2.2, 0), Color3.fromRGB(50, 45, 50), Enum.Material.Metal, "boule")
	piece(m, "Anneau", Vector3.new(0.5, 0.5, 0.12), CFrame.new(0, 2.65, 0), Color3.fromRGB(50, 45, 50), Enum.Material.Metal, "boule")
end

FORMES.cristal = function(m, c, mat)
	piece(m, "Roche", Vector3.new(2, 0.7, 1.8), CFrame.new(0, 0.35, 0), Color3.fromRGB(90, 85, 95), Enum.Material.Slate, "boule")
	local angles = { { 0, 0, 2.8 }, { 25, 0.5, 2 }, { -25, -0.5, 1.8 }, { 10, 0.2, 1.4 } }
	for k, a in angles do
		piece(m, "Pointe", Vector3.new(0.6, a[3], 0.6), CFrame.new(a[2], 0.4 + a[3] / 2 - 0.2, (k - 2) * 0.2) * CFrame.Angles(0, math.rad(45), math.rad(a[1])),
			k == 1 and clair(c, 0.2) or c, Enum.Material.Neon)
	end
end

FORMES.bouteille = function(m, c, mat)
	local verre = piece(m, "Bouteille", Vector3.new(1.1, 2.2, 1.1), CFrame.new(0, 1.1, 0), c, Enum.Material.Glass, "cylindre")
	verre.Transparency = 0.3
	piece(m, "Epaule", Vector3.new(1.1, 0.8, 1.1), CFrame.new(0, 2.2, 0), c, Enum.Material.Glass, "boule").Transparency = 0.3
	piece(m, "Goulot", Vector3.new(0.45, 0.8, 0.45), CFrame.new(0, 2.7, 0), c, Enum.Material.Glass, "cylindre").Transparency = 0.3
	piece(m, "Bouchon", Vector3.new(0.5, 0.35, 0.5), CFrame.new(0, 3.15, 0), Color3.fromRGB(160, 110, 60), Enum.Material.Wood, "cylindre")
	piece(m, "Message", Vector3.new(0.5, 1.4, 0.5), CFrame.new(0, 1.1, 0), Color3.fromRGB(245, 230, 190), Enum.Material.Fabric, "cylindre")
end

FORMES.masque = function(m, c, mat)
	piece(m, "Support", Vector3.new(0.3, 1, 0.3), CFrame.new(0, 0.5, 0.3), Color3.fromRGB(70, 50, 35), Enum.Material.Wood)
	piece(m, "Visage", Vector3.new(2, 2.6, 0.6), CFrame.new(0, 1.9, 0), c, mat, "boule")
	for _, x in { -0.45, 0.45 } do
		piece(m, "Oeil", Vector3.new(0.5, 0.35, 0.2), CFrame.new(x, 2.2, -0.25), Color3.fromRGB(30, 20, 20), Enum.Material.SmoothPlastic, "boule")
		piece(m, "Trait", Vector3.new(0.15, 0.6, 0.1), CFrame.new(x * 1.4, 1.7, -0.22), Color3.fromRGB(200, 40, 40), mat)
	end
	piece(m, "Bouche", Vector3.new(0.7, 0.25, 0.2), CFrame.new(0, 1.3, -0.25), Color3.fromRGB(30, 20, 20), Enum.Material.SmoothPlastic, "boule")
	for k = -2, 2 do
		piece(m, "Plume", Vector3.new(0.25, 1.2, 0.1), CFrame.new(k * 0.35, 3.3, 0.1) * CFrame.Angles(0, 0, math.rad(-k * 14)),
			({ Color3.fromRGB(230, 60, 60), Color3.fromRGB(60, 160, 230), Color3.fromRGB(250, 200, 60) })[(k % 3) + 1], Enum.Material.Fabric)
	end
end

FORMES.oeufdino = function(m, c, mat)
	piece(m, "Nid", Vector3.new(2.2, 0.6, 2.2), CFrame.new(0, 0.3, 0), Color3.fromRGB(150, 110, 60), Enum.Material.Grass, "boule")
	piece(m, "Oeuf", Vector3.new(1.6, 2.4, 1.6), CFrame.new(0, 1.6, 0), c, mat, "boule")
	for k = 1, 6 do
		local a = k * 1.1
		piece(m, "Tache", Vector3.new(0.4, 0.35, 0.15), CFrame.new(math.cos(a) * 0.75, 1.2 + (k % 3) * 0.45, math.sin(a) * 0.75) * CFrame.Angles(0, -a + math.pi / 2, 0),
			fonce(c, 0.4), mat, "boule")
	end
	piece(m, "Fissure", Vector3.new(0.08, 0.6, 0.08), CFrame.new(0.3, 2.2, -0.75) * CFrame.Angles(0, 0, 0.5), Color3.fromRGB(255, 240, 150), Enum.Material.Neon)
end

FORMES.pierre = function(m, c, mat)
	piece(m, "Pierre", Vector3.new(2.2, 1.6, 1.9), CFrame.new(0, 0.8, 0) * CFrame.Angles(0.2, 0.6, 0.1), c, mat == Enum.Material.SmoothPlastic and Enum.Material.Slate or mat, "boule")
	piece(m, "Bosse", Vector3.new(1.2, 1, 1.1), CFrame.new(0.5, 1.2, 0.3), clair(c, 0.15), mat == Enum.Material.SmoothPlastic and Enum.Material.Slate or mat, "boule")
	piece(m, "Reflet", Vector3.new(0.4, 0.25, 0.2), CFrame.new(-0.4, 1.4, -0.75), clair(c, 0.6), Enum.Material.SmoothPlastic, "boule")
end

FORMES.piece = function(m, c, mat)
	piece(m, "Support", Vector3.new(0.3, 0.8, 0.3), CFrame.new(0, 0.4, 0.3), Color3.fromRGB(80, 60, 40), Enum.Material.Wood)
	local metal = mat == Enum.Material.SmoothPlastic and Enum.Material.Metal or mat
	piece(m, "Disque", Vector3.new(2.2, 0.3, 2.2), CFrame.new(0, 1.5, 0) * CFrame.Angles(math.rad(90), 0, 0), c, metal, "cylindre")
	piece(m, "Bord", Vector3.new(1.7, 0.34, 1.7), CFrame.new(0, 1.5, 0) * CFrame.Angles(math.rad(90), 0, 0), clair(c, 0.25), metal, "cylindre")
	piece(m, "Motif", Vector3.new(0.7, 0.7, 0.1), CFrame.new(0, 1.5, -0.2) * CFrame.Angles(0, 0, math.rad(45)), fonce(c, 0.2), metal)
end

FORMES.anneau = function(m, c, mat)
	local metal = mat == Enum.Material.SmoothPlastic and Enum.Material.Metal or mat
	piece(m, "Coussin", Vector3.new(2, 0.6, 2), CFrame.new(0, 0.3, 0), Color3.fromRGB(160, 40, 70), Enum.Material.Fabric)
	for k = 0, 11 do
		local a = k / 12 * math.pi * 2
		piece(m, "Anneau", Vector3.new(0.3, 0.55, 0.3), CFrame.new(math.cos(a) * 0.7, 1.4 + math.sin(a) * 0.7, 0) * CFrame.Angles(0, 0, a), c, metal)
	end
	piece(m, "Pierre", Vector3.new(0.5, 0.5, 0.5), CFrame.new(0, 2.15, 0), Color3.fromRGB(120, 220, 255), Enum.Material.Neon, "boule")
end

FORMES.ferACheval = function(m, c, mat)
	local metal = mat == Enum.Material.SmoothPlastic and Enum.Material.Metal or mat
	piece(m, "Support", Vector3.new(1.6, 0.25, 0.8), CFrame.new(0, 0.125, 0), Color3.fromRGB(110, 75, 45), Enum.Material.Wood)
	-- un vrai U, debout, ouvert vers le haut (porte-bonheur), plus large en bas
	local centre = Vector3.new(0, 1.15, 0)
	local rayon = 0.68
	local n = 11
	for k = 0, n do
		local a = math.rad(-200 + k / n * 220) -- de -200° à 20° : le bas de l'arc, les deux bouts remontent
		local suivant = math.rad(-200 + (k + 1) / n * 220)
		local p0 = centre + Vector3.new(math.cos(a) * rayon, math.sin(a) * rayon, 0)
		local p1 = centre + Vector3.new(math.cos(suivant) * rayon, math.sin(suivant) * rayon, 0)
		if k < n then
			local largeur = 0.34 + 0.1 * math.sin((k / n) * math.pi) -- plus épais au milieu
			piece(m, "Fer", Vector3.new((p1 - p0).Magnitude + 0.05, largeur, 0.2), CFrame.lookAt((p0 + p1) / 2, (p0 + p1) / 2 + Vector3.new(0, 0, 1))
				* CFrame.Angles(0, 0, math.atan2(p1.Y - p0.Y, p1.X - p0.X)), c, metal)
		end
		-- trous de clous tout le long
		if k % 2 == 1 and k < n then
			piece(m, "Clou", Vector3.new(0.09, 0.09, 0.24), CFrame.new((p0 + p1) / 2), fonce(c, 0.45), Enum.Material.Metal)
		end
	end
	-- petits crampons aux deux bouts
	for _, a in { math.rad(-200), math.rad(20) } do
		local bout = centre + Vector3.new(math.cos(a) * rayon, math.sin(a) * rayon, 0)
		piece(m, "Crampon", Vector3.new(0.32, 0.16, 0.26), CFrame.new(bout), fonce(c, 0.15), metal)
	end
end

FORMES.epee = function(m, c, mat)
	local metal = mat == Enum.Material.SmoothPlastic and Enum.Material.Metal or mat
	piece(m, "Socle", Vector3.new(1.8, 0.6, 1.4), CFrame.new(0, 0.3, 0), Color3.fromRGB(120, 115, 110), Enum.Material.Slate)
	piece(m, "Lame", Vector3.new(0.4, 2.6, 0.15), CFrame.new(0, 1.6, 0), c, metal)
	piece(m, "Garde", Vector3.new(1.3, 0.22, 0.3), CFrame.new(0, 3, 0), Color3.fromRGB(220, 180, 80), Enum.Material.Metal)
	piece(m, "Poignee", Vector3.new(0.22, 0.7, 0.22), CFrame.new(0, 3.45, 0), Color3.fromRGB(90, 55, 35), Enum.Material.Wood)
	piece(m, "Pommeau", Vector3.new(0.35, 0.35, 0.35), CFrame.new(0, 3.85, 0), clair(c, 0.2), Enum.Material.Neon, "boule")
end

FORMES.os = function(m, c, mat)
	piece(m, "Tige", Vector3.new(0.5, 2.4, 0.5), CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, math.rad(80)), c, mat, "cylindre")
	for _, x in { -1.25, 1.25 } do
		for _, z in { -0.25, 0.25 } do
			piece(m, "Bout", Vector3.new(0.6, 0.6, 0.6), CFrame.new(x, 0.6 + x * 0.08, z), c, mat, "boule")
		end
	end
end

FORMES.fiole = function(m, c, mat)
	local verre = piece(m, "Fiole", Vector3.new(1.4, 1.4, 1.4), CFrame.new(0, 0.8, 0), Color3.fromRGB(220, 240, 255), Enum.Material.Glass, "boule")
	verre.Transparency = 0.4
	piece(m, "Liquide", Vector3.new(1.1, 0.9, 1.1), CFrame.new(0, 0.65, 0), c, Enum.Material.Neon, "boule")
	piece(m, "Col", Vector3.new(0.45, 0.8, 0.45), CFrame.new(0, 1.75, 0), Color3.fromRGB(220, 240, 255), Enum.Material.Glass, "cylindre").Transparency = 0.4
	piece(m, "Bouchon", Vector3.new(0.5, 0.3, 0.5), CFrame.new(0, 2.25, 0), Color3.fromRGB(150, 100, 60), Enum.Material.Wood, "cylindre")
end

FORMES.livre = function(m, c, mat)
	piece(m, "Couverture", Vector3.new(1.8, 0.5, 2.3), CFrame.new(0, 0.25, 0), c, Enum.Material.Fabric)
	piece(m, "Pages", Vector3.new(1.65, 0.38, 2.15), CFrame.new(0.06, 0.26, 0), Color3.fromRGB(245, 235, 210), Enum.Material.SmoothPlastic)
	piece(m, "Dos", Vector3.new(0.2, 0.55, 2.3), CFrame.new(-0.85, 0.27, 0), fonce(c), Enum.Material.Fabric)
	piece(m, "Fermoir", Vector3.new(0.3, 0.3, 0.5), CFrame.new(0.85, 0.3, 0), Color3.fromRGB(230, 190, 80), Enum.Material.Metal)
	piece(m, "Symbole", Vector3.new(0.6, 0.05, 0.6), CFrame.new(0, 0.52, 0) * CFrame.Angles(0, math.rad(45), 0), Color3.fromRGB(255, 220, 120), Enum.Material.Neon)
end

FORMES.cle = function(m, c, mat)
	local metal = mat == Enum.Material.SmoothPlastic and Enum.Material.Metal or mat
	piece(m, "Coussin", Vector3.new(2.4, 0.4, 1.4), CFrame.new(0, 0.2, 0), Color3.fromRGB(60, 50, 110), Enum.Material.Fabric)
	for k = 0, 9 do
		local a = k / 10 * math.pi * 2
		piece(m, "Anneau", Vector3.new(0.22, 0.3, 0.22), CFrame.new(-0.7 + math.cos(a) * 0.4, 0.55, math.sin(a) * 0.4) * CFrame.Angles(math.rad(90), 0, 0) * CFrame.Angles(0, 0, a), c, metal)
	end
	piece(m, "Tige", Vector3.new(1.4, 0.18, 0.18), CFrame.new(0.2, 0.55, 0), c, metal)
	piece(m, "Dent", Vector3.new(0.15, 0.18, 0.35), CFrame.new(0.75, 0.55, 0.18), c, metal)
	piece(m, "Dent", Vector3.new(0.15, 0.18, 0.25), CFrame.new(0.5, 0.55, 0.14), c, metal)
end

-- ===== Objets en vrais modèles 3D (packs d'objets copiés dans ReplicatedStorage/ModelesObjets3D) =====
-- Un objet prend un modèle du pack quand son nom est dans CORRESPONDANCES : [nom de l'objet] = "nom du modèle",
-- ou quand un modèle du pack porte le même nom (majuscules et accents ignorés). Sinon il garde sa forme faite à la main.
-- valeur : le nom du modèle, ou { modele = "nom", teinte = true } pour le recolorer de la couleur de l'objet
ModelesReliques.CORRESPONDANCES = {
	["Bague en fer"] = { modele = "Ring", teinte = true },
	["Bague d'argent"] = { modele = "Ring", teinte = true },
	["Bague d'or"] = { modele = "Ring", teinte = true },
	["Anneau de bois"] = { modele = "Ring", teinte = true, matiere = Enum.Material.Wood },
	["Anneau de sorcier"] = { modele = "Ring", teinte = true },
	["Bague de diamant"] = "Diamond Ring",
	-- « Prop Gem » : le diamant tel quel, et les autres pierres précieuses recolorées
	["Pelure de banane"] = "Banana Peel",
	["Sauce piquante"] = "Tabasco",
	["Diamant brut"] = "Prop Gem",
	["Saphir brut"] = { modele = "Prop Gem", teinte = true, matiere = Enum.Material.Glass },
	["Rubis brut"] = { modele = "Prop Gem", teinte = true, matiere = Enum.Material.Glass },
	["Émeraude brute"] = { modele = "Prop Gem", teinte = true, matiere = Enum.Material.Glass },
	["Topaze dorée"] = { modele = "Prop Gem", teinte = true, matiere = Enum.Material.Glass },
	["Opale de feu"] = { modele = "Prop Gem", teinte = true, matiere = Enum.Material.Glass },
	["Larme de sirène"] = { modele = "Prop Gem", teinte = true, matiere = Enum.Material.Glass },
}

local TAILLE_3D = 2.2 -- plus grande dimension d'un objet de poids normal

local function normaliser(texte)
	texte = string.lower(texte)
	for avant, apres in pairs({ ["é"] = "e", ["è"] = "e", ["ê"] = "e", ["à"] = "a", ["â"] = "a", ["î"] = "i", ["ô"] = "o",
		["û"] = "u", ["ù"] = "u", ["ç"] = "c", ["œ"] = "oe", ["É"] = "e" }) do
		texte = texte:gsub(avant, apres)
	end
	return (texte:gsub("[%s%p_]", ""))
end

local function trouver3D(nom)
	local dossier = game:GetService("ReplicatedStorage"):FindFirstChild("ModelesObjets3D")
	if not dossier then
		return nil
	end
	local choix = ModelesReliques.CORRESPONDANCES[nom]
	local options = type(choix) == "table" and choix or nil
	local cible = options and options.modele or choix or nom
	local direct = dossier:FindFirstChild(cible)
	if direct then
		return direct, options
	end
	local n = normaliser(cible)
	for _, enfant in dossier:GetChildren() do
		if normaliser(enfant.Name) == n then
			return enfant, options
		end
	end
	return nil
end

-- copie le modèle du pack dans « modele », posé sur le sol à l'origine, à la taille normale
local function construire3D(modele, source, mutation, couleur, matiere, options)
	-- recoloré de la couleur de l'objet (ex. une même bague en fer, en argent ou en or)
	local recouvrir = mutation ~= nil or (options ~= nil and options.teinte == true)
	if not mutation and options and options.teinte then
		matiere = options.matiere or Enum.Material.Metal
	end
	local visuel = source:Clone()
	visuel.Name = "Visuel"
	local _, taille = visuel:GetBoundingBox()
	local plusGrand = math.max(taille.X, taille.Y, taille.Z)
	if plusGrand > 0.01 then
		visuel:ScaleTo(visuel:GetScale() * TAILLE_3D / plusGrand)
	end
	local cadre, nouvelle = visuel:GetBoundingBox()
	local bas = cadre.Position - Vector3.new(0, nouvelle.Y / 2, 0)
	visuel:PivotTo(CFrame.new(-bas) * visuel:GetPivot())
	for _, d in visuel:GetDescendants() do
		if recouvrir and (d:IsA("SurfaceAppearance") or d:IsA("Decal") or d:IsA("Texture")) then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			-- une mutation (doré, diamant...) recouvre l'objet de sa matière
			if recouvrir then
				if d:IsA("MeshPart") then
					d.TextureID = ""
				end
				d.Color = couleur
				d.Material = matiere
			end
		end
	end
	visuel.Parent = modele
end

-- Crée le modèle d'une relique { t, r, s, p, m }. Le bas de l'objet est au point d'origine.
-- Sans poids (p = nil), l'objet a sa taille normale (pour les portraits).
function ModelesReliques.creer(rel, echelleEnPlus)
	local type_ = Config.RELIQUES[rel.t] or Config.RELIQUES[1]
	local mutation = Config.MUTATIONS_RELIQUES[rel.m or 0]
	local couleur = type_.couleur
	local matiere = Enum.Material.SmoothPlastic
	if mutation then
		couleur = mutation.couleur
		matiere = mutation.nom == "Diamant" and Enum.Material.Glass or Enum.Material.Foil
	end
	local modele = Instance.new("Model")
	modele.Name = "Relique"
	local source, options = trouver3D(type_.nom)
	if source then
		construire3D(modele, source, mutation, couleur, matiere, options)
	else
		local construire = FORMES[type_.forme] or FORMES.vase
		construire(modele, couleur, matiere)
	end
	-- arc-en-ciel : chaque morceau prend une couleur de l'arc-en-ciel
	if mutation and mutation.nom == "Arc-en-ciel" then
		local k = 0
		for _, p in modele:GetDescendants() do
			if p:IsA("BasePart") and p.Material ~= Enum.Material.Neon then
				k += 1
				p.Color = Color3.fromHSV((k * 0.13) % 1, 0.6, 1)
				p.Material = Enum.Material.SmoothPlastic
				p.Reflectance = 0.15
			end
		end
	end
	-- plus l'objet est lourd, plus il est gros
	local echelle = Config.echelleRelique(rel) * (echelleEnPlus or 1)
	local racine = Instance.new("Part")
	racine.Name = "Racine"
	racine.Size = Vector3.new(0.2, 0.2, 0.2)
	racine.Transparency = 1
	racine.Anchored = true
	racine.CanCollide = false
	racine.CanQuery = false
	racine.CFrame = CFrame.new()
	racine.Parent = modele
	modele.PrimaryPart = racine
	if echelle ~= 1 then
		modele:ScaleTo(echelle)
	end
	-- les reliques rares brillent et scintillent
	local ordre = type_.r or rel.r or 1
	if ordre >= 4 or mutation then
		local etincelles = Effets.etincelles()
		if not etincelles then
			etincelles = Instance.new("ParticleEmitter")
			etincelles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			etincelles.LightEmission = 1
			etincelles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.4), NumberSequenceKeypoint.new(1, 0) })
			etincelles.Lifetime = NumberRange.new(0.8, 1.5)
			etincelles.Speed = NumberRange.new(0.5, 2)
			etincelles.SpreadAngle = Vector2.new(180, 180)
		end
		etincelles.Color = ColorSequence.new(mutation and mutation.couleur or Config.RARETES[Config.RARETES_RELIQUES[ordre].rarete].couleur)
		etincelles.Rate = 3 + ordre
		local centre = modele:FindFirstChildWhichIsA("BasePart")
		etincelles.Parent = centre
	end
	return modele
end

return ModelesReliques
