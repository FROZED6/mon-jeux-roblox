-- Événements : un petit logo en haut de l'écran montre l'événement en cours (neige, pluie d'or, nuit cosmique...).
-- En passant la souris dessus (ou en touchant sur téléphone), on voit ses bonus et le temps qui reste.
-- L'événement est calculé à partir de l'heure : le même dans tous les serveurs (voir Config.evenementActuel).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Effets = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Effets"))
local Config = require(Shared:WaitForChild("Config"))
local Sons = require(Shared:WaitForChild("Sons"))
local Messages = require(Shared:WaitForChild("Messages"))
local joueur = Players.LocalPlayer

local POLICE = Enum.Font.LuckiestGuy
local CONTOUR = Color3.fromRGB(38, 30, 66)

local ecran = Instance.new("ScreenGui")
ecran.Name = "EcranEvenements"
ecran.ResetOnSpawn = false
ecran.IgnoreGuiInset = true
ecran.DisplayOrder = 3
ecran.Parent = joueur:WaitForChild("PlayerGui")

local function ui(classe, parent, props)
	local o = Instance.new(classe)
	for k, v in props or {} do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function tween(o, d, props, style)
	local t = TweenService:Create(o, TweenInfo.new(d, style or Enum.EasingStyle.Quad), props)
	t:Play()
	return t
end
local function texte(parent, contenu, props)
	local t = ui("TextLabel", parent, { BackgroundTransparency = 1, Font = POLICE, TextScaled = true, Text = contenu, TextColor3 = Color3.new(1, 1, 1) })
	ui("UIStroke", t, { Thickness = 2, Color = CONTOUR })
	for k, v in props or {} do
		t[k] = v
	end
	return t
end
local function rond(o)
	ui("UICorner", o, { CornerRadius = UDim.new(1, 0) })
end

-- ===== Logos dessinés =====
local DESSINS = {}
DESSINS.neige = function(z, p)
	for k = 0, 2 do
		local branche = ui("Frame", z, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.14, 0.8),
			BackgroundColor3 = Color3.new(1, 1, 1), Rotation = k * 60, ZIndex = p })
		rond(branche)
		ui("UIStroke", branche, { Color = Color3.fromRGB(80, 140, 200), Thickness = 1.5 })
	end
	local centre = ui("Frame", z, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.26, 0.26),
		BackgroundColor3 = Color3.fromRGB(200, 235, 255), ZIndex = p + 1 })
	rond(centre)
end
DESSINS["or"] = function(z, p)
	for k, d in { { 0.32, 0.6 }, { 0.62, 0.42 } } do
		local piece = ui("Frame", z, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(d[1], d[2]), Size = UDim2.fromScale(0.5, 0.5),
			BackgroundColor3 = Color3.fromRGB(255, 205, 60), ZIndex = p + k })
		rond(piece)
		ui("UIStroke", piece, { Color = Color3.fromRGB(160, 100, 10), Thickness = 2 })
		texte(piece, "$", { Size = UDim2.fromScale(0.7, 0.7), Position = UDim2.fromScale(0.15, 0.15), ZIndex = p + k, TextColor3 = Color3.fromRGB(255, 245, 200) })
	end
end
DESSINS.fouille = function(z, p)
	local manche = ui("Frame", z, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.13, 0.62),
		BackgroundColor3 = Color3.fromRGB(150, 100, 55), Rotation = 35, ZIndex = p })
	ui("UICorner", manche, { CornerRadius = UDim.new(0.4, 0) })
	ui("UIStroke", manche, { Color = CONTOUR, Thickness = 1.5 })
	local pelle = ui("Frame", z, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.33, 0.7), Size = UDim2.fromScale(0.34, 0.34),
		BackgroundColor3 = Color3.fromRGB(200, 205, 215), Rotation = 35, ZIndex = p + 1 })
	ui("UICorner", pelle, { CornerRadius = UDim.new(0.45, 0) })
	ui("UIStroke", pelle, { Color = CONTOUR, Thickness = 1.5 })
end
DESSINS.cosmos = function(z, p)
	local planete = ui("Frame", z, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.55, 0.55),
		BackgroundColor3 = Color3.fromRGB(170, 120, 255), ZIndex = p })
	rond(planete)
	ui("UIStroke", planete, { Color = CONTOUR, Thickness = 1.5 })
	local anneau = ui("Frame", z, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.95, 0.22),
		BackgroundTransparency = 1, Rotation = -20, ZIndex = p + 1 })
	rond(anneau)
	ui("UIStroke", anneau, { Color = Color3.fromRGB(255, 220, 130), Thickness = 3 })
	for _, e in { { 0.15, 0.15 }, { 0.85, 0.2 }, { 0.8, 0.85 } } do
		local etoile = ui("Frame", z, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(e[1], e[2]), Size = UDim2.fromScale(0.1, 0.1),
			BackgroundColor3 = Color3.new(1, 1, 1), Rotation = 45, ZIndex = p + 2 })
		local _ = etoile
	end
