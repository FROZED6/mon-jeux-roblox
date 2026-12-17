-- Modèle 3D d'un œuf. Chaque œuf de Config a son « style » (couleur, matière, motifs).
-- Utilisé dans les mains du joueur, sur les étagères du stand et dans l'ouverture.
-- La forme : un œuf bien rond, un peu plus large en bas qu'en haut (pas un cornet).
local ModelesOeufs = {}

local BLANC = Color3.new(1, 1, 1)

-- rayon de l'œuf à une hauteur h (de -1 en bas à 1 en haut), pour un œuf de largeur 1
function ModelesOeufs.profil(h)
	h = math.clamp(h, -1, 1)
	return 0.5 * math.sqrt(1 - h * h) * (1 - 0.13 * h)
end

local DEMI_HAUTEUR = 0.65 -- l'œuf fait 1 de large et 1.3 de haut

local function piece(modele, nom, taille, cf, couleur, matiere, ancre, forme)
	local p = Instance.new("Part")
	p.Name = nom
	p.Size = taille
	p.CFrame = cf
	p.Color = couleur
	p.Material = matiere
	p.Anchored = ancre
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if forme == "ovale" then
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	elseif forme == "boule" then
		p.Shape = Enum.PartType.Ball
	elseif forme == "cylindre" then
		p.Shape = Enum.PartType.Cylinder
	end
	p.Parent = modele
	return p
end

local function matiereDe(nom)
	local ok, m = pcall(function()
		return Enum.Material[nom]
	end)
	return ok and m or Enum.Material.SmoothPlastic
end

-- point à la surface (angle autour, hauteur h de -1 à 1), et la direction vers l'extérieur
local function surface(e, angle, h, decalage)
	local r = ModelesOeufs.profil(h) * e + (decalage or 0)
	local d = Vector3.new(math.cos(angle), 0, math.sin(angle))
	-- la normale penche vers le haut ou le bas selon la courbe
	local normale = (d + Vector3.new(0, h * 0.9, 0)).Unit
	return d * r + Vector3.new(0, h * DEMI_HAUTEUR * e, 0), normale
end

-- un petit disque collé sur la coquille
local function pastille(modele, origine, e, angle, h, taille, epaisseur, couleur, matiere, ancre, nom, tourne)
	local position, dehors = surface(e, angle, h, -epaisseur * 0.3)
	local cf = CFrame.lookAt(position, position + dehors)
	if tourne then
		cf = cf * CFrame.Angles(0, 0, tourne)
	end
	local p = piece(modele, nom or "Motif", Vector3.new(taille.X, taille.Y, epaisseur), origine * cf, couleur, matiere, ancre, "ovale")
	return p
end

-- un cercle de petits morceaux qui suit la coquille à la hauteur h
local function cercle(modele, origine, e, h, nombre, largeur, epaisseur, couleur, matiere, ancre, nom)
	local r = ModelesOeufs.profil(h) * e
	local y = h * DEMI_HAUTEUR * e
	local longueur = 2 * math.pi * r / nombre * 1.08
	local morceaux = {}
	for k = 0, nombre - 1 do
		local a = k / nombre * math.pi * 2
		local position = Vector3.new(math.cos(a) * r, y, math.sin(a) * r)
		local tangente = Vector3.new(-math.sin(a), 0, math.cos(a))
		local p = piece(modele, nom or "Cercle", Vector3.new(epaisseur, largeur, longueur),
			origine * CFrame.lookAt(position, position + tangente), couleur, matiere, ancre)
		table.insert(morceaux, p)
	end
	return morceaux
end

local MOTIFS = {}

MOTIFS.taches = function(m, o, e, s, ancre)
	local hasard = Random.new(7)
	for _ = 1, 18 do
		local t = hasard:NextNumber(0.06, 0.15) * e
		pastille(m, o, e, hasard:NextNumber(0, math.pi * 2), hasard:NextNumber(-0.75, 0.8), Vector2.new(t, t * hasard:NextNumber(0.7, 1.1)),
			0.03 * e, s.couleur2, Enum.Material.SmoothPlastic, ancre, "Tache", hasard:NextNumber(0, 3))
	end
