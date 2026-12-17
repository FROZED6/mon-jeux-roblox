-- Dessin 2D d'un œuf pour l'écran (boutique, barre du bas, sac).
-- Même forme et mêmes motifs que le modèle 3D (ModelesOeufs), mais en cadres plats : net et léger.
local ModelesOeufs = require(script.Parent:WaitForChild("ModelesOeufs"))
local profil = ModelesOeufs.profil

local Oeuf2D = {}

local BLANC = Color3.new(1, 1, 1)
local NOIR = Color3.new(0, 0, 0)
local TRANCHES = 34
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

-- silhouette d'œuf faite de tranches (avec ombrage gauche-droite et haut-bas)
local function silhouette(parent, z, couleur, echelle, transparence, plat)
	echelle = echelle or 1
	for i = 0, TRANCHES - 1 do
		local h1 = 1 - i / TRANCHES * 2
		local h2 = 1 - (i + 1) / TRANCHES * 2
		local h = (h1 + h2) / 2
		local r = math.max(profil(h1), profil(h2), profil(h)) * LARGEUR * echelle
		local f = cadre(parent, z, couleur, transparence)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5 - h * DEMI_H * echelle)
		f.Size = UDim2.fromScale(r * 2, (h1 - h2) * DEMI_H * echelle + 0.004)
		rond(f, UDim.new(0.5, 0))
		if not plat then
			-- clair en haut, plus sombre en bas ; reflet à gauche, ombre à droite
			local teinte = couleur:Lerp(BLANC, math.max(0, h) * 0.18):Lerp(NOIR, math.max(0, -h) * 0.22)
			f.BackgroundColor3 = BLANC
			local d = Instance.new("UIGradient")
			d.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, teinte:Lerp(NOIR, 0.12)),
				ColorSequenceKeypoint.new(0.3, teinte:Lerp(BLANC, 0.28)),
				ColorSequenceKeypoint.new(0.62, teinte),
				ColorSequenceKeypoint.new(1, teinte:Lerp(NOIR, 0.42)),
			})
			d.Parent = f
		end
	end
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
	silhouette(conteneur, z, c, 0.62, 0.35, true)
	silhouette(conteneur, z, BLANC, 0.3, 0.55, true)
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
-- Version pour l'écran du joueur : le VRAI œuf 3D (le même que dans la boutique) rendu dans un petit cadre,
-- avec la lumière, les reflets et le volume, et qui se balance doucement. (Sur le serveur, ou si le rendu 3D
-- n'est pas possible, on garde le dessin plat.)
local balances = setmetatable({}, { __mode = "k" }) -- [modèle] = { pivot, phase }
local boucleBalance = nil
local function demarrerBalance()
	if boucleBalance then
		return
	end
	boucleBalance = game:GetService("RunService").RenderStepped:Connect(function()
		local t = os.clock()
		for modele, infos in balances do
			if modele.Parent then
				modele:PivotTo(infos.pivot * CFrame.Angles(0, math.sin(t * 0.9 + infos.phase) * 0.35, math.sin(t * 1.7 + infos.phase) * 0.05))
			else
				balances[modele] = nil
			end
		end
	end)
end

function Oeuf2D.dessiner(parent, style, z)
	local RunService = game:GetService("RunService")
	if RunService:IsClient() and not (parent:FindFirstAncestorWhichIsA("BillboardGui") or parent:FindFirstAncestorWhichIsA("SurfaceGui")) then
		local ok, vue = pcall(function()
			local styleOeuf = style
			if typeof(styleOeuf) == "string" then
				local Config = require(script.Parent:WaitForChild("Config"))
				styleOeuf = Config.OEUFS[styleOeuf] and Config.OEUFS[styleOeuf].style
			end
			local cadreVue = Instance.new("ViewportFrame")
			cadreVue.Name = "Oeuf2D"
			cadreVue.AnchorPoint = Vector2.new(0.5, 0.5)
			cadreVue.Position = UDim2.fromScale(0.5, 0.5)
			cadreVue.Size = UDim2.fromScale(1, 1)
			cadreVue.BackgroundTransparency = 1
			cadreVue.ZIndex = z or 1
			cadreVue.Ambient = Color3.fromRGB(175, 175, 190)
			cadreVue.LightColor = Color3.fromRGB(255, 252, 245)
			cadreVue.LightDirection = Vector3.new(-0.8, -1.2, -1)
			Instance.new("UIAspectRatioConstraint").Parent = cadreVue
			local oeuf = ModelesOeufs.creer(styleOeuf, 4)
			for _, d in oeuf:GetDescendants() do
				if d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Beam") or d:IsA("Trail") then
					d:Destroy()
				end
			end
			local pivot = CFrame.Angles(0, math.rad(-18), 0)
			oeuf:PivotTo(pivot)
			oeuf.Parent = cadreVue
			local camera = Instance.new("Camera")
			camera.FieldOfView = 30
			local cadreOeuf, tailleOeuf = oeuf:GetBoundingBox()
			local distance = (tailleOeuf.Y / 2) / math.tan(math.rad(15)) * 1.12
			camera.CFrame = CFrame.lookAt(cadreOeuf.Position + Vector3.new(0, tailleOeuf.Y * 0.08, -distance), cadreOeuf.Position)
			camera.Parent = cadreVue
			cadreVue.CurrentCamera = camera
			-- ombre douce sous l'œuf
			local ombre = cadre(cadreVue, (z or 1), NOIR, 0.75)
			ombre.AnchorPoint = Vector2.new(0.5, 0.5)
			ombre.Position = UDim2.fromScale(0.52, 0.95)
			ombre.Size = UDim2.fromScale(0.5, 0.06)
			rond(ombre)
			balances[oeuf] = { pivot = pivot, phase = math.random() * 6 }
			demarrerBalance()
			cadreVue.Parent = parent
			return cadreVue
		end)
		if ok and vue then
			return vue
		end
	end
	return Oeuf2D.dessinerPlat(parent, style, z)
end

function Oeuf2D.dessinerPlat(parent, style, z)
	z = z or 1
	if typeof(style) == "string" then
		local Config = require(script.Parent:WaitForChild("Config"))
		style = Config.OEUFS[style] and Config.OEUFS[style].style
	end
	style = style or { couleur = Color3.fromRGB(245, 236, 214), motifs = { "taches" }, couleur2 = Color3.fromRGB(170, 120, 80) }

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

	-- ombre au sol
	local ombre = cadre(zone, z, NOIR, 0.7)
	ombre.AnchorPoint = Vector2.new(0.5, 0.5)
	ombre.Position = UDim2.fromScale(0.52, 0.5 + DEMI_H + 0.01)
	ombre.Size = UDim2.fromScale(LARGEUR * 0.9, 0.06)
	rond(ombre)

	local transparent = (style.transparence or 0) > 0 or style.matiere == "Glass" or style.matiere == "ForceField"
	local motifs = style.motifs or {}
	local zCoque = z + 2
	-- contour foncé tout autour (style dessin animé) et lueur douce derrière
	local halo = cadre(zone, z, style.couleur:Lerp(BLANC, 0.5), 0.8)
	halo.AnchorPoint = Vector2.new(0.5, 0.5)
	halo.Position = UDim2.fromScale(0.5, 0.48)
	halo.Size = UDim2.fromScale(LARGEUR * 1.55, DEMI_H * 2.2)
	rond(halo)
	silhouette(zone, z + 1, style.couleur:Lerp(NOIR, 0.62), 1.055, 0, true)
	if transparent and table.find(motifs, "coeur") then
		-- verre : le cœur se voit à travers
		silhouette(zone, zCoque, style.couleur, 1, 0.25)
		MOTIFS.coeur(zone, zCoque + 1, style)
	else
		silhouette(zone, zCoque, style.couleur, 1, 0)
		if table.find(motifs, "coeur") then
			-- coquille opaque : on voit juste une lueur au milieu
			local lueur = cadre(zone, zCoque + 1, style.couleur3 or style.couleur2, 0.55)
			lueur.AnchorPoint = Vector2.new(0.5, 0.5)
			lueur.Position = UDim2.fromScale(0.5, 0.52)
			lueur.Size = UDim2.fromScale(LARGEUR * 0.55, DEMI_H * 0.75)
			rond(lueur)
		end
	end
	for _, nom in motifs do
		if nom ~= "coeur" and MOTIFS[nom] then
			MOTIFS[nom](zone, zCoque + 2, style, z + 1)
		end
	end

	-- grain de la coquille : petits points à peine visibles
	local grain = Random.new(21)
	for _ = 1, 22 do
		local t = grain:NextNumber(0.008, 0.016)
		pastille(zone, zCoque + 1, grain:NextNumber(0.25, math.pi - 0.25), grain:NextNumber(-0.85, 0.85), t, t,
			style.couleur:Lerp(NOIR, 0.3), { transparence = 0.55 })
	end
	-- lumière renvoyée par le sol en bas, et ombre en croissant sur le côté droit
	local rebond = cadre(zone, zCoque + 5, style.couleur:Lerp(BLANC, 0.55), 0.6)
	rebond.AnchorPoint = Vector2.new(0.5, 0.5)
	rebond.Position = UDim2.fromScale(0.5, 0.5 + DEMI_H * 0.8)
	rebond.Size = UDim2.fromScale(LARGEUR * 0.5, DEMI_H * 0.1)
	rond(rebond)
	local croissant = cadre(zone, zCoque + 5, NOIR, 0.82)
	croissant.AnchorPoint = Vector2.new(0.5, 0.5)
	croissant.Position = UDim2.fromScale(0.5 + LARGEUR * 0.3, 0.5 + DEMI_H * 0.15)
	croissant.Size = UDim2.fromScale(LARGEUR * 0.18, DEMI_H * 0.9)
	croissant.Rotation = -8
	rond(croissant)
	-- liseré de lumière sur le bord gauche
	local lisere = cadre(zone, zCoque + 5, BLANC, 0.6)
	lisere.AnchorPoint = Vector2.new(0.5, 0.5)
	lisere.Position = UDim2.fromScale(0.5 - LARGEUR * 0.4, 0.5 + DEMI_H * 0.05)
	lisere.Size = UDim2.fromScale(LARGEUR * 0.05, DEMI_H * 0.9)
	lisere.Rotation = 6
	rond(lisere)
	-- étincelles autour des œufs brillants (métal, verre)
	if transparent or style.matiere == "Metal" then
		local brille = Random.new(31)
		for k = 1, 3 do
			local x = 0.5 + (k == 2 and -1 or 1) * LARGEUR * brille:NextNumber(0.52, 0.66)
			local y = 0.5 - DEMI_H * brille:NextNumber(-0.2, 0.75)
			local t = brille:NextNumber(0.05, 0.08)
			for _, dim in { { t * 0.22, t }, { t, t * 0.22 } } do
				local e = cadre(zone, zCoque + 7, BLANC, 0.05)
				e.AnchorPoint = Vector2.new(0.5, 0.5)
				e.Position = UDim2.fromScale(x, y)
				e.Size = UDim2.fromScale(dim[1], dim[2])
				rond(e)
			end
		end
	end
	-- reflet brillant en haut à gauche
	local reflet = cadre(zone, zCoque + 6, BLANC, 0.35)
	reflet.AnchorPoint = Vector2.new(0.5, 0.5)
	reflet.Position = UDim2.fromScale(0.5 - LARGEUR * 0.22, 0.5 - DEMI_H * 0.45)
	reflet.Size = UDim2.fromScale(LARGEUR * 0.14, DEMI_H * 0.34)
	reflet.Rotation = 18
	rond(reflet)
	local petit = cadre(zone, zCoque + 6, BLANC, 0.2)
	petit.AnchorPoint = Vector2.new(0.5, 0.5)
	petit.Position = UDim2.fromScale(0.5 - LARGEUR * 0.12, 0.5 - DEMI_H * 0.75)
	petit.Size = UDim2.fromScale(LARGEUR * 0.06, LARGEUR * 0.06)
	rond(petit)
	return zone
end

return Oeuf2D
