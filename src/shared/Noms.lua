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
local VIDES = { the = true, a = true, an = true, ["of"] = true, ["and"] = true, part = true, union = true, meshpart = true }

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
		table.insert(mots, mot)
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
		-- aucun mot connu : on garde le nom (nettoyé), Roblox le traduira si besoin
		cache[nom] = propre ~= "" and propre or nom
		return cache[nom]
	end
	local feminin = infosNom[2] == "f"
	local morceaux = { infosNom[1] }
	for i, mot in mots do
		if i ~= indiceNom then
			local m = string.lower(mot)
			local a = ADJ[m]
			if a then
				local texte = feminin and a[2] or a[1]
				if texte ~= "" then
					table.insert(morceaux, texte)
				end
			elseif NOMS[m] then
				-- un 2e nom -> « de ... » (« Treasure Chest » -> « Coffre de trésor »)
				table.insert(morceaux, "de " .. string.lower(NOMS[m][1]))
			elseif not VIDES[m] then
				table.insert(morceaux, mot)
			end
		end
	end
	local resultat = table.concat(morceaux, " ")
	cache[nom] = resultat
	return resultat
end

return Noms
