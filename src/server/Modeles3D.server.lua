-- Modèles 3D insérés à la main (packs du Creator Store), rendus visibles pour les joueurs.
-- On cherche dans ServerStorage ET dans Workspace :
--   * les packs dont le nom commence par « Pets » (ex. « Pets petit », « Pets moyen », « Pets grand »)
--     ou un dossier « PacksPets »  -> ReplicatedStorage/ModelesPets3D/<Petit|Moyen|Grand>/<nom du pet>
--   * les packs dont le nom contient « oeuf », « œuf » ou « egg » -> ReplicatedStorage/ModelesOeufs3D
--   * les modèles dont le nom contient « yeti », « golem » ou « boss » -> ServerStorage/ModelesBoss3D (boss du centre)
--   * les packs d'objets (nom qui commence par « Pack », sauf PackArmes et PackArbres, ou qui contient
--     low poly, model, ring, gem, diamond, roche, rock, food, nourriture ; ou un modèle seul dans ServerStorage) -> ReplicatedStorage/ModelesObjets3D (pour les reliques)
-- Les packs posés dans Workspace sont rangés dans ServerStorage pour ne pas traîner sur la carte.
-- Les scripts venus de l'extérieur sont enlevés, et tout est ancré et sans collision.
-- La liste complète des noms est écrite dans la fenêtre Output (pour faire les associations).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local function nettoyer(objet)
	local tout = objet:GetDescendants()
	table.insert(tout, objet)
	for _, d in tout do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
end

-- un modèle « du haut » : pas un morceau d'un autre modèle du pack
local function modelesDuHaut(racine)
	local liste = {}
	for _, d in racine:GetDescendants() do
		local estModele = d:IsA("Model") and d:FindFirstChildWhichIsA("BasePart", true) ~= nil
		local estPiece = d:IsA("MeshPart") and not d.Parent:IsA("Model") and not d.Parent:IsA("BasePart")
		if estModele or estPiece then
			-- pas un morceau d'un autre modèle (ni une pièce collée sous une autre pièce : yeux, lueur, ailes...),
			-- et pas rangé dans un dossier d'auras ou d'effets du pack
			local parent, dedans = d.Parent, false
			while parent and parent ~= racine do
				local n = string.lower(parent.Name)
				if parent:IsA("Model") or parent:IsA("BasePart") or n:find("aura", 1, true) or n:find("vfx", 1, true) or n:find("effect", 1, true)
					or n:find("particle", 1, true) then
					dedans = true
					break
				end
				parent = parent.Parent
			end
			if not dedans then
				table.insert(liste, d)
			end
		end
	end
	return liste
end

local function minuscule(s)
	return string.lower((s:gsub("Œ", "oe"):gsub("œ", "oe")))
end

local function taillePack(nom)
	local n = minuscule(nom)
	if n:find("grand") or n:find("large") or n:find("big") then
		return "Grand"
	elseif n:find("moyen") or n:find("medium") or n:find("mid") then
		return "Moyen"
	end
	return "Petit"
end

-- copie propre (une MeshPart seule devient un Model) ; « Meshes/chat-jelly_fruit_mesh » devient « chat jelly fruit »
local function copier(objet)
	local copie = objet:Clone()
	if copie.Name:sub(1, 7) == "Meshes/" then
		local propre = copie.Name:sub(8):gsub("_mesh$", ""):gsub("[_%-]", " ")
		copie.Name = propre
	end
	if copie:IsA("BasePart") then
		local m = Instance.new("Model")
		m.Name = copie.Name
		copie.Parent = m
		copie = m
	end
	nettoyer(copie)
	return copie
end

local function ranger(copie, dossier, vus)
	local nom = copie.Name
	vus[nom] = (vus[nom] or 0) + 1
	if vus[nom] > 1 then
		copie.Name = nom .. " " .. vus[nom]
	end
	copie.Parent = dossier
end

-- les effets des packs (particules, rayons, traînées, feu...) ne vont pas sur les pets : certains sont énormes.
-- Chaque pet reçoit déjà ses propres effets de rareté (Shared/ModelesPets.lua).
local function enleverEffets(modele)
	for _, d in modele:GetDescendants() do
		if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Sparkles")
			or d:IsA("Light") or d:IsA("Explosion") then
			d:Destroy()
		end
	end
