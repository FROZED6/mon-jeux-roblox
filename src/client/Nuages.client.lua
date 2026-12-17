-- Mer de nuages sous l'île des parcours : vue seulement par le joueur qui est là-haut,
-- pour ne pas voir directement la carte tout en bas (ça déconcentrait pendant les sauts).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local joueur = Players.LocalPlayer
local HAUTEUR_ILE = 650
local SEUIL = 450 -- au-dessus de cette hauteur, on est dans le ciel

local nuages = nil
local densiteNormale = nil

local function creerNuages()
	local dossier = Instance.new("Folder")
	dossier.Name = "MerDeNuages"
	local function couche(y, transparence, couleur)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = couleur
		p.Transparency = transparence
		p.Size = Vector3.new(2048, 1, 2048)
		p.CFrame = CFrame.new(0, y, 0)
		p.Parent = dossier
	end
	couche(HAUTEUR_ILE - 70, 0.35, Color3.fromRGB(255, 255, 255))
	couche(HAUTEUR_ILE - 82, 0.15, Color3.fromRGB(240, 246, 255))
	couche(HAUTEUR_ILE - 96, 0, Color3.fromRGB(225, 235, 250))
	-- gros nuages ronds posés sur la couche, pour donner du relief
	local hasard = Random.new(4)
	for _ = 1, 70 do
		local a = hasard:NextNumber(0, math.pi * 2)
		local r = hasard:NextNumber(90, 700)
		local taille = hasard:NextNumber(30, 70)
		for k = 0, 2 do
			local p = Instance.new("Part")
			p.Shape = Enum.PartType.Ball
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Material = Enum.Material.SmoothPlastic
			p.Color = Color3.fromRGB(250, 252, 255)
			p.Size = Vector3.one * taille * (1 - k * 0.2)
			p.CFrame = CFrame.new(math.cos(a) * r + (k - 1) * taille * 0.55, HAUTEUR_ILE - 80 + hasard:NextNumber(-4, 6), math.sin(a) * r + hasard:NextNumber(-8, 8))
			p.Parent = dossier
		end
	end
	dossier.Parent = workspace
	return dossier
end

RunService.Heartbeat:Connect(function()
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	local enHaut = racine ~= nil and racine.Position.Y > SEUIL
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if enHaut and not nuages then
		nuages = creerNuages()
		if atmosphere then
			densiteNormale = atmosphere.Density
			atmosphere.Density = math.max(atmosphere.Density, 0.45)
		end
	elseif not enHaut and nuages then
		nuages:Destroy()
		nuages = nil
		if atmosphere and densiteNormale then
			atmosphere.Density = densiteNormale
		end
	end
end)
