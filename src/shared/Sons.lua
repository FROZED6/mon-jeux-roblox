-- Tous les bruitages du jeu, au même endroit.
-- Pour changer un son : remplace l'adresse par "rbxassetid://" suivi du numéro (ID) du son
-- trouvé dans la Boîte à outils (onglet Audio) de Roblox Studio.
local Sons = {}

-- hauteur : moins de 1 = plus grave. Les sons sont réglés graves et secs (pas de bruits aigus).
-- Chaque son peut avoir plusieurs variantes : une est choisie au hasard à chaque fois,
-- avec une petite variation de hauteur, pour que ce ne soit jamais exactement le même bruit.
local BOUTON = "rbxasset://sounds/button.wav"
local CLIC = "rbxasset://sounds/clickfast.wav"
local SNAP = "rbxasset://sounds/snap.wav"
local SWOOSH = "rbxasset://sounds/swoosh.wav"
local CHOC = "rbxasset://sounds/collide.wav"
local VICTOIRE = "rbxasset://sounds/victory.wav"
local PING = "rbxasset://sounds/electronicpingshort.wav"
local SAUT = "rbxasset://sounds/action_jump.mp3"
local EAU = "rbxasset://sounds/impact_water.mp3"
local FUSEE = "rbxasset://sounds/Rocket whoosh 01.wav"
local COUP = "rbxasset://sounds/hit.wav"
local VERRE = "rbxasset://sounds/glassbreak.wav"
local SPLAT = "rbxasset://sounds/splat.wav"
local BASSE = "rbxasset://sounds/bass.wav"
local EPEE = "rbxasset://sounds/swordslash.wav"
local FENTE = "rbxasset://sounds/swordlunge.wav"
local DEGAINE = "rbxasset://sounds/unsheath.wav"
local BOUM = "rbxasset://sounds/impact_explosion_03.mp3"
local ATTERRIR = "rbxasset://sounds/action_jump_land.mp3"
Sons.LISTE = {
	Clic = { variantes = { { BOUTON, 0.8 }, { CLIC, 0.6 }, { SNAP, 0.9 } }, volume = 0.45 },
	OuvrirMenu = { variantes = { { SWOOSH, 1 }, { SWOOSH, 1.15 } }, volume = 0.25 },
	FermerMenu = { variantes = { { SWOOSH, 0.8 }, { SWOOSH, 0.7 } }, volume = 0.2 },
	Achat = { variantes = { { BOUTON, 0.65 }, { PING, 0.75 } }, volume = 0.55 },
	Refus = { variantes = { { CLIC, 0.45 }, { SNAP, 0.4 } }, volume = 0.45 },
	Secousse = { variantes = { { COUP, 0.7 }, { SNAP, 0.6 }, { COUP, 0.6 }, { ATTERRIR, 0.9 } }, volume = 0.25 },
	Craquement = { variantes = { { VERRE, 0.7 }, { VERRE, 0.6 }, { CHOC, 0.75 } }, volume = 0.22 },
	Revelation = { variantes = { { VICTOIRE, 0.9 }, { VICTOIRE, 0.82 } }, volume = 0.15 },
	-- notes qui montent à chaque secousse de l'œuf (un peu comme une gamme)
	Note = { variantes = { { PING, 0.55 } }, volume = 0.22, fixe = true },
	Basse = { variantes = { { BASSE, 0.7 }, { BASSE, 0.6 } }, volume = 0.35 },
	GrosTirage = { variantes = { { BOUM, 0.8 }, { BOUM, 0.7 } }, volume = 0.3 },
	Fanfare = { variantes = { { VICTOIRE, 0.75 }, { VICTOIRE, 0.7 } }, volume = 0.3 },
	Pop = { variantes = { { SNAP, 1.0 }, { CLIC, 0.9 }, { BOUTON, 1.0 } }, volume = 0.3 },
	Fusion = { variantes = { { FUSEE, 0.6 }, { SWOOSH, 0.6 } }, volume = 0.3 },
	Rebirth = { variantes = { { BOUM, 0.6 } }, volume = 0.35 },
	Epee = { variantes = { { EPEE, 0.9 }, { EPEE, 0.8 }, { FENTE, 0.9 } }, volume = 0.35 },
	Degainer = { variantes = { { DEGAINE, 0.9 } }, volume = 0.35 },
	Creuser = { variantes = { { SPLAT, 0.7 }, { SPLAT, 0.55 }, { ATTERRIR, 0.7 } }, volume = 0.15 },
	Meteorite = { variantes = { { FUSEE, 0.8 } }, volume = 0.25 },
	Impact = { variantes = { { CHOC, 0.55 }, { CHOC, 0.45 } }, volume = 0.3 },
	NouveauStock = { variantes = { { PING, 0.7 }, { BOUTON, 0.7 } }, volume = 0.45 },
	Trouvaille = { variantes = { { CLIC, 0.7 }, { SNAP, 0.85 }, { PING, 0.95 }, { SPLAT, 0.8 }, { COUP, 1.0 } }, volume = 0.18 },
	TrouvailleOeuf = { variantes = { { PING, 0.6 }, { VICTOIRE, 1.1 } }, volume = 0.25 },
	Teleport = { variantes = { { SWOOSH, 0.85 }, { SWOOSH, 0.7 } }, volume = 0.35 },
	Sprint = { variantes = { { SWOOSH, 1.1 } }, volume = 0.15 },
	Saut = { variantes = { { SAUT, 0.9 } }, volume = 0.3 },
	Eau = { variantes = { { EAU, 0.9 }, { EAU, 1.1 } }, volume = 0.3 },
	Coup = { variantes = { { COUP, 0.9 }, { COUP, 0.75 }, { CHOC, 0.9 }, { EPEE, 0.85 } }, volume = 0.35 },
	Equiper = { variantes = { { SNAP, 0.8 }, { CLIC, 0.75 } }, volume = 0.3 },
}