end

MOTIFS.bande = function(m, o, e, s, ancre)
	cercle(m, o, e, -0.08, 20, 0.16 * e, 0.06 * e, s.couleur2, Enum.Material.Metal, ancre, "Bande")
	cercle(m, o, e, 0.08, 20, 0.025 * e, 0.07 * e, s.couleur2:Lerp(BLANC, 0.35), Enum.Material.Metal, ancre, "Liseré")
	cercle(m, o, e, -0.24, 20, 0.025 * e, 0.07 * e, s.couleur2:Lerp(BLANC, 0.35), Enum.Material.Metal, ancre, "Liseré")
	for k = 0, 9 do
		local position = surface(e, k / 10 * math.pi * 2, -0.08, 0.035 * e)
		piece(m, "Rivet", Vector3.new(0.055, 0.055, 0.055) * e, o * CFrame.new(position), s.couleur:Lerp(BLANC, 0.4), Enum.Material.Metal, ancre, "boule")
	end
end

MOTIFS.rayures = function(m, o, e, s, ancre)
	for _, h in { -0.55, 0.35, 0.6 } do
		cercle(m, o, e, h, 18, 0.06 * e, 0.035 * e, s.couleur2, matiereDe(s.matiere), ancre, "Rayure")
	end
end

MOTIFS.gemmes = function(m, o, e, s, ancre)
	local couleur = s.couleur3 or s.couleur2
	for k = 0, 4 do
		local position, dehors = surface(e, k / 5 * math.pi * 2, -0.08, 0.03 * e)
		piece(m, "Gemme", Vector3.new(0.15, 0.15, 0.07) * e, o * CFrame.lookAt(position, position + dehors) * CFrame.Angles(0, 0, math.rad(45)),
			couleur, Enum.Material.Glass, ancre).Reflectance = 0.2
		local eclat = surface(e, k / 5 * math.pi * 2, -0.08, 0.075 * e)
		piece(m, "Eclat", Vector3.new(0.04, 0.04, 0.04) * e, o * CFrame.new(eclat), BLANC, Enum.Material.Neon, ancre, "boule")
	end
end

MOTIFS.couronne = function(m, o, e, s, ancre)
	local couleur = s.couleur2
	cercle(m, o, e, 0.83, 12, 0.05 * e, 0.05 * e, couleur, Enum.Material.Metal, ancre, "Couronne")
	local r = ModelesOeufs.profil(0.83) * e
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		local base = Vector3.new(math.cos(a) * r, 0.83 * DEMI_HAUTEUR * e, math.sin(a) * r)
		piece(m, "Pointe", Vector3.new(0.06, 0.17, 0.06) * e, o * CFrame.new(base + Vector3.new(0, 0.08 * e, 0)) * CFrame.Angles(math.sin(a) * 0.35, 0, -math.cos(a) * 0.35),
			couleur, Enum.Material.Metal, ancre, "ovale")
		piece(m, "Perle", Vector3.new(0.05, 0.05, 0.05) * e, o * CFrame.new(base * 1.12 + Vector3.new(0, 0.17 * e, 0)), s.couleur3 or BLANC, Enum.Material.Neon, ancre, "boule")
	end
end

MOTIFS.facettes = function(m, o, e, s, ancre)
	-- arêtes brillantes qui suivent la courbe, comme une pierre taillée
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		for i = 0, 6 do
			local h1, h2 = -0.9 + i * 0.27, -0.9 + (i + 1) * 0.27
			local p1 = surface(e, a, h1, 0.005 * e)
			local p2 = surface(e, a, h2, 0.005 * e)
			local p = piece(m, "Facette", Vector3.new(0.025 * e, 0.025 * e, (p2 - p1).Magnitude), o * CFrame.lookAt((p1 + p2) / 2, p2), s.couleur2 or BLANC, Enum.Material.Neon, ancre)
			p.Transparency = 0.55
		end
	end