end

-- Note « d'allure » d'un modèle de pet : plus il a l'air rare (détails, couleurs, néon, effets, texture,
-- nom qui sonne mythique), plus la note est haute. Les pets les plus rares et des œufs les plus loin
-- reçoivent les modèles les mieux notés ; les pets basiques reçoivent les modèles simples.
local MOTS_TRES_RARES = { "secret", "divine", "divin", "celest", "céleste", "mythic", "mythique", "god", "dieu", "galaxy", "galax", "cosmic", "cosmique",
	"void", "neant", "néant", "chaos", "primordial", "eternal", "éternel", "infinity", "infini", "omega" }
local MOTS_RARES = { "legend", "légend", "angel", "ange", "demon", "démon", "devil", "rainbow", "arc", "crystal", "cristal", "diamond", "diamant",
	"gold", "golden", "doré", "dragon", "phoenix", "phénix", "phenix", "unicorn", "licorne", "king", "roi", "queen", "reine", "emperor", "lord",
	"titan", "hydra", "hydre", "kraken", "neon", "néon", "shadow", "ombre", "dark", "inferno", "fire", "feu", "flame", "flamme", "ice", "glace",
	"frost", "thunder", "storm", "lightning", "spirit", "esprit", "ghost", "fantôme", "wing", "aile", "holy", "ancient", "ancien", "royal",
	"star", "étoile", "moon", "lune", "sun", "soleil", "magma", "lava", "lave", "toxic", "cyber", "robot", "mecha", "mega", "ultra", "huge",
	"giant", "géant", "griffin", "griffon", "wyvern", "serpent", "samurai", "ninja", "wizard", "mage", "knight", "chevalier", "elemental" }
local MOTS_BASIQUES = { "cat", "chat", "dog", "chien", "bunny", "rabbit", "lapin", "chick", "poussin", "chicken", "poule", "pig", "cochon", "cow",
	"vache", "mouse", "souris", "hamster", "duck", "canard", "frog", "grenouille", "puppy", "kitten", "chaton", "fish", "poisson", "bee", "abeille",
	"sheep", "mouton", "goat", "chèvre", "snail", "escargot", "turtle", "tortue", "bear", "ours", "fox", "renard", "panda", "penguin", "pingouin" }
local function noterPet(modele, taille)
	local parts, couleurs, nbCouleurs, neon, verre, texture, effets = 0, {}, 0, 0, 0, 0, 0
	for _, d in modele:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
			local c = d.Color
			local cle = math.floor(c.R * 6) .. "," .. math.floor(c.G * 6) .. "," .. math.floor(c.B * 6)
			if not couleurs[cle] then
				couleurs[cle] = true
				nbCouleurs += 1
			end
			if d.Material == Enum.Material.Neon then
				neon += 1
			elseif d.Material == Enum.Material.Glass or d.Material == Enum.Material.ForceField then
				verre += 1
			end
			if d:IsA("MeshPart") and d.TextureID ~= "" then
				texture += 1
			end
		elseif d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Fire") or d:IsA("Sparkles") or d:IsA("Light") then
			effets += 1
		elseif d:IsA("SurfaceAppearance") then
			texture += 1
		end
	end
	local note = math.log(1 + parts) * 5 + math.min(nbCouleurs, 10) * 1.4 + (neon > 0 and 7 or 0) + (verre > 0 and 3 or 0)
		+ (texture > 0 and 3 or 0) + math.min(effets, 6) * 2
		+ (taille == "Grand" and 5 or taille == "Moyen" and 2.5 or 0)
	local n = minuscule(modele.Name)
	local motRare = 0
	for _, mot in MOTS_TRES_RARES do
		if n:find(mot, 1, true) then
			motRare += 14
		end
	end
	for _, mot in MOTS_RARES do
		if n:find(mot, 1, true) then
			motRare += 7
		end
	end
	note += math.min(motRare, 28)
	if motRare == 0 then
		for _, mot in MOTS_BASIQUES do
			if n:find(mot, 1, true) then
				note -= 6
				break
			end
		end
	end
	return math.floor(note * 10 + 0.5) / 10
end

