-- Polypode Suivi: Suivi — suivi de l'équipe : grande chambre forte, écus, ressources, renommées, runes

local _, ns = ...
local P = Polypode -- dépendance obligatoire (## Dependencies: Polypode), chargée avant nous
local Font = P.Font or function(name) return name end -- police du thème Polypode (Polypode 2.36)
local L = ns.L

-- Infobulles : notions de clic en bleu (règle commune, P.ShowTooltip de Polypode 0.59.1), sinon
-- affichage simple.
local function ShowTooltip()
	if P.ShowTooltip then
		P.ShowTooltip()
	else
		GameTooltip:Show()
	end
end

-- PANNEAU ACTIVITÉS (bouton « Activités » en haut à droite, option activityMode) : les activités
-- de Midnight (ns.ACTIVITIES, Activities.lua, liste reprise de Plumber) par catégorie, avec à
-- droite de chaque ligne les personnages qui l'ont faite (vert) ou commencée (jaune) ; clic sur une
-- catégorie : la replier ou la déplier (à droite : en bleu, les personnages qui en ont fait toutes
-- les activités affichées ; infobulle : n/total par personnage), bouton « Tout replier » / « Tout déplier » comme pour les
-- campagnes (option collapsedCategories). Section A :
-- état par activité (q<id> / p<id> : 2 faite, 1 en cours ; c<id> : nombre de quêtes faites),
-- remise à zéro à la réinitialisation hebdomadaire (et quotidienne pour les activités daily).

-- PANNEAU CAMPAGNES (bouton « Campagnes », à gauche de « Activités », option campaignMode) : toutes
-- les campagnes de ns.CAMPAIGNS par extension (en cours d'abord), avec à droite trois colonnes
-- « Finie » (vert), « En cours » (jaune), « Pas commencée » (rouge) donnant un ou deux noms en
-- exemple (connectés d'abord, « +n » pour les autres) ; à droite de chaque extension, les
-- personnages qui en ont fini toutes les campagnes (sauf celles marquées restricted, que tous ne
-- peuvent pas faire), qui ne sont alors plus cités sur les lignes de ses campagnes ; clic sur une
-- extension : la replier (en-tête seul) ou la déplier, bouton « Tout replier » / « Tout déplier » à
-- droite de l'en-tête du panneau (option collapsedExpansions) ; infobulle = avancement de chacun (chapitres
-- faits / total, raison d'un blocage). Lu dans la section S.

-- PANNEAU QUÊTES (bouton « Quêtes », à gauche de « Campagnes », option questMode ; repris de
-- l'addon Polypode Quêtes, obsolète) : toutes les quêtes en cours chez au moins un des personnages
-- affichés (le personnage joué toujours compris), avec à droite quatre colonnes « Terminée ou à
-- prendre » (rouge), « En cours » (jaune), « Terminée » (vert), « Inconnu » (gris : journal jamais
-- reçu), un ou deux noms en exemple ; celles qui restent à prendre chez le plus de personnages
-- d'abord. Clic : ouvre la quête dans le journal (seulement si elle est dans celui du personnage
-- joué). Journaux échangés par Polypode (QLOG, P.GetCharacterQuests, prévenu par
-- P.RegisterQuestLogCallback, Polypode 0.58.0) et gardés ici (PolypodeSuiviQuests) : une quête
-- reste listée tant qu'un personnage l'a en cours, même déconnecté, jusqu'à son prochain journal.
-- « Terminée » : section Q, chaque client relève lui-même (C_QuestLog.IsQuestFlaggedCompleted)
-- lesquelles de ces quêtes son personnage a rendues.

-- Addon compagnon de Polypode, indépendant : bouton « Suivi » dans la barre de titre de la
-- fenêtre Polypode (P.AddTitleButton) et /poly suivi (P.RegisterSlashCommand). La fenêtre liste
-- les membres de l'équipe sélectionnée (leader en tête) avec un résumé par ligne ; le détail
-- est dans l'infobulle. Données, lues comme le « Résumé de l'extension » de Plumber :
--   V — grande chambre forte : progrès / seuil de chaque case (C_WeeklyRewards.GetActivities),
--       rangées R (raids), M (donjons), W (monde) ;
--   C — écus d'amélioration d'objet (monnaies, identifiants repris de Plumber, liste 12.0 ou 12.1) ;
--   R — ressources de Midnight possédées (monnaies c<id> et objets i<id>, liste reprise de Plumber) ;
--   F — renommées débloquées de l'extension (C_MajorFactions) ;
--   P — runes de pouvoir (arbre du résumé de l'extension de Midnight, C_Traits) : u = points non
--       dépensés, b = 1 si une rune est achetable (même calcul que Blizzard) ;
--   S — campagnes : chapitres faits / chapitres (C_CampaignInfo), liste ns.CAMPAIGNS (Activities.lua) ;
--   Q — quêtes rendues, parmi celles en cours chez un personnage connu (panneau Quêtes).
-- Le personnage joué est lu en direct ; les autres envoient leurs données par le message
-- SUIVI:token:nom-royaume:section:flag:k=v,k=v,... (flag N = premier fragment, + = suite ;
-- expéditeur vérifié), à chaque rencontre (P.RegisterPeerCallback) et 3 s après un changement
-- (seulement les sections modifiées). Toute API absente (ex. WoW Forever) laisse la section vide.
-- SAUVEGARDE : les données de chaque personnage (reçues, et celles du personnage joué) sont
-- gardées dans PolypodeSuiviData (fichier de compte), datées par section (heure serveur) ; la case
-- « Tous les personnages » (barre de titre de la fenêtre, option showAll) les liste toutes. Une
-- grande chambre forte datée d'avant la dernière réinitialisation hebdomadaire (mercredi matin,
-- C_DateAndTime.GetSecondsUntilWeeklyReset) est affichée remise à zéro.

local SEND_DELAY = 3 -- secondes : regroupe les rafales d'événements (monnaies, sacs)
local RUNES_SYSTEM_ID, RUNES_TREE_ID = 48, 1186 -- runes de pouvoir (Blizzard_MidnightLandingPage)

-- Rangées de la grande chambre forte : lettre, type Blizzard, libellé.
local VAULT_ROWS = {
	{ "R", "Raid", L["Raids"] },
	{ "M", "Activities", L["Donjons"] },
	{ "W", "World", L["Monde"] },
}

-- Écus, du plus haut au plus bas (Plumber, SharedData.lua).
local CRESTS_12_0 = { 3347, 3345, 3343, 3341, 3383 }
local CRESTS_12_1 = { 3446, 3445, 3444, 3443, 3442 }

-- Ressources de Midnight (Plumber, ResourceList.lua) : { "c" monnaie | "i" objet, identifiant }.
local RESOURCES = {
	{ "c", 3418 }, { "c", 3378 }, { "c", 3465 }, { "i", 273000 }, { "c", 3448 }, { "c", 3028 },
	{ "c", 3310 }, { "c", 3316 }, { "c", 3363 }, { "c", 3405 }, { "i", 242241 }, { "i", 246951 },
	{ "c", 3546 }, { "c", 3392 }, { "c", 2803 }, { "c", 3379 }, { "c", 3376 }, { "c", 3377 },
	{ "c", 1602 }, { "c", 1792 }, { "c", 2123 }, { "c", 2797 },
}

local SECTIONS = { "V", "C", "R", "F", "P", "A", "M", "W", "S", "Q", "H", "G", "K" }

-- Options par personnage (PolypodeSuiviDB, Options → AddOns → Polypode → Suivi).
local DEFAULTS = {
	showAll = false, -- tous les personnages sauvegardés au lieu de l'équipe sélectionnée
	playedSince = "all", -- seulement les personnages joués depuis (PLAYED_CHOICES) ; "all" = tous
	activityMode = false, -- panneau « Activités » au lieu du résumé
	campaignMode = false, -- panneau « Campagnes » au lieu du résumé
	questMode = false, -- panneau « Quêtes » au lieu du résumé (les trois panneaux s'excluent)
	showOldCampaigns = false, -- campagnes des extensions précédentes dans l'infobulle
	showFactions = false, -- renommées dans l'infobulle (inutile avec un seul compte Battle.net :
	-- elles y sont communes à tous les personnages)
	width = 620, height = 340, -- taille de la fenêtre (poignée de redimensionnement)
	groupByAccount = false, -- résumé regroupé par compte WoW (case « par compte », 2.25.0) ;
	-- collapsedAccounts = { [groupe] = true } : comptes repliés
	sortDesc = false, -- tri : ordre inverse (sortColumn : "name", id de colonne, ou nil = sans tri)
	-- collapsedExpansions = { [extension] = true } : extensions repliées du panneau « Campagnes » ;
	-- collapsedCategories = { [CategoryKey] = true } : catégories repliées du panneau « Activités »
}
local MIN_WIDTH, MIN_HEIGHT = 980, 200 -- barre de titre : Options, case, joués depuis, titre, Grille, Nouveau, Quêtes, Campagnes, Activités

-- Retail (interface >= 100000) : les panneaux « Activités » et « Campagnes » (Midnight, campagnes
-- de Mists of Pandaria à Midnight) n'existent pas sur WoW Forever (16001) : boutons masqués.
local IS_RETAIL = (tonumber((select(4, GetBuildInfo()))) or 0) >= 100000

local function SuiviSettings()
	return PolypodeSuiviDB or DEFAULTS
end

-- Mode solo de Polypode (0.54.0) : pas d'équipe, « Tous les personnages » est imposé.
local function IsSolo()
	return P.IsSoloMode ~= nil and P.IsSoloMode()
end

-- « Tous les personnages » en vigueur : l'option, ou le mode solo.
local function ShowAll()
	return SuiviSettings().showAll or IsSolo()
end

-- [nom-royaume] = { sections = { [section] = { [k] = v } }, at = date, times = { [section] = date } }
-- (dates = heure serveur). Remplacé à ADDON_LOADED par la table sauvegardée PolypodeSuiviData.
local received = {}

-- « Joués depuis » (option playedSince) : un personnage est retenu si ses dernières informations
-- (received[clé].at, envoyées par son client pendant qu'il est connecté) sont plus récentes que la
-- durée choisie ; le personnage joué l'est toujours, un personnage sans informations ne l'est
-- qu'avec « Tous ». { valeur, libellé, secondes (nil = tous) }.
-- (Fonctions rangées dans ns : le fichier frôle la limite de 200 variables locales de Lua.)
local PLAYED_CHOICES = {
	{ "day", L["1 jour"], 86400 }, { "week", L["1 semaine"], 7 * 86400 }, { "month", L["1 mois"], 30 * 86400 },
	{ "year", L["1 an"], 365 * 86400 }, { "all", L["Tous"] },
}

function ns.PlayedChoice()
	local value = SuiviSettings().playedSince
	for _, choice in ipairs(PLAYED_CHOICES) do
		if choice[1] == value then
			return choice
		end
	end
	return PLAYED_CHOICES[#PLAYED_CHOICES]
end

-- Garde les éléments { key } dont le personnage a été joué dans la durée choisie.
function ns.FilterPlayed(items)
	local limit = ns.PlayedChoice()[3]
	if not limit then
		return items
	end
	local now, own, kept = GetServerTime(), P.GetCharKey(), {}
	for _, item in ipairs(items) do
		local entry = received[item.key]
		if item.key == own or (entry and entry.at and now - entry.at <= limit) then
			kept[#kept + 1] = item
		end
	end
	return kept
end
local questLogs = {} -- = PolypodeSuiviQuests : [clé] = { ids = { [questID] = true }, at = heure serveur }
local lastSent = {} -- [section] = dernière chaîne envoyée aux clients connectés
local sendPending
local frame, listPanel
local settingsCategory -- catégorie « Suivi » du panneau d'options (BuildSettingsPanel)
local settingsPopup -- ses options pour la petite fenêtre du clic droit (P.ToggleOptionsPopup)

-- SAISON : extension de la saison affichée (C_SeasonInfo.GetCurrentDisplaySeasonExpansion) et
-- numéro de saison dans l'extension (C_DelvesUI.GetCurrentDelvesSeasonNumber, 0 hors saison).
-- Renvoie extension, numéro (nil si inconnu ou hors saison).
local function CurrentSeason()
	local expansion = C_SeasonInfo and C_SeasonInfo.GetCurrentDisplaySeasonExpansion
		and C_SeasonInfo.GetCurrentDisplaySeasonExpansion()
	local number = C_DelvesUI and C_DelvesUI.GetCurrentDelvesSeasonNumber
		and C_DelvesUI.GetCurrentDelvesSeasonNumber()
	return expansion, (number and number > 0) and number or nil
end

local function IsMidnight(expansion)
	return LE_EXPANSION_MIDNIGHT ~= nil and expansion == LE_EXPANSION_MIDNIGHT
end

-- Écus par saison de Midnight (12.0 = saison 1, 12.1 = saison 2, d'après Plumber qui change de
-- liste au patch 12.1). Saison inconnue : liste selon la version du client.
local CRESTS_BY_SEASON = { [1] = CRESTS_12_0, [2] = CRESTS_12_1 }

local function CrestIDs()
	local expansion, number = CurrentSeason()
	if IsMidnight(expansion) and number and CRESTS_BY_SEASON[number] then
		return CRESTS_BY_SEASON[number]
	end
	return (select(4, GetBuildInfo()) or 0) >= 120100 and CRESTS_12_1 or CRESTS_12_0
end

-- Charges du catalyseur par saison de Midnight (Plumber, SharedData.lua : CatalystCurrencyID ;
-- saison 2 = flux de mana de Chancrevenin). Relevées avec les ressources (section R).
local CATALYST_BY_SEASON = { [1] = 3378, [2] = 3465 }

local function CatalystID()
	local expansion, number = CurrentSeason()
	if IsMidnight(expansion) and number and CATALYST_BY_SEASON[number] then
		return CATALYST_BY_SEASON[number]
	end
	return (select(4, GetBuildInfo()) or 0) >= 120100 and CATALYST_BY_SEASON[2] or CATALYST_BY_SEASON[1]
end

-- « Midnight, saison 2 » (nom de l'extension traduit par le jeu), ou nil si inconnue.
local function SeasonText()
	local expansion, number = CurrentSeason()
	if not expansion then
		return nil
	end
	local name = _G["EXPANSION_NAME" .. expansion] or L["Extension %s"]:format(expansion)
	return number and L["%s, saison %d"]:format(name, number) or L["%s, hors saison"]:format(name)
end

-- Vrai si les listes reprises de Plumber (écus, activités) ne couvrent pas la saison en cours :
-- autre extension, ou saison de Midnight non prévue.
local function ListsOutdated()
	local expansion, number = CurrentSeason()
	if not expansion or not number then
		return false
	end
	if not IsMidnight(expansion) then
		return true
	end
	return not (CRESTS_BY_SEASON[number] and ns.ACTIVITIES_SEASONS and ns.ACTIVITIES_SEASONS[number])
end

local function CurrencyInfo(id)
	local info = C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo and C_CurrencyInfo.GetCurrencyInfo(id)
	if info and info.name and info.name ~= "" then
		return info
	end
end

-- LECTURE DU PERSONNAGE JOUÉ ------------------------------------------------------------

local function ReadVault()
	local data = {}
	local types = Enum and Enum.WeeklyRewardChestThresholdType
	if not (C_WeeklyRewards and C_WeeklyRewards.GetActivities and types) then
		return data
	end
	for _, row in ipairs(VAULT_ROWS) do
		local activityType = types[row[2]]
		local activities = activityType and C_WeeklyRewards.GetActivities(activityType)
		if activities then
			table.sort(activities, function(a, b)
				return (a.index or 0) < (b.index or 0)
			end)
			for i, activity in ipairs(activities) do
				data[row[1] .. i] = (activity.progress or 0) .. "/" .. (activity.threshold or 0)
			end
		end
	end
	return data
end

local function ReadCrests()
	local data = {}
	for _, id in ipairs(CrestIDs()) do
		local info = CurrencyInfo(id)
		if info then
			data[tostring(id)] = info.quantity or 0
		end
	end
	return data
end

local function ReadResources()
	local data = {}
	for _, resource in ipairs(RESOURCES) do
		local kind, id = resource[1], resource[2]
		local quantity
		if kind == "c" then
			local info = CurrencyInfo(id)
			quantity = info and info.quantity
		elseif C_Item and C_Item.GetItemCount then
			quantity = C_Item.GetItemCount(id, true, false, true, true)
		end
		if quantity and quantity > 0 then
			data[kind .. id] = quantity
		end
	end
	return data
end

local function ReadFactions()
	local data = {}
	if not (C_MajorFactions and C_MajorFactions.GetMajorFactionIDs and C_MajorFactions.GetMajorFactionData) then
		return data
	end
	local expansion = GetClientDisplayExpansionLevel and GetClientDisplayExpansionLevel()
	for _, id in ipairs(C_MajorFactions.GetMajorFactionIDs(expansion) or {}) do
		local faction = C_MajorFactions.GetMajorFactionData(id)
		if faction and faction.isUnlocked and faction.renownLevel then
			data[tostring(id)] = faction.renownLevel
		end
	end
	return data
end

-- Vrai si une rune est achetable (repris de Blizzard_MidnightLandingPage : CanPurchaseRuneOfPower).
local function CanPurchaseRune(configID, unspent)
	if unspent == 0 then
		return false
	end
	for _, nodeID in ipairs(C_Traits.GetTreeNodes(RUNES_TREE_ID) or {}) do
		local nodeCosts = C_Traits.GetNodeCost(configID, nodeID)
		local canAfford = (#nodeCosts == 0) or (unspent >= nodeCosts[1].amount)
		if canAfford then
			local nodeInfo = C_Traits.GetNodeInfo(configID, nodeID)
			if nodeInfo and nodeInfo.entryIDs then
				for _, entryID in ipairs(nodeInfo.entryIDs) do
					if C_Traits.CanPurchaseRank(configID, nodeID, entryID) then
						return true
					end
				end
			end
		end
	end
	return false
end

local function ReadRunes()
	local data = {}
	if not (C_Traits and C_Traits.GetConfigIDBySystemID and C_Traits.GetTreeCurrencyInfo) then
		return data
	end
	local configID = C_Traits.GetConfigIDBySystemID(RUNES_SYSTEM_ID)
	if not configID then
		return data
	end
	local currencies = C_Traits.GetTreeCurrencyInfo(configID, RUNES_TREE_ID, false)
	local unspent = currencies and currencies[1] and currencies[1].quantity
	if unspent then
		data.u = unspent
		data.b = CanPurchaseRune(configID, unspent) and 1 or 0
	end
	return data
end

-- HÉRITAGE (WoW Forever, section H) : système bâti par Blizzard sur des API existantes
-- (Blizzard_LegacySystem) : points gagnés = renom de la faction LEGACY_REWARD_TRACK_FACTION_ID
-- (compte), dépensés par personnage dans trois arbres de talents C_Traits, défis = hauts faits.
-- e = points gagnés, m = maximum, u = à dépenser, x = plafond par personnage, s<arbre> = points
-- dépensés dans l'arbre, d / t = défis faits / total. Vide hors Forever (constantes absentes).
local function LegacyTrees()
	local consts = Constants and Constants.LegacyConsts
	if not consts then
		return nil
	end
	return {
		{ id = consts.LEGACY_TREE_PROFESSIONS_ID, name = LEGACY_TREE_PROFESSIONS or L["Métiers"] },
		{ id = consts.LEGACY_TREE_ADVENTURE_ID, name = LEGACY_TREE_ADVENTURE or L["Aventure"] },
		{ id = consts.LEGACY_TREE_PROGRESSION_ID, name = LEGACY_TREE_PROGRESSION or L["Progression"] },
	}, consts
end

local function ReadLegacy()
	local data = {}
	local trees, consts = LegacyTrees()
	if not trees then
		return data
	end
	if C_MajorFactions and C_MajorFactions.GetCurrentRenownLevel then
		data.e = C_MajorFactions.GetCurrentRenownLevel(consts.LEGACY_REWARD_TRACK_FACTION_ID)
	end
	if C_Traits and C_Traits.GetMaxAvailableTraitCurrency then
		data.m = C_Traits.GetMaxAvailableTraitCurrency(consts.LEGACY_POINTS_TRAIT_CURRENCY_ID, false)
	end
	if C_Traits and C_Traits.GetConfigIDByTreeID and C_Traits.GetTreeCurrencyInfo then
		for _, tree in ipairs(trees) do
			local configID = tree.id and C_Traits.GetConfigIDByTreeID(tree.id)
			local info = configID and C_Traits.GetTreeCurrencyInfo(configID, tree.id, false)
			info = info and info[1]
			if info then
				-- Monnaie commune aux trois arbres : à dépenser et plafond lus sur n'importe lequel.
				data.u = info.quantity
				data.x = info.maxQuantity
				data["s" .. tree.id] = info.spentInTree or 0
			end
		end
	end
	-- Défis : sur Forever, toutes les catégories de hauts faits sont des défis d'Héritage (comme
	-- LegacyChallengesPageMixin:GenerateDataProvider).
	if GetCategoryList and GetCategoryNumAchievements then
		local done, total = 0, 0
		for _, categoryID in ipairs(GetCategoryList() or {}) do
			local count, completed = GetCategoryNumAchievements(categoryID)
			total = total + (count or 0)
			done = done + (completed or 0)
		end
		if total > 0 then
			data.d, data.t = done, total
		end
	end
	-- Choix dans les arbres (n<nodeID>, Legacy.lua).
	if ns.ReadLegacyNodes then
		ns.ReadLegacyNodes(data)
	end
	return data
end

-- Points d'Héritage dépensés par le personnage (somme des arbres de la section H), ou nil.
local function LegacySpent(legacy)
	if not legacy then
		return nil
	end
	local spent
	for k, v in pairs(legacy) do
		if k:match("^s%d+$") then
			spent = (spent or 0) + (tonumber(v) or 0)
		end
	end
	return spent
end

-- Les points d'Héritage gagnés sont communs au compte Battle.net, mais chaque personnage n'a noté que
-- ceux de sa dernière connexion : total = celui du personnage du compte (jeton de Polypode) qui en a
-- le plus (2.25.0). ns.LegacyTotals() : { [jeton] = { e = gagnés, x = utilisables } }.
function ns.LegacyToken(key)
	local entry = P.GetCharacter(key)
	return entry and entry.token or (key == P.GetCharKey() and P.GetTeamToken()) or nil
end

-- Section d'un personnage avec les points gagnés de son compte (copie : la donnée enregistrée reste
-- intacte) ; inchangée si le compte ou l'Héritage est inconnu.
function ns.WithAccountLegacy(key, sections, totals)
	local legacy = sections and sections.H
	local token = ns.LegacyToken(key)
	local total = token and totals[token]
	if not (legacy and legacy.e and total) then
		return sections
	end
	local copy, legacyCopy = {}, {}
	for name, data in pairs(sections) do
		copy[name] = data
	end
	for k, v in pairs(legacy) do
		legacyCopy[k] = v
	end
	legacyCopy.e, legacyCopy.x = total.e, total.x
	local spent = LegacySpent(legacy)
	legacyCopy.u = spent and math.max(0, total.x - spent) or legacy.u
	copy.H = legacyCopy
	return copy
end

-- Clé d'une activité dans la section A.
local function EntryKey(entry)
	if entry.q then
		return "q" .. entry.q
	elseif entry.pool then
		return "p" .. entry.pool[1]
	end
	return "c" .. entry.count[1]
end

-- Clés des activités quotidiennes (remises à zéro chaque jour).
local DAILY_KEYS = {}
for _, category in ipairs(ns.ACTIVITIES or {}) do
	for _, entry in ipairs(category.entries) do
		if entry.daily then
			DAILY_KEYS[EntryKey(entry)] = true
		end
	end
end

-- Clés et quêtes de la liste fixe (le reste de la section A = quêtes dynamiques de la carte).
local FIXED_KEYS, FIXED_QUESTS = {}, {}
for _, category in ipairs(ns.ACTIVITIES or {}) do
	for _, entry in ipairs(category.entries) do
		FIXED_KEYS[EntryKey(entry)] = true
		for _, questID in ipairs(entry.q and { entry.q } or entry.pool or entry.count) do
			FIXED_QUESTS[questID] = true
		end
	end
end

-- Nom de repli des quêtes de carte connues (ns.MAP_QUESTS).
local MAP_QUEST_NAMES = {}
for _, entry in ipairs(ns.MAP_QUESTS or {}) do
	MAP_QUEST_NAMES[entry.q] = entry.name
end

-- Types de quêtes montrés par Plumber dans une catégorie de carte (répétable, méta, mission).
local function IsShownClassification(questID, info)
	local classes = Enum and Enum.QuestClassification
	if not classes then
		return false
	end
	local classification = (info and info.questClassification)
		or (C_QuestInfoSystem and C_QuestInfoSystem.GetQuestClassification
			and C_QuestInfoSystem.GetQuestClassification(questID))
	return classification ~= nil and (classification == classes.Recurring or classification == classes.Meta
		or classification == classes.Calling)
end

local function WeeklyResetTime()
	local untilNext = C_DateAndTime and C_DateAndTime.GetSecondsUntilWeeklyReset
		and C_DateAndTime.GetSecondsUntilWeeklyReset()
	return untilNext and GetServerTime() + untilNext - 7 * 24 * 3600
end

-- Quêtes dynamiques de la carte (ns.DYNAMIC_MAP) pour le personnage joué : proposées sur la carte,
-- ou de ns.MAP_QUESTS en cours (ou always), ou vues cette semaine (PolypodeSuiviDB.dynamicSeen :
-- une quête faite disparaît de la carte mais doit rester suivie jusqu'à la réinitialisation).
-- Renvoie { [questID] = true }.
-- Demande des lignes de quêtes de la carte au serveur : au plus une par minute (chaque demande
-- déclenche des rafales de QUEST_DATA_LOAD_RESULT ; à chaque relevé, elle faisait boucler la fenêtre).
-- État de session des garde-fous de performance (une seule table : limite de 200 variables locales).
local throttle = {
	questLinesInterval = 60, -- secondes entre deux demandes des lignes de quêtes
	questLinesAt = nil, -- GetTime() de la dernière demande
	ownDuration = 1, -- secondes de validité du relevé du personnage joué
	own = nil, ownAt = nil, -- relevé gardé et son GetTime()
	titleDelay = 0.5, -- secondes avant le rafraîchissement d'une rafale de titres
	titlePending = false,
}

local function DynamicQuestIDs()
	local ids = {}
	local map = ns.DYNAMIC_MAP
	if map and C_QuestLine and C_QuestLine.GetAvailableQuestLines then
		local now = GetTime()
		if C_QuestLine.RequestQuestLinesForMap
			and (not throttle.questLinesAt or now - throttle.questLinesAt >= throttle.questLinesInterval) then
			throttle.questLinesAt = now
			C_QuestLine.RequestQuestLinesForMap(map)
		end
		local sources = { C_QuestLine.GetAvailableQuestLines(map) or {} }
		if C_TaskQuest and C_TaskQuest.GetQuestsOnMap then
			sources[2] = C_TaskQuest.GetQuestsOnMap(map) or {}
		end
		for _, source in ipairs(sources) do
			for _, info in ipairs(source) do
				local questID = info.questID
				if questID and not info.isHidden and (info.startMapID or info.mapID) == map
					and not FIXED_QUESTS[questID] and IsShownClassification(questID, info) then
					ids[questID] = true
				end
			end
		end
	end
	for _, entry in ipairs(ns.MAP_QUESTS or {}) do
		if entry.always or (C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(entry.q)) then
			ids[entry.q] = true
		end
	end
	local settings = PolypodeSuiviDB
	if settings then
		settings.dynamicSeen = settings.dynamicSeen or {}
		local seen, reset = settings.dynamicSeen, WeeklyResetTime()
		for questID, at in pairs(seen) do
			if reset and at < reset then
				seen[questID] = nil
			else
				ids[questID] = true
			end
		end
		for questID in pairs(ids) do
			seen[questID] = seen[questID] or GetServerTime()
		end
	end
	return ids
end

local function QuestDone(questID, accountwide)
	if accountwide and C_QuestLog.IsQuestFlaggedCompletedOnAccount then
		return C_QuestLog.IsQuestFlaggedCompletedOnAccount(questID)
	end
	return C_QuestLog.IsQuestFlaggedCompleted(questID)
end

local function ReadActivities()
	local data = {}
	if not (C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted) then
		return data
	end
	for _, category in ipairs(ns.ACTIVITIES or {}) do
		for _, entry in ipairs(category.entries) do
			local state = 0
			if entry.count then
				for _, questID in ipairs(entry.count) do
					if QuestDone(questID, entry.accountwide) then
						state = state + 1
					end
				end
			else
				for _, questID in ipairs(entry.q and { entry.q } or entry.pool) do
					if QuestDone(questID, entry.accountwide) then
						state = 2
						break
					elseif C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(questID) then
						state = 1
					end
				end
			end
			if state > 0 then
				data[EntryKey(entry)] = state
			end
		end
	end
	-- Quêtes dynamiques de la carte (catégorie « Lune-d'Argent »).
	for questID in pairs(DynamicQuestIDs()) do
		local state = QuestDone(questID) and 2 or (C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(questID) and 1) or 0
		if state > 0 then
			data["q" .. questID] = state
		end
	end
	return data
end

-- COURRIER (section M) : n = 1 si courrier non lu (HasNewMail, lisible à tout moment) ; relevé de
-- la boîte aux lettres, seulement quand elle est ouverte (MAIL_INBOX_UPDATE, comme Altoholic) :
-- u non lus, t total, x expiration la plus proche (heure serveur), s date du relevé. Relevé gardé
-- par personnage (PolypodeSuiviDB.mailScan).
local MAIL_WARNING = 3 * 24 * 3600 -- expiration à moins de 3 jours : signalée en rouge

-- SEMAINE (section W) : ce qui a été fait cette semaine, remis à zéro à la réinitialisation.
--   t1 / t2 / t3 — traques faites en Normal / Difficile / Cauchemar (ns.PREY_QUESTS, Plumber) ;
--   d<palier> — gouffres (et activités du monde : palier 1) par palier
--               (C_WeeklyRewards.GetSortedProgressForActivity, rangée Monde de la chambre forte) ;
--   h / m / p — donjons héroïques / mythiques / mythiques+ (C_WeeklyRewards.GetNumCompletedDungeonRuns),
--   k — niveaux des clés mythiques+ terminées, « 12.10.8 » (C_MythicPlus.GetRunHistory) ;
--   r<difficulté> — boss de raid tués par difficulté (DifficultyID : 17 LFR, 14 normal, 15
--                   héroïque, 16 mythique ; GetSortedProgressForActivity, rangée Raids).
--   n / f — donjons normaux / avec suivants, comptés par Polypode Suivi à l'ENTRÉE (aucune API ne
--           les suit : ils ne comptent pas pour la chambre forte), PolypodeSuiviDB.dungeonEntries.
--   x<genre><instanceID>-<difficulté> — exploration : entrées de la semaine dans chaque instance
--           (genre g gouffre, d donjon, r raid ; nom retrouvé par GetRealZoneText(instanceID)),
--           notées à l'ENTRÉE, PolypodeSuiviDB.dungeonEntries.visits.

-- Difficultés de donjon comptées à l'entrée : 1 normal, 205 avec suivants.
local COUNTED_DUNGEON_DIFFICULTIES = { [1] = "n", [205] = "f" }
local DELVE_DIFFICULTY = 208 -- gouffres (instance de type « scenario »)
local REENTRY_DELAY = 2 * 3600 -- même instance dans les 2 h (reload, déconnexion) : pas recomptée

-- Compteurs de la semaine du personnage joué, remis à zéro après la réinitialisation hebdomadaire.
local function DungeonEntries()
	local settings = PolypodeSuiviDB
	if not settings then
		return nil
	end
	local entries = settings.dungeonEntries
	local reset = WeeklyResetTime()
	if not entries or (reset and (entries.since or 0) < reset) then
		entries = { n = 0, f = 0, since = GetServerTime() }
		settings.dungeonEntries = entries
	end
	entries.visits = entries.visits or {} -- { ["d2811-1"] = { n = entrées, at = dernière } }
	return entries
end

-- Entrée dans une instance (PLAYER_ENTERING_WORLD) : notée dans l'exploration si c'est un gouffre,
-- un donjon ou un raid, et +1 au compteur si c'est un donjon normal ou avec suivants ; un retour
-- dans la même instance (même difficulté) dans les 2 h n'est pas recompté.
local function CountDungeonEntry()
	if not GetInstanceInfo then
		return
	end
	local _, instanceType, difficultyID, _, _, _, _, instanceID = GetInstanceInfo()
	local kind = (instanceType == "party" and "d") or (instanceType == "raid" and "r")
		or (instanceType == "scenario" and difficultyID == DELVE_DIFFICULTY and "g")
	local entries = kind and instanceID and DungeonEntries()
	if not entries then
		return
	end
	local now = GetServerTime()
	local visitKey = kind .. instanceID .. "-" .. (difficultyID or 0)
	local visit = entries.visits[visitKey]
	if visit and now - visit.at < REENTRY_DELAY then
		visit.at = now
		return
	end
	entries.visits[visitKey] = { n = (visit and visit.n or 0) + 1, at = now }
	local key = kind == "d" and COUNTED_DUNGEON_DIFFICULTIES[difficultyID]
	if key then
		entries[key] = (entries[key] or 0) + 1
	end
end

local function ReadWeekly()
	local data = {}
	if ns.PREY_QUESTS and C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then
		local counts = { 0, 0, 0 }
		for questID, difficulty in pairs(ns.PREY_QUESTS) do
			if counts[difficulty] and C_QuestLog.IsQuestFlaggedCompleted(questID) then
				counts[difficulty] = counts[difficulty] + 1
			end
		end
		for difficulty = 1, 3 do
			if counts[difficulty] > 0 then
				data["t" .. difficulty] = counts[difficulty]
			end
		end
	end
	local types = Enum and Enum.WeeklyRewardChestThresholdType
	local sorted = C_WeeklyRewards and C_WeeklyRewards.GetSortedProgressForActivity
	if types and sorted then
		for prefix, activityType in pairs({ d = types.World, r = types.Raid }) do
			for _, progress in ipairs(sorted(activityType, prefix == "d") or {}) do
				if progress.difficulty and progress.numPoints and progress.numPoints > 0 then
					data[prefix .. progress.difficulty] = progress.numPoints
				end
			end
		end
	end
	if C_WeeklyRewards and C_WeeklyRewards.GetNumCompletedDungeonRuns then
		local heroic, mythic, mythicPlus = C_WeeklyRewards.GetNumCompletedDungeonRuns()
		data.h = (heroic or 0) > 0 and heroic or nil
		data.m = (mythic or 0) > 0 and mythic or nil
		data.p = (mythicPlus or 0) > 0 and mythicPlus or nil
	end
	local entries = DungeonEntries()
	if entries then
		data.n = (entries.n or 0) > 0 and entries.n or nil
		data.f = (entries.f or 0) > 0 and entries.f or nil
		for visitKey, visit in pairs(entries.visits) do
			data["x" .. visitKey] = visit.n
		end
	end
	if C_MythicPlus and C_MythicPlus.GetRunHistory then
		local levels = {}
		for _, run in ipairs(C_MythicPlus.GetRunHistory(false, true) or {}) do
			if run.completed and run.level then
				levels[#levels + 1] = run.level
			end
		end
		table.sort(levels, function(a, b)
			return a > b
		end)
		if #levels > 0 then
			data.k = table.concat(levels, ".")
		end
	end
	return data
end

local function ScanMailbox()
	if not (GetInboxNumItems and GetInboxHeaderInfo and PolypodeSuiviDB) then
		return
	end
	local shown, total = GetInboxNumItems()
	local unread, expires = 0, nil
	for i = 1, shown or 0 do
		local _, _, _, _, _, _, daysLeft, _, wasRead = GetInboxHeaderInfo(i)
		if not wasRead then
			unread = unread + 1
		end
		if daysLeft then
			local at = GetServerTime() + math.floor(daysLeft * 24 * 3600)
			if not expires or at < expires then
				expires = at
			end
		end
	end
	PolypodeSuiviDB.mailScan = { u = unread, t = total or shown or 0, x = expires, s = GetServerTime() }
end

local function ReadMail()
	local data = { n = (HasNewMail and HasNewMail()) and 1 or 0 }
	local scan = PolypodeSuiviDB and PolypodeSuiviDB.mailScan
	if scan then
		data.u, data.t, data.x, data.s = scan.u, scan.t, scan.x, scan.s
	end
	return data
end

-- CAMPAGNES (section S) : <campaignID> = « chapitres faits/chapitres », pour les campagnes de
-- ns.CAMPAIGNS (une variante par entrée, CampaignVariant) et celles proposées au personnage hors
-- liste (C_CampaignInfo.GetAvailableCampaigns). Chapitre = suite de quêtes : fait si la suite est
-- terminée (C_QuestLine.IsComplete, comme Blizzard : CampaignChapterMixin), si sa quête de
-- récompense l'est, ou s'il précède le chapitre en cours ; campagne terminée : tous ses chapitres.
-- Les campagnes des extensions précédentes ne sont envoyées que commencées (message plus court).
local knownList, knownByID

-- Campagnes de ns.CAMPAIGNS, dans l'ordre : { { entry = } }, et [identifiant de variante] = entrée.
local function KnownCampaigns()
	if not knownList then
		knownList, knownByID = {}, {}
		for _, entry in ipairs(ns.CAMPAIGNS or {}) do
			knownList[#knownList + 1] = { entry = entry }
			for _, id in ipairs(entry.ids) do
				knownByID[id] = entry
			end
		end
	end
	return knownList, knownByID
end

-- Chapitres faits et nombre de chapitres d'une campagne, ou nil si elle n'en a pas.
local function CampaignChapters(campaignID)
	local chapterIDs = C_CampaignInfo.GetChapterIDs and C_CampaignInfo.GetChapterIDs(campaignID)
	if not chapterIDs or #chapterIDs == 0 then
		return nil
	end
	local total = #chapterIDs
	local states = Enum and Enum.CampaignState
	if states and C_CampaignInfo.GetState and C_CampaignInfo.GetState(campaignID) == states.Complete then
		return total, total
	end
	local current = C_CampaignInfo.GetCurrentChapterID and C_CampaignInfo.GetCurrentChapterID(campaignID)
	local currentIndex
	for i, chapterID in ipairs(chapterIDs) do
		if chapterID == current then
			currentIndex = i
		end
	end
	local done = 0
	for i, chapterID in ipairs(chapterIDs) do
		local info = C_CampaignInfo.GetCampaignChapterInfo and C_CampaignInfo.GetCampaignChapterInfo(chapterID)
		local rewardQuestID = info and info.rewardQuestID
		if (C_QuestLine and C_QuestLine.IsComplete and C_QuestLine.IsComplete(chapterID))
			or (rewardQuestID and rewardQuestID > 0 and C_QuestLog.IsQuestFlaggedCompleted(rewardQuestID))
			or (currentIndex and i < currentIndex) then
			done = done + 1
		end
	end
	return done, total
end

-- Variante d'une campagne suivie par le personnage joué : la première qui lui est ouverte (état
-- autre que « invalide » : bonne faction, bonne congrégation, bonne classe...), sinon celle où il
-- a fait le plus de chapitres. Renvoie identifiant, faits, total (nil si aucune n'a de chapitres).
local function CampaignVariant(entry)
	local states = Enum and Enum.CampaignState
	local bestID, bestDone, bestTotal
	for _, id in ipairs(entry.ids) do
		local done, total = CampaignChapters(id)
		if total then
			local open = states and C_CampaignInfo.GetState and C_CampaignInfo.GetState(id) ~= states.Invalid
			if open then
				return id, done, total
			end
			if not bestID or done > bestDone then
				bestID, bestDone, bestTotal = id, done, total
			end
		end
	end
	return bestID, bestDone, bestTotal
end

-- Valeur « faits/total » d'une entrée de ns.CAMPAIGNS dans la section S d'un personnage (première
-- variante présente) : identifiant, valeur ; nil si absente.
local function CampaignValue(campaigns, entry)
	for _, id in ipairs(entry.ids) do
		local value = campaigns and campaigns[tostring(id)]
		if value then
			return id, value
		end
	end
end

-- Raison du blocage d'une campagne bloquée (C_CampaignInfo.GetFailureReason, texte du jeu), prête
-- à envoyer : sans « , » ni « ~ » (séparateurs de la section) ni « | » (codes de chat), coupée à
-- FAILURE_MAX_BYTES octets sans couper une lettre accentuée ; nil si la campagne n'est pas bloquée.
local FAILURE_MAX_BYTES = 160

local function CampaignFailureText(id)
	local states = Enum and Enum.CampaignState
	if not (states and C_CampaignInfo.GetState and C_CampaignInfo.GetState(id) == states.Stalled
		and C_CampaignInfo.GetFailureReason) then
		return nil
	end
	local failure = C_CampaignInfo.GetFailureReason(id)
	local text = type(failure) == "table" and failure.text
	if type(text) ~= "string" or text == "" then
		return nil
	end
	text = text:gsub("[,~]", ";"):gsub("|", "")
	if #text > FAILURE_MAX_BYTES then
		text = text:sub(1, FAILURE_MAX_BYTES):gsub("[\192-\255][\128-\191]*$", "") .. "…"
	end
	return text
end

local function ReadCampaigns()
	local data = {}
	if not (C_CampaignInfo and C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted) then
		return data
	end
	local current = GetClientDisplayExpansionLevel and GetClientDisplayExpansionLevel()
	local known, byID = KnownCampaigns()
	for _, campaign in ipairs(known) do
		local id, done, total = CampaignVariant(campaign.entry)
		if total and (done > 0 or campaign.entry.expansion == current) then
			local failure = done < total and CampaignFailureText(id)
			data[tostring(id)] = done .. "/" .. total .. (failure and ("~" .. failure) or "")
		end
	end
	for _, id in ipairs(C_CampaignInfo.GetAvailableCampaigns and C_CampaignInfo.GetAvailableCampaigns() or {}) do
		if not byID[id] then
			local done, total = CampaignChapters(id)
			if total then
				data[tostring(id)] = done .. "/" .. total
			end
		end
	end
	return data
end

-- Nom traduit d'une campagne (repli : nom de la liste, puis numéro).
local function CampaignName(id, entry)
	local info = C_CampaignInfo and C_CampaignInfo.GetCampaignInfo and C_CampaignInfo.GetCampaignInfo(id)
	return (info and info.name ~= "" and info.name) or (entry and entry.name) or L["Campagne n° %s"]:format(id)
end

-- Raison du blocage d'une valeur de la section S (« faits/total~raison »), ou nil.
local function CampaignFailure(value)
	local text = tostring(value or ""):match("^%d+/%d+~(.+)$")
	return text
end

-- « faits/total » coloré : vert si terminée, gris si pas commencée.
local function CampaignProgressText(value)
	local done, total = tostring(value or ""):match("^(%d+)/(%d+)")
	if not done then
		return nil
	end
	done, total = tonumber(done), tonumber(total)
	local color = (done >= total and "|cff40ff40") or (done == 0 and "|cff999999") or "|cffffffff"
	return color .. done .. "/" .. total .. "|r"
end

-- RELEVÉ DES CAMPAGNES DU JEU (/poly suivi scan), réservé à l'auteur de l'addon : sert à mettre
-- à jour ns.CAMPAIGNS hors ligne. Parcourt les identifiants de campagne 1 à SCAN_MAX_ID
-- (C_CampaignInfo.GetCampaignInfo répond même pour une campagne jamais commencée) et écrit dans
-- PolypodeSuiviScan (fichier de compte, écrit au /reload ou à la déconnexion) : chaque campagne
-- (champs de CampaignInfo, état et chapitre en cours pour ce personnage) avec ses chapitres (champs
-- de CampaignChapterInfo ; complete = suite de quêtes terminée pour ce personnage), et la raison
-- d'un blocage (GetFailureReason). Auteur reconnu au hash de son BattleTag (P.GetTeamToken, Polypode), jamais en clair :
-- pour les autres, la commande n'existe pas (« scan » ouvre la fenêtre comme /poly suivi).
local OWNER_TOKEN = "00d565dd"
local SCAN_MAX_ID = 1500

local function IsOwner()
	return P.GetTeamToken ~= nil and P.GetTeamToken() == OWNER_TOKEN
end
ns.IsOwner = IsOwner -- relevé du camping (Camp.lua, WoW Forever)

-- Copie des champs simples (texte, nombre, booléen) d'une table renvoyée par l'API.
local function PlainFields(info)
	local copy = {}
	for k, v in pairs(info or {}) do
		local kind = type(v)
		if kind == "string" or kind == "number" or kind == "boolean" then
			copy[k] = v
		end
	end
	return copy
end

local function ScanCampaigns()
	if not (C_CampaignInfo and C_CampaignInfo.GetCampaignInfo) then
		UIErrorsFrame:AddMessage("Polypode Suivi : API des campagnes absente.", 1, 0.5, 0)
		return
	end
	local version, build, _, toc = GetBuildInfo()
	local scan = { at = GetServerTime(), version = version, build = build, toc = toc, locale = GetLocale(),
		char = P.GetCharKey(), maxID = SCAN_MAX_ID, campaigns = {} }
	local count, highest = 0, 0
	for id = 1, SCAN_MAX_ID do
		local ok, info = pcall(C_CampaignInfo.GetCampaignInfo, id)
		if ok and info and info.name and info.name ~= "" then
			local campaign = PlainFields(info)
			campaign.state = C_CampaignInfo.GetState and C_CampaignInfo.GetState(id)
			campaign.currentChapter = C_CampaignInfo.GetCurrentChapterID and C_CampaignInfo.GetCurrentChapterID(id)
			local failure = C_CampaignInfo.GetFailureReason and C_CampaignInfo.GetFailureReason(id)
			campaign.failure = type(failure) == "table" and PlainFields(failure) or failure
			campaign.chapters = {}
			for _, chapterID in ipairs(C_CampaignInfo.GetChapterIDs and C_CampaignInfo.GetChapterIDs(id) or {}) do
				local chapter = PlainFields(C_CampaignInfo.GetCampaignChapterInfo
					and C_CampaignInfo.GetCampaignChapterInfo(chapterID))
				chapter.id = chapterID
				if chapter.rewardQuestID and chapter.rewardQuestID > 0 then
					chapter.done = C_QuestLog.IsQuestFlaggedCompleted(chapter.rewardQuestID) or nil
				end
				chapter.complete = C_QuestLine and C_QuestLine.IsComplete and C_QuestLine.IsComplete(chapterID) or nil
				campaign.chapters[#campaign.chapters + 1] = chapter
			end
			scan.campaigns[id] = campaign
			count, highest = count + 1, id
		end
	end
	PolypodeSuiviScan = scan
	-- Pas de print() (convention Polypode) : message à l'écran, détail en mode debug.
	UIErrorsFrame:AddMessage(string.format("Polypode Suivi : %d campagnes relevées. Faites /reload pour écrire "
		.. "le fichier.", count), 0.2, 1, 0.6)
	if P.Debug then
		P.Debug(string.format("Relevé des campagnes : %d trouvées, identifiant le plus haut %d sur %d parcourus.",
			count, highest, SCAN_MAX_ID))
	end
end

-- CAMPAGNES INCONNUES (auteur seulement) : campagnes présentes dans le jeu mais ni dans
-- ns.CAMPAIGNS ni dans ns.CAMPAIGNS_IGNORED (nouveau patch). Cherchées une fois par session, à la
-- première ouverture de la fenêtre ; elles font apparaître le bouton « Nouveau » (clignotant
-- rouge) à gauche de « Activités », dont le clic lance le relevé (ScanCampaigns).
local unknownCampaigns -- { { id =, name = } }, nil tant que pas cherchées
local scanDone = false -- relevé fait pendant cette session (bouton : « faites /reload »)

local function UnknownCampaigns()
	if unknownCampaigns then
		return unknownCampaigns
	end
	if not (IsOwner() and C_CampaignInfo and C_CampaignInfo.GetCampaignInfo) then
		return {} -- BattleTag pas encore connu : cherché à la prochaine ouverture
	end
	local _, byID = KnownCampaigns()
	local ignored = {}
	for _, id in ipairs(ns.CAMPAIGNS_IGNORED or {}) do
		ignored[id] = true
	end
	unknownCampaigns = {}
	for id = 1, SCAN_MAX_ID do
		if not byID[id] and not ignored[id] then
			local ok, info = pcall(C_CampaignInfo.GetCampaignInfo, id)
			if ok and info and info.name and info.name ~= "" then
				unknownCampaigns[#unknownCampaigns + 1] = { id = id, name = info.name }
			end
		end
	end
	return unknownCampaigns
end

-- Relevé déjà écrit (session précédente, après /reload) : PolypodeSuiviScan fait sur ce build et
-- contenant toutes les campagnes inconnues. Reste la consolidation hors ligne (Activities.lua).
local function ScanWritten()
	local scan = PolypodeSuiviScan
	if type(scan) ~= "table" or type(scan.campaigns) ~= "table" or scan.build ~= select(2, GetBuildInfo()) then
		return false
	end
	for _, campaign in ipairs(UnknownCampaigns()) do
		if not scan.campaigns[campaign.id] then
			return false
		end
	end
	return true
end

-- Demande à copier pour Claude après le relevé : fenêtre avec le texte sélectionné (Ctrl+C), remis
-- tel quel si on le modifie. Avant le /reload (relevé de cette session), elle le rappelle.
local SCAN_PROMPT_POPUP = "POLYPODE_SUIVI_SCAN_PROMPT"

local function ScanPromptText()
	local version, build = GetBuildInfo()
	local ids = {}
	for _, campaign in ipairs(UnknownCampaigns()) do
		ids[#ids + 1] = campaign.id .. " (" .. campaign.name .. ")"
	end
	return string.format("Polypode Suivi : relevé des campagnes fait sur le patch %s (build %s). "
		.. "Nouvelles campagnes : %s. Consolide la liste des campagnes (Activities.lua) d'après "
		.. "PolypodeSuiviScan, puis version, commit et push.", version, build, table.concat(ids, ", "))
end

local function ScanPromptEditBox(popup)
	return popup.GetEditBox and popup:GetEditBox() or popup.editBox
end

StaticPopupDialogs[SCAN_PROMPT_POPUP] = {
	text = "%s",
	button1 = "Fermer",
	hasEditBox = true,
	editBoxWidth = 360,
	maxLetters = 0,
	OnShow = function(self)
		local editBox = ScanPromptEditBox(self)
		editBox:SetText(ScanPromptText())
		editBox:HighlightText()
		editBox:SetFocus()
	end,
	EditBoxOnTextChanged = function(editBox)
		local text = ScanPromptText()
		if editBox:GetText() ~= text then
			editBox:SetText(text)
			editBox:HighlightText()
		end
	end,
	EditBoxOnEnterPressed = function(editBox)
		editBox:GetParent():Hide()
	end,
	EditBoxOnEscapePressed = function(editBox)
		editBox:GetParent():Hide()
	end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}

local function ShowScanPrompt()
	StaticPopup_Show(SCAN_PROMPT_POPUP, scanDone
		and "Relevé fait. Faites /reload, puis copiez (Ctrl+C) cette demande pour Claude :"
		or "Copiez (Ctrl+C) cette demande pour Claude :")
end

-- JOURNAUX DE QUÊTES (panneau Quêtes) : journal d'un personnage = celui du jeu pour le personnage
-- joué, sinon le dernier reçu par Polypode cette session (QLOG), sinon le dernier gardé
-- (PolypodeSuiviQuests) ; nil si jamais reçu.
local function QuestLogOf(key)
	local live = P.GetCharacterQuests and P.GetCharacterQuests(key)
	if live or key == P.GetCharKey() then
		return live
	end
	return questLogs[key] and questLogs[key].ids
end

-- Section Q : parmi les quêtes en cours chez un personnage connu (tous les journaux), celles que le
-- personnage joué a déjà rendues : q<id> = 1.
local function ReadQuestCompletion()
	local data = {}
	if not (C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted) then
		return data
	end
	local keys = {}
	for key in pairs(P.db.roster or {}) do
		keys[key] = true
	end
	for key in pairs(questLogs) do
		keys[key] = true
	end
	for key in pairs(keys) do
		for questID in pairs(QuestLogOf(key) or {}) do
			if C_QuestLog.IsQuestFlaggedCompleted(questID) then
				data["q" .. questID] = 1
			end
		end
	end
	return data
end

-- GRILLE (section G, fenêtre « Grille », Grid.lua) : c = classe (fichier), r = race (fichier),
-- rn = nom traduit de la race, l = niveau, i = niveau d'objet équipé, m1 / m2 = métiers
-- principaux (noms traduits).
local function CleanText(text)
	return text and (text:gsub("[,=|]", "")) or nil
end

local function ReadGrid()
	local data = {}
	local _, classFile = UnitClass("player")
	local raceName, raceFile = UnitRace("player")
	data.c, data.r, data.rn = classFile, raceFile, CleanText(raceName)
	data.l = UnitLevel("player")
	if GetAverageItemLevel then
		local _, equipped = GetAverageItemLevel()
		if equipped and equipped > 0 then
			data.i = math.floor(equipped)
		end
	end
	if GetProfessions and GetProfessionInfo then
		local prof1, prof2 = GetProfessions()
		data.m1 = prof1 and CleanText((GetProfessionInfo(prof1)))
		data.m2 = prof2 and CleanText((GetProfessionInfo(prof2)))
	end
	return data
end

local READERS = { V = ReadVault, C = ReadCrests, R = ReadResources, F = ReadFactions, P = ReadRunes,
	A = ReadActivities, M = ReadMail, W = ReadWeekly, S = ReadCampaigns, Q = ReadQuestCompletion,
	H = ReadLegacy, G = ReadGrid,
	-- K : découverte de WoW Forever (Decouverte.lua, 2.23.0) ; vide ailleurs.
	K = function()
		return ns.ReadDiscovery and ns.ReadDiscovery() or {}
	end }

local function ReadOwn()
	local sections = {}
	for _, section in ipairs(SECTIONS) do
		local ok, data = pcall(READERS[section]) -- une API qui change ne doit pas tout bloquer
		sections[section] = ok and data or {}
	end
	return sections
end

-- Relevé du personnage joué pour l'affichage, gardé 1 s : DataFor est appelé pour chaque ligne de
-- chaque panneau (des centaines de fois par rafraîchissement du panneau Activités), et un relevé
-- complet relit tout le jeu. Oublié à chaque événement suivi (InvalidateOwn), remplacé par celui
-- de SendAll.
local function OwnSections()
	local now = GetTime()
	if not throttle.own or now - throttle.ownAt >= throttle.ownDuration then
		throttle.own, throttle.ownAt = ReadOwn(), now
	end
	return throttle.own
end

local function InvalidateOwn()
	throttle.own = nil
end

-- SYNCHRO ---------------------------------------------------------------------------------

local function SectionItems(data)
	local items = {}
	for k, v in pairs(data) do
		items[#items + 1] = k .. "=" .. v
	end
	table.sort(items)
	return items
end

-- Envoie une section (fragmentée pour tenir dans un message) à target, sinon aux connectés.
local function SendSection(token, key, section, items, target)
	local header = string.format("SUIVI:%s:%s:%s:N:", token, key, section)
	local budget = (P.MAX_MESSAGE_LENGTH or 255) - #header
	local chunks, current, used = {}, {}, 0
	for _, item in ipairs(items) do
		local cost = #item + (#current > 0 and 1 or 0)
		if #current > 0 and used + cost > budget then
			chunks[#chunks + 1] = current
			current, used, cost = {}, 0, #item
		end
		current[#current + 1] = item
		used = used + cost
	end
	chunks[#chunks + 1] = current -- au moins un fragment, même vide
	for i, chunk in ipairs(chunks) do
		P.WhisperOnline(string.format("SUIVI:%s:%s:%s:%s:%s", token, key, section, i == 1 and "N" or "+",
			table.concat(chunk, ",")), target)
	end
end

-- Envoie les données du personnage joué : tout à target (rencontre), sinon aux clients
-- connectés les seules sections modifiées depuis le dernier envoi.
-- Sauvegarde les données du personnage joué, datées (pour « Tous les personnages » sur ses
-- autres clients et après déconnexion).
local function StoreOwn(sections)
	local now = GetServerTime()
	local times = {}
	for section in pairs(sections) do
		times[section] = now
	end
	received[P.GetCharKey()] = { sections = sections, at = now, times = times }
end

-- RELEVÉS DOUTEUX : pendant la sortie du monde (déconnexion, /reload), le jeu a déjà vidé une partie
-- de ses données (campagnes « non terminées », chapitres à 0...) ; un relevé fait alors écraserait
-- le bon. Aucun relevé ni envoi entre PLAYER_LEAVING_WORLD et PLAYER_ENTERING_WORLD, et à
-- PLAYER_LOGOUT on sauvegarde le dernier relevé fait en jeu (lastOwn), sans relire.
local lastOwn -- dernier relevé du personnage joué fait en jeu
local leavingWorld = false

-- L'avancement d'une campagne ne recule pas : une campagne absente du nouveau relevé, ou avec moins
-- de chapitres faits (même total), garde la valeur sauvegardée (relevé trop tôt à la connexion,
-- quêtes pas encore chargées).
local function KeepCampaignProgress(own)
	local stored = received[P.GetCharKey()]
	local old = stored and stored.sections and stored.sections.S
	if not (old and own.S) then
		return
	end
	for id, value in pairs(old) do
		local oldDone, oldTotal = tostring(value):match("^(%d+)/(%d+)")
		local new = own.S[id]
		local newDone, newTotal = tostring(new or ""):match("^(%d+)/(%d+)")
		if oldDone and (not newDone or (newTotal == oldTotal and tonumber(newDone) < tonumber(oldDone))) then
			own.S[id] = value
		end
	end
end

-- Garde les journaux de quêtes connus (PolypodeSuiviQuests) : ceux reçus cette session, et celui
-- du personnage joué (vide gardé seulement après une quête rendue ou abandonnée : à la connexion,
-- le journal peut ne pas être encore chargé).
local ownQuestChanged = false

local function StoreQuestLogs()
	if leavingWorld or not P.GetCharacterQuests then
		return
	end
	local own = P.GetCharKey()
	for key in pairs(P.db.roster or {}) do
		local log = P.GetCharacterQuests(key)
		if log and (key ~= own or next(log) or ownQuestChanged) then
			local ids = {}
			for questID in pairs(log) do
				ids[questID] = true
			end
			questLogs[key] = { ids = ids, at = GetServerTime() }
		end
	end
end

local function SendAll(target)
	if leavingWorld then
		return
	end
	StoreQuestLogs()
	local own = ReadOwn()
	KeepCampaignProgress(own)
	lastOwn = own
	throttle.own, throttle.ownAt = own, GetTime() -- relevé frais : l'affichage qui suit le reprend
	StoreOwn(own)
	local token = P.GetTeamToken and P.GetTeamToken()
	if not token or not P.WhisperOnline then
		return
	end
	local key = P.GetCharKey()
	for section, data in pairs(own) do
		local items = SectionItems(data)
		local text = table.concat(items, ",")
		if target or text ~= lastSent[section] then
			if not target then
				lastSent[section] = text
			end
			SendSection(token, key, section, items, target)
		end
	end
end

local function OnSuiviMessage(rest, sender)
	local key, section, flag, data = strsplit(":", rest or "", 4)
	if not key or not section or not READERS[section] or not (P.IsSender and P.IsSender(sender, key)) then
		return
	end
	local entry = received[key] or { sections = {} }
	received[key] = entry
	if flag == "N" or not entry.sections[section] then
		entry.sections[section] = {}
	end
	local target = entry.sections[section]
	for pair in (data or ""):gmatch("[^,]+") do
		local k, v = pair:match("^([^=]+)=(.*)$")
		if k then
			target[k] = v
		end
	end
	local now = GetServerTime()
	entry.at = now
	entry.times = entry.times or {}
	entry.times[section] = now
	if P.RefreshSuivi then
		P.RefreshSuivi()
	end
end

-- Données d'un personnage : sections et âge (secondes), le personnage joué lu en direct ; nil si
-- rien n'a été reçu de lui.
-- Date (heure serveur) de la dernière réinitialisation hebdomadaire, ou nil si inconnue.
local function LastWeeklyReset()
	local untilNext = C_DateAndTime and C_DateAndTime.GetSecondsUntilWeeklyReset
		and C_DateAndTime.GetSecondsUntilWeeklyReset()
	if untilNext then
		return GetServerTime() + untilNext - 7 * 24 * 3600
	end
end

-- Données d'un personnage : sections, date (heure serveur) et vrai si sa grande chambre forte,
-- d'avant la dernière réinitialisation hebdomadaire, est affichée remise à zéro. Le personnage
-- joué est lu en direct ; nil si rien n'est connu de lui.
local function DataFor(key)
	if key == P.GetCharKey() then
		return OwnSections(), GetServerTime(), false
	end
	local entry = received[key]
	if not entry then
		return nil
	end
	local sections = entry.sections
	local reset = LastWeeklyReset()
	local copy -- copie modifiée pour l'affichage ; la donnée enregistrée reste intacte
	local function Copy()
		if not copy then
			copy = {}
			for name, data in pairs(sections) do
				copy[name] = data
			end
		end
		return copy
	end

	local vaultReset = false
	local vaultTime = entry.times and entry.times.V or entry.at
	if sections.V and reset and vaultTime and vaultTime < reset then
		local vault = {}
		for cell, value in pairs(sections.V) do
			local threshold = tostring(value):match("/(%d+)$")
			vault[cell] = "0/" .. (threshold or "0")
		end
		Copy().V = vault
		vaultReset = true
	end

	-- Semaine (traques, gouffres, donjons, raids) : vide après la réinitialisation hebdomadaire.
	local weekTime = entry.times and entry.times.W or entry.at
	if sections.W and reset and weekTime and weekTime < reset then
		Copy().W = {}
	end

	-- Activités : toutes remises à zéro après la réinitialisation hebdomadaire, les quotidiennes
	-- après la réinitialisation quotidienne.
	local activityTime = entry.times and entry.times.A or entry.at
	if sections.A and activityTime then
		local weekly = reset and activityTime < reset
		local untilDaily = C_DateAndTime and C_DateAndTime.GetSecondsUntilDailyReset
			and C_DateAndTime.GetSecondsUntilDailyReset()
		local daily = untilDaily and activityTime < GetServerTime() + untilDaily - 24 * 3600
		if weekly or daily then
			local activities = {}
			for key, state in pairs(sections.A) do
				if not weekly and not DAILY_KEYS[key] then
					activities[key] = state
				end
			end
			Copy().A = activities
		end
	end
	return copy or sections, entry.at, vaultReset
end

-- Pour la fenêtre « Grille » (Grid.lua) : section G du personnage joué lue en direct, et données
-- gardées des autres (table remplacée à ADDON_LOADED, d'où la fonction).
ns.ReadGrid = ReadGrid
ns.ShowTooltip = ShowTooltip
function ns.GetReceived()
	return received
end

-- PANNEAU ACTIVITÉS -------------------------------------------------------------------------

local titleRequested = {} -- [questID] = true : titre demandé au serveur (une fois par session)

-- Titre traduit d'une quête (demandé au serveur s'il manque ; la fenêtre se rafraîchit à son
-- arrivée, QUEST_DATA_LOAD_RESULT), ou nil.
local function QuestTitle(questID)
	local title = C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(questID)
	if not title and not titleRequested[questID] and C_QuestLog.RequestLoadQuestByID then
		titleRequested[questID] = true
		C_QuestLog.RequestLoadQuestByID(questID)
	end
	return title
end
ns.QuestTitle = QuestTitle -- étapes des accès (Decouverte.lua)

local function EntryTitle(entry)
	return entry.label or (entry.q and QuestTitle(entry.q)) or entry.name
		or (entry.q and MAP_QUEST_NAMES[entry.q]) or (entry.q and L["Quête n° %s"]:format(entry.q)) or "?"
end

-- Atlas Blizzard par type de quête (repris de Plumber, ActivityUtil.lua : QuestIconAtlas).
local QUEST_ATLAS = {}
if Enum and Enum.QuestClassification then
	local classes = Enum.QuestClassification
	QUEST_ATLAS = {
		[classes.Normal or -1] = "QuestNormal",
		[classes.Questline or -2] = "QuestNormal",
		[classes.Recurring or -3] = "quest-recurring-available",
		[classes.Meta or -4] = "quest-wrapper-available",
		[classes.Calling or -5] = "Quest-DailyCampaign-Available",
		[classes.Campaign or -6] = "Quest-Campaign-Available",
		[classes.Legendary or -7] = "UI-QuestPoiLegendary-QuestBang",
		[classes.Important or -8] = "importantavailablequesticon",
	}
end

-- Icône (texte) d'une activité : coche si tous les personnages connus l'ont terminée, sinon
-- l'atlas de son type de quête (répétable par défaut, comme les séries).
-- Vrai si l'état (section A) d'une activité est « faite » : toutes les quêtes d'un compte, ou 2.
local function EntryDone(entry, state)
	local total = entry.count and #entry.count
	return state ~= nil and ((total and state >= total) or (not total and state == 2))
end

local function EntryIcon(item)
	local entry = item.activity
	local known, complete = 0, 0
	for _, key in ipairs(item.keys) do
		local state = item.states[key]
		if state then
			known = known + 1
			if EntryDone(entry, state) then
				complete = complete + 1
			end
		end
	end
	local atlas
	if known > 0 and complete == known then
		atlas = "checkmark-minimal-disabled"
	else
		local questID = entry.q or (entry.pool and entry.pool[1])
		local classification = questID and C_QuestInfoSystem and C_QuestInfoSystem.GetQuestClassification
			and C_QuestInfoSystem.GetQuestClassification(questID)
		atlas = classification and QUEST_ATLAS[classification] or "quest-recurring-available"
	end
	return CreateAtlasMarkup and CreateAtlasMarkup(atlas, 16, 16) or ""
end

-- Vrai si l'activité est active pour le personnage joué (quête du monde active ou en cours),
-- comme les activités « shownIfActive » de Plumber.
local function IsActiveHere(entry)
	for _, questID in ipairs(entry.q and { entry.q } or entry.pool or {}) do
		if (C_TaskQuest and C_TaskQuest.IsActive and C_TaskQuest.IsActive(questID))
			or (C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(questID)) then
			return true
		end
	end
	return false
end

-- Nom d'une catégorie : libellé fixe, sinon nom traduit de la faction, sinon nom de repli.
local function CategoryTitle(category)
	if category.label then
		return category.label
	end
	if category.map then
		local map = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(category.map)
		return map and map.name or L["Lune-d'Argent"]
	end
	if category.faction then
		local major = C_MajorFactions and C_MajorFactions.GetMajorFactionData
			and C_MajorFactions.GetMajorFactionData(category.faction)
		if major and major.name then
			return major.name
		end
		local faction = C_Reputation and C_Reputation.GetFactionDataByID
			and C_Reputation.GetFactionDataByID(category.faction)
		if faction and faction.name then
			return faction.name
		end
	end
	return category.name
end

-- Lignes du panneau : en-tête par catégorie, puis ses activités (celles marquées always, ou que
-- l'un des personnages suivis a faite ou commencée), avec l'état de chaque personnage.
-- Lignes repliées des panneaux (clic sur un en-tête) : option name de SuiviSettings,
-- « collapsedExpansions » (Campagnes, { [extension] = true }) ou « collapsedCategories »
-- (Activités, { [CategoryKey] = true }). Un en-tête repliable porte collapseSet (ce nom),
-- collapseKey et collapsed.
local function CollapsedSet(name)
	local settings = SuiviSettings()
	settings[name] = settings[name] or {}
	return settings[name]
end

-- Clé stable d'une catégorie d'activités (nom de repli, ou carte de la catégorie dynamique).
local function CategoryKey(category)
	return category.name or ("map" .. tostring(category.map))
end

local function BuildActivityItems(keys)
	local items = {}

	-- Catégorie dynamique de la carte, en tête comme chez Plumber : quêtes trouvées ici, plus les
	-- quêtes dynamiques signalées par les autres personnages (clés q<id> hors liste fixe).
	local categories = {}
	if ns.DYNAMIC_MAP then
		local questIDs = DynamicQuestIDs()
		for _, key in ipairs(keys) do
			local sections = DataFor(key)
			for entryKey in pairs(sections and sections.A or {}) do
				local questID = tonumber(entryKey:match("^q(%d+)$"))
				if questID and not FIXED_KEYS[entryKey] then
					questIDs[questID] = true
				end
			end
		end
		local entries, titles = {}, {}
		for questID in pairs(questIDs) do
			local entry = { q = questID, always = true }
			entries[#entries + 1] = entry
			titles[entry] = EntryTitle(entry) -- une fois par quête, pas à chaque comparaison du tri
		end
		table.sort(entries, function(a, b)
			return titles[a] < titles[b]
		end)
		categories[1] = { map = ns.DYNAMIC_MAP, entries = entries }
	end
	for _, category in ipairs(ns.ACTIVITIES or {}) do
		categories[#categories + 1] = category
	end

	for _, category in ipairs(categories) do
		local rows = {}
		for _, entry in ipairs(category.entries) do
			local entryKey, states, any = EntryKey(entry), {}, false
			for _, key in ipairs(keys) do
				local sections = DataFor(key)
				local state = sections and (tonumber(sections.A and sections.A[entryKey]) or 0)
				states[key] = state
				any = any or (state and state > 0)
			end
			if entry.always or any or IsActiveHere(entry) then
				rows[#rows + 1] = { activity = entry, category = category, states = states, keys = keys }
			end
		end
		if #rows > 0 then
			-- Activités listées faites par personnage (connu) ; catégorie finie = toutes faites.
			local finished, finishedKeys = {}, {}
			for _, key in ipairs(keys) do
				if DataFor(key) then
					local count = 0
					for _, row in ipairs(rows) do
						if EntryDone(row.activity, row.states[key]) then
							count = count + 1
						end
					end
					finished[key] = count
					if count == #rows then
						finishedKeys[#finishedKeys + 1] = key
					end
				end
			end
			local collapseKey = CategoryKey(category)
			local collapsed = CollapsedSet("collapsedCategories")[collapseKey] == true
			items[#items + 1] = { activityHeader = true, category = category, keys = keys, total = #rows,
				finished = finished, finishedKeys = finishedKeys,
				collapseSet = "collapsedCategories", collapseKey = collapseKey, collapsed = collapsed }
			if not collapsed then -- catégorie repliée : en-tête seul
				for _, row in ipairs(rows) do
					items[#items + 1] = row
				end
			end
		end
	end
	return items
end

local function ShortName(key)
	local entry = P.db.roster[key]
	return entry and entry.name or key
end

-- Texte de droite d'une activité : personnages qui l'ont faite (vert) ou commencée (jaune) ;
-- pour un compte de quêtes, « nom n/total » (vert si complet).
local function ActivityRightText(item)
	local parts = {}
	local total = item.activity.count and #item.activity.count
	for _, key in ipairs(item.keys) do
		local state = item.states[key]
		if state and state > 0 then
			if total then
				parts[#parts + 1] = (state >= total and "|cff40ff40" or "|cffffd200") .. ShortName(key) .. " "
					.. state .. "/" .. total .. "|r"
			elseif state == 2 then
				parts[#parts + 1] = "|cff40ff40" .. ShortName(key) .. "|r"
			else
				parts[#parts + 1] = "|cffffd200" .. ShortName(key) .. "…|r"
			end
		end
	end
	return table.concat(parts, ", ")
end

local function ActivityTooltip(item)
	local entry = item.activity
	local lines = { EntryTitle(entry) }
	lines[#lines + 1] = "|cff999999" .. CategoryTitle(item.category) .. " — "
		.. (entry.daily and L["quotidienne"] or L["hebdomadaire"])
		.. (entry.accountwide and ", " .. L["pour tout le compte"] or "") .. "|r"
	lines[#lines + 1] = " "
	local total = entry.count and #entry.count
	for _, key in ipairs(item.keys) do
		local state = item.states[key]
		local status
		if not state then
			status = "|cff999999" .. L["inconnu (pas d'infos)"] .. "|r"
		elseif total then
			status = (state >= total and "|cff40ff40" or "|cffffffff") .. state .. "/" .. total .. "|r"
		elseif state == 2 then
			status = "|cff40ff40" .. L["faite"] .. "|r"
		elseif state == 1 then
			status = "|cffffd200" .. L["en cours"] .. "|r"
		else
			status = "|cff999999" .. L["pas faite"] .. "|r"
		end
		lines[#lines + 1] = L["%s : %s"]:format(P.GetDisplayName(key), status)
	end
	return lines
end

-- PANNEAU CAMPAGNES ------------------------------------------------------------------------

-- État d'une campagne pour un personnage, d'après sa valeur de la section S : "done", "started",
-- "none" (pas faite : valeur absente, ou aucun chapitre), ou nil si on n'a aucune donnée de lui.
local function CampaignState(value, known)
	if not known then
		return nil
	end
	local done, total = tostring(value or ""):match("^(%d+)/(%d+)")
	done, total = tonumber(done), tonumber(total)
	if done and total and done >= total then
		return "done"
	elseif done and done > 0 then
		return "started"
	end
	return "none"
end

local CAMPAIGN_COLORS = { done = "|cff40ff40", started = "|cffffd200", none = "|cffff4040" }
local EXPANSION_DONE_COLOR = "|cff4da6ff" -- bleu : extension dont toutes les campagnes sont finies
local CAMPAIGN_COLUMNS = { -- colonnes de droite, de gauche à droite
	{ state = "done", title = L["Finie"] },
	{ state = "started", title = L["En cours"] },
	{ state = "none", title = L["Pas commencée"] },
}
local CAMPAIGN_COLUMN_WIDTH, CAMPAIGN_COLUMN_GAP = 105, 6
local CAMPAIGN_EXAMPLES = 2 -- noms cités par colonne

-- Personnage connecté (règle « connecté » de Polypode, 0.51.2), pour citer ceux-là d'abord.
local function IsConnected(key)
	return P.IsCharacterConnected ~= nil and P.IsCharacterConnected(key) == true
end

-- Noms colorés (color) de keys, connectés d'abord (ordre de keys gardé sinon) ; limit : nombre
-- de noms cités au plus, les autres comptés « +n » (nil = tous).
local function NameList(keys, color, limit)
	local ordered = {}
	for _, key in ipairs(keys) do
		if IsConnected(key) then
			ordered[#ordered + 1] = key
		end
	end
	for _, key in ipairs(keys) do
		if not IsConnected(key) then
			ordered[#ordered + 1] = key
		end
	end
	local names = {}
	for i, key in ipairs(ordered) do
		if limit and i > limit then
			break
		end
		names[#names + 1] = color .. ShortName(key) .. "|r"
	end
	local text = table.concat(names, ", ")
	if limit and #ordered > limit then
		text = text .. " |cff999999+" .. (#ordered - limit) .. "|r"
	end
	return text
end

-- Lignes du panneau : un en-tête par extension (en cours d'abord, puis de la plus récente à la plus
-- ancienne), puis toutes ses campagnes dans l'ordre de ns.CAMPAIGNS ; values[clé] = valeur de la
-- section S du personnage (false : personnage connu sans cette campagne), known[clé] = données reçues.
local function BuildCampaignItems(keys)
	local known = {}
	local campaignsOf = {}
	for _, key in ipairs(keys) do
		local sections = DataFor(key)
		known[key] = sections ~= nil
		campaignsOf[key] = sections and sections.S
	end
	local current = GetClientDisplayExpansionLevel and GetClientDisplayExpansionLevel()
	local groups, order = {}, {}
	for _, campaign in ipairs((KnownCampaigns())) do
		local entry = campaign.entry
		local group = groups[entry.expansion]
		if not group then
			group = { expansion = entry.expansion, rows = {} }
			groups[entry.expansion] = group
			order[#order + 1] = group
		end
		local values, shownID = {}, nil
		for _, key in ipairs(keys) do
			local id, value = CampaignValue(campaignsOf[key], entry)
			values[key] = value or false
			shownID = shownID or id
		end
		group.rows[#group.rows + 1] = { campaign = entry, campaignID = shownID or entry.ids[1], values = values,
			known = known, keys = keys }
	end
	table.sort(order, function(a, b)
		if (a.expansion == current) ~= (b.expansion == current) then
			return a.expansion == current
		end
		return a.expansion > b.expansion
	end)
	local items = { { campaignColumns = true } }
	for _, group in ipairs(order) do
		-- Campagnes exigées finies par personnage ; extension terminée = toutes finies. Les
		-- campagnes restricted (race, mode de jeu) ne sont pas exigées.
		local required = 0
		for _, row in ipairs(group.rows) do
			if not row.campaign.restricted then
				required = required + 1
			end
		end
		local finished, finishedKeys = {}, {}
		for _, key in ipairs(keys) do
			if known[key] then
				local count = 0
				for _, row in ipairs(group.rows) do
					if not row.campaign.restricted and CampaignState(row.values[key], true) == "done" then
						count = count + 1
					end
				end
				finished[key] = count
				if required > 0 and count == required then
					finishedKeys[#finishedKeys + 1] = key
				end
			end
		end
		local collapsed = CollapsedSet("collapsedExpansions")[group.expansion] == true
		items[#items + 1] = { campaignHeader = true, expansion = group.expansion, finished = finished,
			finishedKeys = finishedKeys, total = required, keys = keys,
			collapseSet = "collapsedExpansions", collapseKey = group.expansion, collapsed = collapsed }
		-- Personnages qui ont fini l'extension : déjà cités en bleu sur l'en-tête, pas répétés
		-- dans les colonnes de ses campagnes (l'infobulle les garde).
		local extensionDone = {}
		for _, key in ipairs(finishedKeys) do
			extensionDone[key] = true
		end
		for _, row in ipairs(group.rows) do
			row.extensionDone = extensionDone
			if not collapsed then -- extension repliée : en-tête seul (titre et personnages en bleu)
				items[#items + 1] = row
			end
		end
	end
	return items
end

local function ExpansionName(expansion)
	return _G["EXPANSION_NAME" .. tostring(expansion)] or L["Extension %s"]:format(tostring(expansion))
end

-- Texte de gauche d'une campagne : « patch – nom ».
local function CampaignTitle(item)
	return item.campaign.patch .. " – " .. CampaignName(item.campaignID, item.campaign)
end

-- Texte de chaque colonne de droite d'une campagne : un ou deux noms des personnages dans cet
-- état, connectés d'abord ; ceux dont on n'a aucune donnée ne sont pas cités (infobulle :
-- « inconnu »), ni ceux qui ont fini l'extension (en bleu sur son en-tête).
local function CampaignColumnTexts(item)
	local byState = { done = {}, started = {}, none = {} }
	for _, key in ipairs(item.keys) do
		local state = CampaignState(item.values[key], item.known[key])
		if state and not (item.extensionDone and item.extensionDone[key]) then
			table.insert(byState[state], key)
		end
	end
	local texts = {}
	for i, column in ipairs(CAMPAIGN_COLUMNS) do
		texts[i] = NameList(byState[column.state], CAMPAIGN_COLORS[column.state], CAMPAIGN_EXAMPLES)
	end
	return texts
end

-- Noms d'une extension (en bleu, à partir de la colonne « Finie ») : personnages qui en ont fini
-- toutes les campagnes.
local function ExpansionNamesText(item)
	return NameList(item.finishedKeys, EXPANSION_DONE_COLOR)
end

-- Infobulle d'une catégorie d'activités : activités listées faites par chaque personnage.
local function CategoryTooltip(item)
	local lines = { CategoryTitle(item.category) }
	lines[#lines + 1] = "|cff999999" .. L["Activités faites sur les %d affichées"]:format(item.total) .. "|r"
	lines[#lines + 1] = item.collapsed and L["Clic : déplier (afficher ses activités)"]
		or L["Clic : replier (ne garder que cette ligne)"]
	lines[#lines + 1] = " "
	for _, key in ipairs(item.keys) do
		local count = item.finished[key]
		local status
		if not count then
			status = "|cff999999" .. L["inconnu (pas d'infos)"] .. "|r"
		else
			local color = (count >= item.total and CAMPAIGN_COLORS.done) or (count > 0 and CAMPAIGN_COLORS.started)
				or CAMPAIGN_COLORS.none
			status = color .. count .. "/" .. item.total .. "|r"
		end
		lines[#lines + 1] = L["%s : %s"]:format(P.GetDisplayName(key), status)
	end
	return lines
end

-- Infobulle d'une extension : campagnes finies par chaque personnage.
local function ExpansionTooltip(item)
	local lines = { ExpansionName(item.expansion) }
	lines[#lines + 1] = "|cff999999" .. L["Campagnes finies sur %d (hors campagnes réservées à une race ou un mode de jeu)"]
		:format(item.total) .. "|r"
	lines[#lines + 1] = item.collapsed and L["Clic : déplier (afficher ses campagnes)"]
		or L["Clic : replier (ne garder que cette ligne)"]
	lines[#lines + 1] = " "
	for _, key in ipairs(item.keys) do
		local count = item.finished[key]
		local status
		if not count then
			status = "|cff999999" .. L["inconnu (pas d'infos)"] .. "|r"
		else
			local color = (count >= item.total and CAMPAIGN_COLORS.done) or (count > 0 and CAMPAIGN_COLORS.started)
				or CAMPAIGN_COLORS.none
			status = color .. count .. "/" .. item.total .. "|r"
		end
		lines[#lines + 1] = L["%s : %s"]:format(P.GetDisplayName(key), status)
	end
	return lines
end

-- Colonnes de droite d'une ligne du panneau (créées une fois, lignes recyclées) : remplies avec
-- texts (titres ou noms), ou masquées si texts est nil. Renvoie la première, ou nil. names : texte
-- d'une ligne d'extension, aligné à gauche sur la colonne « Finie » jusqu'au bord droit (nil =
-- masqué) ; renvoyé à la place de la première colonne.
local MAX_COLUMNS = 4 -- quêtes : 4 colonnes ; campagnes : 3
local COLUMN_WIDTHS = { [3] = CAMPAIGN_COLUMN_WIDTH, [4] = 92 }

local function LayoutCampaignColumns(row, texts, names)
	if not row.campaignColumns then
		row.campaignColumns = {}
		for i = 1, MAX_COLUMNS do
			local cell = row:CreateFontString(nil, "OVERLAY", Font("GameFontHighlight"))
			cell:SetJustifyH("LEFT")
			cell:SetWordWrap(false)
			row.campaignColumns[i] = cell
		end
	end
	-- Colonnes utilisées réancrées de droite à gauche (leur nombre change avec le panneau) ; sans
	-- texts, la disposition des campagnes sert d'ancre aux noms d'une extension.
	local count = texts and #texts or #CAMPAIGN_COLUMNS
	local width = COLUMN_WIDTHS[count] or CAMPAIGN_COLUMN_WIDTH
	local previous
	for i = count, 1, -1 do
		local cell = row.campaignColumns[i]
		cell:ClearAllPoints()
		cell:SetWidth(width)
		if previous then
			cell:SetPoint("RIGHT", previous, "LEFT", -CAMPAIGN_COLUMN_GAP, 0)
		else
			cell:SetPoint("RIGHT", -4, 0)
		end
		previous = cell
	end
	for i, cell in ipairs(row.campaignColumns) do
		cell:SetText(texts and texts[i] or "")
		cell:SetShown(texts ~= nil and i <= count)
	end
	if not row.expansionNames then
		row.expansionNames = row:CreateFontString(nil, "OVERLAY", Font("GameFontHighlight"))
		row.expansionNames:SetPoint("LEFT", row.campaignColumns[1], "LEFT") -- colonne masquée : ancre seule
		row.expansionNames:SetPoint("RIGHT", -4, 0)
		row.expansionNames:SetJustifyH("LEFT")
		row.expansionNames:SetWordWrap(false)
	end
	row.expansionNames:SetText(names or "")
	row.expansionNames:SetShown(names ~= nil)
	if names then
		return row.expansionNames
	end
	return texts and row.campaignColumns[1] or nil
end

-- Infobulle : avancement de chaque personnage (chapitres faits / total) et raison d'un blocage.
local function CampaignTooltip(item)
	local entry = item.campaign
	local lines = { CampaignName(item.campaignID, entry) }
	lines[#lines + 1] = "|cff999999" .. ExpansionName(entry.expansion) .. " — " .. entry.patch .. "|r"
	if entry.restricted then
		lines[#lines + 1] = "|cff999999" .. L["%s : pas exigée pour terminer l'extension"]:format(entry.restricted) .. "|r"
	end
	lines[#lines + 1] = " "
	for _, key in ipairs(item.keys) do
		local value = item.values[key]
		local state = CampaignState(value, item.known[key])
		local status
		if not state then
			status = "|cff999999" .. L["inconnu (pas d'infos)"] .. "|r"
		elseif state == "none" and not value then
			status = CAMPAIGN_COLORS.none .. L["pas commencée"] .. "|r"
		else
			status = CAMPAIGN_COLORS[state] .. L["%s chapitres"]:format(tostring(value):match("^(%d+/%d+)")) .. "|r"
		end
		lines[#lines + 1] = L["%s : %s"]:format(P.GetDisplayName(key), status)
		local failure = state ~= "done" and CampaignFailure(value)
		if failure then
			lines[#lines + 1] = "    |cff999999" .. failure .. "|r"
		end
	end
	return lines
end

-- PANNEAU QUÊTES --------------------------------------------------------------------------

local QUEST_COLUMNS = { -- colonnes de droite, de gauche à droite
	{ list = "todo", title = L["Terminée ou à prendre"], color = "|cffff5555" },
	{ list = "progress", title = L["En cours"], color = "|cffffd200" },
	{ list = "done", title = L["Terminée"], color = "|cff40ff40" },
	{ list = "unknown", title = L["Inconnu"], color = "|cff999999" },
}

-- Lignes du panneau pour les personnages keys (le personnage joué y est ajouté) : { questColumns }
-- puis une ligne par quête en cours chez au moins l'un d'eux ({ quest, questID, title, todo,
-- progress, done, unknown } : clés), celles à prendre chez le plus de personnages d'abord ; nil et
-- le texte de liste vide s'il n'y en a aucune.
local function BuildQuestItems(keys)
	local own = P.GetCharKey()
	local all, hasOwn = {}, false
	for _, key in ipairs(keys) do
		all[#all + 1] = key
		hasOwn = hasOwn or key == own
	end
	if not hasOwn then
		table.insert(all, 1, own)
	end
	-- Journal et quêtes rendues de chacun (section Q ; en direct pour le personnage joué).
	local logs, completed, quests = {}, {}, {}
	for _, key in ipairs(all) do
		logs[key] = QuestLogOf(key)
		if key ~= own then
			local sections = DataFor(key)
			completed[key] = sections and sections.Q
		end
		for questID in pairs(logs[key] or {}) do
			quests[questID] = true
		end
	end
	local items = {}
	for questID in pairs(quests) do
		local item = { quest = true, questID = questID, title = QuestTitle(questID) or L["Quête n° %s"]:format(questID),
			todo = {}, progress = {}, done = {}, unknown = {} }
		for _, key in ipairs(all) do
			local list
			if not logs[key] then
				list = item.unknown
			elseif logs[key][questID] then
				list = item.progress
			elseif key == own and C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(questID)
				or completed[key] and completed[key]["q" .. questID] then
				list = item.done
			else
				list = item.todo
			end
			list[#list + 1] = key
		end
		items[#items + 1] = item
	end
	if #items == 0 then
		return {}, L["Aucune quête en cours chez ces personnages."]
	end
	table.sort(items, function(a, b)
		if #a.todo ~= #b.todo then
			return #a.todo > #b.todo
		end
		return a.title < b.title
	end)
	table.insert(items, 1, { questColumns = true })
	return items
end

-- Texte de chaque colonne de droite d'une quête : un ou deux noms, connectés d'abord.
local function QuestColumnTexts(item)
	local texts = {}
	for i, column in ipairs(QUEST_COLUMNS) do
		texts[i] = NameList(item[column.list], column.color, CAMPAIGN_EXAMPLES)
	end
	return texts
end

-- Vrai si la quête est dans le journal du personnage joué (seules celles-ci s'ouvrent en détail).
local function InOwnLog(questID)
	return C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(questID) ~= nil
end

-- Infobulle d'une quête : les personnages de chaque colonne.
local function QuestTooltip(item)
	local lines = { item.title, "|cff999999" .. L["Quête n° %s"]:format(item.questID) .. "|r" }
	if InOwnLog(item.questID) then
		lines[#lines + 1] = L["Clic : ouvrir dans le journal de quêtes"]
	else
		lines[#lines + 1] = "|cff999999" .. L["Absente de votre journal (ne s'ouvre pas au clic)"] .. "|r"
	end
	for _, column in ipairs(QUEST_COLUMNS) do
		local keys = item[column.list]
		if #keys > 0 then
			lines[#lines + 1] = " "
			lines[#lines + 1] = column.color .. L["%s :"]:format(column.title) .. "|r"
			for _, key in ipairs(keys) do
				lines[#lines + 1] = "  " .. P.GetDisplayName(key)
			end
		end
	end
	if #item.todo > 0 then
		lines[#lines + 1] = " "
		lines[#lines + 1] = "|cff999999" .. L["« Terminée ou à prendre » : pas dans le journal ; rendue ou non, selon ce que son "
			.. "Polypode Suivi a pu dire."] .. "|r"
	end
	return lines
end

-- FENÊTRE ---------------------------------------------------------------------------------

local function Icon(fileID)
	return fileID and ("|T" .. fileID .. ":14:14|t") or ""
end

local function CharacterName(key)
	local entry = P.db.roster[key] or {}
	local name = P.GetDisplayName(key)
	local color = entry.class and C_ClassColor and C_ClassColor.GetClassColor(entry.class)
	return color and color:WrapTextInColorCode(name) or name
end

-- Cases débloquées de la grande chambre forte et nombre total de cases.
local function VaultSummary(vault)
	local unlocked, total = 0, 0
	for _, value in pairs(vault or {}) do
		local progress, threshold = tostring(value):match("^(%d+)/(%d+)$")
		if progress then
			total = total + 1
			if tonumber(threshold) > 0 and tonumber(progress) >= tonumber(threshold) then
				unlocked = unlocked + 1
			end
		end
	end
	return unlocked, total
end

-- Totaux de la semaine d'un personnage : traques, gouffres (tous paliers et activités du monde),
-- donjons (héroïques + mythiques + mythiques+), boss de raid (toutes difficultés). Repli sur le
-- progrès de la grande chambre forte si le détail manque.
local function WeeklyTotals(sections)
	local week = sections.W or {}
	local totals = { prey = 0, delves = 0, dungeons = 0, raid = 0 }
	for key, value in pairs(week) do
		local count = tonumber(value) or 0
		local prefix = key:sub(1, 1)
		if prefix == "t" then
			totals.prey = totals.prey + count
		elseif prefix == "d" then
			totals.delves = totals.delves + count
		elseif prefix == "r" then
			totals.raid = totals.raid + count
		elseif key == "h" or key == "m" or key == "p" or key == "n" or key == "f" then
			totals.dungeons = totals.dungeons + count
		end
	end
	local vault = sections.V or {}
	local function VaultProgress(cell)
		return tonumber(tostring(vault[cell] or ""):match("^(%d+)/")) or 0
	end
	if totals.raid == 0 then
		totals.raid = VaultProgress("R1")
	end
	if totals.dungeons == 0 then
		totals.dungeons = VaultProgress("M1")
	end
	return totals
end

-- Nombre de la semaine (gris si zéro).
local function WeeklyCount(count)
	return count > 0 and tostring(count) or ("|cff999999" .. count .. "|r")
end

-- Courrier d'un personnage : non lu (bool) et expiration la plus proche (heure serveur ou nil).
local function MailState(sections)
	local mail = sections and sections.M
	if not mail then
		return false, nil
	end
	return tonumber(mail.n) == 1, tonumber(mail.x)
end

local MAIL_ICON = "|TInterface\\Icons\\INV_Letter_15:14:14|t"

-- TABLEAU DU RÉSUMÉ : une ligne d'en-tête puis une ligne par personnage, en colonnes alignées
-- (sans trait) : coffre, runes, écus (du plus bas au plus haut), traques, gouffres, donjons,
-- raids. Les colonnes sont ancrées au bord droit, à la largeur de leur plus long contenu
-- (mesurée à chaque rafraîchissement) ; le nom prend la place restante et se tronque.
local COLUMN_GAP = 12
local memberColumns = {} -- largeurs des colonnes affichées, dans l'ordre (0 = colonne masquée)
local measure -- texte caché servant à mesurer les cellules

-- Colonnes : { en-tête, cellule(sections), id = identifiant stable (tri mémorisé), sort =
-- valeur(sections) pour le tri (nil = sans valeur), tip = { titre, texte } (infobulle de
-- l'en-tête) } ; une colonne d'écu par écu de la saison.
-- Détail de l'Héritage d'un personnage (WoW Forever) : titre, points gagnés (son compte),
-- dépensés et bonus choisis par arbre, à dépenser, défis. Infobulle des colonnes de l'Héritage.
function ns.LegacyLines(legacy)
	local lines = { L["Héritage"] }
	if not (legacy and legacy.e) then
		return lines
	end
	lines[#lines + 1] = L["Points gagnés : %s"]:format(legacy.e .. (legacy.m and (" / " .. legacy.m) or ""))
	local spent = LegacySpent(legacy)
	if spent then
		lines[#lines + 1] = L["Points dépensés : %s"]:format(spent .. (legacy.x and (" / " .. legacy.x) or ""))
		for _, tree in ipairs(LegacyTrees() or {}) do
			local inTree = tonumber(legacy["s" .. tostring(tree.id)])
			if inTree then
				lines[#lines + 1] = "  " .. L["%s : %s"]:format(tree.name, inTree)
				for _, node in ipairs(ns.LegacyNodeLines and ns.LegacyNodeLines(legacy, tree.id) or {}) do
					lines[#lines + 1] = "    |cffb0b0b0" .. node .. "|r"
				end
			end
		end
	end
	local unspent = tonumber(legacy.u)
	if unspent and unspent > 0 then
		lines[#lines + 1] = ((spent or 0) > 0 and "|cffff4040" or "|cffffffff") .. L["%d point(s) à dépenser"]:format(unspent) .. "|r"
	end
	if legacy.d then
		lines[#lines + 1] = L["Défis : %s / %s"]:format(legacy.d, legacy.t)
	end
	return lines
end

local function MemberColumns()
	if not IS_RETAIL then -- WoW Forever : colonnes de l'Héritage (section H)
		-- Groupe « legacy » : par personnage, dépensés, à dépenser, puis les points dépensés dans
		-- chaque arbre ; au-dessus, centrés, les points gagnés et les défis du compte (ligne des
		-- groupes, BuildMemberTable). Survol d'une case : détail de l'Héritage du personnage
		-- (cellTip) ; clic sur un personnage : ses accès dépliés (2.23.0).
		local LEGACY = "legacy"
		local function LegacyTip(sections)
			return ns.LegacyLines(sections.H)
		end
		local columns = {
			{ L["Dépensés"], group = LEGACY, function(sections)
				local legacy = sections.H
				local spent = LegacySpent(legacy)
				if not spent then
					return ""
				end
				local text = spent .. (legacy.x and ("/" .. legacy.x) or "")
				if spent == 0 then
					return text -- blanc : personnage neuf ou pas connecté depuis longtemps
				end
				local unspent = tonumber(legacy.u) or 0
				return (unspent > 0 and "|cffff4040" or "|cff40ff40") .. text .. "|r"
			end, id = "legacySpent", cellTip = LegacyTip, sort = function(sections)
				return LegacySpent(sections.H)
			end, tip = { L["Points dépensés"], L["Points d'Héritage dépensés par ce personnage / points gagnés "
				.. "par son compte Battle.net. Vert : tous dépensés ; rouge : il en reste à dépenser ; blanc : aucun "
				.. "dépensé."] } },
		}
		-- Une colonne par arbre d'Héritage, au nom donné par le jeu (Métiers, Aventure, Progression).
		for _, tree in ipairs(LegacyTrees() or {}) do
			local field = "s" .. tostring(tree.id)
			columns[#columns + 1] = { tree.name, group = LEGACY, function(sections)
				local spent = tonumber(sections.H and sections.H[field])
				if not spent then
					return ""
				end
				return spent > 0 and tostring(spent) or "|cff9999990|r"
			end, id = "legacyTree" .. tostring(tree.id), cellTip = LegacyTip, sort = function(sections)
				return tonumber(sections.H and sections.H[field])
			end, tip = { tree.name, L["Points d'Héritage dépensés par ce personnage dans cet arbre. Bonus choisis, "
				.. "avec leur rang : infobulle du personnage."] } }
		end
		-- Achats (2.24.0), puis Découverte et accès (Decouverte.lua, 2.23.0) : double
		-- spécialisation, monte ; livres de bibliothèque, sac de couchage, clés et accès des
		-- donjons et des raids. Détail : infobulle du personnage.
		local cells, tips = ns.DiscoveryCells, ns.DiscoveryTips
		if cells and tips then
			local function Column(title, kind, id, tipTitle, tipText, group)
				columns[#columns + 1] = { title, group = group or "discovery", function(sections)
					return (cells[kind](sections.K))
				end, id = id, cellTip = function(sections)
					return tips[kind](sections.K)
				end, sort = function(sections)
					return select(2, cells[kind](sections.K))
				end, tip = { tipTitle, tipText } }
			end
			Column(L["Double spé"], "dualSpec", "dualSpec", L["Double spécialisation"],
				L["Coche si la double spécialisation est achetée."], "training")
			Column(L["Monture"], "riding", "riding", L["Monte"],
				L["Monte achetée : non, normale (60 %) ou rapide (100 %)."], "training")
			Column(L["Livres"], "books", "books", L["Livres de bibliothèque"],
				L["Livres rendus / livres de votre faction ; en jaune, ceux trouvés mais pas encore rendus. "
					.. "Survol d'une case : détail du personnage."])
			Column(L["Sac"], "bag", "sleepingBag", L["Sac de couchage douillet"],
				L["Étapes faites de la chaîne cachée, ou coche si le sac est obtenu."])
			Column(L["Accès"], "access", "access", L["Accès aux donjons et raids"],
				L["Accès obtenus (quête rendue, ou clé / amulette possédée) ; en jaune, ceux commencés. Clic sur "
					.. "un personnage : une ligne par donjon et raid, avec son étape."])
		end
		return columns
	end
	local columns = {
		{ L["Coffre"], function(sections)
			local unlocked, total = VaultSummary(sections.V)
			return total > 0 and ("|cffffd200" .. unlocked .. "/" .. total .. "|r") or ""
		end, id = "vault", sort = function(sections)
			local unlocked, total = VaultSummary(sections.V)
			return total > 0 and unlocked or nil
		end, tip = { L["Grande chambre forte"], L["Cases débloquées / cases au total."] } },
		{ L["Runes"], function(sections)
			local runes = tonumber(sections.P and sections.P.u)
			return (runes and runes > 0) and ("|cff40ff40" .. runes .. "|r") or ""
		end, id = "runes", sort = function(sections)
			return tonumber(sections.P and sections.P.u)
		end, tip = { L["Runes de pouvoir"], L["Points à dépenser."] } },
	}
	-- Écus de gauche à droite du plus bas (aventurier) au plus haut (mythique) : la liste est
	-- rangée du plus haut au plus bas, parcourue à l'envers. En-tête : l'icône de l'écu.
	local crests = CrestIDs()
	for i = #crests, 1, -1 do
		local id = crests[i]
		local info = CurrencyInfo(id)
		if info then
			columns[#columns + 1] = { Icon(info.iconFileID), function(sections)
				return tostring(sections.C and sections.C[tostring(id)] or "")
			end, id = "crest" .. id, sort = function(sections)
				return tonumber(sections.C and sections.C[tostring(id)])
			end, tip = { info.name, L["Écus possédés."] } }
		end
	end
	-- Charges du catalyseur (en-tête : l'icône de la monnaie ; 0 en gris).
	local catalyst = CatalystID()
	local catalystInfo = CurrencyInfo(catalyst)
	if catalystInfo then
		columns[#columns + 1] = { Icon(catalystInfo.iconFileID), function(sections)
			if not sections.R then
				return ""
			end
			return tostring(sections.R["c" .. catalyst] or "|cff9999990|r")
		end, id = "catalyst", sort = function(sections)
			return sections.R and (tonumber(sections.R["c" .. catalyst]) or 0)
		end, tip = { catalystInfo.name, L["Charges du catalyseur disponibles."] } }
	end
	-- Campagne la plus récente de ns.CAMPAIGNS trouvée en jeu : chapitres faits (détail en infobulle).
	local known = KnownCampaigns()
	local latest = known[#known] and known[#known].entry
	if latest then
		columns[#columns + 1] = { L["Campagne"], function(sections)
			return CampaignProgressText(select(2, CampaignValue(sections.S, latest))) or ""
		end, id = "campaign", sort = function(sections)
			return tonumber(tostring(select(2, CampaignValue(sections.S, latest)) or ""):match("^(%d+)/"))
		end, tip = { CampaignName(latest.ids[1], latest), L["Chapitres terminés de la campagne la plus récente (%s). Toutes "
			.. "les campagnes : infobulle du personnage."]:format(latest.patch) } }
	end
	-- Semaine : nombres (détail en infobulle).
	for _, week in ipairs({
		{ L["Traques"], "prey", L["Traques faites cette semaine (toutes difficultés)."] },
		{ L["Gouffres"], "delves", L["Gouffres et activités du monde de la semaine (tous paliers)."] },
		{ L["Donjons"], "dungeons", L["Donjons de la semaine : héroïques, mythiques, mythiques+, et "
			.. "normaux / avec suivants comptés à l'entrée."] },
		{ L["Raids"], "raid", L["Boss de raid tués cette semaine (toutes difficultés)."] },
	}) do
		columns[#columns + 1] = { week[1], function(sections)
			return WeeklyCount(WeeklyTotals(sections)[week[2]])
		end, id = week[2], sort = function(sections)
			return WeeklyTotals(sections)[week[2]]
		end, always = true, tip = { week[1], week[3] } }
	end
	return columns
end

-- TRI PAR COLONNE (clic sur un en-tête, comme Polypode Data) : sortColumn = "name" ou id de
-- colonne, sortDesc = ordre inverse ; gardés dans PolypodeSuiviDB. Sans tri choisi : ordre de
-- l'équipe (leader en tête) ou alphabétique. Premier clic : noms de A à Z, nombres du plus grand
-- au plus petit ; clic suivant sur la même colonne : ordre inverse. Sans valeur : toujours en bas.
local SORT_UP = "|TInterface\\Buttons\\Arrow-Up-Up:12:12:0:-2|t"
local SORT_DOWN = "|TInterface\\Buttons\\Arrow-Down-Up:12:12:0:2|t"

-- Lettres accentuées (UTF-8) ramenées à leur lettre de base, pour trier les noms sans accents.
local ACCENT_MAP = {}
for base, letters in pairs({ a = "àáâãäåÀÁÂÃÄÅ", c = "çÇ", e = "èéêëÈÉÊË", i = "ìíîïÌÍÎÏ", n = "ñÑ",
	o = "òóôõöøÒÓÔÕÖØ", u = "ùúûüÙÚÛÜ", y = "ýÿÝ", ae = "æÆ", oe = "œŒ", ss = "ß" }) do
	for letter in letters:gmatch("[\195\197][\128-\191]") do
		ACCENT_MAP[letter] = base
	end
end

local function Normalize(text)
	return (tostring(text or ""):gsub("[\195\197][\128-\191]", ACCENT_MAP):lower())
end

local function SetSort(column)
	local settings = SuiviSettings()
	if settings.sortColumn == column then
		settings.sortDesc = not settings.sortDesc
	else
		settings.sortColumn = column
		settings.sortDesc = column ~= "name" -- nombres : du plus grand au plus petit
	end
	P.RefreshSuivi()
end

-- Flèche du tri en cours sur l'en-tête de la colonne column, sinon "".
local function SortMark(column)
	local settings = SuiviSettings()
	if column == nil or settings.sortColumn ~= column then
		return ""
	end
	return " " .. (settings.sortDesc and SORT_DOWN or SORT_UP)
end

-- Trie les personnages (items { key = }) selon le tri choisi ; colonne disparue (écus d'une autre
-- saison...) : ordre inchangé.
local function SortItems(items, columns)
	local settings = SuiviSettings()
	local sortColumn = settings.sortColumn
	local column
	for _, candidate in ipairs(columns) do
		if candidate.id == sortColumn and candidate.sort then
			column = candidate
		end
	end
	if sortColumn ~= "name" and not column then
		return
	end
	local values, names = {}, {}
	for _, item in ipairs(items) do
		names[item.key] = Normalize(P.GetDisplayName(item.key))
		if column then
			local sections = DataFor(item.key)
			local ok, value = pcall(column.sort, sections or {})
			values[item.key] = sections and ok and tonumber(value) or nil
		end
	end
	local desc = settings.sortDesc
	table.sort(items, function(a, b)
		if column then
			local va, vb = values[a.key], values[b.key]
			if va ~= vb then
				if va == nil or vb == nil then
					return vb == nil -- sans valeur : toujours en bas
				end
				if desc then
					return va > vb
				end
				return va < vb
			end
		elseif names[a.key] ~= names[b.key] then
			if desc then
				return names[a.key] > names[b.key]
			end
			return names[a.key] < names[b.key]
		end
		return names[a.key] < names[b.key]
	end)
end

-- Nom d'un personnage (enveloppe à gauche : courrier non lu, ou courrier qui expire bientôt).
local function FormatMember(item)
	if item.accountHeader then
		return P.AccountHeaderText(item)
	end
	if item.groupHeader then
		return "" -- ligne des groupes de colonnes : libellés placés par LayoutCells
	end
	if item.accessRow then
		local sections = DataFor(item.key)
		return "      " .. ns.DiscoveryAccessRow(sections and sections.K, item.access)
	end
	if item.columnHeader then
		return "|cffffd200" .. L["Personnage"] .. "|r" .. SortMark("name")
	end
	local text = CharacterName(item.key)
	local sections = DataFor(item.key)
	if not sections then
		return text .. "  |cff999999" .. L["pas d'infos (Polypode Suivi absent ou pas encore reçu)"] .. "|r"
	end
	local unread, expires = MailState(sections)
	if unread or (expires and expires - GetServerTime() < MAIL_WARNING) then
		text = MAIL_ICON .. " " .. text
	end
	if item.expandable then
		text = "|cff999999" .. (item.expanded and "-" or "+") .. "|r " .. text
	end
	return text
end

function ns.LegacyTotals()
	local totals = {}
	local function Note(key, legacy)
		local earned = tonumber(legacy and legacy.e)
		local token = earned and ns.LegacyToken(key)
		if token and (not totals[token] or earned > totals[token].e) then
			-- x : plafond par personnage, s'il est un jour sous les points gagnés.
			local cap = tonumber(legacy.x)
			totals[token] = { e = earned, x = cap and cap > 0 and math.min(cap, earned) or earned }
		end
	end
	for key, entry in pairs(received) do
		Note(key, entry.sections and entry.sections.H)
	end
	Note(P.GetCharKey(), (OwnSections() or {}).H)
	return totals
end

-- Case « par compte » de la ligne d'en-tête (Polypode 2.43) ; masquée sur les autres lignes.
function ns.UpdateAccountCheck(row, data)
	if not P.UpdateAccountCheck then
		return
	end
	local room = listPanel:GetWidth() - 28
	for _, width in ipairs(memberColumns) do
		room = room - (width > 0 and width + COLUMN_GAP or 0)
	end
	P.UpdateAccountCheck(row, data.columnHeader and { checked = SuiviSettings().groupByAccount, room = room,
		onToggle = function(checked)
			SuiviSettings().groupByAccount = checked
			P.RefreshSuivi()
		end } or nil)
end

-- Déplie ou replie les accès d'un personnage (WoW Forever), gardé par personnage joué.
function ns.ToggleAccess(key)
	local settings = SuiviSettings()
	settings.expandedAccess = settings.expandedAccess or {}
	settings.expandedAccess[key] = not settings.expandedAccess[key] or nil
	P.RefreshSuivi()
end

-- Remplit item.cells de chaque personnage, ajoute la ligne d'en-tête en tête de liste et mesure
-- les colonnes (une colonne vide chez tous est masquée, sauf celles de la semaine).
local function BuildMemberTable(items)
	local columns = MemberColumns()
	SortItems(items, columns)
	local header = { columnHeader = true, cells = {}, tips = {}, ids = {} }
	local used = {}
	local legacyTotals = not IS_RETAIL and ns.LegacyTotals() or nil
	for _, item in ipairs(items) do
		local sections = DataFor(item.key)
		if legacyTotals then
			sections = ns.WithAccountLegacy(item.key, sections, legacyTotals)
		end
		item.cells = {}
		item.cellTips = {}
		local key = item.key
		item.onCellClick = not IS_RETAIL and function()
			ns.ToggleAccess(key)
		end or nil
		for i, column in ipairs(columns) do
			local cell = sections and column[2](sections) or ""
			item.cells[i] = cell
			if sections and column.cellTip and cell ~= "" then
				local tipFn = column.cellTip
				item.cellTips[i] = function()
					return tipFn(sections)
				end
			end
			used[i] = used[i] or cell ~= "" or (column.always and sections ~= nil)
		end
	end
	if not measure then
		measure = frame:CreateFontString(nil, "OVERLAY", Font("GameFontHighlight"))
		measure:Hide()
	end
	local function Width(text)
		measure:SetText(text)
		return math.ceil(measure:GetStringWidth())
	end
	wipe(memberColumns)
	for i, column in ipairs(columns) do
		header.cells[i] = "|cffffd200" .. column[1] .. "|r" .. SortMark(column.id)
		header.tips[i] = column.tip
		header.ids[i] = column.sort and column.id
		local width = 0
		if used[i] then
			width = Width(header.cells[i])
			for _, item in ipairs(items) do
				width = math.max(width, Width(item.cells[i]))
			end
		end
		memberColumns[i] = width
	end
	table.insert(items, 1, header)
	-- Groupes de colonnes (WoW Forever : Héritage, Découverte, Accès) : une ligne au-dessus des
	-- en-têtes, chaque libellé au-dessus de ses colonnes consécutives (LayoutCells).
	local spans = {}
	for i, column in ipairs(columns) do
		local last = spans[#spans]
		if column.group then
			if last and last.group == column.group and last.last == i - 1 then
				last.last = i
			else
				spans[#spans + 1] = { first = i, last = i, group = column.group }
			end
		end
	end
	for _, span in ipairs(spans) do
		if span.group == "legacy" then
			-- Points gagnés et défis du compte du personnage joué (autres comptes : survol des cases).
			local legacy = (OwnSections() or {}).H or {}
			local parts = { L["Héritage"] .. (legacy.e and (" |cffffffff" .. legacy.e .. (legacy.m and ("/" .. legacy.m) or "") .. "|r") or "") }
			if legacy.d then
				parts[#parts + 1] = L["Défis"] .. " |cffffffff" .. legacy.d .. "/" .. legacy.t .. "|r"
			end
			span.label = table.concat(parts, "  ·  ")
			span.tip = { L["Héritage du compte"], L["Points gagnés par les défis, communs au compte du personnage joué / "
				.. "maximum, et défis faits / total. Autres comptes : survol des cases de leurs personnages."],
				function(tooltip)
					if ns.AddLegacyRewardLines then
						ns.AddLegacyRewardLines(tooltip)
					end
					if ns.AddLegacyChallengeLines then
						ns.AddLegacyChallengeLines(tooltip)
					end
				end }
		elseif span.group == "training" then
			span.label = L["Achats"]
		else
			span.label = L["Découverte"]
		end
	end
	memberColumns.spans = spans -- libellés des groupes, ligne des groupes (LayoutCells)
	-- Lignes dépliées (WoW Forever) : une par accès sous chaque personnage déplié.
	if ns.DiscoveryAccessRow and ns.DiscoveryAccessCount then
		local expanded = SuiviSettings().expandedAccess or {}
		local index = 2 -- après l'en-tête
		while index <= #items do
			local item = items[index]
			local sections = item.key and DataFor(item.key)
			if sections and ns.DiscoveryHasAccess and ns.DiscoveryHasAccess(sections.K) then
				item.expandable = true
				item.expanded = expanded[item.key] and true or false
				if item.expanded then
					for n = 1, ns.DiscoveryAccessCount do
						index = index + 1
						local accessItem = { accessRow = true, key = item.key, access = n, cells = {} }
						for i, column in ipairs(columns) do
							accessItem.cells[i] = ""
							if column.id == "access" and memberColumns[i] > 0 then
								accessItem.cells[i] = ns.DiscoveryAccessCell(sections.K, n)
								memberColumns[i] = math.max(memberColumns[i], Width(accessItem.cells[i]))
							end
						end
						table.insert(items, index, accessItem)
					end
				end
			end
			index = index + 1
		end
	end
	if SuiviSettings().groupByAccount and P.GroupItemsByAccount then
		table.remove(items, 1)
		items = P.GroupItemsByAccount(items, CollapsedSet("collapsedAccounts"))
		table.insert(items, 1, header)
	end
	if #spans > 0 then
		table.insert(items, 1, { groupHeader = true, groupSpans = spans })
	end
	return items
end

-- Zone survolable d'une cellule d'en-tête : infobulle de la colonne (hover.tip), et clic = trier
-- par cette colonne (hover.sortID, SetSort).
local function CellHover(row, i)
	row.cellHovers = row.cellHovers or {}
	local hover = row.cellHovers[i]
	if not hover then
		hover = CreateFrame("Button", nil, row)
		hover:SetFrameLevel(row:GetFrameLevel() + 2)
		local highlight = hover:CreateTexture(nil, "HIGHLIGHT")
		highlight:SetAllPoints()
		highlight:SetColorTexture(1, 1, 1, 0.08)
		hover:SetScript("OnClick", function(self)
			if self.sortID then
				SetSort(self.sortID)
			elseif self.onClick then
				self.onClick()
			end
		end)
		hover:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			if self.tipLines then -- case d'un personnage : lignes calculées au survol
				local ok, lines = pcall(self.tipLines)
				lines = ok and lines or {}
				GameTooltip:AddLine(lines[1] or "")
				for i = 2, #lines do
					GameTooltip:AddLine(lines[i], 1, 1, 1)
				end
				ShowTooltip()
				return
			end
			GameTooltip:AddLine(self.tip[1])
			GameTooltip:AddLine(self.tip[2], 1, 1, 1)
			if self.tip[3] then -- lignes en plus calculées au survol (Héritage, Legacy.lua)
				pcall(self.tip[3], GameTooltip)
			end
			if self.sortID then
				GameTooltip:AddLine(L["Clic : trier par cette colonne (clic suivant : ordre inverse)"], 0.6, 0.6, 0.6)
			end
			ShowTooltip()
		end)
		hover:SetScript("OnLeave", GameTooltip_Hide)
		row.cellHovers[i] = hover
	end
	return hover
end

-- Place les cellules d'une ligne du tableau (lignes recyclées : tout est recalculé ici).
local function LayoutCells(row, data)
	row.cells = row.cells or {}
	for _, hover in pairs(row.cellHovers or {}) do
		hover:Hide()
	end
	local cells = data.cells or {}
	local offset = -4
	local firstCell
	local positions = {} -- [colonne] = { right, width } (décalages depuis le bord droit)
	for i = #memberColumns, 1, -1 do
		if memberColumns[i] > 0 then
			positions[i] = { right = offset, width = memberColumns[i] }
			offset = offset - memberColumns[i] - COLUMN_GAP
		end
	end
	offset = -4
	for i = #memberColumns, 1, -1 do
		local cell = row.cells[i]
		if not cell then
			cell = row:CreateFontString(nil, "OVERLAY", Font("GameFontHighlight"))
			cell:SetJustifyH("RIGHT")
			cell:SetWordWrap(false)
			row.cells[i] = cell
		end
		local width = memberColumns[i]
		if width > 0 and data.cells then
			cell:ClearAllPoints()
			cell:SetPoint("RIGHT", row, "RIGHT", offset, 0)
			cell:SetWidth(width)
			cell:SetText(cells[i] or "")
			cell:Show()
			offset = offset - width - COLUMN_GAP
			if not data.accessRow or (cells[i] or "") ~= "" then
				firstCell = cell
			end
			local tip = data.tips and data.tips[i]
			local cellTip = data.cellTips and data.cellTips[i]
			if tip or cellTip then
				local hover = CellHover(row, i)
				hover.tip = tip
				hover.tipLines = cellTip
				hover.onClick = data.onCellClick
				hover.sortID = data.ids and data.ids[i] or nil
				hover:ClearAllPoints()
				hover:SetPoint("TOP", row, "TOP")
				hover:SetPoint("BOTTOM", row, "BOTTOM")
				hover:SetPoint("LEFT", cell, "LEFT", -COLUMN_GAP / 2, 0)
				hover:SetPoint("RIGHT", cell, "RIGHT", COLUMN_GAP / 2, 0)
				hover:Show()
			end
		else
			cell:Hide()
		end
	end
	for i = #memberColumns + 1, #row.cells do
		row.cells[i]:Hide()
	end
	-- Groupes de colonnes (WoW Forever) : bornes de chaque groupe (décalages depuis le bord droit,
	-- colonnes masquées ignorées : right = la plus à droite, left = la plus à gauche), libellé
	-- centré au-dessus de ses colonnes sur la ligne des groupes (survol : tip du groupe).
	row.groupLabels = row.groupLabels or {}
	local shown = 0
	local spans = data.groupHeader and memberColumns.spans or {}
	for _, span in ipairs(spans) do
		local left, right
		for i = span.first, span.last do
			local pos = positions[i]
			if pos then
				right = math.max(right or pos.right, pos.right)
				left = math.min(left or (pos.right - pos.width), pos.right - pos.width)
			end
		end
		if left then
			do
				shown = shown + 1
				local label = row.groupLabels[shown]
				if not label then
					label = row:CreateFontString(nil, "OVERLAY", Font("GameFontHighlight"))
					label:SetJustifyH("CENTER")
					label:SetWordWrap(false)
					label.hover = CreateFrame("Button", nil, row)
					label.hover:SetFrameLevel(row:GetFrameLevel() + 2)
					label.hover:SetScript("OnEnter", function(self)
						local groupTip = self.tip
						if not groupTip then
							return
						end
						GameTooltip:SetOwner(self, "ANCHOR_TOP")
						GameTooltip:AddLine(groupTip[1])
						GameTooltip:AddLine(groupTip[2], 1, 1, 1)
						if groupTip[3] then
							pcall(groupTip[3], GameTooltip)
						end
						ShowTooltip()
					end)
					label.hover:SetScript("OnLeave", GameTooltip_Hide)
					row.groupLabels[shown] = label
				end
				label:SetTextColor(1, 0.82, 0)
				label:ClearAllPoints()
				label:SetPoint("LEFT", row, "RIGHT", left - COLUMN_GAP / 2, 0)
				label:SetPoint("RIGHT", row, "RIGHT", right + COLUMN_GAP / 2, 0)
				label:SetText(span.label or "")
				label:Show()
				label.hover.tip = span.tip
				label.hover:ClearAllPoints()
				label.hover:SetAllPoints(label)
				label.hover:SetShown(span.tip ~= nil)
			end
		end
	end
	for i = shown + 1, #row.groupLabels do
		row.groupLabels[i]:Hide()
		row.groupLabels[i].hover:Hide()
	end
	return firstCell
end

-- Date d'information en clair : « à l'instant », « il y a n min / h », sinon « du jj/mm à hh:mm ».
local function FormatWhen(at)
	local minutes = math.floor((GetServerTime() - at) / 60)
	if minutes < 1 then
		return L["à l'instant"]
	elseif minutes < 60 then
		return L["il y a %d min"]:format(minutes)
	elseif minutes < 24 * 60 then
		return L["il y a %d h"]:format(math.floor(minutes / 60))
	end
	return L["du %s"]:format(date(L["%d/%m à %H:%M"], at))
end

local function MemberTooltip(item)
	local lines = { P.GetDisplayName(item.key) }
	local sections, at, vaultReset = DataFor(item.key)
	if not sections then
		lines[#lines + 1] = "|cff999999" .. L["Pas d'infos : Polypode Suivi absent chez ce personnage, ou pas encore reçu."] .. "|r"
		return lines
	end
	if item.key ~= P.GetCharKey() then
		lines[#lines + 1] = "|cff999999" .. L["Infos %s"]:format(FormatWhen(at)) .. "|r"
	end
	if IS_RETAIL and vaultReset then
		lines[#lines + 1] = "|cff999999" .. L["Grande chambre forte remise à zéro (réinitialisation hebdomadaire depuis ces infos)"]
			.. "|r"
	end

	-- Cette semaine : détail par difficulté (Retail seulement : traques, gouffres, chambre forte...).
	local week = sections.W or {}
	if IS_RETAIL then
		lines[#lines + 1] = " "
		lines[#lines + 1] = "|cffffd200" .. L["Cette semaine"] .. "|r"
		local prey = {}
		for difficulty, label in ipairs({ L["Normal"], L["Difficile"], L["Cauchemar"] }) do
			prey[#prey + 1] = label .. " " .. (tonumber(week["t" .. difficulty]) or 0) .. "/4"
		end
		lines[#lines + 1] = "  " .. L["Traque : %s"]:format(table.concat(prey, ", "))
		local delves = {}
		for key, count in pairs(week) do
			local tier = tonumber(key:match("^d(%d+)$"))
			if tier then
				delves[#delves + 1] = { tier = tier, count = count }
			end
		end
		table.sort(delves, function(a, b)
			return a.tier > b.tier
		end)
		local delveParts = {}
		for _, delve in ipairs(delves) do
			delveParts[#delveParts + 1] = (delve.tier > 1 and L["palier %d"]:format(delve.tier) or L["palier 1 / activités du monde"])
				.. " ×" .. delve.count
		end
		lines[#lines + 1] = "  " .. L["Gouffres : %s"]:format(#delveParts > 0 and table.concat(delveParts, ", ") or L["aucun"])
		local dungeons = {}
		for key, label in pairs({ n = L["normal*"], f = L["avec suivants*"], h = L["héroïque"], m = L["mythique"],
			p = L["mythique+"] }) do
			if week[key] then
				dungeons[#dungeons + 1] = label .. " ×" .. week[key]
			end
		end
		table.sort(dungeons)
		local keys = week.k and tostring(week.k):gsub("%.", ", ")
		lines[#lines + 1] = "  " .. L["Donjons : %s"]:format(#dungeons > 0 and table.concat(dungeons, ", ") or L["aucun"])
			.. (keys and (" " .. L["(clés %s)"]:format(keys)) or "")
		if week.n or week.f then
			lines[#lines + 1] = "  |cff999999" .. L["* compté à l'entrée dans le donjon (non suivi par WoW)"] .. "|r"
		end
		local raids = {}
		for _, difficultyID in ipairs({ 17, 14, 15, 16 }) do
			local count = week["r" .. difficultyID]
			if count then
				local name = GetDifficultyInfo and GetDifficultyInfo(difficultyID)
				raids[#raids + 1] = (name or L["difficulté %s"]:format(difficultyID)) .. " ×" .. count
			end
		end
		lines[#lines + 1] = "  " .. L["Raid (boss) : %s"]:format(#raids > 0 and table.concat(raids, ", ") or L["aucun"])
	end

	-- Courrier : non lu, puis le dernier relevé de la boîte aux lettres (nombre, expiration).
	local unread, expires = MailState(sections)
	local mail = sections.M
	if unread or (mail and mail.s) then
		lines[#lines + 1] = " "
		lines[#lines + 1] = MAIL_ICON .. " " .. "|cffffd200" .. (unread and L["Courrier non lu"] or L["Courrier"]) .. "|r"
		if mail and mail.s then
			lines[#lines + 1] = "  " .. L["%d non lu(s) sur %d courrier(s)"]:format(tonumber(mail.u) or 0, tonumber(mail.t) or 0)
			if expires then
				local soon = expires - GetServerTime() < MAIL_WARNING
				lines[#lines + 1] = "  " .. (soon and "|cffff4040" or "") .. L["Expiration la plus proche : le %s"]
					:format(date(L["%d/%m à %H:%M"], expires)) .. (soon and "|r" or "")
			end
			lines[#lines + 1] = "  |cff999999" .. L["Relevé à la boîte aux lettres %s"]:format(FormatWhen(tonumber(mail.s))) .. "|r"
		else
			lines[#lines + 1] = "  |cff999999" .. L["Nombre et expiration : ouvrez la boîte aux lettres de ce personnage"] .. "|r"
		end
	end

	-- WoW Forever : Héritage, puis rien d'autre (chambre forte, écus, ressources, renommées, runes,
	-- campagnes, exploration : propres à Retail).
	if not IS_RETAIL then
		lines[#lines + 1] = " "
		lines[#lines + 1] = "|cff999999" .. L["Survol d'une case : détail de la colonne. Clic : accès aux donjons et raids."]
			.. "|r"
		return lines
	end

	-- Grande chambre forte : une ligne par rangée, cases atteintes en vert.
	lines[#lines + 1] = " "
	lines[#lines + 1] = "|cffffd200" .. L["Grande chambre forte"] .. "|r"
	for _, row in ipairs(VAULT_ROWS) do
		local cells = {}
		for i = 1, 3 do
			local value = sections.V and sections.V[row[1] .. i]
			if value then
				local progress, threshold = value:match("^(%d+)/(%d+)$")
				local done = progress and tonumber(threshold) > 0 and tonumber(progress) >= tonumber(threshold)
				cells[#cells + 1] = done and ("|cff40ff40" .. value .. "|r") or value
			end
		end
		if #cells > 0 then
			lines[#lines + 1] = "  " .. L["%s : %s"]:format(row[3], table.concat(cells, "   "))
		end
	end

	-- Écus.
	local crestLines = {}
	for _, id in ipairs(CrestIDs()) do
		local quantity = sections.C and sections.C[tostring(id)]
		local info = CurrencyInfo(id)
		if quantity and info then
			crestLines[#crestLines + 1] = "  " .. Icon(info.iconFileID) .. " " .. L["%s : %s"]:format(info.name, quantity)
		end
	end
	if #crestLines > 0 then
		lines[#lines + 1] = " "
		lines[#lines + 1] = "|cffffd200" .. L["Amélioration d'objet"] .. "|r"
		for _, line in ipairs(crestLines) do
			lines[#lines + 1] = line
		end
	end

	-- Ressources possédées.
	local resourceLines = {}
	for _, resource in ipairs(RESOURCES) do
		local kind, id = resource[1], resource[2]
		local quantity = sections.R and sections.R[kind .. id]
		if quantity then
			local name, icon
			if kind == "c" then
				local info = CurrencyInfo(id)
				name, icon = info and info.name, info and info.iconFileID
			else
				name = C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
				icon = C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)
			end
			resourceLines[#resourceLines + 1] = "  " .. Icon(icon) .. " " .. L["%s : %s"]:format(name or L["n° %s"]:format(id), quantity)
		end
	end
	if #resourceLines > 0 then
		lines[#lines + 1] = " "
		lines[#lines + 1] = "|cffffd200" .. L["Ressources"] .. "|r"
		for _, line in ipairs(resourceLines) do
			lines[#lines + 1] = line
		end
	end

	-- Renommées (option showFactions).
	local factionLines = {}
	for id, level in pairs(SuiviSettings().showFactions and sections.F or {}) do
		local faction = C_MajorFactions and C_MajorFactions.GetMajorFactionData
			and C_MajorFactions.GetMajorFactionData(tonumber(id))
		factionLines[#factionLines + 1] = "  " .. L["%s : renom %s"]:format(faction and faction.name or L["Faction %s"]:format(id), level)
	end
	if #factionLines > 0 then
		table.sort(factionLines)
		lines[#lines + 1] = " "
		lines[#lines + 1] = "|cffffd200" .. L["Renommées"] .. "|r"
		for _, line in ipairs(factionLines) do
			lines[#lines + 1] = line
		end
	end

	-- Runes de pouvoir.
	local runes = tonumber(sections.P and sections.P.u)
	if runes then
		lines[#lines + 1] = " "
		lines[#lines + 1] = "|cffffd200" .. L["Runes de pouvoir"] .. "|r"
		lines[#lines + 1] = "  " .. L["%d point(s) à dépenser"]:format(runes)
			.. ((sections.P.b == 1 or sections.P.b == "1") and " |cff40ff40" .. L["(une rune achetable)"] .. "|r" or "")
	end

	-- Campagnes : par extension, « patch – nom : faits/total », l'extension en cours d'abord (toutes
	-- ses campagnes), puis les précédentes de la plus récente à la plus ancienne (option
	-- showOldCampaigns : celles en cours, et le nombre de terminées), puis celles hors liste.
	local campaigns = sections.S
	if campaigns and next(campaigns) then
		local known, byID = KnownCampaigns()
		local current = GetClientDisplayExpansionLevel and GetClientDisplayExpansionLevel()
		local groups, order = {}, {}
		for _, campaign in ipairs(known) do
			local entry = campaign.entry
			local id, value = CampaignValue(campaigns, entry)
			local done, total = tostring(value or ""):match("^(%d+)/(%d+)")
			local isCurrent = entry.expansion == current
			if done and (isCurrent or SuiviSettings().showOldCampaigns) then
				local group = groups[entry.expansion]
				if not group then
					group = { expansion = entry.expansion, lines = {}, finished = 0 }
					groups[entry.expansion] = group
					order[#order + 1] = group
				end
				done, total = tonumber(done), tonumber(total)
				if isCurrent or (done > 0 and done < total) then
					group.lines[#group.lines + 1] = "    " .. L["%s : %s"]:format(entry.patch .. " – " .. CampaignName(id, entry),
						CampaignProgressText(value))
					local failure = CampaignFailure(value) -- campagne bloquée : ce qu'il faut faire
					if failure then
						group.lines[#group.lines + 1] = "      |cff999999" .. failure .. "|r"
					end
				elseif done >= total then
					group.finished = group.finished + 1
				end
			end
		end
		table.sort(order, function(a, b)
			if (a.expansion == current) ~= (b.expansion == current) then
				return a.expansion == current
			end
			return a.expansion > b.expansion
		end)
		local campaignLines = {}
		for _, group in ipairs(order) do
			if #group.lines > 0 or group.finished > 0 then
				campaignLines[#campaignLines + 1] = "  " .. (_G["EXPANSION_NAME" .. group.expansion]
					or L["Extension %s"]:format(group.expansion))
				for _, line in ipairs(group.lines) do
					campaignLines[#campaignLines + 1] = line
				end
				if group.finished > 0 then
					campaignLines[#campaignLines + 1] = "    |cff40ff40" .. L["%d campagne(s) terminée(s)"]:format(group.finished) .. "|r"
				end
			end
		end
		local others = {}
		for id, value in pairs(campaigns) do
			local progress = tonumber(id) and not byID[tonumber(id)] and CampaignProgressText(value)
			if progress then
				others[#others + 1] = "    " .. L["%s : %s"]:format(CampaignName(tonumber(id)), progress)
			end
		end
		if #others > 0 then
			table.sort(others)
			campaignLines[#campaignLines + 1] = "  " .. L["Autres campagnes"]
			for _, line in ipairs(others) do
				campaignLines[#campaignLines + 1] = line
			end
		end
		if #campaignLines > 0 then
			lines[#lines + 1] = " "
			lines[#lines + 1] = "|cffffd200" .. L["Campagnes (chapitres)"] .. "|r"
			for _, line in ipairs(campaignLines) do
				lines[#lines + 1] = line
			end
		end
	end

	-- Exploration : gouffres, donjons et raids où le personnage est entré cette semaine.
	local explored = { g = {}, d = {}, r = {} }
	local anyExplored = false
	for key, count in pairs(week) do
		local kind, instanceID, difficultyID = key:match("^x(%a)(%d+)%-(%d+)$")
		if kind and explored[kind] then
			instanceID, difficultyID = tonumber(instanceID), tonumber(difficultyID)
			local name = GetRealZoneText and GetRealZoneText(instanceID)
			local text = (name and name ~= "") and name or L["instance %s"]:format(instanceID)
			local difficulty = kind ~= "g" and GetDifficultyInfo and GetDifficultyInfo(difficultyID)
			if difficulty then
				text = text .. " (" .. difficulty .. ")"
			end
			count = tonumber(count) or 1
			explored[kind][#explored[kind] + 1] = count > 1 and (text .. " ×" .. count) or text
			anyExplored = true
		end
	end
	if anyExplored then
		lines[#lines + 1] = " "
		lines[#lines + 1] = "|cffffd200" .. L["Exploration"] .. "|r"
		for _, group in ipairs({ { "g", L["Gouffres"] }, { "d", L["Donjons"] }, { "r", L["Raids"] } }) do
			local names = explored[group[1]]
			if #names > 0 then
				table.sort(names)
				lines[#lines + 1] = "  " .. L["%s : %s"]:format(group[2], table.concat(names, ", "))
			end
		end
		lines[#lines + 1] = "  |cff999999" .. L["Noté à l'entrée, cette semaine (retour dans les 2 h non recompté)"] .. "|r"
	end
	return lines
end

-- Membres de l'équipe sélectionnée (leader en tête), ou tous les personnages sauvegardés encore
-- dans le roster (option showAll), filtrés par « Joués depuis » ; texte d'en-tête et de liste vide.
-- Titres de la liste par panneau : tous les personnages, sans équipe, équipe (rangés dans ns : le
-- fichier frôle la limite de 200 variables locales).
ns.PANEL_HEADERS = {
	summary = { all = L["Suivi : tous les personnages"], none = L["Suivi de l'équipe"], team = L["Suivi de l'équipe « %s »"] },
	quest = { all = L["Quêtes : tous les personnages"], none = L["Quêtes de l'équipe"], team = L["Quêtes de l'équipe « %s »"] },
	campaign = { all = L["Campagnes : tous les personnages"], none = L["Campagnes de l'équipe"],
		team = L["Campagnes de l'équipe « %s »"] },
	activity = { all = L["Activités : tous les personnages"], none = L["Activités de l'équipe"],
		team = L["Activités de l'équipe « %s »"] },
}

local function BuildItems(panel)
	local titles = ns.PANEL_HEADERS[panel] or ns.PANEL_HEADERS.summary
	local items, header, emptyText
	if ShowAll() then
		local set = { [P.GetCharKey()] = true }
		for key in pairs(received) do
			if P.GetCharacter(key) then
				set[key] = true
			end
		end
		items, header, emptyText = P.SortedKeyItems(set), titles.all, L["Aucune information enregistrée."]
	else
		local team = P.GetSelectedTeam()
		if not team then
			return {}, titles.none, L["Sélectionnez une équipe."]
		end
		local leader = P.GetTeamLeader(team)
		items = P.SortedKeyItems(P.GetTeamMembers(team) or {}, function(key)
			return key == leader
		end)
		header, emptyText = titles.team:format(team), L["Aucun personnage dans l'équipe."]
	end
	local choice = ns.PlayedChoice()
	if choice[3] then
		local total = #items
		items = ns.FilterPlayed(items)
		header = header .. " |cff999999" .. L["(joués depuis %s : %d/%d)"]:format(choice[2], #items, total) .. "|r"
		emptyText = L["Aucun personnage joué depuis %s."]:format(choice[2])
	end
	return items, header, emptyText
end

-- Panneaux « Activités », « Campagnes », « Quêtes » : un seul à la fois ; le bouton du panneau
-- affiché revient au résumé.
local PANEL_MODES = { "activityMode", "campaignMode", "questMode" }

local function TogglePanel(mode)
	local settings = SuiviSettings()
	local shown = not settings[mode]
	for _, other in ipairs(PANEL_MODES) do
		settings[other] = false
	end
	settings[mode] = shown
	P.RefreshSuivi()
end

-- Clic sur une quête : ouvre le journal de quêtes (carte du monde) sur son détail ; journal simple
-- si l'API manque. La fenêtre se ferme, pour ne pas masquer la carte.
local function OpenInQuestLog(item)
	if not InOwnLog(item.questID) then
		UIErrorsFrame:AddMessage(L["« %s » n'est pas dans votre journal de quêtes."]:format(item.title), 1, 0.1, 0.1)
		return
	end
	frame:Hide()
	-- Différé d'une image : la carte s'ouvre après le traitement du clic.
	C_Timer.After(0, function()
		if QuestMapFrame_OpenToQuestDetails then
			QuestMapFrame_OpenToQuestDetails(item.questID)
		else
			if C_QuestLog.SetSelectedQuest then
				C_QuestLog.SetSelectedQuest(item.questID)
			end
			if ToggleQuestLog then
				ToggleQuestLog()
			end
		end
	end)
end

-- Ouvre Options > AddOns > Polypode > Suivi (bouton Options de la fenêtre, clic droit sur le bouton
-- « Suivi » de Polypode et de la barre flottante) ; ferme la fenêtre pour ne pas masquer le panneau.
local function OpenSuiviOptions()
	if settingsCategory and Settings and Settings.OpenToCategory then
		if frame then
			frame:Hide()
		end
		Settings.OpenToCategory(settingsCategory:GetID())
	end
end

local function Build()
	frame = CreateFrame("Frame", "PolypodeSuiviFrame", UIParent, "BackdropTemplate")
	local settings = SuiviSettings()
	frame:SetSize(math.max(settings.width or DEFAULTS.width, MIN_WIDTH),
		math.max(settings.height or DEFAULTS.height, MIN_HEIGHT))
	frame:SetPoint("CENTER")
	frame:SetFrameStrata("DIALOG")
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
	tinsert(UISpecialFrames, "PolypodeSuiviFrame") -- Échap ferme la fenêtre

	local title = frame:CreateFontString(nil, "OVERLAY", Font("GameFontNormalLarge"))
	title:SetPoint("TOP", 0, -14)
	title:SetText(L["Suivi de l'équipe"])
	frame.TitleText = title

	local closeBtn = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	closeBtn:SetPoint("TOPRIGHT", -4, -4)
	frame.CloseButton = closeBtn

	-- Bouton « Activités » / « Résumé » (en haut à droite) : bascule entre le résumé par
	-- personnage et le panneau des activités (option activityMode).
	local activityBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	activityBtn:SetSize(80, 20)
	activityBtn:SetPoint("RIGHT", closeBtn, "LEFT", -4, 0)
	activityBtn:SetScript("OnClick", function()
		TogglePanel("activityMode")
	end)
	activityBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(SuiviSettings().activityMode and L["Résumé"] or L["Activités"])
		GameTooltip:AddLine(SuiviSettings().activityMode
			and L["Revient au résumé par personnage (coffre, écus, ressources, runes)."]
			or L["Affiche les activités de l'extension (gouffres, traque, factions...) avec, à droite de "
				.. "chacune, les personnages qui l'ont faite (vert) ou commencée (jaune)."], 1, 1, 1)
		ShowTooltip()
	end)
	activityBtn:SetScript("OnLeave", GameTooltip_Hide)
	frame.activityButton = activityBtn
	P.ui.suiviActivityButton = activityBtn

	-- Bouton « Campagnes » / « Résumé » (à gauche de « Activités ») : panneau des campagnes
	-- (option campaignMode).
	local campaignBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	campaignBtn:SetSize(84, 20)
	campaignBtn:SetPoint("RIGHT", activityBtn, "LEFT", -4, 0)
	campaignBtn:SetScript("OnClick", function()
		TogglePanel("campaignMode")
	end)
	campaignBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(SuiviSettings().campaignMode and L["Résumé"] or L["Campagnes"])
		GameTooltip:AddLine(SuiviSettings().campaignMode
			and L["Revient au résumé par personnage (coffre, écus, ressources, runes)."]
			or L["Affiche toutes les campagnes, par extension, avec à droite de chacune les personnages "
				.. "qui l'ont finie (vert), commencée (jaune) ou pas faite (rouge). Survol d'une "
				.. "campagne : avancement de chacun."], 1, 1, 1)
		ShowTooltip()
	end)
	campaignBtn:SetScript("OnLeave", GameTooltip_Hide)
	frame.campaignButton = campaignBtn
	P.ui.suiviCampaignButton = campaignBtn

	-- Bouton « Quêtes » / « Résumé » (à gauche de « Campagnes ») : panneau des quêtes du leader
	-- (option questMode).
	local questBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	questBtn:SetSize(70, 20)
	if IS_RETAIL then
		questBtn:SetPoint("RIGHT", campaignBtn, "LEFT", -4, 0)
	else
		-- WoW Forever : ni « Activités » ni « Campagnes », « Quêtes » prend leur place.
		activityBtn:Hide()
		campaignBtn:Hide()
		questBtn:SetPoint("RIGHT", closeBtn, "LEFT", -4, 0)
	end
	questBtn:SetScript("OnClick", function()
		TogglePanel("questMode")
	end)
	questBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(SuiviSettings().questMode and L["Résumé"] or L["Quêtes"])
		GameTooltip:AddLine(SuiviSettings().questMode
			and L["Revient au résumé par personnage (coffre, écus, ressources, runes)."]
			or L["Affiche les quêtes du leader de l'équipe sélectionnée avec, à droite de chacune, les "
				.. "personnages qui ne l'ont pas (rouge), l'ont (vert) ou dont le journal n'est pas "
				.. "connu (gris). Clic sur une quête : l'ouvrir dans le journal."], 1, 1, 1)
		ShowTooltip()
	end)
	questBtn:SetScript("OnLeave", GameTooltip_Hide)
	frame.questButton = questBtn
	frame.questAnchor = IS_RETAIL and campaignBtn or closeBtn -- place de « Nouveau » sans « Quêtes »
	P.ui.suiviQuestButton = questBtn

	-- Bouton « Nouveau » (auteur seulement, à gauche de « Quêtes ») : affiché s'il existe des
	-- campagnes inconnues (UnknownCampaigns), clignotant rouge tant que le relevé n'est pas fait ;
	-- clic = relevé des campagnes (ScanCampaigns), puis /reload pour écrire le fichier.
	local scanBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	scanBtn:SetSize(76, 20)
	scanBtn:SetPoint("RIGHT", questBtn, "LEFT", -4, 0)
	scanBtn:SetText("Nouveau")
	local flash = scanBtn:CreateTexture(nil, "OVERLAY")
	flash:SetAllPoints()
	flash:SetColorTexture(1, 0, 0, 0.5)
	local pulse = flash:CreateAnimationGroup()
	pulse:SetLooping("BOUNCE")
	local fade = pulse:CreateAnimation("Alpha")
	fade:SetFromAlpha(0.15)
	fade:SetToAlpha(1)
	fade:SetDuration(0.6)
	scanBtn.flash, scanBtn.pulse = flash, pulse
	-- Relevé fait : le clic montre la demande à copier pour Claude (ShowScanPrompt) ; avant, il
	-- lance le relevé, puis montre aussitôt la demande (à donner après le /reload).
	scanBtn:SetScript("OnClick", function()
		if not (scanDone or ScanWritten()) then
			ScanCampaigns()
			scanDone = true
			P.RefreshSuivi()
		end
		ShowScanPrompt()
	end)
	scanBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		local written = not scanDone and ScanWritten()
		GameTooltip:AddLine((scanDone or written) and "Relevé fait" or "Nouvelles campagnes")
		for _, campaign in ipairs(UnknownCampaigns()) do
			GameTooltip:AddLine(campaign.name .. " |cff999999(n° " .. campaign.id .. ")|r", 1, 1, 1)
		end
		GameTooltip:AddLine((scanDone and "Faites /reload pour écrire le fichier, puis demandez la mise à jour "
				.. "de la liste à Claude. Clic : texte de la demande, à copier.")
			or (written and "Reste à demander la mise à jour de la liste à Claude ; le bouton disparaît avec "
				.. "la version qui la contient. Clic : texte de la demande, à copier.")
			or "Clic : relevé des campagnes du jeu (puis /reload), pour les ajouter à la liste.", 0.6, 0.6, 0.6)
		ShowTooltip()
	end)
	scanBtn:SetScript("OnLeave", GameTooltip_Hide)
	scanBtn:Hide()
	frame.scanButton = scanBtn

	-- Bouton Options (barre de titre, à gauche, comme dans la fenêtre Polypode) : ouvre
	-- Options > AddOns > Polypode > Suivi, et ferme la fenêtre pour ne pas masquer le panneau.
	local optionsBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	optionsBtn:SetSize(70, 20)
	optionsBtn:SetPoint("TOPLEFT", 6, -3)
	optionsBtn:SetText(L["Options"])
	optionsBtn:SetScript("OnClick", OpenSuiviOptions)
	optionsBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(L["Options"])
		GameTooltip:AddLine(L["Ouvre les options du suivi (Options > AddOns > Polypode > Suivi)."], 1, 1, 1)
		ShowTooltip()
	end)
	optionsBtn:SetScript("OnLeave", GameTooltip_Hide)
	P.ui.suiviOptionsButton = optionsBtn

	-- Case « Tous les personnages », à droite du bouton Options (option showAll, aussi dans le
	-- panneau d'options).
	local allCheck = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
	allCheck:SetSize(22, 22)
	allCheck:SetPoint("LEFT", optionsBtn, "RIGHT", 8, 0)
	local allText = allCheck.Text or allCheck.text
	if allText then
		allText:SetText(L["Tous les personnages"])
		allText:SetFontObject(Font("GameFontHighlightSmall"))
	end
	allCheck:SetScript("OnClick", function(self)
		SuiviSettings().showAll = self:GetChecked() and true or false
		P.RefreshSuivi()
	end)
	allCheck:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(L["Tous les personnages"])
		GameTooltip:AddLine(L["Cochée : tous les personnages dont des informations ont été enregistrées "
			.. "(avec leur date). Décochée : les membres de l'équipe sélectionnée."], 1, 1, 1)
		if IsSolo() then
			GameTooltip:AddLine(L["Imposée en mode solo (pas d'équipe)."], 1, 0.25, 0.25)
		end
		ShowTooltip()
	end)
	allCheck:SetScript("OnLeave", GameTooltip_Hide)
	allCheck:SetMotionScriptsWhileDisabled(true) -- infobulle aussi grisée (mode solo)
	frame.allCheck = allCheck

	-- « Joués depuis » + liste (option playedSince, aussi dans le panneau d'options), à droite de
	-- la case : ne montre que les personnages joués dans la durée choisie.
	local playedLabel = frame:CreateFontString(nil, "OVERLAY", Font("GameFontHighlightSmall"))
	playedLabel:SetText(L["Joués depuis"])
	local playedDropdown = CreateFrame("DropdownButton", nil, frame, "WowStyle1DropdownTemplate")
	playedDropdown:SetWidth(100)
	playedDropdown:SetPoint("LEFT", playedLabel, "RIGHT", 6, 0)
	playedDropdown:SetupMenu(function(_, root)
		for _, choice in ipairs(PLAYED_CHOICES) do
			root:CreateRadio(choice[2], function()
				return ns.PlayedChoice()[1] == choice[1]
			end, function()
				SuiviSettings().playedSince = choice[1]
				P.RefreshSuivi()
			end)
		end
	end)
	playedDropdown:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(L["Joués depuis"])
		GameTooltip:AddLine(L["Ne montre que les personnages joués depuis 1 jour, 1 semaine, 1 mois ou 1 an "
			.. "(date de leurs dernières informations reçues), ou tous. Le personnage joué est toujours "
			.. "affiché. Vaut pour l'équipe comme pour « Tous les personnages »."], 1, 1, 1)
		ShowTooltip()
	end)
	playedDropdown:SetScript("OnLeave", GameTooltip_Hide)
	frame.playedDropdown = playedDropdown
	P.ui.suiviPlayedDropdown = playedDropdown

	-- Bouton « Grille », à droite du titre, contre les boutons de droite (ancré par P.RefreshSuivi) :
	-- ouvre la fenêtre de la grille (Grid.lua), personnages par compte et par race / classe.
	local gridBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	gridBtn:SetSize(60, 20)
	gridBtn:SetText(L["Grille"])
	gridBtn:SetScript("OnClick", function()
		if ns.ToggleGrid then
			ns.ToggleGrid()
		end
	end)
	gridBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(L["Grille"])
		GameTooltip:AddLine(L["Ouvre la grille des personnages : par compte (onglet Comptes) et par race et "
			.. "classe (onglet Matrice)."], 1, 1, 1)
		ShowTooltip()
	end)
	gridBtn:SetScript("OnLeave", GameTooltip_Hide)
	frame.gridButton = gridBtn
	P.ui.suiviGridButton = gridBtn

	listPanel = P.CreatePanel(frame, "")
	listPanel:SetPoint("TOPLEFT", 12, -36)
	listPanel:SetPoint("BOTTOMRIGHT", -12, 12)


	-- Poignée de redimensionnement (coin bas-droit, comme la fenêtre de Polypode), au-dessus de
	-- la liste ; taille gardée par personnage.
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
		local current = SuiviSettings()
		current.width, current.height = frame:GetSize()
	end)
	frame.resizeGrip = grip
	-- Double-clic sur la barre de titre : taille par défaut (Polypode 2.12).
	if P.EnableTitleDoubleClick then
		P.EnableTitleDoubleClick(frame, function()
			local current = SuiviSettings()
			current.width, current.height = DEFAULTS.width, DEFAULTS.height
			frame:SetSize(DEFAULTS.width, DEFAULTS.height)
		end)
	end
	-- Une liste pour les deux panneaux : membres (résumé) ou en-têtes et lignes d'activités.
	P.CreateScrollList(listPanel, function(data)
		if data.questColumns then
			return "|cff999999" .. L["Quête"] .. "|r"
		elseif data.quest then
			return "  " .. data.title
		elseif data.campaignColumns then
			return "|cff999999" .. L["Campagne"] .. "|r"
		elseif data.campaignHeader then
			return "|cff999999" .. (data.collapsed and "+" or "-") .. "|r |cffffd200"
				.. ExpansionName(data.expansion) .. "|r"
		elseif data.campaign then
			return "  " .. CampaignTitle(data)
		elseif data.activityHeader then
			return "|cff999999" .. (data.collapsed and "+" or "-") .. "|r |cffffd200"
				.. CategoryTitle(data.category) .. "|r"
		elseif data.activity then
			return "  " .. EntryIcon(data) .. " " .. EntryTitle(data.activity)
				.. (data.activity.daily and " |cff999999" .. L["(quotidienne)"] .. "|r" or "")
		end
		return (data.accountIndent or "") .. FormatMember(data)
	end, nil, {
		-- Clic sur la ligne d'en-tête (hors colonnes : leurs en-têtes ont leur propre clic) : tri
		-- par nom.
		onClick = function(data)
			if data.columnHeader then
				SetSort("name")
			elseif data.accountHeader then
				CollapsedSet("collapsedAccounts")[data.groupKey] = not data.collapsed or nil
				P.RefreshSuivi()
			elseif data.accessRow or data.expandable then
				ns.ToggleAccess(data.key)
			elseif data.quest then
				OpenInQuestLog(data)
			elseif data.collapseSet then -- en-tête d'extension ou de catégorie : replier / déplier
				CollapsedSet(data.collapseSet)[data.collapseKey] = not data.collapsed or nil
				P.RefreshSuivi()
			end
		end,
		tooltip = function(data)
			if data.groupHeader or data.columnHeader or data.campaignColumns or data.questColumns then
				return nil -- pas d'infobulle sur une ligne d'en-tête
			elseif data.accountHeader then
				return P.AccountHeaderTooltip(data)
			elseif data.accessRow then
				local sections = DataFor(data.key)
				return ns.DiscoveryAccessTooltip(sections and sections.K, data.access)
			elseif data.quest then
				return QuestTooltip(data)
			elseif data.campaignHeader then
				return ExpansionTooltip(data)
			elseif data.campaign then
				return CampaignTooltip(data)
			elseif data.activityHeader then
				return CategoryTooltip(data)
			elseif data.activity then
				return ActivityTooltip(data)
			end
			return MemberTooltip(data)
		end,
		-- Texte de droite des activités (personnages), colonnes des campagnes, noms des extensions ;
		-- colonnes du tableau pour le résumé.
		decorate = function(row, data)
			local firstCell = LayoutCells(row, data)
			ns.UpdateAccountCheck(row, data)
			if not row.rightText then
				row.rightText = row:CreateFontString(nil, "OVERLAY", Font("GameFontHighlight"))
				row.rightText:SetPoint("LEFT", row, "CENTER", 0, 0)
				row.rightText:SetPoint("RIGHT", -4, 0)
				row.rightText:SetJustifyH("RIGHT")
				row.rightText:SetWordWrap(false)
			end
			-- Campagnes et quêtes : trois colonnes à droite (titres sur la ligne d'en-tête).
			local columnTexts
			if data.campaignColumns then
				columnTexts = {}
				for i, column in ipairs(CAMPAIGN_COLUMNS) do
					columnTexts[i] = CAMPAIGN_COLORS[column.state] .. column.title .. "|r"
				end
			elseif data.campaign then
				columnTexts = CampaignColumnTexts(data)
			elseif data.questColumns then
				columnTexts = {}
				for i, column in ipairs(QUEST_COLUMNS) do
					columnTexts[i] = column.color .. column.title .. "|r"
				end
			elseif data.quest then
				columnTexts = QuestColumnTexts(data)
			end
			local firstColumn = LayoutCampaignColumns(row, columnTexts,
				data.campaignHeader and ExpansionNamesText(data) or nil)
			if firstColumn then
				row.rightText:Hide()
				row.text:SetPoint("RIGHT", firstColumn, "LEFT", -6, 0)
			elseif data.activity or (data.activityHeader and #data.finishedKeys > 0) then
				-- Catégorie : personnages qui en ont fait toutes les activités, en bleu.
				row.rightText:SetText(data.activity and ActivityRightText(data)
					or NameList(data.finishedKeys, EXPANSION_DONE_COLOR))
				row.rightText:Show()
				row.text:SetPoint("RIGHT", row.rightText, "LEFT", -6, 0)
			elseif firstCell then
				row.rightText:Hide()
				row.text:SetPoint("RIGHT", firstCell, "LEFT", -COLUMN_GAP, 0)
			else
				row.rightText:Hide()
				row.text:SetPoint("RIGHT", -4, 0)
			end
		end,
	})

	-- Bouton « Tout replier » / « Tout déplier » (panneaux Campagnes et Activités), à droite de
	-- l'en-tête du panneau ; affiché et nommé par P.RefreshSuivi (frame.collapseHeaders : en-têtes
	-- repliables listés, frame.collapseNoun : « extension » ou « catégorie »).
	local collapseBtn = CreateFrame("Button", nil, listPanel, "UIPanelButtonTemplate")
	collapseBtn:SetSize(96, 18)
	collapseBtn:SetPoint("TOPRIGHT", -6, -4)
	collapseBtn:SetScript("OnClick", function(self)
		for _, item in ipairs(frame.collapseHeaders or {}) do
			CollapsedSet(item.collapseSet)[item.collapseKey] = self.collapseAll or nil
		end
		P.RefreshSuivi()
	end)
	collapseBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(self:GetText())
		local noun = frame.collapseNoun or "extension"
		if noun == "extension" then
			GameTooltip:AddLine(self.collapseAll
				and L["Replie toutes les extensions : ne restent que leur nom et les personnages qui les ont finies."]
				or L["Déplie toutes les extensions : leurs campagnes sont de nouveau affichées."], 1, 1, 1)
		else
			GameTooltip:AddLine(self.collapseAll
				and L["Replie toutes les catégories : ne restent que leur nom."]
				or L["Déplie toutes les catégories : leurs activités sont de nouveau affichées."], 1, 1, 1)
		end
		GameTooltip:AddLine(noun == "extension" and L["Clic sur une extension : la replier ou la déplier seule."]
			or L["Clic sur une catégorie : la replier ou la déplier seule."], 0.6, 0.6, 0.6)
		ShowTooltip()
	end)
	collapseBtn:SetScript("OnLeave", GameTooltip_Hide)
	collapseBtn:Hide()
	frame.collapseButton = collapseBtn

	P.ui.suiviFrame = frame
	P.ui.suiviPanel = listPanel
	P.ui.suiviAllCheck = allCheck

	P.SkinFrame(frame)
	-- Tiroir, aimant ou fenêtre unique autour de la fenêtre Polypode (Polypode 2.28 / 2.29).
	if P.RegisterModuleWindow then
		P.RegisterModuleWindow(frame, "Polypode_Suivi")
	end
	P.SkinPanel(listPanel)
	if P.SkinButton then
		P.SkinButton(optionsBtn)
		P.SkinButton(activityBtn)
		P.SkinButton(campaignBtn)
		P.SkinButton(questBtn)
		P.SkinButton(scanBtn)
		P.SkinButton(gridBtn)
		P.SkinButton(collapseBtn)
	end
	-- Bouton « Résumé » (panneau affiché) mis en avant par un voile bleu doux, posé après le skin
	-- pour rester visible avec EllesmereUI / ElvUI ; affiché par P.RefreshSuivi.
	for _, button in ipairs({ activityBtn, campaignBtn, questBtn }) do
		local tint = button:CreateTexture(nil, "OVERLAY")
		tint:SetPoint("TOPLEFT", 2, -2)
		tint:SetPoint("BOTTOMRIGHT", -2, 2)
		tint:SetColorTexture(0.3, 0.65, 1, 0.25)
		tint:Hide()
		button.activeTint = tint
	end
	if P.SkinCheckBox then -- Polypode 0.53.3
		P.SkinCheckBox(allCheck)
	end
	if P.SkinDropdown then
		P.SkinDropdown(playedDropdown)
	end
	-- Libellé écarté de la case (après le skin : EllesmereUI le collait à son cadre), puis
	-- « Joués depuis » et sa liste, puis « Grille ».
	if allText then
		allText:ClearAllPoints()
		allText:SetPoint("LEFT", allCheck, "RIGHT", 5, 0)
		playedLabel:SetPoint("LEFT", allText, "RIGHT", 14, 0)
	else
		playedLabel:SetPoint("LEFT", allCheck, "RIGHT", 130, 0)
	end
	-- Titre à droite de « Joués depuis » (après le skin, qui le recentre) : centré, il passait sous
	-- les contrôles de gauche. « Grille » est à droite du titre, contre les boutons de droite
	-- (ancré par P.RefreshSuivi : le premier d'entre eux varie).
	title:ClearAllPoints()
	title:SetPoint("LEFT", playedDropdown, "RIGHT", 14, 0)
end

-- Remplit la liste, si la fenêtre est ouverte.
function P.RefreshSuivi()
	if ns.RefreshGrid then
		ns.RefreshGrid() -- fenêtre « Grille », si elle est ouverte
	end
	if not frame or not frame:IsShown() then
		return
	end
	frame.allCheck:SetChecked(ShowAll()) -- peut avoir changé dans les options
	frame.playedDropdown:GenerateMenu() -- choix affiché (« Joués depuis » a pu changer dans les options)
	-- « Tous les personnages » : pas de panneau Quêtes (quêtes du leader de l'équipe) ; bouton
	-- masqué, « Nouveau » prend sa place, panneau refermé s'il était affiché.
	local questShown = not ShowAll()
	frame.questButton:SetShown(questShown)
	frame.scanButton:ClearAllPoints()
	frame.scanButton:SetPoint("RIGHT", questShown and frame.questButton or frame.questAnchor, "LEFT", -4, 0)
	if not questShown then
		SuiviSettings().questMode = false
	end
	-- Titre : « Suivi complet » avec « Tous les personnages » (option ou mode solo).
	frame.TitleText:SetText(ShowAll() and L["Suivi complet"] or L["Suivi de l'équipe"])
	frame.allCheck:SetEnabled(not IsSolo()) -- imposée (grisée) en mode solo
	local allText = frame.allCheck.Text or frame.allCheck.text
	if allText then
		allText:SetFontObject(IsSolo() and Font("GameFontDisableSmall") or Font("GameFontHighlightSmall"))
	end
	-- Bouton « Nouveau » : campagnes inconnues (auteur seulement), clignotant jusqu'au relevé
	-- (fait cette session, ou déjà écrit : ScanWritten), « Relevé » ensuite jusqu'à la consolidation.
	local scanBtn = frame.scanButton
	if IS_RETAIL and IsOwner() and #UnknownCampaigns() > 0 then
		local done = scanDone or ScanWritten()
		scanBtn:SetText(done and "Relevé" or "Nouveau")
		scanBtn.flash:SetShown(not done)
		if done then
			scanBtn.pulse:Stop()
		elseif not scanBtn.pulse:IsPlaying() then
			scanBtn.pulse:Play()
		end
		scanBtn:Show()
	else
		scanBtn.pulse:Stop()
		scanBtn:Hide()
	end
	-- « Grille » à gauche du premier bouton de droite affiché : « Nouveau », sinon « Quêtes », sinon
	-- la place de « Quêtes » (« Campagnes », ou la croix sur WoW Forever).
	frame.gridButton:ClearAllPoints()
	frame.gridButton:SetPoint("RIGHT", scanBtn:IsShown() and scanBtn
		or (questShown and frame.questButton or frame.questAnchor), "LEFT", -4, 0)
	local settings = SuiviSettings()
	if not IS_RETAIL then -- panneaux absents de WoW Forever (boutons masqués)
		settings.activityMode, settings.campaignMode = false, false
	end
	local items, header, emptyText = BuildItems(settings.questMode and "quest" or settings.campaignMode and "campaign"
		or settings.activityMode and "activity" or "summary")
	frame.activityButton:SetText(settings.activityMode and L["Résumé"] or L["Activités"])
	frame.campaignButton:SetText(settings.campaignMode and L["Résumé"] or L["Campagnes"])
	frame.questButton:SetText(settings.questMode and L["Résumé"] or L["Quêtes"])
	frame.activityButton.activeTint:SetShown(settings.activityMode and true or false)
	frame.campaignButton.activeTint:SetShown(settings.campaignMode and true or false)
	frame.questButton.activeTint:SetShown(settings.questMode and true or false)
	if settings.activityMode or settings.campaignMode or settings.questMode then
		local keys = {}
		for i, item in ipairs(items) do
			keys[i] = item.key
		end
		if settings.questMode then
			local questEmpty
			items, questEmpty = BuildQuestItems(keys)
			emptyText = questEmpty or emptyText
		elseif settings.campaignMode then
			items = #keys > 0 and BuildCampaignItems(keys) or {}
			emptyText = #keys > 0 and L["Aucune campagne connue."] or emptyText
		else
			items = #keys > 0 and BuildActivityItems(keys) or {}
			emptyText = #keys > 0 and L["Aucune activité à afficher."] or emptyText
		end
	elseif #items > 0 then
		items = BuildMemberTable(items)
	end
	-- Saison en cours, et avertissement si les listes reprises de Plumber ne la couvrent pas.
	local season = IS_RETAIL and SeasonText()
	if season then
		header = header .. "  |cff999999· " .. season .. "|r"
	end
	if IS_RETAIL and ListsOutdated() then
		header = header .. "  |cffff8000· " .. L["listes à mettre à jour"] .. "|r"
	end
	-- Panneaux Campagnes et Activités : bouton « Tout replier » (un en-tête déplié) ou « Tout
	-- déplier », l'en-tête du panneau s'arrêtant à sa gauche.
	local collapseBtn = frame.collapseButton
	local headers, anyOpen = {}, false
	if settings.campaignMode or settings.activityMode then
		for _, item in ipairs(items) do
			if item.collapseSet then
				headers[#headers + 1] = item
				anyOpen = anyOpen or not item.collapsed
			end
		end
	end
	frame.collapseHeaders = headers
	frame.collapseNoun = settings.campaignMode and "extension" or "catégorie"
	collapseBtn.collapseAll = anyOpen
	collapseBtn:SetText(anyOpen and L["Tout replier"] or L["Tout déplier"])
	collapseBtn:SetShown(#headers > 0)
	listPanel.header:ClearAllPoints()
	listPanel.header:SetPoint("TOPLEFT", 10, -8)
	if #headers > 0 then
		listPanel.header:SetPoint("RIGHT", collapseBtn, "LEFT", -6, 0)
	else
		listPanel.header:SetPoint("RIGHT", -10, 0)
	end
	listPanel.header:SetText(header)
	listPanel.emptyText:SetText(emptyText)
	P.SetListData(listPanel, items)
end

-- Ouvre la fenêtre sur le panneau « Quêtes » (/poly quetes, ancienne commande de Polypode Quêtes).
local function OpenQuestPanel()
	if ShowAll() then
		UIErrorsFrame:AddMessage(L["Panneau « Quêtes » indisponible avec « Tous les personnages » cochée."], 1, 0.1, 0.1)
		return
	end
	local settings = SuiviSettings()
	for _, mode in ipairs(PANEL_MODES) do
		settings[mode] = false
	end
	settings.questMode = true
	if not frame then
		Build()
	end
	frame:Show()
	P.RefreshSuivi()
end

-- Ouvre / ferme la fenêtre (bouton « Suivi », /poly suivi).
function P.ToggleSuivi()
	if not frame then
		Build()
	end
	if frame:IsShown() then
		frame:Hide()
	else
		frame:Show()
		P.RefreshSuivi()
	end
end

-- INTÉGRATION À POLYPODE -----------------------------------------------------------------

if P.AddTitleButton then
	P.AddTitleButton({
		text = L["Suivi"],
		width = 60,
		rightClick = true,
		onClick = function(button, mouseButton)
			if mouseButton ~= "RightButton" then
				P.ToggleSuivi()
			elseif P.ToggleOptionsPopup and settingsPopup then
				P.ToggleOptionsPopup(button, settingsPopup) -- petite fenêtre (Polypode 0.57.0)
			else
				OpenSuiviOptions()
			end
		end,
		tooltip = {
			L["Suivi de l'équipe"],
			L["Grande chambre forte, écus, ressources, renommées et runes de pouvoir de chaque membre de "
				.. "l'équipe sélectionnée (détail au survol d'un personnage)."],
			L["Clic droit : options du suivi"],
		},
		onCreate = function(button)
			P.ui.suiviButton = button
		end,
	})
	-- Bouton « Grille » aussi dans la barre de titre de Polypode, à droite de la case « Solo » et à
	-- gauche du titre (spec.left, Polypode 2.5.0 ; avant : avec les autres, à droite) : même fenêtre
	-- que le bouton « Grille » de Suivi (ns.ToggleGrid, Grid.lua chargé après ce fichier).
	P.AddTitleButton({
		text = L["Grille"],
		width = 60,
		left = true,
		onClick = function()
			if ns.ToggleGrid then
				ns.ToggleGrid()
			end
		end,
		tooltip = {
			L["Grille des personnages"],
			L["Personnages par compte (onglet Comptes) et par race et classe (onglet Matrice)."],
		},
		onCreate = function(button)
			P.ui.suiviGridTitleButton = button
		end,
	})
end

if P.RegisterSlashCommand then
	-- « /poly suivi scan » : relevé des campagnes ; « /poly suivi camp [note] » : relevé du camping
	-- (WoW Forever) ; auteur seulement (IsOwner) ; sinon la fenêtre.
	P.RegisterSlashCommand("suivi", function(args)
		local sub = args and args[1] and args[1]:lower()
		if sub == "scan" and IsOwner() then
			ScanCampaigns()
		elseif sub == "camp" and IsOwner() and ns.ScanCamp then -- WoW Forever (Camp.lua)
			ns.ScanCamp(args[2] and table.concat(args, " ", 2) or nil)
		else
			P.ToggleSuivi()
		end
	end, L["suivi de l'équipe (coffre, écus, ressources, renommées, runes)"])
	P.RegisterSlashCommand("grille", function()
		if ns.ToggleGrid then
			ns.ToggleGrid()
		end
	end, L["grille des personnages (par compte, par race et classe)"])
	P.RegisterSlashCommand("quetes", OpenQuestPanel,L["quêtes du leader manquantes chez les membres de l'équipe"])
	P.RegisterSlashCommand("quêtes", OpenQuestPanel) -- alias, absent de l'aide
	-- Alias anglais (absents de l'aide).
	P.RegisterSlashCommand("tracker", P.ToggleSuivi)
	P.RegisterSlashCommand("grid", function()
		if ns.ToggleGrid then
			ns.ToggleGrid()
		end
	end)
	P.RegisterSlashCommand("quests", OpenQuestPanel)
end


-- Personnage supprimé dans Polypode (Maj + clic dans « Personnages disponibles », ou sur un
-- autre client) : ses données de suivi sont oubliées ici aussi (Polypode 0.53.0).
if P.RegisterCharacterData then
	P.RegisterCharacterData({
		name = "Polypode Suivi",
		describe = function(key)
			if received[key] and key ~= P.GetCharKey() then
				return L["chambre forte, écus, ressources, renommées, activités et campagnes relevés"]
			end
		end,
		remove = function(key)
			if key ~= P.GetCharKey() then
				received[key] = nil
				questLogs[key] = nil
				P.RefreshSuivi()
			end
		end,
		-- Fusion de deux fiches d'un même personnage (Polypode 2.32) : chaque section de « de » plus
		-- récente (date) ou absente de « vers » y est reportée, journal de quêtes le plus récent
		-- gardé, puis « de » est oublié.
		merge = function(from, to)
			if from == to or from == P.GetCharKey() then
				return
			end
			local source = received[from]
			if source then
				local target = received[to] or { sections = {} }
				received[to] = target
				target.sections = target.sections or {}
				target.times = target.times or {}
				for section, data in pairs(source.sections or {}) do
					local sourceTime = source.times and source.times[section] or source.at or 0
					local targetTime = target.times[section] or (target.sections[section] and target.at) or 0
					if not target.sections[section] or sourceTime > targetTime then
						target.sections[section] = data
						target.times[section] = source.times and source.times[section] or source.at
					end
				end
				if source.at and (not target.at or source.at > target.at) then
					target.at = source.at
				end
				received[from] = nil
			end
			local log = questLogs[from]
			if log then
				if not questLogs[to] or (log.at or 0) > (questLogs[to].at or 0) then
					questLogs[to] = log
				end
				questLogs[from] = nil
			end
			P.RefreshSuivi()
		end,
	})
end

if P.RegisterMessageHandler then
	P.RegisterMessageHandler("SUIVI", OnSuiviMessage)
	P.RegisterPeerCallback(function(sender)
		SendAll(sender)
	end)
end

-- Équipe sélectionnée changée, synchro : la fenêtre suit P.RefreshUI.
hooksecurefunc(P, "RefreshUI", function()
	P.RefreshSuivi()
end)

-- OPTIONS : sous-catégorie « Suivi » du panneau de Polypode (P.optionsCategory, créée à son
-- PLAYER_LOGIN), ou catégorie « Polypode Suivi » à part si elle manque.
local function BuildSettingsPanel()
	if not (Settings and Settings.RegisterProxySetting) then
		return
	end
	local category
	if P.optionsCategory and Settings.RegisterVerticalLayoutSubcategory then
		category = Settings.RegisterVerticalLayoutSubcategory(P.optionsCategory, L["Suivi"])
	else
		category = Settings.RegisterVerticalLayoutCategory(L["Polypode Suivi"])
	end
	-- Chaque case est aussi rappelée dans la petite fenêtre du clic droit sur le bouton « Suivi »
	-- (P.ToggleOptionsPopup, Polypode 0.57.0), avec le même réglage.
	local popupItems = {}
	local function AddCheck(setting, tooltip)
		tooltip = P.ColorClicks and P.ColorClicks(tooltip) or tooltip -- clics en bleu
		Settings.CreateCheckbox(category, setting, tooltip)
		popupItems[#popupItems + 1] = { kind = "check", setting = setting, tooltip = tooltip }
	end
	local allSetting = Settings.RegisterProxySetting(category, "POLYPODE_SUIVI_SHOW_ALL",
		Settings.VarType.Boolean, L["Tous les personnages"], DEFAULTS.showAll,
		function()
			return ShowAll()
		end,
		function(value)
			if IsSolo() then
				return -- imposée en mode solo : la case reste cochée
			end
			SuiviSettings().showAll = value
			P.RefreshSuivi()
		end)
	AddCheck(allSetting,
		L["La fenêtre « Suivi » liste tous les personnages dont des informations ont été enregistrées "
		.. "(avec leur date) au lieu des membres de l'équipe sélectionnée. Même case que dans la barre "
		.. "de titre de la fenêtre. Toujours cochée en mode solo de Polypode. Réglage propre à ce personnage."])

	-- « Joués depuis » : liste du panneau et de la petite fenêtre, même réglage que la barre de titre.
	local playedSetting = Settings.RegisterProxySetting(category, "POLYPODE_SUIVI_PLAYED_SINCE",
		Settings.VarType.String, L["Personnages joués depuis"], DEFAULTS.playedSince,
		function()
			return ns.PlayedChoice()[1]
		end,
		function(value)
			SuiviSettings().playedSince = value
			P.RefreshSuivi()
		end)
	local playedValues = {}
	for _, choice in ipairs(PLAYED_CHOICES) do
		playedValues[#playedValues + 1] = { choice[1], choice[2] }
	end
	local playedTooltip = L["N'affiche que les personnages joués depuis 1 jour, 1 semaine, 1 mois ou 1 an "
		.. "(date de leurs dernières informations reçues), ou tous. Le personnage joué est toujours affiché. "
		.. "Vaut pour l'équipe comme pour « Tous les personnages ». Même liste que dans la barre de titre "
		.. "de la fenêtre. Réglage propre à ce personnage."]
	Settings.CreateDropdown(category, playedSetting, function()
		local container = Settings.CreateControlTextContainer()
		for _, value in ipairs(playedValues) do
			container:Add(value[1], value[2])
		end
		return container:GetData()
	end, playedTooltip)
	popupItems[#popupItems + 1] = { kind = "dropdown", setting = playedSetting, values = playedValues,
		tooltip = playedTooltip }

	if IS_RETAIL then -- campagnes et renommées : propres à Retail
		local campaignSetting = Settings.RegisterProxySetting(category, "POLYPODE_SUIVI_SHOW_OLD_CAMPAIGNS",
			Settings.VarType.Boolean, L["Campagnes des extensions précédentes"], DEFAULTS.showOldCampaigns,
			function()
				return SuiviSettings().showOldCampaigns
			end,
			function(value)
				SuiviSettings().showOldCampaigns = value
			end)
		AddCheck(campaignSetting,
			L["Dans l'infobulle de chaque personnage, ajoute aux campagnes de l'extension en cours celles des "
			.. "extensions précédentes (depuis Battle for Azeroth) : les campagnes commencées mais pas finies, "
			.. "et le nombre de campagnes terminées par extension. Réglage propre à ce personnage."])

		local setting = Settings.RegisterProxySetting(category, "POLYPODE_SUIVI_SHOW_FACTIONS",
			Settings.VarType.Boolean, L["Afficher les renommées"], DEFAULTS.showFactions,
			function()
				return SuiviSettings().showFactions
			end,
			function(value)
				SuiviSettings().showFactions = value
			end)
		AddCheck(setting,
			L["Dans la fenêtre « Suivi de l'équipe », détaille les renommées de l'extension de chaque "
			.. "membre dans son infobulle. Inutile avec un seul compte Battle.net : les renommées y sont "
			.. "communes à tous les personnages. Réglage propre à ce personnage."])
	end
	Settings.RegisterAddOnCategory(category)
	settingsCategory = category
	settingsPopup = { key = "Suivi", title = L["Options du suivi"], items = popupItems, category = category }
	if ns.BuildGridSettings then
		ns.BuildGridSettings(category) -- sous-catégorie « Grille » (Grid.lua)
	end
end

-- Titres d'activités reçus du serveur : un seul rafraîchissement pour une rafale de réponses.
-- QUEST_DATA_LOAD_RESULT arrive pour toute quête chargée par n'importe quel addon : seules celles
-- dont ce panneau a demandé le titre comptent.
local function OnQuestDataLoaded(questID)
	if throttle.titlePending or not (questID and titleRequested[questID]) or not (frame and frame:IsShown()) then
		return
	end
	throttle.titlePending = true
	C_Timer.After(throttle.titleDelay, function()
		throttle.titlePending = false
		P.RefreshSuivi()
	end)
end

local setup = CreateFrame("Frame")
setup:RegisterEvent("ADDON_LOADED")
setup:RegisterEvent("PLAYER_LOGIN")
setup:RegisterEvent("PLAYER_LOGOUT") -- dernières données du personnage joué, sauvegardées
setup:RegisterEvent("QUEST_DATA_LOAD_RESULT") -- titre d'activité reçu du serveur
setup:SetScript("OnEvent", function(_, event, addonName)
	if event == "ADDON_LOADED" and addonName == "Polypode_Suivi" then
		PolypodeSuiviData = PolypodeSuiviData or {}
		received = PolypodeSuiviData
		PolypodeSuiviQuests = PolypodeSuiviQuests or {}
		questLogs = PolypodeSuiviQuests
		PolypodeSuiviDB = PolypodeSuiviDB or {}
		-- 1.2.1 : renommées décochées par défaut ; la 1.1.0 avait enregistré « cochée » partout,
		-- remise une seule fois à la nouvelle valeur par défaut.
		if not PolypodeSuiviDB.factionsDefaultOff then
			PolypodeSuiviDB.showFactions = nil
			PolypodeSuiviDB.factionsDefaultOff = true
		end
		for key, value in pairs(DEFAULTS) do
			if PolypodeSuiviDB[key] == nil then
				PolypodeSuiviDB[key] = value
			end
		end
	elseif event == "PLAYER_LOGIN" then
		-- Différé d'une image : Polypode crée P.optionsCategory à son propre PLAYER_LOGIN.
		C_Timer.After(0, BuildSettingsPanel)
		-- Historique des clés mythiques+ (C_MythicPlus.GetRunHistory) : chargé à la demande.
		if C_MythicPlus and C_MythicPlus.RequestMapInfo then
			C_MythicPlus.RequestMapInfo()
		end
	elseif event == "QUEST_DATA_LOAD_RESULT" then
		OnQuestDataLoaded(addonName) -- 1er argument : identifiant de la quête

	elseif event == "PLAYER_LOGOUT" then
		-- Pas de relecture ici (données du jeu déjà vidées) : le dernier relevé fait en jeu.
		if lastOwn then
			StoreOwn(lastOwn)
		end
	end
end)

-- Changements du personnage joué : envoi différé des sections modifiées, et fenêtre à jour.
local function ScheduleSend()
	if sendPending then
		return
	end
	sendPending = true
	C_Timer.After(SEND_DELAY, function()
		sendPending = nil
		SendAll()
		P.RefreshSuivi()
	end)
end

local events = CreateFrame("Frame")
for _, event in ipairs({
	"PLAYER_ENTERING_WORLD", "PLAYER_LEAVING_WORLD", "WEEKLY_REWARDS_UPDATE", "CURRENCY_DISPLAY_UPDATE",
	"MAJOR_FACTION_RENOWN_LEVEL_CHANGED", "TRAIT_CONFIG_UPDATED", "BAG_UPDATE_DELAYED",
	"QUEST_TURNED_IN", "QUEST_ACCEPTED", "QUEST_REMOVED", -- activités
	"UPDATE_PENDING_MAIL", "MAIL_INBOX_UPDATE", "MAIL_CLOSED", -- courrier
	"CHALLENGE_MODE_COMPLETED", "ENCOUNTER_END", -- semaine (clés, boss)
	"ACHIEVEMENT_EARNED", -- défis d'Héritage (WoW Forever)
	"PLAYER_LEVEL_UP", "PLAYER_EQUIPMENT_CHANGED", "SKILL_LINES_CHANGED", -- grille (niveau, ilvl, métiers)
	"LEARNED_SPELL_IN_SKILL_LINE", "LEARNED_SPELL_IN_TAB", "PLAYER_TALENT_UPDATE", -- achats (WoW Forever : monte, double spé)
}) do
	if not (C_EventUtils and C_EventUtils.IsEventValid) or C_EventUtils.IsEventValid(event) then
		pcall(events.RegisterEvent, events, event)
	end
end
events:SetScript("OnEvent", function(_, event)
	InvalidateOwn() -- le personnage joué a changé : prochain affichage relu en direct
	if event == "PLAYER_LEAVING_WORLD" then
		leavingWorld = true -- sortie du monde : plus de relevé (données du jeu en cours de vidage)
		return
	end
	if event == "PLAYER_ENTERING_WORLD" then
		leavingWorld = false
		CountDungeonEntry() -- donjon normal / avec suivants : compté à l'entrée
	end
	if event == "MAIL_INBOX_UPDATE" then
		ScanMailbox() -- boîte ouverte : relevé immédiat, envoyé avec le reste
	end
	if event == "QUEST_TURNED_IN" or event == "QUEST_REMOVED" then
		ownQuestChanged = true -- journal vide possible : il peut être gardé (StoreQuestLogs)
	end
	ScheduleSend()
end)

-- Journal de quêtes reçu ou modifié (Polypode 0.58.0) : journaux gardés et quêtes rendues (section
-- Q) relevés au prochain envoi, panneau « Quêtes » à jour.
if P.RegisterQuestLogCallback then
	P.RegisterQuestLogCallback(ScheduleSend)
end
