-- Animations des armes : de vrais coups d'épée en combo (3 coups différents qui s'enchaînent),
-- avec une élan, un coup rapide, un retour, le buste qui tourne et une traînée lumineuse.
-- Chaque joueur anime les armes de tout le monde chez lui (le serveur change juste l'attribut « Coup »).
-- Entre deux coups, l'arme est tenue un peu plus bas et en diagonale (pas le vieux bras tendu tout droit).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local rad = math.rad

-- pose du bras dans le repère du buste : d'abord on lève le bras vers l'avant (angle haut),
-- puis on le tourne vers la gauche (+) ou la droite (-) (angle cote)
local function pose(haut, cote, roule)
	return CFrame.Angles(0, rad(cote), 0) * CFrame.Angles(rad(haut), 0, 0) * CFrame.Angles(0, rad(roule or 0), 0)
end

-- les 3 coups du combo : { élan, fin du coup, rotation du buste au début et à la fin }
local COUPS = {
	{ elan = pose(150, -55, 20), fin = pose(45, 55, -10), busteDebut = -30, busteFin = 30 }, -- diagonale de droite à gauche
	{ elan = pose(140, 55, -20), fin = pose(55, -60, 10), busteDebut = 30, busteFin = -30 }, -- revers de gauche à droite
	{ elan = pose(178, -5, 0), fin = pose(25, 5, 0), busteDebut = 0, busteFin = 0 }, -- grand coup de haut en bas
}
local REPOS = pose(62, 8, 0) -- arme tenue en diagonale devant soi
-- élan (on arme le coup, un peu plus lent), coup (très rapide), tenue (le bras dépasse un peu puis s'arrête net),
-- retour (on revient en douceur à la garde)
local DUREE_ELAN, DUREE_COUP, DUREE_TENUE, DUREE_RETOUR = 0.11, 0.085, 0.06, 0.2
local DUREE_TOTALE = DUREE_ELAN + DUREE_COUP + DUREE_TENUE + DUREE_RETOUR
-- l'autre bras équilibre le mouvement (il part en arrière pendant le coup)
local BRAS_GAUCHE_COUP = pose(-35, -25, 0)

local etats = {} -- [personnage] = { outil, debut, numero, derniereValeur }

local function articulations(perso)
	local brasR15 = perso:FindFirstChild("RightUpperArm")
	local epaule = brasR15 and brasR15:FindFirstChild("RightShoulder")
	local gaucheR15 = perso:FindFirstChild("LeftUpperArm")
	local epauleGauche = gaucheR15 and gaucheR15:FindFirstChild("LeftShoulder")
	local torse = perso:FindFirstChild("Torso")
	if not epaule then
		epaule = torse and torse:FindFirstChild("Right Shoulder")
	end
	if not epauleGauche then
		epauleGauche = torse and torse:FindFirstChild("Left Shoulder")
	end
	local hautDuCorps = perso:FindFirstChild("UpperTorso")
	local taille = hautDuCorps and hautDuCorps:FindFirstChild("Waist")
	if not taille then
		-- R6 : pas de taille, on tourne tout le buste depuis la racine
		local racine = perso:FindFirstChild("HumanoidRootPart")
		taille = racine and racine:FindFirstChild("RootJoint")
	end
	return epaule, taille, epauleGauche
end

-- applique une rotation exprimée dans le repère du buste à l'articulation (R6 et R15)
local function appliquer(joint, rotation)
	local c0 = joint.C0.Rotation
	joint.Transform = c0:Inverse() * rotation * c0
end

local function ease(t)
	return 1 - (1 - t) ^ 3
end
local function easeVif(t) -- démarre très vite (le claquement du coup)
	return 1 - (1 - t) ^ 5
end
local function easeDouce(t) -- accélère puis ralentit (élan et retour)
	return t < 0.5 and 2 * t * t or 1 - (-2 * t + 2) ^ 2 / 2
end

-- des étincelles qui partent du bout de la lame pendant le coup
local function etincellesLame(outil)
	local manche = outil:FindFirstChild("Handle")
	local haut = manche and manche:FindFirstChild("TraineeHaut")
	if not haut then
		return nil
	end
	local e = haut:FindFirstChild("EtincellesLame")
	if not e then
		local trainee = manche:FindFirstChild("Trainee")
		local couleur = trainee and trainee.Color.Keypoints[#trainee.Color.Keypoints].Value or Color3.fromRGB(200, 230, 255)
		e = Instance.new("ParticleEmitter")
		e.Name = "EtincellesLame"
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(Color3.new(1, 1, 1), couleur)
		e.LightEmission = 1
		e.LightInfluence = 0
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 0.6) })
		e.Lifetime = NumberRange.new(0.2, 0.4)
		e.Rate = 70
		e.Speed = NumberRange.new(1, 3)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Drag = 4
		e.Enabled = false
		e.Parent = haut
	end
	return e
