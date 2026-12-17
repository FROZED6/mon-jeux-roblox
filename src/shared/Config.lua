-- Réglages partagés du jeu : raretés, œufs, pets et trésors de fouille.
-- Le serveur s'en sert pour les tirages, les joueurs pour les animations.
local Config = {}

-- ordre : plus c'est haut, plus c'est rare (et plus l'animation est grosse)
Config.RARETES = {
	["Commun"] = { ordre = 1, couleur = Color3.fromRGB(200, 200, 200), force = 1 },
	["Peu commun"] = { ordre = 2, couleur = Color3.fromRGB(90, 220, 90), force = 1.5 },
	["Rare"] = { ordre = 3, couleur = Color3.fromRGB(70, 150, 255), force = 3 },
	["Épique"] = { ordre = 4, couleur = Color3.fromRGB(170, 80, 255), force = 8 },
	["Légendaire"] = { ordre = 5, couleur = Color3.fromRGB(255, 200, 40), force = 25 },
	["Mythique"] = { ordre = 6, couleur = Color3.fromRGB(255, 60, 60), force = 80 },
	["Divin"] = { ordre = 7, couleur = Color3.fromRGB(255, 120, 220), force = 250 },
	["Céleste"] = { ordre = 8, couleur = Color3.fromRGB(130, 230, 255), force = 1000 },
	["Secret"] = { ordre = 9, couleur = Color3.fromRGB(255, 255, 255), force = 5000 },
}

-- ===== Boutique d'œufs =====
-- Le stock change toutes les 5 minutes, en même temps dans tous les serveurs.
Config.DUREE_CYCLE = 300

-- Ordre d'affichage dans la boutique
Config.LISTE_OEUFS = { "Prairie", "Topaze", "Emeraude", "Foret", "Volcan", "Obsidienne", "Cosmique" }

-- apparition : chance que l'œuf soit en stock à un renouvellement (1 = toujours)
-- stock : combien chaque joueur peut en acheter pendant ces 5 minutes (min, max)
-- poids : plus c'est petit, plus le pet est rare. Chance = poids / total des poids de l'œuf.
Config.OEUFS = {
	Prairie = {
		nom = "Œuf basique",
		prix = 50,
		couleur = Color3.fromRGB(245, 236, 214),
		matiere = "basique",
		apparition = 1,
		stock = { 3, 6 },
		pets = {
			{ nom = "Petite taupe", rarete = "Commun", type = "Fouilleur", poids = 40 },
			{ nom = "Lapin des champs", rarete = "Commun", type = "Fouilleur", poids = 40 },
			{ nom = "Hamster roux", rarete = "Commun", type = "Fouilleur", poids = 30 },
			{ nom = "Chaton tigré", rarete = "Peu commun", type = "Fouilleur", poids = 18 },
			{ nom = "Écureuil roux", rarete = "Peu commun", type = "Fouilleur", poids = 15 },
			{ nom = "Hérisson des bois", rarete = "Peu commun", type = "Fouilleur", poids = 12 },
			{ nom = "Renardeau", rarete = "Rare", type = "Fouilleur", poids = 5 },
			{ nom = "Ourson brun", rarete = "Rare", type = "Fouilleur", poids = 3 },
		},
	},
	Topaze = {
		nom = "Œuf de bronze",
		prix = 300,
		couleur = Color3.fromRGB(196, 124, 64),
		matiere = "bronze",
		apparition = 0.85,
		stock = { 2, 5 },
		pets = {
			{ nom = "Loup gris", rarete = "Commun", type = "Fouilleur", poids = 35 },
			{ nom = "Cerf des bois", rarete = "Commun", type = "Fouilleur", poids = 30 },
			{ nom = "Ours noir", rarete = "Peu commun", type = "Fouilleur", poids = 20 },
			{ nom = "Renard roux", rarete = "Peu commun", type = "Fouilleur", poids = 18 },
			{ nom = "Hibou des bois", rarete = "Rare", type = "Fouilleur", poids = 7 },
			{ nom = "Lynx des neiges", rarete = "Rare", type = "Fouilleur", poids = 5 },
			{ nom = "Grand cerf royal", rarete = "Épique", type = "Fouilleur", poids = 1 },
		},
	},
	Emeraude = {
		nom = "Œuf d'argent",
		prix = 1500,
		couleur = Color3.fromRGB(200, 206, 214),
		matiere = "argent",
		apparition = 0.6,
		stock = { 2, 4 },
		pets = {
			{ nom = "Grenouille verte", rarete = "Commun", type = "Fouilleur", poids = 40 },
			{ nom = "Tortue des marais", rarete = "Commun", type = "Fouilleur", poids = 30 },
			{ nom = "Salamandre tachetée", rarete = "Peu commun", type = "Fouilleur", poids = 20 },
			{ nom = "Caméléon", rarete = "Peu commun", type = "Fouilleur", poids = 15 },
			{ nom = "Serpent corail", rarete = "Rare", type = "Fouilleur", poids = 6 },
			{ nom = "Iguane vert", rarete = "Rare", type = "Fouilleur", poids = 4 },
			{ nom = "Crocodile", rarete = "Épique", type = "Fouilleur", poids = 1.2 },
			{ nom = "Dragon de Komodo", rarete = "Légendaire", type = "Fouilleur", poids = 0.15 },
		},
	},
	Foret = {
		nom = "Œuf d'or",
		prix = 6000,
		couleur = Color3.fromRGB(250, 200, 60),
		matiere = "or",
		apparition = 0.45,
		stock = { 1, 3 },
		pets = {
			{ nom = "Poussin doré", rarete = "Commun", type = "Fouilleur", poids = 40 },
			{ nom = "Pingouin royal", rarete = "Commun", type = "Fouilleur", poids = 25 },
			{ nom = "Corbeau noir", rarete = "Peu commun", type = "Fouilleur", poids = 18 },
			{ nom = "Hibou des neiges", rarete = "Peu commun", type = "Fouilleur", poids = 14 },
			{ nom = "Aigle royal", rarete = "Rare", type = "Fouilleur", poids = 6 },
			{ nom = "Chauve-souris dorée", rarete = "Rare", type = "Fouilleur", poids = 4 },
			{ nom = "Paon impérial", rarete = "Épique", type = "Fouilleur", poids = 1 },
			{ nom = "Phénix d'or", rarete = "Légendaire", type = "Fouilleur", poids = 0.15 },
			{ nom = "Oiseau-tonnerre", rarete = "Mythique", type = "Fouilleur", poids = 0.015 },
		},
	},
	Volcan = {
		nom = "Œuf de diamant",
		prix = 25000,
		couleur = Color3.fromRGB(150, 230, 255),
		matiere = "diamant",
		apparition = 0.3,
		stock = { 1, 2 },
		pets = {
			{ nom = "Chat de cristal", rarete = "Commun", type = "Fouilleur", poids = 35 },
			{ nom = "Lapin de diamant", rarete = "Commun", type = "Fouilleur", poids = 30 },
			{ nom = "Crabe de quartz", rarete = "Peu commun", type = "Fouilleur", poids = 18 },
			{ nom = "Golem de cristal", rarete = "Peu commun", type = "Fouilleur", poids = 14 },
			{ nom = "Lion de diamant", rarete = "Rare", type = "Fouilleur", poids = 6 },
			{ nom = "Licorne de givre", rarete = "Épique", type = "Fouilleur", poids = 1.2 },
			{ nom = "Dragon de diamant", rarete = "Légendaire", type = "Fouilleur", poids = 0.2 },
			{ nom = "Phénix de glace", rarete = "Mythique", type = "Fouilleur", poids = 0.02 },
			{ nom = "Gardien de diamant", rarete = "Divin", type = "Fouilleur", poids = 0.002 },
		},
	},
	Obsidienne = {
		nom = "Œuf d'obsidienne",
		prix = 100000,
		couleur = Color3.fromRGB(60, 40, 80),
		matiere = "obsidienne",
		apparition = 0.18,
		stock = { 1, 2 },
		pets = {
			{ nom = "Chauve-souris d'ombre", rarete = "Commun", type = "Fouilleur", poids = 35 },
			{ nom = "Loup d'obsidienne", rarete = "Commun", type = "Fouilleur", poids = 28 },
			{ nom = "Golem de lave", rarete = "Peu commun", type = "Fouilleur", poids = 18 },
			{ nom = "Salamandre de feu", rarete = "Peu commun", type = "Fouilleur", poids = 14 },
			{ nom = "Démon d'ombre", rarete = "Rare", type = "Fouilleur", poids = 6 },
			{ nom = "Djinn de braise", rarete = "Épique", type = "Fouilleur", poids = 1.2 },
			{ nom = "Dragon d'obsidienne", rarete = "Légendaire", type = "Fouilleur", poids = 0.2 },
			{ nom = "Titan de cendre", rarete = "Mythique", type = "Fouilleur", poids = 0.03 },
			{ nom = "Roi des ombres", rarete = "Divin", type = "Fouilleur", poids = 0.003 },
			{ nom = "Faucheur d'âmes", rarete = "Céleste", type = "Fouilleur", poids = 0.0004 },
		},
	},
	Cosmique = {
		nom = "Œuf de plasma",
		prix = 400000,
		couleur = Color3.fromRGB(200, 80, 255),
		matiere = "plasma",
		apparition = 0.08,
		stock = { 1, 1 },
		pets = {
			{ nom = "Alien gluant", rarete = "Commun", type = "Fouilleur", poids = 35 },
			{ nom = "Comète vivante", rarete = "Commun", type = "Fouilleur", poids = 28 },
			{ nom = "Chat astronaute", rarete = "Peu commun", type = "Fouilleur", poids = 18 },
			{ nom = "Renard stellaire", rarete = "Peu commun", type = "Fouilleur", poids = 14 },
			{ nom = "Licorne galactique", rarete = "Rare", type = "Fouilleur", poids = 6 },
			{ nom = "Nébuleuse", rarete = "Épique", type = "Fouilleur", poids = 1.5 },
			{ nom = "Dragon de plasma", rarete = "Légendaire", type = "Fouilleur", poids = 0.25 },
			{ nom = "Phénix cosmique", rarete = "Mythique", type = "Fouilleur", poids = 0.04 },
			{ nom = "Gardien céleste", rarete = "Divin", type = "Fouilleur", poids = 0.005 },
			{ nom = "Esprit du Néant", rarete = "Céleste", type = "Fouilleur", poids = 0.0006 },
			{ nom = "Le Néant", rarete = "Secret", type = "Fouilleur", poids = 8e-05 },
		},
	},
}

-- ===== Fouille =====
-- Chaque pet placé dans ta base creuse et trouve des trésors (vendus tout de suite).
-- Plus le pet est rare, plus il trouve des trésors précieux et plus ils valent cher.
Config.DELAI_FOUILLE = 10 -- secondes entre deux fouilles d'un pet (sans amélioration)

-- Améliorations achetées sur les panneaux de la base
-- arrondit un prix à deux chiffres significatifs (12 345 -> 12 000)
local function prixRond(n)
	local puissance = 10 ^ math.max(0, math.floor(math.log10(n)) - 1)
	return math.floor(n / puissance + 0.5) * puissance
end

-- Vitesse de fouille : chaque niveau enlève 0,13 seconde, jusqu'à 5 secondes au plus court.
-- Le prix monte à chaque niveau, jusqu'à devenir très cher.
Config.VITESSES = {} -- secondes entre deux fouilles, par niveau
Config.PRIX_VITESSE = {}
do
	local n = 1
	local delai = Config.DELAI_FOUILLE
	while true do
		Config.VITESSES[n] = math.floor(delai * 100 + 0.5) / 100
		if delai <= 5 then
			break
		end
		Config.PRIX_VITESSE[n] = prixRond(300 * 1.33 ^ (n - 1))
		delai = math.max(5, delai - 0.13)
		n += 1
	end
end

-- Enclos : un pet de plus à chaque niveau, de 2 jusqu'à 20 pets au maximum.
Config.ENCLOS = {} -- pets qui se baladent dans l'enclos, par niveau
Config.PRIX_ENCLOS = {}
for n = 1, 19 do
	Config.ENCLOS[n] = n + 1
	if n < 19 then
		Config.PRIX_ENCLOS[n] = prixRond(200 * 1.7 ^ (n - 1))
	end
end

Config.TRESORS = {
	{ nom = "Caillou", valeur = 1, poids = 60, couleur = Color3.fromRGB(150, 150, 150) },
	{ nom = "Charbon", valeur = 3, poids = 25, couleur = Color3.fromRGB(60, 60, 60) },
	{ nom = "Fer", valeur = 8, poids = 10, couleur = Color3.fromRGB(200, 170, 150) },
	{ nom = "Argent", valeur = 20, poids = 4, couleur = Color3.fromRGB(220, 225, 235) },
	{ nom = "Or", valeur = 60, poids = 1.2, couleur = Color3.fromRGB(255, 205, 50) },
	{ nom = "Rubis", valeur = 200, poids = 0.3, couleur = Color3.fromRGB(240, 50, 80) },
	{ nom = "Diamant", valeur = 800, poids = 0.06, couleur = Color3.fromRGB(140, 230, 255) },
	{ nom = "Fragment d'étoile", valeur = 5000, poids = 0.005, couleur = Color3.fromRGB(255, 240, 140) },
}

-- Chance de trouver une géode à chaque fouille, et laquelle
Config.CHANCE_GEODE = 0.006
Config.GEODES_TROUVEES = {
	{ cle = "Prairie", poids = 60 },
	{ cle = "Topaze", poids = 25 },
	{ cle = "Emeraude", poids = 9 },
	{ cle = "Foret", poids = 4 },
	{ cle = "Volcan", poids = 1.5 },
	{ cle = "Obsidienne", poids = 0.45 },
	{ cle = "Cosmique", poids = 0.05 },
}

local hasardFouille = Random.new()

-- force = force de la rareté du pet (1 pour Commun, 5000 pour Secret)
function Config.fouiller(force)
	local chance = 1 + 0.15 * math.log(force, 2) -- les pets rares favorisent les trésors rares
	local total = 0
	local poids = {}
	for i, tresor in Config.TRESORS do
		poids[i] = tresor.poids * chance ^ (i - 1)
		total += poids[i]
	end
	local tirage = hasardFouille:NextNumber() * total
	local trouve = Config.TRESORS[1]
	for i, tresor in Config.TRESORS do
		tirage -= poids[i]
		if tirage <= 0 then
			trouve = tresor
			break
		end
	end
	local valeur = math.floor(trouve.valeur * (1 + math.log(force, 2)))

	local geode = nil
	if hasardFouille:NextNumber() < Config.CHANCE_GEODE * chance then
		local totalG = 0
		for _, g in Config.GEODES_TROUVEES do
			totalG += g.poids
		end
		local t = hasardFouille:NextNumber() * totalG
		for _, g in Config.GEODES_TROUVEES do
			t -= g.poids
			if t <= 0 then
				geode = g.cle
				break
			end
		end
	end
	return trouve, valeur, geode
end

-- Retrouver un pet par son nom (pour la statue, l'inventaire...)
-- Forme 3D du pet (oreilles, queue, ailes...) devinée d'après son nom
local MOTS_FORMES = {
	{ "champignon", "champignon" }, { "licorne", "licorne" }, { "phénix", "phenix" }, { "lion", "lion" }, { "sphinx", "lion" },
	{ "taupe", "taupe" }, { "hamster", "hamster" }, { "tortue", "tortue" }, { "golem", "golem" }, { "titan", "golem" },
	{ "loup", "loup" }, { "cerf", "cerf" }, { "cureuil", "ecureuil" }, { "hibou", "hibou" }, { "pingouin", "pingouin" },
	{ "chauve", "chauvesouris" }, { "grenouille", "grenouille" }, { "crabe", "crabe" }, { "hérisson", "herisson" },
	{ "lapin", "lapin" }, { "ourson", "ours" }, { "ours", "ours" }, { "renardeau", "renard" },
	{ "renard", "renard" },
	{ "poussin", "oiseau" }, { "poule", "oiseau" }, { "corbeau", "oiseau" }, { "aigle", "oiseau" }, { "scarabée", "oiseau" },
	{ "dragon", "dragon" }, { "wyverne", "dragon" }, { "hydre", "dragon" }, { "serpent", "dragon" }, { "salamandre", "dragon" },
	{ "démon", "dragon" }, { "caméléon", "dragon" }, { "iguane", "dragon" }, { "crocodile", "dragon" }, { "komodo", "dragon" },
	{ "paon", "oiseau" }, { "oiseau", "oiseau" }, { "lynx", "chat" },
	{ "fée", "esprit" }, { "esprit", "esprit" }, { "alien", "esprit" }, { "nébuleuse", "esprit" }, { "comète", "esprit" },
	{ "gardien", "esprit" }, { "néant", "esprit" }, { "ombre", "esprit" }, { "djinn", "esprit" }, { "dryade", "esprit" },
	{ "faucheur", "esprit" }, { "ent ", "esprit" },
}
function Config.formeDe(nom)
	local minuscule = string.lower(nom) .. " "
	for _, mot in MOTS_FORMES do
		if string.find(minuscule, mot[1], 1, true) then
			return mot[2]
		end
	end
	return "chat"
end

Config.PETS_PAR_NOM = {}
for cle, oeuf in Config.OEUFS do
	for _, pet in oeuf.pets do
		Config.PETS_PAR_NOM[pet.nom] = { nom = pet.nom, rarete = pet.rarete, type = pet.type, poids = pet.poids, oeuf = cle, forme = pet.forme or Config.formeDe(pet.nom) }
	end
end

-- Vrai si le pet a est plus rare que le pet b
function Config.plusRare(a, b)
	if not b then
		return true
	end
	local ordreA, ordreB = Config.RARETES[a.rarete].ordre, Config.RARETES[b.rarete].ordre
	if ordreA ~= ordreB then
		return ordreA > ordreB
	end
	return a.poids < b.poids
end

-- Numéro du renouvellement en cours (le même partout au même moment)
function Config.cycleActuel(maintenant)
	return math.floor(maintenant / Config.DUREE_CYCLE)
end

-- Stock de chaque œuf pour un renouvellement donné.
-- Le hasard dépend du numéro du cycle : tous les serveurs ont le même stock.
function Config.stockDuCycle(cycle)
	local hasard = Random.new(cycle)
	local stock = {}
	for _, cle in Config.LISTE_OEUFS do
		local oeuf = Config.OEUFS[cle]
		local present = hasard:NextNumber() < oeuf.apparition
		local quantite = hasard:NextInteger(oeuf.stock[1], oeuf.stock[2])
		stock[cle] = present and quantite or 0
	end
	return stock
end


-- ===== Boss du centre =====
-- Un boss apparaît sur la place toutes les 30 minutes. Plus tu fais de dégâts,
-- plus tu as de chances de gagner une géode rare.
Config.BOSS = {
	intervalle = 1800, -- secondes entre deux boss (30 minutes)
	premier = 300, -- le premier boss arrive 5 minutes après l'ouverture du serveur
	duree = 180, -- temps pour le battre (3 minutes)
	position = Vector3.new(-88, 0, -212), -- dans la prairie entre la place et les bases, entre deux bases
	types = {
		{ nom = "Golem de cristal", couleur = Color3.fromRGB(120, 200, 255) },
		{ nom = "Titan d'améthyste", couleur = Color3.fromRGB(190, 110, 255) },
		{ nom = "Colosse de rubis", couleur = Color3.fromRGB(255, 70, 90) },
		{ nom = "Gardien d'émeraude", couleur = Color3.fromRGB(60, 230, 130) },
	},
}

-- Géodes que le boss peut donner (de la plus commune à la plus rare)
Config.GEODES_BOSS = {
	{ cle = "Prairie", poids = 100 },
	{ cle = "Topaze", poids = 60 },
	{ cle = "Emeraude", poids = 30 },
	{ cle = "Foret", poids = 14 },
	{ cle = "Volcan", poids = 6 },
	{ cle = "Obsidienne", poids = 2 },
	{ cle = "Cosmique", poids = 0.6 },
}

-- part : ta part des dégâts (0 à 1). Plus elle est grande, plus les géodes rares sortent.
function Config.geodeBoss(part)
	local chance = 1 + 9 * math.clamp(part, 0, 1)
	local poids, total = {}, 0
	for i, g in Config.GEODES_BOSS do
		poids[i] = g.poids * chance ^ ((i - 1) / 3)
		total += poids[i]
	end
	local t = math.random() * total
	for i, g in Config.GEODES_BOSS do
		t -= poids[i]
		if t <= 0 then
			return g.cle
		end
	end
	return Config.GEODES_BOSS[1].cle
end


-- ===== Cadeau quotidien =====
Config.CADEAU_DELAI = 20 * 3600 -- on peut reprendre un cadeau 20 heures après le précédent
Config.CADEAU_PERTE = 48 * 3600 -- après 48 heures sans venir, la série recommence au jour 1
Config.CADEAUX = {
	{ argent = 500 },
	{ geode = "Topaze" },
	{ argent = 3000 },
	{ geode = "Emeraude" },
	{ argent = 15000 },
	{ geode = "Foret" },
	{ argent = 50000, geode = "Volcan" },
}

-- ===== Roulette de la place =====
Config.ROULETTE_DELAI = 4 * 3600 -- un tour gratuit toutes les 4 heures
Config.ROULETTE = {
	{ nom = "1 000 $", argent = 1000, poids = 25, couleur = Color3.fromRGB(255, 55, 70) },
	{ nom = "Améthyste", geode = "Prairie", poids = 18, couleur = Color3.fromRGB(165, 70, 255) },
	{ nom = "5 000 $", argent = 5000, poids = 18, couleur = Color3.fromRGB(255, 145, 20) },
	{ nom = "Topaze", geode = "Topaze", poids = 14, couleur = Color3.fromRGB(255, 220, 30) },
	{ nom = "25 000 $", argent = 25000, poids = 10, couleur = Color3.fromRGB(50, 215, 80) },
	{ nom = "Émeraude", geode = "Emeraude", poids = 9, couleur = Color3.fromRGB(30, 200, 235) },
	{ nom = "Rubis", geode = "Foret", poids = 5, couleur = Color3.fromRGB(255, 75, 175) },
	{ nom = "JACKPOT", geode = "Cosmique", poids = 1, couleur = Color3.fromRGB(40, 100, 255) },
}

local aleatoire = Random.new()

-- Tire un pet au hasard dans un œuf, selon les poids.
function Config.tirer(oeuf)
	local total = 0
	for _, pet in oeuf.pets do
		total += pet.poids
	end
	local tirage = aleatoire:NextNumber() * total
	for _, pet in oeuf.pets do
		tirage -= pet.poids
		if tirage <= 0 then
			return pet
		end
	end
	return oeuf.pets[1]
end

return Config