end
DESSINS.arcenciel = function(z, p)
	local couleurs = { Color3.fromRGB(255, 80, 90), Color3.fromRGB(255, 170, 60), Color3.fromRGB(255, 230, 80), Color3.fromRGB(90, 210, 110), Color3.fromRGB(80, 160, 255) }
	for k, c in couleurs do
		local taille = 0.95 - (k - 1) * 0.14
		local arc = ui("Frame", z, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.72), Size = UDim2.fromScale(taille, taille),
			BackgroundTransparency = 1, ZIndex = p + k })
		rond(arc)
		ui("UIStroke", arc, { Color = c, Thickness = 3 })
	end
	ui("Frame", z, { Position = UDim2.fromScale(0, 0.72), Size = UDim2.fromScale(1, 0.4), BackgroundColor3 = Color3.fromRGB(150, 215, 255), BorderSizePixel = 0, ZIndex = p + 8 })
end

-- ===== Le logo en haut de l'écran =====
-- en haut à gauche, sous les boutons de Roblox (en haut à droite, la liste des joueurs le cachait)
-- toujours visible : pendant un événement son logo, sinon le temps avant le prochain
local logo = ui("TextButton", ecran, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0, 50, 0, 62), Size = UDim2.fromOffset(64, 64),
	BackgroundColor3 = Color3.new(1, 1, 1), Text = "", AutoButtonColor = false, Visible = true, ZIndex = 10 })
rond(logo)
ui("UIStroke", logo, { Color = CONTOUR, Thickness = 3.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
local degradeLogo = ui("UIGradient", logo, { Rotation = 90 })
local zoneDessin = ui("Frame", logo, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.66, 0.66),
	BackgroundTransparency = 1, ZIndex = 11 })
local minuteur = texte(ecran, "", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0, 50, 0, 128), Size = UDim2.fromOffset(120, 20), ZIndex = 10, Visible = true })

-- bulle d'information (survol ou toucher)
local bulle = ui("Frame", ecran, { AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0, 14, 0, 154), Size = UDim2.fromOffset(300, 120),
	BackgroundColor3 = Color3.fromRGB(255, 248, 236), Visible = false, ZIndex = 12 })
ui("UICorner", bulle, { CornerRadius = UDim.new(0, 18) })
ui("UIStroke", bulle, { Color = CONTOUR, Thickness = 3.5 })
local titreBulle = texte(bulle, "", { Position = UDim2.new(0.05, 0, 0, 8), Size = UDim2.new(0.9, 0, 0, 30), ZIndex = 13 })
local rareteBulle = texte(bulle, "", { Position = UDim2.new(0.05, 0, 0, 38), Size = UDim2.new(0.9, 0, 0, 18), ZIndex = 13 })
local bonusBulle = texte(bulle, "", { Position = UDim2.new(0.05, 0, 0, 60), Size = UDim2.new(0.9, 0, 0, 34), ZIndex = 13, TextColor3 = Color3.fromRGB(60, 160, 80) })
local trait = bonusBulle:FindFirstChildOfClass("UIStroke")
if trait then
	trait.Enabled = false
end
local tempsBulle = texte(bulle, "", { Position = UDim2.new(0.05, 0, 0, 96), Size = UDim2.new(0.9, 0, 0, 18), ZIndex = 13, TextColor3 = Color3.fromRGB(110, 100, 150) })
local trait2 = tempsBulle:FindFirstChildOfClass("UIStroke")
if trait2 then
	trait2.Enabled = false
end
logo.MouseEnter:Connect(function()
	bulle.Visible = true
end)
logo.MouseLeave:Connect(function()
	bulle.Visible = false
end)
logo.Activated:Connect(function()
	bulle.Visible = not bulle.Visible
end)

-- ===== Effets dans le monde =====
local effets = {}
local lumiereAvant = nil

