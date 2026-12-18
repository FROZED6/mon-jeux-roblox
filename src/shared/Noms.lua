-- Noms des modèles de tes packs (souvent en anglais, avec des _ et des numéros) -> noms propres en français.
-- Le jeu est écrit en français ; Roblox traduit ensuite pour les joueurs anglais/espagnols (traduction automatique).
-- « Golden_Crown_02 » -> « Couronne dorée », « Ancient Vase » -> « Vase ancien », « Sword of Fire » -> « Épée de feu ».
local Noms = {}

-- noms (genre : "f" = féminin)
local NOMS = {
	sword = { "Épée", "f" }, blade = { "Lame", "f" }, katana = { "Katana" }, dagger = { "Dague", "f" }, axe = { "Hache", "f" },
	hammer = { "Marteau" }, spear = { "Lance", "f" }, staff = { "Bâton" }, wand = { "Baguette", "f" }, scythe = { "Faux", "f" },
	bow = { "Arc" }, shield = { "Bouclier" }, crown = { "Couronne", "f" }, ring = { "Bague", "f" }, necklace = { "Collier" },
	amulet = { "Amulette", "f" }, gem = { "Gemme", "f" }, jewel = { "Joyau" }, diamond = { "Diamant" }, crystal = { "Cristal" },
	ruby = { "Rubis" }, emerald = { "Émeraude", "f" }, sapphire = { "Saphir" }, amethyst = { "Améthyste", "f" }, pearl = { "Perle", "f" },
	coin = { "Pièce", "f" }, coins = { "Pièces", "f" }, gold = { "Or" }, bar = { "Lingot" }, ingot = { "Lingot" }, chest = { "Coffre" },
	treasure = { "Trésor" }, vase = { "Vase" }, pot = { "Pot" }, jar = { "Jarre", "f" }, cup = { "Coupe", "f" }, chalice = { "Calice" },
	goblet = { "Gobelet" }, bottle = { "Bouteille", "f" }, potion = { "Potion", "f" }, book = { "Livre" }, scroll = { "Parchemin" },
	map = { "Carte", "f" }, key = { "Clé", "f" }, lantern = { "Lanterne", "f" }, lamp = { "Lampe", "f" }, candle = { "Bougie", "f" },
	clock = { "Horloge", "f" }, watch = { "Montre", "f" }, mask = { "Masque" }, helmet = { "Casque" }, skull = { "Crâne" },
	bone = { "Os" }, fossil = { "Fossile" }, egg = { "Œuf" }, statue = { "Statue", "f" }, idol = { "Idole", "f" }, totem = { "Totem" },
	orb = { "Orbe", "f" }, sphere = { "Sphère", "f" }, ball = { "Boule", "f" }, globe = { "Globe" }, compass = { "Boussole", "f" },
	telescope = { "Télescope" }, feather = { "Plume", "f" }, shell = { "Coquillage" }, star = { "Étoile", "f" }, moon = { "Lune", "f" },
	sun = { "Soleil" }, heart = { "Cœur" }, flower = { "Fleur", "f" }, rose = { "Rose", "f" }, mushroom = { "Champignon" },
	apple = { "Pomme", "f" }, cake = { "Gâteau" }, donut = { "Beignet" }, cookie = { "Biscuit" }, candy = { "Bonbon" },
	pizza = { "Pizza", "f" }, burger = { "Burger" }, bread = { "Pain" }, cheese = { "Fromage" }, fish = { "Poisson" },
	trophy = { "Trophée" }, medal = { "Médaille", "f" }, horn = { "Corne", "f" }, tooth = { "Dent", "f" }, claw = { "Griffe", "f" },
	dragon = { "Dragon" }, robot = { "Robot" }, toy = { "Jouet" }, teddy = { "Nounours" }, bear = { "Ours" }, duck = { "Canard" },
	box = { "Boîte", "f" }, crate = { "Caisse", "f" }, barrel = { "Tonneau" }, bag = { "Sac" }, money = { "Argent" }, cash = { "Billets" },
	rock = { "Roche", "f" }, stone = { "Pierre", "f" }, shard = { "Éclat" }, rune = { "Rune", "f" }, tablet = { "Tablette", "f" },
	artifact = { "Artefact" }, relic = { "Relique", "f" }, cube = { "Cube" }, pyramid = { "Pyramide", "f" }, guitar = { "Guitare", "f" },
	drum = { "Tambour" }, bell = { "Cloche", "f" }, mirror = { "Miroir" }, fan = { "Éventail" }, umbrella = { "Parapluie" },
	hat = { "Chapeau" }, boot = { "Botte", "f" }, glove = { "Gant" }, gun = { "Pistolet" }, cannon = { "Canon" }, anchor = { "Ancre", "f" },
	wheel = { "Roue", "f" }, gear = { "Engrenage" }, battery = { "Pile", "f" }, phone = { "Téléphone" }, camera = { "Appareil photo" },
	tv = { "Télé", "f" }, computer = { "Ordinateur" }, controller = { "Manette", "f" }, ticket = { "Ticket" }, flag = { "Drapeau" },
}
-- adjectifs { masculin, féminin }
local ADJ = {
	golden = { "doré", "dorée" }, gold = { "doré", "dorée" }, silver = { "argenté", "argentée" }, ancient = { "ancien", "ancienne" },
	old = { "vieux", "vieille" }, magic = { "magique", "magique" }, magical = { "magique", "magique" }, royal = { "royal", "royale" },
	dark = { "sombre", "sombre" }, shadow = { "de l'ombre", "de l'ombre" }, light = { "de lumière", "de lumière" }, holy = { "sacré", "sacrée" },
	cursed = { "maudit", "maudite" }, legendary = { "légendaire", "légendaire" }, mythic = { "mythique", "mythique" }, epic = { "épique", "épique" },
	rare = { "rare", "rare" }, divine = { "divin", "divine" }, cosmic = { "cosmique", "cosmique" }, galaxy = { "galactique", "galactique" },
	crystal = { "de cristal", "de cristal" }, diamond = { "de diamant", "de diamant" }, ice = { "de glace", "de glace" }, frost = { "de givre", "de givre" },
	fire = { "de feu", "de feu" }, flame = { "de flammes", "de flammes" }, lava = { "de lave", "de lave" }, water = { "d'eau", "d'eau" },
	thunder = { "du tonnerre", "du tonnerre" }, storm = { "de la tempête", "de la tempête" }, void = { "du néant", "du néant" },
	dragon = { "de dragon", "de dragon" }, demon = { "démoniaque", "démoniaque" }, angel = { "angélique", "angélique" },
	wooden = { "en bois", "en bois" }, wood = { "en bois", "en bois" }, iron = { "de fer", "de fer" }, steel = { "d'acier", "d'acier" },
	stone = { "de pierre", "de pierre" }, red = { "rouge", "rouge" }, blue = { "bleu", "bleue" }, green = { "vert", "verte" },
	purple = { "violet", "violette" }, pink = { "rose", "rose" }, black = { "noir", "noire" }, white = { "blanc", "blanche" },
	yellow = { "jaune", "jaune" }, orange = { "orange", "orange" }, big = { "grand", "grande" }, small = { "petit", "petite" },
	tiny = { "minuscule", "minuscule" }, giant = { "géant", "géante" }, broken = { "cassé", "cassée" }, rusty = { "rouillé", "rouillée" },
	shiny = { "brillant", "brillante" }, glowing = { "lumineux", "lumineuse" }, mystic = { "mystique", "mystique" }, mystery = { "mystère", "mystère" },
	pirate = { "de pirate", "de pirate" }, viking = { "viking", "viking" }, knight = { "de chevalier", "de chevalier" }, king = { "du roi", "du roi" },
	queen = { "de la reine", "de la reine" }, sacred = { "sacré", "sacrée" }, lucky = { "porte-bonheur", "porte-bonheur" }, rainbow = { "arc-en-ciel", "arc-en-ciel" },
	emerald = { "d'émeraude", "d'émeraude" }, ruby = { "de rubis", "de rubis" }, sapphire = { "de saphir", "de saphir" }, blood = { "de sang", "de sang" },
	ninja = { "ninja", "ninja" }, samurai = { "de samouraï", "de samouraï" }, japanese = { "japonais", "japonaise" }, egyptian = { "égyptien", "égyptienne" },
	low = { "", "" }, poly = { "", "" }, stylized = { "", "" }, model = { "", "" }, mesh = { "", "" }, prop = { "", "" }, props = { "", "" },
}
-- noms d'objets courants en plus (accessoires de décor, nourriture, nature...)
for cle, valeur in {
	bamboo = { "Bambou" }, banana = { "Banane", "f" }, grape = { "Raisin" }, grapes = { "Raisins" }, pear = { "Poire", "f" }, cherry = { "Cerise", "f" },
	strawberry = { "Fraise", "f" }, watermelon = { "Pastèque", "f" }, melon = { "Melon" }, lemon = { "Citron" }, pineapple = { "Ananas" },
	coconut = { "Noix de coco", "f" }, peach = { "Pêche", "f" }, carrot = { "Carotte", "f" }, tomato = { "Tomate", "f" }, corn = { "Maïs" },
	pumpkin = { "Citrouille", "f" }, potato = { "Patate", "f" }, egg_ = { "Œuf" }, icecream = { "Glace", "f" }, lollipop = { "Sucette", "f" },
	tree = { "Arbre" }, bush = { "Buisson" }, plant = { "Plante", "f" }, leaf = { "Feuille", "f" }, cactus = { "Cactus" }, log = { "Bûche", "f" },
	branch = { "Branche", "f" }, flowerpot = { "Pot de fleurs" }, chair = { "Chaise", "f" }, table = { "Table", "f" }, bench = { "Banc" },
	sign = { "Panneau" }, fence = { "Barrière", "f" }, bucket = { "Seau" }, shovel = { "Pelle", "f" }, pickaxe = { "Pioche", "f" },
	rope = { "Corde", "f" }, basket = { "Panier" }, plate = { "Assiette", "f" }, bowl = { "Bol" }, mug = { "Tasse", "f" }, teapot = { "Théière", "f" },
	kettle = { "Bouilloire", "f" }, pan = { "Poêle", "f" }, knife = { "Couteau" }, fork = { "Fourchette", "f" }, spoon = { "Cuillère", "f" },
	sushi = { "Sushi" }, ramen = { "Ramen" }, onigiri = { "Onigiri" }, lantern_ = { "Lanterne", "f" }, fan_ = { "Éventail" }, kite = { "Cerf-volant" },
	balloon = { "Ballon" }, present = { "Cadeau" }, gift = { "Cadeau" }, card = { "Carte", "f" }, dice = { "Dé" }, puzzle = { "Puzzle" },
	pillow = { "Coussin" }, blanket = { "Couverture", "f" }, carpet = { "Tapis" }, rug = { "Tapis" }, painting = { "Tableau" }, frame = { "Cadre" },
	piano = { "Piano" }, violin = { "Violon" }, trumpet = { "Trompette", "f" }, microphone = { "Micro" }, radio = { "Radio", "f" },
	car = { "Voiture", "f" }, boat = { "Bateau" }, plane = { "Avion" }, rocket = { "Fusée", "f" }, train = { "Train" }, bike = { "Vélo" },
	snowman = { "Bonhomme de neige" }, pinecone = { "Pomme de pin", "f" }, acorn = { "Gland" }, nut = { "Noix", "f" }, seed = { "Graine", "f" },
	honey = { "Miel" }, jam = { "Confiture", "f" }, milk = { "Lait" }, juice = { "Jus" }, soda = { "Soda" }, coffee = { "Café" }, tea = { "Thé" },
	meat = { "Viande", "f" }, steak = { "Steak" }, chicken = { "Poulet" }, sausage = { "Saucisse", "f" }, egg2 = { "Œuf" }, croissant = { "Croissant" },
	cupcake = { "Cupcake" }, pie = { "Tarte", "f" }, chocolate = { "Chocolat" }, gem_ = { "Gemme", "f" }, crystals = { "Cristaux" }, trunk = { "Malle", "f" },
} do
	if not NOMS[cle] and not cle:find("_", 1, true) and not cle:find("%d") then
		NOMS[cle] = valeur
	end
