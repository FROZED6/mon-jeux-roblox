-- Mer de nuages sous l'île des parcours (plus basse de 30 % et 50 % plus grande) : vue seulement par le joueur qui est là-haut,
-- pour ne pas voir directement la carte tout en bas (ça déconcentrait pendant les sauts).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Sons = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sons"))

local joueur = Players.LocalPlayer
-- l'île des parcours est loin de la carte : le serveur donne sa position
-- (et l'arène des boss aussi : même mer de nuages en dessous)
local origineActuelle = workspace:GetAttribute("OrigineParcours") or Vector3.new(6000, 600, 0)
local function origine()
	return origineActuelle
end
local function ileProche(position)
	for _, nom in { "OrigineParcours", "OrigineArene" } do
		local o = workspace:GetAttribute(nom)
		if o and (Vector3.new(position.X, 0, position.Z) - Vector3.new(o.X, 0, o.Z)).Magnitude < 1500 then
			return o
		end
	end
	return nil
end
local HAUTEUR_ILE = origine().Y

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
		p.CFrame = CFrame.new(origine().X, y, origine().Z)
		p.Parent = dossier
	end
	couche(HAUTEUR_ILE - 91, 0.35, Color3.fromRGB(255, 255, 255))
	couche(HAUTEUR_ILE - 107, 0.15, Color3.fromRGB(240, 246, 255))
	couche(HAUTEUR_ILE - 125, 0, Color3.fromRGB(225, 235, 250))
	-- gros nuages ronds posés sur la couche, pour donner du relief
	local hasard = Random.new(4)
	for _ = 1, 100 do
		local a = hasard:NextNumber(0, math.pi * 2)
		local r = hasard:NextNumber(135, 980)
		local taille = hasard:NextNumber(45, 105)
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
			p.CFrame = CFrame.new(origine().X + math.cos(a) * r + (k - 1) * taille * 0.55, HAUTEUR_ILE - 104 + hasard:NextNumber(-6, 9),
				origine().Z + math.sin(a) * r + hasard:NextNumber(-8, 8))
			p.Parent = dossier
		end
	end
	dossier.Parent = workspace
	return dossier
end

-- vent doux en fond quand on est sur l'île (son « wind » posé dans ServerStorage), pas trop fort
local vent = nil
local function demarrerVent()
	local source = Sons.sonDuPack({ "wind", "vent" })
	if not source then
		return
	end
	vent = Instance.new("Sound")
	vent.Name = "VentParcours"
	vent.SoundId = source.SoundId
	vent.Looped = true
	vent.Volume = 0
	vent.SoundGroup = Sons.groupe("Ambiance")
	vent.Parent = game:GetService("SoundService")
	vent:Play()
	game:GetService("TweenService"):Create(vent, TweenInfo.new(2), { Volume = 0.12 }):Play()
end

-- bruitage quand on tombe ou qu'on touche un piège
local remotes = ReplicatedStorage:WaitForChild("Remotes")
task.spawn(function()
	local evMort = remotes:WaitForChild("ParcoursMort", 30)
	if evMort then
		evMort.OnClientEvent:Connect(function()
			Sons.jouer("Mort")
		end)
	end
end)

RunService.Heartbeat:Connect(function()
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	local o = racine and ileProche(racine.Position)
	local enHaut = o ~= nil
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if enHaut and nuages and o ~= origineActuelle then
		nuages:Destroy() -- on est passé d'une île à l'autre
		nuages = nil
	end
	if enHaut and not nuages then
		origineActuelle = o
		HAUTEUR_ILE = o.Y
		if vent then
			vent:Destroy()
			vent = nil
		end
		nuages = creerNuages()
		demarrerVent()
		if atmosphere and not densiteNormale then
			densiteNormale = atmosphere.Density
			atmosphere.Density = math.max(atmosphere.Density, 0.45)
		end
	elseif not enHaut and nuages then
		nuages:Destroy()
		nuages = nil
		if vent then
			vent:Destroy()
			vent = nil
		end
		if atmosphere and densiteNormale then
			atmosphere.Density = densiteNormale
			densiteNormale = nil
		end
	end
end)

-- ===== Passage du portail des parcours (aller ou retour) =====
-- L'écran se voile doucement pendant que le jeu charge l'endroit d'arrivée, puis revient : on ne voit rien se recharger.
do
	local TweenService = game:GetService("TweenService")
	local voile = nil
	local function cacher()
		if voile then
			local v = voile
			voile = nil
			local t = TweenService:Create(v.fond, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 })
			t:Play()
			t.Completed:Connect(function()
				v.ecran:Destroy()
			end)
		end
	end
	local evTransition = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("TransitionParcours", 30)
	if evTransition then
		evTransition.OnClientEvent:Connect(function(etape)
			if etape == "debut" then
				cacher()
				local ecran = Instance.new("ScreenGui")
				ecran.Name = "VoileParcours"
				ecran.IgnoreGuiInset = true
				ecran.ScreenInsets = Enum.ScreenInsets.None
				ecran.ResetOnSpawn = false
				ecran.DisplayOrder = 900
				local fond = Instance.new("Frame")
				fond.Size = UDim2.fromScale(1, 1)
				fond.BorderSizePixel = 0
				fond.BackgroundColor3 = Color3.new(1, 1, 1)
				fond.BackgroundTransparency = 1
				local degrade = Instance.new("UIGradient")
				degrade.Rotation = 90
				degrade.Color = ColorSequence.new(Color3.fromRGB(200, 230, 255), Color3.fromRGB(240, 225, 255))
				degrade.Parent = fond
				fond.Parent = ecran
				ecran.Parent = joueur:WaitForChild("PlayerGui")
				TweenService:Create(fond, TweenInfo.new(0.28, Enum.EasingStyle.Quad), { BackgroundTransparency = 0 }):Play()
				local ce = { ecran = ecran, fond = fond }
				voile = ce
				-- sécurité : le voile s'en va tout seul
				task.delay(6, function()
					if voile == ce then
						cacher()
					end
				end)
			elseif etape == "fin" then
				cacher()
			end
		end)
	end
end