end

MOTIFS.coeur = function(m, o, e, s, ancre)
	local c = piece(m, "Lumiere", Vector3.new(0.5, 0.66, 0.5) * e, o * CFrame.new(0, -0.03 * e, 0), s.couleur3 or s.couleur2, Enum.Material.Neon, ancre, "ovale")
	c.Transparency = 0.25
end

MOTIFS.vagues = function(m, o, e, s, ancre)
	for rang, base in { -0.45, 0.15 } do
		for k = 0, 23 do
			local a = k / 24 * math.pi * 2
			local h = base + math.sin(a * 4 + rang) * 0.09
			local position, dehors = surface(e, a, h, 0)
			local tangente = Vector3.new(-math.sin(a), math.cos(a * 4 + rang) * 0.4, math.cos(a))
			piece(m, "Vague", Vector3.new(0.035 * e, 0.06 * e, 2 * math.pi * ModelesOeufs.profil(h) * e / 24 * 1.25),
				o * CFrame.lookAt(position, position + tangente), s.couleur2, Enum.Material.SmoothPlastic, ancre)
			local _ = dehors
		end
	end
end

local function etoile(m, o, e, angle, h, taille, couleur, ancre)
	for _, rot in { 0, math.pi / 2 } do
		pastille(m, o, e, angle, h, Vector2.new(taille * 0.28, taille), 0.03 * e, couleur, Enum.Material.Neon, ancre, "Etoile", rot + math.pi / 4)
	end
end

MOTIFS.etoiles = function(m, o, e, s, ancre)
	local hasard = Random.new(11)
	for _ = 1, 12 do
		etoile(m, o, e, hasard:NextNumber(0, math.pi * 2), hasard:NextNumber(-0.7, 0.75), hasard:NextNumber(0.08, 0.16) * e, s.couleur2, ancre)
	end
end

MOTIFS.fissures = function(m, o, e, s, ancre)
	local hasard = Random.new(3)
	for k = 1, 8 do
		local a = k / 8 * math.pi * 2 + hasard:NextNumber(-0.3, 0.3)
		local h = hasard:NextNumber(-0.55, 0.5)
		-- une fissure en zigzag de 3 morceaux
		local precedent = surface(e, a, h, 0.005 * e)
		for _ = 1, 3 do
			a += hasard:NextNumber(-0.18, 0.18)
			h += hasard:NextNumber(0.12, 0.2)
			local suivant = surface(e, a, h, 0.005 * e)
			piece(m, "Fissure", Vector3.new(0.035 * e, 0.035 * e, (suivant - precedent).Magnitude + 0.02 * e),
				o * CFrame.lookAt((precedent + suivant) / 2, suivant), s.couleur2, Enum.Material.Neon, ancre)
			precedent = suivant
		end
	end
end

MOTIFS.eclairs = function(m, o, e, s, ancre)
	for k = 0, 3 do
		local a = k / 4 * math.pi * 2
		local points = { { 0, 0.6 }, { 0.14, 0.2 }, { -0.06, 0.1 }, { 0.1, -0.35 } }
		for i = 1, #points - 1 do
			local p1 = surface(e, a + points[i][1], points[i][2], 0.01 * e)
			local p2 = surface(e, a + points[i + 1][1], points[i + 1][2], 0.01 * e)
			piece(m, "Eclair", Vector3.new(0.06 * e, 0.035 * e, (p2 - p1).Magnitude + 0.03 * e), o * CFrame.lookAt((p1 + p2) / 2, p2), s.couleur2, Enum.Material.Neon, ancre)
		end
	end
end

