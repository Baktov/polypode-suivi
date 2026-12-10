-- Polypode Suivi: Grid — fenêtre « Grille » : personnages par compte (onglet Comptes) et par race / classe (onglet Matrice)

local _, ns = ...
local P = Polypode
local Font = P.Font or function(name) return name end -- police du thème Polypode (Polypode 2.36)
local L = ns.L

-- FENÊTRE « GRILLE » (bouton « Grille » de la fenêtre Suivi, ns.ToggleGrid) :
--   Comptes — une colonne par compte WoW ayant un personnage affiché (nom donné dans Polypode,
--     P.GetCharacterAccount ; ordre et nombre réglés dans les options), trois blocs repliables :
--     Solo (chaque compte liste ses personnages hors équipe du plus haut au plus bas niveau ;
--     niveau 10 ou moins masqué sauf « Bas niveaux »), Multi 2/3 et Multi 4/5/+ (une ligne par
--     équipe de Polypode, 2 membres et plus, chaque personnage dans la plus grande). Case : icônes
--     des métiers (option), nom, niveau (ou ilvl doré au niveau maximum) à droite.
--   Matrice — races en lignes groupées par faction, classes en colonnes groupées par armure
--     (icônes ; RACES sur Retail, FOREVER_RACES sur WoW Forever ; combinaisons impossibles
--     barrées), une ligne par case (personnage le plus haut et « +n »), seulement les races jouées
--     sauf « Toutes les races » ; en bas, une section repliable de lignes libres (libellé et
--     texte par classe) qu'on ajoute, renomme et supprime.
-- Deux onglets : case teintée de la couleur de la classe ; niveau maximum du jeu = cadre doré, et
-- en style « épique » (option, défaut) dragon d'élite devant le nom et lueur dorée. Données : section G de Suivi (classe, race,
-- niveau, ilvl, métiers), repli sur le roster de Polypode (classe, niveau).
-- RÉGLAGES (PolypodeSuiviGrid, fichier de compte, communs à tous les personnages) : count =
-- nombre de colonnes de comptes (nil = automatique), columns[i] = compte de la colonne i (vide =
-- automatique), professions = colonnes de métiers, maxStyle = mise en avant du niveau maximum
-- ("sober", nil = épique), rows = lignes libres { label, cells =
-- { [classe] = texte } }, version = heure serveur de la dernière modification. Synchronisés entre
-- clients connectés (le plus récent l'emporte) : SUIVIGRID:token:version:flag:k=v,... (flag N =
-- premier fragment, qui remplace tout ; + = suite), envoyé à chaque rencontre et 1 s après un
-- changement.

local IS_RETAIL = (tonumber((select(4, GetBuildInfo()))) or 0) >= 100000
local MAX_ACCOUNTS = 10
local SEND_DELAY = 1
local MIN_WIDTH, MIN_HEIGHT = 700, 300
local DEFAULT_WIDTH, DEFAULT_HEIGHT = 1200, 700
local LINE_HEIGHT, CELL_PAD, GAP = 13, 4, 1
local TEAM_WIDTH = 140 -- colonne des noms d'équipes (Comptes)
local ACCOUNT_WIDTH = 130 -- colonnes de comptes (Comptes : largeur fixe, métiers, nom, niveau)
local LOW_LEVEL = 10 -- personnages seuls de ce niveau ou moins : masqués sauf « Bas niveaux »
local RACE_WIDTH = 150 -- colonne des races (Matrice : icône et nom)
local CLASS_WIDTH = 76 -- colonnes de classes (Matrice : largeur fixe, un nom et « +n »)
local MIN_FLEX = 70 -- largeur minimale d'une colonne de compte
local OTHER_ACCOUNT = "\1autres" -- colonne des personnages sans compte affiché

-- Couleurs de fond des cases.
local BG_EMPTY = { 0.05, 0.05, 0.05, 0.9 }
local BG_FILLED = { 0.14, 0.14, 0.14, 0.95 }
local BG_FREE_LABEL = { 0.25, 0.25, 0.25, 1 }
local BG_ADD = { 0.1, 0.25, 0.4, 1 }
local FACTION_BG = { A = { 0.2, 0.4, 0.7, 1 }, N = { 0.05, 0.45, 0.2, 1 }, H = { 0.6, 0.08, 0.08, 1 } }
-- Matrice : ce qui existe ressort, le reste s'efface (impossible presque invisible, vide possible
-- gris foncé, personnage teinté de la couleur de sa classe, niveau maximum = cadre doré).
local BG_M_IMPOSSIBLE = { 0, 0, 0, 0.3 }
local BG_M_EMPTY = { 0.1, 0.1, 0.1, 0.9 }
local BG_M_HEADER = { 0.16, 0.16, 0.16, 1 }
local BG_M_LABEL = { 0.12, 0.12, 0.12, 1 }
local BG_M_GROUP = { 0.07, 0.07, 0.07, 1 }
-- Niveau maximum : cadre et lueur dorés, dragon d'élite devant le nom (style épique).
local MAX_GOLD = { 1, 0.82, 0 }
local ELITE_ICON = "|A:nameplates-icon-elite-gold:12:12|a"
-- Types d'armure (clés de ARMOR_BG et de CLASSES) affichés dans la langue choisie.
local ARMOR_LABELS = { Plaque = L["Plaque"], Maille = L["Maille"], Tissu = L["Tissu"], Cuir = L["Cuir"] }
local ARMOR_BG = {
	Plaque = { 0.75, 0.1, 0.1, 1 }, Maille = { 0.25, 0.45, 0.15, 1 },
	Tissu = { 0.2, 0.55, 0.9, 1 }, Cuir = { 0.5, 0.27, 0.05, 1 },
}

-- Classes, dans l'ordre des colonnes : fichier, armure, nom de repli.
local CLASSES = {
	{ "WARRIOR", "Plaque", "Guerrier" }, { "HUNTER", "Maille", "Chasseur" }, { "MAGE", "Tissu", "Mage" },
	{ "ROGUE", "Cuir", "Voleur" }, { "PRIEST", "Tissu", "Prêtre" }, { "WARLOCK", "Tissu", "Démoniste" },
	{ "PALADIN", "Plaque", "Paladin" }, { "DRUID", "Cuir", "Druide" }, { "SHAMAN", "Maille", "Chaman" },
	{ "MONK", "Cuir", "Moine" }, { "DEMONHUNTER", "Cuir", "Chasseur de démons" },
	{ "DEATHKNIGHT", "Plaque", "Chevalier de la mort" }, { "EVOKER", "Maille", "Évocateur" },
}

-- Races (fichier de UnitRace), dans l'ordre des lignes : fichier, nom de repli, faction (A / N / H),
-- classes jouables dans l'ordre de CLASSES (x = possible, - = impossible ; Midnight 12.0). À
-- mettre à jour quand une combinaison s'ouvre ; une case où se trouve un personnage est toujours
-- affichée possible, et une race inconnue ajoute sa ligne.
local RACES = {
	{ "Human", "Humain", "A", "xxxxxxx--x-x-" },
	{ "KulTiran", "Kultirassien", "A", "xxxxxx-xxx-x-" },
	{ "Dwarf", "Nain", "A", "xxxxxxx-xx-x-" },
	{ "DarkIronDwarf", "Nain sombrefer", "A", "xxxxxxx-xx-x-" },
	{ "NightElf", "Elfe de la nuit", "A", "xxxxxx-x-xxx-" },
	{ "VoidElf", "Elfe du Vide", "A", "xxxxxx---xxx-" },
	{ "Gnome", "Gnome", "A", "xxxxxx---x-x-" },
	{ "Mechagnome", "Mécagnome", "A", "xxxxxx---x-x-" },
	{ "Draenei", "Draeneï", "A", "xxxxxxx-xx-x-" },
	{ "LightforgedDraenei", "Draeneï sancteforge", "A", "xxxxxxx--x-x-" },
	{ "Worgen", "Worgen", "A", "xxxxxx-x-x-x-" },
	{ "Pandaren", "Pandaren", "N", "xxxxxx--xx-x-" },
	{ "Dracthyr", "Dracthyr", "N", "xxxxxx------x" },
	{ "EarthenDwarf", "Terrestre", "N", "xxxxxxx-xx---" },
	{ "Harronir", "Haranir", "N", "xxxxxx-xxx---" },
	{ "Orc", "Orc", "H", "xxxxxx--xx-x-" },
	{ "MagharOrc", "Orc mag'har", "H", "xxxxxx--xx-x-" },
	{ "Scourge", "Mort-vivant", "H", "xxxxxx---x-x-" },
	{ "Tauren", "Tauren", "H", "xxxxxxxxxx-x-" },
	{ "HighmountainTauren", "Tauren de Haut-Roc", "H", "xxxxxx-xxx-x-" },
	{ "Troll", "Troll", "H", "xxxxxx-xxx-x-" },
	{ "ZandalariTroll", "Troll zandalari", "H", "xxxxxxxxxx-x-" },
	{ "BloodElf", "Elfe de sang", "H", "xxxxxxx--xxx-" },
	{ "Nightborne", "Sacrenuit", "H", "xxxxxx---x-x-" },
	{ "Goblin", "Gobelin", "H", "xxxxxx--xx-x-" },
	{ "Vulpera", "Vulpérin", "H", "xxxxxx--xx-x-" },
}

-- Noms affichés des races (langue choisie) ; le nom de RACES reste celui de la comparaison avec le
-- nom relevé en jeu (RaceKey). Éolides de WoW Forever : noms du client de Blizzard (italien et
-- portugais : noms anglais, pas de traduction connue).
local RACE_LABELS = {
	Human = L["Humain"], KulTiran = L["Kultirassien"], Dwarf = L["Nain"], DarkIronDwarf = L["Nain sombrefer"],
	NightElf = L["Elfe de la nuit"], VoidElf = L["Elfe du Vide"], Gnome = L["Gnome"], Mechagnome = L["Mécagnome"],
	Draenei = L["Draeneï"], LightforgedDraenei = L["Draeneï sancteforge"], Worgen = L["Worgen"], Pandaren = L["Pandaren"],
	Dracthyr = L["Dracthyr"], EarthenDwarf = L["Terrestre"], Harronir = L["Haranir"], Orc = L["Orc"], MagharOrc = L["Orc mag'har"],
	Scourge = L["Mort-vivant"], Tauren = L["Tauren"], HighmountainTauren = L["Tauren de Haut-Roc"], Troll = L["Troll"],
	ZandalariTroll = L["Troll zandalari"], BloodElf = L["Elfe de sang"], Nightborne = L["Sacrenuit"], Goblin = L["Gobelin"],
	Vulpera = L["Vulpérin"],
	["?eolide-ordre"] = L["Éolide de l'Ordre suprême"], ["?eolide-sculpte"] = L["Éolide des Sculpte-vents"],
}

