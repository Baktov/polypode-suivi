-- Polypode Suivi: Decouverte — WoW Forever : livres de bibliothèque, sac de couchage, accès aux donjons et raids

local _, ns = ...
local L = ns.L

-- DÉCOUVERTE (WoW Forever, section K, 2.23.0) : avancement de chaque personnage dans quelques
-- quêtes propres à Forever, relevé sur place et synchronisé comme les autres sections.
--   f = faction (A / H), pour relire les étapes des autres personnages ;
--   b = un caractère par livre de BOOKS : 1 rendu, 2 dans les sacs ou la banque (à rendre), 0 à
--       trouver, « - » pas pour cette faction ;
--   g = paliers de la bibliothèque déjà rendus (LIBRARY_GOALS) ;
--   s = étapes faites de la chaîne du sac de couchage (SLEEPING_BAG), o = 1 si le sac est obtenu ;
--   a = un caractère par accès de ACCESS : 1 obtenu (dernière quête rendue ou objet possédé),
--       2 commencé (une étape faite ou dans le journal), 0 pas commencé ;
--   a<n> = un caractère par étape de l'accès n : 1 rendue, 2 dans le journal, 0 à faire ;
--   p = 1 double spécialisation achetée, 0 non (absent si le jeu ne répond pas) ;
--   r = monte : 0 pas achetée, 1 normale, 2 rapide (2.24.0).
-- Seuls des identifiants du jeu (quêtes, objets, instances) sont repris ; ils ont été relevés dans
-- les données de NaowhForever (panneau « Découverte », chaînes de quêtes), qui donne aussi le
-- chemin de chaque étape. Rien sur Retail.

if (tonumber((select(4, GetBuildInfo()))) or 0) >= 100000 then return end

-- Livres : { quête rendue, objet, faction A / H / B (les deux) }. Deux livres absents du jeu
-- (79953, 81951) sont écartés.
local BOOKS = {
	{ 79092, 203755, "B" }, { 79091, 203754, "A" }, { 79093, 208860, "B" }, { 79095, 208185, "B" },
	{ 79094, 207972, "B" }, { 79096, 210177, "H" }, { 78142, 209845, "B" }, { 78147, 209849, "B" },
	{ 78148, 209850, "B" }, { 78146, 209848, "B" }, { 78127, 209844, "B" }, { 78124, 209843, "B" },
	{ 78145, 209847, "B" }, { 79097, 208800, "B" }, { 78143, 209846, "B" }, { 78149, 209851, "B" },
	{ 79535, 213165, "B" }, { 79947, 215683, "B" }, { 79948, 215815, "B" }, { 79952, 215822, "B" },
	{ 79949, 215816, "B" }, { 79950, 215817, "B" }, { 79951, 215820, "B" },
	{ 81947, 220345, "B" }, { 81949, 220346, "B" }, { 81952, 220348, "B" }, { 81953, 220349, "B" },
	{ 81954, 220350, "B" }, { 81955, 220352, "B" }, { 81956, 220353, "B" },
	{ 84397, 228134, "B" }, { 84402, 228141, "B" }, { 84398, 228135, "B" }, { 84399, 228136, "B" },
	{ 84395, 228132, "B" }, { 84396, 228133, "B" }, { 84400, 228138, "B" }, { 84401, 228140, "B" },
}

-- Paliers de la bibliothèque : { quête de récompense, livres demandés }.
local LIBRARY_GOALS = { { 78150, 10 }, { 79536, 20 }, { 82208, 25 }, { 84394, 35 } }

-- Sac de couchage douillet : objet, niveau demandé, et étapes de la chaîne cachée par faction
-- ({ quête faite } ou { started = quête commencée ou faite }).
local SLEEPING_BAG = {
	item = 211527,
	level = 14,
	steps = {
		A = { { started = 79008 }, { 79008 }, { 79192 }, { 79980 }, { 79974 }, { 79975 }, { 79976 } },
		H = { { started = 79007 }, { 79007 }, { 79192 }, { 79980 }, { 79974 }, { 79975 }, { 79976 } },
	},
}

