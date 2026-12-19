-- Tes bâtiments modifiés dans Studio (Workspace > MesBatiments) : au lancement, ce dossier part dans ServerStorage
-- (les joueurs ne le voient pas), les scripts construisent la carte comme d'habitude, puis chaque bâtiment
-- construit est remis comme TA version (voir CarteFigee : pièces bougées, recolorées, supprimées, ajoutées).
local CarteFigee = require(script.Parent:WaitForChild("CarteFigee"))

local dossier = CarteFigee.reference() -- (le range tout de suite dans ServerStorage)
if not dossier then
	return
end

-- on attend que la carte soit construite
local debut = os.clock()
while not workspace:GetAttribute("MondeComplet") and os.clock() - debut < 240 do
	task.wait(0.5)
end

-- le n-ième enfant de « parent » qui s'appelle « nom » (attend un peu s'il n'est pas encore là)
local function trouver(parent, nom, numero, attente)
	local fin = os.clock() + attente
	repeat
		local n = 0
		for _, enfant in parent:GetChildren() do
			if enfant.Name == nom then
				n += 1
				if n == numero then
					return enfant
				end
			end
		end
		task.wait(0.5)
	until os.clock() > fin
	return nil
end

-- attend qu'un bâtiment ait fini d'être construit (plus rien ne s'ajoute pendant 3 secondes)
local function attendreFini(objet)
	local avant, calme = -1, 0
	local limite = os.clock() + 60
	while calme < 3 and os.clock() < limite do
		local n = #objet:GetDescendants()
		if n == avant then
			calme += 1
		else
			calme, avant = 0, n
		end
		task.wait(1)
	end
end

local function traiter(ref, parentJeu, chemin, numero)
	local objet = trouver(parentJeu, ref.Name, numero, 30)
	if objet then
		attendreFini(objet)
		CarteFigee.appliquer(objet, chemin, numero)
	elseif ref:GetAttribute("Fige") == nil and ref:GetAttribute("FigeNb") == nil then
		-- un bâtiment que tu as ajouté toi-même : on le met en jeu
		local copie = ref:Clone()
		for _, d in copie:GetDescendants() do
			if d:IsA("BaseScript") then
				d.Enabled = false
			end
		end
		copie.Parent = parentJeu
		print(("[MesBatiments] %s : ajouté (ton bâtiment)"):format(table.concat(chemin, ".")))
	end
end

local function numeros(enfants)
	local vus = {}
	local liste = {}
	for _, ref in enfants do
		vus[ref.Name] = (vus[ref.Name] or 0) + 1
		table.insert(liste, { ref, vus[ref.Name] })
	end
	return liste
end

for _, paire in numeros(dossier:GetChildren()) do
	local ref, numero = paire[1], paire[2]
	if ref.Name == "Carte" and ref:IsA("Folder") then
		local carte = workspace:FindFirstChild("Carte")
		if carte then
			for _, p in numeros(ref:GetChildren()) do
				task.spawn(traiter, p[1], carte, { "Carte", p[1].Name }, p[2])
			end
		end
	else
		task.spawn(traiter, ref, workspace, { ref.Name }, numero)
	end
end
