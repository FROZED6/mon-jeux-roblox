-- Invites « new gen » : remplace la vieille bulle grise de Roblox (« E  Récupérer : Charbon ») partout dans le jeu.
-- Une carte arrondie avec un dégradé, la touche dans une pastille dorée, l'action en gros, l'objet en petit,
-- une barre qui se remplit quand il faut maintenir, une petite apparition qui rebondit.
-- Marche au clavier, à la manette et au toucher (on peut appuyer directement sur la carte).
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local joueur = Players.LocalPlayer
local CONTOUR = Color3.fromRGB(38, 30, 66)
local OR = Color3.fromRGB(255, 205, 70)
local TITRE = Enum.Font.LuckiestGuy
local ROND = Font.new("rbxasset://fonts/families/FredokaOne.json")

local ecran = Instance.new("ScreenGui")
ecran.Name = "Invites"
ecran.ResetOnSpawn = false
ecran.Parent = joueur:WaitForChild("PlayerGui")

local function ui(classe, parent, props)
	local o = Instance.new(classe)
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
	end
	for k, v in props or {} do
		(o :: any)[k] = v
	end
	o.Parent = parent
	return o
end
local function tween(o, d, props, style, sens)
	local t = TweenService:Create(o, TweenInfo.new(d, style or Enum.EasingStyle.Quad, sens or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

-- toutes les invites du jeu passent en style « Custom » (c'est ce script qui les dessine)
local function adopter(objet)
	if objet:IsA("ProximityPrompt") then
		objet.Style = Enum.ProximityPromptStyle.Custom
	end
end
for _, d in workspace:GetDescendants() do
	adopter(d)
end
workspace.DescendantAdded:Connect(adopter)

-- nom lisible de la touche
local NOMS_TOUCHES = {
	[Enum.KeyCode.ButtonX] = "X", [Enum.KeyCode.ButtonY] = "Y", [Enum.KeyCode.ButtonA] = "A", [Enum.KeyCode.ButtonB] = "B",
	[Enum.KeyCode.ButtonL1] = "LB", [Enum.KeyCode.ButtonR1] = "RB",
}
local function texteTouche(prompt, entree)
	if entree == Enum.ProximityPromptInputType.Touch then
		return nil
	elseif entree == Enum.ProximityPromptInputType.Gamepad then
		return NOMS_TOUCHES[prompt.GamepadKeyCode] or prompt.GamepadKeyCode.Name
	end
	local touche = UserInputService:GetStringForKeyCode(prompt.KeyboardKeyCode)
	if touche == nil or touche == "" then
		touche = prompt.KeyboardKeyCode.Name
	end
	return string.upper(touche)
end

-- la carte est 25 % plus petite et posée SOUS l'objet (elle ne le cache plus)
local K = 0.75
local function creer(prompt, entree)
	local gui = ui("BillboardGui", ecran, { Name = "Invite", AlwaysOnTop = true, Size = UDim2.fromOffset(250, 74), SizeOffset = Vector2.new(0, -1.1),
		LightInfluence = 0, Active = true, ResetOnSpawn = false })
	gui.Adornee = prompt.Parent
	local echelle = ui("UIScale", gui, { Scale = 0.5 * K })

	-- carte : fond sombre en dégradé, bord clair, ombre douce
	local ombre = ui("Frame", gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 4), Size = UDim2.new(1, -6, 1, -6),
		BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.65 })
	ui("UICorner", ombre, { CornerRadius = UDim.new(0, 22) })
	local carte = ui("TextButton", gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -8, 1, -8),
		BackgroundColor3 = Color3.new(1, 1, 1), Text = "", AutoButtonColor = false })
	ui("UICorner", carte, { CornerRadius = UDim.new(0, 22) })
	ui("UIGradient", carte, { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(78, 64, 132), Color3.fromRGB(44, 34, 82)) })
	local bord = ui("UIStroke", carte, { Color = Color3.fromRGB(150, 130, 230), Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	-- reflet en haut de la carte
	local reflet = ui("Frame", carte, { Position = UDim2.new(0, 10, 0, 4), Size = UDim2.new(1, -20, 0.38, 0), BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.88 })
	ui("UICorner", reflet, { CornerRadius = UDim.new(0, 16) })

	-- pastille de la touche (dorée), ou une petite main pour le toucher
	local pastille = ui("Frame", carte, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(48, 48),
		BackgroundColor3 = Color3.new(1, 1, 1) })
	ui("UICorner", pastille, { CornerRadius = UDim.new(0, 14) })
	ui("UIGradient", pastille, { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 236, 140), Color3.fromRGB(240, 165, 40)) })
	ui("UIStroke", pastille, { Color = Color3.fromRGB(120, 70, 10), Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	local touche = texteTouche(prompt, entree)
	local lettre = ui("TextLabel", pastille, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = TITRE, TextScaled = true,
		Text = touche or "", TextColor3 = Color3.fromRGB(90, 50, 10) })
	ui("UIPadding", lettre, { PaddingTop = UDim.new(0.2, 0), PaddingBottom = UDim.new(0.16, 0), PaddingLeft = UDim.new(0.18, 0), PaddingRight = UDim.new(0.18, 0) })
	if not touche then
		-- toucher : un rond qui pulse au milieu de la pastille
		local doigt = ui("Frame", pastille, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.42, 0.42),
			BackgroundColor3 = Color3.fromRGB(90, 50, 10) })
		ui("UICorner", doigt, { CornerRadius = UDim.new(1, 0) })
		TweenService:Create(doigt, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Size = UDim2.fromScale(0.3, 0.3) }):Play()
	end
	-- anneau de maintien autour de la pastille (se remplit pendant qu'on maintient)
	local jauge = ui("Frame", carte, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -6), Size = UDim2.new(1, -28, 0, 5),
		BackgroundColor3 = Color3.fromRGB(25, 18, 50), BackgroundTransparency = 0.2, Visible = prompt.HoldDuration > 0 })
	ui("UICorner", jauge, { CornerRadius = UDim.new(1, 0) })
	local remplie = ui("Frame", jauge, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = OR })
	ui("UICorner", remplie, { CornerRadius = UDim.new(1, 0) })
	ui("UIGradient", remplie, { Color = ColorSequence.new(Color3.fromRGB(255, 240, 150), OR) })

	-- textes : l'action en gros (blanc), l'objet en petit au-dessus (lilas)
	local objet = ui("TextLabel", carte, { Position = UDim2.new(0, 68, 0, 8), Size = UDim2.new(1, -80, 0, 18), BackgroundTransparency = 1,
		FontFace = ROND, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, Text = prompt.ObjectText, TextColor3 = Color3.fromRGB(200, 185, 255) })
	local action = ui("TextLabel", carte, { Position = UDim2.new(0, 68, 0, prompt.ObjectText ~= "" and 26 or 16), Size = UDim2.new(1, -80, 0, 30),
		BackgroundTransparency = 1, Font = TITRE, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, Text = prompt.ActionText,
		TextColor3 = Color3.new(1, 1, 1) })
	ui("UIStroke", action, { Color = CONTOUR, Thickness = 2 })
	-- largeur selon le texte
	local largeur = math.clamp(math.max(#prompt.ActionText * 15, #prompt.ObjectText * 9) + 96, 190, 360)
	gui.Size = UDim2.fromOffset(largeur, 74)

	local liens = {}
	table.insert(liens, prompt:GetPropertyChangedSignal("ActionText"):Connect(function()
		action.Text = prompt.ActionText
	end))
	table.insert(liens, prompt:GetPropertyChangedSignal("ObjectText"):Connect(function()
		objet.Text = prompt.ObjectText
	end))
	local remplissage
	table.insert(liens, prompt.PromptButtonHoldBegan:Connect(function()
		if prompt.HoldDuration > 0 then
			remplie.Size = UDim2.fromScale(0, 1)
			remplissage = tween(remplie, prompt.HoldDuration, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Linear)
		end
		tween(echelle, 0.1, { Scale = 0.94 * K })
	end))
	table.insert(liens, prompt.PromptButtonHoldEnded:Connect(function()
		if remplissage then
			remplissage:Cancel()
		end
		tween(remplie, 0.15, { Size = UDim2.fromScale(0, 1) })
		tween(echelle, 0.15, { Scale = K }, Enum.EasingStyle.Back)
	end))
	table.insert(liens, prompt.Triggered:Connect(function()
		-- petit éclat de lumière sur la carte
		bord.Color = Color3.new(1, 1, 1)
		tween(bord, 0.35, { Color = Color3.fromRGB(150, 130, 230) })
		echelle.Scale = 1.08 * K
		tween(echelle, 0.25, { Scale = K }, Enum.EasingStyle.Back)
	end))
	-- toucher / clic directement sur la carte
	local appuye = false
	table.insert(liens, carte.InputBegan:Connect(function(input)
		if (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) and input.UserInputState ~= Enum.UserInputState.Change then
			appuye = true
			prompt:InputHoldBegin()
		end
	end))
	table.insert(liens, carte.InputEnded:Connect(function(input)
		if appuye and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
			appuye = false
			prompt:InputHoldEnd()
		end
	end))

	-- apparition qui rebondit
	tween(echelle, 0.3, { Scale = K }, Enum.EasingStyle.Back)
	return function()
		for _, l in liens do
			l:Disconnect()
		end
		if appuye then
			prompt:InputHoldEnd()
		end
		tween(echelle, 0.12, { Scale = 0.5 * K }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.13, function()
			gui:Destroy()
		end)
	end
end

ProximityPromptService.PromptShown:Connect(function(prompt, entree)
	if prompt.Style == Enum.ProximityPromptStyle.Default then
		return
	end
	local fermer = creer(prompt, entree)
	prompt.PromptHidden:Wait()
	fermer()
end)
