-- Animations faites chez le joueur (rien sur le réseau) : les tourbillons des portails.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

-- ===== Tourbillons des portails (OBBY, ARENA, BACK) : les disques en dégradé tournent (lisse, aucune pièce visible) =====
local degrades = {}
local function ajouterDegrade(g)
	if g:IsA("UIGradient") then
		degrades[g] = g:GetAttribute("Vitesse") or 40
	end
end
for _, g in CollectionService:GetTagged("DegradePortail") do
	ajouterDegrade(g)
end
CollectionService:GetInstanceAddedSignal("DegradePortail"):Connect(ajouterDegrade)
CollectionService:GetInstanceRemovedSignal("DegradePortail"):Connect(function(g)
	degrades[g] = nil
end)
RunService.RenderStepped:Connect(function(dt)
	for g, vitesse in degrades do
		if not g.Parent then
			degrades[g] = nil
		elseif vitesse ~= 0 then
			g.Rotation = (g.Rotation + vitesse * dt) % 360
		end
	end
end)
