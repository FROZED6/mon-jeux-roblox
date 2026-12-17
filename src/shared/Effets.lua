-- Effets de particules venus des packs (« Sparkle Effect », « Sparks », « Sparkle », « Snow »... dans ServerStorage).
-- Le serveur les copie dans ReplicatedStorage/Effets3D/<nom du pack> (voir Modeles3D.server.lua).
--   Effets.etincelles()            : le scintillement (« Sparkle Effect ») pour les pets et objets rares, ou nil
--   Effets.active(mot)             : copie allumée d'un effet (ex. « snow »), ou nil
--   Effets.copie(mot)              : copie éteinte, à faire jaillir avec :Emit(n), ou nil
--   Effets.jaillir(mot, pos, n)    : une gerbe de particules à un endroit, puis elle disparaît
--   Effets.aura()                  : l'aura de lumière (« Light ») pour les pets les plus rares
--   Effets.electricite()           : toutes les copies allumées du pack d'éclairs de couleur (« Sparkle »)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local Effets = {}

local function packs()
	local dossier = ReplicatedStorage:FindFirstChild("Effets3D")
	return dossier and dossier:GetChildren() or {}
end

-- le pack qui convient : nom exact d'abord, sinon un nom qui contient le mot
-- (sans confondre « Sparks » et « Sparkle », ni « Sparkle » et « Sparkle Effect »)
local function pack(mot: string, exclus: string?)
	local trouve = nil
	mot = (string.gsub(mot, "%s", ""))
	if exclus then
		exclus = (string.gsub(exclus, "%s", ""))
	end
	for _, p in packs() do
		local nom = (string.gsub(string.lower(p.Name), "[%s_%-]", ""))
		if nom == mot then
			return p
		end
		if not trouve and nom:find(mot, 1, true) and not (exclus and nom:find(exclus, 1, true)) then
			trouve = p
		end
	end
	return trouve
end

local function emetteur(mot, exclus)
	local p = pack(mot, exclus)
	return p and p:FindFirstChildWhichIsA("ParticleEmitter", true)
end

function Effets.etincelles()
	local effet = emetteur("sparkle effect") or emetteur("glow")
	if not effet then
		return nil
	end
	local copie = effet:Clone()
	copie.Name = "Etincelles"
	copie.Enabled = true
	return copie
end

function Effets.active(mot)
	local effet = emetteur(mot)
	if not effet then
		return nil
	end
	local c = effet:Clone()
	c.Enabled = true
	return c
end

function Effets.copie(mot)
	local effet = emetteur(mot, mot == "spark" and "sparkle" or nil)
	if not effet then
		return nil
	end
	local c = effet:Clone()
	c.Enabled = false
	c.Rate = 0
	return c
end

function Effets.jaillir(mot, position, nombre, couleur)
	local copie = Effets.copie(mot)
	if not copie then
		return false
	end
	local support = Instance.new("Part")
	support.Anchored = true
	support.CanCollide = false
	support.CanQuery = false
	support.CanTouch = false
	support.Transparency = 1
	support.Size = Vector3.new(0.2, 0.2, 0.2)
	support.CFrame = CFrame.new(position)
	if couleur then
		copie.Color = ColorSequence.new(couleur)
	end
	copie.Parent = support
	support.Parent = workspace
	copie:Emit(nombre or 20)
	Debris:AddItem(support, copie.Lifetime.Max + 0.5)
	return true
end

