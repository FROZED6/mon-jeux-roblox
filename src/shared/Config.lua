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
	-- raretés réservées aux objets des pierres (les pets n'en ont pas)
	["Cosmique"] = { ordre = 10, couleur = Color3.fromRGB(140, 90, 255), force = 20000 },
	["Infini"] = { ordre = 11, couleur = Color3.fromRGB(255, 90, 150), force = 100000 },
}

-- ===== Noms affichés en anglais =====
-- Les noms internes (sauvegardes, clés) restent les mêmes ; seul l'affichage passe en anglais.
Config.EN = {
	["Commun"] = "Common",
	["Peu commun"] = "Uncommon",
	["Rare"] = "Rare",
	["Épique"] = "Epic",
	["Légendaire"] = "Legendary",
	["Mythique"] = "Mythic",
	["Divin"] = "Divine",
	["Céleste"] = "Celestial",
	["Secret"] = "Secret",
	["Cosmique"] = "Cosmic",
	["Infini"] = "Infinite",
	["Mini"] = "Mini",
	["Grand"] = "Big",
	["Énorme"] = "Huge",
	["Géant"] = "Giant",
	["Colossal"] = "Colossal",
	["Titan"] = "Titan",
	["Brise"] = "Breeze",
	["Lueur"] = "Glow",
	["Rosée"] = "Dew",
	["Pétale"] = "Petal",
	["Nuage"] = "Cloud",
	["Étincelle"] = "Spark",
	["Bulle"] = "Bubble",
	["Givre"] = "Frost",
	["Braise"] = "Ember",
	["Feuillage"] = "Foliage",
	["Écume"] = "Sea Foam",
	["Ambre"] = "Amber",
	["Lavande"] = "Lavender",
	["Corail"] = "Coral",
	["Menthe"] = "Mint",
	["Aurore"] = "Dawn",
	["Crépuscule"] = "Dusk",
	["Tempête"] = "Storm",
	["Cristal"] = "Crystal",
	["Foudre"] = "Thunder",
	["Sakura"] = "Sakura",
	["Volcan"] = "Volcano",
	["Océan"] = "Ocean",
	["Prisme"] = "Prism",
	["Comète"] = "Comet",
	["Éclipse"] = "Eclipse",
	["Nébuleuse"] = "Nebula",
	["Glacier"] = "Glacier",
	["Phénix"] = "Phoenix",
	["Dragon"] = "Dragon",
	["Arc-en-ciel"] = "Rainbow",
	["Aurore boréale"] = "Northern Lights",
	["Supernova"] = "Supernova",
	["Galaxie"] = "Galaxy",
	["Néant"] = "Void",
	["Astral"] = "Astral",
	["Royal"] = "Royal",
	["Spectre"] = "Specter",
	["Chronos"] = "Chronos",
	["Abysse"] = "Abyss",
	["Solaire"] = "Solar",
	["Lunaire"] = "Lunar",
	["Quantique"] = "Quantum",
	["Cosmos"] = "Cosmos",
	["Paradoxe"] = "Paradox",
	["Origine"] = "Origin",
	["Frozed"] = "Frozed",
	["facile"] = "Easy",
	["moyen"] = "Medium",
	["difficile"] = "Hard",
	["Caillou rond"] = "Round Pebble",
	["Galet lisse"] = "Smooth Stone",
	["Silex taillé"] = "Carved Flint",
	["Morceau de charbon"] = "Lump of Coal",
	["Brique cassée"] = "Broken Brick",
	["Vieux bouton"] = "Old Button",
	["Pièce de cuivre"] = "Copper Coin",
	["Jeton de bois"] = "Wooden Token",
	["Clou rouillé"] = "Rusty Nail",
	["Vieille clé"] = "Old Key",
	["Clé de cave"] = "Cellar Key",
	["Fer à cheval"] = "Horseshoe",
	["Bague en fer"] = "Iron Ring",
	["Anneau de bois"] = "Wooden Ring",
	["Os de poulet"] = "Chicken Bone",
	["Arête de poisson"] = "Fish Bone",
	["Os de chien"] = "Dog Bone",
	["Crâne de souris"] = "Mouse Skull",
	["Crâne de lapin"] = "Rabbit Skull",
	["Coquillage"] = "Seashell",
	["Bouteille vide"] = "Empty Bottle",
	["Bouteille brune"] = "Brown Bottle",
	["Fiole de boue"] = "Mud Vial",
	["Fiole d'eau sale"] = "Dirty Water Vial",
	["Tasse ébréchée"] = "Chipped Cup",
	["Petit pot fêlé"] = "Cracked Pot",
	["Pot de fleurs"] = "Flower Pot",
	["Vieux livre mouillé"] = "Soggy Old Book",
	["Carnet déchiré"] = "Torn Notebook",
	["Lanterne cassée"] = "Broken Lantern",
	["Bougie fondue"] = "Melted Candle",
	["Petit coffret"] = "Small Box",
	["Caisse pourrie"] = "Rotten Crate",
	["Figurine en bois"] = "Wooden Figurine",
	["Petit nain de jardin"] = "Little Garden Gnome",
	["Masque en carton"] = "Cardboard Mask",
	["Œuf de caille fossile"] = "Fossil Quail Egg",
	["Cristal de sel"] = "Salt Crystal",
	["Petite géode"] = "Small Geode",
	["Couvercle de casserole"] = "Pot Lid",
	["Pierre de lune"] = "Moonstone",
	["Quartz rose"] = "Rose Quartz",
	["Améthyste brute"] = "Raw Amethyst",
	["Jade poli"] = "Polished Jade",
	["Ambre ancien"] = "Ancient Amber",
	["Pièce d'argent"] = "Silver Coin",
	["Médaille de bronze"] = "Bronze Medal",
	["Pièce romaine"] = "Roman Coin",
	["Bague d'argent"] = "Silver Ring",
	["Bracelet tressé"] = "Braided Bracelet",
	["Clé en laiton"] = "Brass Key",
	["Clé de château"] = "Castle Key",
	["Dague rouillée"] = "Rusty Dagger",
	["Pointe de flèche"] = "Arrowhead",
	["Dent de requin"] = "Shark Tooth",
	["Griffe d'ours"] = "Bear Claw",
	["Crâne de renard"] = "Fox Skull",
	["Crâne de loup"] = "Wolf Skull",
	["Vase bleu"] = "Blue Vase",
	["Amphore"] = "Amphora",
	["Jarre à miel"] = "Honey Jar",
	["Fiole verte"] = "Green Vial",
	["Potion bleue"] = "Blue Potion",
	["Grimoire usé"] = "Worn Spellbook",
	["Carte au trésor"] = "Treasure Map",
	["Lanterne de mineur"] = "Miner's Lantern",
	["Lampe à huile"] = "Oil Lamp",
	["Coffre de marin"] = "Sailor's Chest",
	["Boîte à musique"] = "Music Box",
	["Statuette de chat"] = "Cat Statuette",
	["Idole de pierre"] = "Stone Idol",
	["Masque de fête"] = "Party Mask",
	["Masque de bois"] = "Wooden Mask",
	["Bouteille de pirate"] = "Pirate Bottle",
	["Message ancien"] = "Ancient Message",
	["Œuf de lézard fossile"] = "Fossil Lizard Egg",
	["Petit trophée"] = "Small Trophy",
	["Météorite naine"] = "Tiny Meteorite",
	["Couronne de fleurs"] = "Flower Crown",
	["Corne de bélier"] = "Ram Horn",
	["Saphir brut"] = "Raw Sapphire",
	["Rubis brut"] = "Raw Ruby",
	["Émeraude brute"] = "Raw Emerald",
	["Topaze dorée"] = "Golden Topaz",
	["Pièce d'or"] = "Gold Coin",
	["Doublon espagnol"] = "Spanish Doubloon",
	["Bague d'or"] = "Gold Ring",
	["Collier de perles"] = "Pearl Necklace",
	["Clé dorée"] = "Golden Key",
	["Épée de chevalier"] = "Knight's Sword",
	["Sabre de pirate"] = "Pirate Saber",
	["Crâne de tigre"] = "Tiger Skull",
	["Crâne de crocodile"] = "Crocodile Skull",
	["Défense de mammouth"] = "Mammoth Tusk",
	["Vase de porcelaine"] = "Porcelain Vase",
	["Urne royale"] = "Royal Urn",
	["Élixir rouge"] = "Red Elixir",
	["Potion violette"] = "Purple Potion",
	["Grimoire de feu"] = "Fire Spellbook",
	["Livre des étoiles"] = "Book of Stars",
	["Lanterne chinoise"] = "Chinese Lantern",
	["Coffre de pirate"] = "Pirate Chest",
	["Statuette de jade"] = "Jade Statuette",
	["Totem ancien"] = "Ancient Totem",
	["Masque de samouraï"] = "Samurai Mask",
	["Masque vénitien"] = "Venetian Mask",
	["Trophée d'argent"] = "Silver Trophy",
	["Météorite de fer"] = "Iron Meteorite",
	["Œuf de raptor"] = "Raptor Egg",
	["Couronne de baron"] = "Baron's Crown",
	["Diamant brut"] = "Raw Diamond",
	["Opale de feu"] = "Fire Opal",
	["Cristal de glace"] = "Ice Crystal",
	["Pièce de platine"] = "Platinum Coin",
	["Anneau de sorcier"] = "Wizard Ring",
	["Clé des abysses"] = "Abyss Key",
	["Épée runique"] = "Rune Sword",
	["Hache de viking"] = "Viking Axe",
	["Crâne de troll"] = "Troll Skull",
	["Côte de baleine"] = "Whale Rib",
	["Vase des pharaons"] = "Pharaoh's Vase",
	["Élixir de vie"] = "Elixir of Life",
	["Grimoire interdit"] = "Forbidden Spellbook",
	["Lanterne fantôme"] = "Ghost Lantern",
	["Coffre royal"] = "Royal Chest",
	["Statue de pharaon"] = "Pharaoh Statue",
	["Masque de jaguar"] = "Jaguar Mask",
	["Trophée d'or"] = "Gold Trophy",
	["Météorite brillante"] = "Shining Meteorite",
	["Œuf de tricératops"] = "Triceratops Egg",
	["Cœur de volcan"] = "Volcano Heart",
	["Larme de sirène"] = "Mermaid Tear",
	["Épée du roi"] = "King's Sword",
	["Couronne du roi perdu"] = "Lost King's Crown",
	["Crâne de dragon"] = "Dragon Skull",
	["Œuf de T-Rex"] = "T-Rex Egg",
	["Grimoire de Merlin"] = "Merlin's Spellbook",
	["Coffre d'Atlantide"] = "Atlantis Chest",
	["Masque doré du pharaon"] = "Pharaoh's Golden Mask",
	["Lampe du génie"] = "Genie Lamp",
	["Trident des mers"] = "Sea Trident",
	["Couronne des océans"] = "Crown of the Oceans",
	["Œuf de phénix"] = "Phoenix Egg",
	["Plume de griffon dorée"] = "Golden Griffin Feather",
	["Cristal du temps"] = "Time Crystal",
	["Statue du kraken"] = "Kraken Statue",
	["Sceptre des dieux"] = "Scepter of the Gods",
	["Calice divin"] = "Divine Chalice",
	["Étoile tombée"] = "Fallen Star",
	["Ailes d'ange"] = "Angel Wings",
	["Fragment de galaxie"] = "Galaxy Fragment",
	["Couronne céleste"] = "Celestial Crown",
	["Lune miniature"] = "Mini Moon",
	["Œuf de l'univers"] = "Universe Egg",
	["Cœur du jeu"] = "Heart of the Game",
	["Couronne cosmique"] = "Cosmic Crown",
	["Cristal du néant"] = "Void Crystal",
	["Œuf de l'infini"] = "Infinity Egg",
	["Clé de l'infini"] = "Infinity Key",
	["Bague de diamant"] = "Diamond Ring",
	["Pelure de banane"] = "Banana Peel",
	["Sauce piquante"] = "Hot Sauce",
}
function Config.en(texte)
	return Config.EN[texte] or texte
end


-- ===== Boutique d'œufs =====
-- Le stock change toutes les 5 minutes, en même temps dans tous les serveurs.
Config.DUREE_CYCLE = 300

-- Ordre d'affichage dans la boutique (du moins cher au plus cher)
Config.LISTE_OEUFS = { "Prairie", "Topaze", "Emeraude", "Foret", "Volcan", "Obsidienne", "Cosmique", "O8", "O9", "O10", "O11", "O12", "O13", "O14", "O15", "O16", "O17", "O18", "O19", "O20", "O21", "O22", "O23", "O24", "O25", "O26", "O27", "O28", "O29", "O30" }