end

local function trainee(outil, allumee)
	local manche = outil:FindFirstChild("Handle")
	local t = manche and manche:FindFirstChild("Trainee")
	if t then
		t.Enabled = allumee
	end
end

-- arc lumineux du coup (un croissant qui balaie devant le personnage et s'efface), visible chez tout le monde.
-- Pour son propre personnage : la caméra tremble un peu (plus de poussée vers l'avant).
local COURBES = {
	{ debut = Vector3.new(2.3, 2.6, -1.6), fin = Vector3.new(-2.3, 0.4, -1.6) }, -- diagonale droite -> gauche
	{ debut = Vector3.new(-2.3, 2.5, -1.6), fin = Vector3.new(2.3, 0.5, -1.6) }, -- revers gauche -> droite
	{ debut = Vector3.new(0.4, 3.8, -1.2), fin = Vector3.new(-0.2, -0.6, -2) }, -- de haut en bas
}
local function effetCoup(perso, outil, numero)
	local racine = perso:FindFirstChild("HumanoidRootPart")
	if not racine then
		return
	end
	local courbe = COURBES[numero] or COURBES[1]
	local manche = outil:FindFirstChild("Handle")
	local trainee = manche and manche:FindFirstChild("Trainee")
	local couleur = trainee and trainee.Color.Keypoints[#trainee.Color.Keypoints].Value or Color3.fromRGB(200, 230, 255)
	local a0 = Instance.new("Attachment")
	a0.Position = courbe.debut
	a0.Axis = Vector3.new(0, 0, -1)
	a0.SecondaryAxis = Vector3.new(0, 1, 0)
	a0.Parent = racine
	local a1 = Instance.new("Attachment")
	a1.Position = courbe.fin
	a1.Axis = Vector3.new(0, 0, -1)
	a1.SecondaryAxis = Vector3.new(0, 1, 0)
	a1.Parent = racine
	local arc = Instance.new("Beam")
	arc.Attachment0 = a0
	arc.Attachment1 = a1
	arc.CurveSize0 = 2
	arc.CurveSize1 = -2
	arc.Segments = 24
	arc.Width0 = 0.05
	arc.Width1 = 0.9
	arc.FaceCamera = true
	arc.LightEmission = 1
	arc.LightInfluence = 0
	arc.Color = ColorSequence.new(Color3.new(1, 1, 1), couleur)
	arc.Parent = racine
	local debut = os.clock() + DUREE_ELAN
	local lien
	arc.Transparency = NumberSequence.new(1)
	lien = RunService.Heartbeat:Connect(function()
		local t = (os.clock() - debut) / (DUREE_COUP + 0.1)
		if t < 0 then
			return
		end
		if t >= 1 or not arc.Parent then
			lien:Disconnect()
			arc:Destroy()
			a0:Destroy()
			a1:Destroy()
			return
		end
		-- le croissant apparaît du début vers la fin du coup, puis s'efface
		arc.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, math.clamp(1 - t * 3, 0, 1) * 0.2 + t * 0.8),
			NumberSequenceKeypoint.new(math.clamp(t * 1.6, 0.05, 0.95), 0.1 + t * 0.85),
			NumberSequenceKeypoint.new(1, math.clamp(1.4 - t * 2.2, 0, 1)),
		})
	end)
	-- son propre personnage : petit élan et secousse de caméra
	if perso == Players.LocalPlayer.Character then
		-- petit pas en avant au moment du coup (seulement au sol)
		local humanoide = perso:FindFirstChildOfClass("Humanoid")
		task.delay(DUREE_ELAN, function()
			if racine.Parent and humanoide and humanoide.FloorMaterial ~= Enum.Material.Air then
				local devant = racine.CFrame.LookVector * Vector3.new(1, 0, 1)
				if devant.Magnitude > 0.01 then
					racine.AssemblyLinearVelocity += devant.Unit * 14
				end
			end
		end)
		local camera = workspace.CurrentCamera
		if camera and Players.LocalPlayer:GetAttribute("ReglageSecousses") ~= false then
			task.spawn(function()
				for k = 1, 5 do
					local force = (6 - k) * 0.035
					camera.CFrame *= CFrame.Angles((math.random() - 0.5) * force * 0.1, (math.random() - 0.5) * force * 0.1, 0)
					RunService.RenderStepped:Wait()
				end
			end)
		end
	end
