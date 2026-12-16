-- Tous les bruitages du jeu, au même endroit.
-- Pour changer un son : remplace l'adresse par "rbxassetid://" suivi du numéro (ID) du son
-- trouvé dans la Boîte à outils (onglet Audio) de Roblox Studio.
local Sons = {}

Sons.LISTE = {
	Clic = { id = "rbxasset://sounds/clickfast.wav", volume = 0.6 },
	OuvrirMenu = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.4 },
	FermerMenu = { id = "rbxasset://sounds/clickfast.wav", volume = 0.4 },
	Achat = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.6 },
	Refus = { id = "rbxasset://sounds/uuhhh.mp3", volume = 0.3 },
	Secousse = { id = "rbxasset://sounds/snap.wav", volume = 0.5 },
	Craquement = { id = "rbxasset://sounds/collide.wav", volume = 0.9 },
	Revelation = { id = "rbxasset://sounds/victory.wav", volume = 0.5 },
	Meteorite = { id = "rbxasset://sounds/Rocket whoosh 01.wav", volume = 0.8 },
	Impact = { id = "rbxasset://sounds/collide.wav", volume = 1 },
	NouveauStock = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.7 },
	Trouvaille = { id = "rbxasset://sounds/clickfast.wav", volume = 0.35 },
	Teleport = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.5 },
	Sprint = { id = "rbxasset://sounds/clickfast.wav", volume = 0.3 },
}

local SoundService = game:GetService("SoundService")
local enCache = {}

-- Joue un son pour ce joueur (à utiliser dans les scripts côté joueur)
function Sons.jouer(nom, hauteur)
	local infos = Sons.LISTE[nom]
	if not infos or infos.id == "" then
		return
	end
	local son = enCache[nom]
	if not son then
		son = Instance.new("Sound")
		son.SoundId = infos.id
		son.Volume = infos.volume
		son.Parent = SoundService
		enCache[nom] = son
	end
	local copie = son:Clone()
	copie.PlaybackSpeed = hauteur or 1
	copie.Parent = SoundService
	copie:Play()
	copie.Ended:Connect(function()
		copie:Destroy()
	end)
	task.delay(10, function()
		if copie.Parent then
			copie:Destroy()
		end
	end)
end

-- Joue un son dans le monde, entendu autour d'un objet (côté serveur ou joueur)
function Sons.jouerSur(partie, nom, hauteur)
	local infos = Sons.LISTE[nom]
	if not infos or infos.id == "" or not partie then
		return
	end
	local son = Instance.new("Sound")
	son.SoundId = infos.id
	son.Volume = infos.volume
	son.PlaybackSpeed = hauteur or 1
	son.RollOffMaxDistance = 80
	son.Parent = partie
	son:Play()
	task.delay(6, function()
		son:Destroy()
	end)
end

return Sons