MOTIFS.fossile = function(m, o, e, s, ancre)
	-- une spirale d'ammonite et une arête de poisson
	for k = 0, 13 do
		local t = k / 13
		local a = 0.3 + math.cos(t * math.pi * 3) * 0.32 * (1 - t * 0.7)
		local h = 0.05 + math.sin(t * math.pi * 3) * 0.32 * (1 - t * 0.7)
		local taille = (0.11 - t * 0.06) * e
		pastille(m, o, e, a, h, Vector2.new(taille, taille), 0.03 * e, s.couleur2, Enum.Material.Slate, ancre, "Fossile")
	end
	local a = math.pi + 0.2
	pastille(m, o, e, a, 0, Vector2.new(0.04 * e, 0.6 * e), 0.03 * e, s.couleur2, Enum.Material.Slate, ancre, "Arete")
	for i = -2, 2 do
		pastille(m, o, e, a, i * 0.12, Vector2.new(0.26 * e, 0.03 * e), 0.03 * e, s.couleur2, Enum.Material.Slate, ancre, "Arete")
	end
end

MOTIFS.pois = function(m, o, e, s, ancre)
	local n = 0
	for _, h in { -0.6, -0.25, 0.1, 0.45, 0.75 } do
		local nombre = math.max(3, math.floor(ModelesOeufs.profil(h) * 16))
		n += 1
		for k = 0, nombre - 1 do
			local a = (k + (n % 2) * 0.5) / nombre * math.pi * 2
			pastille(m, o, e, a, h, Vector2.new(0.11, 0.11) * e, 0.03 * e, s.couleur2, Enum.Material.SmoothPlastic, ancre, "Pois")
		end
	end
end

MOTIFS.fleurs = function(m, o, e, s, ancre)
	local hasard = Random.new(5)
	for _ = 1, 7 do
		local a = hasard:NextNumber(0, math.pi * 2)
		local h = hasard:NextNumber(-0.6, 0.6)
		for p = 0, 4 do
			local ap = p / 5 * math.pi * 2
			pastille(m, o, e, a + math.cos(ap) * 0.1, h + math.sin(ap) * 0.07, Vector2.new(0.08, 0.08) * e, 0.03 * e, s.couleur2, Enum.Material.SmoothPlastic, ancre, "Petale")
		end
		pastille(m, o, e, a, h, Vector2.new(0.06, 0.06) * e, 0.045 * e, s.couleur3 or Color3.fromRGB(255, 220, 90), Enum.Material.SmoothPlastic, ancre, "Pistil")
	end
end

MOTIFS.engrenage = function(m, o, e, s, ancre)
	for k = 0, 2 do
		local a = k / 3 * math.pi * 2 + 0.5
		local h = 0.4
		local centre, dehors = surface(e, a, h, 0.01 * e)
		local cf = CFrame.lookAt(centre, centre + dehors)
		piece(m, "Engrenage", Vector3.new(0.24, 0.24, 0.04) * e, o * cf, s.couleur2, Enum.Material.Metal, ancre, "ovale")
		for d = 0, 7 do
			local ad = d / 8 * math.pi * 2
			piece(m, "Dent", Vector3.new(0.05, 0.05, 0.04) * e, o * cf * CFrame.new(math.cos(ad) * 0.13 * e, math.sin(ad) * 0.13 * e, 0), s.couleur2, Enum.Material.Metal, ancre)
		end
		piece(m, "Axe", Vector3.new(0.07, 0.07, 0.06) * e, o * cf, s.couleur:Lerp(BLANC, 0.5), Enum.Material.Metal, ancre, "ovale")
	end
end

MOTIFS.runes = function(m, o, e, s, ancre)
	local hasard = Random.new(9)
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		local h = (k % 2 == 0) and 0.25 or -0.3
		-- chaque rune : 3 traits lumineux
		for _ = 1, 3 do
			pastille(m, o, e, a + hasard:NextNumber(-0.08, 0.08), h + hasard:NextNumber(-0.08, 0.08), Vector2.new(0.03 * e, hasard:NextNumber(0.12, 0.2) * e),
				0.03 * e, s.couleur2, Enum.Material.Neon, ancre, "Rune", hasard:NextNumber(-1, 1))
		end
	end
	cercle(m, o, e, -0.02, 22, 0.025 * e, 0.04 * e, s.couleur2, Enum.Material.Neon, ancre, "Rune")