-- 30 œufs, 7 pets chacun. Chaque œuf a sa famille d'animaux ; plus l'œuf est cher,
-- plus ses pets sont puissants et plus les raretés hautes apparaissent.
-- apparition : chance que l'œuf soit en stock à un renouvellement (1 = toujours)
-- stock : combien chaque joueur peut en acheter pendant ces 5 minutes (min, max)
-- style : l'apparence de l'œuf (couleur, matière, motifs) en 3D et en 2D
local DEFINITIONS_OEUFS = {
	{ cle = "Prairie", nom = "Basic Egg", prix = 50, apparition = 1, stock = { 3, 6 },
		style = { couleur = Color3.fromRGB(245, 236, 214), matiere = "SmoothPlastic", motifs = {"taches"}, couleur2 = Color3.fromRGB(170, 120, 80) },
		pets = { { "Petite taupe", Color3.fromRGB(110, 85, 70) }, { "Lapin des champs", Color3.fromRGB(200, 170, 130) }, { "Hamster gris", Color3.fromRGB(150, 140, 135) }, { "Poussin", Color3.fromRGB(255, 220, 90) }, { "Chaton tigré", Color3.fromRGB(235, 150, 70) }, { "Ourson miel", Color3.fromRGB(200, 150, 70) }, { "Renardeau", Color3.fromRGB(230, 120, 50) } } },
	{ cle = "Topaze", nom = "Bronze Egg", prix = 500, apparition = 0.9, stock = { 2, 5 },
		style = { couleur = Color3.fromRGB(190, 118, 60), matiere = "Metal", reflet = 0.1, motifs = {"bande"}, couleur2 = Color3.fromRGB(120, 70, 35) },
		pets = { { "Écureuil roux", Color3.fromRGB(190, 95, 45) }, { "Raton laveur", Color3.fromRGB(150, 110, 80) }, { "Hibou brun", Color3.fromRGB(130, 95, 60) }, { "Ourson brun", Color3.fromRGB(120, 80, 50) }, { "Cerf des bois", Color3.fromRGB(170, 115, 70) }, { "Renard des bois", Color3.fromRGB(200, 110, 50) }, { "Loup gris", Color3.fromRGB(140, 140, 150) } } },
	{ cle = "Emeraude", nom = "Silver Egg", prix = 3000, apparition = 0.8, stock = { 2, 4 },
		style = { couleur = Color3.fromRGB(205, 210, 218), matiere = "Metal", reflet = 0.25, motifs = {"bande", "rayures"}, couleur2 = Color3.fromRGB(140, 146, 156) },
		pets = { { "Lapin des neiges", Color3.fromRGB(245, 245, 250) }, { "Renard polaire", Color3.fromRGB(235, 240, 245) }, { "Loup blanc", Color3.fromRGB(235, 235, 240) }, { "Pingouin", Color3.fromRGB(40, 45, 60) }, { "Hibou des neiges", Color3.fromRGB(240, 240, 235) }, { "Panda", Color3.fromRGB(230, 230, 235) }, { "Ours polaire", Color3.fromRGB(250, 250, 245) } } },
	{ cle = "Foret", nom = "Gold Egg", prix = 10000, apparition = 0.7, stock = { 2, 4 },
		style = { couleur = Color3.fromRGB(250, 196, 60), matiere = "Metal", reflet = 0.3, motifs = {"bande", "gemmes", "couronne"}, couleur2 = Color3.fromRGB(200, 140, 30), couleur3 = Color3.fromRGB(230, 40, 70) },
		pets = { { "Hamster doré", Color3.fromRGB(240, 190, 90) }, { "Singe des sables", Color3.fromRGB(220, 190, 130) }, { "Lynx doré", Color3.fromRGB(230, 180, 90) }, { "Lionceau", Color3.fromRGB(225, 170, 80) }, { "Aigle royal", Color3.fromRGB(110, 80, 55) }, { "Scarabée solaire", Color3.fromRGB(255, 190, 40) }, { "Lion doré", Color3.fromRGB(240, 190, 60) } } },
	{ cle = "Volcan", nom = "Diamond Egg", prix = 25000, apparition = 0.6, stock = { 1, 3 },
		style = { couleur = Color3.fromRGB(170, 235, 255), matiere = "Glass", transparence = 0.2, reflet = 0.35, motifs = {"facettes", "coeur"}, couleur2 = Color3.fromRGB(255, 255, 255), couleur3 = Color3.fromRGB(200, 245, 255) },
		pets = { { "Chat de cristal", Color3.fromRGB(170, 230, 255) }, { "Lapin de diamant", Color3.fromRGB(200, 240, 255) }, { "Hibou de cristal", Color3.fromRGB(190, 230, 255) }, { "Crabe de quartz", Color3.fromRGB(230, 200, 255) }, { "Golem de cristal", Color3.fromRGB(130, 200, 255) }, { "Phénix de diamant", Color3.fromRGB(180, 240, 255) }, { "Licorne de diamant", Color3.fromRGB(220, 250, 255) } } },
	{ cle = "Obsidienne", nom = "Jade Egg", prix = 60000, apparition = 0.55, stock = { 1, 3 },
		style = { couleur = Color3.fromRGB(70, 170, 110), matiere = "Marble", motifs = {"vagues"}, couleur2 = Color3.fromRGB(40, 120, 75) },
		pets = { { "Grenouille verte", Color3.fromRGB(90, 180, 70) }, { "Tortue des marais", Color3.fromRGB(90, 130, 70) }, { "Serpent de jade", Color3.fromRGB(60, 170, 100) }, { "Salamandre tachetée", Color3.fromRGB(240, 170, 40) }, { "Caméléon", Color3.fromRGB(120, 200, 90) }, { "Axolotl", Color3.fromRGB(100, 180, 80) }, { "Crocodile", Color3.fromRGB(70, 110, 60) } } },
	{ cle = "Cosmique", nom = "Ruby Egg", prix = 130000, apparition = 0.5, stock = { 1, 3 },
		style = { couleur = Color3.fromRGB(220, 40, 70), matiere = "Glass", transparence = 0.1, reflet = 0.3, motifs = {"facettes", "coeur"}, couleur2 = Color3.fromRGB(255, 200, 210), couleur3 = Color3.fromRGB(255, 90, 90) },
		pets = { { "Lézard de braise", Color3.fromRGB(220, 90, 40) }, { "Renard de feu", Color3.fromRGB(240, 100, 30) }, { "Golem de rubis", Color3.fromRGB(180, 40, 60) }, { "Crabe magma", Color3.fromRGB(200, 60, 40) }, { "Phénix de braise", Color3.fromRGB(255, 120, 40) }, { "Salamandre ardente", Color3.fromRGB(255, 90, 40) }, { "Dragon rouge", Color3.fromRGB(200, 40, 40) } } },
	{ cle = "O8", nom = "Sapphire Egg", prix = 275000, apparition = 0.45, stock = { 1, 2 },
		style = { couleur = Color3.fromRGB(40, 90, 220), matiere = "Glass", transparence = 0.1, reflet = 0.3, motifs = {"facettes", "vagues"}, couleur2 = Color3.fromRGB(170, 210, 255) },
		pets = { { "Crabe bleu", Color3.fromRGB(60, 120, 220) }, { "Tortue de mer", Color3.fromRGB(70, 150, 140) }, { "Pingouin des abysses", Color3.fromRGB(30, 50, 90) }, { "Grenouille des récifs", Color3.fromRGB(40, 170, 220) }, { "Serpent de mer", Color3.fromRGB(40, 100, 180) }, { "Hydre des mers", Color3.fromRGB(40, 90, 170) }, { "Dragon des mers", Color3.fromRGB(30, 80, 200) } } },
	{ cle = "O9", nom = "Emerald Egg", prix = 550000, apparition = 0.4, stock = { 1, 2 },
		style = { couleur = Color3.fromRGB(30, 180, 100), matiere = "Glass", transparence = 0.1, reflet = 0.3, motifs = {"facettes", "etoiles"}, couleur2 = Color3.fromRGB(200, 255, 210) },
		pets = { { "Champignon sauteur", Color3.fromRGB(220, 60, 60) }, { "Lapin trèfle", Color3.fromRGB(110, 200, 90) }, { "Hibou sacré", Color3.fromRGB(140, 180, 110) }, { "Cerf enchanté", Color3.fromRGB(150, 200, 120) }, { "Esprit de la forêt", Color3.fromRGB(120, 240, 150) }, { "Licorne sylvestre", Color3.fromRGB(170, 230, 160) }, { "Dryade", Color3.fromRGB(90, 200, 110) } } },
	{ cle = "O10", nom = "Amethyst Egg", prix = 1100000, apparition = 0.36, stock = { 1, 2 },
		style = { couleur = Color3.fromRGB(150, 80, 230), matiere = "Glass", transparence = 0.1, reflet = 0.3, motifs = {"facettes", "etoiles"}, couleur2 = Color3.fromRGB(230, 200, 255) },
		pets = { { "Chauve-souris", Color3.fromRGB(80, 60, 90) }, { "Hibou mauve", Color3.fromRGB(160, 110, 200) }, { "Renard d'améthyste", Color3.fromRGB(170, 100, 220) }, { "Chat nocturne", Color3.fromRGB(60, 50, 90) }, { "Loup lunaire", Color3.fromRGB(170, 170, 210) }, { "Phénix violet", Color3.fromRGB(190, 110, 255) }, { "Licorne mauve", Color3.fromRGB(200, 150, 255) } } },
	{ cle = "O11", nom = "Obsidian Egg", prix = 2200000, apparition = 0.32, stock = { 1, 2 },
		style = { couleur = Color3.fromRGB(32, 24, 40), matiere = "Basalt", motifs = {"fissures"}, couleur2 = Color3.fromRGB(190, 80, 255) },
		pets = { { "Chauve-souris d'ombre", Color3.fromRGB(40, 30, 50) }, { "Loup d'obsidienne", Color3.fromRGB(35, 30, 45) }, { "Corbeau d'onyx", Color3.fromRGB(30, 25, 40) }, { "Golem noir", Color3.fromRGB(45, 40, 50) }, { "Démon d'ombre", Color3.fromRGB(60, 20, 60) }, { "Golem d'ombre", Color3.fromRGB(40, 30, 55) }, { "Roi des ombres", Color3.fromRGB(30, 20, 40) } } },
	{ cle = "O12", nom = "Lava Egg", prix = 4500000, apparition = 0.3, stock = { 1, 2 },
		style = { couleur = Color3.fromRGB(60, 35, 30), matiere = "Basalt", motifs = {"fissures", "coeur"}, couleur2 = Color3.fromRGB(255, 120, 30), couleur3 = Color3.fromRGB(255, 150, 50) },
		pets = { { "Golem de lave", Color3.fromRGB(80, 40, 30) }, { "Tortue de lave", Color3.fromRGB(120, 50, 30) }, { "Crabe de lave", Color3.fromRGB(150, 50, 30) }, { "Salamandre de lave", Color3.fromRGB(255, 110, 30) }, { "Djinn de feu", Color3.fromRGB(255, 140, 40) }, { "Phénix de lave", Color3.fromRGB(255, 100, 30) }, { "Titan de cendre", Color3.fromRGB(70, 60, 60) } } },
	{ cle = "O13", nom = "Ice Egg", prix = 9000000, apparition = 0.27, stock = { 1, 2 },
		style = { couleur = Color3.fromRGB(200, 235, 255), matiere = "Ice", transparence = 0.15, motifs = {"fissures", "etoiles"}, couleur2 = Color3.fromRGB(255, 255, 255) },
		pets = { { "Hérisson givré", Color3.fromRGB(190, 220, 240) }, { "Renard de givre", Color3.fromRGB(210, 235, 255) }, { "Pingouin givré", Color3.fromRGB(170, 210, 240) }, { "Hibou de glace", Color3.fromRGB(180, 220, 250) }, { "Ours des glaces", Color3.fromRGB(220, 240, 255) }, { "Licorne des glaces", Color3.fromRGB(210, 240, 255) }, { "Dragon de givre", Color3.fromRGB(150, 210, 255) } } },
	{ cle = "O14", nom = "Storm Egg", prix = 18000000, apparition = 0.25, stock = { 1, 2 },
		style = { couleur = Color3.fromRGB(70, 80, 110), matiere = "Slate", motifs = {"eclairs"}, couleur2 = Color3.fromRGB(255, 240, 90) },
		pets = { { "Corbeau orageux", Color3.fromRGB(50, 50, 70) }, { "Aigle tonnerre", Color3.fromRGB(90, 100, 140) }, { "Chauve-souris d'orage", Color3.fromRGB(60, 60, 90) }, { "Loup de foudre", Color3.fromRGB(80, 90, 130) }, { "Griffon de tempête", Color3.fromRGB(110, 120, 160) }, { "Golem de foudre", Color3.fromRGB(90, 90, 130) }, { "Oiseau-tonnerre", Color3.fromRGB(255, 220, 60) } } },
	{ cle = "O15", nom = "Desert Egg", prix = 36000000, apparition = 0.22, stock = { 1, 2 },
		style = { couleur = Color3.fromRGB(225, 190, 120), matiere = "Sandstone", motifs = {"rayures", "gemmes"}, couleur2 = Color3.fromRGB(160, 110, 60), couleur3 = Color3.fromRGB(60, 160, 230) },
		pets = { { "Scarabée doré", Color3.fromRGB(220, 170, 40) }, { "Serpent des sables", Color3.fromRGB(200, 160, 100) }, { "Crabe des dunes", Color3.fromRGB(210, 170, 110) }, { "Lynx du désert", Color3.fromRGB(210, 170, 110) }, { "Sphinx", Color3.fromRGB(230, 200, 130) }, { "Lion des sables", Color3.fromRGB(220, 180, 110) }, { "Phénix du désert", Color3.fromRGB(255, 170, 60) } } },
	{ cle = "O16", nom = "Fossil Egg", prix = 75000000, apparition = 0.2, stock = { 1, 2 },
		style = { couleur = Color3.fromRGB(180, 165, 140), matiere = "Limestone", motifs = {"fossile"}, couleur2 = Color3.fromRGB(110, 95, 80) },
		pets = { { "Taupe fossile", Color3.fromRGB(150, 135, 115) }, { "Tortue antique", Color3.fromRGB(130, 120, 100) }, { "Hérisson fossile", Color3.fromRGB(160, 145, 120) }, { "Crocodile ancien", Color3.fromRGB(110, 110, 90) }, { "Golem fossile", Color3.fromRGB(170, 155, 130) }, { "Crabe fossile", Color3.fromRGB(150, 140, 120) }, { "Dragon fossile", Color3.fromRGB(200, 190, 170) } } },
	{ cle = "O17", nom = "Coral Egg", prix = 150000000, apparition = 0.18, stock = { 1, 2 },
		style = { couleur = Color3.fromRGB(255, 130, 120), matiere = "SmoothPlastic", motifs = {"pois", "vagues"}, couleur2 = Color3.fromRGB(255, 220, 200) },
		pets = { { "Crabe corail", Color3.fromRGB(255, 110, 90) }, { "Grenouille corail", Color3.fromRGB(255, 140, 120) }, { "Pingouin corail", Color3.fromRGB(240, 120, 110) }, { "Tortue corail", Color3.fromRGB(240, 120, 110) }, { "Serpent corail", Color3.fromRGB(255, 90, 80) }, { "Dragon corail", Color3.fromRGB(255, 100, 100) }, { "Hydre corail", Color3.fromRGB(250, 80, 110) } } },
	{ cle = "O18", nom = "Cherry Blossom Egg", prix = 300000000, apparition = 0.16, stock = { 1, 2 },
		style = { couleur = Color3.fromRGB(255, 200, 220), matiere = "SmoothPlastic", motifs = {"fleurs"}, couleur2 = Color3.fromRGB(255, 140, 180) },
		pets = { { "Lapin cerisier", Color3.fromRGB(255, 210, 225) }, { "Kitsune sakura", Color3.fromRGB(255, 180, 205) }, { "Koala sakura", Color3.fromRGB(250, 190, 210) }, { "Renard sakura", Color3.fromRGB(250, 170, 200) }, { "Cerf sakura", Color3.fromRGB(240, 190, 210) }, { "Licorne sakura", Color3.fromRGB(255, 200, 225) }, { "Phénix sakura", Color3.fromRGB(255, 150, 190) } } },
	{ cle = "O19", nom = "Candy Egg", prix = 600000000, apparition = 0.15, stock = { 1, 2 },
		style = { couleur = Color3.fromRGB(255, 170, 220), matiere = "SmoothPlastic", motifs = {"rayures", "pois"}, couleur2 = Color3.fromRGB(120, 220, 255) },
		pets = { { "Hamster bonbon", Color3.fromRGB(255, 180, 210) }, { "Vache fraise", Color3.fromRGB(255, 235, 240) }, { "Grenouille gélifiée", Color3.fromRGB(120, 230, 200) }, { "Cochon caramel", Color3.fromRGB(220, 150, 90) }, { "Licorne arc-en-ciel", Color3.fromRGB(255, 200, 255) }, { "Hibou réglisse", Color3.fromRGB(40, 30, 35) }, { "Dragon sucre d'orge", Color3.fromRGB(255, 90, 120) } } },
	{ cle = "O20", nom = "Mechanical Egg", prix = 1200000000, apparition = 0.14, stock = { 1, 2 },
		style = { couleur = Color3.fromRGB(150, 155, 165), matiere = "DiamondPlate", motifs = {"bande", "engrenage"}, couleur2 = Color3.fromRGB(205, 150, 60) },
		pets = { { "Taupe mécanique", Color3.fromRGB(150, 150, 160) }, { "Hibou robot", Color3.fromRGB(170, 175, 185) }, { "Crabe mécanique", Color3.fromRGB(150, 150, 160) }, { "Chat robot", Color3.fromRGB(130, 140, 150) }, { "Golem d'acier", Color3.fromRGB(120, 125, 135) }, { "Lion d'acier", Color3.fromRGB(140, 145, 155) }, { "Dragon mécanique", Color3.fromRGB(180, 140, 80) } } },
	{ cle = "O21", nom = "Ghost Egg", prix = 2500000000, apparition = 0.13, stock = { 1, 1 },
		style = { couleur = Color3.fromRGB(210, 230, 255), matiere = "Glass", transparence = 0.45, motifs = {"coeur", "etoiles"}, couleur2 = Color3.fromRGB(255, 255, 255), couleur3 = Color3.fromRGB(170, 220, 255) },
		pets = { { "Lapin spectral", Color3.fromRGB(210, 230, 255) }, { "Chat fantôme", Color3.fromRGB(200, 220, 250) }, { "Chauve-souris spectrale", Color3.fromRGB(190, 210, 245) }, { "Hibou spectral", Color3.fromRGB(190, 210, 245) }, { "Loup spectral", Color3.fromRGB(180, 200, 240) }, { "Dragon spectral", Color3.fromRGB(170, 190, 240) }, { "Faucheur spectral", Color3.fromRGB(150, 170, 220) } } },
	{ cle = "O22", nom = "Rune Egg", prix = 5000000000, apparition = 0.12, stock = { 1, 1 },
		style = { couleur = Color3.fromRGB(80, 90, 100), matiere = "Slate", motifs = {"runes"}, couleur2 = Color3.fromRGB(90, 220, 255) },
		pets = { { "Golem runique", Color3.fromRGB(90, 100, 110) }, { "Cerf runique", Color3.fromRGB(110, 120, 130) }, { "Hibou runique", Color3.fromRGB(100, 120, 140) }, { "Renard runique", Color3.fromRGB(100, 110, 130) }, { "Gardien runique", Color3.fromRGB(80, 140, 170) }, { "Lion runique", Color3.fromRGB(90, 130, 160) }, { "Dragon runique", Color3.fromRGB(60, 90, 130) } } },
	{ cle = "O23", nom = "Light Egg", prix = 10000000000, apparition = 0.11, stock = { 1, 1 },
		style = { couleur = Color3.fromRGB(255, 245, 200), matiere = "SmoothPlastic", motifs = {"coeur", "rayons"}, couleur2 = Color3.fromRGB(255, 230, 120), couleur3 = Color3.fromRGB(255, 250, 220) },
		pets = { { "Fée lumineuse", Color3.fromRGB(255, 240, 180) }, { "Pégase de lumière", Color3.fromRGB(255, 250, 230) }, { "Hibou de lumière", Color3.fromRGB(255, 245, 200) }, { "Lion solaire", Color3.fromRGB(255, 210, 90) }, { "Phénix solaire", Color3.fromRGB(255, 200, 60) }, { "Dragon de lumière", Color3.fromRGB(255, 230, 150) }, { "Gardien solaire", Color3.fromRGB(255, 230, 140) } } },
	{ cle = "O24", nom = "Toxic Egg", prix = 20000000000, apparition = 0.1, stock = { 1, 1 },
		style = { couleur = Color3.fromRGB(120, 220, 60), matiere = "SmoothPlastic", motifs = {"pois", "coeur"}, couleur2 = Color3.fromRGB(60, 140, 30), couleur3 = Color3.fromRGB(180, 255, 90) },
		pets = { { "Grenouille toxique", Color3.fromRGB(130, 230, 60) }, { "Champignon toxique", Color3.fromRGB(150, 60, 200) }, { "Crabe toxique", Color3.fromRGB(120, 200, 60) }, { "Serpent venimeux", Color3.fromRGB(90, 200, 60) }, { "Golem toxique", Color3.fromRGB(80, 150, 50) }, { "Chauve-souris toxique", Color3.fromRGB(110, 60, 150) }, { "Hydre toxique", Color3.fromRGB(110, 220, 80) } } },
	{ cle = "O25", nom = "Plasma Egg", prix = 40000000000, apparition = 0.09, stock = { 1, 1 },
		style = { couleur = Color3.fromRGB(200, 80, 255), matiere = "ForceField", motifs = {"coeur", "anneau"}, couleur2 = Color3.fromRGB(120, 230, 255), couleur3 = Color3.fromRGB(255, 120, 230) },
		pets = { { "Alien gluant", Color3.fromRGB(120, 240, 120) }, { "Chat plasma", Color3.fromRGB(220, 100, 255) }, { "Golem de plasma", Color3.fromRGB(170, 90, 255) }, { "Renard plasma", Color3.fromRGB(255, 110, 220) }, { "Dragon de plasma", Color3.fromRGB(180, 80, 255) }, { "Phénix de plasma", Color3.fromRGB(255, 120, 240) }, { "Esprit plasma", Color3.fromRGB(240, 140, 255) } } },
	{ cle = "O26", nom = "Stellar Egg", prix = 80000000000, apparition = 0.08, stock = { 1, 1 },
		style = { couleur = Color3.fromRGB(25, 30, 70), matiere = "SmoothPlastic", motifs = {"etoiles", "anneau"}, couleur2 = Color3.fromRGB(255, 240, 160) },
		pets = { { "Comète vivante", Color3.fromRGB(150, 200, 255) }, { "Chat astronaute", Color3.fromRGB(240, 240, 250) }, { "Hibou stellaire", Color3.fromRGB(60, 70, 160) }, { "Renard stellaire", Color3.fromRGB(80, 90, 180) }, { "Licorne galactique", Color3.fromRGB(150, 120, 255) }, { "Dragon stellaire", Color3.fromRGB(40, 50, 140) }, { "Gardien stellaire", Color3.fromRGB(255, 230, 150) } } },
	{ cle = "O27", nom = "Nebula Egg", prix = 160000000000, apparition = 0.07, stock = { 1, 1 },
		style = { couleur = Color3.fromRGB(110, 50, 170), matiere = "Glass", transparence = 0.1, motifs = {"etoiles", "coeur", "vagues"}, couleur2 = Color3.fromRGB(255, 150, 230), couleur3 = Color3.fromRGB(120, 200, 255) },
		pets = { { "Ourson galactique", Color3.fromRGB(90, 60, 160) }, { "Hibou cosmique", Color3.fromRGB(70, 80, 180) }, { "Licorne nébuleuse", Color3.fromRGB(200, 140, 255) }, { "Nébuleuse", Color3.fromRGB(200, 100, 220) }, { "Phénix cosmique", Color3.fromRGB(255, 120, 200) }, { "Golem astral", Color3.fromRGB(80, 70, 170) }, { "Dragon cosmique", Color3.fromRGB(100, 60, 200) } } },
	{ cle = "O28", nom = "Void Egg", prix = 320000000000, apparition = 0.06, stock = { 1, 1 },
		style = { couleur = Color3.fromRGB(10, 8, 16), matiere = "SmoothPlastic", motifs = {"fissures", "anneau"}, couleur2 = Color3.fromRGB(140, 60, 255) },
		pets = { { "Ombre du vide", Color3.fromRGB(20, 15, 30) }, { "Chauve-souris du vide", Color3.fromRGB(30, 20, 45) }, { "Golem du vide", Color3.fromRGB(25, 20, 35) }, { "Loup du vide", Color3.fromRGB(25, 20, 40) }, { "Esprit du Néant", Color3.fromRGB(60, 30, 90) }, { "Dragon du vide", Color3.fromRGB(35, 15, 60) }, { "Faucheur du vide", Color3.fromRGB(15, 10, 25) } } },
	{ cle = "O29", nom = "Divine Egg", prix = 640000000000, apparition = 0.05, stock = { 1, 1 },
		style = { couleur = Color3.fromRGB(255, 255, 250), matiere = "Marble", motifs = {"bande", "couronne", "rayons"}, couleur2 = Color3.fromRGB(240, 196, 80), couleur3 = Color3.fromRGB(255, 240, 180) },
		pets = { { "Lion divin", Color3.fromRGB(255, 240, 200) }, { "Licorne divine", Color3.fromRGB(255, 250, 240) }, { "Cerf divin", Color3.fromRGB(255, 250, 235) }, { "Dryade divine", Color3.fromRGB(230, 255, 230) }, { "Phénix divin", Color3.fromRGB(255, 220, 150) }, { "Dragon divin", Color3.fromRGB(255, 235, 180) }, { "Gardien céleste", Color3.fromRGB(220, 240, 255) } } },
	{ cle = "O30", nom = "Primordial Egg", prix = 1300000000000, apparition = 0.04, stock = { 1, 1 },
		style = { couleur = Color3.fromRGB(20, 20, 25), matiere = "Glass", transparence = 0.05, reflet = 0.4, motifs = {"coeur", "fissures", "anneau", "couronne"}, couleur2 = Color3.fromRGB(255, 60, 90), couleur3 = Color3.fromRGB(255, 255, 255) },
		pets = { { "Golem primordial", Color3.fromRGB(60, 50, 60) }, { "Hydre primordiale", Color3.fromRGB(120, 20, 60) }, { "Phénix primordial", Color3.fromRGB(200, 30, 60) }, { "Titan du chaos", Color3.fromRGB(90, 20, 30) }, { "Dragon primordial", Color3.fromRGB(30, 10, 20) }, { "Licorne du chaos", Color3.fromRGB(80, 10, 40) }, { "Le Néant", Color3.fromRGB(5, 5, 10) } } },
}

