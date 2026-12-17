-- Modèle 3D d'un œuf, différent pour chaque œuf de la boutique :
-- basique (crème tacheté), bronze, argent, or, diamant, obsidienne, plasma.
-- Utilisé dans les mains du joueur, sur les étagères du stand et dans la boutique (image 3D).
local ModelesOeufs = {}

-- apparence de chaque matière
local STYLES = {
	basique = { couleur = Color3.fromRGB(245, 236, 214), matiere = Enum.Material.SmoothPlastic, taches = Color3.fromRGB(170, 120, 80) },
	bronze = { couleur = Color3.fromRGB(190, 118, 60), matiere = Enum.Material.Metal, reflet = 0.1, bande = Color3.fromRGB(120, 70, 35), rivets = true },
	argent = { couleur = Color3.fromRGB(205, 210, 218), matiere = Enum.Material.Metal, reflet = 0.25, bande = Color3.fromRGB(140, 146, 156), rivets = true },
	["or"] = { couleur = Color3.fromRGB(250, 196, 60), matiere = Enum.Material.Metal, reflet = 0.3, bande = Color3.fromRGB(200, 140, 30), gemme = Color3.fromRGB(230, 40, 70) },
	diamant = { couleur = Color3.fromRGB(170, 235, 255), matiere = Enum.Material.Glass, transparence = 0.2, reflet = 0.35, coeur = Color3.fromRGB(200, 245, 255), facettes = true },
	obsidienne = { couleur = Color3.fromRGB(32, 24, 40), matiere = Enum.Material.Basalt, fissures = Color3.fromRGB(190, 80, 255) },
	plasma = { couleur = Color3.fromRGB(200, 80, 255), matiere = Enum.Material.ForceField, coeur = Color3.fromRGB(255, 120, 230), anneau = Color3.fromRGB(120, 230, 255) },
}

local function piece(modele, nom, taille, cf, couleur, matiere, ancre, ovale)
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
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if ovale then
		local forme = Instance.new("SpecialMesh")
		forme.MeshType = Enum.MeshType.Sphere
		forme.Parent = p
	end
	p.Parent = modele
	return p
end

-- point à la surface de l'œuf (angle autour, hauteur de -1 en bas à 1 en haut)
local function surface(e, angle, hauteur, decalage)
	local rayon = (hauteur < 0 and 0.5 or 0.5 - hauteur * 0.08) * math.sqrt(1 - hauteur * hauteur) * e
	local y = hauteur * (hauteur < 0 and 0.58 or 0.72) * e
	local d = Vector3.new(math.cos(angle), 0, math.sin(angle))
	return d * (rayon + (decalage or 0)) + Vector3.new(0, y, 0), d
end

