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
-- Pack de sons officiels de Roblox (gratuits, utilisables dans tous les jeux) : doux, modernes et cohérents.
-- Les événements qui reviennent tout le temps (fouille, reliques, coups reçus...) restent silencieux.
-- Pour mettre ton propre son : remplace l'adresse par "rbxassetid://NUMERO" (Boîte à outils > Audio).
local function id(n)
	return "rbxassetid://" .. n
end
local PETIT_CLIC = id(15675032796) -- Roblox_UI_Small_Click
local CLIC_CLAIR = id(15675059323) -- Roblox_UI_Bright_Click
local PAPIER = id(15675037413) -- Roblox_UI_Paper_Swipe
local SOUFFLE_1 = id(15675024286) -- Roblox_UI_Whoosh_01
local SOUFFLE_2 = id(15675028888) -- Roblox_UI_Whoosh_02
local SOUFFLE_4 = id(15675012262) -- Roblox_UI_Whoosh_04
local BALAYAGE = id(15675046931) -- Roblox_UI_Sweep
local ACHAT = id(17208380755) -- Roblox GUI - Purchase
local NOTIF = id(17208361335) -- Roblox GUI - Notification High
local POP_MIGNON = id(15675055424) -- Roblox_UI_Cute_Pop
local INDICATEUR = id(15675085146) -- Roblox_UI_Indicator
local STINGER = id(15675043410) -- Roblox_UI_Tonal_Stinger
local SUPPRIMER = id(15675075163) -- Roblox_UI_Delete
-- Bibliothèque officielle Pro Sound Effects, mise gratuitement par Roblox dans la Boîte à outils (pro, propre, libre d'usage)
local CRAC_1, CRAC_2, CRAC_3 = id(9113959343), id(9113959071), id(9113958797) -- Crack Egg Crunchy 11 / 6 / 4
local MAGIE_DOUCE = id(9116394545) -- Magic Glows Soft Clusters Of Chiming Hits 1
local MAGIE_FORTE = id(9116384485) -- Magic Burst 1
local GROS_BOUM = id(9113535217) -- Body Slam Low End Thump 2
local ROCHER_1, ROCHER_2 = id(9118617342), id(9125869797) -- Rock Impact Large Hit Scrape 1 / Rock Drops Smashes Impacts
local SOUFFLE_BOUM = id(9120769331) -- Wind Whoosh Sonic Boom Low End Impact 1
local LAME_1, LAME_2 = id(9126229280), id(9120972444) -- Whoosh By Fast Airy Swooshing / Wood Whoosh Slicing Air Quick Swings 1
local COUP_1, COUP_2 = id(9125869504), id(9125869495) -- Rock Cracks Rock Hitting Rock Impact Debris
local FOURREAU = id(9119747270) -- Sword In 2
local PIECES = id(9113849492) -- Coins Or Keys Jingle 6
local MUET = {}
Sons.LISTE = {
	Clic = { variantes = { { PETIT_CLIC, 1 } }, volume = 0.35, fixe = true },
	OuvrirMenu = { variantes = { { PAPIER, 1 } }, volume = 0.25, fixe = true },
	FermerMenu = { variantes = { { SOUFFLE_4, 1 } }, volume = 0.15, fixe = true },
	Achat = { variantes = { { ACHAT, 1 } }, volume = 0.35, fixe = true },
	Refus = { variantes = { { SUPPRIMER, 1 } }, volume = 0.2, fixe = true },
	Secousse = { variantes = { { CLIC_CLAIR, 0.9 } }, volume = 0.12 },
	Craquement = { variantes = { { CRAC_1, 1 }, { CRAC_2, 1 }, { CRAC_3, 1 } }, volume = 0.45 },
	Revelation = { variantes = { { MAGIE_DOUCE, 1 } }, volume = 0.35, fixe = true },
	Note = { variantes = { { CLIC_CLAIR, 1 } }, volume = 0.15, fixe = true },
	Basse = { variantes = { { GROS_BOUM, 1 } }, volume = 0.3, fixe = true },
	GrosTirage = { variantes = { { MAGIE_FORTE, 1 } }, volume = 0.4, fixe = true },
	Fanfare = { variantes = { { NOTIF, 1 } }, volume = 0.3, fixe = true },
	Pop = { variantes = { { POP_MIGNON, 1 } }, volume = 0.2, fixe = true },
	Fusion = { variantes = { { BALAYAGE, 1 } }, volume = 0.3, fixe = true },
	Rebirth = { variantes = { { STINGER, 1 } }, volume = 0.4, fixe = true },
	Epee = { variantes = { { LAME_1, 1 }, { LAME_2, 1 } }, volume = 0.3 },
	CoupBoss = { variantes = { { COUP_1, 1 }, { COUP_2, 1 } }, volume = 0.6 },
	Degainer = { variantes = { { FOURREAU, 1 } }, volume = 0.3, fixe = true },
	Cran = { variantes = { { PETIT_CLIC, 1 } }, volume = 0.3 },
	Pieces = { variantes = { { PIECES, 1 } }, volume = 0.3 },
	Creuser = MUET,
	Meteorite = { variantes = { { SOUFFLE_BOUM, 1 } }, volume = 0.35, fixe = true },
	Impact = { variantes = { { ROCHER_1, 1 }, { ROCHER_2, 1 } }, volume = 0.4 },
	NouveauStock = { variantes = { { INDICATEUR, 1 } }, volume = 0.3, fixe = true },
	Trouvaille = MUET,
	TrouvailleOeuf = MUET, -- reliques trouvées : silencieux
	Teleport = { variantes = { { SOUFFLE_2, 1 } }, volume = 0.25, fixe = true },
	Sprint = MUET,
	Saut = MUET,
	Eau = MUET,
	Coup = MUET,
	Equiper = { variantes = { { POP_MIGNON, 1.1 } }, volume = 0.15, fixe = true },
	Mort = { variantes = { { SPLAT, 0.9 } }, volume = 0.35, fixe = true }, -- tombé ou touché un piège
	Cash = { variantes = { { PIECES, 1 } }, volume = 0.35, fixe = true }, -- on récupère son argent
	Rare = { variantes = { { MAGIE_DOUCE, 1.1 } }, volume = 0.35, fixe = true }, -- objet ou pet rare / épique
	TresRare = { variantes = { { MAGIE_FORTE, 1 } }, volume = 0.4, fixe = true }, -- légendaire et plus
	Amelioration = { variantes = { { ACHAT, 1 } }, volume = 0.4, fixe = true }, -- achat sur un panneau d'amélioration
	Legendaire = { variantes = { { MAGIE_FORTE, 1.05 } }, volume = 0.45, fixe = true }, -- pet légendaire
	Mythique = { variantes = { { MAGIE_FORTE, 0.9 } }, volume = 0.5, fixe = true }, -- pet mythique
	-- boss : forts et entendus de loin
	BossRugit = { variantes = { { SOUFFLE_BOUM, 0.55 } }, volume = 1, fixe = true, distance = 350, distanceMin = 40 },
	BossArrivee = { variantes = { { GROS_BOUM, 0.8 } }, volume = 1.2, fixe = true, distance = 400, distanceMin = 50 },
	BossFrappe = { variantes = { { ROCHER_1, 0.8 }, { ROCHER_2, 0.8 } }, volume = 1, distance = 300, distanceMin = 35 },
	BossOnde = { variantes = { { BOUM, 0.8 } }, volume = 1, fixe = true, distance = 300, distanceMin = 35 },
	BossTir = { variantes = { { FUSEE, 0.8 }, { LAME_1, 0.7 } }, volume = 0.9, distance = 250, distanceMin = 30 },
	BossCharge = { variantes = { { MAGIE_FORTE, 0.55 } }, volume = 0.8, fixe = true, distance = 260, distanceMin = 30 }, -- le laser se charge
	BossLaser = { variantes = { { SOUFFLE_BOUM, 1.35 } }, volume = 1, fixe = true, distance = 300, distanceMin = 35 }, -- le laser part
	BossCristal = { variantes = { { VERRE, 0.75 }, { VERRE, 0.9 } }, volume = 0.6, distance = 200, distanceMin = 20 }, -- un cristal éclate
	BossEboulement = { variantes = { { COUP_1, 0.6 }, { COUP_2, 0.55 } }, volume = 0.9, distance = 280, distanceMin = 30 }, -- débris qui retombent
	BossEnvol = { variantes = { { SOUFFLE_2, 0.5 } }, volume = 0.9, fixe = true, distance = 250, distanceMin = 30 }, -- il saute
	BossExplosion = { variantes = { { BOUM, 0.9 }, { BOUM, 1.1 } }, volume = 0.9, distance = 400, distanceMin = 50 }, -- il explose en mourant
	BossMort = { variantes = { { ROCHER_2, 0.6 } }, volume = 1.3, fixe = true, distance = 400, distanceMin = 50 },
	Coffre = { variantes = { { CRAC_1, 0.7 } }, volume = 0.6, fixe = true },
	Roulette = { variantes = { { PETIT_CLIC, 1.1 } }, volume = 0.35 },
	Secret = { variantes = { { STINGER, 0.85 } }, volume = 0.55, fixe = true }, -- pet secret (et plus rare)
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

-- Sons insérés à la main dans ServerStorage (copiés dans ReplicatedStorage/Sons3D par Modeles3D.server.lua).
-- [nom du bruitage] = mot cherché dans le nom du son : s'il y est, il remplace le nôtre.
-- (sauf : mots qui ne doivent PAS être dans le nom, ex. « Magic Sound » sans « Ding »)
Sons.REMPLACEMENTS = {
	Clic = { "click", "clic" },
	Mort = { "death", "mort", "die", "oof" },
	Cash = { "cash", "register", "caisse" },
	Rare = { "ding" },
	TresRare = { "magic", sauf = { "ding" } },
	Epee = { "whoosh", "swing", "sword", "slash" },
	-- tes sons : amélioration achetée, pet mythique, pet secret
	Amelioration = { "upgrade", "amelior", "amélior", "level up", "levelup", "powerup", "power up" },
	Legendaire = { "legend", "légend" },
	Mythique = { "mythic", "mythique", "mythical" },
	Secret = { "secret" },
}
local function sonDuPack(nom)
	local mots = Sons.REMPLACEMENTS[nom]
	local dossier = mots and game:GetService("ReplicatedStorage"):FindFirstChild("Sons3D")
	if not dossier then
		return nil
	end
	for _, son in dossier:GetChildren() do
		if son:IsA("Sound") then
			local n = string.lower(son.Name)
			local exclu = false
			for _, mot in mots.sauf or {} do
				if n:find(mot, 1, true) then
					exclu = true
				end
			end
			if not exclu then
				for _, mot in ipairs(mots) do
					if n:find(mot, 1, true) then
						return son
					end
				end
			end
		end
	end
	return nil
end
-- vrai si tu as mis ton propre son pour ce bruitage (on ne joue alors rien par-dessus)
function Sons.aSonPerso(nom)
	return sonDuPack(nom) ~= nil
end
Sons.sonDuPack = function(mots)
	Sons.REMPLACEMENTS._ponctuel = mots
	local son = sonDuPack("_ponctuel")
	Sons.REMPLACEMENTS._ponctuel = nil
	return son
end

-- groupes de volume (côté joueur) : « Interface » (menus, pop-ups), « Monde » (sons du jeu), « Ambiance » (vent)
function Sons.groupe(nom)
	local groupe = SoundService:FindFirstChild("Groupe" .. nom)
	if not groupe then
		groupe = Instance.new("SoundGroup")
		groupe.Name = "Groupe" .. nom
		groupe.Volume = 1
		groupe.Parent = SoundService
	end
	return groupe
end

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
	local remplacant = sonDuPack(nom)
	if remplacant then
		copie.SoundId = remplacant.SoundId
		copie.Volume = math.clamp(remplacant.Volume, 0.1, 1) * Sons.VOLUME_GENERAL
		h = 1
	end
	copie.PlaybackSpeed = (hauteur or 1) * h
	if game:GetService("RunService"):IsClient() then
		copie.SoundGroup = Sons.groupe("Interface")
	end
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
	local remplacant = sonDuPack(nom)
	if remplacant then
		son.SoundId = remplacant.SoundId
		son.Volume = math.clamp(remplacant.Volume, 0.1, 1) * Sons.VOLUME_GENERAL
		h = 1
	end
	son.PlaybackSpeed = (hauteur or 1) * h
	son.RollOffMaxDistance = infos.distance or 80
	son.RollOffMinDistance = infos.distanceMin or 5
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
