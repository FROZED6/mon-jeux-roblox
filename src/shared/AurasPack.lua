-- Les auras de TES packs (tout ce qui s'appelle « aura » dans ServerStorage ou Workspace).
-- Le serveur (Auras.server) appelle AurasPack.preparer() au démarrage :
--   1. il trouve chaque aura du pack (un modèle, un dossier, une pièce ou un attachement avec des effets),
--   2. il enlève les scripts, les sons et le mannequin (les pièces du corps deviennent invisibles),
--   3. il note chaque aura (nombre d'effets, quantité et taille des particules, rayons, lumières...),
--   4. il les classe de la plus simple à la plus impressionnante et les range dans ReplicatedStorage/AurasPack,
--   5. il écrit le classement dans la fenêtre Output : « [Auras] 1. Nom  note=...  -> rareté ».
-- Ensuite :
--   AurasPack.liste()                       : les auras rangées, de la plus simple à la plus belle
--   AurasPack.surPersonnage(unite, perso)   : pose l'aura sur un personnage (chaque effet à sa place sur le corps)
--   AurasPack.surPiece(unite, piece, echelle, force) : met tous les effets de l'aura dans une seule pièce (pour les pets)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AurasPack = {}

local function minuscule(s)
	return string.lower(s)
end

-- les pièces d'un mannequin (elles portent les effets, mais on ne doit pas les voir)
local PIECES_CORPS = {
	humanoidrootpart = { "HumanoidRootPart" },
	head = { "Head" },
	torso = { "Torso", "UpperTorso" },
	uppertorso = { "UpperTorso", "Torso" },
	lowertorso = { "LowerTorso", "Torso" },
	["left arm"] = { "Left Arm", "LeftUpperArm" },
	["right arm"] = { "Right Arm", "RightUpperArm" },
	["left leg"] = { "Left Leg", "LeftUpperLeg" },
	["right leg"] = { "Right Leg", "RightUpperLeg" },
	leftupperarm = { "LeftUpperArm", "Left Arm" },
	leftlowerarm = { "LeftLowerArm", "Left Arm" },
	lefthand = { "LeftHand", "Left Arm" },
	rightupperarm = { "RightUpperArm", "Right Arm" },
	rightlowerarm = { "RightLowerArm", "Right Arm" },
	righthand = { "RightHand", "Right Arm" },
	leftupperleg = { "LeftUpperLeg", "Left Leg" },
	leftlowerleg = { "LeftLowerLeg", "Left Leg" },
	leftfoot = { "LeftFoot", "Left Leg" },
	rightupperleg = { "RightUpperLeg", "Right Leg" },
	rightlowerleg = { "RightLowerLeg", "Right Leg" },
	rightfoot = { "RightFoot", "Right Leg" },
}

local function estEffet(d)
	return d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Light") or d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Sparkles")
end

local function contientEffets(o)
	if estEffet(o) then
		return true
	end
	for _, d in o:GetDescendants() do
		if estEffet(d) then
			return true
		end
	end
	return false
end

-- ===== Note d'une aura : plus elle a d'effets, plus ils sont fournis, gros et lumineux, plus elle est rare =====
local function maxSequence(seq)
	local m = 0
	for _, k in seq.Keypoints do
		m = math.max(m, k.Value + k.Envelope)
	end
	return m
end
local function moyenneSequence(seq)
	local s = 0
	for _, k in seq.Keypoints do
		s += k.Value
	end
	return s / #seq.Keypoints
end

-- un nombre utilisable (pas NaN, pas l'infini) : sinon 0
local function sur(x, maximum)
	if typeof(x) ~= "number" or x ~= x or x == math.huge or x == -math.huge then
		return 0
	end
	return math.clamp(x, 0, maximum or 1e6)
end

function AurasPack.noter(unite)
	local note = 0
	local r, g, b, poids = 0, 0, 0, 0
	for _, d in unite:GetDescendants() do
		if d:IsA("ParticleEmitter") then
			local vie = sur((d.Lifetime.Min + d.Lifetime.Max) / 2, 20)
			local taille = sur(maxSequence(d.Size), 50)
			local opacite = 1 - sur(moyenneSequence(d.Transparency), 1)
			local visible = sur(sur(d.Rate, 500) * vie * taille * taille * (0.5 + sur(d.LightEmission, 1)) * opacite)
			note += 12 + math.min(400, math.sqrt(visible) * 8)
			local p = math.max(0.1, visible)
			for _, k in d.Color.Keypoints do
				r += k.Value.R * p
				g += k.Value.G * p
				b += k.Value.B * p
				poids += p
			end
		elseif d:IsA("Beam") then
			note += 22 + math.min(30, sur(d.Width0 + d.Width1, 100) * 3)
		elseif d:IsA("Trail") then
			note += 14
		elseif d:IsA("Light") then
			note += 6 + math.min(20, sur(d.Brightness, 100) * sur(d.Range, 100) * 0.6)
		elseif d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Sparkles") then
			note += 8
		elseif d:IsA("BasePart") and d.Transparency < 0.95 then
			-- une vraie forme visible (anneau, ailes, halo...) rend l'aura plus spéciale
			note += 18
		end
	end
	local couleur = poids > 0 and Color3.new(math.clamp(r / poids, 0, 1), math.clamp(g / poids, 0, 1), math.clamp(b / poids, 0, 1)) or Color3.new(1, 1, 1)
	return math.floor(sur(note, 1e7) + 0.5), couleur
end

-- ===== Nettoyage d'une aura du pack =====
local INUTILES = { "LuaSourceContainer", "Sound", "Humanoid", "AnimationController", "Animator", "JointInstance", "WeldConstraint",
	"Constraint", "BodyMover", "ClickDetector", "ProximityPrompt", "LayerCollector", "Tool", "ForceField", "Explosion", "Clothing",
	"ShirtGraphic", "BodyColors", "CharacterMesh", "NoCollisionConstraint", "Animation", "Script", "ValueBase" }

local function nettoyer(modele)
	local mannequin = modele:FindFirstChildWhichIsA("Humanoid", true) ~= nil
	for _, d in modele:GetDescendants() do
		for _, classe in INUTILES do
			if d:IsA(classe) then
				d:Destroy()
				break
			end
		end
	end
	for _, d in modele:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
			d.CastShadow = false
			local n = minuscule(d.Name)
			local dansAccessoire = d:FindFirstAncestorWhichIsA("Accessory") ~= nil
			if PIECES_CORPS[n] then
				d:SetAttribute("Os", n)
			end
			-- le mannequin (les pièces du corps) est invisible, on ne garde que ses effets
			if PIECES_CORPS[n] or (mannequin and not dansAccessoire) then
				d.Transparency = 1
				for _, enfant in d:GetChildren() do
					if enfant:IsA("Decal") or enfant:IsA("SurfaceAppearance") then
						enfant:Destroy()
					end
				end
			end
		elseif d:IsA("ParticleEmitter") then
			d.Enabled = true
			-- un effet qui ne partait qu'avec un script (Rate 0) : on lui donne un débit doux
			if d.Rate <= 0 then
				d.Rate = 8
			end
		elseif d:IsA("Beam") or d:IsA("Trail") or d:IsA("Light") then
			d.Enabled = true
		end
	end
end

-- ===== Recherche des auras dans les packs =====
-- un « conteneur » sans pièce ni effet directement dedans est un dossier de rangement : on regarde dedans
local function estRangement(o)
	if not (o:IsA("Folder") or o:IsA("Model")) then
		return false
	end
	for _, enfant in o:GetChildren() do
		if enfant:IsA("BasePart") or enfant:IsA("Attachment") or estEffet(enfant) or enfant:IsA("Humanoid") then
			return false
		end
	end
	return true
end

local function chercherUnites(o, liste, profondeur)
	if profondeur > 6 or not contientEffets(o) then
		return
	end
	-- un groupe qui contient plusieurs auras complètes (ex. « Main Auras ») : on prend chaque aura séparément
	local sousAuras = {}
	if not o:FindFirstChildOfClass("Humanoid") then
		for _, enfant in o:GetChildren() do
			if (enfant:IsA("Model") or enfant:IsA("Folder")) and contientEffets(enfant) then
				table.insert(sousAuras, enfant)
			end
		end
	end
	if estRangement(o) or #sousAuras >= 2 then
		for _, enfant in (#sousAuras >= 2 and sousAuras or o:GetChildren()) do
			chercherUnites(enfant, liste, profondeur + 1)
		end
	else
		table.insert(liste, o)
	end
end

-- transforme une aura (modèle, dossier, pièce, attachement ou effet seul) en un modèle propre
local function enModele(o)
	local copie = o:Clone()
	local modele
	if copie:IsA("Model") then
		modele = copie
	else
		modele = Instance.new("Model")
		modele.Name = o.Name
		copie.Parent = modele
	end
	modele.Name = o.Name
	nettoyer(modele)
	-- les effets et attachements posés hors d'une pièce vont dans un cœur invisible (au centre du personnage)
	local coeur = nil
	for _, d in modele:GetDescendants() do
		if (d:IsA("Attachment") or estEffet(d)) and d.Parent and not d.Parent:IsA("BasePart") and not d.Parent:IsA("Attachment") then
			if not coeur then
				coeur = Instance.new("Part")
				coeur.Name = "Coeur"
				coeur.Size = Vector3.new(2, 2, 1)
				coeur.Transparency = 1
				coeur.Anchored = true
				coeur.CanCollide = false
				coeur.CanQuery = false
				coeur.CanTouch = false
				coeur.Massless = true
				coeur.Parent = modele
			end
			d.Parent = coeur
		end
	end
	-- la pièce de référence : la racine du mannequin, sinon le torse, sinon la plus grosse pièce
	local racine = nil
	for _, nom in { "humanoidrootpart", "torso", "uppertorso", "lowertorso" } do
		for _, d in modele:GetDescendants() do
			if d:IsA("BasePart") and minuscule(d.Name) == nom then
				racine = d
				break
			end
		end
		if racine then
			break
		end
	end
	if not racine then
		local plusGros = 0
		for _, d in modele:GetDescendants() do
			if d:IsA("BasePart") then
				local v = d.Size.X * d.Size.Y * d.Size.Z
				if v > plusGros and d.Name ~= "Coeur" then
					plusGros, racine = v, d
				end
			end
		end
		racine = racine or coeur
	end
	if not racine then
		modele:Destroy()
		return nil
	end
	racine:SetAttribute("Racine", true)
	if coeur and coeur ~= racine then
		coeur.CFrame = racine.CFrame
	end
	return modele
end

-- appelé une fois par le serveur
function AurasPack.preparer()
	local dossier = ReplicatedStorage:FindFirstChild("AurasPack") or Instance.new("Folder")
	dossier.Name = "AurasPack"
	dossier:ClearAllChildren()
	local packs = {}
	local function regarder(o, profondeur)
		if o == dossier or profondeur > 3 then
			return
		end
		if minuscule(o.Name):find("aura", 1, true) and contientEffets(o) then
			table.insert(packs, o)
			return
		end
		if o:IsA("Folder") or (o:IsA("Model") and profondeur == 0) then
			for _, enfant in o:GetChildren() do
				regarder(enfant, profondeur + 1)
			end
		end
	end
	for _, lieu in { game:GetService("ServerStorage"), workspace } do
		for _, enfant in lieu:GetChildren() do
			if not enfant:IsA("Terrain") and not enfant:IsA("Camera") then
				regarder(enfant, 0)
			end
		end
	end
	local unites = {}
	local vus = {}
	for _, pack in packs do
		local liste = {}
		chercherUnites(pack, liste, 0)
		for _, u in liste do
			local modele = enModele(u)
			if modele then
				local nom = modele.Name
				local n = 1
				while vus[nom] do
					n += 1
					nom = modele.Name .. " " .. n
				end
				vus[nom] = true
				modele.Name = nom
				local note, couleur = AurasPack.noter(modele)
				modele:SetAttribute("Note", note)
				modele:SetAttribute("Couleur", couleur)
				modele:SetAttribute("Pack", pack.Name)
				table.insert(unites, modele)
			end
		end
		print(("[Auras] pack « %s » : %d auras trouvées"):format(pack:GetFullName(), #liste))
	end
	table.sort(unites, function(a, b)
		return a:GetAttribute("Note") < b:GetAttribute("Note")
	end)
	for rang, modele in unites do
		modele:SetAttribute("Rang", rang)
		modele.Parent = dossier
	end
	dossier.Parent = ReplicatedStorage
	if #packs == 0 then
		print("[Auras] aucun pack d'auras trouvé (un dossier ou modèle avec « aura » dans le nom, dans ServerStorage)")
	end
	return unites
end

function AurasPack.liste()
	local dossier = ReplicatedStorage:FindFirstChild("AurasPack")
	local liste = dossier and dossier:GetChildren() or {}
	table.sort(liste, function(a, b)
		return (a:GetAttribute("Rang") or 0) < (b:GetAttribute("Rang") or 0)
	end)
	return liste
end

-- ===== Poser une aura sur un personnage =====
local function pieceDuCorps(perso, os)
	for _, nom in PIECES_CORPS[os] or {} do
		local p = perso:FindFirstChild(nom)
		if p and p:IsA("BasePart") then
			return p
		end
	end
	return nil
end

function AurasPack.surPersonnage(unite, perso)
	local racinePerso = perso:FindFirstChild("HumanoidRootPart")
	if not racinePerso then
		return nil
	end
	local copie = unite:Clone()
	copie.Name = "AuraPack"
	local racine = nil
	local pieces = {}
	for _, d in copie:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(pieces, d)
			if d:GetAttribute("Racine") then
				racine = d
			end
		end
	end
	racine = racine or pieces[1]
	if not racine then
		copie:Destroy()
		return nil
	end
	-- d'abord les décalages (avant de bouger quoi que ce soit)
	local decalages = {}
	for _, p in pieces do
		decalages[p] = racine.CFrame:ToObjectSpace(p.CFrame)
	end
	local cfRacine = racinePerso.CFrame
	local osRacine = racine:GetAttribute("Os")
	if osRacine and pieceDuCorps(perso, osRacine) then
		cfRacine = pieceDuCorps(perso, osRacine).CFrame
	end
	for _, p in pieces do
		local os = p:GetAttribute("Os")
		local cible = os and pieceDuCorps(perso, os)
		if cible then
			p.CFrame = cible.CFrame
		else
			cible = racinePerso
			p.CFrame = cfRacine * decalages[p]
		end
		p.Anchored = false
		local soudure = Instance.new("WeldConstraint")
		soudure.Part0 = cible
		soudure.Part1 = p
		soudure.Parent = p
	end
	copie.Parent = perso
	return copie
end

-- ===== Mettre tous les effets d'une aura dans une seule pièce (pets) =====
local function echelleSequence(seq, k)
	local points = {}
	for _, p in seq.Keypoints do
		table.insert(points, NumberSequenceKeypoint.new(p.Time, p.Value * k, p.Envelope * k))
	end
	return NumberSequence.new(points)
end

function AurasPack.surPiece(unite, piece, echelle, force)
	local copie = unite:Clone()
	force = force or 1
	local attachements, effets = {}, {}
	for _, d in copie:GetDescendants() do
		if d:IsA("Attachment") and d.Parent:IsA("BasePart") then
			table.insert(attachements, d)
		elseif estEffet(d) and d.Parent:IsA("BasePart") then
			table.insert(effets, d)
		end
	end
	for _, a in attachements do
		a.Position = a.Position * echelle * 0.6
		a.Parent = piece
	end
	for _, e in effets do
		e.Parent = piece
	end
	for _, d in piece:GetDescendants() do
		if d:IsA("ParticleEmitter") and not d:GetAttribute("Echelle") then
			d:SetAttribute("Echelle", true)
			d.Size = echelleSequence(d.Size, echelle * 0.6)
			d.Rate = d.Rate * force
			d.Speed = NumberRange.new(d.Speed.Min * echelle * 0.6, d.Speed.Max * echelle * 0.6)
		elseif d:IsA("Light") then
			d.Brightness = math.min(d.Brightness, 1)
		end
	end
	copie:Destroy()
end

return AurasPack
