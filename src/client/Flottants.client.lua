-- Objets posés sur les piliers : ils flottent doucement et tournent sur eux-mêmes.
-- Le serveur les pose et leur met le tag « ObjetFlottant » ; ici, chaque joueur les anime pour lui
-- (seulement ceux qui sont près de lui, pour que ça ne coûte rien).
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local DISTANCE = 140
local suivis = {} -- [modele] = { centre, relatif, phase }

local function suivre(modele)
	if not modele:IsA("Model") or suivis[modele] then
		return
	end
	local pivot = modele:GetPivot()
	local ok, boite = pcall(function()
		return (modele:GetBoundingBox())
	end)
	if not ok or not boite then
		return
	end
	local centre = boite.Position
	suivis[modele] = {
		centre = centre,
		relatif = CFrame.new(centre):ToObjectSpace(pivot),
		phase = tonumber(modele:GetAttribute("Phase")) or math.random() * 6,
	}
end

for _, m in CollectionService:GetTagged("ObjetFlottant") do
	suivre(m)
end
CollectionService:GetInstanceAddedSignal("ObjetFlottant"):Connect(function(m)
	task.defer(suivre, m)
end)
CollectionService:GetInstanceRemovedSignal("ObjetFlottant"):Connect(function(m)
	suivis[m] = nil
end)

RunService.RenderStepped:Connect(function()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local ici = camera.CFrame.Position
	local t = os.clock()
	for modele, s in suivis do
		if not modele.Parent then
			suivis[modele] = nil
		elseif (s.centre - ici).Magnitude < DISTANCE then
			local haut = math.sin(t * 1.8 + s.phase) * 0.3
			modele:PivotTo(CFrame.new(s.centre + Vector3.new(0, haut, 0)) * CFrame.Angles(0, t * 0.8 + s.phase, 0) * s.relatif)
		end
	end
end)
