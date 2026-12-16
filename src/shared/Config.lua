-- Réglages partagés du jeu : raretés, œufs et pets.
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
Config.LISTE_OEUFS = { "Prairie", "Foret", "Volcan", "Cosmique" }

-- apparition : chance que l'œuf soit en stock à un renouvellement (1 = toujours)
-- stock : combien chaque joueur peut en acheter pendant ces 5 minutes (min, max)
-- poids : plus c'est petit, plus le pet est rare. Chance = poids / total des poids de l'œuf.
Config.OEUFS = {
	Prairie = {
		nom = "Œuf de la Prairie",
		prix = 50,
		couleur = Color3.fromRGB(150, 230, 120),
		apparition = 1,
		stock = { 3, 6 },
		pets = {
			{ nom = "Lapin chevalier", rarete = "Commun", type = "Combattant", poids = 50 },
			{ nom = "Poule dorée", rarete = "Peu commun", type = "Trésor", poids = 25 },
			{ nom = "Renard archer", rarete = "Rare", type = "Tireur", poids = 10 },
			{ nom = "Hibou mage", rarete = "Épique", type = "Tireur", poids = 2 },
			{ nom = "Fée lumineuse", rarete = "Légendaire", type = "Soutien", poids = 0.2 },
			{ nom = "Dragonnet de braise", rarete = "Mythique", type = "Tireur", poids = 0.02 },
			{ nom = "Licorne étoilée", rarete = "Divin", type = "Soutien", poids = 0.002 },
		},
	},
	Foret = {
		nom = "Œuf de la Forêt",
		prix = 500,
		couleur = Color3.fromRGB(60, 140, 70),
		apparition = 0.7,
		stock = { 2, 4 },
		pets = {
			{ nom = "Écureuil ninja", rarete = "Commun", type = "Combattant", poids = 50 },
			{ nom = "Champignon sauteur", rarete = "Peu commun", type = "Trésor", poids = 25 },
			{ nom = "Loup sombre", rarete = "Rare", type = "Combattant", poids = 10 },
			{ nom = "Cerf lunaire", rarete = "Épique", type = "Soutien", poids = 2 },
			{ nom = "Ent ancien", rarete = "Légendaire", type = "Combattant", poids = 0.2 },
			{ nom = "Phénix d'émeraude", rarete = "Mythique", type = "Tireur", poids = 0.02 },
			{ nom = "Dryade divine", rarete = "Divin", type = "Soutien", poids = 0.002 },
		},
	},
	Volcan = {
		nom = "Œuf du Volcan",
		prix = 5000,
		couleur = Color3.fromRGB(230, 90, 40),
		apparition = 0.4,
		stock = { 1, 3 },
		pets = {
			{ nom = "Salamandre", rarete = "Commun", type = "Combattant", poids = 50 },
			{ nom = "Tortue de lave", rarete = "Peu commun", type = "Trésor", poids = 25 },
			{ nom = "Crabe magma", rarete = "Rare", type = "Combattant", poids = 10 },
			{ nom = "Djinn de feu", rarete = "Épique", type = "Tireur", poids = 2 },
			{ nom = "Dragon rouge", rarete = "Légendaire", type = "Tireur", poids = 0.2 },
			{ nom = "Titan de cendre", rarete = "Mythique", type = "Combattant", poids = 0.02 },
			{ nom = "Golem météore", rarete = "Divin", type = "Combattant", poids = 0.002 },
		},
	},
	Cosmique = {
		nom = "Œuf Cosmique",
		prix = 50000,
		couleur = Color3.fromRGB(110, 70, 220),
		apparition = 0.1,
		stock = { 1, 1 },
		pets = {
			{ nom = "Comète", rarete = "Rare", type = "Tireur", poids = 50 },
			{ nom = "Alien gluant", rarete = "Épique", type = "Combattant", poids = 30 },
			{ nom = "Chat astronaute", rarete = "Légendaire", type = "Soutien", poids = 15 },
			{ nom = "Nébuleuse", rarete = "Mythique", type = "Tireur", poids = 4 },
			{ nom = "Gardien du météore", rarete = "Divin", type = "Combattant", poids = 0.8 },
			{ nom = "Gardien céleste", rarete = "Céleste", type = "Soutien", poids = 0.08 },
			{ nom = "Le Néant", rarete = "Secret", type = "Combattant", poids = 0.0004 },
		},
	},
}

-- Retrouver un pet par son nom (pour la statue, l'inventaire...)
Config.PETS_PAR_NOM = {}
for cle, oeuf in Config.OEUFS do
	for _, pet in oeuf.pets do
		Config.PETS_PAR_NOM[pet.nom] = { nom = pet.nom, rarete = pet.rarete, type = pet.type, poids = pet.poids, oeuf = cle }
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