end
-- mots qui ne décrivent pas l'objet (préfixes de pack, catégories, tailles...) : on les enlève
local VIDES = { the = true, a = true, an = true, ["of"] = true, ["and"] = true, part = true, union = true, meshpart = true,
	sm = true, sk = true, prop = true, props = true, mesh = true, model = true, models = true, low = true, poly = true, lowpoly = true, stylized = true,
	cartoon = true, asset = true, assets = true, pack = true, set = true, kit = true, collection = true, obj = true, fbx = true, lod = true, geo = true,
	final = true, new = true, var = true, variant = true, version = true, v = true, item = true, items = true, object = true, objects = true,
	fruits = true, fruit = true, food = true, foods = true, nature = true, deco = true, decor = true, decoration = true, decorations = true,
	furniture = true, misc = true, environment = true, env = true, building = true, interior = true, exterior = true, accessory = true, accessories = true,
	big = true, small = true, tiny = true, large = true, medium = true, mini = true, giant = true, huge = true, free = true, ready = true, game = true,
	objet = true, objets = true, deco_ = true, nourriture = true, meuble = true, meubles = true, divers = true }

local cache = {}
function Noms.francais(nom)
	if type(nom) ~= "string" then
		return nom
	end
	if cache[nom] then
		return cache[nom]
	end
	local propre = nom:gsub("(%l)(%u)", "%1 %2"):gsub("[_%-%.]+", " "):gsub("%s*%d+%s*$", ""):gsub("%s+", " ")
	propre = propre:gsub("^%s+", ""):gsub("%s+$", "")
	local mots = {}
	for mot in propre:gmatch("%S+") do
		if not VIDES[string.lower(mot)] and not mot:match("^%d+$") then
			table.insert(mots, mot)
		end
	end
	-- le nom principal : le dernier mot connu comme nom
	local indiceNom, infosNom = nil, nil
	for i = #mots, 1, -1 do
		local n = NOMS[string.lower(mots[i])]
		if n then
			indiceNom, infosNom = i, n
			break
		end
	end
	if not indiceNom then
		-- aucun mot connu (souvent déjà en français, ex. « SM_Fruits_Pomme ») : on garde seulement le dernier mot
		local dernier = mots[#mots]
		local resultatSimple = dernier and (string.upper(dernier:sub(1, 1)) .. dernier:sub(2)) or (propre ~= "" and propre or nom)
		cache[nom] = resultatSimple
		return resultatSimple
	end
	-- seulement ce qui décrit l'objet : le nom, et sa couleur / sa matière s'il y en a une
	local feminin = infosNom[2] == "f"
	local morceaux = { infosNom[1] }
	for i, mot in mots do
		if i ~= indiceNom then
			local a = ADJ[string.lower(mot)]
			if a then
				local texte = feminin and a[2] or a[1]
				if texte ~= "" and #morceaux < 2 then
					table.insert(morceaux, texte)
				end
			end
		end
	end
	local resultat = table.concat(morceaux, " ")
	cache[nom] = resultat
	return resultat
end

-- Nom anglais propre : seulement ce qui décrit l'objet (« SM_Fruits_Apple » -> « Apple », « Golden_Crown_02 » -> « Golden Crown »)
local cacheAnglais = {}
local function majuscule(mot)
	return string.upper(mot:sub(1, 1)) .. string.lower(mot:sub(2))
end
function Noms.anglais(nom)
	if type(nom) ~= "string" then
		return nom
	end
	if cacheAnglais[nom] then
		return cacheAnglais[nom]
	end
	local propre = nom:gsub("(%l)(%u)", "%1 %2"):gsub("[_%-%.]+", " "):gsub("%s*%d+%s*$", ""):gsub("%s+", " ")
	propre = propre:gsub("^%s+", ""):gsub("%s+$", "")
	local mots = {}
	for mot in propre:gmatch("%S+") do
		if not VIDES[string.lower(mot)] and not mot:match("^%d+$") then
			table.insert(mots, mot)
		end
	end
	local indiceNom = nil
	for i = #mots, 1, -1 do
		if NOMS[string.lower(mots[i])] then
			indiceNom = i
			break
		end
	end
	local resultat
	if not indiceNom then
		local dernier = mots[#mots]
		resultat = dernier and majuscule(dernier) or (propre ~= "" and propre or nom)
	else
		local adjectif = nil
		for i, mot in mots do
			if i ~= indiceNom and ADJ[string.lower(mot)] and not adjectif then
				adjectif = majuscule(mot)
			end
		end
		resultat = (adjectif and (adjectif .. " ") or "") .. majuscule(mots[indiceNom])
	end
	cacheAnglais[nom] = resultat
	return resultat
end

return Noms