end

MOTIFS.rayons = function(m, o, e, s, ancre)
	for k = 0, 11 do
		local a = k / 12 * math.pi * 2
		local p1 = surface(e, a, 0.95, 0.005 * e)
		local p2 = surface(e, a, 0.2, 0.005 * e)
		local p = piece(m, "Rayon", Vector3.new(0.03 * e, 0.025 * e, (p2 - p1).Magnitude), o * CFrame.lookAt((p1 + p2) / 2, p2), s.couleur2, Enum.Material.Neon, ancre)
		p.Transparency = 0.2
	end
end

MOTIFS.anneau = function(m, o, e, s, ancre)
	local couleur = s.couleur3 or s.couleur2
	local penche = o * CFrame.Angles(math.rad(18), 0, math.rad(12))
	for k = 0, 23 do
		local a = k / 24 * math.pi * 2
		local position = Vector3.new(math.cos(a) * 0.8 * e, 0, math.sin(a) * 0.8 * e)
		local p = piece(m, "Anneau", Vector3.new(0.05 * e, 0.04 * e, 0.23 * e),
			penche * CFrame.lookAt(position, position + Vector3.new(-math.sin(a), 0, math.cos(a))), couleur, Enum.Material.Neon, ancre)
		p.Transparency = 0.15
	end
end

-- style : la table « style » d'un œuf de Config (ou la clé d'un œuf).
-- taille : hauteur de l'œuf en studs. Renvoie le modèle ; sa pièce « Coeur » est au centre.
function ModelesOeufs.creer(style, taille, origine, ancre)
	if typeof(style) == "string" then
		local Config = require(script.Parent:WaitForChild("Config"))
		style = Config.OEUFS[style] and Config.OEUFS[style].style
	end
	style = style or { couleur = Color3.fromRGB(245, 236, 214), matiere = "SmoothPlastic", motifs = { "taches" }, couleur2 = Color3.fromRGB(170, 120, 80) }
	local e = taille / (DEMI_HAUTEUR * 2)
	origine = origine or CFrame.new()
	local modele = Instance.new("Model")
	modele.Name = "Oeuf"

	local coeur = piece(modele, "Coeur", Vector3.new(0.3, 0.3, 0.3) * e, origine, style.couleur, Enum.Material.SmoothPlastic, ancre)
	coeur.Transparency = 1
	modele.PrimaryPart = coeur

	-- la coquille : un ovale principal + un ventre plus large en bas, ça fait la vraie forme d'un œuf
	local matiere = matiereDe(style.matiere)
	local principal = piece(modele, "Coquille", Vector3.new(0.96, 1.3, 0.96) * e, origine, style.couleur, matiere, ancre, "ovale")
	local ventre = piece(modele, "Coquille", Vector3.new(1, 0.98, 1) * e, origine * CFrame.new(0, -0.15 * e, 0), style.couleur, matiere, ancre, "ovale")
	for _, p in { principal, ventre } do
		p.Reflectance = style.reflet or 0
		p.Transparency = style.transparence or 0
	end

	for _, nom in style.motifs or {} do
		local f = MOTIFS[nom]
		if f then
			f(modele, origine, e, style, ancre)
		end
	end

	-- petit reflet brillant en haut à gauche, ça donne du volume
	local reflet = pastille(modele, origine, e, math.rad(220), 0.45, Vector2.new(0.09 * e, 0.2 * e), 0.02 * e, BLANC, Enum.Material.SmoothPlastic, ancre, "Reflet", 0.4)
	reflet.Transparency = 0.45

	local brille = table.find(style.motifs or {}, "coeur") or table.find(style.motifs or {}, "fissures") or table.find(style.motifs or {}, "runes")
	local lueur = Instance.new("PointLight")
	lueur.Color = style.couleur3 or style.couleur2 or style.couleur
	lueur.Range = 2.5 * taille
	lueur.Brightness = brille and 1 or 0.25
	lueur.Shadows = false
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

return ModelesOeufs
