-- Effets en carrés noirs : une particule (ou un rayon, une traînée) dont l'image ne se charge pas
-- (refusée par Roblox, supprimée, privée...) s'affiche en carrés noirs ou blancs.
-- Ce script essaie de charger l'image de chaque effet chez le joueur : si elle ne se charge pas, l'effet est éteint.
-- Les particules sans image du tout (carrés) sont éteintes aussi.
local ContentProvider = game:GetService("ContentProvider")

local etats = {} -- [image] = "ok" | "rate" | "attente"
local enAttente = {} -- [image] = { effets... }

local function estEffet(objet)
	return objet:IsA("ParticleEmitter") or objet:IsA("Beam") or objet:IsA("Trail")
end

local function eteindre(effet)
	pcall(function()
		effet.Enabled = false
	end)
	if effet:IsA("ParticleEmitter") then
		pcall(function()
			effet:Clear()
		end)
	end
end

local function verifier(effet)
	local image = effet.Texture
	if image == nil or image == "" then
		-- une particule sans image = des carrés ; un rayon ou une traînée sans image = une couleur unie (voulu)
		if effet:IsA("ParticleEmitter") then
			eteindre(effet)
		end
		return
	end
	-- les images de Roblox lui-même se chargent toujours
	if image:sub(1, 11) == "rbxasset://" then
		return
	end
	local etat = etats[image]
	if etat == "ok" then
		return
	elseif etat == "rate" then
		eteindre(effet)
		return
	end
	enAttente[image] = enAttente[image] or {}
	table.insert(enAttente[image], effet)
	if etat == "attente" then
		return
	end
	etats[image] = "attente"
	task.spawn(function()
		local resultat = "ok"
		pcall(function()
			ContentProvider:PreloadAsync({ image }, function(_, statut)
				if statut == Enum.AssetFetchStatus.Failure or statut == Enum.AssetFetchStatus.TimedOut then
					resultat = "rate"
				end
			end)
		end)
		etats[image] = resultat
		if resultat == "rate" then
			for _, e in enAttente[image] do
				if e.Parent then
					eteindre(e)
				end
			end
		end
		enAttente[image] = nil
	end)
end

task.wait(3)
for _, d in workspace:GetDescendants() do
	if estEffet(d) then
		verifier(d)
	end
end
workspace.DescendantAdded:Connect(function(d)
	if estEffet(d) then
		task.defer(verifier, d)
	end
end)