-- un « pet » qui n'en est pas un : un coffre, une caisse, un effet sans corps, ou une pièce sans forme (« Part »)
local MOTS_PAS_PET = { "chest", "coffre", "crate", "caisse", "treasure", "tresor", "trésor", "box", "loot", "effect", "effet", "vfx",
	"aura", "slash", "particle", "beam", "trail", "egg", "oeuf", "hatch", "podium", "stand", "platform", "base",
	"present", "pinata", "piñata", "book", "trophy", "trophee", "trophée", "gift" }
local function raisonRefusPet(modele)
	local n = minuscule(modele.Name)
	for _, mot in MOTS_PAS_PET do
		if n:find(mot, 1, true) then
			return mot
		end
	end
	if n == "part" or n == "model" or n == "meshpart" or n == "union" then
		return "pas de nom"
	end
	-- PAS DE RATS (demandé) : le mot « rat » seul, aussi dans « BabyRat » ou « rat_2 »
	local mots = " " .. string.lower((modele.Name:gsub("(%l)(%u)", "%1 %2"):gsub("[%p%d_]", " "))) .. " "
	if mots:find(" rats? ") or mots:find(" rata ") then
		return "rat"
	end
	-- des morceaux d'effets rangés à part dans certains packs (lueurs, yeux, boules de feu, lumières...)
	local base = n:gsub("%s%d+$", "")
	local MORCEAUX = { sa = true, extra = true, transparent = true, _prop = true, eyes = true, pupil = true, runes = true, glow = true, neon = true,
		wisp = true, snowflakes = true, fireball = true, lightsa = true, lightsb = true, blackhole_dots = true, galaxy = true, sphere = true, body = true }
	if MORCEAUX[base] then
		return "morceau d'effet"
	end
	-- il faut un vrai corps : assez de pièces visibles et pleines
	local volume, total = 0, 0
	for _, d in modele:GetDescendants() do
		if d:IsA("BasePart") then
			local v = d.Size.X * d.Size.Y * d.Size.Z
			total += v
			if d.Transparency < 0.6 and d.Material ~= Enum.Material.ForceField then
				volume += v
			end
		end
	end
	if volume <= 0 or volume < total * 0.15 then
		return "effet sans corps"
	end
	return nil
end

-- on regroupe les packs trouvés
local EXCLUS = { packarmes = true, packarbres = true }
local packsPets, packsOeufs, packsObjets, boss, effets = {}, {}, {}, {}, {}
for _, lieu in { ServerStorage, workspace } do
	for _, enfant in lieu:GetChildren() do
		local n = minuscule(enfant.Name)
		if n:sub(1, 4) == "pets" or n == "packspets" then
			table.insert(packsPets, enfant)
		elseif n:find("oeuf") or n:find("egg") then
			table.insert(packsOeufs, enfant)
		elseif n == "light" or n:find("aura") or n:find("spark") or n:find("electr") or n:find("lightning") or n:find("snow") or n:find("neige") or n:find("effect") or n:find("effet") or n:find("glow") or n:find("particle") or enfant:IsA("ParticleEmitter") then
			table.insert(effets, enfant)
		elseif n:find("yeti") or n:find("golem") or n:find("boss") then
			table.insert(boss, enfant)
		elseif n:find("sword", 1, true) then
			-- le pack « Sword » sert aux armes (Boss.server.lua)
		elseif n:find("fleur") or n:find("flower") then
			-- les fleurs servent au décor (Monde.server.lua)
		elseif not EXCLUS[n] and (n:sub(1, 4) == "pack" or n:find("low", 1, true) or n:find("model", 1, true) or n:find("ring") or n:find("gem") or n:find("diamond") or n:find("roche") or n:find("rock") or n:find("food")
			or n:find("nourriture") or n:find("bouffe")) then
			table.insert(packsObjets, enfant)
		elseif lieu == ServerStorage and (enfant:IsA("Model") or enfant:IsA("BasePart")) and not EXCLUS[n]
			and not (n:find("lamp") or n:find("lantern") or n:find("fence") or n:find("cloture") or n:find("arbre") or n:find("tree")) then
			-- un modèle seul posé dans ServerStorage (ex. « Tabasco », « Banana Peel ») : un objet possible
			table.insert(packsObjets, enfant)
		end
	end
end
-- le yeti peut aussi être rangé dans un des packs de pets
for _, pack in packsPets do
	for _, d in pack:GetDescendants() do
		if d:IsA("Model") and minuscule(d.Name):find("yeti") then
			table.insert(boss, d)
			break
		end
	end