-- cle : clé de l'œuf dans Config.OEUFS (ou nom d'un style). echelle : hauteur de l'œuf en studs.
-- Renvoie le modèle ; sa pièce « Coeur » est au centre.
function ModelesOeufs.creer(styleNom, echelle, origine, ancre)
	local style = STYLES[styleNom] or STYLES.basique
	local e = echelle / 1.3
	origine = origine or CFrame.new()
	local modele = Instance.new("Model")
	modele.Name = "Oeuf"

	local coeur = piece(modele, "Coeur", Vector3.new(0.4, 0.4, 0.4) * e, origine, style.couleur, Enum.Material.SmoothPlastic, ancre)
	coeur.Transparency = 1
	modele.PrimaryPart = coeur

	-- la coquille : un bas bien rond et un haut plus étroit, ça donne la vraie forme d'un œuf
	local bas = piece(modele, "Coquille", Vector3.new(1, 1.16, 1) * e, origine * CFrame.new(0, -0.1 * e, 0), style.couleur, style.matiere, ancre, true)
	local haut = piece(modele, "Coquille", Vector3.new(0.84, 1.3, 0.84) * e, origine * CFrame.new(0, 0.14 * e, 0), style.couleur, style.matiere, ancre, true)
	for _, p in { bas, haut } do
		p.Reflectance = style.reflet or 0
		p.Transparency = style.transparence or 0
	end

	if style.taches then
		local hasard = Random.new(7)
		for k = 1, 14 do
			local position, dehors = surface(e, hasard:NextNumber(0, math.pi * 2), hasard:NextNumber(-0.7, 0.85), -0.02 * e)
			local taille = hasard:NextNumber(0.07, 0.14) * e
			piece(modele, "Tache", Vector3.new(taille, taille, 0.04 * e), origine * CFrame.lookAt(position, position + dehors), style.taches,
				Enum.Material.SmoothPlastic, ancre, true)
		end
	end
	if style.bande then
		-- bande en relief autour du milieu
		piece(modele, "Bande", Vector3.new(0.14 * e, 1.03 * e, 1.03 * e), origine * CFrame.new(0, -0.05 * e, 0) * CFrame.Angles(0, 0, math.rad(90)),
			style.bande, Enum.Material.Metal, ancre).Shape = Enum.PartType.Cylinder
		if style.rivets then
			for k = 0, 7 do
				local a = k / 8 * math.pi * 2
				piece(modele, "Rivet", Vector3.new(0.07, 0.07, 0.07) * e, origine * CFrame.new(math.cos(a) * 0.52 * e, -0.05 * e, math.sin(a) * 0.52 * e),
					style.couleur:Lerp(Color3.new(1, 1, 1), 0.3), Enum.Material.Metal, ancre).Shape = Enum.PartType.Ball
			end
		end
		if style.gemme then
			for k = 0, 3 do
				local a = k / 4 * math.pi * 2
				local position = Vector3.new(math.cos(a) * 0.53 * e, -0.05 * e, math.sin(a) * 0.53 * e)
				piece(modele, "Gemme", Vector3.new(0.16, 0.16, 0.08) * e, origine * CFrame.lookAt(position, position * 2) * CFrame.Angles(0, 0, math.rad(45)),
					style.gemme, Enum.Material.Glass, ancre)
			end
			-- petite couronne de pointes dorées au sommet
			for k = 0, 4 do
				local a = k / 5 * math.pi * 2
				piece(modele, "Pointe", Vector3.new(0.08, 0.2, 0.08) * e, origine * CFrame.new(math.cos(a) * 0.14 * e, 0.88 * e, math.sin(a) * 0.14 * e),
					style.bande, Enum.Material.Metal, ancre, true)
			end
		end
	end
	if style.facettes then
		-- lignes de taille brillantes, comme une pierre précieuse
		for k = 0, 5 do
			local a = k / 6 * math.pi * 2
			piece(modele, "Facette", Vector3.new(0.03 * e, 1.25 * e, 0.03 * e), origine * CFrame.new(math.cos(a) * 0.47 * e, 0, math.sin(a) * 0.47 * e),
				Color3.new(1, 1, 1), Enum.Material.Neon, ancre).Transparency = 0.5
		end
	end
	if style.fissures then
		-- fissures lumineuses
		local hasard = Random.new(3)
		for k = 1, 7 do
			local position, dehors = surface(e, k / 7 * math.pi * 2 + hasard:NextNumber(-0.3, 0.3), hasard:NextNumber(-0.5, 0.6), 0)
			piece(modele, "Fissure", Vector3.new(0.035 * e, hasard:NextNumber(0.25, 0.45) * e, 0.04 * e),
				origine * CFrame.lookAt(position, position + dehors) * CFrame.Angles(0, 0, hasard:NextNumber(-0.7, 0.7)), style.fissures, Enum.Material.Neon, ancre)
		end
	end
	if style.coeur then
		-- un cœur lumineux à l'intérieur
		piece(modele, "Lumiere", Vector3.new(0.55, 0.7, 0.55) * e, origine, style.coeur, Enum.Material.Neon, ancre, true).Transparency = 0.2
	end
	if style.anneau then
		-- anneau d'énergie qui entoure l'œuf
		local penche = origine * CFrame.Angles(math.rad(20), 0, math.rad(12))
		for k = 0, 17 do
			local a = k / 18 * math.pi * 2
			local position = Vector3.new(math.cos(a) * 0.78 * e, 0, math.sin(a) * 0.78 * e)
			local morceau = piece(modele, "Anneau", Vector3.new(0.05 * e, 0.05 * e, 0.3 * e),
				penche * CFrame.lookAt(position, position + Vector3.new(-math.sin(a), 0, math.cos(a))), style.anneau, Enum.Material.Neon, ancre)
			morceau.Transparency = 0.2
		end
	end

	local lueur = Instance.new("PointLight")
	lueur.Color = style.coeur or style.fissures or style.couleur
	lueur.Range = 3 * echelle
	lueur.Brightness = (style.coeur or style.fissures) and 1 or 0.3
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
