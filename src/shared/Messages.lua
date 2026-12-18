-- Messages à l'écran (côté joueur) : TOUS les messages du jeu passent par ici,
-- pour qu'ils aient la même taille, le même style (texte simple avec un contour, sans fond)
-- et apparaissent au même endroit, au milieu de l'écran. Les anciens montent pour laisser la place.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Messages = {}

local ecran = nil
local affiches = {}
local MAX = 4
local placer -- défini plus bas

local function obtenirEcran()
	if ecran and ecran.Parent then
		return ecran
	end
	local joueur = Players.LocalPlayer
	ecran = Instance.new("ScreenGui")
	ecran.Name = "Messages"
	ecran.ResetOnSpawn = false
	ecran.IgnoreGuiInset = true
	ecran.DisplayOrder = 20
	ecran.Parent = joueur:WaitForChild("PlayerGui")
	return ecran
end

local function tween(objet, duree, props, style)
	local t = TweenService:Create(objet, TweenInfo.new(duree, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local RunService = game:GetService("RunService")

-- couleurs de chaque morceau qui brille (dégradé qui défile)
local brillants = {}
RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for degrade in brillants do
		if degrade.Parent then
			degrade.Offset = Vector2.new(math.sin(t * 2.2) * 0.35, 0)
			if degrade:GetAttribute("ArcEnCiel") then
				local cles = {}
				for k = 0, 6 do
					table.insert(cles, ColorSequenceKeypoint.new(k / 6, Color3.fromHSV((t * 0.25 + k / 6) % 1, 0.6, 1)))
				end
				degrade.Color = ColorSequence.new(cles)
			end
		else
			brillants[degrade] = nil
		end
	end
end)

local ECART = 0.06
placer = function()
	local n = #affiches
	for i, l in affiches do
		if l.Parent then
			local base = l:GetAttribute("Base") or 0.4
			-- en haut de l'écran (pendant l'apparition d'un pet) les anciens descendent, sinon ils montent
			local sens = base < 0.2 and 1 or -1
			tween(l, 0.2, { Position = UDim2.fromScale(0.5, base + sens * (n - i) * ECART) })
		end
	end
end

-- afficherMorceaux({ { texte = "...", couleur = c, couleur2 = c2?, contour = c3?, arcenciel = bool? }, ... }, duree)
-- Chaque morceau a sa propre couleur et son propre contour (nom du pet, taille, rareté...).
function Messages.afficherMorceaux(morceaux, duree)
	local parent = obtenirEcran()
	while #affiches >= MAX do
		local plusVieux = table.remove(affiches, 1)
		plusVieux:Destroy()
	end
	local camera = workspace.CurrentCamera
	local hauteurEcran = camera and camera.ViewportSize.Y or 800
	local tailleTexte = math.clamp(math.floor(hauteurEcran * 0.034), 16, 32)
	local ligne = Instance.new("Frame")
	ligne.AnchorPoint = Vector2.new(0.5, 0.5)
	-- pendant l'apparition d'un pet (œuf ouvert), le message passe tout en haut pour ne pas être caché par le pet
	local joueurLocal = game:GetService("Players").LocalPlayer
	local guiJoueur = joueurLocal and joueurLocal:FindFirstChild("PlayerGui")
	local revelation = guiJoueur and guiJoueur:FindFirstChild("RevelationPet", true)
	ligne.Position = UDim2.fromScale(0.5, revelation and 0.09 or 0.4)
	ligne:SetAttribute("Base", revelation and 0.09 or 0.4)
	ligne.Size = UDim2.new(0.9, 0, 0, tailleTexte + 8)
	ligne.BackgroundTransparency = 1
	ligne.ZIndex = 50
	local disposition = Instance.new("UIListLayout")
	disposition.FillDirection = Enum.FillDirection.Horizontal
	disposition.HorizontalAlignment = Enum.HorizontalAlignment.Center
	disposition.VerticalAlignment = Enum.VerticalAlignment.Center
	disposition.SortOrder = Enum.SortOrder.LayoutOrder
	disposition.Padding = UDim.new(0, math.floor(tailleTexte * 0.25))
	disposition.Parent = ligne
	local etiquettes = {}
	for i, m in morceaux do
		local t = Instance.new("TextLabel")
		t.LayoutOrder = i
		t.AutomaticSize = Enum.AutomaticSize.X
		t.Size = UDim2.new(0, 0, 1, 0)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.LuckiestGuy
		t.TextSize = tailleTexte
		t.Text = m.texte
		t.TextColor3 = (m.couleur2 or m.arcenciel) and Color3.new(1, 1, 1) or (m.couleur or Color3.fromRGB(255, 230, 120))
		t.ZIndex = 50
		-- le dégradé teinte aussi le contour : un contour clair devient une tache, donc il reste toujours foncé
		local contour = Instance.new("UIStroke")
		contour.Thickness = m.contour and 3.2 or 2.5
		contour.Color = m.contour or Color3.fromRGB(25, 20, 35)
		contour.Parent = t
		if m.couleur2 or m.arcenciel then
			local degrade = Instance.new("UIGradient")
			degrade.Color = ColorSequence.new(m.couleur or Color3.new(1, 1, 1), m.couleur2 or Color3.new(1, 1, 1))
			degrade:SetAttribute("ArcEnCiel", m.arcenciel == true)
			degrade.Parent = t
			brillants[degrade] = true
		end
		t:GetPropertyChangedSignal("TextTransparency"):Connect(function()
			contour.Transparency = t.TextTransparency
		end)
		t.Parent = ligne
		table.insert(etiquettes, t)
	end
	local echelle = Instance.new("UIScale")
	echelle.Scale = 0.6
	echelle.Parent = ligne
	ligne.Parent = parent
	table.insert(affiches, ligne)
	-- chaque message a sa propre ligne, calculée depuis sa place dans la liste (le plus récent en bas) :
	-- deux messages qui arrivent en même temps ne se superposent plus
	placer()
	tween(echelle, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(duree or 3.2, function()
		if not ligne.Parent then
			return
		end
		for _, t in etiquettes do
			tween(t, 0.4, { TextTransparency = 1 })
		end
		task.wait(0.45)
		local i = table.find(affiches, ligne)
		if i then
			table.remove(affiches, i)
		end
		ligne:Destroy()
		placer()
	end)
end

-- afficher("Texte", couleur, duree) : un message simple, d'une seule couleur
function Messages.afficher(message, couleur, duree)
	Messages.afficherMorceaux({ { texte = message, couleur = couleur } }, duree)
end

return Messages
