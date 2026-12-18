-- Logo de la monnaie P (points de temps de jeu) : une pièce violette en forme de chronomètre.
-- Même style cartoon que le reste (dégradé, contour foncé, reflet), avec le bouton doré du chrono en haut
-- et 4 petits repères d'horloge autour du P : on comprend que les P viennent du temps passé dans le jeu.
-- PieceP.dessiner(cadre, z) : dessine le logo dans un Frame carré (son fond devient transparent).
local PieceP = {}

local VIOLET_CLAIR = Color3.fromRGB(196, 150, 255)
local VIOLET_FONCE = Color3.fromRGB(112, 58, 214)
local CONTOUR = Color3.fromRGB(56, 26, 112)
local OR = Color3.fromRGB(255, 208, 84)

local function cadreVide(parent, props)
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundTransparency = 1
	for cle, valeur in props do
		(f :: any)[cle] = valeur
	end
	f.Parent = parent
	return f
end
local function rond(f)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = f
end
local function contour(f, couleur, epaisseur)
	local s = Instance.new("UIStroke")
	s.Color = couleur
	s.Thickness = epaisseur
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = f
	return s
end

function PieceP.dessiner(cadre, z)
	z = z or cadre.ZIndex
	cadre.BackgroundTransparency = 1
	for _, enfant in cadre:GetChildren() do
		if enfant:IsA("UIStroke") or enfant:IsA("UICorner") or enfant:IsA("UIGradient") or enfant:IsA("TextLabel") then
			enfant:Destroy()
		end
	end
	-- bouton doré du chronomètre, qui dépasse en haut (derrière la pièce)
	local bouton = cadreVide(cadre, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.02), Size = UDim2.fromScale(0.3, 0.18),
		BackgroundTransparency = 0, BackgroundColor3 = OR, ZIndex = z })
	local coinBouton = Instance.new("UICorner")
	coinBouton.CornerRadius = UDim.new(0.35, 0)
	coinBouton.Parent = bouton
	contour(bouton, CONTOUR, 1.5)
	-- la pièce : dégradé violet, contour foncé
	local corps = cadreVide(cadre, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = z + 1 })
	rond(corps)
	local degrade = Instance.new("UIGradient")
	degrade.Rotation = 90
	degrade.Color = ColorSequence.new(VIOLET_CLAIR, VIOLET_FONCE)
	degrade.Parent = corps
	contour(corps, CONTOUR, 2)
	-- anneau intérieur plus clair
	local anneau = cadreVide(corps, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.8), ZIndex = z + 2 })
	rond(anneau)
	contour(anneau, Color3.fromRGB(226, 200, 255), 1.5).Transparency = 0.25
	-- 4 repères d'horloge (12, 3, 6, 9 heures)
	for k = 0, 3 do
		local a = k * math.pi / 2
		local repere = cadreVide(corps, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + math.sin(a) * 0.4, 0.5 - math.cos(a) * 0.4),
			Size = UDim2.fromScale(0.1, 0.1), BackgroundTransparency = 0, BackgroundColor3 = OR, ZIndex = z + 3 })
		rond(repere)
	end
	-- petit reflet en haut à gauche
	local reflet = cadreVide(corps, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.3, 0.24), Size = UDim2.fromScale(0.26, 0.13), Rotation = -35,
		BackgroundTransparency = 0.45, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = z + 3 })
	rond(reflet)
	-- le P, blanc avec un contour foncé
	local lettre = Instance.new("TextLabel")
	lettre.AnchorPoint = Vector2.new(0.5, 0.5)
	lettre.Position = UDim2.fromScale(0.52, 0.53)
	lettre.Size = UDim2.fromScale(0.62, 0.62)
	lettre.BackgroundTransparency = 1
	lettre.Font = Enum.Font.FredokaOne
	lettre.Text = "P"
	lettre.TextScaled = true
	lettre.TextColor3 = Color3.new(1, 1, 1)
	lettre.ZIndex = z + 4
	lettre.Parent = corps
	contour(lettre, CONTOUR, 1.5).ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	return corps
end

return PieceP
