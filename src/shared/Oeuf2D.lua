-- Dessin 2D d'un œuf pour l'écran (boutique, barre du bas, sac).
-- Même forme et mêmes motifs que le modèle 3D (ModelesOeufs), en dessin plat lisse façon dessin animé.
local ModelesOeufs = require(script.Parent:WaitForChild("ModelesOeufs"))
local profil = ModelesOeufs.profil

local Oeuf2D = {}

local BLANC = Color3.new(1, 1, 1)
local NOIR = Color3.new(0, 0, 0)
local DEMI_H = 0.46 -- demi-hauteur de l'œuf dans le cadre (le cadre fait 1 × 1)
local LARGEUR = DEMI_H * 2 / 1.3 -- largeur de l'œuf dans le cadre

local function cadre(parent, z, couleur, transparence)
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = couleur
	f.BackgroundTransparency = transparence or 0
	f.ZIndex = z
	f.Parent = parent
	return f
end

local function rond(f, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = r or UDim.new(1, 0)
	c.Parent = f
end

-- position dans le cadre d'un point de la coquille : angle autour (pi/2 = face à nous) et hauteur h
local function point(angle, h)
	local x = 0.5 + math.cos(angle) * profil(h) * LARGEUR
	local y = 0.5 - h * DEMI_H
	return x, y, math.sin(angle)
end

-- petite pastille posée sur l'œuf (aplatie sur les côtés pour donner du volume)
local function pastille(parent, z, angle, h, l, haut, couleur, opts)
	local x, y, face = point(angle, h)
	if face < 0.05 then
		return nil
	end
	opts = opts or {}
	local f = cadre(parent, z, couleur, opts.transparence)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(l * (opts.plat and 1 or math.max(0.35, face)), haut)
	f.Rotation = opts.rotation or 0
	if not opts.carre then
		rond(f)
	end
	return f
end

-- trait entre deux points de l'écran
local function trait(parent, z, x1, y1, x2, y2, epaisseur, couleur, transparence)
	local dx, dy = x2 - x1, y2 - y1
	local f = cadre(parent, z, couleur, transparence)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale((x1 + x2) / 2, (y1 + y2) / 2)
	f.Size = UDim2.fromScale(math.sqrt(dx * dx + dy * dy) + epaisseur * 0.5, epaisseur)
	f.Rotation = math.deg(math.atan2(dy, dx))
	rond(f)
	return f
end

-- bande horizontale qui suit la largeur de l'œuf à la hauteur h
local function bande(parent, z, h, epaisseur, couleur, transparence)
	local f = cadre(parent, z, couleur, transparence)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5 - h * DEMI_H)
	f.Size = UDim2.fromScale(profil(h) * LARGEUR * 2 + 0.006, epaisseur)
	rond(f, UDim.new(0.5, 0))
	local d = Instance.new("UIGradient")
	d.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, couleur:Lerp(NOIR, 0.35)),
		ColorSequenceKeypoint.new(0.35, couleur:Lerp(BLANC, 0.2)),
		ColorSequenceKeypoint.new(1, couleur:Lerp(NOIR, 0.45)),
	})
	d.Parent = f
	return f
end

-- silhouette d'œuf LISSE : une suite de cercles posés sur l'axe, chacun touchant exactement le bord de l'œuf
-- (cercle osculateur). Le bord obtenu est parfaitement rond, sans marches ni pixels.
local CERCLES = 26
local function rayonEtCentre(h)
	local x = profil(h) * LARGEUR
	local k = 1 - 0.13 * h
	-- x * dx/dh, calculé sans division (reste juste aux deux pointes)
	local xdx = LARGEUR * LARGEUR * 0.25 * (-h * k * k - (1 - h * h) * k * 0.13)
	local y = -h * DEMI_H
	local yc = y - xdx / DEMI_H
	return math.sqrt(x * x + (y - yc) * (y - yc)), yc
end

