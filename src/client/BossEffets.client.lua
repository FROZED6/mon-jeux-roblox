-- Les beaux effets des attaques du boss, dessinés par chaque joueur (le serveur dit seulement quoi et où).
-- Arrivée fracassante, saut puis séisme avec fissures et rochers qui sortent du sol, pluie de cristaux qui éclatent,
-- laser qui se charge puis balaie le sol en le brûlant, onde d'énergie, rugissement, et grande explosion à sa mort.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sons = require(Shared:WaitForChild("Sons"))
local Effets = require(Shared:WaitForChild("Effets"))
local Config = require(Shared:WaitForChild("Config"))
local joueur = Players.LocalPlayer

local BLANC = Color3.new(1, 1, 1)
local FUMEE = "rbxasset://textures/particles/smoke_main.dds"
local ETINCELLE = "rbxasset://textures/particles/sparkles_main.dds"

local dossier = Instance.new("Folder")
dossier.Name = "EffetsBoss"
dossier.Parent = workspace

local function tween(o, duree, props, style, direction)
	local t = TweenService:Create(o, TweenInfo.new(duree, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local function piece(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	p.Parent = props.Parent or dossier
	return p
end

-- un point invisible pour y accrocher sons, particules et lumières
local function support(position, duree)
	local p = piece({ Name = "Support", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(position) })
	Debris:AddItem(p, duree or 4)
	return p
end

local function secouer(position, force, duree)
	if joueur:GetAttribute("ReglageSecousses") == false then
		return
	end
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local distance = (camera.CFrame.Position - position).Magnitude
	force *= math.clamp(1 - (distance - 30) / 150, 0, 1)
	if force <= 0.05 then
		return
	end
	local fin = os.clock() + duree
	local connexion
	connexion = RunService.RenderStepped:Connect(function()
		local reste = fin - os.clock()
		if reste <= 0 then
			connexion:Disconnect()
			return
		end
		local f = force * reste / duree
		camera.CFrame *= CFrame.Angles(math.rad((math.random() - 0.5) * f), math.rad((math.random() - 0.5) * f), math.rad((math.random() - 0.5) * f * 0.4))
	end)
end

local function eclair(position, couleur, portee, duree)
	local s = support(position, duree + 0.1)
	local l = Instance.new("PointLight")
	l.Color = couleur
	l.Range = portee
	l.Brightness = 4
	l.Shadows = false
	l.Parent = s
	tween(l, duree, { Brightness = 0 })
end

-- anneau qui s'élargit au ras du sol
local function anneau(centre, rayon, couleur, duree, epaisseur, transparence)
	local a = piece({ Name = "Anneau", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Color = couleur, Transparency = transparence or 0.2,
		Size = Vector3.new(epaisseur or 0.5, 4, 4), CFrame = CFrame.new(centre + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, 0, math.rad(90)) })
	tween(a, duree, { Size = Vector3.new(0.1, rayon * 2, rayon * 2), Transparency = 1 }, Enum.EasingStyle.Quart)
	Debris:AddItem(a, duree + 0.1)
end

-- sphère d'énergie qui gonfle et s'efface
local function bulle(centre, taille, couleur, duree, matiere)
	local b = piece({ Name = "Bulle", Shape = Enum.PartType.Ball, Material = matiere or Enum.Material.ForceField, Color = couleur, Transparency = 0,
		Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(centre) })
	tween(b, duree, { Size = Vector3.new(taille, taille, taille), Transparency = 1 }, Enum.EasingStyle.Quart)
	Debris:AddItem(b, duree + 0.1)
end

-- poussière qui part en cercle tout autour, au ras du sol
local function poussiereEnRond(centre, rayon, nombre, couleur)
	local s = piece({ Name = "Poussiere", Size = Vector3.new(rayon * 0.3, 0.5, rayon * 0.3), Transparency = 1,
		CFrame = CFrame.new(centre + Vector3.new(0, 1, 0)) })
	Debris:AddItem(s, 3)
	local e = Instance.new("ParticleEmitter")
	e.Texture = FUMEE
	e.Shape = Enum.ParticleEmitterShape.Cylinder
	e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	e.Color = ColorSequence.new(couleur or Color3.fromRGB(200, 185, 160))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 9) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.9, 1.6)
	e.Speed = NumberRange.new(rayon * 0.6, rayon * 1.1)
	e.Drag = 3
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-40, 40)
	e.Acceleration = Vector3.new(0, 2, 0)
	e.Rate = 0
	e.Parent = s
	e:Emit(nombre)
