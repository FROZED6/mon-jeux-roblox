-- Écran du boss : barre de vie, compte à rebours, dégâts, ondes de choc et récompenses.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Messages = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Messages"))
local Config = require(Shared:WaitForChild("Config"))
local Sons = require(Shared:WaitForChild("Sons"))
local Effets = require(Shared:WaitForChild("Effets"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local etat = ReplicatedStorage:WaitForChild("Boss")
local joueur = Players.LocalPlayer
local souris = joueur:GetMouse()

local POLICE = Enum.Font.LuckiestGuy

local ecran = Instance.new("ScreenGui")
ecran.Name = "EcranBoss"
ecran.ResetOnSpawn = false
ecran.IgnoreGuiInset = true
ecran.ScreenInsets = Enum.ScreenInsets.None
ecran.Parent = joueur:WaitForChild("PlayerGui")

local function ui(classe, parent, props)
	local o = Instance.new(classe)
	for cle, valeur in props do
		o[cle] = valeur
	end
	o.Parent = parent
	return o
end
local function arrondir(o, r)
	ui("UICorner", o, { CornerRadius = r or UDim.new(0, 12) })
end
local function texte(parent, contenu, props)
	local t = ui("TextLabel", parent, {
		BackgroundTransparency = 1,
		Font = POLICE,
		Text = contenu,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
	})
	local trait = ui("UIStroke", t, { Thickness = 2 })
	t:GetPropertyChangedSignal("TextTransparency"):Connect(function()
		trait.Transparency = t.TextTransparency
	end)
	for cle, valeur in props or {} do
		t[cle] = valeur
	end
	return t
end
local function tween(o, duree, props, style, direction)
	local t = TweenService:Create(o, TweenInfo.new(duree, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end
local function formater(n)
	return Config.abreger(n)
end
local function horloge(secondes)
	secondes = math.max(0, math.floor(secondes))
	return string.format("%d:%02d", secondes // 60, secondes % 60)
end

-- ===== Petit compte à rebours (quand il n'y a pas de boss) =====
local pastille = ui("Frame", ecran, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 10),
	Size = UDim2.new(0, 190, 0, 38),
	BackgroundColor3 = Color3.fromRGB(30, 22, 38),
	BackgroundTransparency = 0.15,
})
arrondir(pastille, UDim.new(1, 0))
ui("UIStroke", pastille, { Color = Color3.fromRGB(255, 90, 90), Thickness = 2, Transparency = 0.3 })
local textePastille = texte(pastille, "Boss dans 0:00", {
	Size = UDim2.new(1, -20, 0.7, 0),
	Position = UDim2.new(0, 10, 0.15, 0),
})

-- ===== Grande barre de vie (pendant le combat) =====
local cadre = ui("Frame", ecran, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, -140),
	Size = UDim2.new(0.42, 0, 0, 92),
	BackgroundColor3 = Color3.fromRGB(22, 16, 28),
	BackgroundTransparency = 0.1,
})
arrondir(cadre, UDim.new(0, 16))
ui("UISizeConstraint", cadre, { MinSize = Vector2.new(320, 0), MaxSize = Vector2.new(640, math.huge) })
local traitCadre = ui("UIStroke", cadre, { Thickness = 3, Color = Color3.new(1, 1, 1) })
local nomBoss = texte(cadre, "", {
	Size = UDim2.new(0.62, 0, 0, 28),
	Position = UDim2.new(0, 14, 0, 6),
	TextXAlignment = Enum.TextXAlignment.Left,
})
local tempsBoss = texte(cadre, "", {
	Size = UDim2.new(0.34, -14, 0, 24),
	Position = UDim2.new(0.66, 0, 0, 8),
	TextXAlignment = Enum.TextXAlignment.Right,
	TextColor3 = Color3.fromRGB(255, 220, 140),
})
local fondBarre = ui("Frame", cadre, {
	Position = UDim2.new(0, 14, 0, 38),
	Size = UDim2.new(1, -28, 0, 24),
	BackgroundColor3 = Color3.fromRGB(50, 38, 56),
})
arrondir(fondBarre, UDim.new(1, 0))
local barreRetard = ui("Frame", fondBarre, { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(255, 235, 200) })
arrondir(barreRetard, UDim.new(1, 0))
local barre = ui("Frame", fondBarre, { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(255, 70, 70) })
arrondir(barre, UDim.new(1, 0))
ui("UIGradient", barre, {
	Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 190)),
	Rotation = 90,
})
local textePV = texte(fondBarre, "", { Size = UDim2.new(1, 0, 0.8, 0), Position = UDim2.new(0, 0, 0.1, 0), ZIndex = 3 })
local maPart = texte(cadre, "", {
	Size = UDim2.new(1, -28, 0, 20),
	Position = UDim2.new(0, 14, 0, 66),
	TextColor3 = Color3.fromRGB(190, 255, 170),
})