local ORDRE_RARETES = { "Commun", "Peu commun", "Rare", "Épique", "Légendaire", "Mythique", "Divin", "Céleste", "Secret" }
local POIDS_RARETES = { 50, 25, 10, 3, 0.8, 0.15, 0.03, 0.005, 0.0008 }
-- puissance de chaque rareté (multiplie l'argent trouvé en fouillant)
Config.PUISSANCE_RARETE = { Commun = 1, ["Peu commun"] = 1.6, Rare = 2.8, ["Épique"] = 5, ["Légendaire"] = 10, Mythique = 22, Divin = 50, ["Céleste"] = 120, Secret = 300 }

Config.OEUFS = {}
for numero, def in DEFINITIONS_OEUFS do
	-- raretés des 5 pets : l'œuf basique va de Commun à Rare, le dernier de Mythique à Secret
	-- rareté la plus haute de l'œuf : Rare pour le basique, puis ça monte petit à petit jusqu'à Secret
	local haut = math.min(#ORDRE_RARETES, 3 + math.ceil((numero - 1) * 6 / (#DEFINITIONS_OEUFS - 1)))
	local base = numero == 1 and 1 or haut - 3
	local ecarts = numero == 1 and { 0, 0, 0, 1, 1, 2, 2 } or { 0, 0, 1, 1, 2, 2, 3 }
	local force = (def.prix / 50) ^ 0.85 -- puissance de base des pets de cet œuf
	local pets = {}
	for k, infos in def.pets do
		local indice = math.min(base + ecarts[k], #ORDRE_RARETES)
		local rarete = ORDRE_RARETES[indice]
		local poids = POIDS_RARETES[indice] * ((k > 1 and ecarts[k] == ecarts[k - 1]) and 0.6 or 1) * ((k > 2 and ecarts[k] == ecarts[k - 2]) and 0.6 or 1)
		pets[k] = { nom = infos[1], couleur = infos[2], rarete = rarete, type = "Fouilleur", poids = poids,
			puissance = force * Config.PUISSANCE_RARETE[rarete], indice = (numero - 1) * 7 + k }
	end
	Config.OEUFS[def.cle] = {
		nom = def.nom, prix = def.prix, numero = numero, couleur = def.style.couleur, style = def.style,
		apparition = def.apparition, stock = def.stock, pets = pets,
	}
end

-- ===== Œufs premium (Robux) : dans la galerie en demi-cercle des boutiques =====
-- Chaque œuf premium contient des pets RARES déjà existants (pris dans les œufs les plus loin), avec des
-- chances affichées en toute transparence. Ce sont des Developer Products (achetables plusieurs fois) :
-- mets leur numéro (ID) dans « id ». Tant que l'ID vaut 0, l'achat est désactivé (« Bientôt »),
-- sauf pour l'admin dans Studio qui peut l'ouvrir gratuitement pour tester l'animation.
Config.GALERIE = { angle = 45, rayon = 34, centre = 82 } -- demi-cercle centré sur le mur de la place, devant l'entrée à 45°
Config.OEUFS_PREMIUM = {}
Config.LISTE_OEUFS_PREMIUM = { "Aurore", "Galaxie", "Abysse" }
do
	local DEFS = {
		{ cle = "Aurore", nom = "Aurora Egg", robux = 99, id = 0, oeufs = { 11, 20 }, rareteMin = 5,
			style = { couleur = Color3.fromRGB(255, 196, 120), matiere = "Glass", transparence = 0.1, reflet = 0.3, motifs = { "etoiles", "anneau" },
				couleur2 = Color3.fromRGB(255, 120, 170), couleur3 = Color3.fromRGB(255, 245, 210) } },
		{ cle = "Galaxie", nom = "Galaxy Egg", robux = 249, id = 0, oeufs = { 16, 25 }, rareteMin = 6,
			style = { couleur = Color3.fromRGB(70, 40, 150), matiere = "Glass", transparence = 0.08, reflet = 0.35, motifs = { "etoiles", "anneau", "fissures" },
				couleur2 = Color3.fromRGB(120, 220, 255), couleur3 = Color3.fromRGB(255, 255, 255) } },
		{ cle = "Abysse", nom = "Abyss Egg", robux = 499, id = 0, oeufs = { 21, 30 }, rareteMin = 7,
			style = { couleur = Color3.fromRGB(16, 16, 24), matiere = "Glass", transparence = 0.05, reflet = 0.45, motifs = { "couronne", "fissures", "coeur" },
				couleur2 = Color3.fromRGB(255, 60, 120), couleur3 = Color3.fromRGB(255, 230, 140) } },
	}
	for _, def in DEFS do
		local pets = {}
		for numero = def.oeufs[1], def.oeufs[2] do
			local oeuf = Config.OEUFS[Config.LISTE_OEUFS[numero]]
			for _, p in oeuf and oeuf.pets or {} do
				local ordre = Config.RARETES[p.rarete].ordre
				if ordre >= def.rareteMin then
					-- même pet que dans son œuf (même nom, même puissance) ; la chance suit sa rareté
					table.insert(pets, { nom = p.nom, rarete = p.rarete, poids = POIDS_RARETES[ordre], puissance = p.puissance, couleur = p.couleur })
				end
			end
		end
		Config.OEUFS_PREMIUM[def.cle] = { cle = def.cle, nom = def.nom, robux = def.robux, id = def.id, style = def.style, couleur = def.style.couleur,
			pets = pets, premium = true, prix = 0 }
	end
end
-- informations d'un œuf (normal ou premium)
function Config.oeufInfos(cle)
	return Config.OEUFS[cle] or Config.OEUFS_PREMIUM[cle]
end
-- chances exactes d'un œuf premium, par rareté (en %), pour les afficher
function Config.chancesPremium(cle)
	local oeuf = Config.OEUFS_PREMIUM[cle]
	local total, parRarete = 0, {}
	for _, p in oeuf.pets do
		total += p.poids
	end
	for _, p in oeuf.pets do
		parRarete[p.rarete] = (parRarete[p.rarete] or 0) + p.poids / total * 100
	end
	return parRarete
end


-- ===== Fouille =====
-- Chaque pet placé dans ta base creuse et trouve des trésors (vendus tout de suite).
-- Plus le pet est rare, plus il trouve des trésors précieux et plus ils valent cher.
Config.DELAI_FOUILLE = 10 -- secondes entre deux fouilles d'un pet (sans amélioration)

-- Améliorations achetées sur les panneaux de la base
-- Écriture de l'argent partout dans le jeu : en dessous de 100 000, le nombre normal avec des espaces (1 000, 15 000) ;
-- à partir de 100 000, en court : 100K, 2.5M, 10B, 1T, puis Qa, Qn, Sx, Sp, Oc, No, Dc.
local SUFFIXES_ARGENT = { "K", "M", "B", "T", "Qa", "Qn", "Sx", "Sp", "Oc", "No", "Dc" }
function Config.abreger(n)
	n = tonumber(n) or 0
	local signe = n < 0 and "-" or ""
	n = math.abs(n)
	if n < 100000 then
		local texte = tostring(math.floor(n))
		return signe .. (texte:reverse():gsub("(%d%d%d)", "%1 "):reverse():gsub("^ ", ""))
	end
	local i = 0
	while n >= 1000 and i < #SUFFIXES_ARGENT do
		n /= 1000
		i += 1
	end
	local texte
	if n >= 100 then
		texte = tostring(math.floor(n))
	else
		texte = (string.format("%.1f", math.floor(n * 10) / 10):gsub("%.0$", ""))
	end
	return signe .. texte .. SUFFIXES_ARGENT[i]
end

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
		Config.PRIX_VITESSE[n] = prixRond(500 * 1.25 ^ (n - 1)) -- +25 % à chaque achat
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
		local debut = { 100, 250, 600, 1000, 1500, 2200 }
		Config.PRIX_ENCLOS[n] = debut[n] or prixRond(2200 * 1.55 ^ (n - 6))
	end
end

Config.TRESORS = {
	{ nom = "Pebble", valeur = 1, poids = 60, couleur = Color3.fromRGB(150, 150, 150) },
	{ nom = "Coal", valeur = 3, poids = 25, couleur = Color3.fromRGB(60, 60, 60) },
	{ nom = "Iron", valeur = 8, poids = 10, couleur = Color3.fromRGB(200, 170, 150) },
	{ nom = "Silver", valeur = 20, poids = 4, couleur = Color3.fromRGB(220, 225, 235) },
	{ nom = "Gold", valeur = 60, poids = 1.2, couleur = Color3.fromRGB(255, 205, 50) },
	{ nom = "Ruby", valeur = 200, poids = 0.3, couleur = Color3.fromRGB(240, 50, 80) },
	{ nom = "Diamond", valeur = 800, poids = 0.06, couleur = Color3.fromRGB(140, 230, 255) },
	{ nom = "Star Fragment", valeur = 5000, poids = 0.005, couleur = Color3.fromRGB(255, 240, 140) },
}

-- Chance de trouver un œuf à chaque fouille, et lequel (les 8 premiers œufs, du plus commun au plus rare)
Config.CHANCE_GEODE = 0.006
Config.GEODES_TROUVEES = {}
for i = 1, 8 do
	table.insert(Config.GEODES_TROUVEES, { cle = Config.LISTE_OEUFS[i], poids = 60 / 2.4 ^ (i - 1) })
end

local hasardFouille = Random.new()

-- force = force de la rareté du pet (pour la chance de trésors rares)
-- puissance = puissance du pet (multiplie l'argent : œuf cher, rareté et taille)
function Config.fouiller(force, puissance, bonusOeuf)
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
	local valeur = math.max(1, math.floor(trouve.valeur * (puissance or 1)))

	local geode = nil
	if hasardFouille:NextNumber() < Config.CHANCE_GEODE * chance * (bonusOeuf or 1) then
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
	-- nouvelles espèces (avant les autres mots pour qu'elles gagnent)
	{ "dragon mécanique", "dragon" }, { "raton", "raton" }, { "panda", "panda" }, { "singe", "singe" }, { "axolotl", "axolotl" },
	{ "kitsune", "kitsune" }, { "cochon", "cochon" }, { "griffon", "griffon" }, { "pégase", "pegase" }, { "koala", "koala" },
	{ "vache", "vache" }, { "robot", "robot" }, { "mécanique", "robot" }, { "fantôme", "fantome" }, { "démon", "demon" },
	{ "alien", "alien" }, { "tigré", "tigre" }, { "poussin", "poussin" }, { "scarabée", "scarabee" }, { "crocodile", "crocodile" },
	{ "komodo", "crocodile" }, { "serpent", "lezard" }, { "salamandre", "lezard" }, { "caméléon", "lezard" }, { "iguane", "lezard" },
	{ "lézard", "lezard" },
	{ "champignon", "champignon" }, { "licorne", "licorne" }, { "phénix", "phenix" }, { "lion", "lion" }, { "sphinx", "lion" },
	{ "taupe", "taupe" }, { "hamster", "hamster" }, { "tortue", "tortue" }, { "golem", "golem" }, { "titan", "golem" },
	{ "loup", "loup" }, { "cerf", "cerf" }, { "cureuil", "ecureuil" }, { "hibou", "hibou" }, { "pingouin", "pingouin" },
	{ "chauve", "chauvesouris" }, { "grenouille", "grenouille" }, { "crabe", "crabe" }, { "hérisson", "herisson" },
	{ "lapin", "lapin" }, { "ourson", "ours" }, { "ours", "ours" }, { "renardeau", "renard" },
	{ "renard", "renard" },
	{ "poussin", "oiseau" }, { "poule", "oiseau" }, { "corbeau", "oiseau" }, { "aigle", "oiseau" }, { "scarabée", "oiseau" },
	{ "dragon", "dragon" }, { "wyverne", "dragon" }, { "hydre", "dragon" }, { "serpent", "dragon" }, { "salamandre", "dragon" },
	{ "démon", "dragon" }, { "caméléon", "dragon" }, { "iguane", "dragon" }, { "crocodile", "dragon" }, { "komodo", "dragon" },
	{ "paon", "oiseau" }, { "oiseau", "oiseau" }, { "lynx", "chat" }, { "lézard", "dragon" },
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

-- ===== Tailles des pets =====
-- À chaque ouverture, le pet reçoit une taille au hasard. Plus il est gros, plus il rapporte.
-- Le Titan fait environ 4 fois la hauteur d'un personnage : extrêmement rare.
Config.TAILLES = {
	-- (les grosses tailles sont devenues beaucoup plus rares : Géant ~1 sur 500, Titan ~1 sur 50 000)
	{ nom = "Mini", echelle = 0.6, poids = 180, bonus = 0.8 },
	{ nom = "", echelle = 1, poids = 700, bonus = 1 },
	{ nom = "Grand", echelle = 1.35, poids = 80, bonus = 1.6 },
	{ nom = "Énorme", echelle = 1.8, poids = 12, bonus = 2.8 },
	{ nom = "Géant", echelle = 2.4, poids = 2, bonus = 6 },
	{ nom = "Colossal", echelle = 3.1, poids = 0.25, bonus = 15 },
	{ nom = "Titan", echelle = 3.8, poids = 0.02, bonus = 50 },
}
local hasardTaille = Random.new()
function Config.tirerTaille(bonus)
	-- bonus : 0 = normal ; plus il est grand, plus les grosses tailles sortent
	local facteur = 1 + (bonus or 0)
	local poids, total = {}, 0
	for i, t in Config.TAILLES do
		poids[i] = t.poids * (i >= 3 and facteur ^ (i - 2) or 1)
		total += poids[i]
	end
	local tirage = hasardTaille:NextNumber() * total
	for i, t in Config.TAILLES do
		tirage -= poids[i]
		if tirage <= 0 then
			return t
		end
	end
	return Config.TAILLES[2]
end
-- nom complet d'un pet avec sa taille : « Loup gris (Géant) »
function Config.nomAvecTaille(nom, taille)
	if taille.nom == "" then
		return nom
	end
	return nom .. " (" .. taille.nom .. ")"
end

-- anciens noms de pets renommés en nouvelles espèces : les sauvegardes sont converties au chargement
Config.ANCIENS_NOMS = {
	["Hérisson des bois"] = "Raton laveur",
	["Hérisson des neiges"] = "Panda",
	["Chat des sables"] = "Singe des sables",
	["Iguane vert"] = "Axolotl",
	["Chat sakura"] = "Kitsune sakura",
	["Lapin caramel"] = "Cochon caramel",
	["Lion de tempête"] = "Griffon de tempête",
	["Licorne de lumière"] = "Pégase de lumière",
	["Hibou sakura"] = "Koala sakura",
	["Ours guimauve"] = "Vache fraise",
}
-- convertit un nom complet (avec taille et « doré ») d'un ancien pet vers le nouveau nom
function Config.nomActuel(nom)
	if typeof(nom) ~= "string" then
		return nom
	end
	for ancien, nouveau in Config.ANCIENS_NOMS do
		if string.sub(nom, 1, #ancien) == ancien then
			local reste = string.sub(nom, #ancien + 1)
			if reste == "" or string.sub(reste, 1, 1) == " " then
				return nouveau .. reste
			end
		end
	end
	return nom
end

-- ===== Nom affiché d'un pet : le nom du modèle 3D de ton pack qu'il porte =====
-- (« Cute_Cat3 » devient « Cute Cat »). Le nom interne (sauvegardes) ne change pas.
local MOTS_INUTILES = { pet = true, pets = true, model = true, mesh = true, meshpart = true, rig = true, free = true, lowpoly = true,
	low = true, poly = true, new = true, v = true, the = true, final = true, copy = true }
function Config.nomPropre(nomModele)
	local n = tostring(nomModele):gsub("[_%-%.]", " "):gsub("(%l)(%u)", "%1 %2"):gsub("%d+", " ")
	local mots = {}
	for mot in n:gmatch("%S+") do
		if not MOTS_INUTILES[string.lower(mot)] then
			table.insert(mots, string.upper(string.sub(mot, 1, 1)) .. string.lower(string.sub(mot, 2)))
		end
	end
	return table.concat(mots, " ")
end
local cacheAffiche = {}
function Config.nomAffiche(nom)
	if typeof(nom) ~= "string" then
		return nom
	end
	if cacheAffiche[nom] then
		return cacheAffiche[nom]
	end
	local pet = Config.PETS_PAR_NOM[nom]
	local modules = script.Parent
	local module = pet and modules and modules:FindFirstChild("ModelesPets")
	if not module then
		return nom
	end
	local ok, ModelesPets = pcall(require, module)
	if not ok or not ModelesPets.nomModele then
		return nom
	end
	-- chaque modèle n'est utilisé que par UN pet : plus de « II », « III »... (version normale seulement)
	local nomModele = ModelesPets.nomModele(pet)
	local propre = nomModele and Config.nomPropre(nomModele) or ""
	if propre == "" then
		propre = Config.NOMS_PETS_EN[pet.base] or pet.base
	end
	local texte = propre
	if pet.dore then
		texte = "Golden " .. texte
	end
	if pet.nomTaille and pet.nomTaille ~= "" then
		texte ..= " (" .. Config.en(pet.nomTaille) .. ")"
	end
	cacheAffiche[nom] = texte
	return texte
end

-- noms anglais des pets (affichés quand un pet n'a pas de modèle 3D de tes packs)
Config.NOMS_PETS_EN = {
	["Petite taupe"] = "Little Mole",
	["Lapin des champs"] = "Field Bunny",
	["Hamster gris"] = "Gray Hamster",
	["Poussin"] = "Chick",
	["Chaton tigré"] = "Tabby Kitten",
	["Ourson miel"] = "Honey Bear Cub",
	["Renardeau"] = "Fox Kit",
	["Écureuil roux"] = "Red Squirrel",
	["Raton laveur"] = "Raccoon",
	["Hibou brun"] = "Brown Owl",
	["Ourson brun"] = "Brown Bear Cub",
	["Cerf des bois"] = "Woodland Deer",
	["Renard des bois"] = "Woodland Fox",
	["Loup gris"] = "Gray Wolf",
	["Lapin des neiges"] = "Snow Bunny",
	["Renard polaire"] = "Arctic Fox",
	["Loup blanc"] = "White Wolf",
	["Pingouin"] = "Penguin",
	["Hibou des neiges"] = "Snowy Owl",
	["Panda"] = "Panda",
	["Ours polaire"] = "Polar Bear",
	["Hamster doré"] = "Golden Hamster",
	["Singe des sables"] = "Sand Monkey",
	["Lynx doré"] = "Golden Lynx",
	["Lionceau"] = "Lion Cub",
	["Aigle royal"] = "Royal Eagle",
	["Scarabée solaire"] = "Sun Beetle",
	["Lion doré"] = "Golden Lion",
	["Chat de cristal"] = "Crystal Cat",
	["Lapin de diamant"] = "Diamond Bunny",
	["Hibou de cristal"] = "Crystal Owl",
	["Crabe de quartz"] = "Quartz Crab",
	["Golem de cristal"] = "Crystal Golem",
	["Phénix de diamant"] = "Diamond Phoenix",
	["Licorne de diamant"] = "Diamond Unicorn",
	["Grenouille verte"] = "Green Frog",
	["Tortue des marais"] = "Swamp Turtle",
	["Serpent de jade"] = "Jade Snake",
	["Salamandre tachetée"] = "Spotted Salamander",
	["Caméléon"] = "Chameleon",
	["Axolotl"] = "Axolotl",
	["Crocodile"] = "Crocodile",
	["Lézard de braise"] = "Ember Lizard",
	["Renard de feu"] = "Fire Fox",
	["Golem de rubis"] = "Ruby Golem",
	["Crabe magma"] = "Magma Crab",
	["Phénix de braise"] = "Ember Phoenix",
	["Salamandre ardente"] = "Blazing Salamander",
	["Dragon rouge"] = "Red Dragon",
	["Crabe bleu"] = "Blue Crab",
	["Tortue de mer"] = "Sea Turtle",
	["Pingouin des abysses"] = "Abyss Penguin",
	["Grenouille des récifs"] = "Reef Frog",
	["Serpent de mer"] = "Sea Serpent",
	["Hydre des mers"] = "Sea Hydra",
	["Dragon des mers"] = "Sea Dragon",
	["Champignon sauteur"] = "Hopping Mushroom",
	["Lapin trèfle"] = "Clover Bunny",
	["Hibou sacré"] = "Sacred Owl",
	["Cerf enchanté"] = "Enchanted Deer",
	["Esprit de la forêt"] = "Forest Spirit",
	["Licorne sylvestre"] = "Sylvan Unicorn",
	["Dryade"] = "Dryad",
	["Chauve-souris"] = "Bat",
	["Hibou mauve"] = "Mauve Owl",
	["Renard d'améthyste"] = "Amethyst Fox",
	["Chat nocturne"] = "Night Cat",
	["Loup lunaire"] = "Moon Wolf",
	["Phénix violet"] = "Violet Phoenix",
	["Licorne mauve"] = "Mauve Unicorn",
	["Chauve-souris d'ombre"] = "Shadow Bat",
	["Loup d'obsidienne"] = "Obsidian Wolf",
	["Corbeau d'onyx"] = "Onyx Raven",
	["Golem noir"] = "Black Golem",
	["Démon d'ombre"] = "Shadow Demon",
	["Golem d'ombre"] = "Shadow Golem",
	["Roi des ombres"] = "Shadow King",
	["Golem de lave"] = "Lava Golem",
	["Tortue de lave"] = "Lava Turtle",
	["Crabe de lave"] = "Lava Crab",
	["Salamandre de lave"] = "Lava Salamander",
	["Djinn de feu"] = "Fire Djinn",
	["Phénix de lave"] = "Lava Phoenix",
	["Titan de cendre"] = "Ash Titan",
	["Hérisson givré"] = "Frosty Hedgehog",
	["Renard de givre"] = "Frost Fox",
	["Pingouin givré"] = "Frosty Penguin",
	["Hibou de glace"] = "Ice Owl",
	["Ours des glaces"] = "Ice Bear",
	["Licorne des glaces"] = "Ice Unicorn",
	["Dragon de givre"] = "Frost Dragon",
	["Corbeau orageux"] = "Storm Raven",
	["Aigle tonnerre"] = "Thunder Eagle",
	["Chauve-souris d'orage"] = "Storm Bat",
	["Loup de foudre"] = "Lightning Wolf",
	["Griffon de tempête"] = "Tempest Griffin",
	["Golem de foudre"] = "Lightning Golem",
	["Oiseau-tonnerre"] = "Thunderbird",
	["Scarabée doré"] = "Golden Beetle",
	["Serpent des sables"] = "Sand Snake",
	["Crabe des dunes"] = "Dune Crab",
	["Lynx du désert"] = "Desert Lynx",
	["Sphinx"] = "Sphinx",
	["Lion des sables"] = "Sand Lion",
	["Phénix du désert"] = "Desert Phoenix",
	["Taupe fossile"] = "Fossil Mole",
	["Tortue antique"] = "Ancient Turtle",
	["Hérisson fossile"] = "Fossil Hedgehog",
	["Crocodile ancien"] = "Ancient Crocodile",
	["Golem fossile"] = "Fossil Golem",
	["Crabe fossile"] = "Fossil Crab",
	["Dragon fossile"] = "Fossil Dragon",
	["Crabe corail"] = "Coral Crab",
	["Grenouille corail"] = "Coral Frog",
	["Pingouin corail"] = "Coral Penguin",
	["Tortue corail"] = "Coral Turtle",
	["Serpent corail"] = "Coral Snake",
	["Dragon corail"] = "Coral Dragon",
	["Hydre corail"] = "Coral Hydra",
	["Lapin cerisier"] = "Cherry Bunny",
	["Kitsune sakura"] = "Sakura Kitsune",
	["Koala sakura"] = "Sakura Koala",
	["Renard sakura"] = "Sakura Fox",
	["Cerf sakura"] = "Sakura Deer",
	["Licorne sakura"] = "Sakura Unicorn",
	["Phénix sakura"] = "Sakura Phoenix",
	["Hamster bonbon"] = "Candy Hamster",
	["Vache fraise"] = "Strawberry Cow",
	["Grenouille gélifiée"] = "Jelly Frog",
	["Cochon caramel"] = "Caramel Pig",
	["Licorne arc-en-ciel"] = "Rainbow Unicorn",
	["Hibou réglisse"] = "Licorice Owl",
	["Dragon sucre d'orge"] = "Candy Cane Dragon",
	["Taupe mécanique"] = "Mecha Mole",
	["Hibou robot"] = "Robot Owl",
	["Crabe mécanique"] = "Mecha Crab",
	["Chat robot"] = "Robot Cat",
	["Golem d'acier"] = "Steel Golem",
	["Lion d'acier"] = "Steel Lion",
	["Dragon mécanique"] = "Mecha Dragon",
	["Lapin spectral"] = "Spectral Bunny",
	["Chat fantôme"] = "Ghost Cat",
	["Chauve-souris spectrale"] = "Spectral Bat",
	["Hibou spectral"] = "Spectral Owl",
	["Loup spectral"] = "Spectral Wolf",
	["Dragon spectral"] = "Spectral Dragon",
	["Faucheur spectral"] = "Spectral Reaper",
	["Golem runique"] = "Rune Golem",
	["Cerf runique"] = "Rune Deer",
	["Hibou runique"] = "Rune Owl",
	["Renard runique"] = "Rune Fox",
	["Gardien runique"] = "Rune Guardian",
	["Lion runique"] = "Rune Lion",
	["Dragon runique"] = "Rune Dragon",
	["Fée lumineuse"] = "Glowing Fairy",
	["Pégase de lumière"] = "Light Pegasus",
	["Hibou de lumière"] = "Light Owl",
	["Lion solaire"] = "Solar Lion",
	["Phénix solaire"] = "Solar Phoenix",
	["Dragon de lumière"] = "Light Dragon",
	["Gardien solaire"] = "Solar Guardian",
	["Grenouille toxique"] = "Toxic Frog",
	["Champignon toxique"] = "Toxic Mushroom",
	["Crabe toxique"] = "Toxic Crab",
	["Serpent venimeux"] = "Venom Snake",
	["Golem toxique"] = "Toxic Golem",
	["Chauve-souris toxique"] = "Toxic Bat",
	["Hydre toxique"] = "Toxic Hydra",
	["Alien gluant"] = "Slimy Alien",
	["Chat plasma"] = "Plasma Cat",
	["Golem de plasma"] = "Plasma Golem",
	["Renard plasma"] = "Plasma Fox",
	["Dragon de plasma"] = "Plasma Dragon",
	["Phénix de plasma"] = "Plasma Phoenix",
	["Esprit plasma"] = "Plasma Spirit",
	["Comète vivante"] = "Living Comet",
	["Chat astronaute"] = "Astronaut Cat",
	["Hibou stellaire"] = "Star Owl",
	["Renard stellaire"] = "Star Fox",
	["Licorne galactique"] = "Galactic Unicorn",
	["Dragon stellaire"] = "Star Dragon",
	["Gardien stellaire"] = "Star Guardian",
	["Ourson galactique"] = "Galactic Bear Cub",
	["Hibou cosmique"] = "Cosmic Owl",
	["Licorne nébuleuse"] = "Nebula Unicorn",
	["Nébuleuse"] = "Nebula",
	["Phénix cosmique"] = "Cosmic Phoenix",
	["Golem astral"] = "Astral Golem",
	["Dragon cosmique"] = "Cosmic Dragon",
	["Ombre du vide"] = "Void Shade",
	["Chauve-souris du vide"] = "Void Bat",
	["Golem du vide"] = "Void Golem",
	["Loup du vide"] = "Void Wolf",
	["Esprit du Néant"] = "Spirit of the Void",
	["Dragon du vide"] = "Void Dragon",
	["Faucheur du vide"] = "Void Reaper",
	["Lion divin"] = "Divine Lion",
	["Licorne divine"] = "Divine Unicorn",
	["Cerf divin"] = "Divine Deer",
	["Dryade divine"] = "Divine Dryad",
	["Phénix divin"] = "Divine Phoenix",
	["Dragon divin"] = "Divine Dragon",
	["Gardien céleste"] = "Celestial Guardian",
	["Golem primordial"] = "Primordial Golem",
	["Hydre primordiale"] = "Primordial Hydra",
	["Phénix primordial"] = "Primordial Phoenix",
	["Titan du chaos"] = "Chaos Titan",
	["Dragon primordial"] = "Primordial Dragon",
	["Licorne du chaos"] = "Chaos Unicorn",
	["Le Néant"] = "The Void",
}

-- Pets dorés : couleur et multiplicateur de puissance
Config.COULEUR_DORE = Color3.fromRGB(255, 196, 45)
Config.BONUS_DORE = 3

-- Tous les pets, par nom (avec chaque taille possible)
Config.PETS_PAR_NOM = {}
for cle, oeuf in Config.OEUFS do
	for _, pet in oeuf.pets do
		pet.forme = pet.forme or Config.formeDe(pet.nom)
		for _, taille in Config.TAILLES do
			local nom = Config.nomAvecTaille(pet.nom, taille)
			Config.PETS_PAR_NOM[nom] = {
				nom = nom, base = pet.nom, rarete = pet.rarete, type = pet.type, poids = pet.poids, oeuf = cle, forme = pet.forme, indice = pet.indice,
				couleur = pet.couleur, taille = taille.echelle, nomTaille = taille.nom, puissance = pet.puissance * taille.bonus,
			}
			-- version dorée (machine dorée) : plus forte et toute brillante
			local nomDore = Config.nomAvecTaille(pet.nom .. " doré", taille)
			Config.PETS_PAR_NOM[nomDore] = {
				nom = nomDore, base = pet.nom, rarete = pet.rarete, type = pet.type, poids = pet.poids, oeuf = cle, forme = pet.forme, indice = pet.indice,
				couleur = Config.COULEUR_DORE, taille = taille.echelle, nomTaille = taille.nom, dore = true,
				puissance = pet.puissance * taille.bonus * Config.BONUS_DORE,
			}
		end
	end
end

-- Vrai si le pet a est meilleur que le pet b (le plus puissant gagne)
function Config.plusRare(a, b)
	if not b then
		return true
	end
	if a.puissance and b.puissance and a.puissance ~= b.puissance then
		return a.puissance > b.puissance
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
-- Plus de système de stock : tous les œufs sont TOUJOURS en vente, autant qu'on veut.
Config.STOCK_ILLIMITE = true
function Config.stockDuCycle(cycle)
	if Config.STOCK_ILLIMITE then
		local stock = {}
		for _, cle in Config.LISTE_OEUFS do
			stock[cle] = math.huge
		end
		return stock
	end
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
	position = Vector3.new(-6000, 600, 0), -- au centre de l'arène (une île dans le ciel, portail ARÈNE sur la place)
	-- forme : golem (frappe le sol, lance des cristaux), araignee (toiles, charges en ligne), slime (sauts, pluie de gelée)
	types = {
		{ nom = "Crystal Golem", couleur = Color3.fromRGB(120, 200, 255), forme = "golem" },
		{ nom = "Amethyst Titan", couleur = Color3.fromRGB(190, 110, 255), forme = "golem" },
		{ nom = "Ruby Colossus", couleur = Color3.fromRGB(255, 70, 90), forme = "golem" },
		{ nom = "Emerald Guardian", couleur = Color3.fromRGB(60, 230, 130), forme = "golem" },
		{ nom = "Spider Queen", couleur = Color3.fromRGB(160, 255, 90), forme = "araignee" },
		{ nom = "Obsidian Spider", couleur = Color3.fromRGB(255, 120, 40), forme = "araignee" },
		{ nom = "Slime King", couleur = Color3.fromRGB(90, 230, 255), forme = "slime" },
		{ nom = "Lava Slime", couleur = Color3.fromRGB(255, 100, 50), forme = "slime" },
		-- boss en vrais modèles 3D (packs insérés dans ServerStorage) : seulement si le modèle est là
		-- modele : un mot du nom du modèle ; hauteur : sa taille en studs ; pv : multiplicateur de vie
		{ nom = "Giant Yeti", couleur = Color3.fromRGB(170, 225, 255), forme = "modele", modele = "yeti", hauteur = 52, pv = 1.6 },
		{ nom = "Lava Golem", couleur = Color3.fromRGB(255, 110, 40), forme = "modele", modele = "golem", hauteur = 40, pv = 1.25 },
	},
}

-- Géodes que le boss peut donner (de la plus commune à la plus rare)
Config.GEODES_BOSS = {}
for i = 1, 12 do
	table.insert(Config.GEODES_BOSS, { cle = Config.LISTE_OEUFS[i], poids = 100 / 1.9 ^ (i - 1) })
end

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
	{ argent = 100 },
	{ geode = "Topaze" },
	{ argent = 3000 },
	{ geode = "Emeraude" },
	{ argent = 15000 },
	{ geode = "Foret" },
	{ argent = 50000, geode = "Volcan" },
}

-- ===== Musique de fond =====
-- Musiques gratuites de la bibliothèque officielle de Roblox (APM / DistroKid), utilisables dans tous les jeux.
-- Si tu mets tes propres sons dont le nom contient « music » ou « musique » dans ServerStorage, ils passent avant.
Config.MUSIQUES = {
	130967646669894, -- Cheerful Pets Background Mood
	134366131863312, -- Adorable Animal Vibes
	1848359482, -- Sandcastles
	9046284856, -- Fun Adventure A
	83429068639499, -- Cozy Acoustic
	93310229093873, -- Green Hill Cubes BGM
	84770156902104, -- Mining Fun BGM
	127582244484162, -- Sunny Mine Day BGM
	87764582879259, -- Pixel Picnic BGM
	95159768281123, -- Craft & Jump BGM
	122467414248333, -- Cute Cartoon Rhythm BGM
	105551676913353, -- Pixel Jumping Fun (Cute Game BGM)
	132682706452650, -- Goofy Pets Soundtrack
	72072925482649, -- Curious Creatures Theme
	75835038991062, -- Lighthearted Pet Mood Music
	90477356227841, -- Wholesome Animal Vibes
	9046273838, -- Frolic Little Pets A
	9046270977, -- Playful Penguins A
	1848296128, -- Whimsical Reverie
	9038657594, -- A Walk in the Park
	1847773889, -- Cheerful Electro A
	1842186397, -- Magical Tale
}

-- ===== Roulette de la place =====
Config.ROULETTE_DELAI = 4 * 3600 -- un tour gratuit toutes les 4 heures
-- argent : multiplié par tes rebirths et bonus ; boost : x2 argent pendant tant de secondes
Config.ROULETTE = {
	{ nom = "2 500 $", argent = 2500, poids = 20, couleur = Color3.fromRGB(255, 70, 80) },
	{ nom = "Basic Egg", geode = "Prairie", poids = 15, couleur = Color3.fromRGB(165, 80, 255) },
	{ nom = "10 000 $", argent = 10000, poids = 15, couleur = Color3.fromRGB(255, 150, 30) },
	{ nom = "Bronze Egg", geode = "Topaze", poids = 12, couleur = Color3.fromRGB(255, 215, 40) },
	{ nom = "x2 money 10 min", boost = 600, poids = 8, couleur = Color3.fromRGB(40, 200, 170) },
	{ nom = "50 000 $", argent = 50000, poids = 9, couleur = Color3.fromRGB(60, 210, 80) },
	{ nom = "Silver Egg", geode = "Emeraude", poids = 8, couleur = Color3.fromRGB(40, 190, 235) },
	{ nom = "x2 money 30 min", boost = 1800, poids = 3, couleur = Color3.fromRGB(255, 100, 190) },
	{ nom = "250K $", argent = 250000, poids = 4, couleur = Color3.fromRGB(70, 110, 255) },
	{ nom = "Gold Egg", geode = "Foret", poids = 4, couleur = Color3.fromRGB(230, 80, 230) },
	{ nom = "Diamond Egg", geode = "Volcan", poids = 2, couleur = Color3.fromRGB(120, 220, 255) },
	{ nom = "JACKPOT", geode = "Cosmique", poids = 0.6, couleur = Color3.fromRGB(255, 200, 40) },
}

-- ===== Rebirth =====
-- On repart de zéro (argent et améliorations de la base), mais on garde ses pets et on gagne
-- un bonus permanent sur tout l'argent gagné. Chaque rebirth coûte plus cher.
-- Bonus d'argent : x1.5 au 1er rebirth, puis x2, x2.5, x3... (+0.5 à chaque fois, pas x2 x2 x2).
-- Le prix monte avec le bonus : il faut toujours remonter sa base avant le suivant.
function Config.prixRebirth(fait)
	return prixRond(1000000 * 3.2 ^ fait)
end
function Config.bonusRebirth(fait)
	return 1 + 0.5 * fait
end

-- Au rebirth, on garde seulement 3 pets : d'abord tes favoris (les plus forts), puis tes meilleurs pets.
Config.PETS_GARDES_REBIRTH = 3
function Config.petsGardesRebirth(joueur)
	local inventaire = joueur:FindFirstChild("Inventaire")
	if not inventaire then
		return {}
	end
	local favoris = {}
	local ok, liste = pcall(function()
		return game:GetService("HttpService"):JSONDecode(joueur:GetAttribute("Favoris") or "[]")
	end)
	if ok and typeof(liste) == "table" then
		for _, nom in liste do
			favoris[nom] = true
		end
	end
	local tous = {}
	for _, compteur in inventaire:GetChildren() do
		local pet = Config.PETS_PAR_NOM[compteur.Name]
		if pet then
			for _ = 1, math.min(compteur.Value, Config.PETS_GARDES_REBIRTH) do
				table.insert(tous, pet)
			end
		end
	end
	table.sort(tous, function(a, b)
		if (favoris[a.nom] or false) ~= (favoris[b.nom] or false) then
			return favoris[a.nom] == true
		end
		return Config.plusRare(a, b)
	end)
	local gardes = {}
	for k = 1, math.min(Config.PETS_GARDES_REBIRTH, #tous) do
		table.insert(gardes, tous[k].nom)
	end
	return gardes
end

-- prix pour débloquer la machine à fusion dans sa base
Config.PRIX_FUSION = 50000

-- Vraie progression : les gros œufs se débloquent avec les rebirths
-- œufs 1 à 8 libres, 9 à 14 : rebirth 1, 15 à 20 : rebirth 2, 21 à 25 : rebirth 4, 26 à 30 : rebirth 6
local PALIERS_REBIRTH = { { 26, 6 }, { 21, 4 }, { 15, 2 }, { 9, 1 } }
function Config.rebirthRequis(cle)
	local oeuf = Config.OEUFS[cle]
	if not oeuf then
		return 0
	end
	for _, palier in PALIERS_REBIRTH do
		if oeuf.numero >= palier[1] then
			return palier[2]
		end
	end
	return 0
end
function Config.rebirthsDe(joueur)
	local stats = joueur:FindFirstChild("leaderstats")
	local r = stats and stats:FindFirstChild("Rebirths")
	return r and r.Value or 0
end
-- ===== Améliorations permanentes (gardées même après un rebirth) =====
-- Ils se paient en POINTS (P, la pièce violette) : on gagne 1 point par minute de jeu (60 par heure).
-- « Plus d'argent » est le plus cher (c'est le plus fort), les gains hors ligne les moins chers.
Config.POINTS_PAR_MINUTE = 1
Config.BONUS = {
	{ cle = "Gain", nom = "More Money", texte = "+10% money per level", prix = 30, facteur = 1.22, max = 25, effet = 0.1 },
	{ cle = "Chance", nom = "Luck", texte = "Rare pets more often", prix = 20, facteur = 1.25, max = 15, effet = 0.06 },
	{ cle = "Taille", nom = "Big Pets", texte = "Big sizes more often", prix = 25, facteur = 1.3, max = 12, effet = 0.12 },
	{ cle = "Trouvailles", nom = "Nose for Treasure", texte = "Your pets find more relics", prix = 15, facteur = 1.25, max = 15, effet = 0.15 },
	{ cle = "HorsLigne", nom = "Offline Earnings", texte = "+1 h of earnings while you're away (2 h base)", prix = 8, facteur = 1.5, max = 6, effet = 3600 },
}
Config.BONUS_PAR_CLE = {}
for _, b in Config.BONUS do
	Config.BONUS_PAR_CLE[b.cle] = b
end
function Config.prixBonus(cle, niveau)
	local b = Config.BONUS_PAR_CLE[cle]
	if not b or niveau >= b.max then
		return nil
	end
	local prix = b.prix * b.facteur ^ niveau
	local puissance = 10 ^ math.max(0, math.floor(math.log10(prix)) - 1)
	return math.floor(prix / puissance + 0.5) * puissance
end
-- niveau d'un bonus pour un joueur
function Config.niveauBonus(joueur, cle)
	local dossier = joueur and joueur:FindFirstChild("Ameliorations")
	local v = dossier and dossier:FindFirstChild(cle)
	return v and v.Value or 0
end
function Config.effetBonus(joueur, cle)
	return Config.niveauBonus(joueur, cle) * Config.BONUS_PAR_CLE[cle].effet
end

-- multiplicateur d'argent d'un joueur (rebirths et bonus « Plus d'argent »)
function Config.multiplicateur(joueur)
	local stats = joueur and joueur:FindFirstChild("leaderstats")
	local rebirths = stats and stats:FindFirstChild("Rebirths")
	local boost = (joueur and (joueur:GetAttribute("BoostArgent") or 0) > workspace:GetServerTimeNow()) and 2 or 1
	local pass = (joueur and joueur:GetAttribute("PassArgent")) and 2 or 1
	local evenement = Config.evenementActuel and Config.evenementActuel()
	local bonusEvenement = evenement and evenement.argent or 1
	return Config.bonusRebirth(rebirths and rebirths.Value or 0) * (1 + Config.effetBonus(joueur, "Gain")) * boost * pass * bonusEvenement
end

-- ===== Place dans le sac =====
Config.CAPACITE_SAC = 300 -- nombre de pets max (le pass « Grand sac » la monte à 2000)
Config.CAPACITE_SAC_PASS = 2000
function Config.capaciteSac(joueur)
	if joueur and joueur:GetAttribute("SacInfini") then
		return math.huge -- (admin : sac infini pour tester)
	end
	return (joueur and joueur:GetAttribute("PassSac")) and Config.CAPACITE_SAC_PASS or Config.CAPACITE_SAC
end
function Config.nombrePets(joueur)
	local total = 0
	local inventaire = joueur and joueur:FindFirstChild("Inventaire")
	for _, c in inventaire and inventaire:GetChildren() or {} do
		total += c.Value
	end
	return total
end

-- Enlève les pets tenus en main qu'on ne possède plus (après une fusion, la machine dorée ou une suppression)
function Config.retirerPetsEnTrop(joueur, nom)
	local inventaire = joueur:FindFirstChild("Inventaire")
	local compteur = inventaire and inventaire:FindFirstChild(nom)
	local reste = compteur and compteur.Value or 0
	local tenus = 0
	for _, conteneur in { joueur:FindFirstChild("Backpack"), joueur.Character } do
		if conteneur then
			for _, outil in conteneur:GetChildren() do
				if outil:IsA("Tool") and outil:GetAttribute("Pet") == nom then
					tenus += 1
					if tenus > reste then
						outil:Destroy()
					end
				end
			end
		end
	end
end

-- ===== Revenu passif (fouille, enclos, reliques) =====
-- Chaque gain passif est compté ici : ça sert à afficher l'argent par seconde et à calculer les gains hors ligne.
function Config.compterRevenu(joueur, montant)
	joueur:SetAttribute("RevenuCumul", (joueur:GetAttribute("RevenuCumul") or 0) + montant)
end
Config.HORS_LIGNE_BASE = 2 * 3600 -- 2 heures de base, jusqu'à 8 heures avec le bonus « Gains hors ligne »
-- durée maximale comptée pendant l'absence ; avec le pass Robux « Hors ligne illimité », pas de limite
function Config.limiteHorsLigne(joueur, passIllimite)
	if passIllimite then
		return math.huge
	end
	return Config.HORS_LIGNE_BASE + Config.effetBonus(joueur, "HorsLigne")
end
Config.HORS_LIGNE_TAUX = 0.5 -- hors ligne, on gagne la moitié de son argent par seconde

-- ===== Robux =====
-- IMPORTANT : remplace les 0 par les numéros (ID) de tes pass et produits créés sur le Creator Hub.
-- Tant qu'un ID vaut 0, le bouton affiche « Bientôt » et rien ne se passe.
Config.PASS = {
	{ cle = "PassArgent", id = 0, nom = "Money x2", texte = "All money earned is doubled, forever", robux = 299 },
	{ cle = "PassChance", id = 0, nom = "Luck+", texte = "Rare pets much more often in every egg", robux = 249 },
	{ cle = "PassSac", id = 0, nom = "Big Bag", texte = "Room for 2000 pets instead of 300", robux = 2999 },
	{ cle = "PassHorsLigne", id = 0, nom = "Unlimited Offline", texte = "Your earnings keep going with no limit while you're away", robux = 149 },
	{ cle = "PassAutoCash", id = 0, nom = "Money Magnet", texte = "Your money goes straight into your pocket, skipping the machine", robux = 199 },
	{ cle = "PassTriple", id = 0, nom = "Triple Egg", texte = "Open 3 eggs at once when you have 3", robux = 399 },
}
Config.PRODUITS = {
	{ cle = "Boost30", id = 0, nom = "Money x2 (30 min)", texte = "Double your money for 30 minutes", robux = 20 },
	{ cle = "Roue", id = 0, nom = "Wheel Spin", texte = "Another wheel spin right now, no waiting", robux = 10 },
	{ cle = "Argent", id = 0, nom = "Bag of Money", texte = "10 minutes of earnings at once", robux = 79 },
}

-- ===== Machine à fusion =====
-- 5 pets pareils (même pet, même taille) donnent ce pet une taille au-dessus.
Config.FUSION_NOMBRE = 5
function Config.tailleSuivante(nomPet)
	local infos = Config.PETS_PAR_NOM[nomPet]
	if not infos then
		return nil
	end
	for i, t in Config.TAILLES do
		if t.nom == infos.nomTaille then
			local suivante = Config.TAILLES[i + 1]
			return suivante and Config.nomAvecTaille(infos.dore and (infos.base .. " doré") or infos.base, suivante) or nil
		end
	end
	return nil
end

-- ===== Machine dorée =====
-- On met de 1 à 5 exemplaires du même pet : plus il y en a, plus la chance d'obtenir sa version dorée est grande.
-- Tous les exemplaires mis sont utilisés, réussite ou pas.
Config.CHANCES_DORE = { 0.2, 0.4, 0.6, 0.8, 1 }
function Config.versionDoree(nomPet)
	local infos = Config.PETS_PAR_NOM[nomPet]
	if not infos or infos.dore then
		return nil
	end
	for _, t in Config.TAILLES do
		if t.nom == infos.nomTaille then
			return Config.nomAvecTaille(infos.base .. " doré", t)
		end
	end
	return nil
end

-- ===== Reliques (objets déterrés par les pets) =====
-- En fouillant, un pet déterre parfois une relique : son type, sa rareté, son poids et sa taille sont tirés au hasard.
-- Posée sur un présentoir de ta base, elle rapporte de l'argent chaque seconde.
-- Les pets rares ont plus de chance (luck) de trouver de belles reliques, et tes meilleurs pets augmentent ce qu'elles rapportent.
-- 155 objets, chacun avec sa rareté (r : 1 = Commun ... 9 = Secret), sa forme 3D, sa couleur et son poids de base en kilos.
-- Le poids réel est tiré au hasard autour du poids de base : plus il est lourd, plus c'est rare et plus ça rapporte.
Config.RELIQUES = {
	{ nom = "Caillou rond", forme = "pierre", couleur = Color3.fromRGB(150, 150, 150), r = 1, kilos = 0.4 },
	{ nom = "Galet lisse", forme = "pierre", couleur = Color3.fromRGB(180, 175, 165), r = 1, kilos = 0.5 },
	{ nom = "Silex taillé", forme = "pierre", couleur = Color3.fromRGB(90, 90, 100), r = 1, kilos = 0.6 },
	{ nom = "Morceau de charbon", forme = "pierre", couleur = Color3.fromRGB(50, 50, 55), r = 1, kilos = 0.5 },
	{ nom = "Brique cassée", forme = "pierre", couleur = Color3.fromRGB(180, 90, 60), r = 1, kilos = 2.5 },
	{ nom = "Vieux bouton", forme = "piece", couleur = Color3.fromRGB(120, 80, 50), r = 1, kilos = 0.01 },
	{ nom = "Pièce de cuivre", forme = "piece", couleur = Color3.fromRGB(200, 120, 70), r = 1, kilos = 0.008 },
	{ nom = "Jeton de bois", forme = "piece", couleur = Color3.fromRGB(170, 120, 70), r = 1, kilos = 0.005 },
	{ nom = "Clou rouillé", forme = "epee", couleur = Color3.fromRGB(140, 90, 60), r = 1, kilos = 0.01 },
	{ nom = "Vieille clé", forme = "cle", couleur = Color3.fromRGB(130, 120, 110), r = 1, kilos = 0.05 },
	{ nom = "Clé de cave", forme = "cle", couleur = Color3.fromRGB(100, 90, 80), r = 1, kilos = 0.08 },
	{ nom = "Fer à cheval", forme = "ferACheval", couleur = Color3.fromRGB(120, 120, 130), r = 1, kilos = 0.5 },
	{ nom = "Bague en fer", forme = "anneau", couleur = Color3.fromRGB(150, 150, 160), r = 1, kilos = 0.01 },
	{ nom = "Anneau de bois", forme = "anneau", couleur = Color3.fromRGB(160, 110, 60), r = 1, kilos = 0.01 },
	{ nom = "Os de poulet", forme = "os", couleur = Color3.fromRGB(235, 225, 200), r = 1, kilos = 0.03 },
	{ nom = "Arête de poisson", forme = "os", couleur = Color3.fromRGB(220, 220, 210), r = 1, kilos = 0.005 },
	{ nom = "Os de chien", forme = "os", couleur = Color3.fromRGB(240, 230, 205), r = 1, kilos = 0.3 },
	{ nom = "Crâne de souris", forme = "crane", couleur = Color3.fromRGB(235, 225, 200), r = 1, kilos = 0.005 },
	{ nom = "Crâne de lapin", forme = "crane", couleur = Color3.fromRGB(230, 220, 195), r = 1, kilos = 0.03 },
	{ nom = "Coquillage", forme = "bouteille", couleur = Color3.fromRGB(240, 200, 180), r = 1, kilos = 0.05 },
	{ nom = "Bouteille vide", forme = "bouteille", couleur = Color3.fromRGB(120, 190, 130), r = 1, kilos = 0.4 },
	{ nom = "Bouteille brune", forme = "bouteille", couleur = Color3.fromRGB(130, 80, 40), r = 1, kilos = 0.4 },
	{ nom = "Fiole de boue", forme = "fiole", couleur = Color3.fromRGB(120, 90, 60), r = 1, kilos = 0.15 },
	{ nom = "Fiole d'eau sale", forme = "fiole", couleur = Color3.fromRGB(140, 160, 120), r = 1, kilos = 0.15 },
	{ nom = "Tasse ébréchée", forme = "vase", couleur = Color3.fromRGB(230, 230, 240), r = 1, kilos = 0.3 },
	{ nom = "Petit pot fêlé", forme = "vase", couleur = Color3.fromRGB(190, 120, 80), r = 1, kilos = 0.6 },
	{ nom = "Pot de fleurs", forme = "vase", couleur = Color3.fromRGB(200, 100, 60), r = 1, kilos = 1.5 },
	{ nom = "Vieux livre mouillé", forme = "livre", couleur = Color3.fromRGB(110, 80, 60), r = 1, kilos = 0.6 },
	{ nom = "Carnet déchiré", forme = "livre", couleur = Color3.fromRGB(180, 160, 120), r = 1, kilos = 0.1 },
	{ nom = "Lanterne cassée", forme = "lanterne", couleur = Color3.fromRGB(90, 90, 90), r = 1, kilos = 1 },
	{ nom = "Bougie fondue", forme = "lanterne", couleur = Color3.fromRGB(240, 230, 200), r = 1, kilos = 0.1 },
	{ nom = "Petit coffret", forme = "coffre", couleur = Color3.fromRGB(130, 90, 50), r = 1, kilos = 1.5 },
	{ nom = "Caisse pourrie", forme = "coffre", couleur = Color3.fromRGB(110, 80, 50), r = 1, kilos = 6 },
	{ nom = "Figurine en bois", forme = "statuette", couleur = Color3.fromRGB(170, 120, 70), r = 1, kilos = 0.2 },
	{ nom = "Petit nain de jardin", forme = "statuette", couleur = Color3.fromRGB(220, 70, 70), r = 1, kilos = 2 },
	{ nom = "Masque en carton", forme = "masque", couleur = Color3.fromRGB(200, 180, 140), r = 1, kilos = 0.05 },
	{ nom = "Œuf de caille fossile", forme = "oeufdino", couleur = Color3.fromRGB(220, 210, 180), r = 1, kilos = 0.02 },
	{ nom = "Cristal de sel", forme = "cristal", couleur = Color3.fromRGB(240, 240, 245), r = 1, kilos = 0.05 },
	{ nom = "Petite géode", forme = "cristal", couleur = Color3.fromRGB(160, 140, 200), r = 1, kilos = 0.5 },
	{ nom = "Couvercle de casserole", forme = "piece", couleur = Color3.fromRGB(170, 170, 180), r = 1, kilos = 0.4 },
	{ nom = "Pierre de lune", forme = "pierre", couleur = Color3.fromRGB(200, 210, 240), r = 2, kilos = 0.2 },
	{ nom = "Quartz rose", forme = "cristal", couleur = Color3.fromRGB(255, 170, 200), r = 2, kilos = 0.3 },
	{ nom = "Améthyste brute", forme = "cristal", couleur = Color3.fromRGB(170, 110, 230), r = 2, kilos = 0.5 },
	{ nom = "Jade poli", forme = "pierre", couleur = Color3.fromRGB(90, 190, 120), r = 2, kilos = 0.4 },
	{ nom = "Ambre ancien", forme = "pierre", couleur = Color3.fromRGB(240, 160, 40), r = 2, kilos = 0.05 },
	{ nom = "Pièce d'argent", forme = "piece", couleur = Color3.fromRGB(220, 225, 235), r = 2, kilos = 0.01 },
	{ nom = "Médaille de bronze", forme = "piece", couleur = Color3.fromRGB(200, 130, 60), r = 2, kilos = 0.03 },
	{ nom = "Pièce romaine", forme = "piece", couleur = Color3.fromRGB(210, 170, 90), r = 2, kilos = 0.008 },
	{ nom = "Bague d'argent", forme = "anneau", couleur = Color3.fromRGB(220, 220, 235), r = 2, kilos = 0.01 },
	{ nom = "Bracelet tressé", forme = "anneau", couleur = Color3.fromRGB(180, 120, 60), r = 2, kilos = 0.02 },
	{ nom = "Clé en laiton", forme = "cle", couleur = Color3.fromRGB(220, 180, 80), r = 2, kilos = 0.05 },
	{ nom = "Clé de château", forme = "cle", couleur = Color3.fromRGB(90, 90, 100), r = 2, kilos = 0.3 },
	{ nom = "Dague rouillée", forme = "epee", couleur = Color3.fromRGB(150, 110, 80), r = 2, kilos = 0.4 },
	{ nom = "Pointe de flèche", forme = "epee", couleur = Color3.fromRGB(120, 110, 100), r = 2, kilos = 0.02 },
	{ nom = "Dent de requin", forme = "os", couleur = Color3.fromRGB(245, 240, 225), r = 2, kilos = 0.01 },
	{ nom = "Griffe d'ours", forme = "os", couleur = Color3.fromRGB(230, 215, 190), r = 2, kilos = 0.03 },
	{ nom = "Crâne de renard", forme = "crane", couleur = Color3.fromRGB(235, 225, 200), r = 2, kilos = 0.2 },
	{ nom = "Crâne de loup", forme = "crane", couleur = Color3.fromRGB(230, 220, 200), r = 2, kilos = 0.6 },
	{ nom = "Vase bleu", forme = "vase", couleur = Color3.fromRGB(70, 120, 220), r = 2, kilos = 1.2 },
	{ nom = "Amphore", forme = "vase", couleur = Color3.fromRGB(200, 110, 60), r = 2, kilos = 10 },
	{ nom = "Jarre à miel", forme = "vase", couleur = Color3.fromRGB(240, 180, 60), r = 2, kilos = 3 },
	{ nom = "Fiole verte", forme = "fiole", couleur = Color3.fromRGB(90, 220, 110), r = 2, kilos = 0.15 },
	{ nom = "Potion bleue", forme = "fiole", couleur = Color3.fromRGB(80, 150, 255), r = 2, kilos = 0.15 },
	{ nom = "Grimoire usé", forme = "livre", couleur = Color3.fromRGB(90, 50, 110), r = 2, kilos = 1.5 },
	{ nom = "Carte au trésor", forme = "livre", couleur = Color3.fromRGB(230, 210, 160), r = 2, kilos = 0.01 },
	{ nom = "Lanterne de mineur", forme = "lanterne", couleur = Color3.fromRGB(200, 150, 60), r = 2, kilos = 1.5 },
	{ nom = "Lampe à huile", forme = "lanterne", couleur = Color3.fromRGB(200, 170, 90), r = 2, kilos = 0.8 },
	{ nom = "Coffre de marin", forme = "coffre", couleur = Color3.fromRGB(120, 80, 50), r = 2, kilos = 25 },
	{ nom = "Boîte à musique", forme = "coffre", couleur = Color3.fromRGB(200, 140, 180), r = 2, kilos = 0.8 },
	{ nom = "Statuette de chat", forme = "statuette", couleur = Color3.fromRGB(60, 60, 70), r = 2, kilos = 0.5 },
	{ nom = "Idole de pierre", forme = "statuette", couleur = Color3.fromRGB(140, 140, 130), r = 2, kilos = 5 },
	{ nom = "Masque de fête", forme = "masque", couleur = Color3.fromRGB(240, 90, 150), r = 2, kilos = 0.05 },
	{ nom = "Masque de bois", forme = "masque", couleur = Color3.fromRGB(160, 110, 60), r = 2, kilos = 0.5 },
	{ nom = "Bouteille de pirate", forme = "bouteille", couleur = Color3.fromRGB(90, 140, 90), r = 2, kilos = 0.6 },
	{ nom = "Message ancien", forme = "bouteille", couleur = Color3.fromRGB(110, 200, 160), r = 2, kilos = 0.5 },
	{ nom = "Œuf de lézard fossile", forme = "oeufdino", couleur = Color3.fromRGB(190, 200, 150), r = 2, kilos = 0.03 },
	{ nom = "Petit trophée", forme = "trophee", couleur = Color3.fromRGB(210, 170, 90), r = 2, kilos = 0.5 },
	{ nom = "Météorite naine", forme = "meteorite", couleur = Color3.fromRGB(90, 80, 100), r = 2, kilos = 1.5 },
	{ nom = "Couronne de fleurs", forme = "couronne", couleur = Color3.fromRGB(255, 150, 190), r = 2, kilos = 0.1 },
	{ nom = "Corne de bélier", forme = "os", couleur = Color3.fromRGB(200, 180, 150), r = 2, kilos = 3 },
	{ nom = "Saphir brut", forme = "cristal", couleur = Color3.fromRGB(60, 110, 255), r = 3, kilos = 0.05 },
	{ nom = "Rubis brut", forme = "cristal", couleur = Color3.fromRGB(240, 40, 70), r = 3, kilos = 0.05 },
	{ nom = "Émeraude brute", forme = "cristal", couleur = Color3.fromRGB(40, 210, 110), r = 3, kilos = 0.05 },
	{ nom = "Topaze dorée", forme = "cristal", couleur = Color3.fromRGB(255, 190, 60), r = 3, kilos = 0.05 },
	{ nom = "Pièce d'or", forme = "piece", couleur = Color3.fromRGB(255, 205, 60), r = 3, kilos = 0.007 },
	{ nom = "Doublon espagnol", forme = "piece", couleur = Color3.fromRGB(245, 190, 50), r = 3, kilos = 0.007 },
	{ nom = "Bague d'or", forme = "anneau", couleur = Color3.fromRGB(255, 200, 60), r = 3, kilos = 0.01 },
	{ nom = "Collier de perles", forme = "anneau", couleur = Color3.fromRGB(245, 240, 250), r = 3, kilos = 0.05 },
	{ nom = "Clé dorée", forme = "cle", couleur = Color3.fromRGB(255, 200, 60), r = 3, kilos = 0.06 },
	{ nom = "Épée de chevalier", forme = "epee", couleur = Color3.fromRGB(200, 205, 215), r = 3, kilos = 1.5 },
	{ nom = "Sabre de pirate", forme = "epee", couleur = Color3.fromRGB(210, 210, 220), r = 3, kilos = 1.2 },
	{ nom = "Crâne de tigre", forme = "crane", couleur = Color3.fromRGB(240, 230, 205), r = 3, kilos = 1.5 },
	{ nom = "Crâne de crocodile", forme = "crane", couleur = Color3.fromRGB(200, 200, 170), r = 3, kilos = 5 },
	{ nom = "Défense de mammouth", forme = "os", couleur = Color3.fromRGB(245, 235, 210), r = 3, kilos = 50 },
	{ nom = "Vase de porcelaine", forme = "vase", couleur = Color3.fromRGB(240, 245, 255), r = 3, kilos = 1.5 },
	{ nom = "Urne royale", forme = "vase", couleur = Color3.fromRGB(150, 60, 160), r = 3, kilos = 6 },
	{ nom = "Élixir rouge", forme = "fiole", couleur = Color3.fromRGB(240, 50, 60), r = 3, kilos = 0.15 },
	{ nom = "Potion violette", forme = "fiole", couleur = Color3.fromRGB(170, 80, 255), r = 3, kilos = 0.15 },
	{ nom = "Grimoire de feu", forme = "livre", couleur = Color3.fromRGB(220, 70, 40), r = 3, kilos = 2 },
	{ nom = "Livre des étoiles", forme = "livre", couleur = Color3.fromRGB(60, 60, 140), r = 3, kilos = 2 },
	{ nom = "Lanterne chinoise", forme = "lanterne", couleur = Color3.fromRGB(240, 60, 50), r = 3, kilos = 0.3 },
	{ nom = "Coffre de pirate", forme = "coffre", couleur = Color3.fromRGB(140, 90, 40), r = 3, kilos = 30 },
	{ nom = "Statuette de jade", forme = "statuette", couleur = Color3.fromRGB(80, 200, 130), r = 3, kilos = 2 },
	{ nom = "Totem ancien", forme = "statuette", couleur = Color3.fromRGB(170, 120, 70), r = 3, kilos = 40 },
	{ nom = "Masque de samouraï", forme = "masque", couleur = Color3.fromRGB(190, 40, 40), r = 3, kilos = 1 },
	{ nom = "Masque vénitien", forme = "masque", couleur = Color3.fromRGB(255, 215, 90), r = 3, kilos = 0.2 },
	{ nom = "Trophée d'argent", forme = "trophee", couleur = Color3.fromRGB(220, 225, 235), r = 3, kilos = 2 },
	{ nom = "Météorite de fer", forme = "meteorite", couleur = Color3.fromRGB(110, 100, 110), r = 3, kilos = 10 },
	{ nom = "Œuf de raptor", forme = "oeufdino", couleur = Color3.fromRGB(170, 210, 120), r = 3, kilos = 1.5 },
	{ nom = "Couronne de baron", forme = "couronne", couleur = Color3.fromRGB(210, 170, 80), r = 3, kilos = 1.2 },
	{ nom = "Diamant brut", forme = "cristal", couleur = Color3.fromRGB(170, 240, 255), r = 4, kilos = 0.01 },
	{ nom = "Opale de feu", forme = "cristal", couleur = Color3.fromRGB(255, 120, 60), r = 4, kilos = 0.03 },
	{ nom = "Cristal de glace", forme = "cristal", couleur = Color3.fromRGB(170, 230, 255), r = 4, kilos = 3 },
	{ nom = "Pièce de platine", forme = "piece", couleur = Color3.fromRGB(230, 235, 245), r = 4, kilos = 0.01 },
	{ nom = "Anneau de sorcier", forme = "anneau", couleur = Color3.fromRGB(140, 80, 230), r = 4, kilos = 0.01 },
	{ nom = "Clé des abysses", forme = "cle", couleur = Color3.fromRGB(40, 80, 160), r = 4, kilos = 0.2 },
	{ nom = "Épée runique", forme = "epee", couleur = Color3.fromRGB(110, 170, 255), r = 4, kilos = 2 },
	{ nom = "Hache de viking", forme = "epee", couleur = Color3.fromRGB(170, 170, 180), r = 4, kilos = 2.5 },
	{ nom = "Crâne de troll", forme = "crane", couleur = Color3.fromRGB(130, 160, 110), r = 4, kilos = 15 },
	{ nom = "Côte de baleine", forme = "os", couleur = Color3.fromRGB(240, 235, 220), r = 4, kilos = 60 },
	{ nom = "Vase des pharaons", forme = "vase", couleur = Color3.fromRGB(255, 200, 70), r = 4, kilos = 8 },
	{ nom = "Élixir de vie", forme = "fiole", couleur = Color3.fromRGB(120, 255, 160), r = 4, kilos = 0.15 },
	{ nom = "Grimoire interdit", forme = "livre", couleur = Color3.fromRGB(60, 20, 80), r = 4, kilos = 3 },
	{ nom = "Lanterne fantôme", forme = "lanterne", couleur = Color3.fromRGB(150, 255, 220), r = 4, kilos = 0.5 },
	{ nom = "Coffre royal", forme = "coffre", couleur = Color3.fromRGB(170, 40, 60), r = 4, kilos = 40 },
	{ nom = "Statue de pharaon", forme = "statuette", couleur = Color3.fromRGB(240, 190, 60), r = 4, kilos = 80 },
	{ nom = "Masque de jaguar", forme = "masque", couleur = Color3.fromRGB(240, 170, 40), r = 4, kilos = 1 },
	{ nom = "Trophée d'or", forme = "trophee", couleur = Color3.fromRGB(255, 205, 60), r = 4, kilos = 3 },
	{ nom = "Météorite brillante", forme = "meteorite", couleur = Color3.fromRGB(80, 70, 120), r = 4, kilos = 20 },
	{ nom = "Œuf de tricératops", forme = "oeufdino", couleur = Color3.fromRGB(200, 170, 110), r = 4, kilos = 8 },
	{ nom = "Cœur de volcan", forme = "meteorite", couleur = Color3.fromRGB(255, 90, 30), r = 5, kilos = 200 },
	{ nom = "Larme de sirène", forme = "cristal", couleur = Color3.fromRGB(110, 220, 255), r = 5, kilos = 0.005 },
	{ nom = "Épée du roi", forme = "epee", couleur = Color3.fromRGB(255, 215, 80), r = 5, kilos = 2.5 },
	{ nom = "Couronne du roi perdu", forme = "couronne", couleur = Color3.fromRGB(255, 205, 60), r = 5, kilos = 2 },
	{ nom = "Crâne de dragon", forme = "crane", couleur = Color3.fromRGB(210, 190, 160), r = 5, kilos = 300 },
	{ nom = "Œuf de T-Rex", forme = "oeufdino", couleur = Color3.fromRGB(180, 140, 90), r = 5, kilos = 10 },
	{ nom = "Grimoire de Merlin", forme = "livre", couleur = Color3.fromRGB(90, 60, 200), r = 5, kilos = 5 },
	{ nom = "Coffre d'Atlantide", forme = "coffre", couleur = Color3.fromRGB(60, 180, 200), r = 5, kilos = 60 },
	{ nom = "Masque doré du pharaon", forme = "masque", couleur = Color3.fromRGB(255, 200, 60), r = 5, kilos = 10 },
	{ nom = "Lampe du génie", forme = "lanterne", couleur = Color3.fromRGB(255, 190, 60), r = 5, kilos = 1 },
	{ nom = "Trident des mers", forme = "epee", couleur = Color3.fromRGB(90, 200, 230), r = 6, kilos = 8 },
	{ nom = "Couronne des océans", forme = "couronne", couleur = Color3.fromRGB(70, 190, 230), r = 6, kilos = 3 },
	{ nom = "Œuf de phénix", forme = "oeufdino", couleur = Color3.fromRGB(255, 120, 50), r = 6, kilos = 5 },
	{ nom = "Plume de griffon dorée", forme = "os", couleur = Color3.fromRGB(255, 210, 90), r = 6, kilos = 0.02 },
	{ nom = "Cristal du temps", forme = "cristal", couleur = Color3.fromRGB(200, 150, 255), r = 6, kilos = 5 },
	{ nom = "Statue du kraken", forme = "statuette", couleur = Color3.fromRGB(90, 60, 140), r = 6, kilos = 800 },
	{ nom = "Sceptre des dieux", forme = "epee", couleur = Color3.fromRGB(255, 240, 180), r = 7, kilos = 4 },
	{ nom = "Calice divin", forme = "trophee", couleur = Color3.fromRGB(255, 230, 140), r = 7, kilos = 2 },
	{ nom = "Étoile tombée", forme = "meteorite", couleur = Color3.fromRGB(255, 245, 170), r = 7, kilos = 500 },
	{ nom = "Ailes d'ange", forme = "os", couleur = Color3.fromRGB(250, 250, 255), r = 7, kilos = 15 },
	{ nom = "Fragment de galaxie", forme = "cristal", couleur = Color3.fromRGB(150, 110, 255), r = 8, kilos = 100 },
	{ nom = "Couronne céleste", forme = "couronne", couleur = Color3.fromRGB(170, 230, 255), r = 8, kilos = 4 },
	{ nom = "Lune miniature", forme = "meteorite", couleur = Color3.fromRGB(210, 215, 230), r = 8, kilos = 5000 },
	{ nom = "Œuf de l'univers", forme = "oeufdino", couleur = Color3.fromRGB(30, 20, 60), r = 9, kilos = 10000 },
	{ nom = "Cœur du jeu", forme = "cristal", couleur = Color3.fromRGB(255, 80, 200), r = 9, kilos = 1 },
	{ nom = "Couronne cosmique", forme = "couronne", couleur = Color3.fromRGB(140, 90, 255), r = 10, kilos = 6 },
	{ nom = "Étoile tombée", forme = "meteorite", couleur = Color3.fromRGB(255, 230, 140), r = 10, kilos = 800 },
	{ nom = "Cristal du néant", forme = "cristal", couleur = Color3.fromRGB(60, 30, 120), r = 10, kilos = 40 },
	{ nom = "Œuf de l'infini", forme = "oeufdino", couleur = Color3.fromRGB(255, 90, 150), r = 11, kilos = 2000 },
	{ nom = "Clé de l'infini", forme = "cle", couleur = Color3.fromRGB(255, 200, 240), r = 11, kilos = 3 },
	-- (toujours ajouter les nouveaux objets à la fin : les sauvegardes gardent leur numéro)
	{ nom = "Bague de diamant", forme = "anneau", couleur = Color3.fromRGB(200, 240, 255), r = 5, kilos = 0.01 },
	{ nom = "Pelure de banane", forme = "os", couleur = Color3.fromRGB(250, 220, 80), r = 1, kilos = 0.03 },
	{ nom = "Sauce piquante", forme = "bouteille", couleur = Color3.fromRGB(200, 40, 30), r = 2, kilos = 0.15 },
}
Config.RELIQUES_PAR_RARETE = {}
for i, objet in Config.RELIQUES do
	Config.RELIQUES_PAR_RARETE[objet.r] = Config.RELIQUES_PAR_RARETE[objet.r] or {}
	table.insert(Config.RELIQUES_PAR_RARETE[objet.r], i)
end
-- rareté des objets : « un » = 1 chance sur combien (sans bonus), et l'argent par seconde de base
Config.RARETES_RELIQUES = {
	{ rarete = "Commun", poids = 55, un = 2, gain = 3 },
	{ rarete = "Peu commun", poids = 25, un = 5, gain = 10 },
	{ rarete = "Rare", poids = 12, un = 20, gain = 35 },
	{ rarete = "Épique", poids = 5, un = 100, gain = 120 },
	{ rarete = "Légendaire", poids = 2, un = 1000, gain = 500 },
	{ rarete = "Mythique", poids = 0.7, un = 25000, gain = 2500 },
	{ rarete = "Divin", poids = 0.2, un = 1e6, gain = 15000 },
	{ rarete = "Céleste", poids = 0.05, un = 5e7, gain = 100000 },
	{ rarete = "Secret", poids = 0.01, un = 1e9, gain = 1000000 },
	{ rarete = "Cosmique", poids = 0.001, un = 1e11, gain = 2.5e7 },
	{ rarete = "Infini", poids = 0.0001, un = 1e12, gain = 1e9 },
}

-- ===== Machine à pierres =====
-- Les pets de l'enclos remplissent la machine. Plus la barre est pleine, meilleure est la pierre qu'on récupère :
-- seuil = remplissage à atteindre, chance = multiplicateur de chance quand on l'ouvre.
-- 15 niveaux : de la boule d'argile au minerai le plus rare (les modèles viennent du pack « Géode », dans l'ordre).
Config.NIVEAUX_PIERRES = {
	{ nom = "Dirt", seuil = 10, chance = 1, couleur = Color3.fromRGB(120, 84, 54) }, -- (brun : l'ancien beige tirait sur le rose)
	{ nom = "Pebble", seuil = 30, chance = 2, couleur = Color3.fromRGB(150, 145, 140) },
	{ nom = "Flint", seuil = 80, chance = 4, couleur = Color3.fromRGB(110, 110, 120) },
	{ nom = "Coal", seuil = 200, chance = 8, couleur = Color3.fromRGB(60, 58, 64) },
	{ nom = "Copper", seuil = 500, chance = 15, couleur = Color3.fromRGB(215, 120, 70) },
	{ nom = "Iron", seuil = 1200, chance = 30, couleur = Color3.fromRGB(140, 136, 140) }, -- (gris fer plus foncé : le gris clair éblouissait)
	{ nom = "Quartz", seuil = 3000, chance = 60, couleur = Color3.fromRGB(240, 220, 235) },
	{ nom = "Silver", seuil = 7000, chance = 120, couleur = Color3.fromRGB(205, 215, 230) },
	{ nom = "Gold", seuil = 16000, chance = 250, couleur = Color3.fromRGB(255, 205, 60) },
	{ nom = "Amethyst", seuil = 35000, chance = 500, couleur = Color3.fromRGB(170, 100, 235) },
	{ nom = "Sapphire", seuil = 75000, chance = 1000, couleur = Color3.fromRGB(70, 120, 255) },
	{ nom = "Emerald", seuil = 160000, chance = 2000, couleur = Color3.fromRGB(60, 220, 120) },
	{ nom = "Ruby", seuil = 350000, chance = 4000, couleur = Color3.fromRGB(240, 50, 80) },
	{ nom = "Diamond", seuil = 750000, chance = 8000, couleur = Color3.fromRGB(150, 240, 255) },
	{ nom = "Meteorite", seuil = 1600000, chance = 15000, couleur = Color3.fromRGB(255, 110, 40) },
}
-- Pierres spéciales : parfois, en récupérant la pierre de la machine, on tombe sur une pierre spéciale
-- (modèles de tes packs : Gemstone, magnétite brute, pierre radioactive, Ninja Dead Gemstone).
-- Elle garde le niveau de la machine mais sa chance est multipliée (bonus) : les objets rares sortent bien plus souvent.
Config.PIERRES_SPECIALES = {
	{ cle = "gemstone", nom = "Gemstone", mots = { "gemstone" }, sauf = "ninja", chance = 0.06, bonus = 3, couleur = Color3.fromRGB(120, 230, 255) },
	{ cle = "magnetite", nom = "Raw Magnetite", mots = { "magnetite", "magnétite" }, chance = 0.025, bonus = 6, couleur = Color3.fromRGB(90, 90, 120) },
	{ cle = "radioactive", nom = "Radioactive Stone", mots = { "radioactive", "radioactif", "uranium" }, chance = 0.01, bonus = 15, couleur = Color3.fromRGB(120, 255, 80) },
	{ cle = "ninja", nom = "Ninja Dead Gemstone", mots = { "ninja" }, chance = 0.003, bonus = 40, couleur = Color3.fromRGB(200, 60, 255) },
}
Config.PIERRES_SPECIALES_PAR_CLE = {}
for _, sp in Config.PIERRES_SPECIALES do
	Config.PIERRES_SPECIALES_PAR_CLE[sp.cle] = sp
end
-- le modèle d'une pierre spéciale (dans ReplicatedStorage/ModelesObjets3D), ou nil
function Config.modeleSpecial(cle)
	local sp = Config.PIERRES_SPECIALES_PAR_CLE[cle]
	local dossier = game:GetService("ReplicatedStorage"):FindFirstChild("ModelesObjets3D")
	if not sp or not dossier then
		return nil
	end
	for _, m in dossier:GetChildren() do
		local nom = string.lower(m.Name)
		if not (sp.sauf and nom:find(sp.sauf, 1, true)) then
			for _, mot in sp.mots do
				if nom:find(mot, 1, true) then
					return m
				end
			end
		end
	end
	return nil
end
-- tirage d'une pierre spéciale (la plus rare d'abord), seulement si son modèle est là ; renvoie la clé ou nil
function Config.tirerSpeciale()
	for k = #Config.PIERRES_SPECIALES, 1, -1 do
		local sp = Config.PIERRES_SPECIALES[k]
		if math.random() < sp.chance and Config.modeleSpecial(sp.cle) then
			return sp.cle
		end
	end
	return nil
end

-- niveau atteint (0 = pas encore de pierre) et avancée vers le niveau suivant (0 à 1)
function Config.niveauPierre(remplissage)
	local niveau = 0
	for i, n in Config.NIVEAUX_PIERRES do
		if remplissage >= n.seuil then
			niveau = i
		end
	end
	local suivant = Config.NIVEAUX_PIERRES[niveau + 1]
	if not suivant then
		return niveau, 1
	end
	local depart = niveau > 0 and Config.NIVEAUX_PIERRES[niveau].seuil or 0
	return niveau, math.clamp((remplissage - depart) / (suivant.seuil - depart), 0, 1)
end
-- ===== Luck de la machine à pierres (tout se règle ici) =====
-- Chaque motte de terre qui tombe dans la machine donne des points de Luck selon la rareté du pet qui l'a apportée.
Config.LUCK_PAR_RARETE = {
	["Commun"] = 1,
	["Peu commun"] = 3,
	["Rare"] = 5,
	["Épique"] = 10,
	["Légendaire"] = 20,
	["Mythique"] = 30,
	["Divin"] = 40,
	["Céleste"] = 50,
	["Secret"] = 75,
}
Config.LUCK_PET_DORE = 1.5 -- un pet doré donne 1,5 fois plus de Luck
-- Luck à gagner pour passer chaque palier (on repart de 0 après chaque palier ; le palier atteint est gardé).
-- Il y a un palier par pierre (Config.NIVEAUX_PIERRES) : chaque palier coûte environ 2 fois le précédent.
Config.COUTS_PALIERS = { 100, 300, 700, 1500, 3100, 6300, 12700, 25500, 51100, 102300, 204700, 409500, 819100, 1638300, 3276700 }
-- réglage possible selon le Rebirth : +X % de coût par rebirth (0 = les rebirths ne changent rien)
Config.LUCK_COUT_PAR_REBIRTH = 0
Config.ATTENTE_PIERRE_TIER1 = 60 -- secondes entre deux pierres du tier 1 (toujours prête dans la machine)
function Config.coutPalier(palier, rebirths)
	local cout = Config.COUTS_PALIERS[palier] or (Config.COUTS_PALIERS[#Config.COUTS_PALIERS] * 2 ^ (palier - #Config.COUTS_PALIERS))
	return math.floor(cout * (1 + Config.LUCK_COUT_PAR_REBIRTH * (rebirths or 0)))
end
-- Luck de base d'un pet (avant les bonus d'amélioration de la machine et d'événement)
function Config.luckPet(pet)
	return (Config.LUCK_PAR_RARETE[pet.rarete] or 1) * (pet.dore and Config.LUCK_PET_DORE or 1)
end

-- ce qu'un pet ajoute à la machine à chaque tour (les pets rares remplissent beaucoup plus vite)
Config.MACHINE_NIVEAUX = 100
Config.MACHINE_BONUS = 0.05 -- +5 % de remplissage par niveau
function Config.prixMachine(niveau) -- prix pour passer au niveau « niveau + 1 »
	if niveau >= Config.MACHINE_NIVEAUX then
		return nil
	end
	return prixRond(5000 * 1.15 ^ niveau)
end
function Config.apportPet(pet)
	local infos = Config.RARETES[pet.rarete]
	return (infos and infos.force or 1) ^ 0.45 * (pet.dore and 1.5 or 1)
end
-- « 1 sur 1 000 000 » lisible
function Config.formaterChance(n)
	if n >= 1e12 then
		return string.format("%.0f", n / 1e12) .. " trillion" .. (n >= 2e12 and "s" or "")
	elseif n >= 1e9 then
		return string.format("%.0f", n / 1e9) .. " milliard" .. (n >= 2e9 and "s" or "")
	elseif n >= 1e6 then
		return string.format("%.0f", n / 1e6) .. " million" .. (n >= 2e6 and "s" or "")
	end
	local texte = tostring(math.floor(n))
	return (texte:reverse():gsub("(%d%d%d)", "%1 "):reverse():gsub("^ ", ""))
end
-- taille d'après le poids (rapport entre le poids tiré et le poids de base de l'objet)
Config.TAILLES_RELIQUES = {
	{ nom = "Small", jusqua = 0.9 },
	{ nom = "Normal", jusqua = 1.8 },
	{ nom = "Big", jusqua = 4 },
	{ nom = "Huge", jusqua = 10 },
	{ nom = "Colossal", jusqua = math.huge },
}
Config.POIDS_MAX_RELIQUE = 40 -- au maximum 40 fois le poids de base
-- mutations : un effet rare qui multiplie ce que rapporte la relique
Config.MUTATIONS_RELIQUES = {
	{ nom = "Golden", chance = 0.05, bonus = 3, couleur = Color3.fromRGB(255, 200, 50) },
	{ nom = "Diamond", chance = 0.01, bonus = 10, couleur = Color3.fromRGB(150, 235, 255) },
	{ nom = "Rainbow", chance = 0.0015, bonus = 40, couleur = Color3.fromRGB(255, 120, 220) },
}
Config.CHANCE_RELIQUE = 0.3 -- par fouille (les pets ne rapportent rien eux-mêmes : seulement ce qu'ils trouvent)
Config.SECONDES_VENTE = 60 -- une relique vendue rapporte 60 secondes de ses gains
Config.MAX_RELIQUES = 60 -- reliques gardées au maximum
Config.PRESENTOIRS = 6 -- piliers (présentoirs) dans chaque base
-- On commence avec 1 pilier ; les suivants s'achètent sur le panneau derrière les piliers (seule amélioration des piliers).
-- Le 2e est presque donné, puis chaque pilier coûte beaucoup plus : le dernier est vraiment cher.
Config.PRIX_PILIERS = { 0, 150, 4000, 90000, 3000000, 150000000 }
function Config.presentoirsDebloques(joueur)
	local ameliorations = joueur:FindFirstChild("Ameliorations")
	local achetes = ameliorations and ameliorations:FindFirstChild("Piliers") and ameliorations.Piliers.Value or 1
	return math.clamp(achetes + (joueur:GetAttribute("PassSac") and 1 or 0), 1, Config.PRESENTOIRS)
end

-- ===== Événements (les mêmes dans tous les serveurs) =====
-- Toutes les 30 minutes, un événement au hasard dure 10 minutes. Le hasard dépend seulement de l'heure,
-- donc tous les serveurs ont le même événement au même moment, sans rien se dire.
-- Admins : en plus du créateur du jeu (et de tout le monde dans Studio), les UserId écrits ici ont le panneau admin.
Config.ADMINS = {}
Config.PERIODE_EVENEMENT = 1800
Config.DUREE_EVENEMENT = 600
-- bonus possibles : argent (multiplie l'argent), reliques (plus de reliques trouvées), chance (meilleures raretés),
-- mutations = { [numéro de mutation] = multiplicateur de chance }
Config.EVENEMENTS = {
	{ cle = "neige", nom = "Snowstorm", poids = 40, couleur = Color3.fromRGB(190, 230, 255), rarete = "Commun",
		texte = "Diamond mutation x3 on relics", mutations = { [2] = 3 } },
	{ cle = "or", nom = "Gold Rain", poids = 30, couleur = Color3.fromRGB(255, 205, 60), rarete = "Peu commun",
		texte = "Golden mutation x4 and money x1.5", mutations = { [1] = 4 }, argent = 1.5 },
	{ cle = "cosmos", nom = "Cosmic Night", poids = 12, couleur = Color3.fromRGB(160, 110, 255), rarete = "Rare",
		texte = "Luck x2 for relics and +30% egg luck", chance = 2, chanceOeufs = 0.3 },
	{ cle = "arcenciel", nom = "Rainbow", poids = 4, couleur = Color3.fromRGB(255, 120, 220), rarete = "Légendaire",
		texte = "Rainbow mutation x6, all mutations x2, money x2", mutations = { [1] = 2, [2] = 2, [3] = 6 }, argent = 2 },
}

-- l'événement en cours (ou nil) et l'heure de sa fin ; temps = workspace:GetServerTimeNow()
function Config.evenementActuel(temps, sansForce)
	temps = temps or workspace:GetServerTimeNow()
	-- événement lancé (ou coupé) depuis le panneau admin : il passe avant l'horloge
	if not sansForce then
		local rs = game:GetService("ReplicatedStorage")
		local force, finForce = rs:GetAttribute("EvenementForce"), rs:GetAttribute("EvenementForceFin")
		if force and finForce and temps < finForce then
			if force == "aucun" then
				return nil, finForce
			end
			for _, e in Config.EVENEMENTS do
				if e.cle == force then
					return e, finForce
				end
			end
		end
	end
	local periode = math.floor(temps / Config.PERIODE_EVENEMENT)
	local debut = periode * Config.PERIODE_EVENEMENT
	if temps - debut >= Config.DUREE_EVENEMENT then
		return nil, debut + Config.PERIODE_EVENEMENT -- pas d'événement : le prochain commence à cette heure
	end
	local hasard = Random.new(periode * 7919 + 13)
	local total = 0
	for _, e in Config.EVENEMENTS do
		total += e.poids
	end
	local tirage = hasard:NextNumber() * total
	for _, e in Config.EVENEMENTS do
		tirage -= e.poids
		if tirage <= 0 then
			return e, debut + Config.DUREE_EVENEMENT
		end
	end
	return Config.EVENEMENTS[1], debut + Config.DUREE_EVENEMENT
end

local hasardRelique = Random.new()
local function _tirerDans(liste, facteur)
	local total, poids = 0, {}
	for i, e in liste do
		poids[i] = e.poids * (facteur or 1) ^ (i - 1)
		total += poids[i]
	end
	local tirage = hasardRelique:NextNumber() * total
	for i in liste do
		tirage -= poids[i]
		if tirage <= 0 then
			return i
		end
	end
	return 1
end

-- tire une relique ; chance : 1 = normal, plus c'est haut, plus les raretés et grandes tailles sortent
function Config.tirerRelique(chance)
	local evenement = Config.evenementActuel()
	chance *= (evenement and evenement.chance) or 1
	-- rareté « 1 sur N » : on part de la plus rare ; avec de la chance, chaque palier devient plus facile
	local r = 1
	local tirageRarete = hasardRelique:NextNumber()
	for i = #Config.RARETES_RELIQUES, 2, -1 do
		if tirageRarete * Config.RARETES_RELIQUES[i].un < chance then
			r = i
			break
		end
	end
	local liste = Config.RELIQUES_PAR_RARETE[r] or Config.RELIQUES_PAR_RARETE[1]
	local t = liste[hasardRelique:NextInteger(1, #liste)]
	-- poids : la plupart du temps proche du poids de base ; les gros poids sont de plus en plus rares (jusqu'à 40 fois).
	-- Environ 2 % des objets pèsent plus de 5 fois leur poids de base, 1 sur 2000 plus de 40 fois.
	local rapport = math.min(Config.POIDS_MAX_RELIQUE, 0.6 * math.exp(-math.log(1 - hasardRelique:NextNumber() * 0.99999) * 0.55 * math.min(chance, 100) ^ 0.3))
	local kilos = math.floor(Config.RELIQUES[t].kilos * rapport * 1000 + 0.5) / 1000
	local s = #Config.TAILLES_RELIQUES
	for i, taille in Config.TAILLES_RELIQUES do
		if rapport < taille.jusqua then
			s = i
			break
		end
	end
	local m = 0
	local tirage = hasardRelique:NextNumber()
	for i = #Config.MUTATIONS_RELIQUES, 1, -1 do
		local bonusEvenement = evenement and evenement.mutations and evenement.mutations[i] or 1
		if tirage < Config.MUTATIONS_RELIQUES[i].chance * math.sqrt(math.min(chance, 16)) * bonusEvenement then
			m = i
			break
		end
	end
	return { t = t, r = Config.RELIQUES[t].r, s = s, p = kilos, m = m }
end

-- poids lisible : 5 g, 0,35 kg, 12,4 kg, 3,2 t
function Config.formaterKilos(kilos)
	kilos = kilos or 0
	if kilos < 0.1 then
		return math.max(1, math.floor(kilos * 1000 + 0.5)) .. " g"
	elseif kilos < 10 then
		return string.format("%.2f kg", kilos)
	elseif kilos < 1000 then
		return string.format("%.1f kg", kilos)
	end
	return string.format("%.1f t", kilos / 1000)
end

-- taille du modèle 3D d'après le poids (un objet 8 fois plus lourd est 2 fois plus grand)
function Config.echelleRelique(rel)
	return math.clamp(Config.rapportPoids(rel) ^ (1 / 3), 0.7, 3.4)
end

-- rapport entre le poids de la relique et le poids de base de son objet (1 = normal)
function Config.rapportPoids(rel)
	local objet = Config.RELIQUES[rel.t] or Config.RELIQUES[1]
	return math.max(0.3, (rel.p or objet.kilos) / objet.kilos)
end

-- argent par seconde d'une relique (sans les bonus du joueur) : la rareté, la taille et le poids comptent
function Config.gainRelique(rel)
	local objet = Config.RELIQUES[rel.t] or Config.RELIQUES[1]
	local rarete = Config.RARETES_RELIQUES[objet.r] or Config.RARETES_RELIQUES[1]
	local mutation = Config.MUTATIONS_RELIQUES[rel.m or 0]
	-- plus lourd = plus d'argent : un objet 38 fois plus lourd rapporte environ 23 fois plus
	return rarete.gain * Config.rapportPoids(rel) ^ 0.86 * (mutation and mutation.bonus or 1)
end

function Config.prixVenteRelique(rel)
	return math.floor(Config.gainRelique(rel) * Config.SECONDES_VENTE)
end


-- ===== Modèles 3D des objets (packs copiés dans ReplicatedStorage/ModelesObjets3D) =====
-- Un objet prend le modèle indiqué ici : [nom de l'objet] = "nom du modèle",
-- ou { modele = "nom", teinte = true } pour le recolorer de la couleur de l'objet.
Config.CORRESPONDANCES_OBJETS = {
	["Bague en fer"] = { modele = "Ring", teinte = true },
	["Bague d'argent"] = { modele = "Ring", teinte = true },
	["Bague d'or"] = { modele = "Ring", teinte = true },
	["Anneau de bois"] = { modele = "Ring", teinte = true, matiere = Enum.Material.Wood },
	["Anneau de sorcier"] = { modele = "Ring", teinte = true },
	["Bague de diamant"] = "Diamond Ring",
	-- « Prop Gem » : le diamant tel quel, et les autres pierres précieuses recolorées
	["Pelure de banane"] = "Banana Peel",
	["Sauce piquante"] = "Tabasco",
	["Diamant brut"] = "Prop Gem",
	["Saphir brut"] = { modele = "Prop Gem", teinte = true, matiere = Enum.Material.Glass },
	["Rubis brut"] = { modele = "Prop Gem", teinte = true, matiere = Enum.Material.Glass },
	["Émeraude brute"] = { modele = "Prop Gem", teinte = true, matiere = Enum.Material.Glass },
	["Topaze dorée"] = { modele = "Prop Gem", teinte = true, matiere = Enum.Material.Glass },
	["Opale de feu"] = { modele = "Prop Gem", teinte = true, matiere = Enum.Material.Glass },
	["Larme de sirène"] = { modele = "Prop Gem", teinte = true, matiere = Enum.Material.Glass },
}

local function normaliserNom(texte)
	texte = string.lower(texte)
	for avant, apres in pairs({ ["é"] = "e", ["è"] = "e", ["ê"] = "e", ["à"] = "a", ["â"] = "a", ["î"] = "i", ["ô"] = "o",
		["û"] = "u", ["ù"] = "u", ["ç"] = "c", ["œ"] = "oe", ["É"] = "e" }) do
		texte = texte:gsub(avant, apres)
	end
	return (texte:gsub("[%s%p_]", ""))
end
local cacheObjets, compteObjets = {}, -1
-- Renvoie le modèle du pack pour un objet : d'abord par nom (CORRESPONDANCES ou même nom),
-- sinon un modèle de tes packs choisi dans l'ordre (toujours le même pour un objet donné).
-- Le 3e résultat est vrai quand le modèle a été choisi dans l'ordre (l'objet prend alors le nom du modèle).
function Config.sourceObjet(nom, t)
	local dossier = game:GetService("ReplicatedStorage"):FindFirstChild("ModelesObjets3D")
	if not dossier then
		return nil, nil, false
	end
	local choix = Config.CORRESPONDANCES_OBJETS[nom]
	local options = type(choix) == "table" and choix or nil
	local cible = options and options.modele or choix or nom
	local direct = dossier:FindFirstChild(cible)
	if direct then
		return direct, options, false
	end
	local n = normaliserNom(cible)
	local enfants = dossier:GetChildren()
	for _, enfant in enfants do
		if normaliserNom(enfant.Name) == n then
			return enfant, options, false
		end
	end
	if not t then
		return nil, nil, false
	end
	if #enfants ~= compteObjets then
		compteObjets = #enfants
		cacheObjets = {}
		-- les modèles déjà réservés par nom ne sont pas redonnés
		local reserves = {}
		for _, v in Config.CORRESPONDANCES_OBJETS do
			reserves[normaliserNom(type(v) == "table" and v.modele or v)] = true
		end
		local function estSpeciale(nomModele)
			local n = string.lower(nomModele)
			for _, sp in Config.PIERRES_SPECIALES do
				for _, mot in sp.mots do
					if n:find(mot, 1, true) then
						return true
					end
				end
			end
			return false
		end
		for _, enfant in enfants do
			if not reserves[normaliserNom(enfant.Name)] and not estSpeciale(enfant.Name) then
				table.insert(cacheObjets, enfant)
			end
		end
		table.sort(cacheObjets, function(a, b)
			return a.Name < b.Name
		end)
	end
	if #cacheObjets == 0 then
		return nil, nil, false
	end
	return cacheObjets[(t - 1) % #cacheObjets + 1], nil, true
end
-- nom affiché d'un type d'objet : le nom du modèle de ton pack quand il a été choisi dans l'ordre
function Config.nomObjet(t)
	local type_ = Config.RELIQUES[t] or Config.RELIQUES[1]
	local source, _, auto = Config.sourceObjet(type_.nom, t)
	if auto and source then
		-- nom du pack nettoyé : « Golden_Crown_02 » -> « Golden Crown », « SM_Fruits_Apple » -> « Apple »
		local ok, Noms = pcall(require, script.Parent:WaitForChild("Noms"))
		if ok then
			return Noms.anglais(source.Name)
		end
		return (source.Name:gsub("_", " "):gsub("%s+%d+$", ""))
	end
	return Config.en(type_.nom)
end

function Config.nomRelique(rel)
	local taille = Config.TAILLES_RELIQUES[rel.s] or Config.TAILLES_RELIQUES[2]
	local mutation = Config.MUTATIONS_RELIQUES[rel.m or 0]
	local nomBase = Config.nomObjet(rel.t)
	local nom = mutation and (mutation.nom .. " " .. nomBase) or nomBase
	if taille.nom == "Normal" then
		return nom
	end
	return nom .. " (" .. taille.nom .. ")"
end

-- bonus des pets sur les reliques : chacun de tes 6 meilleurs pets ajoute 4 % par niveau de rareté (dorés : double)
function Config.bonusPetsReliques(joueur)
	local inventaire = joueur:FindFirstChild("Inventaire")
	if not inventaire then
		return 1
	end
	local meilleurs = {}
	for _, compteur in inventaire:GetChildren() do
		local pet = Config.PETS_PAR_NOM[compteur.Name]
		if pet and compteur.Value > 0 then
			local points = Config.RARETES[pet.rarete].ordre * (pet.dore and 2 or 1)
			for _ = 1, math.min(compteur.Value, 6) do
				table.insert(meilleurs, points)
			end
		end
	end
	table.sort(meilleurs, function(a, b)
		return a > b
	end)
	local total = 0
	for i = 1, math.min(6, #meilleurs) do
		total += meilleurs[i]
	end
	return 1 + total * 0.04
end

-- ===== Armes contre le boss =====
-- Chaque arme multiplie les dégâts de tes pets sur le boss. On les achète dans l'ordre à l'armurerie.
-- « modele » : nom de l'arme dans le pack de 22 armes du Creator Store (Config.PACK_ARMES).
-- Si le pack ne se charge pas, le jeu fabrique l'arme lui-même avec « forme » et « couleur ».
Config.PACK_ARMES = 78581087360444 -- « 22 Stylized Weapons | Sword Pack Stud Style » (outils prêts, sans scripts)
-- « modele » : nom de l'arme dans le pack de 22 armes du Creator Store (Config.PACK_ARMES).
-- Si le pack n'est pas là, le jeu fabrique l'arme lui-même avec « forme » et « couleur ».
Config.PACK_ARMES = 78581087360444 -- « 22 Stylized Weapons | Sword Pack Stud Style »
-- dégâts d'un coup sur le boss : 3 pour la première arme, jusqu'à 30 pour la meilleure (le boss a 1000 PV)
Config.ARMES = {
	{ nom = "Iron Sword", prix = 0, degats = 3, couleur = Color3.fromRGB(175, 180, 190), forme = "epee", modele = "Iron Sword" },
	{ nom = "Dagger", prix = 1000, degats = 5, couleur = Color3.fromRGB(190, 195, 205), forme = "epee", modele = "Dagger" },
	{ nom = "Wooden Mallet", prix = 3300, degats = 6, couleur = Color3.fromRGB(170, 120, 75), forme = "marteau", modele = "Wooden Mallet" },
	{ nom = "Katana", prix = 36000, degats = 8, couleur = Color3.fromRGB(210, 215, 225), forme = "epee", modele = "Katana" },
	{ nom = "Spear", prix = 120000, degats = 9, couleur = Color3.fromRGB(185, 190, 200), forme = "faux", modele = "Spear" },
	{ nom = "Golden Sword", prix = 390000, degats = 11, couleur = Color3.fromRGB(255, 200, 70), forme = "epee", modele = "Golden Sword" },
	{ nom = "Battle Axe", prix = 4300000, degats = 13, couleur = Color3.fromRGB(150, 155, 165), forme = "hache", modele = "Battle Axe" },
	{ nom = "Greatsword", prix = 14000000, degats = 14, couleur = Color3.fromRGB(160, 170, 190), forme = "epee", modele = "Greatsword" },
	{ nom = "Double Axe", prix = 46000000, degats = 16, couleur = Color3.fromRGB(140, 150, 170), forme = "hache", modele = "Double Axe" },
	{ nom = "War Hammer", prix = 150000000, degats = 17, couleur = Color3.fromRGB(90, 170, 255), forme = "marteau", modele = "War Hammer" },
	{ nom = "Trident", prix = 510000000, degats = 19, couleur = Color3.fromRGB(80, 200, 220), forme = "faux", modele = "Trident" },
	{ nom = "Halberd", prix = 1700000000, degats = 20, couleur = Color3.fromRGB(170, 175, 190), forme = "hache", modele = "Halberd" },
	{ nom = "Ice Sword", prix = 5500000000, degats = 22, couleur = Color3.fromRGB(140, 220, 255), forme = "epee", modele = "Ice Sword" },
	{ nom = "Magic Staff", prix = 60000000000, degats = 24, couleur = Color3.fromRGB(170, 100, 255), forme = "faux", modele = "Magic Staff" },
	{ nom = "Fire Sword", prix = 200000000000, degats = 25, couleur = Color3.fromRGB(255, 110, 40), forme = "epee", modele = "Fire Sword" },
	{ nom = "Crystal Wand", prix = 650000000000, degats = 27, couleur = Color3.fromRGB(200, 140, 255), forme = "faux", modele = "Crystal Wand" },
	{ nom = "Void Scythe", prix = 2200000000000, degats = 28, couleur = Color3.fromRGB(120, 60, 200), forme = "faux", modele = "Reaper Scythe" },
	{ nom = "Diamond Saber", prix = 7100000000000, degats = 30, couleur = Color3.fromRGB(150, 235, 255), forme = "epee", modele = "Diamond Cutlass" },
}
-- les sauvegardes d'avant gardaient le numéro de l'arme dans l'ancienne liste de 9 armes
Config.ANCIENNES_ARMES = { "Iron Sword", "Katana", "Golden Sword", "Battle Axe", "War Hammer", "Ice Sword", "Fire Sword", "Void Scythe", "Diamond Saber" }
-- les boucliers ne sont plus des armes (on n'attaque pas avec un bouclier) : on garde l'arme juste avant
Config.ARMES_RETIREES = { ["Bouclier en bois"] = "Wooden Mallet", ["Bouclier de chevalier"] = "Golden Sword", ["Bouclier royal"] = "Ice Sword" }
-- noms français des armes (sauvegardes faites avant le passage du jeu en anglais)
Config.ARMES_FRANCAIS = {
	["Épée de fer"] = "Iron Sword", ["Dague"] = "Dagger", ["Maillet en bois"] = "Wooden Mallet", ["Lance"] = "Spear",
	["Épée dorée"] = "Golden Sword", ["Hache de guerre"] = "Battle Axe", ["Grande épée"] = "Greatsword", ["Double hache"] = "Double Axe",
	["Marteau de guerre"] = "War Hammer", ["Hallebarde"] = "Halberd", ["Épée de glace"] = "Ice Sword", ["Bâton magique"] = "Magic Staff",
	["Épée de feu"] = "Fire Sword", ["Baguette de cristal"] = "Crystal Wand", ["Faux du vide"] = "Void Scythe", ["Sabre de diamant"] = "Diamond Saber",
}
function Config.numeroArme(nom)
	nom = Config.ARMES_FRANCAIS[nom] or nom
	nom = Config.ARMES_RETIREES[nom] or nom
	for i, arme in Config.ARMES do
		if arme.nom == nom then
			return i
		end
	end
	return nil
end

-- La liste complète des armes (avec les épées de ton pack Sword, classées par beauté) est décidée par le
-- serveur au démarrage (Boss.server) et envoyée à tout le monde dans ReplicatedStorage/ListeArmes (texte JSON).
-- On remplace le contenu de Config.ARMES sur place : tous les scripts voient la même liste.
local listeArmesAppliquee = nil
function Config.appliquerListeArmes(valeur)
	if not valeur or not valeur:IsA("StringValue") or valeur.Value == "" or valeur.Value == listeArmesAppliquee then
		return
	end
	local ok, liste = pcall(function()
		return game:GetService("HttpService"):JSONDecode(valeur.Value)
	end)
	if not ok or type(liste) ~= "table" or #liste == 0 then
		return
	end
	listeArmesAppliquee = valeur.Value
	table.clear(Config.ARMES)
	for i, a in liste do
		Config.ARMES[i] = { nom = a.nom, prix = a.prix, degats = a.degats, couleur = Color3.new(a.r or 0.7, a.g or 0.7, a.b or 0.7), forme = a.forme or "epee",
			modele = a.modele, source = a.source }
	end
end
do
	local RS = game:GetService("ReplicatedStorage")
	Config.appliquerListeArmes(RS:FindFirstChild("ListeArmes"))
	RS.ChildAdded:Connect(function(enfant)
		if enfant.Name == "ListeArmes" then
			Config.appliquerListeArmes(enfant)
			enfant.Changed:Connect(function()
				Config.appliquerListeArmes(enfant)
			end)
		end
	end)
end

local aleatoire = Random.new()

-- Tire un pet au hasard dans un œuf, selon les poids.
-- chance : 0 = normal ; plus elle est grande, plus les pets rares sortent
function Config.tirer(oeuf, chance)
	local facteur = 1 + (chance or 0)
	local poids, total = {}, 0
	for i, pet in oeuf.pets do
		poids[i] = pet.poids * facteur ^ (Config.RARETES[pet.rarete].ordre - 1)
		total += poids[i]
	end
	local tirage = aleatoire:NextNumber() * total
	for i, pet in oeuf.pets do
		tirage -= poids[i]
		if tirage <= 0 then
			return pet
		end
	end
	return oeuf.pets[1]
end

-- ===== Auras (gagnées en ouvrant les coffres du boss) =====
-- 50 auras, de 1 chance sur 2 à 1 chance sur 5 milliards. Une aura obtenue est gardée pour toujours ;
-- on en équipe une dans le sac (onglet AURAS) et elle entoure ton personnage.
-- style : « douce » (scintillements), « givre », « braise », « bulles », « fumee », « eclairs », « etoiles », « cosmique »
local NOMS_AURAS = {
	{ "Brise", Color3.fromRGB(200, 235, 255), "douce" }, { "Lueur", Color3.fromRGB(255, 250, 210), "douce" },
	{ "Rosée", Color3.fromRGB(170, 240, 220), "bulles" }, { "Pétale", Color3.fromRGB(255, 190, 220), "douce" },
	{ "Nuage", Color3.fromRGB(235, 240, 250), "fumee" }, { "Étincelle", Color3.fromRGB(255, 225, 120), "eclairs" },
	{ "Bulle", Color3.fromRGB(150, 220, 255), "bulles" }, { "Givre", Color3.fromRGB(180, 230, 255), "givre" },
	{ "Braise", Color3.fromRGB(255, 140, 70), "braise" }, { "Feuillage", Color3.fromRGB(120, 220, 110), "douce" },
	{ "Écume", Color3.fromRGB(200, 250, 255), "bulles" }, { "Ambre", Color3.fromRGB(255, 180, 60), "braise" },
	{ "Lavande", Color3.fromRGB(190, 160, 255), "douce" }, { "Corail", Color3.fromRGB(255, 130, 120), "bulles" },
	{ "Menthe", Color3.fromRGB(130, 255, 200), "givre" }, { "Aurore", Color3.fromRGB(255, 170, 200), "etoiles" },
	{ "Crépuscule", Color3.fromRGB(255, 120, 90), "fumee" }, { "Tempête", Color3.fromRGB(120, 140, 200), "eclairs" },
	{ "Cristal", Color3.fromRGB(160, 240, 255), "givre" }, { "Foudre", Color3.fromRGB(255, 240, 90), "eclairs" },
	{ "Sakura", Color3.fromRGB(255, 170, 210), "etoiles" }, { "Volcan", Color3.fromRGB(255, 80, 30), "braise" },
	{ "Océan", Color3.fromRGB(40, 150, 255), "bulles" }, { "Prisme", Color3.fromRGB(255, 255, 255), "arcenciel" },
	{ "Comète", Color3.fromRGB(130, 200, 255), "etoiles" }, { "Éclipse", Color3.fromRGB(255, 200, 90), "cosmique" },
	{ "Nébuleuse", Color3.fromRGB(200, 110, 255), "cosmique" }, { "Glacier", Color3.fromRGB(120, 210, 255), "givre" },
	{ "Phénix", Color3.fromRGB(255, 120, 40), "braise" }, { "Dragon", Color3.fromRGB(80, 230, 120), "braise" },
	{ "Arc-en-ciel", Color3.fromRGB(255, 255, 255), "arcenciel" }, { "Aurore boréale", Color3.fromRGB(90, 255, 200), "cosmique" },
	{ "Supernova", Color3.fromRGB(255, 230, 150), "eclairs" }, { "Galaxie", Color3.fromRGB(150, 110, 255), "cosmique" },
	{ "Néant", Color3.fromRGB(70, 40, 120), "fumee" }, { "Céleste", Color3.fromRGB(200, 230, 255), "etoiles" },
	{ "Astral", Color3.fromRGB(170, 150, 255), "cosmique" }, { "Royal", Color3.fromRGB(255, 210, 80), "etoiles" },
	{ "Spectre", Color3.fromRGB(190, 255, 240), "fumee" }, { "Chronos", Color3.fromRGB(255, 220, 160), "cosmique" },
	{ "Abysse", Color3.fromRGB(30, 60, 160), "bulles" }, { "Solaire", Color3.fromRGB(255, 190, 50), "braise" },
	{ "Lunaire", Color3.fromRGB(220, 230, 255), "etoiles" }, { "Quantique", Color3.fromRGB(90, 255, 255), "eclairs" },
	{ "Infini", Color3.fromRGB(255, 255, 255), "arcenciel" }, { "Divin", Color3.fromRGB(255, 245, 200), "etoiles" },
	{ "Cosmos", Color3.fromRGB(120, 90, 255), "cosmique" }, { "Paradoxe", Color3.fromRGB(255, 90, 200), "arcenciel" },
	{ "Origine", Color3.fromRGB(255, 255, 255), "cosmique" }, { "Frozed", Color3.fromRGB(170, 235, 255), "givre" },
}
-- chances arrondies joliment : 1/2, 1/3, 1/5... jusqu'à 1/5 000 000 000
local function chanceRonde(x)
	if x < 10 then
		return math.max(2, math.floor(x + 0.5))
	end
	local p = 10 ^ math.floor(math.log10(x))
	local m = x / p
	local choix = 1
	for _, v in { 1, 1.2, 1.5, 2, 2.5, 3, 4, 5, 6, 7.5, 8 } do
		if m >= v then
			choix = v
		end
	end
	return math.floor(choix * p + 0.5)
end
Config.AURAS = {}
Config.AURAS_PAR_NOM = {}
for i, a in NOMS_AURAS do
	local un = i == 1 and 2 or (i == #NOMS_AURAS and 5e9 or chanceRonde(2 * (2.5e9) ^ ((i - 1) / (#NOMS_AURAS - 1))))
	local aura = { nom = a[1], couleur = a[2], style = a[3], un = un, indice = i }
	Config.AURAS[i] = aura
	Config.AURAS_PAR_NOM[a[1]] = aura
end
-- la rareté (pour la couleur du texte et le son) d'une aura
function Config.rareteAura(aura)
	local un = aura.un
	if un >= 1e8 then
		return "Secret"
	elseif un >= 1e7 then
		return "Céleste"
	elseif un >= 1e6 then
		return "Divin"
	elseif un >= 1e5 then
		return "Mythique"
	elseif un >= 1e4 then
		return "Légendaire"
	elseif un >= 1000 then
		return "Épique"
	elseif un >= 100 then
		return "Rare"
	elseif un >= 10 then
		return "Peu commun"
	end
	return "Commun"
end

-- Coffres du boss : selon ta part des dégâts, tu as plus de chances d'avoir un bon coffre.
-- Exemple (ton tableau) : à 10 % des dégâts -> commun 72,5 %, rare 20 %, épique 5 %, légendaire 2 %, mythique 0,5 %.
-- À 100 % des dégâts, le coffre mythique monte à 1 % (son maximum).
-- chance : la chance du tirage d'aura dans ce coffre (x1, x2, x5...)
Config.COFFRES_BOSS = {
	{ nom = "Common Chest", rarete = "Commun", chance = 1, couleur = Color3.fromRGB(170, 115, 70), metal = Color3.fromRGB(120, 120, 130) },
	{ nom = "Rare Chest", rarete = "Rare", chance = 2, couleur = Color3.fromRGB(80, 160, 255), metal = Color3.fromRGB(200, 210, 225) },
	{ nom = "Epic Chest", rarete = "Épique", chance = 5, couleur = Color3.fromRGB(170, 90, 255), metal = Color3.fromRGB(255, 200, 70) },
	{ nom = "Legendary Chest", rarete = "Légendaire", chance = 20, couleur = Color3.fromRGB(255, 190, 40), metal = Color3.fromRGB(255, 245, 200) },
	{ nom = "Mythic Chest", rarete = "Mythique", chance = 100, couleur = Color3.fromRGB(255, 60, 90), metal = Color3.fromRGB(255, 220, 120) },
}
-- pourcentages (rare, épique, légendaire, mythique) à 0 %, 10 % et 100 % des dégâts ; le commun prend le reste
local PALIERS_COFFRES = {
	{ part = 0, p = { 12, 3, 1, 0.25 } },
	{ part = 0.1, p = { 20, 5, 2, 0.5 } },
	{ part = 1, p = { 32, 14, 6, 1 } },
}
function Config.chancesCoffres(part)
	part = math.clamp(part, 0, 1)
	local a, b = PALIERS_COFFRES[1], PALIERS_COFFRES[2]
	if part > PALIERS_COFFRES[2].part then
		a, b = PALIERS_COFFRES[2], PALIERS_COFFRES[3]
	end
	local t = (part - a.part) / (b.part - a.part)
	local liste = {}
	local reste = 100
	for i = 1, 4 do
		local v = a.p[i] + (b.p[i] - a.p[i]) * t
		liste[i + 1] = v
		reste -= v
	end
	liste[1] = reste
	return liste
end
function Config.coffreBoss(part)
	local chances = Config.chancesCoffres(part)
	local t = math.random() * 100
	for i = #chances, 2, -1 do
		t -= chances[i]
		if t <= 0 then
			return i
		end
	end
	return 1
end
-- tirage d'une aura avec la chance du coffre : on essaie de la plus rare à la plus commune
function Config.tirerAura(chance)
	for i = #Config.AURAS, 2, -1 do
		local a = Config.AURAS[i]
		if math.random() < chance / a.un then
			return i
		end
	end
	return 1
end

-- pets d'un pack qui regardent encore de côté : nom exact du modèle = degrés à tourner (90, -90 ou 180)
Config.TOURNER_PETS = {}

return Config
