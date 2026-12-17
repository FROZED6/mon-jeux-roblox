-- Argent par seconde : on mesure les gains passifs (fouille, enclos, reliques) des 30 dernières secondes.
-- Le résultat est affiché dans le HUD et sert aux gains hors ligne (voir Donnees).
local Players = game:GetService("Players")

local FENETRE = 30 -- secondes de mesure
local historique = {} -- [joueur] = liste de { temps, cumul }

Players.PlayerRemoving:Connect(function(joueur)
	historique[joueur] = nil
end)

while true do
	task.wait(2)
	local maintenant = os.clock()
	for _, joueur in Players:GetPlayers() do
		local cumul = joueur:GetAttribute("RevenuCumul")
		if cumul then
			local liste = historique[joueur]
			if not liste then
				liste = {}
				historique[joueur] = liste
			end
			table.insert(liste, { maintenant, cumul })
			while #liste > 2 and maintenant - liste[1][1] > FENETRE do
				table.remove(liste, 1)
			end
			local premier = liste[1]
			local duree = maintenant - premier[1]
			-- il faut au moins 10 secondes de mesure ; avant, on garde la valeur sauvegardée
			if duree >= 10 then
				joueur:SetAttribute("ArgentParSeconde", math.floor((cumul - premier[2]) / duree))
			end
		end
	end
end
