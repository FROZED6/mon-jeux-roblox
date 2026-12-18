-- Auras : gagnées en ouvrant les coffres du boss (tirage RNG avec la chance du coffre).
-- Une aura obtenue est gardée pour toujours (attribut « Auras » du joueur, sauvegardé par Donnees.server).
-- On en équipe une dans le sac (onglet AURAS) : elle entoure ton personnage, tout le monde la voit.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Effets = require(Shared:WaitForChild("Effets"))
local AurasPack = require(Shared:WaitForChild("AurasPack"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local function remote(nom)
	local r = remotes:FindFirstChild(nom) or Instance.new("RemoteEvent")
	r.Name = nom
	r.Parent = remotes
	return r
end
local evObtenue = remote("AuraObtenue") -- serveur -> joueur : (indice de l'aura, indice du coffre, nouvelle ?)
local evEquiper = remote("EquiperAura") -- joueur -> serveur : (nom de l'aura, ou "" pour l'enlever)

local coffreAura = ServerStorage:FindFirstChild("CoffreAura") or Instance.new("BindableEvent")
coffreAura.Name = "CoffreAura"
coffreAura.Parent = ServerStorage

local function aurasDe(joueur)
	local liste = {}
	for nom in string.gmatch(joueur:GetAttribute("Auras") or "", "[^,]+") do
		if Config.AURAS_PAR_NOM[nom] then
			liste[nom] = true
		end
	end
	return liste
end

-- ===== Les auras de ton pack : chacune reçoit une place dans la liste des 50 auras, selon sa note =====
-- La plus simple va vers les auras communes, la plus impressionnante vers les plus rares.
-- Parmi les places proches, on prend celle dont la couleur ressemble le plus à l'aura du pack.
local VISUEL = {} -- [indice de l'aura] = modèle du pack
do
	local unites = AurasPack.preparer()
	local n = #unites
	local libres = {}
	for i = 1, #Config.AURAS do
		libres[i] = true
	end
	local function ecart(c1, c2)
		return (c1.R - c2.R) ^ 2 + (c1.G - c2.G) ^ 2 + (c1.B - c2.B) ^ 2
	end
	-- les auras du pack occupent les places de 1 sur 10 environ jusqu'à la toute dernière (s'il y en a assez, toutes)
	local premiere = n >= 40 and 1 or (n >= 15 and 4 or 8)
	for rang, unite in unites do
		local t = n > 1 and (rang - 1) / (n - 1) or 1
		local cible = math.floor(premiere + t * (#Config.AURAS - premiere) + 0.5)
		local couleur = unite:GetAttribute("Couleur") or Color3.new(1, 1, 1)
		local meilleure, meilleurScore = nil, math.huge
		for i = 1, #Config.AURAS do
			if libres[i] then
				local distance = math.abs(i - cible)
				local score = distance <= 3 and (distance * 0.15 + ecart(couleur, Config.AURAS[i].couleur)) or (10 + distance)
				if score < meilleurScore then
					meilleure, meilleurScore = i, score
				end
			end
		end
		if meilleure then
			libres[meilleure] = false
			VISUEL[meilleure] = unite
			local aura = Config.AURAS[meilleure]
			unite:SetAttribute("Aura", aura.nom)
			unite:SetAttribute("Rarete", Config.rareteAura(aura))
			print(("[Auras] %d. %s  (note %d)  -> %s, aura « %s » (1 sur %s)"):format(rang, unite.Name, unite:GetAttribute("Note"),
				Config.rareteAura(aura), aura.nom, Config.abreger(aura.un)))
		else
			print(("[Auras] %d. %s  (note %d)  -> pas de place (plus de 50 auras)"):format(rang, unite.Name, unite:GetAttribute("Note")))
		end
	end
end

-- ===== Le visuel de l'aura autour du personnage =====
local SCINTILLE = "rbxasset://textures/particles/sparkles_main.dds"
local FUMEE = "rbxasset://textures/particles/smoke_main.dds"
local FEU = "rbxasset://textures/particles/fire_main.dds"

local function sequence(couleur, style)
	if style == "arcenciel" then
		local points = {}
		for k = 0, 6 do
			table.insert(points, ColorSequenceKeypoint.new(k / 6, Color3.fromHSV(k / 6, 0.55, 1)))
		end
		return ColorSequence.new(points)
	end
	return ColorSequence.new(couleur:Lerp(Color3.new(1, 1, 1), 0.45), couleur)
end

local function emetteur(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.LightInfluence = 0
	for cle, valeur in props do
		(e :: any)[cle] = valeur
	end
	e.Parent = parent
	return e
end

local function retirerAura(perso)
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	if not racine then
		return
	end
	for _, d in racine:GetChildren() do
		if d.Name == "AuraJoueur" or d.Name == "AuraSol" then
			d:Destroy()
		end
	end
	for _, nom in { "AuraSol", "AuraPack" } do
		local vieux = perso:FindFirstChild(nom)
		while vieux do
			vieux:Destroy()
			vieux = perso:FindFirstChild(nom)
		end
	end
end

local function poserAura(perso, aura)
	retirerAura(perso)
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	if not racine or not aura then
		return
	end
	local i = aura.indice
	local force = 1 + i / #Config.AURAS * 1.5 -- les auras rares sont plus fournies
	local couleur = aura.couleur
	local couleurs = sequence(couleur, aura.style)
	local centre = Instance.new("Attachment")
	centre.Name = "AuraJoueur"
	centre.Parent = racine
	-- une aura de ton pack est liée à cette place : on pose la vraie aura du pack
	if VISUEL[i] then
		AurasPack.surPersonnage(VISUEL[i], perso)
		if aura.un >= 1000 then
			local lumiere = Instance.new("PointLight")
			lumiere.Color = couleur
			lumiere.Range = 8 + math.min(8, math.log10(aura.un))
			lumiere.Brightness = 0.7
			lumiere.Shadows = false
			lumiere.Parent = centre
		end
		return
	end
	-- un disque invisible sous les pieds, soudé au personnage : les particules partent du sol tout autour
	local sol = Instance.new("Part")
	sol.Name = "AuraSol"
	sol.Shape = Enum.PartType.Cylinder
	sol.Size = Vector3.new(0.2, 5, 5)
	sol.Transparency = 1
	sol.CanCollide = false
	sol.CanQuery = false
	sol.CanTouch = false
	sol.Massless = true
	sol.CFrame = racine.CFrame * CFrame.new(0, -2.8, 0) * CFrame.Angles(0, 0, math.rad(90))
	local soudure = Instance.new("WeldConstraint")
	soudure.Part0 = racine
	soudure.Part1 = sol
	soudure.Parent = sol
	sol.Parent = perso

	local style = aura.style
	-- base commune : de petites lueurs qui montent doucement autour du corps
	emetteur(centre, {
		Texture = SCINTILLE, Color = couleurs, LightEmission = 0.8,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.55 * force), NumberSequenceKeypoint.new(1, 0) }),
		Transparency = NumberSequence.new(0.05), Lifetime = NumberRange.new(1, 1.8), Rate = 14 * force, Speed = NumberRange.new(0.8, 2),
		SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 2, 0), Drag = 1,
	})
	-- pour toutes : un anneau de lueurs qui monte du sol autour des pieds (on voit bien qu'on porte une aura)
	emetteur(sol, {
		Texture = SCINTILLE, Color = couleurs, LightEmission = 1, EmissionDirection = Enum.NormalId.Right,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5 * force), NumberSequenceKeypoint.new(1, 0) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 0.8) }),
		Lifetime = NumberRange.new(0.9, 1.4), Rate = 16 * force, Speed = NumberRange.new(2.5, 4.5), SpreadAngle = Vector2.new(3, 3),
		Shape = Enum.ParticleEmitterShape.Disc, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
	})
	emetteur(sol, {
		Texture = FUMEE, Color = couleurs, LightEmission = 0.8, EmissionDirection = Enum.NormalId.Right,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 2.6) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.8, 1.2), Rate = 5 * force, Speed = NumberRange.new(1, 2), RotSpeed = NumberRange.new(-40, 40),
		Rotation = NumberRange.new(0, 360), Shape = Enum.ParticleEmitterShape.Disc, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
	})
	if style == "braise" then
		emetteur(sol, {
			Texture = FEU, Color = couleurs, LightEmission = 0.7, EmissionDirection = Enum.NormalId.Right,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6 * force), NumberSequenceKeypoint.new(1, 0) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) }),
			Lifetime = NumberRange.new(0.5, 0.9), Rate = 14 * force, Speed = NumberRange.new(2, 4), SpreadAngle = Vector2.new(10, 10),
			Shape = Enum.ParticleEmitterShape.Disc, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		})
	elseif style == "givre" then
		emetteur(centre, {
			Texture = SCINTILLE, Color = couleurs, LightEmission = 1,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0.05) }),
			Lifetime = NumberRange.new(1.5, 2.5), Rate = 8 * force, Speed = NumberRange.new(0.5, 1), SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -2, 0), RotSpeed = NumberRange.new(-90, 90),
		})
	elseif style == "bulles" then
		emetteur(sol, {
			Texture = SCINTILLE, Color = couleurs, LightEmission = 0.4, EmissionDirection = Enum.NormalId.Right,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 0.6 * force) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }),
			Lifetime = NumberRange.new(1.2, 2), Rate = 7 * force, Speed = NumberRange.new(1.5, 3), SpreadAngle = Vector2.new(15, 15),
			Shape = Enum.ParticleEmitterShape.Disc, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		})
	elseif style == "fumee" or style == "cosmique" then
		emetteur(sol, {
			Texture = FUMEE, Color = couleurs, LightEmission = style == "cosmique" and 0.6 or 0.1, EmissionDirection = Enum.NormalId.Right,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1 * force), NumberSequenceKeypoint.new(1, 2.4 * force) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }),
			Lifetime = NumberRange.new(1.2, 2), Rate = 6 * force, Speed = NumberRange.new(0.5, 1.5), RotSpeed = NumberRange.new(-30, 30),
			Rotation = NumberRange.new(0, 360), Shape = Enum.ParticleEmitterShape.Disc, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		})
		if style == "cosmique" then
			emetteur(centre, {
				Texture = SCINTILLE, Color = ColorSequence.new(Color3.new(1, 1, 1)), LightEmission = 1,
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.3), NumberSequenceKeypoint.new(1, 0) }),
				Lifetime = NumberRange.new(0.8, 1.4), Rate = 10 * force, Speed = NumberRange.new(2, 3), SpreadAngle = Vector2.new(180, 180), Drag = 2,
			})
		end
	elseif style == "eclairs" then
		emetteur(centre, {
			Texture = SCINTILLE, Color = couleurs, LightEmission = 1,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5 * force), NumberSequenceKeypoint.new(1, 0) }),
			Lifetime = NumberRange.new(0.15, 0.3), Rate = 18 * force, Speed = NumberRange.new(8, 14), SpreadAngle = Vector2.new(180, 180),
		})
	elseif style == "etoiles" or style == "arcenciel" then
		emetteur(sol, {
			Texture = SCINTILLE, Color = couleurs, LightEmission = 1, EmissionDirection = Enum.NormalId.Right,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0.5 * force), NumberSequenceKeypoint.new(1, 0) }),
			Lifetime = NumberRange.new(1.2, 1.8), Rate = 10 * force, Speed = NumberRange.new(2, 3.5), SpreadAngle = Vector2.new(5, 5),
			RotSpeed = NumberRange.new(-120, 120), Shape = Enum.ParticleEmitterShape.Disc, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		})
	end
	-- les auras à partir de 1 sur 100 éclairent autour d'elles
	if aura.un >= 100 then
		local lumiere = Instance.new("PointLight")
		lumiere.Color = couleur
		lumiere.Range = 6 + math.min(8, math.log10(aura.un))
		lumiere.Brightness = 0.7
		lumiere.Shadows = false
		lumiere.Parent = centre
	end
	-- les plus rares (1/10 millions et plus) ont en plus l'aura de lumière de tes packs d'effets (pack « Light »)
	if aura.un >= 1e7 and #AurasPack.liste() == 0 then
		for _, e in Effets.aura() do
			if e:IsA("ParticleEmitter") then
				e.Color = couleurs
			elseif e:IsA("Light") then
				e.Color = couleur
			end
			e.Parent = centre
		end
	end