end

-- SONS : tous les sons posés dans ServerStorage (seuls, ou dans un dossier « Sons » / « Sounds »)
-- -> ReplicatedStorage/Sons3D, pour les bruitages (voir Sons.REMPLACEMENTS)
local dossierSons = Instance.new("Folder")
dossierSons.Name = "Sons3D"
-- (on cherche partout dans ServerStorage, et aussi les sons posés directement dans Workspace ou SoundService,
-- pour ne jamais rater tes sons de secret / mythique / légendaire, même rangés dans un modèle)
do
	local liste = {}
	for _, d in ServerStorage:GetDescendants() do
		if d:IsA("Sound") then
			table.insert(liste, d)
		end
	end
	for _, endroit in { workspace, game:GetService("SoundService") } do
		for _, d in endroit:GetChildren() do
			if d:IsA("Sound") then
				table.insert(liste, d)
			end
		end
	end
	for _, son in liste do
		son:Clone().Parent = dossierSons
		print("[Sons] " .. son.Name .. " (" .. son:GetFullName() .. ")")
	end
end
dossierSons.Parent = ReplicatedStorage

-- les packs posés sur la carte vont dans ServerStorage
for _, liste in { packsPets, packsOeufs, packsObjets } do
	for _, pack in liste do
		if pack.Parent == workspace then
			pack.Parent = ServerStorage
		end
	end
end
for _, b in boss do
	if b.Parent == workspace then
		b.Parent = ServerStorage
	end
end

-- PETS : ModelesPets3D/Petit, /Moyen, /Grand
local dossierPets = Instance.new("Folder")
dossierPets.Name = "ModelesPets3D"
local sousDossiers, vusParTaille = {}, {}
for _, taille in { "Petit", "Moyen", "Grand" } do
	local f = Instance.new("Folder")
	f.Name = taille
	f.Parent = dossierPets
	sousDossiers[taille] = f
	vusParTaille[taille] = {}