local hasardSons = Random.new()
-- choisit une variante au hasard : renvoie l'adresse et la hauteur
local function variante(infos)
	local v = infos.variantes[hasardSons:NextInteger(1, #infos.variantes)]
	if infos.fixe then
		return v[1], v[2]
	end
	return v[1], v[2] * hasardSons:NextNumber(0.95, 1.05)
end

local SoundService = game:GetService("SoundService")

-- volume général de tous les bruitages (1 = normal, 0.5 = moitié moins fort)
Sons.VOLUME_GENERAL = 0.6

-- Joue un son pour ce joueur (à utiliser dans les scripts côté joueur)
function Sons.jouer(nom, hauteur)
	local infos = Sons.LISTE[nom]
	if not infos then
		return
	end
	local id, h = variante(infos)
	local copie = Instance.new("Sound")
	copie.SoundId = id
	copie.Volume = infos.volume * Sons.VOLUME_GENERAL
	copie.PlaybackSpeed = (hauteur or 1) * h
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
	if not infos or not partie then
		return
	end
	local id, h = variante(infos)
	local son = Instance.new("Sound")
	son.SoundId = id
	son.Volume = infos.volume * Sons.VOLUME_GENERAL
	son.PlaybackSpeed = (hauteur or 1) * h
	son.RollOffMaxDistance = 80
	son.RollOffMinDistance = 5
	son.Parent = partie
	son:Play()
	task.delay(6, function()
		son:Destroy()
	end)
end

-- gamme pour les notes : chaque degré est une note plus haute (sans devenir aigu)
local GAMME = { 1, 1.122, 1.26, 1.335, 1.498, 1.682, 1.888, 2, 2.245 }
function Sons.note(degre)
	Sons.jouer("Note", GAMME[math.clamp(degre, 1, #GAMME)])
end

return Sons
