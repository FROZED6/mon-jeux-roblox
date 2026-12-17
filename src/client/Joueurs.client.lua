-- Liste des joueurs du serveur (remplace celle de Roblox en haut à droite).
-- Elle est en haut à gauche, sous les boutons de Roblox. La touche Tab la cache ou l'affiche.
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local joueur = Players.LocalPlayer

-- on enlève la liste de Roblox (on réessaie : ça échoue parfois au tout début)
task.spawn(function()
	for _ = 1, 20 do
		if pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.PlayerList, false) then
			break
		end
		task.wait(0.5)
	end
end)

local function formater(n)
	local suffixes = { "", "K", "M", "B", "T", "Qa", "Qi" }
	local i = 1
	while n >= 1000 and i < #suffixes do
		n /= 1000
		i += 1
	end
	if i == 1 then
		return tostring(math.floor(n))
	end
	return string.format("%.1f%s", n, suffixes[i])
end

local ecran = Instance.new("ScreenGui")
ecran.Name = "ListeJoueurs"
ecran.ResetOnSpawn = false
ecran.IgnoreGuiInset = true
ecran.Parent = joueur:WaitForChild("PlayerGui")

local LARGEUR, HAUTEUR_LIGNE = 290, 30
local cadre = Instance.new("Frame")
cadre.Position = UDim2.fromOffset(16, 70)
cadre.Size = UDim2.fromOffset(LARGEUR, HAUTEUR_LIGNE + 8)
cadre.BackgroundColor3 = Color3.fromRGB(28, 24, 42)
cadre.BackgroundTransparency = 0.2
cadre.Parent = ecran
Instance.new("UICorner", cadre).CornerRadius = UDim.new(0, 12)
local trait = Instance.new("UIStroke")
trait.Color = Color3.fromRGB(255, 205, 70)
trait.Thickness = 2
trait.Parent = cadre

local function cellule(parent, x, largeur, texte, couleur, alignement)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position = UDim2.new(x, 0, 0, 0)
	t.Size = UDim2.new(largeur, 0, 1, 0)
	t.Font = Enum.Font.LuckiestGuy
	t.TextScaled = true
	t.Text = texte
	t.TextColor3 = couleur
	t.TextXAlignment = alignement or Enum.TextXAlignment.Left
	local contour = Instance.new("UIStroke")
	contour.Thickness = 1.5
	contour.Parent = t
	t.Parent = parent
	return t
end

local entete = Instance.new("Frame")
entete.BackgroundTransparency = 1
entete.Position = UDim2.fromOffset(12, 4)
entete.Size = UDim2.new(1, -24, 0, HAUTEUR_LIGNE - 6)
entete.Parent = cadre
cellule(entete, 0, 0.5, "Joueurs", Color3.fromRGB(255, 225, 130))
cellule(entete, 0.5, 0.27, "Argent", Color3.fromRGB(255, 225, 130), Enum.TextXAlignment.Right)
cellule(entete, 0.77, 0.23, "Géodes", Color3.fromRGB(255, 225, 130), Enum.TextXAlignment.Right)

local lignes = Instance.new("Frame")
lignes.BackgroundTransparency = 1
lignes.Position = UDim2.fromOffset(12, HAUTEUR_LIGNE + 2)
lignes.Size = UDim2.new(1, -24, 1, -HAUTEUR_LIGNE - 6)
lignes.Parent = cadre
local disposition = Instance.new("UIListLayout")
disposition.SortOrder = Enum.SortOrder.LayoutOrder
disposition.Padding = UDim.new(0, 2)
disposition.Parent = lignes

local function rafraichir()
	for _, enfant in lignes:GetChildren() do
		if enfant:IsA("Frame") then
			enfant:Destroy()
		end
	end
	local liste = {}
	for _, autre in Players:GetPlayers() do
		local stats = autre:FindFirstChild("leaderstats")
		local argent = stats and stats:FindFirstChild("Argent")
		local geodes = stats and stats:FindFirstChild("Oeufs")
		table.insert(liste, { joueur = autre, argent = argent and argent.Value or 0, geodes = geodes and geodes.Value or 0 })
	end
	table.sort(liste, function(a, b)
		return a.argent > b.argent
	end)
	for rang, infos in liste do
		local ligne = Instance.new("Frame")
		ligne.LayoutOrder = rang
		ligne.Size = UDim2.new(1, 0, 0, HAUTEUR_LIGNE - 6)
		ligne.BackgroundTransparency = 1
		ligne.Parent = lignes
		local couleur = infos.joueur == joueur and Color3.fromRGB(150, 230, 255) or Color3.new(1, 1, 1)
		cellule(ligne, 0, 0.5, infos.joueur.DisplayName, couleur)
		cellule(ligne, 0.5, 0.27, formater(infos.argent), Color3.fromRGB(255, 220, 90), Enum.TextXAlignment.Right)
		cellule(ligne, 0.77, 0.23, formater(infos.geodes), Color3.fromRGB(200, 160, 255), Enum.TextXAlignment.Right)
	end
	local nombre = math.min(#liste, 10)
	cadre.Size = UDim2.fromOffset(LARGEUR, HAUTEUR_LIGNE + 8 + nombre * HAUTEUR_LIGNE)
end

UserInputService.InputBegan:Connect(function(entree, utilise)
	if not utilise and entree.KeyCode == Enum.KeyCode.Tab then
		cadre.Visible = not cadre.Visible
	end
end)

while true do
	rafraichir()
	task.wait(1)
end
