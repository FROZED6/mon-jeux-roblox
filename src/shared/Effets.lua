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

-- aura de lumière (pack « Light ») : particules et lumières du pack, à mettre dans une pièce qui suit le pet
function Effets.aura()
	local p = pack("light", "lamp") or pack("aura")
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