end

local function rafraichir(joueur)
	local perso = joueur.Character
	if not perso then
		return
	end
	local nom = joueur:GetAttribute("AuraEquipee")
	local aura = nom and Config.AURAS_PAR_NOM[nom]
	if aura and aurasDe(joueur)[nom] then
		poserAura(perso, aura)
	else
		retirerAura(perso)
	end
end

local function brancher(joueur)
	joueur.CharacterAdded:Connect(function(perso)
		perso:WaitForChild("HumanoidRootPart", 10)
		task.wait(0.5)
		rafraichir(joueur)
	end)
	joueur:GetAttributeChangedSignal("AuraEquipee"):Connect(function()
		rafraichir(joueur)
	end)
	if joueur.Character then
		task.spawn(rafraichir, joueur)
	end
end
for _, joueur in Players:GetPlayers() do
	brancher(joueur)
end
Players.PlayerAdded:Connect(brancher)

evEquiper.OnServerEvent:Connect(function(joueur, nom)
	if typeof(nom) ~= "string" then
		return
	end
	if nom == "" then
		joueur:SetAttribute("AuraEquipee", "")
		return
	end
	if Config.AURAS_PAR_NOM[nom] and aurasDe(joueur)[nom] then
		joueur:SetAttribute("AuraEquipee", nom)
	end
end)