local affiche = false
local function montrerBarre(oui)
	if oui == affiche then
		return
	end
	affiche = oui
	tween(cadre, 0.5, { Position = UDim2.new(0.5, 0, 0, oui and 14 or -140) }, Enum.EasingStyle.Back, oui and Enum.EasingDirection.Out or Enum.EasingDirection.In)
	pastille.Visible = not oui
	if oui then
		local couleur = etat:GetAttribute("Couleur") or Color3.new(1, 1, 1)
		traitCadre.Color = couleur
		nomBoss.Text = "" .. (etat:GetAttribute("Nom") or "Boss")
		nomBoss.TextColor3 = couleur
	end
end

local pvAffiche = 1
RunService.RenderStepped:Connect(function()
	local maintenant = workspace:GetServerTimeNow()
	if etat:GetAttribute("Actif") then
		montrerBarre(true)
		local pv, pvMax = etat:GetAttribute("PV") or 0, math.max(1, etat:GetAttribute("PVMax") or 1)
		local ratio = math.clamp(pv / pvMax, 0, 1)
		barre.Size = UDim2.new(ratio, 0, 1, 0)
		pvAffiche += (ratio - pvAffiche) * 0.06
		barreRetard.Size = UDim2.new(math.max(pvAffiche, ratio), 0, 1, 0)
		textePV.Text = formater(pv) .. " / " .. formater(pvMax)
		tempsBoss.Text = "" .. horloge((etat:GetAttribute("Fin") or maintenant) - maintenant)
		local mesDegats = joueur:GetAttribute("DegatsBoss") or 0
		local chances = Config.chancesCoffres(mesDegats / math.max(1, pvMax))
		maPart.Text = mesDegats > 0 and string.format("Tes dégâts : %s (%d%%)  -  coffre légendaire %.1f %%, mythique %.2f %%", formater(mesDegats),
			math.floor(mesDegats / math.max(1, pvMax) * 100 + 0.5), chances[4], chances[5])
			or "Frappe le boss ! Plus tu fais de dégâts, meilleur sera ton coffre."
	else
		montrerBarre(false)
		pvAffiche = 1
		local reste = (etat:GetAttribute("Prochain") or maintenant) - maintenant
		textePastille.Text = "Boss dans " .. horloge(reste)
		textePastille.TextColor3 = reste < 60 and Color3.fromRGB(255, 120, 120) or Color3.new(1, 1, 1)
	end
end)