-- Tempête de neige : l'herbe (le sol et les pièces en herbe) et le vert des montagnes deviennent blancs
-- petit à petit, puis reprennent leur couleur à la fin. Seulement chez le joueur (rien n'est sauvegardé).
local NEIGE = Color3.fromRGB(236, 243, 252)
local enneige = nil -- { terrain = {[matière] = couleur}, pieces = {[pièce] = {couleur, force}} }
local tacheNeige = nil
local function estVert(c)
	local h, s = c:ToHSV()
	return h > 0.17 and h < 0.45 and s > 0.2
end
local function enneiger(actif)
	local terrain = workspace.Terrain
	if actif and not enneige then
		enneige = { terrain = {}, pieces = {} }
		for _, m in { Enum.Material.LeafyGrass, Enum.Material.Grass } do
			enneige.terrain[m] = terrain:GetMaterialColor(m)
		end
		local montagnes = workspace:FindFirstChild("Montagnes", true)
		for _, d in workspace:GetDescendants() do
			if d:IsA("BasePart") and not d:FindFirstAncestorWhichIsA("Tool") and not (d.Parent and d.Parent:FindFirstChildOfClass("Humanoid")) then
				if d.Material == Enum.Material.Grass or d.Material == Enum.Material.LeafyGrass then
					enneige.pieces[d] = { d.Color, 0.85 }
				elseif montagnes and d:IsDescendantOf(montagnes) and estVert(d.Color) then
					enneige.pieces[d] = { d.Color, 0.7 } -- pentes d'herbe et sapins : un peu de neige dessus
				end
			end
		end
	elseif not actif and not enneige then
		return
	end
	local etat = enneige
	if tacheNeige then
		task.cancel(tacheNeige)
	end
	tacheNeige = task.spawn(function()
		local duree = 3
		local debut = os.clock()
		while true do
			local a = math.clamp((os.clock() - debut) / duree, 0, 1)
			local force = actif and a or 1 - a
			for m, c in etat.terrain do
				terrain:SetMaterialColor(m, c:Lerp(NEIGE, 0.9 * force))
			end
			for piece, infos in etat.pieces do
				if piece.Parent then
					piece.Color = infos[1]:Lerp(NEIGE, infos[2] * force)
				end
			end
			if a >= 1 then
				break
			end
			task.wait(0.1)
		end
		if not actif then
			enneige = nil
		end
		tacheNeige = nil
	end)
end

local function arreterEffets()
	enneiger(false)
	for _, e in effets do
		e:Destroy()
	end
	table.clear(effets)
	if lumiereAvant then
		tween(Lighting, 2, lumiereAvant)
		lumiereAvant = nil
	end
end

-- une part invisible qui suit la caméra : les particules (neige, or) tombent autour du joueur
local function nuage(texture, couleur, taux, vitesse, taille, effetDuPack)
	local p = Instance.new("Part")
	p.Name = "NuageEvenement"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(120, 1, 120)
	local emetteur = effetDuPack
	if emetteur then
		-- effet d'un pack (ex. « Snow ») : il garde son allure, il tombe juste partout autour du joueur
		emetteur.Rate = math.max(emetteur.Rate, taux)
	else
		emetteur = Instance.new("ParticleEmitter")
		emetteur.Texture = texture
		emetteur.Color = ColorSequence.new(couleur)
		emetteur.Rate = taux
		emetteur.Lifetime = NumberRange.new(5, 7)
		emetteur.Speed = NumberRange.new(vitesse, vitesse * 1.5)
		emetteur.EmissionDirection = Enum.NormalId.Bottom
		emetteur.SpreadAngle = Vector2.new(15, 15)
		emetteur.Size = NumberSequence.new(taille)
		emetteur.LightEmission = 0.4
	end
	emetteur.Parent = p
	p.Parent = workspace
	table.insert(effets, p)
	local connexion
	connexion = RunService.RenderStepped:Connect(function()
		if not p.Parent then
			connexion:Disconnect()
			return
		end
		local camera = workspace.CurrentCamera
		if camera then
			p.CFrame = CFrame.new(camera.CFrame.Position + Vector3.new(0, 35, 0))
		end
	end)
end

local function lancerEffets(e)
	arreterEffets()
	if e.cle == "neige" then
		nuage("rbxasset://textures/particles/sparkles_main.dds", Color3.new(1, 1, 1), 160, 6, 0.5, Effets.active("snow"))
		enneiger(true)
		lumiereAvant = { Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient }
		tween(Lighting, 2, { OutdoorAmbient = Color3.fromRGB(170, 190, 215) })
	elseif e.cle == "or" then
		nuage("rbxasset://textures/particles/sparkles_main.dds", Color3.fromRGB(255, 215, 80), 90, 10, 0.6)
	elseif e.cle == "cosmos" then
		lumiereAvant = { ClockTime = Lighting.ClockTime, Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient }
		tween(Lighting, 3, { ClockTime = 0, Ambient = Color3.fromRGB(90, 60, 140), OutdoorAmbient = Color3.fromRGB(110, 80, 170) })
		nuage("rbxasset://textures/particles/sparkles_main.dds", Color3.fromRGB(200, 160, 255), 40, 2, 0.8)
	elseif e.cle == "arcenciel" then
		-- un grand arc-en-ciel dans le ciel, au-dessus de la place
		local modele = Instance.new("Model")
		modele.Name = "ArcEnCiel"
		local couleurs = { Color3.fromRGB(255, 80, 90), Color3.fromRGB(255, 170, 60), Color3.fromRGB(255, 230, 80), Color3.fromRGB(90, 210, 110),
			Color3.fromRGB(80, 160, 255), Color3.fromRGB(170, 100, 255) }
		for k, c in couleurs do
			local rayon = 260 - k * 9
			for m = 0, 35 do
				local a = m / 35 * math.pi
				local p = Instance.new("Part")
				p.Anchored = true
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
				p.Material = Enum.Material.Neon
				p.Color = c
				p.Transparency = 0.35
				p.Size = Vector3.new(9, rayon * math.pi / 35 + 1, 2)
				p.CFrame = CFrame.new(math.cos(a) * rayon, math.sin(a) * rayon - 20, -380) * CFrame.Angles(0, 0, a)
				p.Parent = modele
			end
		end
		modele.Parent = workspace
		table.insert(effets, modele)
		nuage("rbxasset://textures/particles/sparkles_main.dds", Color3.fromRGB(255, 180, 240), 60, 4, 0.6)
	elseif e.cle == "fouille" then
		nuage("rbxasset://textures/particles/smoke_main.dds", Color3.fromRGB(190, 160, 120), 12, 1, 4)
	end
end

-- ===== Boucle =====
local actuel = false -- false : rien affiché encore (nil = pas d'événement)
local function format(secondes)
	secondes = math.max(0, math.floor(secondes))
	return string.format("%d:%02d", math.floor(secondes / 60), secondes % 60)
end

while true do
	local maintenant = workspace:GetServerTimeNow()
	local e, fin = Config.evenementActuel(maintenant)
	if e ~= actuel then
		actuel = e
		for _, enfant in zoneDessin:GetChildren() do
			enfant:Destroy()
		end
		if e then
			degradeLogo.Color = ColorSequence.new(e.couleur:Lerp(Color3.new(1, 1, 1), 0.5), e.couleur)
			local dessiner = DESSINS[e.cle]
			if dessiner then
				dessiner(zoneDessin, 12)
			end
			titreBulle.Text = string.upper(e.nom)
			titreBulle.TextColor3 = e.couleur
			rareteBulle.Text = "Événement " .. e.rarete
			rareteBulle.TextColor3 = (Config.RARETES[e.rarete] and Config.RARETES[e.rarete].couleur) or Color3.new(1, 1, 1)
			bonusBulle.Text = e.texte
			-- arrivée du logo avec un petit rebond
			local echelle = logo:FindFirstChildOfClass("UIScale") or ui("UIScale", logo)
			echelle.Scale = 0
			tween(echelle, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
			Sons.jouer("Fanfare")
			lancerEffets(e)
		else
			-- pas d'événement : logo gris avec une horloge, et le temps avant le prochain
			degradeLogo.Color = ColorSequence.new(Color3.fromRGB(200, 200, 215), Color3.fromRGB(130, 128, 150))
			local cadran = ui("Frame", zoneDessin, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.86),
				BackgroundColor3 = Color3.fromRGB(255, 250, 240), ZIndex = 12 })
			rond(cadran)
			ui("UIStroke", cadran, { Color = CONTOUR, Thickness = 2 })
			ui("Frame", cadran, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.1, 0.36),
				BackgroundColor3 = CONTOUR, BorderSizePixel = 0, ZIndex = 13 })
			ui("Frame", cadran, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.48, 0.5), Size = UDim2.fromScale(0.28, 0.1),
				BackgroundColor3 = CONTOUR, BorderSizePixel = 0, ZIndex = 13 })
			titreBulle.Text = "PROCHAIN ÉVÉNEMENT"
			titreBulle.TextColor3 = Color3.fromRGB(120, 100, 200)
			rareteBulle.Text = "Toutes les 30 minutes, pendant 10 minutes"
			rareteBulle.TextColor3 = Color3.fromRGB(150, 140, 180)
			bonusBulle.Text = "Neige, pluie d'or, grande fouille, nuit cosmique ou arc-en-ciel !"
			arreterEffets()
		end
		if e and Messages then
			Messages.afficher("Événement : " .. e.nom .. " ! " .. e.texte, e.couleur, 5)
		end
	end
	if e then
		minuteur.Text = format(fin - maintenant)
		tempsBulle.Text = "Se termine dans " .. format(fin - maintenant) .. " (tous les serveurs)"
		-- le logo respire doucement
		logo.Rotation = math.sin(os.clock() * 2) * 6
	else
		minuteur.Text = "Dans " .. format(fin - maintenant)
		tempsBulle.Text = "Commence dans " .. format(fin - maintenant) .. " (tous les serveurs)"
		logo.Rotation = 0
	end
	task.wait(0.25)
end
