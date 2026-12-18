-- Ondes des zones holographiques au sol (boutique d'œufs, armurerie) : 3 demi-cercles qui s'allument
-- l'un après l'autre, du bord de la boutique vers l'extérieur. Animé ici, chez le joueur (rien sur le réseau).
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local parties = {}
local function ajouter(p)
	parties[p] = true
end
for _, p in CollectionService:GetTagged("OndeZone") do
	ajouter(p)
end
CollectionService:GetInstanceAddedSignal("OndeZone"):Connect(ajouter)
CollectionService:GetInstanceRemovedSignal("OndeZone"):Connect(function(p)
	parties[p] = nil
end)

local cumul = 0
RunService.Heartbeat:Connect(function(dt)
	cumul += dt
	if cumul < 1 / 30 then
		return
	end
	cumul = 0
	local t = os.clock()
	for p in parties do
		local i = p:GetAttribute("Onde") or 1
		local phase = (t / 2.4 - (i - 1) * 0.28) % 1
		local force = math.max(0, math.sin(phase * math.pi)) ^ 2
		p.Transparency = 1 - force * 0.75
	end
end)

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
