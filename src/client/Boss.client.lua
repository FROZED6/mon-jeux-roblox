-- Écran du boss : barre de vie, compte à rebours, dégâts, ondes de choc, récompenses et cristaux.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Sons = require(Shared:WaitForChild("Sons"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local etat = ReplicatedStorage:WaitForChild("Boss")
local joueur = Players.LocalPlayer
local souris = joueur:GetMouse()

local POLICE = Enum.Font.FredokaOne

local ecran = Instance.new("ScreenGui")
ecran.Name = "EcranBoss"
ecran.ResetOnSpawn = false
ecran.IgnoreGuiInset = true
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
	ui("UIStroke", t, { Thickness = 2 })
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
	n = math.floor(n)
	if n >= 1e6 then
		return string.format("%.1fM", n / 1e6)
	elseif n >= 1e3 then
		return string.format("%.1fk", n / 1e3)
	end
	return tostring(n)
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
local textePastille = texte(pastille, "⚔️ Boss dans 0:00", {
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
		nomBoss.Text = "⚔️ " .. (etat:GetAttribute("Nom") or "Boss")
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
		tempsBoss.Text = "⏱ " .. horloge((etat:GetAttribute("Fin") or maintenant) - maintenant)
		local mesDegats = joueur:GetAttribute("DegatsBoss") or 0
		local total = math.max(1, pvMax - pv)
		maPart.Text = mesDegats > 0 and string.format("Tes dégâts : %s (%d%% du total)", formater(mesDegats), math.floor(mesDegats / total * 100 + 0.5))
			or "Clique sur le boss pour le frapper !"
	else
		montrerBarre(false)
		pvAffiche = 1
		local reste = (etat:GetAttribute("Prochain") or maintenant) - maintenant
		textePastille.Text = "⚔️ Boss dans " .. horloge(reste)
		textePastille.TextColor3 = reste < 60 and Color3.fromRGB(255, 120, 120) or Color3.new(1, 1, 1)
	end
end)

-- ===== Chiffres de dégâts qui sautent =====
remotes:WaitForChild("BossTouche").OnClientEvent:Connect(function(degats, critique)
	Sons.jouer("Craquement", critique and 0.8 or 1.1 + math.random() * 0.3)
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
	local panneau = ui("Frame", ecran, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.45, 0),
		Size = UDim2.new(0, 0, 0, 0),
		BackgroundColor3 = Color3.fromRGB(26, 20, 34),
		BackgroundTransparency = 0.05,
		ZIndex = 40,
	})
	arrondir(panneau, UDim.new(0, 20))
	ui("UIStroke", panneau, { Thickness = 4, Color = gagne and Color3.fromRGB(255, 205, 60) or Color3.fromRGB(150, 150, 160) })
	local lignes = {
		{ gagne and "🏆 BOSS VAINCU !" or "Le boss s'est enfui...", 0.06, 0.2, gagne and Color3.fromRGB(255, 215, 70) or Color3.fromRGB(220, 220, 230) },
		{ string.format("Rang %d  •  %d%% des dégâts", rang, math.floor(part * 100 + 0.5)), 0.3, 0.13, Color3.new(1, 1, 1) },
		{ "+" .. formater(gain) .. " $", 0.46, 0.15, Color3.fromRGB(150, 255, 130) },
	}
	if #geodes > 0 then
		local noms = {}
		for _, cle in geodes do
			table.insert(noms, Config.OEUFS[cle] and Config.OEUFS[cle].nom or cle)
		end
		table.insert(lignes, { "💎 " .. table.concat(noms, " + "), 0.64, 0.13, Config.OEUFS[geodes[#geodes]].couleur })
		table.insert(lignes, { "dans tes mains !", 0.78, 0.1, Color3.fromRGB(220, 220, 230) })
	elseif gagne then
		table.insert(lignes, { "Fais au moins 1% des dégâts pour gagner une géode", 0.66, 0.1, Color3.fromRGB(220, 220, 230) })
	end
	for _, l in lignes do
		texte(panneau, l[1], {
			Position = UDim2.new(0.06, 0, l[2], 0),
			Size = UDim2.new(0.88, 0, l[3], 0),
			TextColor3 = l[4],
			ZIndex = 41,
		})
	end
	tween(panneau, 0.45, { Size = UDim2.new(0, 440, 0, 260) }, Enum.EasingStyle.Back)
	task.delay(6, function()
		tween(panneau, 0.3, { Size = UDim2.new(0, 0, 0, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(panneau, 0.4)
	end)
end)

-- ===== Cristal ramassé =====
remotes:WaitForChild("CristalRamasse").OnClientEvent:Connect(function(rarete, gain, geode)
	local infos = Config.RARETES[rarete]
	Sons.jouer(infos.ordre >= 5 and "Revelation" or "Achat", 1.3 - infos.ordre * 0.05)
	local message = "💠 Cristal " .. rarete .. " : +" .. formater(gain) .. " $"
	if geode then
		message ..= "  +  " .. Config.OEUFS[geode].nom .. " !"
	end
	local t = texte(ecran, message, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0.8, 0),
		Size = UDim2.new(0.5, 0, 0.045, 0),
		TextColor3 = infos.couleur,
		ZIndex = 50,
	})
	tween(t, 0.3, { Position = UDim2.new(0.5, 0, 0.76, 0) }, Enum.EasingStyle.Back)
	task.delay(2.8, function()
		tween(t, 0.4, { TextTransparency = 1 })
		Debris:AddItem(t, 0.5)
	end)
end)

-- Les noms des cristaux flottent doucement (fait par chaque joueur, plus fluide)
local cristaux = workspace:WaitForChild("CristauxPlace")
RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for _, modele in cristaux:GetChildren() do
		local panneau = modele.PrimaryPart and modele.PrimaryPart:FindFirstChildOfClass("BillboardGui")
		if panneau then
			panneau.StudsOffsetWorldSpace = Vector3.new(0, modele.PrimaryPart.Size.Y / 2 + 1.5 + math.sin(t * 2) * 0.3, 0)
		end
	end
end)
