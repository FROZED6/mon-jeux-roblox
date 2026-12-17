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
-- Bruitages épurés : très peu de sons, doux, à leur hauteur normale (les sons graves et répétés
-- étaient désagréables). Les autres événements sont silencieux (variantes vides).
-- Pour mettre ton propre son : remplace l'adresse par "rbxassetid://NUMERO" (Boîte à outils > Audio).
local MUET = {}
Sons.LISTE = {
	Clic = { variantes = { { CLIC, 1 } }, volume = 0.18, fixe = true },
	OuvrirMenu = { variantes = { { SWOOSH, 1.1 } }, volume = 0.08, fixe = true },
	FermerMenu = MUET,
	Achat = { variantes = { { PING, 1 } }, volume = 0.16, fixe = true },
	Refus = MUET,
	Secousse = MUET,
	Craquement = MUET,
	Revelation = { variantes = { { VICTOIRE, 1 } }, volume = 0.12, fixe = true },
	Note = { variantes = { { PING, 1 } }, volume = 0.08, fixe = true },
	Basse = MUET,
	GrosTirage = MUET,
	Fanfare = { variantes = { { VICTOIRE, 1 } }, volume = 0.14, fixe = true },
	Pop = MUET,
	Fusion = { variantes = { { SWOOSH, 0.9 } }, volume = 0.12, fixe = true },
	Rebirth = { variantes = { { VICTOIRE, 1 } }, volume = 0.16, fixe = true },
	Epee = { variantes = { { SWOOSH, 1.25 } }, volume = 0.12 },
	Degainer = MUET,
	Creuser = MUET,
	Meteorite = MUET,
	Impact = MUET,
	NouveauStock = { variantes = { { PING, 1 } }, volume = 0.12, fixe = true },
	Trouvaille = MUET,
	TrouvailleOeuf = { variantes = { { PING, 1.1 } }, volume = 0.1, fixe = true },
	Teleport = { variantes = { { SWOOSH, 1 } }, volume = 0.12, fixe = true },
	Sprint = MUET,
	Saut = MUET,
	Eau = MUET,
	Coup = MUET,
	Equiper = MUET,
}
local _ = { BOUTON, SNAP, CHOC, SAUT, EAU, FUSEE, COUP, VERRE, SPLAT, BASSE, EPEE, FENTE, DEGAINE, BOUM, ATTERRIR }

local hasardSons = Random.new()
-- choisit une variante au hasard : renvoie l'adresse et la hauteur
local function variante(infos)
	local v = infos.variantes[hasardSons:NextInteger(1, #infos.variantes)]
	if infos.fixe then
		return v[1], v[2]
	end
	return v[1], v[2] * hasardSons:NextNumber(0.98, 1.02)
end

local SoundService = game:GetService("SoundService")

-- volume général de tous les bruitages (1 = normal, 0.5 = moitié moins fort)
Sons.VOLUME_GENERAL = 0.5

-- Joue un son pour ce joueur (à utiliser dans les scripts côté joueur)
function Sons.jouer(nom, hauteur)
	local infos = Sons.LISTE[nom]
	if not infos or not infos.variantes or #infos.variantes == 0 then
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
	if not infos or not partie or not infos.variantes or #infos.variantes == 0 then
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
