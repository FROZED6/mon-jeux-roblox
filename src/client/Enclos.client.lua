-- Fait vivre les pets des enclos : chaque joueur les affiche et les anime chez lui (plus fluide, moins lourd pour le serveur).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local ModelesPets = require(Shared:WaitForChild("ModelesPets"))

local carte = workspace:WaitForChild("Carte")
local VITESSE = 5 -- studs par seconde
local DISTANCE_VISIBLE = 350

local animaux = {} -- [StringValue] = infos du pet affiché

local function pointDansZone(zone)
	local demiX, demiZ = zone.Size.X / 2 - 3, zone.Size.Z / 2 - 3
	return (zone.CFrame * CFrame.new(math.random() * 2 * demiX - demiX, zone.Size.Y / 2, math.random() * 2 * demiZ - demiZ)).Position
end

local function retirer(valeur)
	local infos = animaux[valeur]
	if infos then
		infos.modele:Destroy()
		animaux[valeur] = nil
	end
end

local function afficher(valeur, zone)
	retirer(valeur)
	local pet = Config.PETS_PAR_NOM[valeur.Value]
	if not pet then
		return
	end
	local modele = ModelesPets.creer(Config.RARETES[pet.rarete].couleur, 1.1, pet.forme)
	local depart = pointDansZone(zone)
	modele:PivotTo(CFrame.new(depart))
	modele.Parent = workspace
	animaux[valeur] = {
		modele = modele,
		zone = zone,
		position = depart,
		cible = pointDansZone(zone),
		pause = math.random() * 2,
		direction = CFrame.new(),
		phase = math.random() * 10,
	}
end

local function suivreEnclos(dossier)
	local zone = dossier.Parent
	local function brancher(valeur)
		if valeur:IsA("StringValue") then
			afficher(valeur, zone)
			valeur.Changed:Connect(function()
				afficher(valeur, zone)
			end)
		end
	end
	for _, valeur in dossier:GetChildren() do
		brancher(valeur)
	end
	dossier.ChildAdded:Connect(brancher)
	dossier.ChildRemoved:Connect(retirer)
end

for _, objet in carte:GetDescendants() do
	if objet.Name == "EnclosPets" then
		suivreEnclos(objet)
	end
end
carte.DescendantAdded:Connect(function(objet)
	if objet.Name == "EnclosPets" then
		suivreEnclos(objet)
	end
end)

RunService.RenderStepped:Connect(function(dt)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local t = os.clock()
	for _, infos in animaux do
		if (infos.position - camera.CFrame.Position).Magnitude < DISTANCE_VISIBLE then
			local hauteur = 0
			if infos.pause > 0 then
				infos.pause -= dt
			else
				local ecart = (infos.cible - infos.position) * Vector3.new(1, 0, 1)
				if ecart.Magnitude < 0.5 then
					infos.cible = pointDansZone(infos.zone)
					infos.pause = 1 + math.random() * 3
				else
					local pas = math.min(VITESSE * dt, ecart.Magnitude)
					infos.position += ecart.Unit * pas
					infos.direction = CFrame.lookAt(Vector3.zero, ecart.Unit)
					-- petits sauts en marchant
					hauteur = math.abs(math.sin((t + infos.phase) * 9)) * 0.6
				end
			end
			infos.modele:PivotTo(CFrame.new(infos.position + Vector3.new(0, hauteur, 0)) * infos.direction)
		end
	end
end)
