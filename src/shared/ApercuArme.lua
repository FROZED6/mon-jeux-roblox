-- Aperçu 3D d'une arme du pack (armurerie, barre d'objets).
-- Le serveur copie chaque arme dans ReplicatedStorage/ApercuArmes ; ici on la pose dans un ViewportFrame,
-- centrée, la lame en diagonale, avec une caméra qui la cadre toute seule selon sa taille.
-- ApercuArme.creer(parent, arme, zIndex, options) -> ViewportFrame ou nil (si le pack n'est pas là)
--   options.tourne = true : l'arme tourne doucement sur elle-même (vitrine)
--   options.sombre = true : silhouette sombre (arme pas encore débloquée)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ApercuArme = {}

local function modeleDe(arme)
	local dossier = ReplicatedStorage:FindFirstChild("ApercuArmes") or ReplicatedStorage:WaitForChild("ApercuArmes", 3)
	local source = dossier and arme and arme.modele and dossier:FindFirstChild(arme.modele)
	return source and source:Clone() or nil
end

-- tourne l'arme pour que son plus grand côté soit vertical, puis la remet au centre (0, 0, 0)
local function redresser(modele)
	local cf, taille = modele:GetBoundingBox()
	local alignement = CFrame.new()
	if taille.X >= taille.Y and taille.X >= taille.Z then
		alignement = CFrame.Angles(0, 0, math.pi / 2)
	elseif taille.Z >= taille.Y and taille.Z >= taille.X then
		alignement = CFrame.Angles(-math.pi / 2, 0, 0)
	end
	local parties = {}
	for _, d in modele:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parties, { d, cf:ToObjectSpace(d.CFrame) })
		end
	end
	for _, p in parties do
		p[1].CFrame = alignement * p[2]
	end
	return math.max(taille.X, taille.Y, taille.Z), math.min(taille.X, taille.Y, taille.Z)
end

function ApercuArme.creer(parent, arme, z, options)
	options = options or {}
	local modele = modeleDe(arme)
	if not modele then
		return nil
	end
	local vue = Instance.new("ViewportFrame")
	vue.Size = UDim2.fromScale(1, 1)
	vue.BackgroundTransparency = 1
	vue.ZIndex = z or 1
	vue.Ambient = Color3.fromRGB(150, 150, 165)
	vue.LightColor = Color3.fromRGB(255, 248, 235)
	vue.LightDirection = Vector3.new(-0.6, -1, -0.7)
	if options.sombre then
		vue.ImageColor3 = Color3.fromRGB(28, 26, 38)
	end
	local longueur = redresser(modele)
	modele.Parent = vue
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	local distance = longueur * 0.5 / math.tan(math.rad(15)) * 1.12
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 0, distance), Vector3.new())
	camera.Parent = vue
	vue.CurrentCamera = camera
	-- lame en diagonale (vers le haut à droite), comme une arme posée sur un présentoir
	local depart = {}
	for _, d in modele:GetDescendants() do
		if d:IsA("BasePart") then
			depart[d] = d.CFrame
		end
	end
	local function poser(angle)
		local r = CFrame.Angles(0, 0, math.rad(-38)) * CFrame.Angles(0, angle, 0)
		for p, c in depart do
			p.CFrame = r * c
		end
	end
	poser(0.5)
	vue.Parent = parent
	if options.tourne then
		local angle = 0.5
		local lien
		lien = RunService.RenderStepped:Connect(function(dt)
			if not vue.Parent then
				lien:Disconnect()
				return
			end
			if vue.Visible then
				angle += dt * 0.9
				poser(angle)
			end
		end)
	end
	return vue
end

return ApercuArme