end

-- étincelles colorées
local function etincelles(position, couleur, nombre, vitesse)
	local s = support(position, 2)
	local e = Instance.new("ParticleEmitter")
	e.Texture = ETINCELLE
	e.Color = ColorSequence.new(BLANC, couleur)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(0.4, 0.9)
	e.Speed = NumberRange.new(vitesse * 0.5, vitesse)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Drag = 2
	e.Acceleration = Vector3.new(0, -20, 0)
	e.Rate = 0
	e.Parent = s
	e:Emit(nombre)
end

-- morceaux (rochers ou cristaux) projetés en l'air qui retombent et s'effacent
local function projeter(position, nombre, force, couleur, cristal)
	for _ = 1, nombre do
		local t = (cristal and 0.6 or 0.8) + math.random() * (cristal and 0.9 or 1.6)
		local morceau = piece({
			Name = "Morceau",
			Material = cristal and Enum.Material.Glass or Enum.Material.Slate,
			Color = cristal and couleur:Lerp(BLANC, math.random() * 0.4) or Color3.fromRGB(125, 115, 105):Lerp(Color3.fromRGB(85, 78, 72), math.random()),
			Transparency = cristal and 0.15 or 0,
			Size = cristal and Vector3.new(t * 0.45, t * 1.4, t * 0.45) or Vector3.new(t, t * 0.75, t * 0.9),
			CFrame = CFrame.new(position),
		})
		local angle = math.random() * math.pi * 2
		local vitesse = Vector3.new(math.cos(angle), 0, math.sin(angle)) * force * (0.4 + math.random() * 0.6) + Vector3.new(0, force * (0.8 + math.random() * 0.7), 0)
		local tourne = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 16
		local debut = os.clock()
		local duree = 1.3 + math.random() * 0.4
		local lien
		lien = RunService.Heartbeat:Connect(function()
			local dt = os.clock() - debut
			if dt > duree then
				lien:Disconnect()
				morceau:Destroy()
				return
			end
			local y = vitesse.Y * dt - 45 * dt * dt
			local p = Vector3.new(position.X + vitesse.X * dt, math.max(position.Y + y, 0.3), position.Z + vitesse.Z * dt)
			morceau.CFrame = CFrame.new(p) * CFrame.Angles(tourne.X * dt, tourne.Y * dt, tourne.Z * dt)
			if dt > duree - 0.35 then
				morceau.Transparency = math.max(morceau.Transparency, (dt - (duree - 0.35)) / 0.35)
			end
		end)
	end
end

-- fissures sombres qui partent du centre, avec une lueur de la couleur du boss dedans
local function fissures(centre, rayon, couleur, nombre)
	local sol = centre.Y + 0.12
	for k = 1, nombre do
		local angle = k / nombre * math.pi * 2 + (math.random() - 0.5) * 0.4
		local x, z = centre.X, centre.Z
		local longueurTotale = rayon * (0.55 + math.random() * 0.45)
		local morceaux = 3
		for m = 1, morceaux do
			angle += (math.random() - 0.5) * 0.6
			local l = longueurTotale / morceaux
			local x2, z2 = x + math.cos(angle) * l, z + math.sin(angle) * l
			local milieu = Vector3.new((x + x2) / 2, sol, (z + z2) / 2)
			local largeur = (1.3 - m * 0.3) * (rayon / 30)
			local cf = CFrame.lookAt(milieu, Vector3.new(x2, sol, z2))
			local creux = piece({ Name = "Fissure", Material = Enum.Material.Slate, Color = Color3.fromRGB(45, 38, 34), Size = Vector3.new(largeur, 0.12, l + 0.4), CFrame = cf })
			local lueur = piece({ Name = "LueurFissure", Material = Enum.Material.Neon, Color = couleur, Size = Vector3.new(largeur * 0.35, 0.14, l + 0.2), CFrame = cf * CFrame.new(0, 0.02, 0) })
			task.delay(2.2 + math.random() * 0.6, function()
				tween(creux, 1.2, { Transparency = 1 })
				tween(lueur, 0.8, { Transparency = 1 })
			end)
			Debris:AddItem(creux, 4.2)
			Debris:AddItem(lueur, 4.2)
			x, z = x2, z2
		end
	end