end

local function suivreOutil(perso, outil)
	if not outil:IsA("Tool") or not outil:GetAttribute("Arme") then
		return
	end
	local etat = { outil = outil, debut = -10, numero = 0, valeur = outil:GetAttribute("Coup") or 0, poids = 0, etincelles = etincellesLame(outil) }
	etats[perso] = etat
	local function lancer()
		-- si on enchaîne vite, on passe au coup suivant du combo ; sinon on recommence au premier
		if os.clock() - etat.debut < 0.9 then
			etat.numero = etat.numero % #COUPS + 1
		else
			etat.numero = 1
		end
		etat.debut = os.clock()
		-- le nouveau coup part de la pose actuelle (pas de saut si on clique pendant le retour)
		etat.depart = etat.derniere or REPOS
		etat.departBuste = etat.dernierBuste or 0
		effetCoup(perso, outil, etat.numero)
	end
	etat.lancer = lancer
	local estAMoi = perso == Players.LocalPlayer.Character
	outil:GetAttributeChangedSignal("Coup"):Connect(function()
		local valeur = outil:GetAttribute("Coup") or 0
		if valeur ~= etat.valeur then
			etat.valeur = valeur
			-- mon propre coup est déjà parti au clic (pas d'attente du serveur) : on ne le rejoue pas
			if estAMoi and os.clock() - (etat.coupLocal or -10) < 0.6 then
				etat.coupLocal = nil
				return
			end
			lancer()
		end
	end)
	if estAMoi then
		-- au clic, l'animation part tout de suite chez moi (même cadence que le serveur : 0,34 s entre deux coups)
		outil.Activated:Connect(function()
			etat.clic(true)
		end)
	end
	etat.clic = function(_)
		if os.clock() - (etat.coupLocal or -10) < 0.34 or os.clock() - etat.debut < 0.34 then
			return
		end
		etat.coupLocal = os.clock()
		lancer()
	end
	outil.AncestryChanged:Connect(function()
		if outil.Parent ~= perso and etats[perso] == etat then
			etats[perso] = nil
			trainee(outil, false)
			if etat.etincelles then
				etat.etincelles.Enabled = false
			end
		end
	end)
end

local function suivrePersonnage(perso)
	for _, enfant in perso:GetChildren() do
		suivreOutil(perso, enfant)
	end
	perso.ChildAdded:Connect(function(enfant)
		suivreOutil(perso, enfant)
	end)
end

local function suivreJoueur(joueur)
	if joueur.Character then
		suivrePersonnage(joueur.Character)
	end
	joueur.CharacterAdded:Connect(suivrePersonnage)
end
for _, joueur in Players:GetPlayers() do
	suivreJoueur(joueur)
end
Players.PlayerAdded:Connect(suivreJoueur)

-- Ajout par-dessus l'animation de Roblox. Si l'Animator n'a rien réécrit depuis notre dernier passage,
-- on repart de la valeur d'avant (sinon la rotation s'additionnerait à chaque image et le buste tournerait sans fin).
local ecrit, baseDe = {}, {}
local function ajouter(joint, extra)
	local base = joint.Transform
	if ecrit[joint] and base == ecrit[joint] then
		base = baseDe[joint]
	end
	baseDe[joint] = base
	local nouveau = base * extra
	joint.Transform = nouveau
	ecrit[joint] = nouveau
end
local function relacher(joint)
	if ecrit[joint] then
		if joint.Transform == ecrit[joint] then
			joint.Transform = baseDe[joint]
		end
		ecrit[joint] = nil
		baseDe[joint] = nil
	end
end

