-- Croix de fermeture dessinée avec deux barres tournées : toujours pile au centre du bouton,
-- contrairement à la lettre « X » dont la police décale le dessin.
local Croix = {}

function Croix.poser(bouton: GuiButton, couleur: Color3?)
	if bouton:IsA("TextButton") then
		bouton.Text = ""
	end
	for _, enfant in bouton:GetChildren() do
		if enfant:IsA("TextLabel") and (enfant.Text == "X" or enfant.Text == "x") then
			enfant:Destroy()
		end
	end
	local z = bouton.ZIndex + 3
	-- zone carrée centrée : la croix reste carrée même si le bouton ne l'est pas
	local zone = Instance.new("Frame")
	zone.Name = "Croix"
	zone.AnchorPoint = Vector2.new(0.5, 0.5)
	zone.Position = UDim2.fromScale(0.5, 0.5)
	zone.Size = UDim2.fromScale(0.62, 0.62)
	zone.SizeConstraint = Enum.SizeConstraint.RelativeYY
	zone.BackgroundTransparency = 1
	zone.ZIndex = z
	zone.Parent = bouton
	for _, angle in { 45, -45 } do
		local barre = Instance.new("Frame")
		barre.AnchorPoint = Vector2.new(0.5, 0.5)
		barre.Position = UDim2.fromScale(0.5, 0.5)
		barre.Size = UDim2.fromScale(1, 0.24)
		barre.Rotation = angle
		barre.BackgroundColor3 = couleur or Color3.new(1, 1, 1)
		barre.BorderSizePixel = 0
		barre.ZIndex = z
		barre.Parent = zone
		local coin = Instance.new("UICorner")
		coin.CornerRadius = UDim.new(1, 0)
		coin.Parent = barre
		local trait = Instance.new("UIStroke")
		trait.Color = Color3.fromRGB(70, 20, 30)
		trait.Thickness = 1.5
		trait.Parent = barre
	end
	return zone
end

return Croix
