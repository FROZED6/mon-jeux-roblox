-- Logo de l'argent ($) et du boost x2, en dessin plat propre (même famille que PieceP).
-- PieceArgent.dessiner(cadre, z, epaisseur)      : pièce d'or avec tranche, creux, $ et reflet
-- PieceArgent.dessinerBoost(cadre, z, epaisseur) : pastille verte « x2 » (le x petit, le 2 gros)
-- cadre : un Frame carré (son fond devient transparent). epaisseur : contour en pixels (2 par défaut).
local PieceArgent = {}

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
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = f
	return s
end
local function degrade(f, haut, bas)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(haut, bas)
	g.Parent = f
end
local function lettre(parent, texte, props, couleurContour, epaisseur)
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = texte
	t.TextColor3 = Color3.fromRGB(255, 252, 238)
	for cle, valeur in props do
		(t :: any)[cle] = valeur
	end
	local s = Instance.new("UIStroke")
	s.Color = couleurContour
	s.Thickness = epaisseur
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = t
	t.Parent = parent
	return t
end
local function vider(cadre)
	cadre.BackgroundTransparency = 1
	for _, enfant in cadre:GetChildren() do
		if enfant:IsA("UIStroke") or enfant:IsA("UICorner") or enfant:IsA("UIGradient") or enfant:IsA("TextLabel") then
			enfant:Destroy()
		end
	end
end

-- base commune : tranche décalée vers le bas (épaisseur), face en dégradé, creux intérieur, reflet
local function medaille(cadre, z, ep, c)
	local tranche = cadreVide(cadre, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(0.92, 0.92),
		BackgroundTransparency = 0, BackgroundColor3 = c.tranche, ZIndex = z })
	rond(tranche)
	contour(tranche, c.contour, ep)
	local face = cadreVide(cadre, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.92, 0.92),
		BackgroundTransparency = 0, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = z + 1 })
	rond(face)
	degrade(face, c.clair, c.fonce)
	contour(face, c.contour, ep)
	local creux = cadreVide(face, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.74, 0.74),
		BackgroundTransparency = 0, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = z + 2 })
	rond(creux)
	degrade(creux, c.fonce, c.clair:Lerp(c.fonce, 0.35))
	contour(creux, c.lisere, math.max(1, ep * 0.6)).Transparency = 0.15
	local reflet = cadreVide(face, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.3, 0.22), Size = UDim2.fromScale(0.24, 0.11),
		Rotation = -35, BackgroundTransparency = 0.4, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = z + 4 })
	rond(reflet)
	return face
end

local OR = {
	clair = Color3.fromRGB(255, 232, 120),
	fonce = Color3.fromRGB(242, 166, 34),
	tranche = Color3.fromRGB(200, 120, 20),
	contour = Color3.fromRGB(118, 64, 10),
	lisere = Color3.fromRGB(255, 244, 180),
}
local VERT = {
	clair = Color3.fromRGB(140, 245, 160),
	fonce = Color3.fromRGB(34, 180, 96),
	tranche = Color3.fromRGB(22, 128, 70),
	contour = Color3.fromRGB(12, 78, 42),
	lisere = Color3.fromRGB(200, 255, 210),
}

function PieceArgent.dessiner(cadre, z, epaisseur)
	z = z or cadre.ZIndex
	local ep = epaisseur or 2
	vider(cadre)
	local face = medaille(cadre, z, ep, OR)
	lettre(face, "$", { Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.62, 0.62), ZIndex = z + 3 }, OR.contour, math.max(1, ep * 0.75))
end

function PieceArgent.dessinerBoost(cadre, z, epaisseur)
	z = z or cadre.ZIndex
	local ep = epaisseur or 2
	vider(cadre)
	local face = medaille(cadre, z, ep, VERT)
	lettre(face, "x", { Position = UDim2.fromScale(0.3, 0.58), Size = UDim2.fromScale(0.3, 0.32), ZIndex = z + 3 }, VERT.contour, math.max(1, ep * 0.75))
	lettre(face, "2", { Position = UDim2.fromScale(0.6, 0.5), Size = UDim2.fromScale(0.5, 0.62), ZIndex = z + 3 }, VERT.contour, math.max(1, ep * 0.75))
end

return PieceArgent
