-- Carte figée : les bâtiments que les scripts construisent (bases, place du centre, boutiques, parcours, arène...)
-- sont aussi rangés dans la place, dans Workspace > MesBatiments, pour que tu puisses les modifier dans Studio.
--
-- Au lancement, chaque script construit encore son bâtiment (il en a besoin pour les boutons, les bases,
-- les classements...), puis il appelle CarteFigee.appliquer : le bâtiment construit devient TA version :
--   • une pièce que tu as bougée, agrandie, recolorée ou rendue transparente : pareil en jeu ;
--   • une pièce que tu as supprimée : supprimée en jeu ;
--   • une pièce que tu as ajoutée (copiée, insérée...) : ajoutée en jeu.
-- Les pièces que tu n'as pas touchées ne changent pas (le script garde la main dessus).
-- (Ce qui bouge tout seul, comme la statue qui tourne, suit encore le script.)
--
-- Chaque objet figé porte un attribut « Fige » : une empreinte de sa position, taille, couleur... au moment
-- où la carte a été figée. Si l'empreinte ne correspond plus, c'est que tu l'as modifié.
-- « FigeNb » : combien d'enfants il avait (pour savoir si tu en as supprimé).
local ServerStorage = game:GetService("ServerStorage")

local CarteFigee = {}

local NOM_DOSSIER = "MesBatiments"

-- le dossier de référence part dans ServerStorage dès le début : les joueurs ne le voient jamais
local function reference()
	local dossier = ServerStorage:FindFirstChild(NOM_DOSSIER)
	if dossier then
		return dossier
	end
	dossier = workspace:FindFirstChild(NOM_DOSSIER)
	if dossier then
		dossier.Parent = ServerStorage
	end
	return dossier
end
CarteFigee.reference = reference

local function arrondi(n)
	return math.floor(n * 100 + 0.5)
end

local function ajouterCFrame(t, cf)
	for _, n in { cf:GetComponents() } do
		table.insert(t, arrondi(n))
	end
end
local function ajouterVecteur(t, v)
	table.insert(t, arrondi(v.X))
	table.insert(t, arrondi(v.Y))
	table.insert(t, arrondi(v.Z))
end
local function ajouterCouleur(t, c)
	table.insert(t, math.floor(c.R * 255 + 0.5))
	table.insert(t, math.floor(c.G * 255 + 0.5))
	table.insert(t, math.floor(c.B * 255 + 0.5))
end

-- les valeurs qui comptent pour chaque sorte d'objet (celles qu'on recopie si tu les as changées)
local function valeurs(objet)
	local t = { objet.ClassName, objet.Name }
	if objet:IsA("BasePart") then
		ajouterCFrame(t, objet.CFrame)
		ajouterVecteur(t, objet.Size)
		ajouterCouleur(t, objet.Color)
		table.insert(t, objet.Material.Value)
		table.insert(t, objet.MaterialVariant)
		table.insert(t, arrondi(objet.Transparency))
		table.insert(t, arrondi(objet.Reflectance))
		table.insert(t, objet.CanCollide and 1 or 0)
		table.insert(t, objet.CastShadow and 1 or 0)
		if objet:IsA("Part") then
			table.insert(t, objet.Shape.Value)
		end
	elseif objet:IsA("Model") then
		ajouterCFrame(t, objet.WorldPivot)
	elseif objet:IsA("Light") then
		table.insert(t, arrondi(objet.Brightness))
		ajouterCouleur(t, objet.Color)
		table.insert(t, objet.Enabled and 1 or 0)
		if objet:IsA("PointLight") or objet:IsA("SpotLight") then
			table.insert(t, arrondi(objet.Range))
		end
	elseif objet:IsA("Decal") then
		table.insert(t, objet.Texture)
		ajouterCouleur(t, objet.Color3)
		table.insert(t, arrondi(objet.Transparency))
	else
		return nil
	end
	return t
end

