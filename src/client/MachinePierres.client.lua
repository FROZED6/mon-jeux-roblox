-- Animation des machines à pierres, chez chaque joueur (plus fluide, rien ne passe par le réseau) :
--   • dans le dôme, tous les minerais de ton pack « Géode » flottent et tournent en cercle ;
--     celui du niveau atteint est au centre, plus gros, et brille
--   • sur le plateau de sortie, la pierre prête est le vrai minerai du niveau
--   • le tapis roulant avance, et les pierres que les pets déposent montent dessus jusqu'à la trémie
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local carte = workspace:WaitForChild("Carte")
local DISTANCE = 220
local VITESSE_TAPIS = 3.2 -- studs par seconde

-- événement local : Enclos.client y envoie (machine, pierre portée) quand un pet dépose une pierre
local depotLocal = Instance.new("BindableEvent")
depotLocal.Name = "DepotMachineLocal"
depotLocal.Parent = ReplicatedStorage

local function preparer(source, taille)
	local copie = source:Clone()
	local modele = copie
	if copie:IsA("BasePart") then
		modele = Instance.new("Model")
		copie.Parent = modele
	end
	for _, d in modele:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
		elseif d:IsA("LuaSourceContainer") or d:IsA("Sound") then
			d:Destroy()
		end
	end
	local boite, dims = modele:GetBoundingBox()
	pcall(function()
		modele:ScaleTo(modele:GetScale() * taille / math.max(dims.X, dims.Y, dims.Z, 0.05))
	end)
	boite = modele:GetBoundingBox()
	-- le pivot au centre de la pierre : elle tourne sur elle-même
	modele.WorldPivot = boite
	return modele
end

local function minerais()
	local dossier = ReplicatedStorage:FindFirstChild("Minerais")
	if not dossier then
		return {}
	end
	local liste = dossier:GetChildren()
	table.sort(liste, function(a, b)
		return a.Name < b.Name
	end)
	return liste
end

local machines = {} -- [modèle] = état