local function silhouette(parent, z, couleur, echelle, transparence, dx, dy)
	echelle = echelle or 1
	for i = 0, CERCLES - 1 do
		local h = math.cos(math.pi * i / (CERCLES - 1))
		local r, yc = rayonEtCentre(h)
		local f = cadre(parent, z, couleur, transparence)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5 + (dx or 0), 0.5 + yc * echelle + (dy or 0))
		f.Size = UDim2.fromScale(r * 2 * echelle, r * 2 * echelle)
		rond(f)
	end
end

-- tache douce : ovale qui s'efface vers ses deux bouts grâce à un dégradé de transparence
local function douce(parent, z, couleur, x, y, l, h, rotation, opacite)
	local f = cadre(parent, z, couleur, 0)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(l, h)
	f.Rotation = rotation or 0
	rond(f)
	local d = Instance.new("UIGradient")
	local o = 1 - (opacite or 0.6)
	d.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.35, o),
		NumberSequenceKeypoint.new(0.65, o),
		NumberSequenceKeypoint.new(1, 1),
	})
	d.Rotation = 90
	d.Parent = f
	return f
end

local MOTIFS = {}

MOTIFS.taches = function(p, z, s)
	local hasard = Random.new(7)
	for _ = 1, 18 do
		local t = hasard:NextNumber(0.05, 0.1)
		pastille(p, z, hasard:NextNumber(0.2, math.pi - 0.2), hasard:NextNumber(-0.75, 0.8), t, t * hasard:NextNumber(0.7, 1.1), s.couleur2,
			{ rotation = hasard:NextNumber(0, 180) })
	end
end

MOTIFS.bande = function(p, z, s)
	bande(p, z, -0.08, 0.075, s.couleur2)
	bande(p, z + 1, 0.07, 0.014, s.couleur2:Lerp(BLANC, 0.4))
	bande(p, z + 1, -0.23, 0.014, s.couleur2:Lerp(BLANC, 0.4))
	for k = 1, 5 do
		pastille(p, z + 1, k / 6 * math.pi, -0.08, 0.026, 0.026, s.couleur:Lerp(BLANC, 0.5))
	end
end

MOTIFS.rayures = function(p, z, s)
	for _, h in { -0.55, 0.35, 0.6 } do
		bande(p, z, h, 0.028, s.couleur2)
	end
end

MOTIFS.gemmes = function(p, z, s)
	local c = s.couleur3 or s.couleur2
	for _, a in { 0.55, math.pi / 2, math.pi - 0.55 } do
		local g = pastille(p, z + 2, a, -0.08, 0.07, 0.07, c, { carre = true, rotation = 45 })
		if g then
			local d = Instance.new("UIGradient")
			d.Color = ColorSequence.new(c:Lerp(BLANC, 0.5), c:Lerp(NOIR, 0.3))
			d.Rotation = 45
			d.Parent = g
			pastille(p, z + 3, a - 0.04, -0.06, 0.018, 0.018, BLANC)
		end
	end
end

MOTIFS.couronne = function(p, z, s)
	local _, y = point(math.pi / 2, 0.83)
	local r = profil(0.83) * LARGEUR
	for k = 0, 4 do
		local x = 0.5 - r + (k / 4) * r * 2
		local pointe = cadre(p, z + 2, s.couleur2)
		pointe.AnchorPoint = Vector2.new(0.5, 1)
		pointe.Position = UDim2.fromScale(x, y + 0.01)
		pointe.Size = UDim2.fromScale(0.035, 0.1)
		pointe.Rotation = (k - 2) * 14
		rond(pointe, UDim.new(0.5, 0))
		local perle = cadre(p, z + 3, s.couleur3 or BLANC)
		perle.AnchorPoint = Vector2.new(0.5, 0.5)
		perle.Position = UDim2.fromScale(x + (k - 2) * 0.012, y - 0.09)
		perle.Size = UDim2.fromScale(0.03, 0.03)
		rond(perle)
	end
	bande(p, z + 2, 0.83, 0.025, s.couleur2)
end