end

-- rochers pointus qui jaillissent du sol en cercle, puis y retournent
local function pics(centre, rayon, couleur, nombre)
	for k = 1, nombre do
		local angle = k / nombre * math.pi * 2 + math.random() * 0.3
		local r = rayon * (0.45 + math.random() * 0.5)
		local base = Vector3.new(centre.X + math.cos(angle) * r, centre.Y, centre.Z + math.sin(angle) * r)
		local h = 4 + math.random() * 5
		local pic = piece({ Name = "Pic", Material = Enum.Material.Slate, Color = Color3.fromRGB(120, 110, 102), Size = Vector3.new(h * 0.45, h, h * 0.45),
			CFrame = CFrame.new(base - Vector3.new(0, h, 0)) * CFrame.Angles(math.random() * 0.5 - 0.25, math.random() * 6, math.random() * 0.5 - 0.25) })
		local cristal = piece({ Name = "PicCristal", Material = Enum.Material.Glass, Color = couleur, Transparency = 0.1, Size = Vector3.new(h * 0.22, h * 0.6, h * 0.22),
			CFrame = pic.CFrame * CFrame.new(0, h * 0.35, 0) })
		local monte = pic.CFrame + Vector3.new(0, h * 0.85, 0)
		task.delay(k * 0.015, function()
			tween(pic, 0.18, { CFrame = monte }, Enum.EasingStyle.Back)
			tween(cristal, 0.18, { CFrame = monte * CFrame.new(0, h * 0.35, 0) }, Enum.EasingStyle.Back)
			task.delay(1.4 + math.random() * 0.4, function()
				tween(pic, 0.6, { CFrame = monte - Vector3.new(0, h, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				tween(cristal, 0.6, { CFrame = (monte - Vector3.new(0, h, 0)) * CFrame.new(0, h * 0.35, 0), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end)
		end)
		Debris:AddItem(pic, 2.8)
		Debris:AddItem(cristal, 2.8)
	end
end

-- tête du boss (environ) : haut de sa boîte, un peu vers l'avant
local function teteDe(modele)
	if not (modele and modele.Parent) then
		return nil
	end
	local cf, taille = modele:GetBoundingBox()
	local racine = modele.PrimaryPart
	local devant = racine and racine.CFrame.LookVector or cf.LookVector
	return cf.Position + Vector3.new(0, taille.Y * 0.3, 0) + Vector3.new(devant.X, 0, devant.Z).Unit * math.min(taille.X, taille.Z) * 0.35
end

local EFFETS = {}

EFFETS.arrivee = function(position, rayon, couleur)
	eclair(position + Vector3.new(0, 6, 0), couleur, 70, 1.2)
	anneau(position, rayon, couleur, 0.6, 0.8)
	anneau(position, rayon * 1.4, BLANC, 1.1, 0.3, 0.5)
	poussiereEnRond(position, rayon, 50)
	projeter(position + Vector3.new(0, 1, 0), 16, 26, couleur, false)
	fissures(position, rayon * 0.7, couleur, 10)
	secouer(position, 5, 0.9)
	local s = support(position, 4)
	task.delay(0.25, function()
		Sons.jouerSur(s, "BossEboulement")
	end)
end

EFFETS.envol = function(position, couleur, duree)
	task.delay(duree * 0.15, function()
		poussiereEnRond(position, 14, 18)
		anneau(position, 14, couleur, 0.5, 0.4, 0.4)
		Sons.jouerSur(support(position, 3), "BossEnvol")
	end)
end

EFFETS.seisme = function(position, rayon, couleur)
	eclair(position + Vector3.new(0, 4, 0), couleur, rayon * 1.6, 0.8)
	anneau(position, rayon, couleur, 0.45, 1)
	anneau(position, rayon * 1.15, BLANC, 0.8, 0.3, 0.45)
	bulle(position, rayon * 0.6, couleur, 0.4)
	poussiereEnRond(position, rayon, 40)
	projeter(position + Vector3.new(0, 1, 0), 12, 24, couleur, false)
	fissures(position, rayon, couleur, 12)
	pics(position, rayon, couleur, 14)
	secouer(position, 4, 0.7)
	local s = support(position, 4)
	task.delay(0.3, function()
		Sons.jouerSur(s, "BossEboulement")
	end)
end

EFFETS.pluie = function(points, couleur, delai, forme)
	local gelee = forme == "slime"
	local CHUTE = 0.55
	for i, cible in points do
		task.delay(math.max(0, delai - CHUTE) + (i % 3) * 0.02, function()
			local haut = cible + Vector3.new((math.random() - 0.5) * 20, 85, (math.random() - 0.5) * 20)
			local objet
			if gelee then
				objet = piece({ Name = "Gelee", Shape = Enum.PartType.Ball, Material = Enum.Material.Glass, Color = couleur, Transparency = 0.2,
					Size = Vector3.new(4, 4, 4), CFrame = CFrame.new(haut) })
			else
				objet = piece({ Name = "Cristal", Material = Enum.Material.Glass, Color = couleur, Transparency = 0.1,
					Size = Vector3.new(2.2, 5.5, 2.2), CFrame = CFrame.lookAt(haut, cible) * CFrame.Angles(math.rad(-90), 0, 0) })
				local coeur = piece({ Name = "CoeurCristal", Material = Enum.Material.Neon, Color = couleur:Lerp(BLANC, 0.4), Size = Vector3.new(0.9, 3.6, 0.9),
					CFrame = objet.CFrame, Parent = objet })
				local soudure = Instance.new("WeldConstraint")
				soudure.Part0 = objet
				soudure.Part1 = coeur
				soudure.Parent = objet
				coeur.Anchored = false
			end
			local a0 = Instance.new("Attachment")
			a0.Position = Vector3.new(0.9, 0, 0)
			a0.Parent = objet
			local a1 = Instance.new("Attachment")
			a1.Position = Vector3.new(-0.9, 0, 0)
			a1.Parent = objet
			local trainee = Instance.new("Trail")
			trainee.Attachment0 = a0
			trainee.Attachment1 = a1
			trainee.Lifetime = 0.25
			trainee.FaceCamera = true
			trainee.LightEmission = 1
			trainee.Color = ColorSequence.new(BLANC, couleur)
			trainee.Transparency = NumberSequence.new(0.2, 1)
			trainee.WidthScale = NumberSequence.new(1, 0.2)
			trainee.Parent = objet
			local l = Instance.new("PointLight")
			l.Color = couleur
			l.Range = 14
			l.Brightness = 2
			l.Parent = objet
			local arrivee = gelee and CFrame.new(cible + Vector3.new(0, 1.5, 0)) or CFrame.lookAt(cible + Vector3.new(0, 2, 0), cible + (cible - haut).Unit * 10) * CFrame.Angles(math.rad(-90), 0, 0)
			tween(objet, CHUTE, { CFrame = arrivee }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(CHUTE, function()
				objet:Destroy()
				anneau(cible, 9, couleur, 0.4, 0.5)
				etincelles(cible + Vector3.new(0, 1, 0), couleur, 14, 22)
				projeter(cible + Vector3.new(0, 1, 0), gelee and 0 or 7, 16, couleur, true)
				Effets.impact(cible + Vector3.new(0, 1.5, 0), couleur, true)
				-- flaque lumineuse qui reste un instant
				local flaque = piece({ Name = "Flaque", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Color = couleur, Transparency = 0.35,
					Size = Vector3.new(0.12, 7, 7), CFrame = CFrame.new(cible + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90)) })
				tween(flaque, 1.6, { Transparency = 1, Size = Vector3.new(0.12, 9, 9) })
				Debris:AddItem(flaque, 1.7)
				if gelee then
					poussiereEnRond(cible, 10, 10, couleur:Lerp(BLANC, 0.3))
				end
				if i <= 4 then
					Sons.jouerSur(support(cible, 3), gelee and "Mort" or "BossCristal")
					secouer(cible, 1.6, 0.3)
				end
			end)
		end)
	end
end

EFFETS.charge = function(modele, couleur, duree)
	local tete = teteDe(modele)
	if not tete then
		return
	end
	local s = support(tete, duree + 0.2)
	local orbe = piece({ Name = "Orbe", Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, Color = couleur:Lerp(BLANC, 0.3), Transparency = 0.1,
		Size = Vector3.new(0.5, 0.5, 0.5), CFrame = CFrame.new(tete) })
	local halo = piece({ Name = "HaloOrbe", Shape = Enum.PartType.Ball, Material = Enum.Material.ForceField, Color = couleur, Transparency = 0,
		Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(tete) })
	tween(orbe, duree, { Size = Vector3.new(5, 5, 5) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	tween(halo, duree, { Size = Vector3.new(10, 10, 10) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(orbe, duree + 0.05)
	Debris:AddItem(halo, duree + 0.05)
	-- l'énergie est aspirée vers l'orbe
	local aspire = piece({ Name = "Aspiration", Shape = Enum.PartType.Ball, Size = Vector3.new(22, 22, 22), Transparency = 1, CFrame = CFrame.new(tete) })
	Debris:AddItem(aspire, duree + 0.6)
	local e = Instance.new("ParticleEmitter")
	e.Texture = ETINCELLE
	e.Shape = Enum.ParticleEmitterShape.Sphere
	e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	e.Color = ColorSequence.new(BLANC, couleur)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1.2) })
	e.Lifetime = NumberRange.new(0.45, 0.6)
	e.Speed = NumberRange.new(18, 24)
	e.Rate = 90
	e.Parent = aspire
	task.delay(duree, function()
		e.Enabled = false
	end)
	local l = Instance.new("PointLight")
	l.Color = couleur
	l.Range = 6
	l.Brightness = 1
	l.Parent = s
	tween(l, duree, { Range = 30, Brightness = 5 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Sons.jouerSur(s, "BossCharge")
end

EFFETS.laser = function(modele, cf, longueur, largeur, couleur)
	local tete = teteDe(modele) or (cf.Position + Vector3.new(0, 12, 0))
	local sol = cf.Position.Y + 0.3
	local porteur = piece({ Name = "Laser", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(tete) })
	Debris:AddItem(porteur, 1.3)
	local depart = Instance.new("Attachment")
	depart.Parent = porteur
	local bout = Instance.new("Attachment")
	bout.Parent = porteur
	local function rayon(largeurRayon, couleurRayon, transparence, vitesse)
		local b = Instance.new("Beam")
		b.Attachment0 = depart
		b.Attachment1 = bout
		b.Width0 = largeurRayon * 0.6
		b.Width1 = largeurRayon
		b.Color = ColorSequence.new(couleurRayon)
		b.Transparency = NumberSequence.new(transparence)
		b.LightEmission = 1
		b.LightInfluence = 0
		b.FaceCamera = true
		b.Segments = 1
		if vitesse then
			b.Texture = ETINCELLE
			b.TextureMode = Enum.TextureMode.Wrap
			b.TextureLength = 6
			b.TextureSpeed = vitesse
		end
		b.Parent = porteur
		return b
	end
	local exterieur = rayon(largeur * 0.9, couleur, 0.35, nil)
	local milieu = rayon(largeur * 0.5, couleur:Lerp(BLANC, 0.4), 0.1, 3)
	local coeur = rayon(largeur * 0.18, BLANC, 0, nil)
	-- le bout du laser balaie la bande rouge du boss jusqu'au fond
	local debut = os.clock()
	local BALAYAGE, TENUE = 0.22, 0.4
	local dernier = 0
	local lien
	lien = RunService.Heartbeat:Connect(function()
		local t = os.clock() - debut
		local avance = math.clamp(t / BALAYAGE, 0, 1)
		local point = cf * CFrame.new(0, 0, -longueur * avance)
		bout.WorldPosition = Vector3.new(point.Position.X, sol, point.Position.Z)
		-- sol brûlé derrière le laser
		local d = longueur * avance
		while dernier + 5 <= d do
			dernier += 5
			local brule = cf * CFrame.new(0, 0.05, -dernier)
			local trace = piece({ Name = "Brulure", Material = Enum.Material.Neon, Color = couleur, Transparency = 0.25, Size = Vector3.new(largeur * 0.5, 0.12, 5.4),
				CFrame = CFrame.new(brule.Position.X, sol - 0.15, brule.Position.Z) * (cf - cf.Position) })
			local noir = piece({ Name = "Brulure", Material = Enum.Material.Slate, Color = Color3.fromRGB(40, 34, 32), Size = Vector3.new(largeur * 0.75, 0.1, 5.6),
				CFrame = trace.CFrame * CFrame.new(0, -0.03, 0) })
			tween(trace, 1.5, { Transparency = 1, Color = Color3.fromRGB(255, 140, 60) })
			task.delay(1.5, function()
				tween(noir, 1, { Transparency = 1 })
			end)
			Debris:AddItem(trace, 1.6)
			Debris:AddItem(noir, 2.6)
			if dernier % 15 == 0 then
				etincelles(Vector3.new(brule.Position.X, sol + 0.5, brule.Position.Z), couleur, 8, 18)
			end
		end
		if t > BALAYAGE + TENUE then
			lien:Disconnect()
			tween(exterieur, 0.3, { Width0 = 0, Width1 = 0 })
			tween(milieu, 0.3, { Width0 = 0, Width1 = 0 })
			tween(coeur, 0.3, { Width0 = 0, Width1 = 0 })
		else
			-- le rayon vibre
			local v = 1 + math.sin(t * 60) * 0.08
			exterieur.Width1 = largeur * 0.9 * v
			milieu.Width1 = largeur * 0.5 * v
		end
	end)
	bulle(tete, 9, couleur, 0.3, Enum.Material.Neon)
	eclair(tete, couleur, 40, 0.8)
	Sons.jouerSur(support(tete, 3), "BossLaser")
	secouer(cf.Position, 2.5, 0.5)
end

EFFETS.onde = function(centre, interieur, exterieur, couleur)
	-- un mur d'énergie en anneau qui part du boss et file jusqu'au bord de la zone
	local SEGMENTS = 32
	local morceaux = {}
	for k = 0, SEGMENTS - 1 do
		local a = (k + 0.5) / SEGMENTS * math.pi * 2
		local p = piece({ Name = "Onde", Material = Enum.Material.Neon, Color = couleur:Lerp(BLANC, 0.25), Transparency = 0.15,
			Size = Vector3.new(2 * math.pi * interieur / SEGMENTS + 0.3, 5, 1) })
		table.insert(morceaux, { p, a })
	end
	local debut = os.clock()
	local DUREE = 0.5
	local lien
	lien = RunService.Heartbeat:Connect(function()
		local t = math.clamp((os.clock() - debut) / DUREE, 0, 1)
		local r = interieur + (exterieur - interieur) * (1 - (1 - t) * (1 - t))
		for _, m in morceaux do
			local position = centre + Vector3.new(math.cos(m[2]) * r, 2.5 * (1 - t * 0.6), math.sin(m[2]) * r)
			m[1].Size = Vector3.new(2 * math.pi * r / SEGMENTS + 0.3, 5 * (1 - t * 0.6), 1)
			m[1].CFrame = CFrame.lookAt(position, Vector3.new(centre.X, position.Y, centre.Z))
			m[1].Transparency = 0.15 + t * 0.85
		end
		if t >= 1 then
			lien:Disconnect()
			for _, m in morceaux do
				m[1]:Destroy()
			end
		end
	end)
	anneau(centre, exterieur, couleur, 0.5, 0.6)
	poussiereEnRond(centre, exterieur, 36)
	eclair(centre + Vector3.new(0, 5, 0), couleur, exterieur, 0.6)
	secouer(centre, 3, 0.5)
	for k = 1, 8 do
		local a = k / 8 * math.pi * 2
		task.delay(0.12, function()
			etincelles(centre + Vector3.new(math.cos(a) * exterieur * 0.8, 1, math.sin(a) * exterieur * 0.8), couleur, 6, 14)
		end)
	end
end

EFFETS.rugit = function(modele, couleur)
	local tete = teteDe(modele)
	if not tete then
		return
	end
	bulle(tete, 26, couleur, 0.55)
	bulle(tete, 14, BLANC, 0.3)
	secouer(tete, 1.5, 0.45)
end

EFFETS.mort = function(modele, couleur)
	if not (modele and modele.Parent) then
		return
	end
	local cf, taille = modele:GetBoundingBox()
	local s = support(cf.Position, 4)
	-- petites explosions partout sur lui pendant qu'il tremble
	for k = 1, 7 do
		task.delay(k * 0.17, function()
			local p = cf * CFrame.new((math.random() - 0.5) * taille.X * 0.8, (math.random() - 0.3) * taille.Y * 0.6, (math.random() - 0.5) * taille.Z * 0.8)
			bulle(p.Position, 8, couleur, 0.35, Enum.Material.Neon)
			etincelles(p.Position, couleur, 12, 25)
			Effets.impact(p.Position, couleur, true)
			if k % 2 == 1 then
				Sons.jouerSur(s, "BossExplosion")
			end
			secouer(cf.Position, 1.5, 0.2)
		end)
	end
	-- la grande explosion finale
	task.delay(1.3, function()
		bulle(cf.Position, math.max(taille.X, taille.Y) * 2.2, BLANC, 0.6, Enum.Material.Neon)
		bulle(cf.Position, math.max(taille.X, taille.Y) * 3, couleur, 0.9)
		eclair(cf.Position, couleur, 90, 1.6)
		anneau(Vector3.new(cf.Position.X, 0.2, cf.Position.Z), 60, couleur, 0.9, 1)
		projeter(cf.Position, 22, 30, couleur, true)
		etincelles(cf.Position, couleur, 40, 45)
		poussiereEnRond(Vector3.new(cf.Position.X, 0, cf.Position.Z), 40, 40)
		Sons.jouerSur(s, "BossExplosion", 0.8)
		Sons.jouerSur(s, "BossArrivee")
		secouer(cf.Position, 6, 1)
	end)
end

EFFETS.fuite = function(modele, couleur)
	if not (modele and modele.Parent) then
		return
	end
	local cf = modele:GetBoundingBox()
	poussiereEnRond(Vector3.new(cf.Position.X, 0, cf.Position.Z), 25, 30, couleur:Lerp(BLANC, 0.6))
	bulle(cf.Position, 30, couleur, 1)
end

ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BossEffet").OnClientEvent:Connect(function(nom, ...)
	local effet = EFFETS[nom]
	-- loin de l'arène (sur la place, dans ta base...) : rien n'est dessiné, aucune secousse
	local camera = workspace.CurrentCamera
	if camera and (camera.CFrame.Position - Config.BOSS.position).Magnitude > 400 then
		return
	end
	if effet then
		local ok, erreur = pcall(effet, ...)
		if not ok then
			warn("[BossEffets] " .. tostring(nom) .. " : " .. tostring(erreur))
		end
	end
end)
