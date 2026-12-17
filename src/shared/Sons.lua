-- Tous les bruitages du jeu, au même endroit.
-- Pour changer un son : remplace l'adresse par "rbxassetid://" suivi du numéro (ID) du son
-- trouvé dans la Boîte à outils (onglet Audio) de Roblox Studio.
local Sons = {}

-- hauteur : moins de 1 = plus grave. Les sons sont réglés graves et secs (pas de bruits aigus).
Sons.LISTE = {
	Clic = { id = "rbxasset://sounds/button.wav", volume = 0.45, hauteur = 0.8 },
	OuvrirMenu = { id = "rbxasset://sounds/swoosh.wav", volume = 0.25, hauteur = 1 },
	FermerMenu = { id = "rbxasset://sounds/swoosh.wav", volume = 0.2, hauteur = 0.8 },
	Achat = { id = "rbxasset://sounds/button.wav", volume = 0.6, hauteur = 0.65 },
	Refus = { id = "rbxasset://sounds/clickfast.wav", volume = 0.45, hauteur = 0.45 },
	Secousse = { id = "rbxasset://sounds/snap.wav", volume = 0.2, hauteur = 0.65 },
	Craquement = { id = "rbxasset://sounds/collide.wav", volume = 0.25, hauteur = 0.75 },
	Revelation = { id = "rbxasset://sounds/victory.wav", volume = 0.15, hauteur = 0.9 },
	Meteorite = { id = "rbxasset://sounds/Rocket whoosh 01.wav", volume = 0.25, hauteur = 0.8 },
	Impact = { id = "rbxasset://sounds/collide.wav", volume = 0.3, hauteur = 0.55 },
	NouveauStock = { id = "rbxasset://sounds/button.wav", volume = 0.5, hauteur = 0.7 },
	Trouvaille = { id = "rbxasset://sounds/clickfast.wav", volume = 0.2, hauteur = 0.7 },
	Teleport = { id = "rbxasset://sounds/swoosh.wav", volume = 0.35, hauteur = 0.85 },
	Sprint = { id = "rbxasset://sounds/swoosh.wav", volume = 0.15, hauteur = 1.1 },
}

local SoundService = game:GetService("SoundService")

-- volume général de tous les bruitages (1 = normal, 0.5 = moitié moins fort)
Sons.VOLUME_GENERAL = 0.6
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
		son.Volume = infos.volume * Sons.VOLUME_GENERAL
		son.Parent = SoundService
		enCache[nom] = son
	end
	local copie = son:Clone()
	copie.PlaybackSpeed = (hauteur or 1) * (infos.hauteur or 1)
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
	son.Volume = infos.volume * Sons.VOLUME_GENERAL
	son.PlaybackSpeed = (hauteur or 1) * (infos.hauteur or 1)
	son.RollOffMaxDistance = 80
	son.RollOffMinDistance = 5
	son.Parent = partie
	son:Play()
	task.delay(6, function()
		son:Destroy()
	end)
end

return Sons