-- empreinte = un nombre calculé à partir des valeurs (nil pour un objet sans position ni couleur)
function CarteFigee.empreinte(objet)
	local t = valeurs(objet)
	if not t then
		return nil
	end
	local texte = table.concat(t, ",")
	local h1, h2 = 5381, 52711
	for i = 1, #texte do
		local o = string.byte(texte, i)
		h1 = (h1 * 33 + o) % 2147483647
		h2 = (h2 * 31 + o) % 1048573
	end
	return h1 * 1048576 + h2 -- (moins de 2^53 : reste un nombre entier exact)
end

local function recopier(ref, objet)
	if ref:IsA("BasePart") then
		if objet.Anchored then
			objet.CFrame = ref.CFrame
		end
		objet.Size = ref.Size
		objet.Color = ref.Color
		objet.Material = ref.Material
		objet.MaterialVariant = ref.MaterialVariant
		objet.Transparency = ref.Transparency
		objet.Reflectance = ref.Reflectance
		objet.CanCollide = ref.CanCollide
		objet.CastShadow = ref.CastShadow
		if ref:IsA("Part") and objet:IsA("Part") then
			objet.Shape = ref.Shape
		end
	elseif ref:IsA("Model") then
		objet.WorldPivot = ref.WorldPivot
	elseif ref:IsA("Light") then
		objet.Brightness = ref.Brightness
		objet.Color = ref.Color
		objet.Enabled = ref.Enabled
		if ref:IsA("PointLight") or ref:IsA("SpotLight") then
			objet.Range = ref.Range
		end
	elseif ref:IsA("Decal") then
		objet.Texture = ref.Texture
		objet.Color3 = ref.Color3
		objet.Transparency = ref.Transparency
	end
end

local function cle(objet)
	return objet.Name .. "\0" .. objet.ClassName
end

local function noter(bilan, texte)
	if #bilan.details < 200 then
		table.insert(bilan.details, texte)
	end
end

