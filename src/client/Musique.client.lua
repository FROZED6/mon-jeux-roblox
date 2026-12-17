-- Musique de fond : une liste de morceaux qui s'enchaînent doucement (fondu entre deux morceaux).
-- Le volume se règle dans les Réglages (groupe de sons « Musique »).
-- Tes propres musiques (sons dont le nom contient « music » ou « musique », dans ServerStorage) passent avant celles de Roblox.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Sons = require(Shared:WaitForChild("Sons"))

local VOLUME = 0.35 -- volume de base (le réglage « Musique » le multiplie)
local FONDU = 2.5

-- la liste : d'abord tes musiques, sinon celles de la config
local function liste()
	local morceaux = {}
	local dossier = ReplicatedStorage:FindFirstChild("Sons3D")
	for _, son in dossier and dossier:GetChildren() or {} do
		local nom = string.lower(son.Name)
		if son:IsA("Sound") and (nom:find("music", 1, true) or nom:find("musique", 1, true)) then
			table.insert(morceaux, son.SoundId)
		end
	end
	if #morceaux == 0 then
		for _, id in Config.MUSIQUES or {} do
			table.insert(morceaux, "rbxassetid://" .. id)
		end
	end
	return morceaux
end

task.wait(3) -- laisse le temps à l'écran de chargement et aux sons du pack d'arriver
local morceaux = liste()
if #morceaux == 0 then
	return
end
-- ordre mélangé, puis on boucle
for i = #morceaux, 2, -1 do
	local j = math.random(i)
	morceaux[i], morceaux[j] = morceaux[j], morceaux[i]
end

local groupe = Sons.groupe("Musique")
local numero = 0
while true do
	numero = numero % #morceaux + 1
	local son = Instance.new("Sound")
	son.Name = "MusiqueDeFond"
	son.SoundId = morceaux[numero]
	son.Volume = 0
	son.SoundGroup = groupe
	son.Parent = SoundService
	son:Play()
	-- attend que le morceau soit chargé (sinon on passe au suivant)
	local debut = os.clock()
	while not son.IsLoaded and os.clock() - debut < 10 do
		task.wait(0.2)
	end
	if not son.IsLoaded or son.TimeLength <= 0 then
		son:Destroy()
		task.wait(1)
		continue
	end
	TweenService:Create(son, TweenInfo.new(FONDU), { Volume = VOLUME }):Play()
	-- fondu de sortie juste avant la fin du morceau
	while son.Parent and son.IsPlaying and son.TimePosition < son.TimeLength - FONDU - 0.2 do
		task.wait(0.25)
	end
	TweenService:Create(son, TweenInfo.new(FONDU), { Volume = 0 }):Play()
	task.wait(FONDU)
	son:Destroy()
	task.wait(1.5) -- petite pause entre deux morceaux
end