-- APRÈS l'Animator de Roblox et AVANT la physique (PreSimulation) : c'est le seul moment où un changement de
-- Motor6D.Transform se voit vraiment. Avant, c'était fait juste avant l'affichage (RenderStep) : l'Animator
-- réécrivait les bras avant que la pose soit calculée, et l'animation d'épée ne se voyait jamais.
RunService.PreSimulation:Connect(function(dt)
	local maintenant = os.clock()
	for perso, etat in etats do
		if not perso.Parent then
			etats[perso] = nil
			continue
		end
		local epaule, taille, epauleGauche = articulations(perso)
		if not epaule then
			continue
		end
		etat.poids = math.min(1, etat.poids + dt * 6)
		local t = maintenant - etat.debut
		local coup = COUPS[etat.numero]
		local rotation, buste, gauche = REPOS, 0, 0
		local enCoup = false
		if coup and t < DUREE_TOTALE then
			local depart = etat.depart or REPOS
			local departBuste = etat.departBuste or 0
			-- le coup dépasse un peu sa fin (élan du bras), puis revient
			local depasse = coup.elan:Lerp(coup.fin, 1.12)
			if t < DUREE_ELAN then
				local a = easeDouce(t / DUREE_ELAN)
				rotation = depart:Lerp(coup.elan, a)
				buste = departBuste + (coup.busteDebut * 1.2 - departBuste) * a
				gauche = -0.3 * a
			elseif t < DUREE_ELAN + DUREE_COUP then
				local a = easeVif((t - DUREE_ELAN) / DUREE_COUP)
				rotation = coup.elan:Lerp(depasse, a)
				buste = coup.busteDebut * 1.2 + (coup.busteFin * 1.3 - coup.busteDebut * 1.2) * a
				gauche = -0.3 + 1.3 * a
				enCoup = true
			elseif t < DUREE_ELAN + DUREE_COUP + DUREE_TENUE then
				local a = ease((t - DUREE_ELAN - DUREE_COUP) / DUREE_TENUE)
				rotation = depasse:Lerp(coup.fin, a)
				buste = coup.busteFin * (1.3 - 0.3 * a)
				gauche = 1
				enCoup = a < 0.5
			else
				local a = easeDouce((t - DUREE_ELAN - DUREE_COUP - DUREE_TENUE) / DUREE_RETOUR)
				rotation = coup.fin:Lerp(REPOS, a)
				buste = coup.busteFin * (1 - a)
				gauche = 1 - a
			end
		end
		etat.derniere = rotation
		etat.dernierBuste = buste
		trainee(etat.outil, enCoup)
		if etat.etincelles then
			etat.etincelles.Enabled = enCoup
		end
		appliquer(epaule, CFrame.new():Lerp(rotation, etat.poids))
		if epauleGauche then
			if gauche ~= 0 then
				-- ajouté par-dessus l'animation de Roblox (marche...), sans la remplacer
				local c0 = epauleGauche.C0.Rotation
				local r = CFrame.new():Lerp(BRAS_GAUCHE_COUP, math.clamp(gauche, -0.3, 1))
				ajouter(epauleGauche, c0:Inverse() * r * c0)
			else
				relacher(epauleGauche)
			end
		end
		if taille then
			if buste ~= 0 then
				-- R15 : la taille tourne autour de son axe Y ; R6 : la racine (RootJoint) tourne autour de son axe Z
				local angle = rad(buste) * 0.6
				ajouter(taille, taille.Name == "RootJoint" and CFrame.Angles(0, 0, angle) or CFrame.Angles(0, angle, 0))
			else
				relacher(taille)
			end
		end
	end
end)

-- clic ou toucher d'écran avec une arme en main : on prévient le serveur (en plus de l'activation normale de l'outil)
do
	local UserInputService = game:GetService("UserInputService")
	local joueurLocal = game:GetService("Players").LocalPlayer
	local remotesArmes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes")
	local evFrapper = remotesArmes:WaitForChild("FrapperArme", 30)
	UserInputService.InputBegan:Connect(function(entree, traite)
		if traite or not evFrapper then
			return
		end
		if entree.UserInputType ~= Enum.UserInputType.MouseButton1 and entree.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local perso = joueurLocal.Character
		local outil = perso and perso:FindFirstChildOfClass("Tool")
		if outil and outil:GetAttribute("Arme") then
			local etat = etats[perso]
			if etat and etat.clic then
				etat.clic(true)
			end
			-- ce qu'on vise sous la souris (ou sous le doigt) : le serveur ne compte les dégâts que si c'est le boss
			local camera = workspace.CurrentCamera
			local cible = nil
			if camera then
				local ecranPos
				if entree.UserInputType == Enum.UserInputType.Touch then
					local decalage = game:GetService("GuiService"):GetGuiInset()
					ecranPos = Vector2.new(entree.Position.X, entree.Position.Y) + decalage
				else
					ecranPos = UserInputService:GetMouseLocation()
				end
				local rayon = camera:ViewportPointToRay(ecranPos.X, ecranPos.Y)
				local filtre = RaycastParams.new()
				filtre.FilterType = Enum.RaycastFilterType.Exclude
				filtre.FilterDescendantsInstances = { perso, workspace:FindFirstChild("Compagnons"), workspace:FindFirstChild("EffetsBoss") }
				local touche = workspace:Raycast(rayon.Origin, rayon.Direction * 400, filtre)
				cible = touche and touche.Instance
			end
			evFrapper:FireServer(cible)
		end
	end)
end