-- compare la version construite (objet) à la tienne (ref), et met la tienne
local function reconcilier(ref, objet, bilan)
	local attendu = ref:GetAttribute("Fige")
	if attendu ~= nil and CarteFigee.empreinte(ref) ~= attendu then
		noter(bilan, "modifié : " .. objet:GetFullName())
		if not bilan.essai then
			recopier(ref, objet)
		end
		bilan.modifies += 1
	end

	local enfantsRef = ref:GetChildren()
	local enfantsObjet = objet:GetChildren()
	-- 1) on associe chaque pièce construite à la tienne par son empreinte d'origine
	local parEmpreinte = {}
	for _, r in enfantsRef do
		local e = r:GetAttribute("Fige")
		if e ~= nil then
			local k = cle(r) .. "\0" .. e
			parEmpreinte[k] = parEmpreinte[k] or {}
			table.insert(parEmpreinte[k], r)
		end
	end
	local paires = {}
	local refPrise = {}
	local restesObjet = {}
	for _, o in enfantsObjet do
		local e = CarteFigee.empreinte(o)
		local liste = e ~= nil and parEmpreinte[cle(o) .. "\0" .. e]
		local r = liste and table.remove(liste, 1)
		if r then
			refPrise[r] = true
			table.insert(paires, { r, o })
		else
			table.insert(restesObjet, o)
		end
	end
	-- 2) le reste : dans l'ordre, par nom et sorte (objets sans position, ou qui ont déjà bougé tout seuls)
	local restesRef = {}
	for _, r in enfantsRef do
		if not refPrise[r] then
			local k = cle(r)
			restesRef[k] = restesRef[k] or {}
			table.insert(restesRef[k], r)
		end
	end
	local orphelins = {}
	for _, o in restesObjet do
		local liste = restesRef[cle(o)]
		local r = liste and table.remove(liste, 1)
		if r then
			table.insert(paires, { r, o })
		else
			table.insert(orphelins, o)
		end
	end
	for _, p in paires do
		reconcilier(p[1], p[2], bilan)
	end
	-- 3) tes ajouts : une pièce de ta version que le script n'a pas construite.
	-- (Si le script a construit autant d'enfants qu'au moment où la carte a été figée, tout ce qui reste vient de toi,
	-- même une copie d'une pièce figée ; sinon on n'ajoute que les pièces sans empreinte.)
	local toutConstruit = (ref:GetAttribute("FigeNb") or 0) == #enfantsObjet
	for _, liste in restesRef do
		for _, r in liste do
			if toutConstruit or r:GetAttribute("Fige") == nil then
				noter(bilan, "ajouté : " .. objet:GetFullName() .. "." .. r.Name)
				if not bilan.essai then
					local copie = r:Clone()
					for _, d in copie:GetDescendants() do
						if d:IsA("BaseScript") then
							d.Enabled = false -- (pas de script caché dans la carte)
						end
					end
					copie.Parent = objet
				end
				bilan.ajoutes += 1
			else
				bilan.absents += 1 -- figé, mais pas construit cette fois (objet qui dépend du moment) : on laisse
			end
		end
	end
	-- 4) tes suppressions : le script a construit une pièce qui n'est plus dans ta version.
	-- Seulement si le script a construit exactement autant d'enfants qu'au moment où la carte a été figée
	-- (sinon ce sont des objets du moment, comme un pet ou un effet : on n'y touche pas).
	if #orphelins > 0 then
		if toutConstruit then
			for _, o in orphelins do
				noter(bilan, "supprimé : " .. o:GetFullName())
				if not bilan.essai then
					o:Destroy()
				end
				bilan.supprimes += 1
			end
		else
			bilan.inconnus += #orphelins
			noter(bilan, ("inconnus (%d) sous %s : figé %s, construit %d"):format(#orphelins, objet:GetFullName(), tostring(ref:GetAttribute("FigeNb")), #enfantsObjet))
		end
	end
end

-- chemin = noms dans MesBatiments, ex. { "Carte", "Base3" } ; numero = lequel quand plusieurs ont le même nom
-- essai = vrai : ne change rien, dit seulement ce qui serait changé
function CarteFigee.appliquer(objet, chemin, numero, essai)
	local dossier = reference()
	if not dossier or not objet then
		return nil
	end
	local ref = dossier
	chemin = chemin or { objet.Name }
	for n, nom in chemin do
		if n == #chemin and numero then
			local trouves = {}
			for _, enfant in ref:GetChildren() do
				if enfant.Name == nom then
					table.insert(trouves, enfant)
				end
			end
			ref = trouves[numero]
		else
			ref = ref:FindFirstChild(nom)
		end
		if not ref then
			return nil -- pas dans MesBatiments : on garde la version du script
		end
	end
	local bilan = { modifies = 0, ajoutes = 0, supprimes = 0, absents = 0, inconnus = 0, essai = essai, details = {} }
	reconcilier(ref, objet, bilan)
	if not essai and bilan.modifies + bilan.ajoutes + bilan.supprimes > 0 then
		print(("[MesBatiments] %s : %d modifiés, %d ajoutés, %d supprimés"):format(table.concat(chemin, "."), bilan.modifies, bilan.ajoutes, bilan.supprimes))
	end
	return bilan
end

-- prépare un dossier figé (utilisé une fois dans Studio, quand on fige la carte) : empreintes et nombres d'enfants
function CarteFigee.marquer(racine)
	local n = 0
	for _, d in racine:GetDescendants() do
		local e = CarteFigee.empreinte(d)
		if e ~= nil then
			d:SetAttribute("Fige", e)
		end
		if #d:GetChildren() > 0 then
			d:SetAttribute("FigeNb", #d:GetChildren())
		end
		n += 1
		if n % 3000 == 0 then
			task.wait()
		end
	end
	return n
end

return CarteFigee
