-- Panneau admin (seulement si le serveur t'a donné l'attribut « Admin » : le créateur du jeu, ou tout le monde dans Studio).
-- Bouton ADMIN sur le bord droit de l'écran, ou la touche F2. Le serveur revérifie chaque commande.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Croix = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Croix"))
local joueur = Players.LocalPlayer

local POLICE = Enum.Font.LuckiestGuy
local CONTOUR = Color3.fromRGB(38, 30, 66)
local FOND = Color3.fromRGB(46, 38, 82)

local function ui(classe, parent, props)
	local o = Instance.new(classe)
	for k, v in props or {} do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function arrondi(o, r)
	ui("UICorner", o, { CornerRadius = r or UDim.new(0, 12) })
end
local function contour(o, epaisseur, couleur)
	return ui("UIStroke", o, { Thickness = epaisseur or 3, Color = couleur or CONTOUR, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end
local function texte(parent, contenu, props)
	local t = ui("TextLabel", parent, { BackgroundTransparency = 1, Font = POLICE, TextScaled = true, Text = contenu, TextColor3 = Color3.new(1, 1, 1) })
	ui("UIStroke", t, { Thickness = 2, Color = CONTOUR })
	for k, v in props or {} do
		t[k] = v
	end
	return t
end

local function demarrer()
	local evAdmin = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Admin")

	local ecran = ui("ScreenGui", joueur:WaitForChild("PlayerGui"), { Name = "EcranAdmin", ResetOnSpawn = false, DisplayOrder = 20,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling })

	-- bouton d'ouverture
	local bouton = ui("TextButton", ecran, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.62, 0), Size = UDim2.fromOffset(86, 36),
		BackgroundColor3 = Color3.fromRGB(255, 90, 110), Text = "", AutoButtonColor = true })
	arrondi(bouton)
	contour(bouton)
	ui("UIGradient", bouton, { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 210)) })
	texte(bouton, "ADMIN", { Size = UDim2.fromScale(0.8, 0.62), Position = UDim2.fromScale(0.1, 0.19) })

	-- fenêtre
	local fenetre = ui("Frame", ecran, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.5, 0.74),
		BackgroundColor3 = FOND, Visible = false })
	ui("UISizeConstraint", fenetre, { MinSize = Vector2.new(340, 300), MaxSize = Vector2.new(760, 640) })
	arrondi(fenetre, UDim.new(0, 18))
	contour(fenetre, 4)
	ui("UIGradient", fenetre, { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 185, 215)) })
	local echelle = ui("UIScale", fenetre)
	texte(fenetre, "ADMIN PANEL", { Position = UDim2.new(0, 18, 0, 10), Size = UDim2.new(1, -90, 0, 38), TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(255, 220, 120) })
	local fermer = ui("TextButton", fenetre, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(38, 38),
		BackgroundColor3 = Color3.fromRGB(255, 80, 90), Text = "" })
	arrondi(fermer, UDim.new(1, 0))
	contour(fermer)
	Croix.poser(fermer)

	local liste = ui("ScrollingFrame", fenetre, { Position = UDim2.new(0, 14, 0, 58), Size = UDim2.new(1, -28, 1, -72), BackgroundTransparency = 1,
		BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = Color3.fromRGB(255, 220, 120), CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y })
	ui("UIListLayout", liste, { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder })
	ui("UIPadding", liste, { PaddingRight = UDim.new(0, 10) })

	local ordre = 0
	local function section(titre)
		ordre += 1
		local bloc = ui("Frame", liste, { LayoutOrder = ordre, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = Color3.fromRGB(30, 24, 58), BackgroundTransparency = 0.35 })
		arrondi(bloc)
		ui("UIPadding", bloc, { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) })
		ui("UIListLayout", bloc, { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })
		texte(bloc, titre, { LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(200, 190, 255) })
		local grille = ui("Frame", bloc, { LayoutOrder = 1, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 })
		ui("UIGridLayout", grille, { CellSize = UDim2.new(0.25, -6, 0, 38), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder })
		return grille
	end
	local function action(grille, nom, couleur, commande, valeur)
		local b = ui("TextButton", grille, { BackgroundColor3 = couleur, Text = "", AutoButtonColor = true })
		arrondi(b, UDim.new(0, 10))
		contour(b, 2.5)
		ui("UIGradient", b, { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(205, 205, 215)) })
		texte(b, nom, { Size = UDim2.new(1, -10, 0.62, 0), Position = UDim2.new(0, 5, 0.19, 0) })
		b.Activated:Connect(function()
			evAdmin:FireServer(commande, valeur)
			local s = b:FindFirstChildOfClass("UIScale") or ui("UIScale", b)
			s.Scale = 0.9
			TweenService:Create(s, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end)
		return b
	end

	-- Événements
	local g = section("EVENTS (10 minutes, everyone in the server)")
	for _, e in Config.EVENEMENTS do
		action(g, e.nom, e.couleur, "evenement", e.cle)
	end
	action(g, "Stop", Color3.fromRGB(150, 150, 165), "evenementStop")

	-- Boss
	g = section("BOSS")
	action(g, "Random boss", Color3.fromRGB(255, 90, 90), "boss")
	action(g, "Almost dead", Color3.fromRGB(255, 160, 60), "bossPresque")
	action(g, "Stop the boss", Color3.fromRGB(150, 150, 165), "bossStop")
	for i, t in Config.BOSS.types do
		action(g, t.nom, t.couleur, "boss", i)
	end

	-- Coffres d'aura
	g = section("AURA CHESTS (like after a boss)")
	for i, c in Config.COFFRES_BOSS do
		action(g, c.nom, c.couleur, "coffre", i)
	end

	-- Argent
	g = section("MONEY")
	for _, m in { 1e3, 1e6, 1e9, 1e12 } do
		action(g, "+" .. Config.abreger(m), Color3.fromRGB(255, 205, 60), "argent", m)
	end

	-- Tout débloquer (pour tester)
	g = section("UNLOCK ALL")
	action(g, "Full index", Color3.fromRGB(80, 175, 245), "indexComplet")
	action(g, "All pets", Color3.fromRGB(255, 130, 190), "tousLesPets")
	action(g, "Unlimited bag", Color3.fromRGB(90, 220, 160), "sacInfini")
	action(g, "All auras", Color3.fromRGB(200, 110, 255), "toutesAuras")
	action(g, "Magnet (test)", Color3.fromRGB(255, 200, 50), "aimant")

	-- Divers
	g = section("SKY AND PLAYER")
	action(g, "Day", Color3.fromRGB(120, 200, 255), "ciel", "jour")
	action(g, "Night", Color3.fromRGB(90, 70, 170), "ciel", "nuit")
	action(g, "Super speed", Color3.fromRGB(90, 230, 140), "vitesse")

	local function basculer()
		if fenetre.Visible then
			TweenService:Create(echelle, TweenInfo.new(0.15), { Scale = 0.8 }):Play()
			task.delay(0.15, function()
				fenetre.Visible = false
			end)
		else
			fenetre.Visible = true
			echelle.Scale = 0.8
			TweenService:Create(echelle, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
	end
	bouton.Activated:Connect(basculer)
	fermer.Activated:Connect(basculer)
	UserInputService.InputBegan:Connect(function(entree, traite)
		if not traite and entree.KeyCode == Enum.KeyCode.F2 then
			basculer()
		end
	end)
end

if joueur:GetAttribute("Admin") then
	demarrer()
else
	local connexion
	connexion = joueur:GetAttributeChangedSignal("Admin"):Connect(function()
		if joueur:GetAttribute("Admin") then
			connexion:Disconnect()
			demarrer()
		end
	end)
end
