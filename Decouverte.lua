-- Polypode Suivi: Decouverte — WoW Forever : livres de bibliothèque, sac de couchage, accès aux donjons et raids

local _, ns = ...
local L = ns.L

-- DÉCOUVERTE (WoW Forever, section K, 2.23.0) : avancement de chaque personnage dans quelques
-- quêtes propres à Forever, relevé sur place et synchronisé comme les autres sections.
--   b = un caractère par livre de BOOKS : 1 rendu, 2 dans les sacs ou la banque (à rendre), 0 à
--       trouver, « - » pas pour cette faction ;
--   g = paliers de la bibliothèque déjà rendus (LIBRARY_GOALS) ;
--   s = étapes faites de la chaîne du sac de couchage (SLEEPING_BAG), o = 1 si le sac est obtenu ;
--   d / r = un caractère par accès de DUNGEONS / RAIDS : 1 fait (quête rendue ou clé possédée),
--       2 en cours (quête dans le journal), 0 pas commencé.
-- Seuls des identifiants du jeu (quêtes, objets, instances) sont repris ; ils ont été relevés dans
-- le panneau « Découverte » de NaowhForever, qui donne aussi le chemin de chaque étape.
-- ns.ReadDiscovery() (lecteur de la section K), ns.DiscoveryCells (cellules des colonnes),
-- ns.DiscoveryTooltipLines(K) (infobulle d'un personnage). Rien sur Retail.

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

-- Accès : { instance (nom par GetRealZoneText), objet donné (clé, amulette...) ou nil, quête qui
-- le donne (nombre, ou par faction), nom de repli }.
local DUNGEONS = {
	{ instance = 349, item = 17191, quest = 7046, name = "Maraudon" },
	{ instance = 230, item = 11000, quest = 3802, name = "Blackrock Depths" },
	{ instance = 289, item = 13704, quest = { A = 5505, H = 5511 }, name = "Scholomance" },
	{ instance = 229, item = 12344, quest = 4743, name = "Upper Blackrock Spire" },
}
local RAIDS = {
	{ instance = 409, quest = 7848, name = "Molten Core" },
	{ instance = 249, item = 16309, quest = { A = 6502, H = 6602 }, name = "Onyxia's Lair" },
}

local CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:0|t"
local GREEN, YELLOW, GREY = "|cff40ff40", "|cffffd200", "|cff999999"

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

local function AccessState(entry, side)
	local quest = type(entry.quest) == "table" and entry.quest[side] or entry.quest
	if QuestDone(quest) or Owned(entry.item) then
		return "1"
	end
	return OnQuest(quest) and "2" or "0"
end

function ns.ReadDiscovery()
	local data = {}
	if not (C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted) then
		return data
	end
	local side = Side()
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
	local dungeons, raids = {}, {}
	for i, entry in ipairs(DUNGEONS) do
		dungeons[i] = AccessState(entry, side)
	end
	for i, entry in ipairs(RAIDS) do
		raids[i] = AccessState(entry, side)
	end
	data.d, data.r = table.concat(dungeons), table.concat(raids)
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

-- Cellules et valeurs de tri des quatre colonnes (K = section du personnage, ou nil).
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
	dungeons = function(K)
		if not (K and K.d) then
			return "", nil
		end
		local done, _, total = Count(K.d)
		return Ratio(done, total), done
	end,
	raids = function(K)
		if not (K and K.r) then
			return "", nil
		end
		local done, _, total = Count(K.r)
		return Ratio(done, total), done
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

local function AccessLines(lines, title, entries, states)
	lines[#lines + 1] = "  " .. title
	for i, entry in ipairs(entries) do
		local state = states:sub(i, i)
		local mark = state == "1" and CHECK or state == "2" and (YELLOW .. L["en cours"] .. "|r") or (GREY .. "-|r")
		lines[#lines + 1] = "    " .. AccessName(entry) .. "  " .. mark
	end
end

-- Lignes de l'infobulle d'un personnage (sous l'Héritage).
function ns.DiscoveryTooltipLines(K)
	local lines = {}
	if not (K and K.b) then
		return lines
	end
	lines[#lines + 1] = " "
	lines[#lines + 1] = YELLOW .. L["Découverte"] .. "|r"
	local done, pending, total = Count(K.b)
	lines[#lines + 1] = "  " .. L["Livres de bibliothèque : %d/%d"]:format(done, total)
		.. (pending > 0 and (" " .. YELLOW .. L["(%d à rendre)"]:format(pending) .. "|r") or "")
	local goals = tonumber(K.g) or 0
	local nextGoal = LIBRARY_GOALS[goals + 1]
	if nextGoal then
		lines[#lines + 1] = "    " .. GREY .. L["Prochaine récompense de la bibliothèque : %d livres"]:format(nextGoal[2]) .. "|r"
	else
		lines[#lines + 1] = "    " .. GREY .. L["Toutes les récompenses de la bibliothèque sont obtenues."] .. "|r"
	end
	if tonumber(K.o) == 1 then
		lines[#lines + 1] = "  " .. L["Sac de couchage douillet : obtenu"] .. " " .. CHECK
	else
		lines[#lines + 1] = "  " .. L["Sac de couchage douillet : étape %d/%d (niveau %d)"]:format(tonumber(K.s) or 0,
			#SLEEPING_BAG.steps.A, SLEEPING_BAG.level)
	end
	if K.d then
		AccessLines(lines, L["Accès aux donjons :"], DUNGEONS, tostring(K.d))
	end
	if K.r then
		AccessLines(lines, L["Accès aux raids :"], RAIDS, tostring(K.r))
	end
	return lines
end
