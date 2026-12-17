-- Effets de particules venus des packs (ex. « Sparkle Effect », « Sparks » insérés dans ServerStorage).
-- Le serveur les copie dans ReplicatedStorage/Effets3D (voir Modeles3D.server.lua), chacun au nom de son pack.
-- Effets.etincelles() : copie de l'effet scintillant (« sparkle »), ou nil s'il n'y en a pas.
-- Effets.jaillir(mot, position, nombre) : une gerbe de particules (ex. « spark », de la poussière) à un endroit, puis elle disparaît.
-- Effets.copie(mot) : une copie éteinte d'un effet, à faire jaillir avec :Emit(n).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local Effets = {}

local function trouver(mot)
	local dossier = ReplicatedStorage:FindFirstChild("Effets3D")
	if not dossier then
		return nil
	end
	local premier = nil
	for _, e in dossier:GetChildren() do
		if e:IsA("ParticleEmitter") then
			local nom = string.lower(e.Name)
			if nom:find(mot, 1, true) and not (mot == "spark" and nom:find("sparkle", 1, true)) then
				return e
			end
			premier = premier or e
		end
	end
	return nil, premier
end

function Effets.etincelles()
	local effet, premier = trouver("sparkle")
	effet = effet or premier
	if not effet then
		return nil
	end
	local copie = effet:Clone()
	copie.Name = "Etincelles"
	copie.Enabled = true
	return copie
end

-- copie d'un effet du pack tel quel, allumé (ex. « snow » pour la tempête de neige), ou nil
function Effets.active(mot)
	local effet = trouver(mot)
	if not effet then
		return nil
	end
	local c = effet:Clone()
	c.Enabled = true
	return c
end

-- copie d'un effet du pack (par un mot de son nom), éteinte : on l'utilise avec :Emit(n)
function Effets.copie(mot)
	local effet = trouver(mot)
	if not effet then
		return nil
	end
	local c = effet:Clone()
	c.Enabled = false
	c.Rate = 0
	return c
end

function Effets.jaillir(mot, position, nombre, couleur)
	local effet = trouver(mot)
	if not effet then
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
	local copie = effet:Clone()
	copie.Enabled = false
	if couleur then
		copie.Color = ColorSequence.new(couleur)
	end
	copie.Parent = support
	support.Parent = workspace
	copie:Emit(nombre or 20)
	Debris:AddItem(support, copie.Lifetime.Max + 0.5)
	return true
end

return Effets