-- ===== Ouverture d'un coffre : tirage de l'aura =====
coffreAura.Event:Connect(function(joueur, indiceCoffre)
	if not joueur or joueur.Parent ~= Players then
		return
	end
	local coffre = Config.COFFRES_BOSS[indiceCoffre] or Config.COFFRES_BOSS[1]
	local indice = Config.tirerAura(coffre.chance)
	local aura = Config.AURAS[indice]
	local liste = aurasDe(joueur)
	local nouvelle = not liste[aura.nom]
	if nouvelle then
		local noms = {}
		for nom in liste do
			table.insert(noms, nom)
		end
		table.insert(noms, aura.nom)
		joueur:SetAttribute("Auras", table.concat(noms, ","))
	end
	-- la première aura (ou une meilleure que celle portée) est équipée toute seule
	local portee = Config.AURAS_PAR_NOM[joueur:GetAttribute("AuraEquipee") or ""]
	if not portee or aura.indice > portee.indice then
		task.delay(6, function()
			if joueur.Parent == Players then
				joueur:SetAttribute("AuraEquipee", aura.nom)
			end
		end)
	end
	evObtenue:FireClient(joueur, indice, table.find(Config.COFFRES_BOSS, coffre) or 1, nouvelle)
	if aura.un >= 1e5 then
		local evChat = remotes:FindFirstChild("MessageChat")
		if evChat then
			evChat:FireAllClients(joueur.DisplayName .. " got the aura " .. Config.en(aura.nom) .. " (1 in " .. Config.abreger(aura.un) .. ")!", aura.couleur)
		end
	end
end)
