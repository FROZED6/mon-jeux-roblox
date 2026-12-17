-- Petits détails dans le ciel de jour : des vols d'oiseaux qui tournent tranquillement très haut au-dessus de la carte,
-- en battant des ailes de temps en temps puis en planant. Rien que pour l'écran du joueur (aucun effet sur le jeu).
-- La nuit (événement Nuit cosmique), ils disparaissent.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local VOLS = 4
local COULEUR_CORPS = Color3.fromRGB(70, 66, 78)
local COULEUR_VENTRE = Color3.fromRGB(235, 232, 225)

local dossier = Instance.new("Folder")
dossier.Name = "OiseauxDuCiel"
dossier.Parent = workspace

local function piece(nom, taille, couleur, parent)
	local p = Instance.new("Part")
	p.Name = nom
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Size = taille
	p.Color = couleur
	p.Parent = parent
	return p
end

-- un oiseau = un petit corps rond, une queue et deux ailes (qui tournent autour de l'épaule)
local function creerOiseau(parent, echelle)
	local corps = piece("Corps", Vector3.new(0.8, 0.8, 0.8) * echelle, COULEUR_CORPS, parent)
	corps.Shape = Enum.PartType.Ball
	local ventre = piece("Ventre", Vector3.new(0.6, 0.6, 0.6) * echelle, COULEUR_VENTRE, parent)
	ventre.Shape = Enum.PartType.Ball
	local tete = piece("Tete", Vector3.new(0.55, 0.55, 0.55) * echelle, COULEUR_CORPS, parent)
	tete.Shape = Enum.PartType.Ball
	local queue = piece("Queue", Vector3.new(0.6, 0.1, 0.7) * echelle, COULEUR_CORPS, parent)
	local aileG = piece("AileG", Vector3.new(1.9, 0.08, 0.8) * echelle, COULEUR_CORPS, parent)
	local aileD = piece("AileD", Vector3.new(1.9, 0.08, 0.8) * echelle, COULEUR_CORPS, parent)
	return { corps = corps, ventre = ventre, tete = tete, queue = queue, aileG = aileG, aileD = aileD, echelle = echelle }
end

local function placerOiseau(o, cf, battement)
	local e = o.echelle
	o.corps.CFrame = cf
	o.ventre.CFrame = cf * CFrame.new(0, -0.15 * e, 0.05 * e)
	o.tete.CFrame = cf * CFrame.new(0, 0.12 * e, -0.55 * e)
	o.queue.CFrame = cf * CFrame.new(0, 0.05 * e, 0.6 * e) * CFrame.Angles(math.rad(-8), 0, 0)
	o.aileG.CFrame = cf * CFrame.new(-0.3 * e, 0.15 * e, 0) * CFrame.Angles(0, 0, battement) * CFrame.new(-0.95 * e, 0, 0)
	o.aileD.CFrame = cf * CFrame.new(0.3 * e, 0.15 * e, 0) * CFrame.Angles(0, 0, -battement) * CFrame.new(0.95 * e, 0, 0)
end

local hasard = Random.new()
local vols = {}
for v = 1, VOLS do
	local modele = Instance.new("Model")
	modele.Name = "Vol" .. v
	modele.Parent = dossier
	local vol = {
		modele = modele,
		centre = Vector3.new(hasard:NextNumber(-220, 220), hasard:NextNumber(95, 150), hasard:NextNumber(-220, 220)),
		rayon = hasard:NextNumber(90, 220),
		vitesse = hasard:NextNumber(0.035, 0.06) * (hasard:NextNumber() < 0.5 and -1 or 1),
		phase = hasard:NextNumber(0, math.pi * 2),
		oiseaux = {},
	}
	for k = 1, hasard:NextInteger(3, 6) do
		-- en V : chaque oiseau un peu en arrière et sur le côté du premier
		local rang = math.floor(k / 2)
		local cote = (k % 2 == 0) and 1 or -1
		table.insert(vol.oiseaux, {
			oiseau = creerOiseau(modele, hasard:NextNumber(1.1, 1.5)),
			decalage = Vector3.new(cote * rang * 3.2, hasard:NextNumber(-0.8, 0.8), rang * 3.6),
			rythme = hasard:NextNumber(0.85, 1.15),
			tempsDecale = hasard:NextNumber(0, 3),
		})
	end
	table.insert(vols, vol)
end

local visibles = true
RunService.RenderStepped:Connect(function()
	-- la nuit, plus d'oiseaux
	local jour = Lighting.ClockTime > 6.5 and Lighting.ClockTime < 18
	if jour ~= visibles then
		visibles = jour
		dossier.Parent = jour and workspace or nil
	end
	if not jour then
		return
	end
	local t = os.clock()
	for _, vol in vols do
		local a = vol.phase + t * vol.vitesse
		local sens = vol.vitesse > 0 and 1 or -1
		local position = vol.centre + Vector3.new(math.cos(a) * vol.rayon, math.sin(t * 0.3 + vol.phase) * 6, math.sin(a) * vol.rayon)
		local devant = Vector3.new(-math.sin(a), 0, math.cos(a)) * sens
		-- un peu penché vers l'intérieur du virage
		local base = CFrame.lookAt(position, position + devant) * CFrame.Angles(0, 0, math.rad(12) * sens)
		for _, o in vol.oiseaux do
			-- quelques battements, puis on plane
			local cycle = (t * o.rythme + o.tempsDecale) % 4
			local battement = cycle < 1.6 and math.sin(cycle * math.pi * 5) * 0.75 or math.rad(8)
			placerOiseau(o.oiseau, base * CFrame.new(o.decalage), battement)
		end
	end
end)
