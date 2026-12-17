-- Adoucit tout ce qui brille : les grandes surfaces « néon » deviennent mates (elles gardent leur couleur)
-- et les lumières sont moins fortes. Ça s'applique aussi à tout ce qui apparaît plus tard (boss, effets...).
local TAILLE_MAX_NEON = 2.5 -- au-delà (en studs), une pièce néon éblouit : on la rend mate
local LUMIERE_MAX = 0.9

local function adoucir(objet)
	if objet:IsA("BasePart") then
		if objet.Material == Enum.Material.Neon and objet.Size.Magnitude > TAILLE_MAX_NEON then
			objet.Material = Enum.Material.SmoothPlastic
		end
	elseif (objet:IsA("PointLight") or objet:IsA("SpotLight") or objet:IsA("SurfaceLight")) and not objet:GetAttribute("Adoucie") then
		objet:SetAttribute("Adoucie", true)
		objet.Brightness = math.min(objet.Brightness * 0.5, LUMIERE_MAX)
	elseif objet:IsA("ParticleEmitter") then
		objet.LightEmission = math.min(objet.LightEmission, 0.4)
	end
end

for _, objet in workspace:GetDescendants() do
	adoucir(objet)
end
workspace.DescendantAdded:Connect(function(objet)
	-- on attend que la pièce soit réglée par le script qui l'a créée
	task.defer(adoucir, objet)
end)