MOTIFS.facettes = function(p, z, s)
	for _, a in { 0.5, 1.05, math.pi / 2, math.pi - 1.05, math.pi - 0.5 } do
		local avant = nil
		for i = 0, 8 do
			local h = -0.92 + i * 0.23
			local x, y = point(a, h)
			if avant then
				trait(p, z + 1, avant[1], avant[2], x, y, 0.008, s.couleur2 or BLANC, 0.45)
			end
			avant = { x, y }
		end
	end
	for _, h in { -0.35, 0.35 } do
		bande(p, z + 1, h, 0.008, s.couleur2 or BLANC, 0.5)
	end
end

MOTIFS.coeur = function(p, z, s)
	local c = s.couleur3 or s.couleur2
	-- un cœur lumineux qu'on voit à travers la coquille
	local conteneur = Instance.new("Frame")
	conteneur.BackgroundTransparency = 1
	conteneur.Size = UDim2.fromScale(1, 1)
	conteneur.ZIndex = z
	conteneur.Parent = p
	silhouette(conteneur, z, s.couleur:Lerp(c, 0.55), 0.66, 0, 0, 0.02)
	silhouette(conteneur, z + 1, c:Lerp(BLANC, 0.25), 0.48, 0, 0, 0.03)
	silhouette(conteneur, z + 2, c:Lerp(BLANC, 0.75), 0.22, 0, -0.02, 0.01)
end

MOTIFS.vagues = function(p, z, s)
	for rang, base in { -0.45, 0.15 } do
		local avant = nil
		for k = 0, 16 do
			local a = 0.12 + k / 16 * (math.pi - 0.24)
			local h = base + math.sin(a * 5 + rang) * 0.08
			local x, y = point(a, h)
			if avant then
				trait(p, z, avant[1], avant[2], x, y, 0.022, s.couleur2)
			end
			avant = { x, y }
		end
	end
end

local function etoile(p, z, a, h, t, c)
	pastille(p, z, a, h, t * 0.25, t, c, { rotation = 0, plat = true })
	pastille(p, z, a, h, t, t * 0.25, c, { rotation = 0, plat = true })
	pastille(p, z + 1, a, h, t * 0.3, t * 0.3, BLANC, { plat = true })
end

MOTIFS.etoiles = function(p, z, s)
	local hasard = Random.new(11)
	for _ = 1, 10 do
		etoile(p, z, hasard:NextNumber(0.3, math.pi - 0.3), hasard:NextNumber(-0.7, 0.75), hasard:NextNumber(0.05, 0.09), s.couleur2)
	end
end

MOTIFS.fissures = function(p, z, s)
	local hasard = Random.new(3)
	for k = 1, 5 do
		local a = k / 6 * math.pi + hasard:NextNumber(-0.2, 0.2)
		local h = hasard:NextNumber(-0.6, 0.3)
		local x, y = point(a, h)
		for _ = 1, 3 do
			a += hasard:NextNumber(-0.2, 0.2)
			h += hasard:NextNumber(0.12, 0.2)
			local x2, y2 = point(a, h)
			trait(p, z, x, y, x2, y2, 0.016, s.couleur2)
			x, y = x2, y2
		end
	end
end

MOTIFS.eclairs = function(p, z, s)
	for _, a in { 0.9, math.pi / 2 + 0.15, math.pi - 0.75 } do
		local pts = { { 0, 0.6 }, { 0.14, 0.2 }, { -0.06, 0.1 }, { 0.1, -0.35 } }
		for i = 1, #pts - 1 do
			local x1, y1 = point(a + pts[i][1], pts[i][2])
			local x2, y2 = point(a + pts[i + 1][1], pts[i + 1][2])
			trait(p, z, x1, y1, x2, y2, 0.028, s.couleur2)
		end
	end
end