end
for _, pack in packsPets do
	-- un dossier « PacksPets » peut contenir les packs petit/moyen/grand
	local sousPacks = {}
	for _, enfant in pack:GetChildren() do
		if minuscule(enfant.Name):sub(1, 4) == "pets" and not enfant:IsA("BasePart") then
			table.insert(sousPacks, enfant)
		end
	end
	if #sousPacks == 0 then
		sousPacks = { pack }
	end
	for _, sousPack in sousPacks do
		local taille = taillePack(sousPack.Name)
		local noms = {}
		local refuses = {}
		for _, objet in modelesDuHaut(sousPack) do
			if not minuscule(objet.Name):find("yeti") then
				local copie = copier(objet)
				copie:SetAttribute("Note", noterPet(copie, taille))
				enleverEffets(copie)
				local raison = raisonRefusPet(copie)
				if raison then
					table.insert(refuses, copie.Name .. " (" .. raison .. ")")
					copie:Destroy()
				else
					ranger(copie, sousDossiers[taille], vusParTaille[taille])
					table.insert(noms, copie.Name .. " [" .. tostring(copie:GetAttribute("Note")) .. "]")
				end
			end
		end
		print(("[Pets] %s (%s) : %d modèles -> %s"):format(sousPack.Name, taille, #noms, table.concat(noms, ", ")))
		if #refuses > 0 then
			print(("[Pets] pas des pets, ignorés : %s"):format(table.concat(refuses, ", ")))
		end
	end
end
dossierPets.Parent = ReplicatedStorage

-- OEUFS
local dossierOeufs = Instance.new("Folder")
dossierOeufs.Name = "ModelesOeufs3D"
local vusOeufs = {}
for _, pack in packsOeufs do
	local noms = {}
	local objets = (pack:IsA("Model") and #modelesDuHaut(pack) == 0) and { pack } or modelesDuHaut(pack)
	for _, objet in objets do
		local copie = copier(objet)
		ranger(copie, dossierOeufs, vusOeufs)
		table.insert(noms, copie.Name)
	end
	print(("[Oeufs] %s : %d modèles -> %s"):format(pack.Name, #noms, table.concat(noms, ", ")))
end
dossierOeufs.Parent = ReplicatedStorage

-- OBJETS (reliques)
-- Un pack (« Low Poly Props », « Prop Pack »...) est une BIBLIOTHÈQUE : plein d'objets séparés rangés ensemble.
-- On ne prend jamais le pack entier comme un seul objet : on le découpe en ses objets, un par un.
-- Les morceaux de construction et les gros meubles (murs, sols, portes, tables, lits...) ne deviennent pas
-- des objets à trouver : ils sont rangés dans ServerStorage/DecorProps pour décorer la carte.
local MOTS_DECOR = { "wall", "mur", "floor", "sol", "door", "porte", "window", "fenetre", "fenêtre", "stair", "escalier", "roof", "toit",
	"fence", "cloture", "clôture", "table", "chair", "chaise", "bed", "lit", "shelf", "etagere", "étagère", "cabinet", "sofa", "couch",
	"beam", "poutre", "pillar", "pilier", "plank", "planche", "tile", "brick", "brique", "rock", "roche", "tree", "arbre", "bush", "grass",
	"house", "maison", "building", "bench", "banc", "desk", "bureau", "counter", "comptoir", "wardrobe", "armoire", "big",
	-- les pierres et cailloux ne sont pas des objets de pilier (ce sont les pierres qu'on ouvre) : décor seulement
	"stone", "pierre", "pebble", "boulder", "rocher", "caillou", "minerai", "geode", "géode", "cliff", "falaise" }
local function estDecor(nom)
	local n = minuscule(nom)
	for _, mot in MOTS_DECOR do
		if n:find(mot, 1, true) then
			return true
		end
	end
	return false
end
-- vrai si ce modèle est un rangement d'objets séparés (beaucoup d'enfants éloignés les uns des autres)
local function estBibliotheque(modele)
	if not modele:IsA("Model") and not modele:IsA("Folder") then
		return false
	end
	local enfants = {}
	for _, e in modele:GetChildren() do
		if e:IsA("BasePart") or ((e:IsA("Model") or e:IsA("Folder")) and e:FindFirstChildWhichIsA("BasePart", true)) then
			table.insert(enfants, e)
		end
	end
	if modele:IsA("Folder") then
		return #enfants > 0
	end
	if #enfants < 5 then
		return false
	end
	local tailles = {}
	for _, e in enfants do
		local t = e:IsA("BasePart") and e.Size or select(2, (e :: any):GetBoundingBox())
		table.insert(tailles, t.Magnitude)
	end
	table.sort(tailles)
	local mediane = tailles[math.ceil(#tailles / 2)]
	local _, total = modele:GetBoundingBox()
	return total.Magnitude > mediane * 4
end
local function decouper(objet, liste)
	if estBibliotheque(objet) then
		for _, e in objet:GetChildren() do
			if e:IsA("BasePart") or ((e:IsA("Model") or e:IsA("Folder")) and e:FindFirstChildWhichIsA("BasePart", true)) then
				decouper(e, liste)
			end
		end
	else
		table.insert(liste, objet)
	end
end
-- les morceaux d'effets (VFX) ne sont JAMAIS des objets : « Part 12 », burst, flare, light ray, flipbook, smoke...
local MOTS_EFFET = { "burst", "flare", "light", "ray", "flipbook", "crescent", "octagon", "pentagon", "hexagon", "spinny", "spin", "smoke",
	"vortex", "thing", "circle", "baseplate", "glow", "beam", "effect", "effet", "vfx", "particle", "sparkle", "shockwave", "wave", "slash",
	"trail", "aura", "flash", "explosion", "swirl", "wisp", "spark", "shine", "orb", "halo", "fx", "impact", "blast", "dust", "fog", "mist", "cloud" }
local function estEffet(objet)
	local n = minuscule(objet.Name)
	local base = n:gsub("[%s_]*%d+$", "")
	if base == "part" or base == "meshpart" or base == "union" or base == "model" or base == "" then
		return true
	end
	for _, mot in MOTS_EFFET do
		if n:find(mot, 1, true) then
			return true
		end
	end
	-- surtout du néon, du transparent ou des particules, et presque pas de vraie matière : un effet
	local volume, plein, effets = 0, 0, 0
	for _, d in (objet:IsA("BasePart") and { objet } or {}) do
		volume += d.Size.X * d.Size.Y * d.Size.Z
	end
	for _, d in objet:GetDescendants() do
		if d:IsA("BasePart") then
			local v = d.Size.X * d.Size.Y * d.Size.Z
			volume += v
			if d.Transparency < 0.5 and d.Material ~= Enum.Material.Neon and d.Material ~= Enum.Material.ForceField then
				plein += v
			end
		elseif d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") then
			effets += 1
		end
	end
	if objet:IsA("BasePart") and objet.Transparency < 0.5 and objet.Material ~= Enum.Material.Neon and objet.Material ~= Enum.Material.ForceField then
		plein += objet.Size.X * objet.Size.Y * objet.Size.Z
	end
	return volume <= 0 or plein < volume * 0.3 or (effets > 0 and plein < volume * 0.6)
end
local dossierDecor = ServerStorage:FindFirstChild("DecorProps") or Instance.new("Folder")
dossierDecor.Name = "DecorProps"
dossierDecor.Parent = ServerStorage
local dossierObjets = Instance.new("Folder")
dossierObjets.Name = "ModelesObjets3D"
local vusObjets = {}
for _, pack in packsObjets do
	local noms = {}
	local objets = {}
	if pack:IsA("BasePart") then
		objets = { pack }
	else
		for _, haut in modelesDuHaut(pack) do
			decouper(haut, objets)
		end
		-- un modèle seul (ex. « Ring ») : c'est lui l'objet ; un pack rangé en vrac : on le découpe
		if #objets == 0 then
			decouper(pack, objets)
		elseif #objets == 1 and objets[1] == pack then
			objets = { pack }
		end
	end
	local ignores, decor, nbEffets = {}, 0, 0
	for _, objet in objets do
		if estEffet(objet) then
			nbEffets += 1
			continue
		end
		local nPack = minuscule(pack.Name)
		local packDePierres = nPack:find("rock", 1, true) or nPack:find("stone", 1, true) or nPack:find("pierre", 1, true) or nPack:find("roche", 1, true)
		if estDecor(objet.Name) or (estDecor(pack.Name) and #objets == 1) or packDePierres then
			local copieDecor = copier(objet)
			copieDecor.Parent = dossierDecor
			decor += 1
			continue
		end
		local copie = copier(objet)
		-- les pièces invisibles (boîtes de collision, « Hitbox », racines...) sont enlevées : sinon l'objet est
		-- mesuré avec elles et devient minuscule (on ne le voyait plus). Le verre très transparent est un peu opacifié.
		local visibles = 0
		for _, d in copie:GetDescendants() do
			if d:IsA("BasePart") then
				local habille = d:FindFirstChildWhichIsA("Decal") or d:FindFirstChildWhichIsA("SurfaceGui")
				local nomPiece = string.lower(d.Name)
				local aide = nomPiece:find("hitbox", 1, true) or nomPiece:find("collision", 1, true) or nomPiece == "humanoidrootpart"
				if (d.Transparency >= 0.95 and not habille) or aide then
					d:Destroy()
				else
					if d.Transparency > 0.5 then
						d.Transparency = 0.5
					end
					visibles += 1
				end
			end
		end
		if visibles == 0 then
			table.insert(ignores, copie.Name)
			copie:Destroy()
		else
			-- tous les objets se mesurent pareil : la plus grande dimension visible
			ranger(copie, dossierObjets, vusObjets)
			table.insert(noms, copie.Name)
		end
	end
	print(("[Objets] %s : %d objets -> %s%s"):format(pack.Name, #noms, table.concat(noms, ", "),
		(decor > 0 and ("  (+" .. decor .. " meubles / décor rangés dans DecorProps)") or "") .. (nbEffets > 0 and ("  (" .. nbEffets .. " effets ignorés)") or "")))
	if #ignores > 0 then
		print(("[Objets] ignorés (rien de visible dedans) : %s"):format(table.concat(ignores, ", ")))
	end
end
dossierObjets.Parent = ReplicatedStorage

-- EFFETS (étincelles des pets et objets rares : voir Shared/Effets.lua)
local dossierEffets = Instance.new("Folder")
dossierEffets.Name = "Effets3D"
for _, e in effets do
	local liste = e:IsA("ParticleEmitter") and { e } or {}
	for _, d in e:GetDescendants() do
		-- particules, et aussi lumières, rayons et traînées (une aura peut en avoir)
		if d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Beam") or d:IsA("Trail") then
			table.insert(liste, d)
		end
	end
	-- un dossier par pack, à son nom (Sparks, Sparkle Effect, Sparkle, Snow...)
	local dossierPack = dossierEffets:FindFirstChild(e.Name) or Instance.new("Folder")
	dossierPack.Name = e.Name
	for _, emetteur in liste do
		emetteur:Clone().Parent = dossierPack
	end
	dossierPack.Parent = dossierEffets
	if e.Parent == workspace then
		e.Parent = ServerStorage
	end
	print(("[Effets] %s : %d effets"):format(e.Name, #liste))
end
dossierEffets.Parent = ReplicatedStorage

-- BOSS (le serveur les utilise pour le boss du centre : voir Config.BOSS.types)
local dossierBoss = Instance.new("Folder")
dossierBoss.Name = "ModelesBoss3D"
for _, b in boss do
	local copie = b:Clone()
	for _, d in copie:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") then
			d:Destroy()
		end
	end
	if copie:IsA("BasePart") then
		local m = Instance.new("Model")
		m.Name = copie.Name
		copie.Parent = m
		copie = m
	end
	copie.Parent = dossierBoss
	print("[Boss] trouvé : " .. b:GetFullName())
end
dossierBoss.Parent = ServerStorage
if #boss == 0 then
	print("[Boss] aucun modèle (nomme-le avec yeti, golem ou boss dedans)")
end

if #packsPets == 0 then
	print("[Pets] aucun pack trouvé : les noms doivent commencer par « Pets »")
end

-- ===== Fichiers refusés par Roblox (« Asset is not approved » / « archived ») =====
-- Ces images ou formes ne s'affichent jamais, mais chaque joueur essayait quand même de les télécharger
-- (lent, et des erreurs dans Output). OPTIMISATION : on les enlève tout de suite au lancement.
-- Une image refusée d'un effet est juste vidée ; un Decal ou une Texture refusé est supprimé.
-- Ajoute ici les numéros qu'Output signale.
do
	local REFUSES = { "12867093437", "13980004222", "14390491754", "14687560696", "80136769302887", "137024355544242", "81276431283103",
		"90967051533696", "112418500538896", "140010145594819", "106157690415710", "18883468256", "17822530082", "17070283628", "17006176759",
		"16345599248", "15576935481", "13378717718" }
	-- seulement les propriétés qui existent pour chaque sorte d'objet (plus de pcall sur chaque pièce : beaucoup plus rapide)
	local function proprietes(d)
		if d:IsA("MeshPart") then
			return { "MeshId", "TextureID" }
		elseif d:IsA("SpecialMesh") then
			return { "MeshId", "TextureId" }
		elseif d:IsA("Decal") or d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") then
			return { "Texture" }
		elseif d:IsA("SurfaceAppearance") then
			return { "ColorMap" }
		elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then
			return { "Image" }
		elseif d:IsA("Sound") then
			return { "SoundId" }
		end
		return nil
	end
	local function nettoyerRefuses(objet)
		local liste = proprietes(objet)
		if not liste then
			return
		end
		for _, prop in liste do
			local ok, valeur = pcall(function()
				return (objet :: any)[prop]
			end)
			if ok and typeof(valeur) == "string" and valeur ~= "" then
				for _, id in REFUSES do
					if valeur:find(id, 1, true) then
						print(("[Refusé] enlevé : %s (%s = %s)"):format(objet:GetFullName(), prop, id))
						-- un effet sans son image s'affiche en carrés noirs ou blancs : on l'enlève complètement
						if objet:IsA("Decal") or objet:IsA("ParticleEmitter") or objet:IsA("Beam") or objet:IsA("Trail") then
							objet:Destroy()
						else
							pcall(function()
								(objet :: any)[prop] = ""
							end)
						end
						return
					end
				end
			end
		end
	end
	for _, lieu in { ServerStorage, game:GetService("ReplicatedStorage"), workspace } do
		for _, d in lieu:GetDescendants() do
			nettoyerRefuses(d)
		end
		-- ce qui est ajouté plus tard (décor construit en arrière-plan, copies des packs) est nettoyé aussi
		lieu.DescendantAdded:Connect(nettoyerRefuses)
	end
end
