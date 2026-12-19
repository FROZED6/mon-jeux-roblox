-- Aperçu de la carte en mode édition : Workspace > ApercuScripts est une copie figée de tout ce que
-- les scripts construisent eux-mêmes (la place, les bases, les boutiques, le parcours, l'arène...).
-- Elle sert seulement à VOIR la carte dans Studio sans lancer de test.
-- Au lancement du jeu, on la jette tout de suite : les scripts reconstruisent ces objets
-- (ils en ont besoin pour les boutons, les bases, les classements...), donc rien n'est en double.
-- (Le décor que tu veux vraiment modifier va dans Workspace > MaCarte : voir Monde.server.lua.)
local apercu = workspace:FindFirstChild("ApercuScripts")
if apercu then
	apercu:Destroy()
end