MOTIFS.fossile = function(p, z, s)
	for k = 0, 13 do
		local t = k / 13
		local a = math.pi / 2 - 0.25 + math.cos(t * math.pi * 3) * 0.35 * (1 - t * 0.7)
		local h = 0.1 + math.sin(t * math.pi * 3) * 0.3 * (1 - t * 0.7)
		local taille = 0.07 - t * 0.04
		pastille(p, z, a, h, taille, taille, s.couleur2)
	end
	local x1, y1 = point(math.pi / 2 + 0.5, -0.35)
	local x2, y2 = point(math.pi / 2 + 0.5, -0.75)
	trait(p, z, x1, y1, x2, y2, 0.014, s.couleur2)
	for i = 0, 3 do
		local h = -0.4 - i * 0.1
		local xa, ya = point(math.pi / 2 + 0.3, h)
		local xb, yb = point(math.pi / 2 + 0.7, h)
		trait(p, z, xa, ya, xb, yb, 0.01, s.couleur2)
	end
end

MOTIFS.pois = function(p, z, s)
	local n = 0
	for _, h in { -0.62, -0.28, 0.06, 0.4, 0.72 } do
		n += 1
		for k = 0, 4 do
			local a = 0.25 + (k + (n % 2) * 0.5) / 5 * (math.pi - 0.5)
			pastille(p, z, a, h, 0.06, 0.06, s.couleur2)
		end
	end
end

MOTIFS.fleurs = function(p, z, s)
	local hasard = Random.new(5)
	for _ = 1, 6 do
		local a = hasard:NextNumber(0.4, math.pi - 0.4)
		local h = hasard:NextNumber(-0.6, 0.6)
		local x, y = point(a, h)
		for k = 0, 4 do
			local ap = k / 5 * math.pi * 2
			local f = cadre(p, z, s.couleur2)
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Position = UDim2.fromScale(x + math.cos(ap) * 0.028, y + math.sin(ap) * 0.028)
			f.Size = UDim2.fromScale(0.035, 0.035)
			rond(f)
		end
		local centre = cadre(p, z + 1, s.couleur3 or Color3.fromRGB(255, 220, 90))
		centre.AnchorPoint = Vector2.new(0.5, 0.5)
		centre.Position = UDim2.fromScale(x, y)
		centre.Size = UDim2.fromScale(0.026, 0.026)
		rond(centre)
	end
end

MOTIFS.engrenage = function(p, z, s)
	for _, pos in { { 0.95, 0.4 }, { math.pi - 0.9, 0.42 }, { math.pi / 2, -0.45 } } do
		local x, y = point(pos[1], pos[2])
		for k = 0, 7 do
			local a = k / 8 * math.pi * 2
			local dent = cadre(p, z, s.couleur2)
			dent.AnchorPoint = Vector2.new(0.5, 0.5)
			dent.Position = UDim2.fromScale(x + math.cos(a) * 0.055, y + math.sin(a) * 0.055)
			dent.Size = UDim2.fromScale(0.03, 0.03)
			dent.Rotation = math.deg(a)
		end
		local roue = cadre(p, z + 1, s.couleur2)
		roue.AnchorPoint = Vector2.new(0.5, 0.5)
		roue.Position = UDim2.fromScale(x, y)
		roue.Size = UDim2.fromScale(0.11, 0.11)
		rond(roue)
		local axe = cadre(p, z + 2, s.couleur:Lerp(BLANC, 0.5))
		axe.AnchorPoint = Vector2.new(0.5, 0.5)
		axe.Position = UDim2.fromScale(x, y)
		axe.Size = UDim2.fromScale(0.035, 0.035)
		rond(axe)
	end
end

MOTIFS.runes = function(p, z, s)
	local hasard = Random.new(9)
	for k = 0, 4 do
		local a = 0.35 + k / 4 * (math.pi - 0.7)
		local h = (k % 2 == 0) and 0.3 or -0.35
		for _ = 1, 3 do
			pastille(p, z, a + hasard:NextNumber(-0.1, 0.1), h + hasard:NextNumber(-0.08, 0.08), 0.014, hasard:NextNumber(0.06, 0.1), s.couleur2,
				{ rotation = hasard:NextNumber(-50, 50), plat = true })
		end
	end
	bande(p, z, -0.02, 0.014, s.couleur2)
