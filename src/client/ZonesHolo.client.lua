-- Animations faites chez le joueur (rien sur le réseau) : les tourbillons des portails.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

-- ===== Tourbillons des portails (OBBY, ARENA, BACK) : les deux bras en spirale tournent sans arrêt =====
local spirales = {}
local function ajouterSpirale(m)
	if m:IsA("Model") then
		spirales[m] = m:GetPivot()
	end
end
for _, m in CollectionService:GetTagged("SpiralePortail") do
	ajouterSpirale(m)
end
CollectionService:GetInstanceAddedSignal("SpiralePortail"):Connect(ajouterSpirale)
CollectionService:GetInstanceRemovedSignal("SpiralePortail"):Connect(function(m)
	spirales[m] = nil
end)
RunService.RenderStepped:Connect(function()
	local camera = workspace.CurrentCamera
	local t = os.clock()
	for m, depart in spirales do
		if not m.Parent then
			spirales[m] = nil
		elseif not camera or (camera.CFrame.Position - depart.Position).Magnitude < 250 then
			m:PivotTo(depart * CFrame.Angles(0, 0, -t * (m:GetAttribute("Vitesse") or 1.5)))
		end
	end
end)