-- Impact d'un coup (sur le boss...) : un éclair blanc en étoile, une onde en anneau, un petit nuage de poussière
-- et des éclats de pierre qui volent et retombent. Tout est fait ici (pas de particules carrées qui brillent).
function Effets.impact(position, couleur, fort)
	local RunService = game:GetService("RunService")
	local TweenService = game:GetService("TweenService")
	couleur = couleur or Color3.fromRGB(255, 240, 200)
	local taille = fort and 1.5 or 1
	local support = Instance.new("Part")
	support.Name = "Impact"
	support.Anchored = true
	support.CanCollide = false
	support.CanQuery = false
	support.CanTouch = false
	support.Transparency = 1
	support.Size = Vector3.new(0.2, 0.2, 0.2)
	support.CFrame = CFrame.new(position)
	support.Parent = workspace
	Debris:AddItem(support, 1.2)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(5 * taille, 5 * taille)
	gui.LightInfluence = 0
	gui.AlwaysOnTop = false
	gui.Parent = support
	local function rond(parent, couleurRond, transparence)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.Size = UDim2.fromScale(0.2, 0.2)
		f.BackgroundColor3 = couleurRond
		f.BackgroundTransparency = transparence
		f.BorderSizePixel = 0
		Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
		f.Parent = parent
		return f
	end
	-- coeur blanc qui éclate
	local coeur = rond(gui, Color3.new(1, 1, 1), 0)
	TweenService:Create(coeur, TweenInfo.new(0.18, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(0.55, 0.55), BackgroundTransparency = 1 }):Play()
	-- étoile : des pointes fines et effilées (dégradé), de la couleur de l'arme
	local nombre = fort and 8 or 6
	for k = 1, nombre do
		local pointe = Instance.new("Frame")
		pointe.AnchorPoint = Vector2.new(0.5, 0.5)
		pointe.Position = UDim2.fromScale(0.5, 0.5)
		pointe.Size = UDim2.fromScale(0.05, 0.1)
		pointe.Rotation = k / nombre * 360 + math.random(-12, 12)
		pointe.BackgroundColor3 = Color3.new(1, 1, 1)
		pointe.BorderSizePixel = 0
		Instance.new("UICorner", pointe).CornerRadius = UDim.new(1, 0)
		local degrade = Instance.new("UIGradient")
		degrade.Rotation = 90
		degrade.Color = ColorSequence.new(couleur, Color3.new(1, 1, 1))
		degrade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) })
		degrade.Parent = pointe
		pointe.Parent = gui
		local longueur = (k % 2 == 0 and 0.95 or 0.6) * (0.85 + math.random() * 0.3)
		TweenService:Create(pointe, TweenInfo.new(0.22, Enum.EasingStyle.Quart), { Size = UDim2.fromScale(0.025, longueur), BackgroundTransparency = 1 }):Play()
	end
	-- onde en anneau
	local anneau = rond(gui, couleur, 1)
	local trait = Instance.new("UIStroke")
	trait.Color = couleur:Lerp(Color3.new(1, 1, 1), 0.4)
	trait.Thickness = 5
	trait.Parent = anneau
	TweenService:Create(anneau, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(1, 1) }):Play()
	TweenService:Create(trait, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { Transparency = 1, Thickness = 1 }):Play()
	-- poussière douce
	local poussiere = Instance.new("ParticleEmitter")
	poussiere.Texture = "rbxasset://textures/particles/smoke_main.dds"
	poussiere.Color = ColorSequence.new(Color3.fromRGB(200, 192, 180))
	poussiere.LightEmission = 0
	poussiere.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6 * taille), NumberSequenceKeypoint.new(1, 2.2 * taille) })
	poussiere.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	poussiere.Lifetime = NumberRange.new(0.4, 0.7)
	poussiere.Speed = NumberRange.new(3, 6)
	poussiere.Drag = 5
	poussiere.SpreadAngle = Vector2.new(180, 180)
	poussiere.Rotation = NumberRange.new(0, 360)
	poussiere.Rate = 0
	poussiere.Parent = support
	poussiere:Emit(fort and 8 or 5)
	-- éclats de pierre
	for _ = 1, fort and 7 or 4 do
		local eclat = Instance.new("Part")
		eclat.Anchored = true
		eclat.CanCollide = false
		eclat.CanQuery = false
		eclat.CanTouch = false
		eclat.CastShadow = false
		eclat.Material = Enum.Material.Slate
		eclat.Color = Color3.fromRGB(140, 134, 128):Lerp(Color3.fromRGB(90, 86, 82), math.random())
		local t = 0.2 + math.random() * 0.3
		eclat.Size = Vector3.new(t, t * 0.7, t * 0.9)
		local vitesse = Vector3.new(math.random() - 0.5, 0.6 + math.random() * 0.6, math.random() - 0.5).Unit * (10 + math.random() * 8)
		local tourne = Vector3.new(math.random() * 14, math.random() * 14, math.random() * 14)
		eclat.CFrame = CFrame.new(position)
		eclat.Parent = workspace
		local debut = os.clock()
		local lien
		lien = RunService.Heartbeat:Connect(function()
			local dt = os.clock() - debut
			if dt > 0.75 then
				lien:Disconnect()
				eclat:Destroy()
				return
			end
			eclat.CFrame = CFrame.new(position + vitesse * dt + Vector3.new(0, -40 * dt * dt / 2, 0)) * CFrame.Angles(tourne.X * dt, tourne.Y * dt, tourne.Z * dt)
			eclat.Transparency = math.max(0, (dt - 0.5) / 0.25)
		end)
	end
end

-- aura de lumière (pack « Light ») : particules et lumières du pack, à mettre dans une pièce qui suit le pet
function Effets.aura()
	-- (pas le pack d'auras : ses auras sont posées une par une, voir AurasPack)
	local p = pack("light", "lamp")
	if not p then
		return {}
	end
	local liste = {}
	for _, d in p:GetDescendants() do
		if d:IsA("ParticleEmitter") or d:IsA("Light") then
			local c = d:Clone()
			c.Enabled = true
			table.insert(liste, c)
		end
	end
	return liste
end

function Effets.electricite()
	local p = pack("sparkle", "effect") or pack("electr") or pack("lightning")
	if not p then
		return {}
	end
	local liste = {}
	for _, d in p:GetDescendants() do
		if d:IsA("ParticleEmitter") then
			local c = d:Clone()
			c.Enabled = true
			table.insert(liste, c)
		end
	end
	return liste
end

return Effets
