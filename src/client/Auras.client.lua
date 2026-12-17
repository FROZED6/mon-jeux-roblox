-- Ouverture d'un coffre du boss : le coffre arrive, tremble, s'ouvre, puis la roulette RNG passe d'une aura
-- à la suivante, de la plus commune vers ton résultat ; le chiffre « 1 sur N » monte avec elle et ralentit
-- avant de s'arrêter. Plus l'aura est rare, plus c'est long et plus ça brille.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Sons = require(Shared:WaitForChild("Sons"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local joueur = Players.LocalPlayer

local TITRE = Enum.Font.LuckiestGuy
local ROND = Font.new("rbxasset://fonts/families/FredokaOne.json")

local function tween(objet, duree, props, style, sens)
	local t = TweenService:Create(objet, TweenInfo.new(duree, style or Enum.EasingStyle.Quad, sens or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end
local function ui(classe, parent, props)
	local o = Instance.new(classe)
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
	end
	for k, v in props or {} do
		(o :: any)[k] = v
	end
	o.Parent = parent
	return o
end
-- « 5 000 000 000 » : le nombre entier, avec des espaces (plus impressionnant qu'une abréviation)
local function espaces(n)
	local s = tostring(math.floor(n + 0.5))
	local r = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (r:gsub("^ ", ""))
end
local function couleurRarete(aura)
	local r = Config.RARETES[Config.rareteAura(aura)]
	return r and r.couleur or Color3.new(1, 1, 1)
end

local file = {}
local enCours = false

local function ouvrir(indice, indiceCoffre, nouvelle)
	local aura = Config.AURAS[indice]
	local coffre = Config.COFFRES_BOSS[indiceCoffre] or Config.COFFRES_BOSS[1]
	if not aura then
		return
	end
	local ecran = ui("ScreenGui", joueur:WaitForChild("PlayerGui"), { Name = "OuvertureCoffre", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 40 })
	local fond = ui("Frame", ecran, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 8, 18), BackgroundTransparency = 1 })
	local teinte = ui("Frame", ecran, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = coffre.couleur, BackgroundTransparency = 1 })
	tween(fond, 0.35, { BackgroundTransparency = 0.35 })

	-- ===== le coffre =====
	local scene = ui("Frame", ecran, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.3, 0.3),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1 })
	local echelle = ui("UIScale", scene, { Scale = 0.2 })
	local nomCoffre = ui("TextLabel", ecran, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.26), Size = UDim2.fromScale(0.5, 0.07),
		BackgroundTransparency = 1, Font = TITRE, TextScaled = true, Text = string.upper(coffre.nom), TextColor3 = coffre.couleur, TextTransparency = 1 })
	local traitNom = ui("UIStroke", nomCoffre, { Color = Color3.fromRGB(20, 14, 30), Thickness = 4, Transparency = 1 })
	-- rayons de lumière derrière (cachés jusqu'à l'ouverture)
	local rayons = {}
	for k = 1, 12 do
		local bras = ui("Frame", scene, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromScale(0.09, 1.3),
			Rotation = k / 12 * 360, BackgroundColor3 = coffre.couleur:Lerp(Color3.new(1, 1, 1), 0.4), BackgroundTransparency = 1, ZIndex = 1 })
		ui("UIGradient", bras, { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.1) }) })
		table.insert(rayons, bras)
	end
	local corps = ui("Frame", scene, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.9, 0.48),
		BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 3 })
	ui("UICorner", corps, { CornerRadius = UDim.new(0.12, 0) })
	ui("UIStroke", corps, { Color = Color3.fromRGB(30, 20, 30), Thickness = 4 })
	ui("UIGradient", corps, { Rotation = 90, Color = ColorSequence.new(coffre.couleur, coffre.couleur:Lerp(Color3.new(0, 0, 0), 0.35)) })
	local couvercle = ui("Frame", scene, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.47), Size = UDim2.fromScale(0.94, 0.3),
		BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 4 })
	ui("UICorner", couvercle, { CornerRadius = UDim.new(0.45, 0) })
	ui("UIStroke", couvercle, { Color = Color3.fromRGB(30, 20, 30), Thickness = 4 })
	ui("UIGradient", couvercle, { Rotation = 90, Color = ColorSequence.new(coffre.couleur:Lerp(Color3.new(1, 1, 1), 0.25), coffre.couleur) })
	-- bandes de métal et serrure
	local bandes = {}
	for _, x in { 0.2, 0.8 } do
		local b = ui("Frame", scene, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(x, 0.45), Size = UDim2.fromScale(0.08, 0.48),
			BackgroundColor3 = coffre.metal, ZIndex = 5 })
		ui("UIStroke", b, { Color = Color3.fromRGB(30, 20, 30), Thickness = 2 })
		table.insert(bandes, b)
	end
	local serrure = ui("Frame", scene, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.14, 0.17),
		BackgroundColor3 = coffre.metal, ZIndex = 6 })
	ui("UICorner", serrure, { CornerRadius = UDim.new(0.3, 0) })
	ui("UIStroke", serrure, { Color = Color3.fromRGB(30, 20, 30), Thickness = 3 })
	local trou = ui("Frame", serrure, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromScale(0.25, 0.4),
		BackgroundColor3 = Color3.fromRGB(30, 20, 30), ZIndex = 7 })
	ui("UICorner", trou, { CornerRadius = UDim.new(1, 0) })

	Sons.jouer("OuvrirMenu")
	tween(echelle, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	tween(nomCoffre, 0.4, { TextTransparency = 0 })
	tween(traitNom, 0.4, { Transparency = 0 })
	task.wait(0.55)
	-- il tremble trois fois, de plus en plus fort
	for k = 1, 3 do
		Sons.jouer("Coffre", 0.9 + k * 0.1)
		for _ = 1, 6 do
			scene.Rotation = (math.random() - 0.5) * 6 * k
			scene.Position = UDim2.fromScale(0.5 + (math.random() - 0.5) * 0.006 * k, 0.45)
			task.wait(0.03)
		end
		scene.Rotation = 0
		scene.Position = UDim2.fromScale(0.5, 0.45)
		task.wait(0.22)
	end
	-- il s'ouvre : le couvercle s'envole, flash, rayons
	Sons.jouer("Revelation")
	tween(couvercle, 0.5, { Position = UDim2.fromScale(0.62, -0.1), Rotation = 35, BackgroundTransparency = 1 })
	for _, d in couvercle:GetChildren() do
		if d:IsA("UIStroke") then
			tween(d, 0.4, { Transparency = 1 })
		end
	end
	local flash = ui("Frame", ecran, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.2, ZIndex = 50 })
	tween(flash, 0.5, { BackgroundTransparency = 1 })
	for _, r in rayons do
		tween(r, 0.4, { BackgroundTransparency = 0.45 })
	end
	local tourne = RunService.RenderStepped:Connect(function(dt)
		for _, r in rayons do
			r.Rotation += dt * 25
		end
	end)
	task.wait(0.35)
	-- le coffre descend un peu et s'efface : la roulette prend la place
	for _, o in { corps, serrure, trou, bandes[1], bandes[2] } do
		tween(o, 0.35, { BackgroundTransparency = 1 })
		for _, d in o:GetChildren() do
			if d:IsA("UIStroke") then
				tween(d, 0.3, { Transparency = 1 })
			end
		end
	end
	tween(nomCoffre, 0.3, { TextTransparency = 1 })
	tween(traitNom, 0.3, { Transparency = 1 })

	-- ===== la roulette RNG =====
	local nomAura = ui("TextLabel", ecran, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.7, 0.13),
		BackgroundTransparency = 1, Font = TITRE, TextScaled = true, Text = "", TextColor3 = Color3.new(1, 1, 1), ZIndex = 10 })
	local traitAura = ui("UIStroke", nomAura, { Color = Color3.fromRGB(20, 14, 30), Thickness = 5 })
	local echelleNom = ui("UIScale", nomAura, { Scale = 1 })
	local chiffre = ui("TextLabel", ecran, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromScale(0.6, 0.075),
		BackgroundTransparency = 1, FontFace = ROND, TextScaled = true, Text = "1 sur 2", TextColor3 = Color3.fromRGB(235, 235, 245), ZIndex = 10 })
	ui("UIStroke", chiffre, { Color = Color3.fromRGB(20, 14, 30), Thickness = 3 })
	local echelleChiffre = ui("UIScale", chiffre, { Scale = 1 })
	local sousTexte = ui("TextLabel", ecran, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.63), Size = UDim2.fromScale(0.5, 0.04),
		BackgroundTransparency = 1, FontFace = ROND, TextScaled = true, Text = "Chance x" .. coffre.chance, TextColor3 = coffre.couleur:Lerp(Color3.new(1, 1, 1), 0.3),
		ZIndex = 10 })
	ui("UIStroke", sousTexte, { Color = Color3.fromRGB(20, 14, 30), Thickness = 2 })

	-- les étapes : de l'aura la plus commune jusqu'à la tienne, de plus en plus lentement
	local etapes = {}
	local nombre = math.clamp(indice + 4, 8, 26)
	for k = 1, nombre do
		local t = (k / nombre) ^ 1.5
		local i = math.clamp(math.floor(1 + (indice - 1) * t + 0.5), 1, indice)
		if #etapes == 0 or etapes[#etapes] ~= i then
			table.insert(etapes, i)
		end
	end
	if etapes[#etapes] ~= indice then
		table.insert(etapes, indice)
	end
	-- (un petit suspense : sur les grosses auras, on passe juste après, puis ça revient)
	local valeurAffichee = 2
	for k, i in etapes do
		local a = Config.AURAS[i]
		local avance = k / #etapes
		local pause = 0.07 + avance ^ 2.2 * 0.45
		local couleur = a.style == "arcenciel" and Color3.fromHSV((os.clock() * 0.5) % 1, 0.5, 1) or a.couleur
		nomAura.Text = string.upper(a.nom)
		nomAura.TextColor3 = couleur
		echelleNom.Scale = 1.18
		tween(echelleNom, pause * 0.8, { Scale = 1 })
		Sons.jouer("Roulette", 0.8 + avance * 0.8)
		-- les auras rares teintent l'écran de leur couleur
		if a.un >= 10000 then
			teinte.BackgroundColor3 = couleurRarete(a)
			teinte.BackgroundTransparency = 0.8
			tween(teinte, pause, { BackgroundTransparency = 0.93 })
		end
		-- le chiffre monte jusqu'à celui de l'aura (en douceur, même entre deux auras)
		local depart, arrivee = valeurAffichee, a.un
		local debut = os.clock()
		while os.clock() - debut < pause do
			local t = (os.clock() - debut) / pause
			local v = math.exp(math.log(depart) + (math.log(arrivee) - math.log(depart)) * math.min(1, t * 1.6))
			chiffre.Text = "1 sur " .. espaces(v)
			chiffre.TextColor3 = couleurRarete({ un = v })
			RunService.RenderStepped:Wait()
		end
		valeurAffichee = arrivee
		chiffre.Text = "1 sur " .. espaces(arrivee)
		echelleChiffre.Scale = 1.15
		tween(echelleChiffre, 0.15, { Scale = 1 })
	end

	-- ===== résultat =====
	local rarete = Config.rareteAura(aura)
	local couleurR = couleurRarete(aura)
	local flash2 = ui("Frame", ecran, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.1, ZIndex = 50 })
	tween(flash2, 0.6, { BackgroundTransparency = 1 })
	nomAura.TextColor3 = aura.couleur
	if aura.style == "arcenciel" then
		nomAura.TextColor3 = Color3.new(1, 1, 1)
		local points = {}
		for k = 0, 6 do
			table.insert(points, ColorSequenceKeypoint.new(k / 6, Color3.fromHSV(k / 6, 0.55, 1)))
		end
		ui("UIGradient", nomAura, { Color = ColorSequence.new(points) })
	end
	traitAura.Color = couleurR:Lerp(Color3.new(0, 0, 0), 0.6)
	echelleNom.Scale = 1.6
	tween(echelleNom, 0.5, { Scale = 1.15 }, Enum.EasingStyle.Back)
	for _, r in rayons do
		r.BackgroundColor3 = aura.couleur:Lerp(Color3.new(1, 1, 1), 0.3)
		tween(r, 0.3, { BackgroundTransparency = 0.3, Size = UDim2.fromScale(0.11, 1.8) })
	end
	sousTexte.Text = string.upper(rarete) .. (nouvelle and "  -  NOUVELLE AURA !" or "  -  déjà obtenue")
	sousTexte.TextColor3 = couleurR
	-- tes sons : légendaire, mythique, secret ; sinon nos sons
	local ordre = (Config.RARETES[rarete] or Config.RARETES.Commun).ordre or 1
	if ordre >= 9 then
		Sons.jouer("Secret")
	elseif ordre >= 6 then
		Sons.jouer("Mythique")
	elseif ordre == 5 then
		Sons.jouer("Legendaire")
	elseif ordre >= 3 then
		Sons.jouer("Rare")
	else
		Sons.jouer("Revelation")
	end
	if ordre >= 5 then
		teinte.BackgroundColor3 = couleurR
		teinte.BackgroundTransparency = 0.6
		tween(teinte, 1.2, { BackgroundTransparency = 0.88 })
		-- l'écran tremble pour les très rares
		task.spawn(function()
			for k = 1, 14 do
				nomAura.Position = UDim2.fromScale(0.5 + (math.random() - 0.5) * 0.01 * (15 - k) / 14, 0.42 + (math.random() - 0.5) * 0.01 * (15 - k) / 14)
				task.wait(0.03)
			end
			nomAura.Position = UDim2.fromScale(0.5, 0.42)
		end)
	end
	local info = ui("TextLabel", ecran, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.7), Size = UDim2.fromScale(0.6, 0.035),
		BackgroundTransparency = 1, FontFace = ROND, TextScaled = true, TextColor3 = Color3.fromRGB(220, 220, 235), ZIndex = 10,
		Text = "Tes auras sont dans ton sac (onglet AURAS). Elles sont à toi pour toujours !" })
	ui("UIStroke", info, { Color = Color3.fromRGB(20, 14, 30), Thickness = 2 })
	local ok = ui("TextButton", ecran, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.8), Size = UDim2.fromScale(0.14, 0.07),
		BackgroundColor3 = Color3.fromRGB(90, 205, 120), Font = TITRE, TextScaled = true, Text = "SUPER !", TextColor3 = Color3.new(1, 1, 1), ZIndex = 12 })
	ui("UICorner", ok, { CornerRadius = UDim.new(0.35, 0) })
	ui("UIStroke", ok, { Color = Color3.fromRGB(20, 70, 35), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	ui("UIPadding", ok, { PaddingTop = UDim.new(0.15, 0), PaddingBottom = UDim.new(0.15, 0) })

	local ferme = false
	local function fermer()
		if ferme then
			return
		end
		ferme = true
		for _, d in ecran:GetDescendants() do
			if d:IsA("TextLabel") or d:IsA("TextButton") then
				tween(d, 0.3, { TextTransparency = 1, BackgroundTransparency = 1 })
			elseif d:IsA("Frame") then
				tween(d, 0.3, { BackgroundTransparency = 1 })
			elseif d:IsA("UIStroke") then
				tween(d, 0.3, { Transparency = 1 })
			end
		end
		task.wait(0.35)
		tourne:Disconnect()
		ecran:Destroy()
	end
	ok.Activated:Connect(function()
		Sons.jouer("Clic")
		fermer()
	end)
	task.wait(4 + math.min(4, ordre * 0.4))
	fermer()
end

remotes:WaitForChild("AuraObtenue").OnClientEvent:Connect(function(indice, indiceCoffre, nouvelle)
	table.insert(file, { indice, indiceCoffre, nouvelle })
	if enCours then
		return
	end
	enCours = true
	while #file > 0 do
		local suivant = table.remove(file, 1)
		local ok, erreur = pcall(ouvrir, suivant[1], suivant[2], suivant[3])
		if not ok then
			warn("Ouverture du coffre :", erreur)
		end
	end
	enCours = false
end)