-- ===== Chiffres de dégâts qui sautent =====
remotes:WaitForChild("BossTouche").OnClientEvent:Connect(function(degats, critique)
	Sons.jouer("CoupBoss", critique and 0.8 or 1 + math.random() * 0.15)
	local position = souris.Hit.Position
	local support = Instance.new("Part")
	support.Anchored = true
	support.CanCollide = false
	support.CanQuery = false
	support.Transparency = 1
	support.Size = Vector3.new(0.2, 0.2, 0.2)
	support.CFrame = CFrame.new(position)
	support.Parent = workspace
	local panneau = ui("BillboardGui", support, {
		Size = UDim2.new(0, critique and 130 or 90, 0, critique and 50 or 36),
		AlwaysOnTop = true,
		Adornee = support,
	})
	local t = texte(panneau, (critique and "CRITIQUE ! -" or "-") .. formater(degats), {
		Size = UDim2.new(1, 0, 1, 0),
		TextColor3 = critique and Color3.fromRGB(255, 220, 60) or Color3.fromRGB(255, 255, 255),
	})
	-- impact là où le coup touche : éclair en étoile, onde, poussière et éclats de pierre
	local outil = joueur.Character and joueur.Character:FindFirstChildOfClass("Tool")
	local manche = outil and outil:FindFirstChild("Handle")
	local traineeArme = manche and manche:FindFirstChild("Trainee")
	local couleurArme = traineeArme and traineeArme.Color.Keypoints[#traineeArme.Color.Keypoints].Value or nil
	Effets.impact(position, critique and Color3.fromRGB(255, 210, 70) or couleurArme, critique)
	local arrivee = position + Vector3.new(math.random(-2, 2), 4 + math.random() * 2, math.random(-2, 2))
	tween(support, 0.8, { CFrame = CFrame.new(arrivee) })
	task.delay(0.4, function()
		tween(t, 0.4, { TextTransparency = 1 })
	end)
	Debris:AddItem(support, 0.9)
end)

-- ===== Onde de choc : saute pour l'éviter ! =====
local function secouer(duree, force)
	local camera = workspace.CurrentCamera
	local fin = os.clock() + duree
	local connexion
	connexion = RunService.RenderStepped:Connect(function()
		if os.clock() > fin then
			connexion:Disconnect()
			return
		end
		local f = force * (fin - os.clock()) / duree
		camera.CFrame *= CFrame.Angles(math.rad((math.random() - 0.5) * f), math.rad((math.random() - 0.5) * f), 0)
	end)
end

remotes:WaitForChild("BossOnde").OnClientEvent:Connect(function(centre, rayon)
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	local humanoide = perso and perso:FindFirstChildOfClass("Humanoid")
	if not racine or not humanoide then
		return
	end
	local ecart = Vector3.new(racine.Position.X - centre.X, 0, racine.Position.Z - centre.Z)
	local distance = ecart.Magnitude
	if distance > rayon * 2.5 then
		return
	end
	secouer(0.4, distance < rayon and 3 or 1.2)
	-- en l'air au moment de l'onde = esquivée
	if distance < rayon and humanoide.FloorMaterial ~= Enum.Material.Air then
		local direction = distance > 0.1 and ecart.Unit or Vector3.new(1, 0, 0)
		racine.AssemblyLinearVelocity = direction * 70 + Vector3.new(0, 45, 0)
	end
end)

-- ===== Résultat du combat =====
remotes:WaitForChild("BossResultat").OnClientEvent:Connect(function(gagne, part, rang, gain, geodes)
	Sons.jouer(gagne and "Revelation" or "Refus")
	-- mêmes messages simples que le reste du jeu, au milieu de l'écran
	Messages.afficher(gagne and "Boss vaincu !" or "Le boss s'est enfui...", gagne and Color3.fromRGB(255, 215, 70) or Color3.fromRGB(220, 220, 230), 5)
	Messages.afficher(string.format("Rang %d  -  %d%% des dégâts  -  +%s $", rang, math.floor(part * 100 + 0.5), formater(gain)), Color3.fromRGB(150, 255, 130), 5)
	if #geodes > 0 then
		local noms = {}
		for _, cle in geodes do
			table.insert(noms, Config.OEUFS[cle] and Config.OEUFS[cle].nom or cle)
		end
		Messages.afficher(table.concat(noms, " + ") .. " dans tes mains !", Config.OEUFS[geodes[#geodes]].couleur, 5)
	elseif gagne then
		Messages.afficher("Fais au moins 1% des dégâts pour gagner un œuf", Color3.fromRGB(220, 220, 230), 5)
	end
end)

-- ===== Touché par une attaque du boss (zone rouge) : projeté et sonné 2 secondes =====
remotes:WaitForChild("BossCoup").OnClientEvent:Connect(function(direction)
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	if racine then
		racine.AssemblyLinearVelocity = direction * 75 + Vector3.new(0, 50, 0)
	end
	Sons.jouer("Impact", 0.7)
	secouer(0.5, 3)
	local voile = ui("Frame", ecran, { Position = UDim2.fromOffset(0, -60), Size = UDim2.new(1, 0, 1, 160), BackgroundColor3 = Color3.fromRGB(255, 40, 40), BackgroundTransparency = 0.6, BorderSizePixel = 0, ZIndex = 45 })
	tween(voile, 0.6, { BackgroundTransparency = 1 })
	Debris:AddItem(voile, 0.7)
	local t = texte(ecran, "SONNÉ !", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.32), Size = UDim2.fromScale(0.3, 0.08),
		TextColor3 = Color3.fromRGB(255, 90, 90), ZIndex = 46 })
	task.delay(2, function()
		tween(t, 0.3, { TextTransparency = 1 })
		Debris:AddItem(t, 0.4)
	end)
end)

-- ===== Animation du boss =====
-- Le serveur déplace le boss ; ici, chaque joueur anime ses membres (marche, respiration, attaques)
-- en tournant ses articulations. L'attribut « Etat » dit ce qu'il fait (marche, frappe, pluie, rayon, anneau, chute).
do
	local CF, rx, ry, rz = CFrame.new, CFrame.Angles, nil, nil
	rx = function(a)
		return CFrame.Angles(a, 0, 0)
	end
	ry = function(a)
		return CFrame.Angles(0, a, 0)
	end
	rz = function(a)
		return CFrame.Angles(0, 0, a)
	end
	local _ = CF
	local function lisse(x)
		x = math.clamp(x, 0, 1)
		return x * x * (3 - 2 * x)
	end
	-- montée puis descente d'un geste : « preparation » secondes pour lever, puis coup rapide et retour
	local function geste(p, preparation)
		if p < preparation then
			return lisse(p / preparation), 0
		end
		local apres = p - preparation
		return 1 - lisse(apres / 0.6), math.clamp(1 - apres / 0.5, 0, 1)
	end

	local actuel, moteurs = nil, {}
	local marche = 0
	local pas = 0

	local function trouver()
		local m = workspace:FindFirstChild("Boss")
		if m ~= actuel then
			actuel = m
			moteurs = {}
			if m and m:IsA("Model") then
				for _, d in m:GetDescendants() do
					if d:IsA("Motor6D") then
						moteurs[d.Name] = d
					end
				end
				m.DescendantAdded:Connect(function(d)
					if d:IsA("Motor6D") and actuel == m then
						moteurs[d.Name] = d
					end
				end)
			end
		end
		return actuel
	end

	local function poser(nom, cf)
		local m = moteurs[nom]
		if m then
			m.Transform = cf
		end
	end

	local ANIMS = {}
	ANIMS.golem = function(t, etat, p, w, phase)
		local s = math.sin(phase)
		local respire = math.sin(t * 1.8)
		local lever, coup = 0, 0
		local bras, ecart, penche, teteHaut, secoue = 0, 0, 0, 0, 0
		if etat == "frappe" then
			lever, coup = geste(p, 1.5)
			bras = lever * 2.7 + coup * 0
			penche = -lever * 0.25 + coup * 0.45
		elseif etat == "pluie" then
			lever = geste(p, 1.3)
			ecart = lever * 2.2
			teteHaut = lever * 0.55
			penche = -lever * 0.2
		elseif etat == "anneau" then
			lever, coup = geste(p, 1.7)
			ecart = lever * 1.5
			secoue = lever * math.sin(p * 18) * 0.06
			penche = coup * 0.3
		elseif etat == "rayon" then
			lever = geste(p, 1.3)
			bras = lever * 1.5
			penche = lever * 0.15
		elseif etat == "chute" then
			ecart = 1
		end
		poser("JambeG", rx(s * 0.45 * w))
		poser("JambeD", rx(-s * 0.45 * w))
		poser("Bassin", CF(0, math.abs(s) * 0.7 * w + respire * 0.15 - coup * 1.2, 0) * rz(s * 0.05 * w))
		poser("Torse", rx(penche + respire * 0.02) * ry(s * 0.12 * w + secoue) * rz(secoue))
		poser("Tete", rx(-teteHaut + math.sin(t * 0.9) * 0.05) * ry(math.sin(t * 0.6) * 0.3 * (1 - lever)))
		local balance = s * 0.5 * w + respire * 0.04
		poser("EpauleG", rx(-balance + bras) * rz(-ecart - 0.05))
		poser("EpauleD", rx(balance + bras) * rz(ecart + 0.05))
		poser("CoudeG", rx(0.25 + lever * 0.4 + math.max(0, -s) * 0.3 * w))
		poser("CoudeD", rx(0.25 + lever * 0.4 + math.max(0, s) * 0.3 * w))
	end
	ANIMS.araignee = function(t, etat, p, w, phase)
		local respire = math.sin(t * 2.4)
		local cabre, crispe, secoue = 0, 0, 0
		if etat == "rayon" then
			cabre = geste(p, 1.3) * 0.4
		elseif etat == "frappe" then
			local l, c = geste(p, 1.5)
			crispe = l * 0.25
			cabre = c * 0.2
		elseif etat == "pluie" then
			secoue = geste(p, 1.3) * math.sin(p * 20) * 0.05
		end
		poser("Corps", CF(0, respire * 0.25 + math.abs(math.sin(phase)) * 0.4 * w - crispe * 3, 0) * rx(cabre) * rz(secoue))
		poser("Tete", ry(math.sin(t * 0.8) * 0.2) * rx(-cabre * 0.5))
		local claque = math.sin(t * (etat == "marche" and 5 or 12)) * 0.25
		poser("CrocG", ry(claque))
		poser("CrocD", ry(-claque))
		for cote, signe in { G = -1, D = 1 } do
			for k = 0, 3 do
				local groupeA = ((k % 2 == 0) == (cote == "G"))
				local f = phase + (groupeA and 0 or math.pi)
				local leve = math.max(0, math.cos(f)) * 0.3 * w
				local avant = math.sin(f) * 0.28 * w
				-- les pattes avant se lèvent quand il se cabre
				if k == 0 then
					leve += cabre * 1.6
				end
				leve += crispe * 0.5 + math.sin(t * 2 + k) * 0.02
				poser("Hanche" .. cote .. k, ry(-signe * avant) * rz(signe * leve))
				poser("Genou" .. cote .. k, rz(-signe * leve * 0.6))
			end
		end
	end
	ANIMS.slime = function(t, etat, p, w, phase)
		local saut = math.abs(math.sin(phase)) * 3.2 * w
		local mou = math.sin(t * 2.2)
		local tremble, leveCouronne = 0, 0
		if etat == "anneau" or etat == "pluie" then
			tremble = geste(p, 1.4) * math.sin(p * 22) * 0.07
			leveCouronne = geste(p, 1.4) * 2
		elseif etat == "frappe" then
			local l = geste(p, 1.5)
			tremble = l * math.sin(p * 10) * 0.04
		end
		poser("Corps", CF(0, saut + mou * 0.35, 0) * rx(math.sin(phase * 2) * 0.06 * w + math.sin(t * 1.7) * 0.03) * rz(mou * 0.035 + tremble))
		poser("Coeur", CF(0, math.sin(t * 4) * 0.6, 0) * ry(t * 0.7))
		poser("Visage", CF(0, mou * 0.2, 0) * ry(math.sin(t * 0.5) * 0.08))
		poser("Couronne", CF(0, leveCouronne + math.max(0, math.sin(phase)) * 0.6 * w, 0) * rz(math.sin(t * 1.3) * 0.12) * rx(math.sin(t * 1.1) * 0.06))
		poser("Orbite", ry(t * 0.9) * CF(0, math.abs(math.sin(t * 4)) * 1.2, 0))
	end

	-- boss en vrai modèle 3D : le corps entier marche lourdement, se penche et saute pour attaquer ;
	-- s'il a un squelette, ses bras, jambes et tête bougent aussi
	ANIMS.modele = function(t, etat, p, w, phase)
		local s = math.sin(phase)
		local respire = math.sin(t * 1.6)
		local lever, coup, penche, secoue, saut = 0, 0, 0, 0, 0
		if etat == "frappe" then
			lever, coup = geste(p, 1.5)
			penche = -lever * 0.18 + coup * 0.35
		elseif etat == "pluie" then
			lever = geste(p, 1.3)
			penche = -lever * 0.22
		elseif etat == "anneau" then
			lever, coup = geste(p, 1.7)
			secoue = lever * math.sin(p * 18) * 0.05
			saut = lever * 2.5 - coup * 1
		elseif etat == "rayon" then
			lever = geste(p, 1.3)
			penche = lever * 0.12
		elseif etat == "chute" then
			lever = 1
		end
		poser("Corps", CF(0, math.abs(s) * 0.9 * w + respire * 0.25 + saut, 0) * rx(penche + respire * 0.015) * ry(s * 0.06 * w + secoue) * rz(s * 0.07 * w + secoue))
		for nom, moteur in moteurs do
			if nom ~= "Corps" then
				local n = string.lower(nom)
				local cote = (n:find("left") or n:find("gauche") or n:sub(1, 1) == "l") and 1 or -1
				if n:find("shoulder") or n:find("arm") or n:find("epaule") or n:find("bras") then
					moteur.Transform = rx(cote * s * 0.45 * w - lever * 1.6 + coup * 1.2)
				elseif n:find("hip") or n:find("leg") or n:find("hanche") or n:find("jambe") then
					moteur.Transform = rx(-cote * s * 0.4 * w)
				elseif n:find("neck") or n:find("head") or n:find("cou") then
					moteur.Transform = ry(math.sin(t * 0.6) * 0.25 * (1 - lever)) * rx(-lever * 0.2)
				end
			end
		end
	end

	RunService.RenderStepped:Connect(function(dt)
		local m = trouver()
		if not m then
			return
		end
		local forme = m:GetAttribute("Forme") or "golem"
		local anim = ANIMS[forme]
		if not anim then
			return
		end
		local etatB = m:GetAttribute("Etat") or "marche"
		local p = workspace:GetServerTimeNow() - (m:GetAttribute("EtatDebut") or 0)
		local voulu = (m:GetAttribute("Avance") and etatB == "marche") and 1 or 0
		marche += (voulu - marche) * math.min(1, dt * 6)
		local vitesse = forme == "araignee" and 7 or (forme == "slime" and 4 or 3.4)
		pas += dt * vitesse * (0.25 + marche)
		anim(os.clock(), etatB, p, marche, pas)
	end)
end
