-- Animation des machines à pierres, chez chaque joueur (plus fluide, rien ne passe par le réseau) :
--   • dans le dôme, tous les minerais de ton pack « Géode » flottent et tournent en cercle ;
--     celui du niveau atteint est au centre, plus gros, et brille
--   • sur le plateau de sortie, la pierre prête est le vrai minerai du niveau
--   • le tapis roulant avance, et les pierres que les pets déposent montent dessus jusqu'à la trémie
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local carte = workspace:WaitForChild("Carte", math.huge)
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
			etat.prete = preparer(source, 3 + niveau * 0.06) -- (plus grosse : bien visible sur le présentoir)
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
	local largeurLattes = (tonumber(machine:GetAttribute("LargeurTapis")) or 3.2) - 0.2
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
			latte.Size = Vector3.new(largeurLattes, 0.12, 0.35)
			latte.Material = Enum.Material.Metal
			latte.Color = Color3.fromRGB(165, 158, 150) -- lattes claires : les pierres se voient bien
			latte.Parent = dossier
			table.insert(liste, { partie = latte, depart = k * 1.4 })
		end
		return { cf = cf, longueur = longueur, lattes = liste }
	end
	if debutCharge and debutTapis then
		etat.charge = lattes(debutCharge, debutTapis)
	end
	-- nouveau tube qui aspire : la terre suit le chemin du tube (montée, arche, descente dans le bac), sans tapis dedans
	local cheminTexte = machine:GetAttribute("CheminTube")
	local okChemin, chemin = false, nil
	if typeof(cheminTexte) == "string" then
		okChemin, chemin = pcall(function()
			return game:GetService("HttpService"):JSONDecode(cheminTexte)
		end)
	end
	if okChemin and type(chemin) == "table" and #chemin >= 2 and debutTapis then
		local points, cumul = {}, { 0 }
		for k, c in chemin do
			points[k] = Vector3.new(c[1], c[2], c[3])
			if k > 1 then
				cumul[k] = cumul[k - 1] + (points[k] - points[k - 1]).Magnitude
			end
		end
		etat.chemin = { points = points, cumul = cumul }
		etat.longueur = cumul[#cumul]
		etat.cfTapis = CFrame.new(debutTapis) -- bout de la partie plate (la bouche d'aspiration)
	elseif debutTapis and finTapis and not debutCharge then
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
			latte.Size = Vector3.new(largeurLattes, 0.12, 0.35)
			latte.Material = Enum.Material.Metal
			latte.Color = Color3.fromRGB(165, 158, 150) -- lattes claires : les pierres se voient bien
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
		local niveauActuel = machine:GetAttribute("Palier") or 0
		local avance = math.clamp((machine:GetAttribute("Luck") or 0) / math.max(machine:GetAttribute("CoutPalier") or 1, 1), 0, 1)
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
					local d = etat.chemin and (p.t * 5 + p.t * p.t * 14) or p.t * VITESSE_TAPIS -- aspirée : elle accélère
					if d < etat.longueur and etat.chemin then
						local pts, cumul = etat.chemin.points, etat.chemin.cumul
						local k = 1
						while k < #pts - 1 and cumul[k + 1] < d do
							k += 1
						end
						local a = math.clamp((d - cumul[k]) / math.max(cumul[k + 1] - cumul[k], 0.01), 0, 1)
						partie.CFrame = CFrame.new(pts[k]:Lerp(pts[k + 1], a)) * CFrame.Angles(d * 0.7, d, 0)
					elseif d < etat.longueur then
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

-- ===== Luck : « +20 LUCK » au-dessus de la machine à chaque motte, et grande animation quand un palier est atteint =====
do
	local Sons = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sons"))
	local Debris = game:GetService("Debris")
	local joueur = game:GetService("Players").LocalPlayer
	local evLuck = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("LuckGagnee", 30)

	local function support(position, duree)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Transparency = 1
		p.Size = Vector3.new(0.2, 0.2, 0.2)
		p.CFrame = CFrame.new(position)
		p.Parent = workspace
		Debris:AddItem(p, duree)
		return p
	end

	local function texteFlottant(position, contenu, couleur, taille, duree)
		local s = support(position, duree + 0.2)
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromScale(taille * 2.6, taille)
		gui.LightInfluence = 0
		gui.AlwaysOnTop = true
		gui.MaxDistance = 90
		gui.Parent = s
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.LuckiestGuy
		t.TextScaled = true
		t.Text = contenu
		t.TextColor3 = couleur
		t.Parent = gui
		local trait = Instance.new("UIStroke")
		trait.Thickness = 3
		trait.Color = couleur:Lerp(Color3.new(0, 0, 0), 0.75)
		trait.Parent = t
		local echelle = Instance.new("UIScale")
		echelle.Scale = 0.4
		echelle.Parent = t
		TweenService:Create(echelle, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		TweenService:Create(s, TweenInfo.new(duree, Enum.EasingStyle.Quad), { CFrame = CFrame.new(position + Vector3.new(0, 3.5, 0)) }):Play()
		task.delay(duree * 0.6, function()
			TweenService:Create(t, TweenInfo.new(duree * 0.4), { TextTransparency = 1 }):Play()
			TweenService:Create(trait, TweenInfo.new(duree * 0.4), { Transparency = 1 }):Play()
		end)
	end

	local function etincelles(position, couleur, nombre, vitesse, taille)
		local s = support(position, 2)
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(Color3.new(1, 1, 1), couleur)
		e.LightEmission = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, taille), NumberSequenceKeypoint.new(1, 0) })
		e.Lifetime = NumberRange.new(0.5, 0.9)
		e.Speed = NumberRange.new(vitesse * 0.5, vitesse)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Drag = 3
		e.Rate = 0
		e.Parent = s
		e:Emit(nombre)
	end

	if evLuck then
		evLuck.OnClientEvent:Connect(function(machine, gain, rarete, nouveauPalier)
			if typeof(machine) ~= "Instance" or not machine.Parent then
				return
			end
			local tremie = machine:GetAttribute("Tremie")
			local camera = workspace.CurrentCamera
			if typeof(tremie) ~= "Vector3" or not camera or (camera.CFrame.Position - tremie).Magnitude > 120 then
				return
			end
			local infos = Config.RARETES[rarete]
			local couleur = infos and infos.couleur or Color3.fromRGB(140, 235, 150)
			local ordre = infos and infos.ordre or 1
			-- le gain : plus le pet est rare, plus le texte est grand et l'éclat fort (sans envahir l'écran)
			texteFlottant(tremie + Vector3.new((math.random() - 0.5) * 2, 2.5, (math.random() - 0.5) * 2), "+" .. Config.abreger(gain) .. " LUCK",
				couleur:Lerp(Color3.new(1, 1, 1), 0.2), 1.6 + math.min(ordre, 9) * 0.12, 1.3)
			etincelles(tremie + Vector3.new(0, 1, 0), couleur, 4 + ordre * 2, 6 + ordre, 0.5 + ordre * 0.06)
			if nouveauPalier then
				-- palier atteint : éclat de lumière, anneau, gros texte et son
				local niveau = Config.NIVEAUX_PIERRES[nouveauPalier]
				local couleurPalier = niveau and niveau.couleur or Color3.fromRGB(255, 220, 140)
				local centre = (machine:GetPivot()).Position + Vector3.new(0, 12, 0)
				texteFlottant(centre + Vector3.new(0, 4, 0), "TIER " .. nouveauPalier .. " !", couleurPalier:Lerp(Color3.new(1, 1, 1), 0.3), 4.5, 2.4)
				if niveau then
					texteFlottant(centre + Vector3.new(0, 1.5, 0), string.upper(niveau.nom), Color3.new(1, 1, 1), 2.4, 2.4)
				end
				etincelles(centre, couleurPalier, 60, 26, 1.4)
				local boule = Instance.new("Part")
				boule.Shape = Enum.PartType.Ball
				boule.Anchored = true
				boule.CanCollide = false
				boule.CanQuery = false
				boule.CanTouch = false
				boule.CastShadow = false
				boule.Material = Enum.Material.ForceField
				boule.Color = couleurPalier
				boule.Size = Vector3.new(2, 2, 2)
				boule.CFrame = CFrame.new(centre)
				boule.Parent = workspace
				TweenService:Create(boule, TweenInfo.new(0.7, Enum.EasingStyle.Quart), { Size = Vector3.new(30, 30, 30), Transparency = 1 }):Play()
				Debris:AddItem(boule, 0.8)
				local lumiere = Instance.new("PointLight")
				lumiere.Color = couleurPalier
				lumiere.Range = 40
				lumiere.Brightness = 4
				lumiere.Parent = support(centre, 1.5)
				TweenService:Create(lumiere, TweenInfo.new(1.3), { Brightness = 0 }):Play()
				if machine.Parent and machine.Parent.Name == joueur:GetAttribute("Base") then
					Sons.jouer("TresRare")
				end
			end
		end)
	end
end
