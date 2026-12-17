-- Compagnons : le meilleur pet de chaque joueur (ou son favori le plus fort) le suit partout en marchant.
-- Chaque joueur affiche et anime les compagnons de tout le monde chez lui (rien ne passe par le réseau à chaque image).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local ModelesPets = require(Shared:WaitForChild("ModelesPets"))

local DISTANCE_VISIBLE = 160
local dossier = Instance.new("Folder")
dossier.Name = "Compagnons"
dossier.Parent = workspace

local compagnons = {} -- [joueur] = { modele, nom, position, direction, marche, phase, saut }

local parametres = RaycastParams.new()
parametres.FilterType = Enum.RaycastFilterType.Exclude
parametres.RespectCanCollide = true -- il marche sur le sol, pas sur les zones invisibles

local function retirer(joueur)
	local c = compagnons[joueur]
	if c then
		c.modele:Destroy()
		compagnons[joueur] = nil
	end
end

local function creer(joueur)
	retirer(joueur)
	local nom = joueur:GetAttribute("Compagnon")
	local pet = nom and Config.PETS_PAR_NOM[nom]
	if not pet then
		return
	end
	-- taille raisonnable : un Titan reste plus grand, mais pas énorme à côté du joueur
	local echelle = math.clamp(0.42 * (pet.taille or 1), 0.32, 1.1)
	local modele = ModelesPets.creer(pet.couleur or Config.RARETES[pet.rarete].couleur, echelle, pet.forme, pet)
	modele.Name = joueur.Name
	modele.Parent = dossier
	compagnons[joueur] = { modele = modele, nom = nom, position = nil, direction = CFrame.new(), marche = 0, phase = math.random() * 10 }
end

local function brancher(joueur)
	joueur:GetAttributeChangedSignal("Compagnon"):Connect(function()
		creer(joueur)
	end)
	creer(joueur)
end
for _, joueur in Players:GetPlayers() do
	brancher(joueur)
end
Players.PlayerAdded:Connect(brancher)
Players.PlayerRemoving:Connect(retirer)

RunService.RenderStepped:Connect(function(dt)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local exclus = { dossier }
	for _, joueur in Players:GetPlayers() do
		if joueur.Character then
			table.insert(exclus, joueur.Character)
		end
	end
	parametres.FilterDescendantsInstances = exclus
	local t = os.clock()
	for joueur, c in compagnons do
		local perso = joueur.Character
		local racine = perso and perso:FindFirstChild("HumanoidRootPart")
		if not racine or (racine.Position - camera.CFrame.Position).Magnitude > DISTANCE_VISIBLE then
			if c.modele.Parent then
				c.modele.Parent = nil
			end
			c.position = nil
		else
			if c.modele.Parent ~= dossier then
				c.modele.Parent = dossier
			end
			-- place visée : derrière le joueur, juste un peu sur le côté
			local cible = (racine.CFrame * CFrame.new(2, 0, 4.2)).Position
			if not c.position or (c.position - cible).Magnitude > 40 then
				c.position = cible -- trop loin (téléporté) : il réapparaît à côté
			end
			local ecart = (cible - c.position) * Vector3.new(1, 0, 1)
			local distance = ecart.Magnitude
			local enMarche = distance > 0.6
			if enMarche then
				-- plus il est loin, plus il court
				local vitesse = math.clamp(distance * 3, 6, 40)
				c.position += ecart.Unit * math.min(distance, vitesse * dt)
				c.direction = c.direction:Lerp(CFrame.lookAt(Vector3.zero, ecart.Unit), math.min(1, dt * 10))
			else
				-- à l'arrêt, il regarde dans la même direction que son joueur
				local regard = racine.CFrame.LookVector * Vector3.new(1, 0, 1)
				if regard.Magnitude > 0.01 then
					c.direction = c.direction:Lerp(CFrame.lookAt(Vector3.zero, regard.Unit), math.min(1, dt * 4))
				end
			end
			c.marche += ((enMarche and 1 or 0) - c.marche) * math.min(1, dt * 8)
			-- il colle au sol (escaliers, collines...)
			local sol = c.position.Y
			local resultat = workspace:Raycast(Vector3.new(c.position.X, racine.Position.Y + 2, c.position.Z), Vector3.new(0, -14, 0), parametres)
			if resultat then
				sol = resultat.Position.Y
			else
				sol = racine.Position.Y - 3
			end
			c.position = Vector3.new(c.position.X, c.position.Y + (sol - c.position.Y) * math.min(1, dt * 15), c.position.Z)
			-- quand le joueur saute, le compagnon fait un petit bond lui aussi
			local humanoide = perso:FindFirstChildOfClass("Humanoid")
			local bond = 0
			if humanoide and humanoide.FloorMaterial == Enum.Material.Air then
				bond = math.abs(math.sin(t * 8)) * 0.8
			end
			ModelesPets.animer(c.modele, CFrame.new(c.position + Vector3.new(0, bond, 0)) * c.direction, t + c.phase, c.marche, 0)
		end
	end
end)