-- WoW Forever (contenu Vanilla) : neuf classes, dix races ; combinaisons dans l'ordre de
-- FOREVER_CLASSES (tableaux de l'utilisateur). Les deux races Éolides n'ont pas de fichier connu
-- (absent du code de Blizzard) : reconnues par leur nom traduit (RaceKey), d'où la clé « ? ».
local FOREVER_CLASSES = { "WARRIOR", "HUNTER", "MAGE", "ROGUE", "PRIEST", "WARLOCK", "PALADIN", "DRUID", "SHAMAN" }
local FOREVER_RACES = {
	{ "Human", "Humain", "A", "xxxxxxx--" },
	{ "Dwarf", "Nain", "A", "xx-xx-x-x" },
	{ "NightElf", "Elfe de la nuit", "A", "xx-xx--x-" },
	{ "Gnome", "Gnome", "A", "x-xxxx---" },
	{ "?eolide-ordre", "Éolide de l'Ordre suprême", "A", "xxxx---x-" },
	{ "Orc", "Orc", "H", "xxxx-x--x" },
	{ "Tauren", "Tauren", "H", "xx-----xx" },
	{ "Troll", "Troll", "H", "xxxxxx--x" },
	{ "Scourge", "Mort-vivant", "H", "x-xxxxx--" },
	{ "?eolide-sculpte", "Éolide des Sculpte-vents", "H", "xx-x---xx" },
}

-- Noms des Éolides dans les autres langues du client (formes féminines comprises), pour les
-- reconnaître quel que soit le client.
local FOREVER_RACE_NAMES = {
	["?eolide-ordre"] = { "High Order Skyborne", "Skyborne High Order", "Himmelsgeborener des Hohen Ordens",
		"Himmelsgeborene des Hohen Ordens", "Cielonato de la Orden Eminente", "Cielonata de la Orden Eminente" },
	["?eolide-sculpte"] = { "Éolide sculpte-vents", "Windshaper Skyborne", "Skyborne Windshaper",
		"Himmelsgeborener der Windformer", "Himmelsgeborene der Windformer", "Himmelsgeborene Windformer",
		"Cielonato Formavientos", "Cielonata Formavientos" },
}

-- Classes et races de la matrice selon le jeu.
local MATRIX_CLASSES, MATRIX_RACES = CLASSES, RACES
if not IS_RETAIL then
	MATRIX_CLASSES = {}
	for _, file in ipairs(FOREVER_CLASSES) do
		for _, class in ipairs(CLASSES) do
			if class[1] == file then
				MATRIX_CLASSES[#MATRIX_CLASSES + 1] = class
			end
		end
	end
	MATRIX_RACES = FOREVER_RACES
end

-- Colonnes de la matrice : classes groupées par armure (ARMOR_ORDER), dans l'ordre de
-- MATRIX_CLASSES dans un groupe ; index = position dans MATRIX_CLASSES (chaînes « x/- » des races).
local ARMOR_ORDER = { "Tissu", "Cuir", "Maille", "Plaque" }
local ARMOR_ICONS = {
	Tissu = "Interface\\Icons\\INV_Chest_Cloth_03", Cuir = "Interface\\Icons\\INV_Chest_Leather_01",
	Maille = "Interface\\Icons\\INV_Chest_Chain_05", Plaque = "Interface\\Icons\\INV_Chest_Plate03",
}
local MATRIX_COLUMNS = {}
for _, armor in ipairs(ARMOR_ORDER) do
	for index, class in ipairs(MATRIX_CLASSES) do
		if class[2] == armor then
			MATRIX_COLUMNS[#MATRIX_COLUMNS + 1] = { class = class, index = index }
		end
	end
end

-- Formes féminines des races (client français) : les noms du jeu (C_CreatureInfo.GetRaceInfo) sont
-- au masculin, et Polypode Data n'enregistrait que le nom traduit avant sa version 2.4.0 (rf).
local FEMININE_RACES = {
	["Humaine"] = "Human", ["Kultirassienne"] = "KulTiran", ["Naine"] = "Dwarf",
	["Naine sombrefer"] = "DarkIronDwarf", ["Pandarène"] = "Pandaren", ["Orque"] = "Orc",
	["Orque mag'har"] = "MagharOrc", ["Morte-vivante"] = "Scourge", ["Mort-vivante"] = "Scourge",
	["Taurène"] = "Tauren", ["Taurène de Haut-Roc"] = "HighmountainTauren", ["Trollesse"] = "Troll",
	["Trollesse zandalari"] = "ZandalariTroll", ["Gobeline"] = "Goblin", ["Vulpérine"] = "Vulpera",
}

-- Icônes en ligne (|A atlas|a), ou nil si l'atlas manque dans ce client.
local function AtlasMarkup(atlas, size)
	if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) then
		return ("|A:%s:%d:%d|a"):format(atlas, size, size)
	end
end

local function ClassIcon(classFile)
	return classFile and AtlasMarkup("classicon-" .. classFile:lower(), 16)
end

-- Icône de race (écran de création de personnage) : nom d'atlas tiré du fichier de race.
local RACE_ATLAS_NAMES = {
	Scourge = "undead", HighmountainTauren = "highmountain", LightforgedDraenei = "lightforged",
	ZandalariTroll = "zandalari", Harronir = "haranir", EarthenDwarf = "earthen",
}
local function RaceIcon(raceFile)
	if not raceFile or raceFile:find("^%?") then
		return nil
	end
	local name = RACE_ATLAS_NAMES[raceFile] or raceFile:lower()
	return AtlasMarkup("raceicon128-" .. name .. "-male", 16) or AtlasMarkup("raceicon-" .. name .. "-male", 16)
end

-- Nom de race comparable : minuscules, sans espaces, tirets ni apostrophes.
local function NormalizeRaceName(name)
	return (name:gsub("’", "'"):lower():gsub("[%s%-']", ""))
end

local frame, scroll, canvas, editor
local cells = {} -- cases réutilisées
local sendPending, receivingVersion

-- RÉGLAGES -------------------------------------------------------------------------------

local function Grid()
	PolypodeSuiviGrid = PolypodeSuiviGrid or {}
	local grid = PolypodeSuiviGrid
	grid.columns = grid.columns or {}
	grid.rows = grid.rows or {}
	if grid.professions == nil then
		grid.professions = true
	end
	return grid
end

-- Mise en avant du niveau maximum : "epic" (cadre, dragon, lueur ; défaut) ou "sober" (cadre seul).
local function MaxStyle()
	return Grid().maxStyle == "sober" and "sober" or "epic"
end

local function WindowSettings()
	return PolypodeSuiviDB or {}
end

local function AccountLabels()
	return P.GetAccountLabels and P.GetAccountLabels() or {}
end

-- Nombre de colonnes de comptes : réglé, sinon tous les comptes connus (10 au plus).
local function AccountCount()
	local count = Grid().count
	if count then
		return math.max(1, math.min(MAX_ACCOUNTS, count))
	end
	return math.max(1, math.min(MAX_ACCOUNTS, #AccountLabels()))
end

-- Comptes des colonnes, dans l'ordre : ceux choisis, les colonnes « automatique » prenant les
-- comptes restants par ordre alphabétique.
local function AccountColumns()
	local labels, chosen = AccountLabels(), Grid().columns
	local count = AccountCount()
	local result, used = {}, {}
	for i = 1, count do
		local label = chosen[i]
		if label and label ~= "" and not used[label] then
			result[i], used[label] = label, true
		end
	end
	local nextLabel = 1
	for i = 1, count do
		if not result[i] then
			while labels[nextLabel] and used[labels[nextLabel]] do
				nextLabel = nextLabel + 1
			end
			if labels[nextLabel] then
				result[i], used[labels[nextLabel]] = labels[nextLabel], true
			end
		end
	end
	local list = {}
	for i = 1, count do
		if result[i] then
			list[#list + 1] = result[i]
		end
	end
	return list
end

-- SYNCHRO DES RÉGLAGES ----------------------------------------------------------------------

local function Escape(text)
	return (tostring(text or ""):gsub("%%", "%%25"):gsub(",", "%%2C"))
end

local function Unescape(text)
	return (tostring(text or ""):gsub("%%2C", ","):gsub("%%25", "%%"))
end

local function GridItems()
	local grid = Grid()
	local items = { "n=" .. (grid.count or ""), "p=" .. (grid.professions and 1 or 0), "s=" .. (grid.maxStyle or "") }
	for i = 1, MAX_ACCOUNTS do
		if grid.columns[i] and grid.columns[i] ~= "" then
			items[#items + 1] = "a" .. i .. "=" .. Escape(grid.columns[i])
		end
	end
	for r, row in ipairs(grid.rows) do
		items[#items + 1] = "r" .. r .. "=" .. Escape(row.label)
		for classFile, text in pairs(row.cells or {}) do
			if text ~= "" then
				items[#items + 1] = "r" .. r .. "." .. classFile .. "=" .. Escape(text)
			end
		end
	end
	return items
end

-- Envoie les réglages (fragmentés) à target, sinon aux clients connectés.
local function SendGrid(target)
	local grid = Grid()
	local token = P.GetTeamToken and P.GetTeamToken()
	if not (grid.version and token and P.WhisperOnline) then
		return -- jamais modifiés : rien à transmettre
	end
	local header = string.format("SUIVIGRID:%s:%d:N:", token, grid.version)
	local budget = (P.MAX_MESSAGE_LENGTH or 255) - #header
	local chunks, current, used = {}, {}, 0
	for _, item in ipairs(GridItems()) do
		local cost = #item + (#current > 0 and 1 or 0)
		if #current > 0 and used + cost > budget then
			chunks[#chunks + 1] = current
			current, used, cost = {}, 0, #item
		end
		current[#current + 1] = item
		used = used + cost
	end
	chunks[#chunks + 1] = current
	for i, chunk in ipairs(chunks) do
		P.WhisperOnline(string.format("SUIVIGRID:%s:%d:%s:%s", token, grid.version, i == 1 and "N" or "+",
			table.concat(chunk, ",")), target)
	end
end

local function FreeRow(index)
	local rows = Grid().rows
	for i = #rows + 1, index do
		rows[i] = { label = "", cells = {} }
	end
	rows[index].cells = rows[index].cells or {}
	return rows[index]
end

local function ApplyItem(k, v)
	local grid = Grid()
	if k == "n" then
		grid.count = tonumber(v)
	elseif k == "p" then
		grid.professions = v == "1"
	elseif k == "s" then
		grid.maxStyle = v == "sober" and v or nil
	elseif k:match("^a%d+$") then
		grid.columns[tonumber(k:sub(2))] = Unescape(v)
	elseif k:match("^r%d+%.") then
		local index, classFile = k:match("^r(%d+)%.(.+)$")
		FreeRow(tonumber(index)).cells[classFile] = Unescape(v)
	elseif k:match("^r%d+$") then
		FreeRow(tonumber(k:sub(2))).label = Unescape(v)
	end
end

local function OnGridMessage(rest)
	local version, flag, data = strsplit(":", rest or "", 3)
	version = tonumber(version)
	if not version then
		return
	end
	local grid = Grid()
	if flag == "N" then
		if version <= (grid.version or 0) then
			receivingVersion = nil
			return
		end
		-- Plus récent : remplace tous les réglages (même table, sauvegardée).
		grid.count, grid.professions, grid.maxStyle, grid.version = nil, true, nil, version
		wipe(grid.columns)
		wipe(grid.rows)
		receivingVersion = version
	elseif flag ~= "+" or version ~= receivingVersion then
		return
	end
	for pair in (data or ""):gmatch("[^,]+") do
		local k, v = pair:match("^([^=]+)=(.*)$")
		if k then
			ApplyItem(k, v)
		end
	end
	if ns.RefreshGrid then
		ns.RefreshGrid()
	end
end

-- Réglage modifié ici : nouvelle version, envoi groupé aux clients connectés, fenêtre à jour.
local function GridChanged()
	local grid = Grid()
	grid.version = math.max(GetServerTime(), (grid.version or 0) + 1)
	if not sendPending then
		sendPending = true
		C_Timer.After(SEND_DELAY, function()
			sendPending = nil
			SendGrid()
		end)
	end
	ns.RefreshGrid()
end

-- PERSONNAGES ------------------------------------------------------------------------------

local function MaxLevel()
	if GetMaxLevelForPlayerExpansion then
		local ok, level = pcall(GetMaxLevelForPlayerExpansion)
		if ok and level then
			return level
		end
	end
	return MAX_PLAYER_LEVEL
end

local function ClassColorCode(classFile)
	local color = classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
	return color and color.colorStr and ("|c" .. color.colorStr) or "|cffffffff"
end

local function ClassName(classFile)
	local names = LOCALIZED_CLASS_NAMES_MALE
	if names and names[classFile] then
		return names[classFile]
	end
	for _, class in ipairs(CLASSES) do
		if class[1] == classFile then
			return class[3]
		end
	end
	return classFile or "?"
end

-- Noms de race traduits (normalisés) → fichier de race : table du jeu (C_CreatureInfo.GetRaceInfo,
-- construite une fois) et correspondances apprises des sections G de Suivi (rn → r : formes
-- féminines comprises). Sert à placer les personnages dont seule la race traduite est connue
-- (Polypode Data).
local gameRaceFiles

local function RaceFilesByName(gSections)
	if not gameRaceFiles then
		gameRaceFiles = {}
		if C_CreatureInfo and C_CreatureInfo.GetRaceInfo then
			for raceID = 1, 150 do
				local ok, info = pcall(C_CreatureInfo.GetRaceInfo, raceID)
				if ok and info and info.raceName and info.clientFileString then
					gameRaceFiles[NormalizeRaceName(info.raceName)] = info.clientFileString
				end
			end
		end
	end
	local byName = {}
	for name, file in pairs(gameRaceFiles) do
		byName[name] = file
	end
	for _, g in pairs(gSections) do
		if g.rn and g.r and g.r ~= "" then
			byName[NormalizeRaceName(g.rn)] = g.r
		end
	end
	return byName
end

-- Section d'un personnage gardée par Polypode Data (P.GetCharacterData, Data 2.1.0), ou {}.
local function DataSection(key, section)
	return P.GetCharacterData and P.GetCharacterData(key, section) or {}
end

-- Nom d'un métier de Polypode Data (« skillLine/niveau/max/icône/nom »), ou nil.
local function DataProfessionName(value)
	local name = value and value:match("([^/]*)$")
	return name and name ~= "" and name or nil
end

-- Personnages du roster : [clé] = { key, name, class, race, raceName, level, ilvl, profs, account,
-- max }. Sources, de la plus sûre à la moins sûre : section G de Suivi, sections I (identité) et T
-- (métiers) de Polypode Data, roster de Polypode (classe, niveau). Niveau : le plus haut connu.
local function CharacterInfos()
	local infos = {}
	local own = P.GetCharKey()
	local received = ns.GetReceived and ns.GetReceived() or {}
	local maxLevel = MaxLevel()
	local roster = P.GetRoster and P.GetRoster() or {}
	local gSections = {}
	for key in pairs(roster) do
		if key == own and ns.ReadGrid then
			gSections[key] = ns.ReadGrid()
		else
			gSections[key] = received[key] and received[key].sections and received[key].sections.G or {}
		end
	end
	local raceFiles = RaceFilesByName(gSections)
	for key, entry in pairs(roster) do
		local g, identity = gSections[key], DataSection(key, "I")
		local level
		local levels = { g.l, identity.l, entry.level } -- trous possibles : pas d'ipairs
		for i = 1, 3 do
			local value = tonumber(levels[i])
			if value and value > 0 and (not level or value > level) then
				level = value
			end
		end
		local profs = {}
		local names = { g.m1, g.m2 }
		if not (g.m1 or g.m2) then
			local trades = DataSection(key, "T")
			names = { DataProfessionName(trades.p1), DataProfessionName(trades.p2) }
		end
		for _, name in pairs(names) do
			if name and name ~= "" then
				profs[#profs + 1] = name
			end
		end
		table.sort(profs)
		local raceName = g.rn or (identity.r ~= "" and identity.r or nil)
		-- Fichier de race : section G, puis Polypode Data (rf, 2.4.0), puis nom traduit (table du jeu,
		-- noms appris, formes féminines françaises).
		local race = (g.r and g.r ~= "") and g.r or (identity.rf and identity.rf ~= "" and identity.rf)
			or (raceName and (raceFiles[NormalizeRaceName(raceName)] or FEMININE_RACES[raceName])) or nil
		local class = (g.c and g.c ~= "") and g.c or (identity.c and identity.c ~= "" and identity.c) or entry.class
		infos[key] = {
			key = key,
			name = P.GetDisplayName and P.GetDisplayName(key) or key:match("^[^-]+"),
			class = class,
			race = race,
			raceName = raceName,
			level = level,
			ilvl = tonumber(g.i) or tonumber(identity.i),
			profs = profs,
			account = P.GetCharacterAccount and P.GetCharacterAccount(key),
			max = level ~= nil and maxLevel ~= nil and level >= maxLevel,
		}
	end
	return infos
end

-- Tri des personnages : niveau maximum d'abord, puis niveau, niveau d'objet (décroissants), nom.
local function SortKeys(keys, infos)
	table.sort(keys, function(a, b)
		local ia, ib = infos[a], infos[b]
		if ia.max ~= ib.max then
			return ia.max
		end
		if (ia.level or 0) ~= (ib.level or 0) then
			return (ia.level or 0) > (ib.level or 0)
		end
		if (ia.ilvl or 0) ~= (ib.ilvl or 0) then
			return (ia.ilvl or 0) > (ib.ilvl or 0)
		end
		return ia.name < ib.name
	end)
	return keys
end

-- Infobulle d'un personnage.
local function CharacterTooltip(info, team)
	GameTooltip:AddLine(ClassColorCode(info.class) .. info.name .. "|r")
	GameTooltip:AddDoubleLine(L["Compte"], info.account or L["non renseigné"], 0.6, 0.6, 0.6, 1, 1, 1)
	if info.max then
		GameTooltip:AddLine(ELITE_ICON .. " " .. L["Niveau maximum atteint (%d)"]:format(info.level),
			MAX_GOLD[1], MAX_GOLD[2], MAX_GOLD[3])
	end
	GameTooltip:AddDoubleLine(L["Niveau"], info.level and tostring(info.level) or "?", 0.6, 0.6, 0.6,
		info.max and MAX_GOLD[1] or 1, info.max and MAX_GOLD[2] or 1, info.max and MAX_GOLD[3] or 1)
	if info.ilvl then
		GameTooltip:AddDoubleLine(L["Niveau d'objet"], tostring(info.ilvl), 0.6, 0.6, 0.6, 1, 1, 1)
	end
	GameTooltip:AddDoubleLine(L["Classe"], ClassName(info.class), 0.6, 0.6, 0.6, 1, 1, 1)
	if info.raceName or info.race then
		GameTooltip:AddDoubleLine(L["Race"], info.raceName or info.race, 0.6, 0.6, 0.6, 1, 1, 1)
	end
	GameTooltip:AddDoubleLine(L["Métiers"], #info.profs > 0 and table.concat(info.profs, ", ") or L["aucun connu"],
		0.6, 0.6, 0.6, 1, 1, 1)
	if team then
		GameTooltip:AddDoubleLine(L["Équipe"], team, 0.6, 0.6, 0.6, 1, 1, 1)
	end
	if not (info.race or info.raceName) then
		GameTooltip:AddLine(L["Race, ilvl et métiers connus après sa prochaine connexion (avec Polypode Suivi à jour, "
			.. "ou Polypode Data)."], 0.6, 0.6, 0.6, true)
	end
end

local function AnyMax(keys, infos)
	for _, key in ipairs(keys) do
		if infos[key].max then
			return true
		end
	end
	return false
end

local function NamesTooltip(keys, infos, team)
	return function()
		for i, key in ipairs(keys) do
			if i > 1 then
				GameTooltip:AddLine(" ")
			end
			CharacterTooltip(infos[key], team)
		end
	end
end

-- CASES COMMUNES AUX DEUX ONGLETS ------------------------------------------------------------

-- Fond sombre teinté de la couleur d'une classe (case occupée).
local function ClassTint(classFile)
	local color = classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
	if not color then
		return { 0.18, 0.18, 0.18, 0.95 }
	end
	return { color.r * 0.3, color.g * 0.3, color.b * 0.3, 0.95 }
end

-- Ligne de sous-titre sur toute la largeur (bloc, faction, lignes libres) ; extra = champs de plus
-- (infobulle, clic).
local function GroupRow(text, count, extra)
	local spec = { text = text, bg = BG_M_GROUP, span = count, justify = "LEFT" }
	for k, v in pairs(extra or {}) do
		spec[k] = v
	end
	return { cells = { [1] = spec }, header = true }
end

-- Icône « + » (replié) ou « − » (déplié) d'un titre de section repliable.
local function ToggleIcon(collapsed)
	return "|T" .. (collapsed and "Interface\\Buttons\\UI-PlusButton-Up" or "Interface\\Buttons\\UI-MinusButton-Up")
		.. ":14:14|t "
end

-- ONGLET COMPTES ---------------------------------------------------------------------------

-- Métiers principaux : ligne de compétence, icône, noms français et anglais de repli. Le nom du
-- client (C_TradeSkillUI.GetTradeSkillDisplayName) retrouve l'icône d'un métier relevé par son nom.
local PROFESSIONS = {
	{ 171, "Interface\\Icons\\Trade_Alchemy", "Alchimie", "Alchemy" },
	{ 164, "Interface\\Icons\\Trade_BlackSmithing", "Forge", "Blacksmithing" },
	{ 333, "Interface\\Icons\\Trade_Engraving", "Enchantement", "Enchanting" },
	{ 202, "Interface\\Icons\\Trade_Engineering", "Ingénierie", "Engineering" },
	{ 182, "Interface\\Icons\\Trade_Herbalism", "Herboristerie", "Herbalism" },
	{ 773, "Interface\\Icons\\INV_Inscription_Tradeskill01", "Calligraphie", "Inscription" },
	{ 755, "Interface\\Icons\\INV_Misc_Gem_01", "Joaillerie", "Jewelcrafting" },
	{ 165, "Interface\\Icons\\Trade_LeatherWorking", "Travail du cuir", "Leatherworking" },
	{ 186, "Interface\\Icons\\Trade_Mining", "Minage", "Mining" },
	{ 393, "Interface\\Icons\\INV_Misc_Pelt_Wolf_01", "Dépeçage", "Skinning" },
	{ 197, "Interface\\Icons\\Trade_Tailoring", "Couture", "Tailoring" },
}
local professionIcons -- [nom normalisé] = icône, construit une fois

local function ProfessionIcon(name)
	if not professionIcons then
		professionIcons = {}
		for _, prof in ipairs(PROFESSIONS) do
			professionIcons[NormalizeRaceName(prof[3])] = prof[2]
			professionIcons[NormalizeRaceName(prof[4])] = prof[2]
			if C_TradeSkillUI and C_TradeSkillUI.GetTradeSkillDisplayName then
				local ok, display = pcall(C_TradeSkillUI.GetTradeSkillDisplayName, prof[1])
				if ok and type(display) == "string" and display ~= "" then
					professionIcons[NormalizeRaceName(display)] = prof[2]
				end
			end
		end
	end
	return name and professionIcons[NormalizeRaceName(name)]
end

-- Dragon d'élite devant le nom d'un personnage au niveau maximum (style épique), sinon rien.
local function EliteIcon(info)
	return info.max and MaxStyle() == "epic" and (ELITE_ICON .. " ") or ""
end

-- Texte d'un personnage : dragon (niveau maximum), icônes de ses métiers (option), nom en couleur
-- de classe.
local function CharacterLabel(info, showProfs)
	local icons = ""
	if showProfs then
		for _, prof in ipairs(info.profs) do
			local icon = ProfessionIcon(prof)
			if icon then
				icons = icons .. "|T" .. icon .. ":12:12|t"
			end
		end
		if icons ~= "" then
			icons = icons .. " "
		end
	end
	return EliteIcon(info) .. icons .. ClassColorCode(info.class) .. info.name .. "|r"
end

-- Nombre affiché à droite : niveau, ou niveau d'objet (doré) au niveau maximum.
local function LevelBadge(info)
	if info.max and info.ilvl then
		return "|cffffd100" .. info.ilvl .. "|r"
	end
	return info.level and tostring(info.level) or nil
end

-- Case d'un compte : un personnage (nom, nombre à droite), ou plusieurs d'une même équipe sur ce
-- compte (une ligne chacun, nombre en gris après le nom).
local function CharacterCell(keys, infos, team, showProfs)
	local first = infos[keys[1]]
	local spec = { justify = "LEFT", bg = ClassTint(first.class), mark = AnyMax(keys, infos),
		tooltip = NamesTooltip(keys, infos, team) }
	if #keys == 1 then
		spec.text, spec.badge = CharacterLabel(first, showProfs), LevelBadge(first)
	else
		local lines = {}
		for _, key in ipairs(keys) do
			local badge = LevelBadge(infos[key])
			lines[#lines + 1] = CharacterLabel(infos[key], showProfs) .. (badge and (" |cff999999" .. badge .. "|r") or "")
		end
		spec.text, spec.lines = table.concat(lines, "\n"), #keys
	end
	return spec
end

-- Blocs de l'onglet : Solo (personnages hors équipe : { title, keys }), Multi 2/3 et Multi 4/5/+
-- (une ligne par équipe : { title, rows = { { keys, team } } }).
local function AccountSections(infos)
	local teams = {}
	for name, team in pairs(P.GetTeams and P.GetTeams() or {}) do
		local members = {}
		for key in pairs(team.members or {}) do
			if infos[key] then
				members[#members + 1] = key
			end
		end
		if #members >= 2 then
			teams[#teams + 1] = { name = name, members = members }
		end
	end
	table.sort(teams, function(a, b)
		if #a.members ~= #b.members then
			return #a.members > #b.members
		end
		return a.name < b.name
	end)
	-- Chaque personnage dans une seule équipe (la plus grande) ; une équipe réduite à un seul
	-- personnage le laisse seul.
	local placed = {}
	local solo, small, large = { title = L["Solo"], keys = {} }, { title = L["Multi 2/3"], rows = {} },
		{ title = L["Multi 4/5/+"], rows = {} }
	for _, team in ipairs(teams) do
		local keys = {}
		for _, key in ipairs(team.members) do
			if not placed[key] then
				keys[#keys + 1] = key
			end
		end
		if #keys >= 2 then
			for _, key in ipairs(keys) do
				placed[key] = true
			end
			local section = #keys >= 4 and large or small
			section.rows[#section.rows + 1] = { keys = SortKeys(keys, infos), team = team.name }
		end
	end
	for key in pairs(infos) do
		if not placed[key] then
			solo.keys[#solo.keys + 1] = key
		end
	end
	for _, section in ipairs({ small, large }) do
		table.sort(section.rows, function(a, b)
			if #a.keys ~= #b.keys then
				return #a.keys < #b.keys
			end
			return a.team < b.team
		end)
	end
	return { solo, small, large }
end

-- Personnages seuls de niveau LOW_LEVEL ou moins : masqués sauf case « Bas niveaux »
-- (PolypodeSuiviDB.gridLowLevels) ; jamais ceux d'une équipe.
local function ShowLowLevels()
	return WindowSettings().gridLowLevels == true
end

-- Blocs repliés (PolypodeSuiviDB.gridCollapsed = { solo, small, large }).
local function CollapsedBlocks()
	if PolypodeSuiviDB then
		PolypodeSuiviDB.gridCollapsed = PolypodeSuiviDB.gridCollapsed or {}
		return PolypodeSuiviDB.gridCollapsed
	end
	return {}
end

local function BuildAccountsGrid()
	local infos = CharacterInfos()
	local showProfs = Grid().professions
	local sections = AccountSections(infos)
	-- Compte d'un personnage : sa colonne des options, sinon « Autres » (sans compte, ou compte
	-- sans colonne).
	local labels, chosen = AccountColumns(), {}
	for _, label in ipairs(labels) do
		chosen[label] = true
	end
	local function AccountOf(key)
		local account = infos[key].account
		return account and chosen[account] and account or OTHER_ACCOUNT
	end

	-- Personnages seuls par compte (bas niveaux comptés à part), puis comptes utilisés.
	local showLow, hiddenLow = ShowLowLevels(), 0
	local soloByAccount, perAccount, maxPerAccount = {}, {}, {}
	local function Count(account, key)
		perAccount[account] = (perAccount[account] or 0) + 1
		if infos[key].max then
			maxPerAccount[account] = (maxPerAccount[account] or 0) + 1
		end
	end
	for _, key in ipairs(sections[1].keys) do
		local level = infos[key].level
		if not showLow and level and level <= LOW_LEVEL then
			hiddenLow = hiddenLow + 1
		else
			local account = AccountOf(key)
			soloByAccount[account] = soloByAccount[account] or {}
			table.insert(soloByAccount[account], key)
			Count(account, key)
		end
	end
	for i = 2, 3 do
		for _, row in ipairs(sections[i].rows) do
			for _, key in ipairs(row.keys) do
				Count(AccountOf(key), key)
			end
		end
	end
	-- Colonnes : nom d'équipe, puis les comptes qui ont un personnage affiché (ordre des options),
	-- « Autres » en dernier ; largeurs fixes.
	local accounts, column = {}, {}
	for _, label in ipairs(labels) do
		if perAccount[label] then
			accounts[#accounts + 1] = label
		end
	end
	if perAccount[OTHER_ACCOUNT] then
		accounts[#accounts + 1] = OTHER_ACCOUNT
	end
	local columns = { { width = TEAM_WIDTH } }
	for i, label in ipairs(accounts) do
		columns[i + 1] = { width = ACCOUNT_WIDTH }
		column[label] = i + 1
	end

	-- En-tête unique : les comptes et « n/total » (personnages affichés au niveau maximum, doré s'il
	-- y en a), détail au survol.
	local header = { [1] = { bg = BG_M_HEADER } }
	local maxLevel = MaxLevel()
	for i, label in ipairs(accounts) do
		local name = label == OTHER_ACCOUNT and L["Autres"] or label
		local maxCount = maxPerAccount[label] or 0
		header[i + 1] = { text = name, bg = BG_M_HEADER,
			badge = (maxCount > 0 and "|cffffd100" or "|cff808080") .. maxCount .. "/" .. perAccount[label] .. "|r",
			tooltip = function()
			GameTooltip:AddLine(name)
			GameTooltip:AddLine(L["%d personnage(s)"]:format(perAccount[label]), 1, 1, 1)
			if maxLevel then
				GameTooltip:AddLine(L["dont %d au niveau maximum (%d)"]:format(maxCount, maxLevel),
					MAX_GOLD[1], MAX_GOLD[2], MAX_GOLD[3])
			end
			if label == OTHER_ACCOUNT then
				GameTooltip:AddLine(L["Personnages sans compte WoW, ou d'un compte qui n'a pas de colonne "
					.. "(Options > Polypode > Suivi > Grille)."], 1, 1, 1, true)
			end
		end }
	end
	local rows = { { cells = header, header = true } }

	-- Titre d'un bloc repliable (clic) ; renvoie vrai si le bloc est déplié.
	local collapsed = CollapsedBlocks()
	local function BlockTitle(id, title, count, note)
		local isCollapsed = collapsed[id] == true
		rows[#rows + 1] = GroupRow(ToggleIcon(isCollapsed) .. ("%s (%d)"):format(title, count)
			.. (note and ("   |cff999999" .. note .. "|r") or ""), #columns, {
				tooltip = function()
					GameTooltip:AddLine(title)
					GameTooltip:AddLine(L["Clic : afficher ou masquer ce bloc."], 1, 1, 1, true)
				end,
				onClick = function()
					collapsed[id] = not isCollapsed or nil
					ns.RefreshGrid()
				end,
			})
		return not isCollapsed
	end

	-- Solo : chaque compte liste ses personnages du plus haut au plus bas niveau ; une ligne =
	-- le n-ième personnage de chaque compte.
	local soloCount, depth = 0, 0
	for _, keys in pairs(soloByAccount) do
		SortKeys(keys, infos)
		soloCount, depth = soloCount + #keys, math.max(depth, #keys)
	end
	if soloCount + hiddenLow > 0 and BlockTitle("solo", sections[1].title, soloCount,
		hiddenLow > 0 and L["%d bas niveaux masqués"]:format(hiddenLow) or nil) then
		for i = 1, depth do
			local cellsOfRow = {}
			for account, keys in pairs(soloByAccount) do
				if keys[i] then
					cellsOfRow[column[account]] = CharacterCell({ keys[i] }, infos, nil, showProfs)
				end
			end
			rows[#rows + 1] = { cells = cellsOfRow }
		end
	end

	-- Équipes : une ligne par équipe, son nom à gauche, chaque membre dans la colonne de son compte.
	for i, id in ipairs({ "small", "large" }) do
		local section = sections[i + 1]
		if #section.rows > 0 and BlockTitle(id, section.title, #section.rows) then
			for _, row in ipairs(section.rows) do
				local cellsOfRow = { [1] = { text = row.team, justify = "LEFT", bg = BG_M_LABEL, tooltip = function()
					GameTooltip:AddLine(L["Équipe « %s »"]:format(row.team))
					GameTooltip:AddLine(L["%d personnage(s)"]:format(#row.keys), 1, 1, 1)
				end } }
				local byAccount = {}
				for _, key in ipairs(row.keys) do
					local account = AccountOf(key)
					byAccount[account] = byAccount[account] or {}
					table.insert(byAccount[account], key)
				end
				for account, keys in pairs(byAccount) do
					cellsOfRow[column[account]] = CharacterCell(keys, infos, row.team, showProfs)
				end
				rows[#rows + 1] = { cells = cellsOfRow }
			end
		end
	end
	if #accounts == 0 then
		rows = {}
	end
	return { columns = columns, rows = rows, empty = hiddenLow > 0 and L["%d bas niveaux masqués"]:format(hiddenLow)
		or L["Aucun personnage dans le roster."] }
end

-- ONGLET MATRICE ---------------------------------------------------------------------------

-- En-têtes : une case par armure (sur ses classes, icône et nom), puis les icônes des classes
-- (nom et armure dans l'infobulle ; nom de la classe si l'icône manque).
local function ClassHeaderRows()
	local armorRow, classRow = { [1] = { bg = BG_M_HEADER } }, { [1] = { bg = BG_M_HEADER } }
	local column = 2
	for _, armor in ipairs(ARMOR_ORDER) do
		local count = 0
		for _, entry in ipairs(MATRIX_COLUMNS) do
			if entry.class[2] == armor then
				count = count + 1
			end
		end
		if count > 0 then
			local color = ARMOR_BG[armor]
			armorRow[column] = {
				text = "|T" .. ARMOR_ICONS[armor] .. ":14:14|t " .. ARMOR_LABELS[armor],
				bg = { color[1] * 0.45, color[2] * 0.45, color[3] * 0.45, 1 },
				span = count,
			}
			column = column + count
		end
	end
	for i, entry in ipairs(MATRIX_COLUMNS) do
		local classFile, armor = entry.class[1], entry.class[2]
		classRow[i + 1] = {
			text = ClassIcon(classFile) or ClassName(classFile),
			bg = BG_M_HEADER,
			tooltip = function()
				GameTooltip:AddLine(ClassColorCode(classFile) .. ClassName(classFile) .. "|r")
				GameTooltip:AddLine(ARMOR_LABELS[armor] or armor, 1, 1, 1)
			end,
		}
	end
	return { cells = armorRow, header = true }, { cells = classRow, header = true }
end

local ShowEditor -- défini plus bas (champ de saisie posé sur une case)

local function ConfirmDeleteRow(index)
	local row = Grid().rows[index]
	if not row then
		return
	end
	StaticPopupDialogs.POLYPODE_SUIVI_GRID_DELETE_ROW = StaticPopupDialogs.POLYPODE_SUIVI_GRID_DELETE_ROW or {
		text = L["Supprimer la ligne « %s » de la matrice ?"],
		button1 = YES,
		button2 = NO,
		OnAccept = function(_, data)
			table.remove(Grid().rows, data)
			GridChanged()
		end,
		timeout = 0,
		whileDead = true,
		hideOnEscape = true,
	}
	StaticPopup_Show("POLYPODE_SUIVI_GRID_DELETE_ROW", row.label ~= "" and row.label or L["sans nom"], nil, index)
end

-- Toutes les races (combinaisons manquantes comprises) ou seulement celles qui ont un personnage
-- (défaut) : case « Toutes les races » de la fenêtre, PolypodeSuiviDB.gridAllRaces.
local function ShowAllRaces()
	return WindowSettings().gridAllRaces == true
end

-- Groupes de lignes de races : factions de MATRIX_RACES, puis « Autres » (races absentes de la
-- table, race inconnue).
local FACTION_GROUPS = {
	{ "A", FACTION_ALLIANCE or L["Alliance"] }, { "N", L["Neutre"] }, { "H", FACTION_HORDE or L["Horde"] },
}

local function ColorCode(color)
	return ("|cff%02x%02x%02x"):format(math.min(255, math.floor(color[1] * 400)),
		math.min(255, math.floor(color[2] * 400)), math.min(255, math.floor(color[3] * 400)))
end

local function BuildMatrixGrid()
	local infos = CharacterInfos()
	local columns = { { width = RACE_WIDTH } }
	for i = 1, #MATRIX_COLUMNS do
		columns[i + 1] = { width = CLASS_WIDTH }
	end
	-- [race][classe] = { clés } ; races inconnues de MATRIX_RACES ajoutées après, personnages sans
	-- race connue sur une dernière ligne. Race au fichier inconnu : reconnue par son nom traduit.
	local byRace, unknownRaces = {}, {}
	local known, byName = {}, {}
	for _, race in ipairs(MATRIX_RACES) do
		known[race[1]] = true
		byName[NormalizeRaceName(race[2])] = race[1]
		for _, name in ipairs(FOREVER_RACE_NAMES[race[1]] or {}) do
			byName[NormalizeRaceName(name)] = race[1]
		end
	end
	for key, info in pairs(infos) do
		local race = info.race
		if (not race or not known[race]) and info.raceName then
			race = byName[NormalizeRaceName(info.raceName)] or race or info.raceName
		end
		race = race or "?"
		byRace[race] = byRace[race] or {}
		local class = info.class or "?"
		byRace[race][class] = byRace[race][class] or {}
		table.insert(byRace[race][class], key)
		if race ~= "?" and not known[race] then
			known[race] = true
			unknownRaces[#unknownRaces + 1] = { race, info.raceName or race, nil, string.rep("x", #MATRIX_CLASSES) }
		end
	end
	table.sort(unknownRaces, function(a, b)
		return a[2] < b[2]
	end)
	if byRace["?"] then
		unknownRaces[#unknownRaces + 1] = { "?", L["Race inconnue"], nil, string.rep("x", #MATRIX_CLASSES) }
	end

	-- Ligne d'une race : icône et nom (liseré de la faction), puis une case par classe ; nil si
	-- la race n'a aucun personnage et que seules les races jouées sont affichées.
	local allRaces = ShowAllRaces()
	local function RaceRow(race)
		local raceFile = race[1]
		local chars = byRace[raceFile] or {}
		local total = 0
		for _, keys in pairs(chars) do
			total = total + #keys
		end
		if total == 0 and not allRaces then
			return nil
		end
		local label = RACE_LABELS[raceFile] or race[2] -- nom de la table (les noms relevés peuvent être au féminin)
		local icon = RaceIcon(raceFile)
		local rowCells = { [1] = {
			text = (icon and (icon .. " ") or "") .. label,
			bg = BG_M_LABEL,
			stripe = race[3] and FACTION_BG[race[3]] or nil,
			justify = "LEFT",
			tooltip = function()
				GameTooltip:AddLine(label)
				if raceFile == "?" then
					GameTooltip:AddLine(L["Personnages dont la race sera connue à leur prochaine connexion (avec "
						.. "Polypode Suivi à jour, ou Polypode Data)."], 1, 1, 1, true)
				else
					GameTooltip:AddLine(L["%d personnage(s)"]:format(total), 1, 1, 1)
				end
			end,
		} }
		for i, entry in ipairs(MATRIX_COLUMNS) do
			local classFile = entry.class[1]
			local keys = chars[classFile]
			if keys then
				-- Le plus haut niveau d'abord, les autres comptés (« +n »), tous dans l'infobulle.
				SortKeys(keys, infos)
				local first = infos[keys[1]]
				rowCells[i + 1] = {
					text = EliteIcon(first) .. ClassColorCode(first.class) .. first.name .. "|r",
					badge = #keys > 1 and ("+" .. (#keys - 1)) or nil,
					bg = ClassTint(classFile),
					mark = AnyMax(keys, infos),
					tooltip = NamesTooltip(keys, infos),
				}
			elseif race[4]:sub(entry.index, entry.index) ~= "x" then
				rowCells[i + 1] = {
					bg = BG_M_IMPOSSIBLE,
					slash = true,
					tooltip = function()
						GameTooltip:AddLine(L["Combinaison impossible"])
						GameTooltip:AddLine(label .. " · " .. ClassName(classFile), 1, 1, 1)
					end,
				}
			else
				rowCells[i + 1] = { bg = BG_M_EMPTY }
			end
		end
		return { cells = rowCells }
	end

	local armorRow, classRow = ClassHeaderRows()
	local rows = { armorRow, classRow }
	-- Un groupe (sous-titre puis ses races), omis s'il n'a aucune ligne affichée.
	local function AddGroup(title, races)
		local groupRows = {}
		for _, race in ipairs(races) do
			groupRows[#groupRows + 1] = RaceRow(race)
		end
		if #groupRows > 0 then
			rows[#rows + 1] = GroupRow(title, #columns)
			for _, row in ipairs(groupRows) do
				rows[#rows + 1] = row
			end
		end
	end
	for _, group in ipairs(FACTION_GROUPS) do
		local races = {}
		for _, race in ipairs(MATRIX_RACES) do
			if race[3] == group[1] then
				races[#races + 1] = race
			end
		end
		AddGroup(ColorCode(FACTION_BG[group[1]]) .. group[2] .. "|r", races)
	end
	AddGroup("|cff999999" .. L["Autres"] .. "|r", unknownRaces)
	-- Personnages d'une classe inconnue (ni dans CLASSES) : ignorés de la matrice, rares.

	-- Lignes libres : section repliable (PolypodeSuiviDB.gridFreeCollapsed), sans rappel des en-têtes.
	local freeRows = Grid().rows
	local collapsed = WindowSettings().gridFreeCollapsed == true
	rows[#rows + 1] = GroupRow(ToggleIcon(collapsed) .. L["Lignes libres (%d)"]:format(#freeRows), #columns, {
		tooltip = function()
			GameTooltip:AddLine(L["Lignes libres"])
			GameTooltip:AddLine(L["Clic : afficher ou masquer les lignes libres (libellé et texte par classe, "
				.. "communes à tous vos personnages)."], 1, 1, 1, true)
		end,
		onClick = function()
			if PolypodeSuiviDB then
				PolypodeSuiviDB.gridFreeCollapsed = not collapsed
			end
			ns.RefreshGrid()
		end,
	})
	if collapsed then
		return { columns = columns, rows = rows }
	end
	for index, free in ipairs(freeRows) do
		local rowCells = { [1] = {
			text = free.label ~= "" and free.label or "|cff999999" .. L["(sans nom)"] .. "|r",
			bg = BG_FREE_LABEL,
			justify = "LEFT",
			tooltip = function()
				GameTooltip:AddLine(free.label ~= "" and free.label or L["Ligne sans nom"])
				GameTooltip:AddLine(L["Clic : renommer. Clic droit : supprimer la ligne."], 1, 1, 1, true)
			end,
			onClick = function(cell, mouseButton)
				if mouseButton == "RightButton" then
					ConfirmDeleteRow(index)
				else
					ShowEditor(cell, free.label, function(text)
						free.label = text
					end)
				end
			end,
		} }
		for i, entry in ipairs(MATRIX_COLUMNS) do
			local classFile = entry.class[1]
			local text = free.cells and free.cells[classFile] or ""
			rowCells[i + 1] = {
				text = text,
				bg = text ~= "" and BG_FILLED or BG_M_EMPTY,
				tooltip = function()
					GameTooltip:AddLine((free.label ~= "" and free.label or L["Ligne sans nom"]) .. " · "
						.. ClassName(classFile))
					if text ~= "" then
						GameTooltip:AddLine(text, 1, 1, 1, true)
					end
					GameTooltip:AddLine(L["Clic : modifier le texte (Entrée pour valider, Échap pour annuler)."],
						0.6, 0.6, 0.6, true)
				end,
				onClick = function(cell)
					ShowEditor(cell, text, function(value)
						free.cells = free.cells or {}
						free.cells[classFile] = value ~= "" and value or nil
					end)
				end,
			}
		end
		rows[#rows + 1] = { cells = rowCells }
	end
	rows[#rows + 1] = { cells = { [1] = {
		text = L["+ Ajouter une ligne"],
		bg = BG_ADD,
		span = #columns,
		justify = "LEFT",
		tooltip = function()
			GameTooltip:AddLine(L["Ajouter une ligne"])
			GameTooltip:AddLine(L["Clic : ajoute une ligne libre en bas de la matrice (libellé et texte par "
				.. "classe), commune à tous vos personnages."], 1, 1, 1, true)
		end,
		onClick = function()
			local rowsList = Grid().rows
			rowsList[#rowsList + 1] = { label = L["Nouvelle ligne"], cells = {} }
			GridChanged()
		end,
	} } }
	return { columns = columns, rows = rows }
end

-- AFFICHAGE ------------------------------------------------------------------------------

local function CellOnEnter(self)
	local data = self.data
	if data and data.onClick then
		self.hover:Show()
	end
	if data and data.tooltip then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		data.tooltip()
		if ns.ShowTooltip then
			ns.ShowTooltip()
		else
			GameTooltip:Show()
		end
	end
end

local function CellOnLeave(self)
	self.hover:Hide()
	GameTooltip_Hide()
end

local function AcquireCell(index)
	local cell = cells[index]
	if not cell then
		cell = CreateFrame("Button", nil, canvas)
		cell.bg = cell:CreateTexture(nil, "BACKGROUND")
		cell.bg:SetAllPoints()
		cell.hover = cell:CreateTexture(nil, "HIGHLIGHT")
		cell.hover:SetAllPoints()
		cell.hover:SetColorTexture(1, 1, 1, 0.12)
		cell.hover:Hide()
		-- Liseré à gauche (faction d'une race), cadre et lueur dorés (niveau maximum), compteur à
		-- droite (« +n »).
		cell.stripe = cell:CreateTexture(nil, "BORDER")
		cell.stripe:SetPoint("TOPLEFT")
		cell.stripe:SetPoint("BOTTOMLEFT")
		cell.stripe:SetWidth(3)
		cell.glow = cell:CreateTexture(nil, "BORDER")
		cell.glow:SetPoint("BOTTOMLEFT")
		cell.glow:SetPoint("BOTTOMRIGHT")
		cell.glow:SetColorTexture(1, 1, 1, 1)
		-- Dégradé doré montant du bas (CreateColor + SetGradient), sinon voile doré uni.
		if not (CreateColor and pcall(cell.glow.SetGradient, cell.glow, "VERTICAL",
				CreateColor(MAX_GOLD[1], MAX_GOLD[2], MAX_GOLD[3], 0.28),
				CreateColor(MAX_GOLD[1], MAX_GOLD[2], MAX_GOLD[3], 0))) then
			cell.glow:SetColorTexture(MAX_GOLD[1], MAX_GOLD[2], MAX_GOLD[3], 0.1)
		end
		cell.border = {}
		for i, points in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" },
				{ "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
			local edge = cell:CreateTexture(nil, "ARTWORK")
			edge:SetPoint(points[1])
			edge:SetPoint(points[2])
			if i <= 2 then
				edge:SetHeight(1)
			else
				edge:SetWidth(1)
			end
			edge:SetColorTexture(MAX_GOLD[1], MAX_GOLD[2], MAX_GOLD[3], 0.9)
			cell.border[i] = edge
		end
		-- Barre en diagonale (combinaison impossible), longueur et angle posés par Render.
		cell.slash = cell:CreateTexture(nil, "BORDER")
		cell.slash:SetPoint("CENTER")
		cell.slash:SetColorTexture(0.45, 0.45, 0.45, 0.45)
		cell.badge = cell:CreateFontString(nil, "OVERLAY", Font("GameFontDisableSmall"))
		cell.badge:SetPoint("RIGHT", -3, 0)
		cell.text = cell:CreateFontString(nil, "OVERLAY", Font("GameFontHighlightSmall"))
		cell.text:SetJustifyV("MIDDLE")
		cell.text:SetWordWrap(false)
		cell:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		cell:SetScript("OnEnter", CellOnEnter)
		cell:SetScript("OnLeave", CellOnLeave)
		cell:SetScript("OnClick", function(self, mouseButton)
			if self.data and self.data.onClick then
				self.data.onClick(self, mouseButton)
			end
		end)
		cells[index] = cell
	end
	return cell
end

local function LineCount(spec)
	if spec.lines then
		return spec.lines
	end
	local _, newlines = (spec.text or ""):gsub("\n", "")
	return newlines + 1
end

-- Pose la grille : colonnes { width (fixe) ou souples }, lignes { cells = { [colonne] = { text,
-- bg, justify, span, lines, tooltip, onClick } } } ; colonnes souples partageant la largeur visible
-- (MIN_FLEX au moins : au-delà, défilement horizontal par Maj + molette).
local function Render(grid)
	local viewWidth = scroll:GetWidth()
	local fixed, flexCount = 0, 0
	for _, column in ipairs(grid.columns) do
		if column.width then
			fixed = fixed + column.width + GAP
		else
			flexCount = flexCount + 1
			fixed = fixed + GAP
		end
	end
	local flex = flexCount > 0 and math.max(MIN_FLEX, math.floor((viewWidth - fixed) / flexCount)) or 0
	local lefts, widths, x = {}, {}, 0
	for i, column in ipairs(grid.columns) do
		lefts[i], widths[i] = x, column.width or flex
		x = x + widths[i] + GAP
	end
	local totalWidth = math.max(x - GAP, 1)

	local used, y = 0, 0
	for _, row in ipairs(grid.rows) do
		local lines = 1
		for _, spec in pairs(row.cells) do
			lines = math.max(lines, LineCount(spec))
		end
		local height = lines * LINE_HEIGHT + 2 * CELL_PAD
		local column = 1
		while column <= #grid.columns do
			local spec = row.cells[column] or {}
			local span = math.min(spec.span or 1, #grid.columns - column + 1)
			local width = lefts[column + span - 1] + widths[column + span - 1] - lefts[column]
			used = used + 1
			local cell = AcquireCell(used)
			cell:ClearAllPoints()
			cell:SetPoint("TOPLEFT", canvas, "TOPLEFT", lefts[column], -y)
			cell:SetSize(width, height)
			local bg = spec.bg or BG_EMPTY
			cell.bg:SetColorTexture(bg[1], bg[2], bg[3], bg[4] or 1)
			local stripe = spec.stripe
			cell.stripe:SetShown(stripe ~= nil)
			if stripe then
				cell.stripe:SetColorTexture(stripe[1], stripe[2], stripe[3], stripe[4] or 1)
			end
			local isMax = spec.mark == true
			for _, edge in ipairs(cell.border) do
				edge:SetShown(isMax)
			end
			cell.glow:SetShown(isMax and MaxStyle() == "epic")
			cell.glow:SetHeight(height * 0.7)
			cell.slash:SetShown(spec.slash == true)
			if spec.slash then
				cell.slash:SetSize(math.sqrt(width * width + height * height) - 4, 1)
				cell.slash:SetRotation(math.atan2(height, width))
			end
			cell.badge:SetText(spec.badge or "")
			cell.badge:SetShown(spec.badge ~= nil)
			-- Texte entre le liseré et le compteur (nom tronqué, compteur toujours visible).
			local right = spec.badge and (cell.badge:GetStringWidth() + 6) or 3
			cell.text:ClearAllPoints()
			cell.text:SetPoint("TOPLEFT", stripe and 7 or 3, -CELL_PAD)
			cell.text:SetPoint("BOTTOMRIGHT", -right, CELL_PAD)
			cell.text:SetText(spec.text or "")
			cell.text:SetJustifyH(spec.justify or "CENTER")
			cell.text:SetFontObject(row.header and Font("GameFontNormalSmall") or Font("GameFontHighlightSmall"))
			cell.data = (spec.tooltip or spec.onClick) and spec or nil
			cell.hover:Hide()
			cell:Show()
			column = column + span
		end
		y = y + height + GAP
	end
	for i = used + 1, #cells do
		cells[i]:Hide()
		cells[i].data = nil
	end
	canvas:SetSize(totalWidth, math.max(y, 1))
	frame.emptyText:SetShown(#grid.rows == 0)
	frame.emptyText:SetText(grid.empty or "")
end

-- Onglet affiché (PolypodeSuiviDB.gridTab : "accounts" / "matrix").
local function CurrentTab()
	local tab = WindowSettings().gridTab
	if tab == "matrix" then
		return "matrix"
	end
	return "accounts"
end

function ns.RefreshGrid()
	if not frame or not frame:IsShown() then
		return
	end
	if editor then
		editor:Hide()
	end
	local tab = CurrentTab()
	frame.accountsTab.activeTint:SetShown(tab == "accounts")
	frame.matrixTab.activeTint:SetShown(tab == "matrix")
	frame.allRacesCheck:SetShown(tab == "matrix")
	frame.allRacesCheck:SetChecked(ShowAllRaces())
	frame.lowLevelsCheck:SetShown(tab == "accounts")
	frame.lowLevelsCheck:SetChecked(ShowLowLevels())
	frame.helpText:SetText(tab == "matrix"
		and L["Cadre doré : niveau maximum ; « +n » : autres personnages. Survol : détail ; Maj + molette : défilement horizontal."]
		or L["Cadre doré : niveau maximum (nombre doré : niveau d'objet ; en-tête : personnages du compte au niveau maximum). Survol : détail ; Maj + molette : défilement horizontal."])
	Render(tab == "matrix" and BuildMatrixGrid() or BuildAccountsGrid())
end

-- Champ de saisie posé sur une case (lignes libres de la matrice) : Entrée ou perte du focus
-- enregistre, Échap annule.
ShowEditor = function(cell, text, commit)
	if not editor then
		editor = CreateFrame("EditBox", nil, canvas, "InputBoxTemplate")
		editor:SetAutoFocus(false)
		editor:SetFontObject(Font("GameFontHighlightSmall"))
		editor:SetMaxLetters(80)
		local function Save(self)
			local save = self.commit
			self.commit = nil
			self:ClearFocus()
			self:Hide()
			if save then
				local value = strtrim(((self:GetText() or ""):gsub("[|\n]", "")))
				save(value)
				GridChanged()
			end
		end
		editor:SetScript("OnEnterPressed", Save)
		editor:SetScript("OnEditFocusLost", Save)
		editor:SetScript("OnEscapePressed", function(self)
			self.commit = nil
			self:ClearFocus()
			self:Hide()
		end)
	end
	editor:ClearAllPoints()
	editor:SetPoint("TOPLEFT", cell, "TOPLEFT", 6, 0)
	editor:SetPoint("BOTTOMRIGHT", cell, "BOTTOMRIGHT", -2, 0)
	editor:SetFrameLevel(cell:GetFrameLevel() + 5)
	editor.commit = commit
	editor:SetText(text or "")
	editor:Show()
	editor:SetFocus()
	editor:HighlightText()
end

local function SetTab(tab)
	WindowSettings().gridTab = tab
	ns.RefreshGrid()
end

local function OpenGridOptions()
	local category = ns.gridSettingsCategory
	if category and Settings and Settings.OpenToCategory then
		frame:Hide()
		Settings.OpenToCategory(category:GetID())
	end
end

local function TabButton(text, width, tooltip, onClick)
	local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	button:SetSize(width, 20)
	button:SetText(text)
	button:SetScript("OnClick", onClick)
	button:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(text)
		GameTooltip:AddLine(tooltip, 1, 1, 1, true)
		if ns.ShowTooltip then
			ns.ShowTooltip()
		else
			GameTooltip:Show()
		end
	end)
	button:SetScript("OnLeave", GameTooltip_Hide)
	return button
end

local function Build()
	frame = CreateFrame("Frame", "PolypodeSuiviGridFrame", UIParent, "BackdropTemplate")
	local settings = WindowSettings()
	frame:SetSize(math.max(settings.gridWidth or DEFAULT_WIDTH, MIN_WIDTH),
		math.max(settings.gridHeight or DEFAULT_HEIGHT, MIN_HEIGHT))
	frame:SetPoint("CENTER")
	frame:SetFrameStrata("DIALOG")
	frame:SetToplevel(true)
	frame:SetMovable(true)
	frame:SetResizable(true)
	frame:SetResizeBounds(MIN_WIDTH, MIN_HEIGHT)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
	frame:SetBackdrop({
		bgFile = "Interface/Tooltips/UI-Tooltip-Background",
		edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
		edgeSize = 16,
		insets = { left = 4, right = 4, top = 4, bottom = 4 },
	})
	frame:SetBackdropColor(0, 0, 0, 0.9)
	frame:Hide()
	tinsert(UISpecialFrames, "PolypodeSuiviGridFrame") -- Échap ferme la fenêtre

	local title = frame:CreateFontString(nil, "OVERLAY", Font("GameFontNormalLarge"))
	title:SetPoint("TOP", 0, -14)
	title:SetText(L["Grille des personnages"])
	frame.TitleText = title

	local closeBtn = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	closeBtn:SetPoint("TOPRIGHT", -4, -4)
	frame.CloseButton = closeBtn

	-- Bouton Options à gauche de la barre de titre (comme dans les fenêtres de Polypode).
	local optionsBtn = TabButton(L["Options"], 70, L["Ouvre les options de la grille (Options > AddOns > Polypode > "
		.. "Suivi > Grille)."], OpenGridOptions)
	optionsBtn:SetPoint("TOPLEFT", 6, -3)

	-- Onglets, à droite de la barre de titre (Matrice contre la croix) ; l'onglet affiché porte un
	-- voile bleu.
	local matrixTab = TabButton(L["Matrice"], 80, L["Personnages par race et par classe (combinaisons impossibles "
		.. "en gris), et lignes libres en bas."], function()
			SetTab("matrix")
		end)
	matrixTab:SetPoint("RIGHT", closeBtn, "LEFT", -4, 0)
	local accountsTab = TabButton(L["Comptes"], 80, L["Personnages par compte WoW : seuls, puis par équipe de "
		.. "Polypode (une ligne par équipe). Colonnes réglées dans Options > Polypode > Suivi > Grille."],
		function()
			SetTab("accounts")
		end)
	accountsTab:SetPoint("RIGHT", matrixTab, "LEFT", -4, 0)
	frame.accountsTab, frame.matrixTab = accountsTab, matrixTab

	local panel = P.CreatePanel(frame, "")
	panel:SetPoint("TOPLEFT", 12, -36)
	panel:SetPoint("BOTTOMRIGHT", -12, 12)
	panel.header:SetFontObject(Font("GameFontDisableSmall")) -- aide de l'onglet (ns.RefreshGrid)
	frame.helpText = panel.header

	-- Case à cocher à droite de l'aide, propre à un onglet (réglage booléen de PolypodeSuiviDB) :
	-- Matrice « Toutes les races » (gridAllRaces), Comptes « Bas niveaux » (gridLowLevels).
	local function FilterCheck(label, tip, setting)
		local check = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
		check:SetSize(20, 20)
		check:SetPoint("TOPRIGHT", -110, -2)
		local text = check:CreateFontString(nil, "OVERLAY", Font("GameFontHighlightSmall"))
		text:SetPoint("LEFT", check, "RIGHT", 2, 0)
		text:SetText(label)
		check:SetScript("OnClick", function(self)
			if PolypodeSuiviDB then
				PolypodeSuiviDB[setting] = self:GetChecked() and true or nil
			end
			ns.RefreshGrid()
		end)
		check:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine(label)
			GameTooltip:AddLine(tip, 1, 1, 1, true)
			if ns.ShowTooltip then
				ns.ShowTooltip()
			else
				GameTooltip:Show()
			end
		end)
		check:SetScript("OnLeave", GameTooltip_Hide)
		return check
	end
	frame.allRacesCheck = FilterCheck(L["Toutes les races"], L["Cochée : toutes les races, pour voir les "
		.. "combinaisons qui manquent. Décochée : seulement les races qui ont un personnage."], "gridAllRaces")
	frame.lowLevelsCheck = FilterCheck(L["Bas niveaux"], L["Cochée : aussi les personnages seuls de niveau 10 ou "
		.. "moins. Décochée : ils sont masqués (jamais ceux d'une équipe)."], "gridLowLevels")

	-- Zone défilante : ScrollFrame piloté par une MinimalScrollBar (la barre des listes de Polypode,
	-- skinnée par P.SkinScrollBar pour EllesmereUI / ElvUI), affichée seulement si la grille déborde.
	scroll = CreateFrame("ScrollFrame", nil, panel)
	scroll:SetPoint("TOPLEFT", 8, -26)
	scroll:SetPoint("BOTTOMRIGHT", -22, 8)
	canvas = CreateFrame("Frame", nil, scroll)
	canvas:SetSize(1, 1)
	scroll:SetScrollChild(canvas)
	scroll:EnableMouseWheel(true)
	local scrollBar = CreateFrame("EventFrame", nil, panel, "MinimalScrollBar")
	scrollBar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 6, 0)
	scrollBar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 6, 0)
	ScrollUtil.InitScrollFrameWithScrollBar(scroll, scrollBar)
	scroll:HookScript("OnScrollRangeChanged", function(self)
		scrollBar:SetShown(self:GetVerticalScrollRange() > 0)
	end)
	scrollBar:Hide()
	if P.SkinScrollBar then
		P.SkinScrollBar(scrollBar)
	end
	-- Défilement horizontal de la grille plus large que la fenêtre (direction -1 = vers la gauche).
	local function ScrollHorizontally(step)
		local maxX = math.max(0, canvas:GetWidth() - scroll:GetWidth())
		scroll:SetHorizontalScroll(math.min(maxX, math.max(0, scroll:GetHorizontalScroll() + step)))
	end
	-- Molette : vertical (par la barre) ; Maj + molette : horizontal (grille plus large que la fenêtre).
	scroll:SetScript("OnMouseWheel", function(_, delta)
		if IsShiftKeyDown() then
			ScrollHorizontally(-delta * 60)
		else
			scrollBar:ScrollStepInDirection(-delta)
		end
	end)

	-- Interface manette de Blizzard (P.IsGamepadUI, Polypode 2.15.1, testée avant usage) : ni Maj ni
	-- molette. Dans ce mode seulement, deux boutons sous la grille la font défiler d'une demi-largeur
	-- quand elle déborde ; à la souris, rien ne change.
	local function PageButton(texturePrefix, direction, tip)
		local button = CreateFrame("Button", nil, panel)
		button:SetSize(24, 24)
		button:SetNormalTexture(texturePrefix .. "-Up")
		button:SetPushedTexture(texturePrefix .. "-Down")
		button:SetDisabledTexture(texturePrefix .. "-Disabled")
		button:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
		button:SetScript("OnClick", function()
			ScrollHorizontally(direction * math.max(60, scroll:GetWidth() / 2))
		end)
		button:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:AddLine(tip)
			if ns.ShowTooltip then
				ns.ShowTooltip()
			else
				GameTooltip:Show()
			end
		end)
		button:SetScript("OnLeave", GameTooltip_Hide)
		button:Hide()
		return button
	end
	local pageLeft = PageButton("Interface\\Buttons\\UI-SpellbookIcon-PrevPage", -1, L["Défiler vers la gauche"])
	local pageRight = PageButton("Interface\\Buttons\\UI-SpellbookIcon-NextPage", 1, L["Défiler vers la droite"])
	pageLeft:SetPoint("BOTTOMLEFT", 6, 4)
	pageRight:SetPoint("BOTTOMRIGHT", -22, 4)
	local function UpdatePageButtons()
		local show = P.IsGamepadUI ~= nil and P.IsGamepadUI() and canvas:GetWidth() > scroll:GetWidth() + 1
		pageLeft:SetShown(show)
		pageRight:SetShown(show)
		-- Place des boutons sous la grille seulement quand ils sont affichés.
		scroll:SetPoint("BOTTOMRIGHT", -22, show and 30 or 8)
		if show then
			local x, maxX = scroll:GetHorizontalScroll(), math.max(0, canvas:GetWidth() - scroll:GetWidth())
			pageLeft:SetEnabled(x > 0.5)
			pageRight:SetEnabled(x < maxX - 0.5)
		end
	end
	scroll:HookScript("OnScrollRangeChanged", UpdatePageButtons)
	scroll:HookScript("OnHorizontalScroll", UpdatePageButtons)
	scroll:HookScript("OnSizeChanged", UpdatePageButtons)
	frame:HookScript("OnShow", UpdatePageButtons)

	frame.emptyText = panel:CreateFontString(nil, "OVERLAY", Font("GameFontDisable"))
	frame.emptyText:SetPoint("CENTER")
	frame.emptyText:Hide()

	-- Poignée de redimensionnement (coin bas-droit) ; taille gardée par personnage.
	local grip = CreateFrame("Button", nil, frame)
	grip:SetSize(16, 16)
	grip:SetPoint("BOTTOMRIGHT", -2, 2)
	grip:SetFrameLevel(frame:GetFrameLevel() + 10)
	grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
	grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
	grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
	grip:SetScript("OnMouseDown", function()
		frame:StartSizing("BOTTOMRIGHT")
	end)
	grip:SetScript("OnMouseUp", function()
		frame:StopMovingOrSizing()
		local current = WindowSettings()
		current.gridWidth, current.gridHeight = frame:GetSize()
	end)
	-- Double-clic sur la barre de titre : taille par défaut (Polypode 2.12).
	if P.EnableTitleDoubleClick then
		P.EnableTitleDoubleClick(frame, function()
			local current = WindowSettings()
			current.gridWidth, current.gridHeight = DEFAULT_WIDTH, DEFAULT_HEIGHT
			frame:SetSize(DEFAULT_WIDTH, DEFAULT_HEIGHT)
		end)
	end
	-- Largeur changée : colonnes recalculées (regroupé à l'image suivante).
	local relayoutPending
	scroll:SetScript("OnSizeChanged", function()
		if not relayoutPending then
			relayoutPending = true
			C_Timer.After(0, function()
				relayoutPending = nil
				ns.RefreshGrid()
			end)
		end
	end)

	P.SkinFrame(frame)
	-- Tiroir, aimant ou fenêtre unique autour de la fenêtre Polypode (Polypode 2.28 / 2.29).
	if P.RegisterModuleWindow then
		P.RegisterModuleWindow(frame, "Polypode_Suivi2")
	end
	P.SkinPanel(panel)
	if P.SkinButton then
		P.SkinButton(accountsTab)
		P.SkinButton(matrixTab)
		P.SkinButton(optionsBtn)
	end
	-- Onglet affiché : voile bleu doux, posé après le skin (comme les boutons de Suivi).
	for _, button in ipairs({ accountsTab, matrixTab }) do
		local tint = button:CreateTexture(nil, "OVERLAY")
		tint:SetPoint("TOPLEFT", 2, -2)
		tint:SetPoint("BOTTOMRIGHT", -2, 2)
		tint:SetColorTexture(0.3, 0.65, 1, 0.25)
		tint:Hide()
		button.activeTint = tint
	end
	P.ui.suiviGridFrame = frame
end

-- Ouvre / ferme la fenêtre (bouton « Grille » de la fenêtre Suivi).
function ns.ToggleGrid()
	if not frame then
		Build()
	end
	if frame:IsShown() then
		frame:Hide()
	else
		frame:Show()
		ns.RefreshGrid()
	end
end

-- OPTIONS : sous-catégorie « Grille » de la catégorie « Suivi » (appelée par BuildSettingsPanel).
function ns.BuildGridSettings(parent)
	if not (Settings and Settings.RegisterVerticalLayoutSubcategory and Settings.CreateSlider
		and Settings.CreateDropdown) then
		return
	end
	local category = Settings.RegisterVerticalLayoutSubcategory(parent, L["Grille"])
	local function Tip(text)
		return P.ColorClicks and P.ColorClicks(text) or text
	end

	local profSetting = Settings.RegisterProxySetting(category, "POLYPODE_SUIVI_GRID_PROFESSIONS",
		Settings.VarType.Boolean, L["Afficher les métiers"], true,
		function()
			return Grid().professions
		end,
		function(value)
			Grid().professions = value and true or false
			GridChanged()
		end)
	Settings.CreateCheckbox(category, profSetting, Tip(L["Onglet « Comptes » de la grille : icônes des deux "
		.. "métiers devant le nom de chaque personnage (nom au survol). Réglage commun à tous vos personnages."]))

	local styleSetting = Settings.RegisterProxySetting(category, "POLYPODE_SUIVI_GRID_MAX_STYLE",
		Settings.VarType.String, L["Niveau maximum"], "epic",
		function()
			return MaxStyle()
		end,
		function(value)
			value = value == "sober" and "sober" or nil
			if Grid().maxStyle ~= value then
				Grid().maxStyle = value
				GridChanged()
			end
		end)
	Settings.CreateDropdown(category, styleSetting, function()
		local container = Settings.CreateControlTextContainer()
		container:Add("epic", L["Épique"])
		container:Add("sober", L["Sobre"])
		return container:GetData()
	end, Tip(L["Mise en avant des personnages au niveau maximum du jeu dans la grille. Épique : cadre doré, dragon "
		.. "d'élite devant le nom et lueur dorée. Sobre : cadre doré seul. Réglage commun à tous vos personnages."]))

	local countSetting = Settings.RegisterProxySetting(category, "POLYPODE_SUIVI_GRID_COUNT",
		Settings.VarType.Number, L["Nombre de colonnes de comptes"], AccountCount(),
		function()
			return AccountCount()
		end,
		function(value)
			value = math.floor(tonumber(value) or 1)
			if value ~= AccountCount() or not Grid().count then
				Grid().count = value
				GridChanged()
			end
		end)
	local sliderOptions = Settings.CreateSliderOptions(1, MAX_ACCOUNTS, 1)
	sliderOptions:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
		return tostring(math.floor(value))
	end)
	local countInit = Settings.CreateSlider(category, countSetting, sliderOptions, Tip(L["Onglet « Comptes » : "
		.. "nombre de colonnes de comptes WoW (10 au plus). Les personnages d'un compte sans colonne vont dans "
		.. "« Autres ». Réglage commun à tous vos personnages."]))

	for i = 1, MAX_ACCOUNTS do
		local setting = Settings.RegisterProxySetting(category, "POLYPODE_SUIVI_GRID_COLUMN" .. i,
			Settings.VarType.String, L["Colonne %d"]:format(i), "",
			function()
				return Grid().columns[i] or ""
			end,
			function(value)
				value = value or ""
				if (Grid().columns[i] or "") ~= value then
					Grid().columns[i] = value ~= "" and value or nil
					GridChanged()
				end
			end)
		local init = Settings.CreateDropdown(category, setting, function()
			local container = Settings.CreateControlTextContainer()
			container:Add("", L["Automatique"])
			for _, label in ipairs(AccountLabels()) do
				container:Add(label, label)
			end
			return container:GetData()
		end, Tip(L["Compte WoW (nommé dans Polypode) de la colonne %d de l'onglet « Comptes ». Automatique : le premier "
			.. "compte pas encore placé, par ordre alphabétique. Grisée au-delà du nombre de colonnes. Réglage commun à "
			.. "tous vos personnages."]:format(i)))
		if init and init.SetParentInitializer then
			init:SetParentInitializer(countInit, function()
				return i <= AccountCount()
			end)
		end
	end
	Settings.RegisterAddOnCategory(category)
	ns.gridSettingsCategory = category
end

-- SYNCHRO ------------------------------------------------------------------------------------

if P.RegisterMessageHandler then
	P.RegisterMessageHandler("SUIVIGRID", OnGridMessage)
	P.RegisterPeerCallback(function(sender)
		SendGrid(sender)
	end)
end