end

MOTIFS.rayons = function(p, z, s)
	for k = 0, 6 do
		local a = 0.25 + k / 6 * (math.pi - 0.5)
		local x1, y1 = point(a, 0.95)
		local x2, y2 = point(a, 0.2)
		trait(p, z, x1, y1, x2, y2, 0.014, s.couleur2, 0.15)
	end
end

-- l'anneau : la moitié arrière passe derrière l'œuf, la moitié avant devant
MOTIFS.anneau = function(p, z, s, zArriere)
	local c = s.couleur3 or s.couleur2
	local n = 28
	for k = 0, n - 1 do
		local a1, a2 = k / n * math.pi * 2, (k + 1) / n * math.pi * 2
		local function pos(a)
			local x = 0.5 + math.cos(a) * 0.47
			local y = 0.52 + math.sin(a) * 0.1 - math.cos(a) * 0.08
			return x, y
		end
		local x1, y1 = pos(a1)
		local x2, y2 = pos(a2)
		local devant = math.sin((a1 + a2) / 2) > 0
		trait(p, devant and z + 4 or zArriere, x1, y1, x2, y2, 0.022, c, 0.1)
	end
end

-- parent : un cadre (carré de préférence). style : la table « style » d'un œuf de Config ou sa clé.
-- Renvoie le cadre de l'œuf (qui remplit le parent).
-- Dessin plat façon dessin animé : bord parfaitement lisse, ombrage en aplats doux, reflets qui s'estompent.
function Oeuf2D.dessinerPlat(parent, style, z)
	z = z or 1
	if typeof(style) == "string" then
		local Config = require(script.Parent:WaitForChild("Config"))
		local infos = Config.oeufInfos(style)
		style = infos and infos.style
	end
	style = style or { couleur = Color3.fromRGB(245, 236, 214), motifs = { "taches" }, couleur2 = Color3.fromRGB(170, 120, 80) }
	local couleur = style.couleur

	local zone = Instance.new("Frame")
	zone.Name = "Oeuf2D"
	zone.BackgroundTransparency = 1
	zone.AnchorPoint = Vector2.new(0.5, 0.5)
	zone.Position = UDim2.fromScale(0.5, 0.5)
	zone.Size = UDim2.fromScale(1, 1)
	zone.ZIndex = z
	zone.Parent = parent
	local carre = Instance.new("UIAspectRatioConstraint")
	carre.Parent = zone

	local transparent = (style.transparence or 0) > 0 or style.matiere == "Glass" or style.matiere == "ForceField"
	local brillant = transparent or style.matiere == "Metal"
	local motifs = style.motifs or {}

	-- lueur douce derrière et ombre au sol
	local halo = cadre(zone, z, couleur:Lerp(BLANC, 0.55), 0.82)
	halo.AnchorPoint = Vector2.new(0.5, 0.5)
	halo.Position = UDim2.fromScale(0.5, 0.49)
	halo.Size = UDim2.fromScale(LARGEUR * 1.45, LARGEUR * 1.45)
	rond(halo)
	local ombre = cadre(zone, z, NOIR, 0.78)
	ombre.AnchorPoint = Vector2.new(0.5, 0.5)
	ombre.Position = UDim2.fromScale(0.52, 0.5 + DEMI_H + 0.005)
	ombre.Size = UDim2.fromScale(LARGEUR * 0.85, 0.05)
	rond(ombre)

	-- coquille : contour foncé, côté ombre, teinte principale, côté lumière (aplats emboîtés)
	local teinte = transparent and couleur:Lerp(BLANC, 0.25) or couleur
	silhouette(zone, z + 1, couleur:Lerp(NOIR, 0.6), 1.055)
	silhouette(zone, z + 2, teinte:Lerp(NOIR, 0.24), 1)
	silhouette(zone, z + 3, teinte, 0.93, 0, -0.018, -0.013)
	silhouette(zone, z + 4, teinte:Lerp(BLANC, 0.17), 0.66, 0, -0.06, -0.075)

	local zMotifs = z + 6
	if table.find(motifs, "coeur") then
		if transparent then
			-- verre : le cœur se voit à travers
			MOTIFS.coeur(zone, zMotifs, style)
		else
			-- coquille opaque : on voit juste une lueur au milieu
			douce(zone, zMotifs, style.couleur3 or style.couleur2, 0.5, 0.53, LARGEUR * 0.55, DEMI_H * 0.8, 0, 0.5)
		end
	end
	for _, nom in motifs do
		if nom ~= "coeur" and MOTIFS[nom] then
			MOTIFS[nom](zone, zMotifs + 1, style, z + 1)
		end
	end

	-- ombre douce sur le côté droit (par-dessus les motifs, pour qu'eux aussi aient du volume)
	douce(zone, zMotifs + 6, NOIR, 0.5 + LARGEUR * 0.3, 0.5 + DEMI_H * 0.12, LARGEUR * 0.16, DEMI_H * 1.1, -6, 0.16)
	-- lumière renvoyée par le sol, en bas à gauche
	douce(zone, zMotifs + 6, BLANC, 0.5 - LARGEUR * 0.27, 0.5 + DEMI_H * 0.55, LARGEUR * 0.08, DEMI_H * 0.42, -32, 0.35)
	-- grand reflet qui s'estompe, en haut à gauche, et un petit point de lumière
	douce(zone, zMotifs + 7, BLANC, 0.5 - LARGEUR * 0.19, 0.5 - DEMI_H * 0.42, LARGEUR * 0.15, DEMI_H * 0.5, 22, brillant and 0.9 or 0.7)
	local point = cadre(zone, zMotifs + 8, BLANC, brillant and 0 or 0.15)
	point.AnchorPoint = Vector2.new(0.5, 0.5)
	point.Position = UDim2.fromScale(0.5 - LARGEUR * 0.05, 0.5 - DEMI_H * 0.76)
	point.Size = UDim2.fromScale(LARGEUR * 0.065, LARGEUR * 0.065)
	rond(point)

	-- petites étoiles de brillance autour des œufs en métal ou en verre
	if brillant then
		local brille = Random.new(31)
		for k = 1, 3 do
			local x = 0.5 + (k == 2 and -1 or 1) * LARGEUR * brille:NextNumber(0.5, 0.62)
			local y = 0.5 - DEMI_H * brille:NextNumber(-0.2, 0.75)
			local t = brille:NextNumber(0.05, 0.08)
			for _, dim in { { t * 0.2, t }, { t, t * 0.2 } } do
				local e = cadre(zone, zMotifs + 9, BLANC, 0.05)
				e.AnchorPoint = Vector2.new(0.5, 0.5)
				e.Position = UDim2.fromScale(x, y)
				e.Size = UDim2.fromScale(dim[1], dim[2])
				rond(e)
			end
		end
	end
	return zone
end

-- Sur l'écran du joueur, l'œuf flotte doucement (petit mouvement de haut en bas).
local flottants = setmetatable({}, { __mode = "k" }) -- [cadre] = phase
local boucle = nil
local function faireFlotter(zone)
	flottants[zone] = math.random() * 6
	if boucle then
		return
	end
	boucle = game:GetService("RunService").RenderStepped:Connect(function()
		local t = os.clock()
		for f, phase in flottants do
			if f.Parent then
				f.Position = UDim2.fromScale(0.5, 0.5 + math.sin(t * 1.8 + phase) * 0.018)
			else
				flottants[f] = nil
			end
		end
	end)
end

function Oeuf2D.dessiner(parent, style, z)
	local zone = Oeuf2D.dessinerPlat(parent, style, z)
	local RunService = game:GetService("RunService")
	if RunService:IsClient() and not (parent:FindFirstAncestorWhichIsA("BillboardGui") or parent:FindFirstAncestorWhichIsA("SurfaceGui")) then
		faireFlotter(zone)
	end
	return zone
end

return Oeuf2D