local function suivre(machine)
	if machines[machine] then
		return
	end
	local centre = machine:WaitForChild("CentreDome", 10)
	local apercu = machine:WaitForChild("PierrePrete", 10)
	local lueur = machine:FindFirstChild("LueurDome")
	if not centre or not apercu then
		return
	end
	local dossier = Instance.new("Model")
	dossier.Name = "AnimationMachine"
	dossier.Parent = workspace
	local etat = { dossier = dossier, centre = centre, apercu = apercu, lueur = lueur, flottantes = {}, niveau = -1, lattes = {}, pierres = {} }
	machines[machine] = etat

	local function construireDome()
		for _, f in etat.flottantes do
			f.modele:Destroy()
		end
		table.clear(etat.flottantes)
		if etat.prete then
			etat.prete:Destroy()
			etat.prete = nil
		end
		local liste = minerais()
		local niveau = machine:GetAttribute("Niveau") or 0
		-- au centre : la pierre du niveau atteint (ou la terre, avant le premier niveau) ; elle grossit avec l'XP
		local auMilieu = math.max(1, niveau)
		for i, source in liste do
			local auCentre = i == auMilieu
			local m = preparer(source, auCentre and 3 or 1.5)
			m.Parent = dossier
			-- chaque pierre a sa propre place au hasard dans le dôme (haut, bas, gauche, droite), sa vitesse et son sens
			local rng = Random.new(i * 7919 + 13)
			local direction = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.9, 1), rng:NextNumber(-1, 1))
			if direction.Magnitude < 0.1 then
				direction = Vector3.new(1, 0.2, 0)
			end
			local place = direction.Unit * rng:NextNumber(1.6, 3.6)
			table.insert(etat.flottantes, {
				modele = m, indice = i, centre = auCentre, phase = rng:NextNumber(0, math.pi * 2), echelle = m:GetScale(), facteur = 1,
				place = place, derive = Vector3.new(rng:NextNumber(0.4, 1.1), rng:NextNumber(0.5, 1.3), rng:NextNumber(0.4, 1.1)),
				vitesse = rng:NextNumber(0.25, 0.7), tour = Vector3.new(rng:NextNumber(-2, 2), rng:NextNumber(-2.5, 2.5), rng:NextNumber(-2, 2)),
			})
		end
		local source = liste[niveau]
		if source then
			etat.prete = preparer(source, 2.4 + niveau * 0.05)
			etat.prete.Parent = dossier
			etat.echellePrete = etat.prete:GetScale()
			etat.facteurPrete = 1
		end
	end
	construireDome()
	machine:GetAttributeChangedSignal("Niveau"):Connect(function()
		construireDome()
		-- petit éclat quand le niveau monte
		if lueur then
			local avant = lueur.Transparency
			lueur.Transparency = 0
			TweenService:Create(lueur, TweenInfo.new(0.6), { Transparency = avant }):Play()
		end
	end)

	-- lattes du tapis roulant : la partie plate (dans l'enclos) puis la montée
	local debutTapis, finTapis = machine:GetAttribute("DebutTapis"), machine:GetAttribute("FinTapis")
	local debutCharge = machine:GetAttribute("DebutCharge")
	local function lattes(de, a)
		local longueur = (a - de).Magnitude
		local cf = CFrame.lookAt(de, a)
		local liste = {}
		for k = 0, math.floor(longueur / 1.4) do
			local latte = Instance.new("Part")
			latte.Name = "LatteTapis"
			latte.Anchored = true
			latte.CanCollide = false
			latte.CanQuery = false
			latte.CanTouch = false
			latte.CastShadow = false
			latte.Size = Vector3.new(3, 0.12, 0.35)
			latte.Material = Enum.Material.Metal
			latte.Color = Color3.fromRGB(120, 120, 135)
			latte.Parent = dossier
			table.insert(liste, { partie = latte, depart = k * 1.4 })
		end
		return { cf = cf, longueur = longueur, lattes = liste }
	end
	if debutCharge and debutTapis then
		etat.charge = lattes(debutCharge, debutTapis)
	end
	if debutTapis and finTapis and not debutCharge then
		local longueur = (finTapis - debutTapis).Magnitude
		etat.cfTapis = CFrame.lookAt(debutTapis, finTapis)
		etat.longueur = longueur
		for k = 0, math.floor(longueur / 1.4) do
			local latte = Instance.new("Part")
			latte.Name = "LatteTapis"
			latte.Anchored = true
			latte.CanCollide = false
			latte.CanQuery = false
			latte.CanTouch = false
			latte.CastShadow = false
			latte.Size = Vector3.new(3, 0.12, 0.35)
			latte.Material = Enum.Material.Metal
			latte.Color = Color3.fromRGB(120, 120, 135)
			latte.Parent = dossier
			table.insert(etat.lattes, { partie = latte, depart = k * 1.4 })
		end
	elseif debutTapis and finTapis then
		local montee = lattes(debutTapis, finTapis)
		etat.cfTapis, etat.longueur, etat.lattes = montee.cf, montee.longueur, montee.lattes
	end
end

for _, d in carte:GetDescendants() do
	if d.Name == "MachinePierres" and d:IsA("Model") then
		task.spawn(suivre, d)
	end
end
carte.DescendantAdded:Connect(function(d)
	if d.Name == "MachinePierres" and d:IsA("Model") then
		task.spawn(suivre, d)
	end
end)
ReplicatedStorage.ChildAdded:Connect(function(enfant)
	-- les minerais arrivent un peu après : on refait les dômes
	if enfant.Name == "Minerais" then
		task.wait(1)
		for machine in machines do
			machine:SetAttribute("Niveau", machine:GetAttribute("Niveau"))
		end
	end
end)

-- une pierre déposée par un pet : elle glisse sur le début du tapis, monte, puis tombe dans la trémie
depotLocal.Event:Connect(function(machine, pierre)
	local etat = machines[machine]
	if not etat or not etat.cfTapis or not pierre then
		if pierre then
			pierre:Destroy()
		end
		return
	end
	pierre.Parent = etat.dossier
	-- elle tombe sur la partie plate (au plus près du pet), avance jusqu'au coude, puis monte
	local depart = pierre.Position
	local surTapis, dureePlat = nil, 0
	if etat.charge then
		local cf = etat.charge.cf
		local local_ = cf:PointToObjectSpace(depart)
		local d = math.clamp(-local_.Z, 0.5, etat.charge.longueur - 0.3)
		surTapis = (cf * CFrame.new(0, 0.6, -d)).Position
		dureePlat = (etat.charge.longueur - d) / VITESSE_TAPIS
	else
		surTapis = (etat.cfTapis * CFrame.new(0, 0.6, 0)).Position
	end
	-- est-ce la machine de ma base ?
	local aMoi = false
	local nomBase = game:GetService("Players").LocalPlayer:GetAttribute("Base")
	local parent = machine.Parent
	while parent and parent ~= workspace do
		if parent.Name == nomBase then
			aMoi = true
			break
		end
		parent = parent.Parent
	end
	table.insert(etat.pierres, { partie = pierre, t = -(0.3 + dureePlat), depart = depart, surTapis = surTapis, dureePlat = dureePlat, aMoi = aMoi })
end)

RunService.RenderStepped:Connect(function(dt)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local t = os.clock()
	for machine, etat in machines do
		if not machine.Parent then
			etat.dossier:Destroy()
			machines[machine] = nil
			continue
		end
		local loin = (etat.centre.Position - camera.CFrame.Position).Magnitude > DISTANCE
		if loin then
			etat.dossier.Parent = nil
			continue
		end
		etat.dossier.Parent = workspace
		-- taille de la pierre : toute petite au début d'un niveau, elle grossit à mesure que la barre se remplit,
		-- puis au niveau suivant la nouvelle pierre recommence petite
		local niveauActuel, avance = Config.niveauPierre(machine:GetAttribute("Remplissage") or 0)
		local voulu = niveauActuel == 0 and (0.15 + 0.25 * avance) or (0.3 + 0.7 * avance)
		-- minerais qui flottent dans le dôme
		for _, f in etat.flottantes do
			local position
			if f.centre then
				position = etat.centre.Position + Vector3.new(0, math.sin(t * 1.6) * 0.35 - 0.6, 0)
			else
				-- dérive lente et différente pour chacune, sans jamais sortir du dôme
				local v, ph = f.vitesse, f.phase
				local p = f.place + Vector3.new(math.sin(t * v + ph) * f.derive.X, math.sin(t * v * 1.3 + ph * 2) * f.derive.Y, math.cos(t * v * 0.8 + ph) * f.derive.Z)
				if p.Magnitude > 4 then
					p = p.Unit * 4
				end
				position = etat.centre.Position + p
			end
			if f.centre and math.abs(f.facteur - voulu) > 0.005 then
				f.facteur += (voulu - f.facteur) * math.min(1, dt * 4)
				pcall(function()
					f.modele:ScaleTo(f.echelle * f.facteur)
				end)
			end
			if f.centre then
				f.modele:PivotTo(CFrame.new(position) * CFrame.Angles(math.sin(t + f.phase) * 0.4, t * 0.8 + f.phase, 0))
			else
				f.modele:PivotTo(CFrame.new(position) * CFrame.Angles(t * f.tour.X + f.phase, t * f.tour.Y, t * f.tour.Z))
			end
		end
		-- pierre prête sur le plateau
		if etat.prete then
			if math.abs(etat.facteurPrete - voulu) > 0.005 then
				etat.facteurPrete += (voulu - etat.facteurPrete) * math.min(1, dt * 4)
				pcall(function()
					etat.prete:ScaleTo(etat.echellePrete * math.max(0.3, etat.facteurPrete))
				end)
			end
			etat.prete:PivotTo(CFrame.new(etat.apercu.Position + Vector3.new(0, 0.5 + math.sin(t * 2) * 0.2, 0)) * CFrame.Angles(0, t * 0.9, 0))
		end
		-- lattes du tapis
		if etat.cfTapis then
			for _, l in etat.lattes do
				local d = (l.depart + t * VITESSE_TAPIS) % etat.longueur
				l.partie.CFrame = etat.cfTapis * CFrame.new(0, 0.2, -d)
			end
			if etat.charge then
				for _, l in etat.charge.lattes do
					local d = (l.depart + t * VITESSE_TAPIS) % etat.charge.longueur
					l.partie.CFrame = etat.charge.cf * CFrame.new(0, 0.2, -d)
				end
			end
			-- pierres sur le tapis
			for i = #etat.pierres, 1, -1 do
				local p = etat.pierres[i]
				p.t += dt
				local partie = p.partie
				if p.t < -p.dureePlat then
					-- le pet la lâche : elle tombe sur le tapis
					local a = 1 - (-p.dureePlat - p.t) / 0.3
					a = a * a
					partie.CFrame = CFrame.new(p.depart:Lerp(p.surTapis, a))
				elseif p.t < 0 then
					-- elle avance sur la partie plate jusqu'au coude
					local a = p.dureePlat > 0 and 1 + p.t / p.dureePlat or 1
					partie.CFrame = CFrame.new(p.surTapis:Lerp((etat.cfTapis * CFrame.new(0, 0.6, 0)).Position, a))
				else
					local d = p.t * VITESSE_TAPIS
					if d < etat.longueur then
						partie.CFrame = etat.cfTapis * CFrame.new(0, 0.6, -d) * CFrame.Angles(0, d, 0)
					elseif not p.tombe then
						-- en haut : elle tombe dans la trémie et disparaît, la lueur du dôme s'allume
						p.tombe = true
						-- c'est ta machine : la terre qui tombe donne son XP à la pierre
						if p.aMoi then
							local remotes = ReplicatedStorage:FindFirstChild("Remotes")
							local ev = remotes and remotes:FindFirstChild("TerreDansMachine")
							if ev then
								ev:FireServer()
							end
						end
						local tremie = machine:GetAttribute("Tremie") or partie.Position
						TweenService:Create(partie, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
							{ CFrame = CFrame.new(tremie - Vector3.new(0, 2.2, 0)) * CFrame.Angles(1.5, 2, 0) }):Play()
						task.delay(0.4, function()
							partie:Destroy()
							if etat.lueur then
								local avant = etat.lueur.Transparency
								etat.lueur.Transparency = 0
								TweenService:Create(etat.lueur, TweenInfo.new(0.4), { Transparency = avant }):Play()
							end
						end)
						table.remove(etat.pierres, i)
					end
				end
			end
		end
	end
end)