-- Accès aux donjons puis aux raids : instance (nom par GetRealZoneText), objet donné (clé,
-- amulette...) ou nil, nom de repli, niveau demandé par la première quête (nombre ou par faction),
-- et quêtes de la chaîne dans l'ordre, par faction (la dernière donne l'accès). Pas de Cœur du
-- Magma, du Repaire de l'Aile noire ni de Naxxramas : pas encore ouverts sur Forever. Clé des
-- égouts de Dalaran (2.24.0) : chaînes de QuestieDB (prérequis), recoupées avec Attune ; la clé
-- est donnée par « Heart of Disruption » (92458 Alliance, 96984 Horde).
-- Accès facultatifs (optional, 2.24.0) : sans quête, étapes = objets possédés (itemSteps, le
-- dernier est l'objet donné) ; hors du total de la colonne Accès. Tome de Dalaran (invoque Lyn
-- l'Ignorée, Cité de Dalaran) : Grimoire noir pris sur la table d'Arugal (Donjon d'Ombrecroc),
-- changé au foyer tellurique d'Ambremill (Pins-Argentés). Clé écarlate : coffre de l'Arcaniste
-- Doan (Monastère écarlate). Identifiants et niveaux d'Attune (accès 159 et 125) et de NaowhForever.
-- ACCESS_LAYOUT : numéro de la disposition de ACCESS, gardé dans K.v ; une donnée d'une autre
-- disposition (version précédente) n'est pas relue, elle sera remplacée à la prochaine connexion.
local ACCESS_LAYOUT = 2
local ACCESS = {
	{ optional = true, instance = 2959, item = 275989, name = "City of Dalaran", level = 23, itemSteps = { 276561, 275989 } },
	{ optional = true, instance = 189, item = 7146, name = "Scarlet Monastery", level = 25, itemSteps = { 7146 } },
	{ instance = 2959, item = 277507, name = "City of Dalaran", level = 30, steps = {
		A = { 92432, 92458 },
		H = { 544, 93680, 545, 92434, 96984 } } },
	{ instance = 349, item = 17191, name = "Maraudon", level = 41, steps = { A = { 7044, 7046 } } },
	{ instance = 230, item = 11000, name = "Blackrock Depths", level = 48, steps = { A = { 3801, 3802 } } },
	{ instance = 289, item = 13704, name = "Scholomance", level = 50, steps = {
		A = { 5092, 5097, 5533, 5537, 5538, 5801, 5803, 5505 },
		H = { 5096, 5098, 838, 964, 5514, 5802, 5804, 5511 } } },
	{ instance = 229, item = 12344, name = "Upper Blackrock Spire", level = 57, steps = { A = { 4742, 4743 } } },
	{ raid = true, instance = 249, item = 16309, name = "Onyxia's Lair", level = { A = 48, H = 55 }, steps = {
		A = { 4182, 4183, 4184, 4185, 4186, 4223, 4224, 4241, 4242, 4264, 4282, 4322, 6402, 6403, 6501, 6502 },
		H = { 4903, 4941, 4974, 6566, 6567, 6568, 6569, 6570, 6582, 6583, 6584, 6585, 6601, 6602 } } },
}
for _, entry in ipairs(ACCESS) do
	if entry.itemSteps then
		entry.steps = { A = entry.itemSteps } -- étapes = objets
	end
	entry.steps.H = entry.steps.H or entry.steps.A -- même chaîne pour les deux factions
end

local CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:0|t"
local GREEN, YELLOW, GREY = "|cff40ff40", "|cffffd200", "|cff999999"
local DUNGEON_COLOR, RAID_COLOR = "|cff70c0ff", "|cffff9040"

local function Side()
	return UnitFactionGroup("player") == "Horde" and "H" or "A"
end

local function QuestDone(id)
	return id and id > 0 and C_QuestLog.IsQuestFlaggedCompleted(id) or false
end

local function OnQuest(id)
	return id and C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(id) or false
end

local function Owned(item)
	return item and item > 0 and C_Item and C_Item.GetItemCount and C_Item.GetItemCount(item, true) > 0 or false
end

-- Achats (2.24.0) : monte apprise (sorts de Forever : Apprentice Riding = monture normale 60 %,
-- Journeyman Riding = rapide 100 %) et nombre de groupes de talents (2 = double spécialisation
-- achetée ; GetNumSpecGroups, celui de l'interface des talents de Forever).
local RIDING_NORMAL, RIDING_FAST = 33388, 33391

local function Knows(spell)
	if C_SpellBook and C_SpellBook.IsSpellKnown then
		return C_SpellBook.IsSpellKnown(spell, Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0) or false
	end
	return IsPlayerSpell and IsPlayerSpell(spell) or false
end

local function SpecGroups()
	local get = GetNumSpecGroups or (C_SpecializationInfo and C_SpecializationInfo.GetNumSpecGroups)
	if not get then
		return nil
	end
	local ok, count = pcall(get)
	return ok and tonumber(count) or nil
end

function ns.ReadDiscovery()
	local data = {}
	if not (C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted) then
		return data
	end
	local side = Side()
	data.f = side
	local books = {}
	for i, book in ipairs(BOOKS) do
		local quest, item, bookSide = book[1], book[2], book[3]
		if bookSide ~= "B" and bookSide ~= side then
			books[i] = "-"
		elseif QuestDone(quest) then
			books[i] = "1"
		elseif Owned(item) then
			books[i] = "2"
		else
			books[i] = "0"
		end
	end
	data.b = table.concat(books)
	local goals = 0
	for _, goal in ipairs(LIBRARY_GOALS) do
		if QuestDone(goal[1]) then
			goals = goals + 1
		end
	end
	data.g = goals
	local steps, done = SLEEPING_BAG.steps[side], 0
	for _, step in ipairs(steps) do
		local ok
		if step.started then
			ok = QuestDone(step.started) or OnQuest(step.started)
		else
			ok = QuestDone(step[1])
		end
		if not ok then
			break
		end
		done = done + 1
	end
	data.s = done
	data.o = (Owned(SLEEPING_BAG.item) or done >= #steps) and 1 or 0
	local access = {}
	for n, entry in ipairs(ACCESS) do
		local chain = entry.steps[side]
		local states, started = {}, false
		local items = entry.itemSteps
		local obtained = Owned(entry.item) or (not items and QuestDone(chain[#chain]))
		for i, step in ipairs(chain) do
			if obtained or (items and Owned(step)) or (not items and QuestDone(step)) then
				states[i] = "1"
				started = true
			elseif not items and OnQuest(step) then
				states[i] = "2"
				started = true
			else
				states[i] = "0"
			end
		end
		data["a" .. n] = table.concat(states)
		access[n] = obtained and "1" or started and "2" or "0"
	end
	data.a = table.concat(access)
	data.v = ACCESS_LAYOUT
	local groups = SpecGroups()
	if groups and groups > 0 then
		data.p = groups >= 2 and 1 or 0
	end
	data.r = Knows(RIDING_FAST) and 2 or Knows(RIDING_NORMAL) and 1 or 0
	return data
end

-- Comptes d'une chaîne d'états : faits (« 1 »), en cours / à rendre (« 2 »), total (hors « - »).
local function Count(text)
	local done, pending, total = 0, 0, 0
	for c in tostring(text or ""):gmatch(".") do
		if c ~= "-" then
			total = total + 1
			if c == "1" then
				done = done + 1
			elseif c == "2" then
				pending = pending + 1
			end
		end
	end
	return done, pending, total
end

local function Ratio(done, total)
	if total == 0 then
		return ""
	end
	return (done == total and GREEN or "") .. done .. "/" .. total .. (done == total and "|r" or "")
end

-- Accès relevés avec la disposition actuelle de ACCESS (K.v), sinon nil : pas relus.
function ns.DiscoveryHasAccess(K)
	return K and K.a and tonumber(K.v) == ACCESS_LAYOUT or false
end

-- Cellules et valeurs de tri des colonnes Livres, Sac, Accès et des Achats (K = section du
-- personnage, ou nil).
ns.DiscoveryCells = {
	books = function(K)
		if not (K and K.b) then
			return "", nil
		end
		local done, pending, total = Count(K.b)
		return Ratio(done, total) .. (pending > 0 and (" " .. YELLOW .. "+" .. pending .. "|r") or ""), done
	end,
	bag = function(K)
		if not (K and K.s) then
			return "", nil
		end
		if tonumber(K.o) == 1 then
			return CHECK, #SLEEPING_BAG.steps.A + 1
		end
		local done = tonumber(K.s) or 0
		return (done > 0 and "" or GREY) .. done .. "/" .. #SLEEPING_BAG.steps.A .. (done > 0 and "" or "|r"), done
	end,
	access = function(K)
		if not ns.DiscoveryHasAccess(K) then
			return "", nil
		end
		-- Accès facultatifs hors du compte.
		local kept = {}
		for n, entry in ipairs(ACCESS) do
			if not entry.optional then
				kept[#kept + 1] = tostring(K.a):sub(n, n)
			end
		end
		local done, pending, total = Count(table.concat(kept))
		return Ratio(done, total) .. (pending > 0 and (" " .. YELLOW .. "+" .. pending .. "|r") or ""), done
	end,
	-- Achats (2.24.0) : double spécialisation (coche ou « Non » en gris), monte (« Non » en gris,
	-- « Normale », « Rapide » en vert).
	dualSpec = function(K)
		local bought = tonumber(K and K.p)
		if not bought then
			return "", nil
		end
		return bought == 1 and CHECK or (GREY .. L["Non"] .. "|r"), bought
	end,
	riding = function(K)
		local riding = tonumber(K and K.r)
		if not riding then
			return "", nil
		end
		if riding >= 2 then
			return GREEN .. L["Rapide"] .. "|r", 2
		end
		return riding == 1 and L["Normale"] or (GREY .. L["Non"] .. "|r"), riding
	end,
}

-- Nom d'un accès : instance (GetRealZoneText), objet donné entre parenthèses (clé...), sinon le
-- nom anglais de repli.
local function AccessName(entry)
	local name = GetRealZoneText and GetRealZoneText(entry.instance)
	if not name or name == "" then
		name = entry.name
	end
	local item = entry.item and C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(entry.item)
	return item and (name .. " " .. GREY .. "(" .. item .. ")|r") or name
end

local function Chain(K, n)
	return ACCESS[n].steps[K and K.f == "H" and "H" or "A"]
end

-- Libellé d'un accès : « Donjon (41) : nom (objet) », en bleu pour un donjon, en orange pour un
-- raid ; niveau demandé par la première quête de la chaîne (faction du personnage) ; « facultatif »
-- en gris pour un accès facultatif.
local function AccessLabel(K, n)
	local entry = ACCESS[n]
	local level = type(entry.level) == "table" and entry.level[K and K.f == "H" and "H" or "A"] or entry.level
	return (entry.raid and RAID_COLOR or DUNGEON_COLOR)
		.. (entry.raid and L["Raid (%d) : %s"] or L["Donjon (%d) : %s"]):format(level or 0, AccessName(entry)) .. "|r"
		.. (entry.optional and (" " .. GREY .. "- " .. L["facultatif"] .. "|r") or "")
end

local function QuestName(id)
	return (ns.QuestTitle and ns.QuestTitle(id)) or L["Quête n° %s"]:format(id)
end

-- Nom d'une étape : objet (accès facultatif) ou quête.
local function StepName(n, step)
	if ACCESS[n].itemSteps then
		return C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(step) or L["Objet n° %s"]:format(step)
	end
	return QuestName(step)
end

-- Où trouver un accès facultatif (infobulle de sa ligne).
local OPTIONAL_HINTS = {
	[275989] = function()
		return L["Grimoire noir : sur la table de l'archimage Arugal (Donjon d'Ombrecroc). À utiliser au foyer "
			.. "tellurique de la forêt des Pins-Argentés (63.4, 64.3) : il devient le Tome de Dalaran, qui fait "
			.. "venir un boss facultatif dans la Cité de Dalaran."]
	end,
	[7146] = function()
		return L["Dans le coffre de l'Arcaniste Doan (Monastère écarlate, Bibliothèque) ; ouvre l'Armurerie et "
			.. "la Cathédrale."]
	end,
}

-- Infobulles des colonnes, pour un personnage : première ligne = titre.
ns.DiscoveryTips = {
	books = function(K)
		local lines = { L["Livres de bibliothèque"] }
		if not (K and K.b) then
			return lines
		end
		local done, pending, total = Count(K.b)
		lines[#lines + 1] = L["Rendus : %d / %d"]:format(done, total)
		if pending > 0 then
			lines[#lines + 1] = YELLOW .. L["%d trouvé(s), à rendre au bibliothécaire"]:format(pending) .. "|r"
		end
		local goals = tonumber(K.g) or 0
		local nextGoal = LIBRARY_GOALS[goals + 1]
		lines[#lines + 1] = GREY .. (nextGoal and L["Prochaine récompense de la bibliothèque : %d livres"]:format(nextGoal[2])
			or L["Toutes les récompenses de la bibliothèque sont obtenues."]) .. "|r"
		return lines
	end,
	bag = function(K)
		local lines = { L["Sac de couchage douillet"] }
		if not (K and K.s) then
			return lines
		end
		if tonumber(K.o) == 1 then
			lines[#lines + 1] = GREEN .. L["Obtenu"] .. "|r"
		else
			lines[#lines + 1] = L["Étape %d / %d de la chaîne cachée (niveau %d)"]:format(tonumber(K.s) or 0,
				#SLEEPING_BAG.steps.A, SLEEPING_BAG.level)
		end
		return lines
	end,
	access = function(K)
		local lines = { L["Accès aux donjons et raids"] }
		if not ns.DiscoveryHasAccess(K) then
			return lines
		end
		for n in ipairs(ACCESS) do
			lines[#lines + 1] = AccessLabel(K, n) .. "  " .. ns.DiscoveryAccessCell(K, n)
		end
		return lines
	end,
	dualSpec = function(K)
		local lines = { L["Double spécialisation"] }
		local bought = tonumber(K and K.p)
		if bought == 1 then
			lines[#lines + 1] = GREEN .. L["Achetée"] .. "|r"
		elseif bought == 0 then
			lines[#lines + 1] = L["Pas achetée"]
			lines[#lines + 1] = GREY .. L["Chez l'entraîneur de classe, à partir du niveau 40."] .. "|r"
		end
		return lines
	end,
	riding = function(K)
		local lines = { L["Monte"] }
		local riding = tonumber(K and K.r)
		if riding and riding >= 2 then
			lines[#lines + 1] = GREEN .. L["Monture rapide (100 %)"] .. "|r"
		elseif riding == 1 then
			lines[#lines + 1] = L["Monture normale (60 %)"]
			lines[#lines + 1] = GREY .. L["Monture rapide : à partir du niveau 60, chez l'instructeur de monte."] .. "|r"
		elseif riding == 0 then
			lines[#lines + 1] = L["Pas achetée"]
			lines[#lines + 1] = GREY .. L["Monture normale à partir du niveau 40, rapide à partir du niveau 60, "
				.. "chez l'instructeur de monte."] .. "|r"
		end
		return lines
	end,
}

-- Lignes dépliées sous un personnage : une par accès. ns.DiscoveryAccessCount = nombre d'accès.
ns.DiscoveryAccessCount = #ACCESS

local function Obtained(K, n)
	return ns.DiscoveryHasAccess(K) and tostring(K.a):sub(n, n) == "1"
end

-- Compteur d'un accès (colonne Accès d'une ligne dépliée) : coche si obtenu, sinon étapes faites.
function ns.DiscoveryAccessCell(K, n)
	if not ns.DiscoveryHasAccess(K) then
		return ""
	end
	if Obtained(K, n) then
		return CHECK
	end
	local done = Count(K and K["a" .. n])
	return (done > 0 and YELLOW or GREY) .. done .. "/" .. #Chain(K, n) .. "|r"
end

-- Texte de la ligne d'un accès : libellé, puis la prochaine étape (jaune si dans le journal).
function ns.DiscoveryAccessRow(K, n)
	local text = AccessLabel(K, n)
	if Obtained(K, n) then
		return text
	end
	local states = ns.DiscoveryHasAccess(K) and tostring(K["a" .. n] or "") or ""
	for i, step in ipairs(Chain(K, n)) do
		if states:sub(i, i) ~= "1" then
			return text .. "  " .. (states:sub(i, i) == "2" and YELLOW or GREY) .. StepName(n, step) .. "|r"
		end
	end
	return text
end

-- Infobulle de la ligne d'un accès : toutes les étapes, faites, en cours ou à faire.
function ns.DiscoveryAccessTooltip(K, n)
	local lines = { AccessLabel(K, n) }
	local states = ns.DiscoveryHasAccess(K) and tostring(K["a" .. n] or "") or ""
	for i, step in ipairs(Chain(K, n)) do
		local state = states:sub(i, i)
		local mark = state == "1" and CHECK or state == "2" and (YELLOW .. L["en cours"] .. "|r") or (GREY .. L["à faire"] .. "|r")
		lines[#lines + 1] = i .. ". " .. StepName(n, step) .. "  " .. mark
	end
	local entry = ACCESS[n]
	if entry.optional then
		local hint = OPTIONAL_HINTS[entry.item]
		if hint then
			lines[#lines + 1] = GREY .. hint() .. "|r"
		end
		lines[#lines + 1] = GREY .. L["Facultatif : pas compté dans la colonne Accès."] .. "|r"
	end
	return lines
end
