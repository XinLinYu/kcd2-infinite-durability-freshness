--[[
Infinite Durability & Freshness (infinite_durability_freshness)
Entry point loaded automatically by KCD2 from Scripts/Mods/infinite_durability_freshness.lua.

Responsibilities:
  1. Applies and tracks the hidden, non-persistent zero-wear buff on the active player
     entity and the player's owned horse across world loads, same-map reloads, character
     swaps, and horse ownership changes.
  2. Retains former horse IDs and handles until removal succeeds without error.
  3. Displays a brief localized HUD toast at most once per world load, strictly after
     OnGameplayStarted confirms save restoration is complete and mounting has succeeded.
  4. Exposes lightweight console commands (idf_status, idf_toggle, idf_reapply, idf_notify).
]]

InfiniteDurabilityFreshness = InfiniteDurabilityFreshness or {}
local IDF = InfiniteDurabilityFreshness

IDF.version = "1.0.0"
IDF.buffId = "7f4e9a21-6c3b-4d82-a519-0e3c8b2f4d10"
IDF.guardIntervalMs = 3000
IDF.toastDelayMs = 1500

IDF.enabled = true
IDF.notifyOnLoad = true
IDF.inWorld = false
IDF.gameplayReady = false
IDF.loadNotified = false
IDF.toastScheduled = false
IDF.loadEventsSeen = {}
IDF.guardGen = 0
IDF.toastGen = 0

IDF.playerEntityId = nil
IDF.playerBuffHandle = nil
IDF.playerNeedsReapply = false
IDF.horseEntityId = nil
IDF.horseBuffHandle = nil
IDF.horseNeedsReapply = false
IDF.pendingCleanupHorses = {}

local function logMsg(msg)
	if System and System.LogAlways then
		System.LogAlways("[infinite_durability_freshness] " .. tostring(msg))
	end
end

local function showToast(locKey)
	if not (Game and Game.SendInfoText) then
		return
	end
	pcall(Game.SendInfoText, locKey, false)
end

local function cancelPendingToast()
	IDF.toastGen = IDF.toastGen + 1
	IDF.toastScheduled = false
end

local function getEntityById(entityId)
	if not (entityId and System and System.GetEntity) then
		return nil
	end
	return System.GetEntity(entityId)
end

-- Queries this mod's exact buff GUID directly on entity.soul.
-- Never infers buff presence from derived stat values.
-- Returns true (confirmed active), false (confirmed absent), or nil (no GUID query API).
local function queryBuffActive(entity)
	if not (entity and entity.soul) then
		return false
	end

	if entity.soul.HasBuff then
		local ok, has = pcall(function()
			return entity.soul:HasBuff(IDF.buffId)
		end)
		if ok and type(has) == "boolean" then
			return has
		end
	end

	if entity.soul.GetBuff then
		local ok, buff = pcall(function()
			return entity.soul:GetBuff(IDF.buffId)
		end)
		if ok then
			return buff ~= nil and buff ~= false
		end
	end

	return nil
end

-- Removes our buff from an entity and returns true ONLY when removal actually succeeded:
--   - live GUID query confirms absent (false), OR
--   - no GUID query exists AND a removal API call completed without throwing or returning false.
local function removeBuffFromEntity(entity, handle)
	if not (entity and entity.soul) then
		return false
	end

	local callSucceeded = false
	if entity.soul.RemoveAllBuffsByGuid then
		local ok, res = pcall(function()
			return entity.soul:RemoveAllBuffsByGuid(IDF.buffId)
		end)
		if not ok then
			logMsg("RemoveAllBuffsByGuid failed: " .. tostring(res))
		end
		if ok and res ~= false then
			callSucceeded = true
		end
	end

	local stillNeedsHandleRemove = (not callSucceeded) or (queryBuffActive(entity) == true)
	if stillNeedsHandleRemove and handle and entity.soul.RemoveBuff then
		local ok, res = pcall(function()
			return entity.soul:RemoveBuff(handle)
		end)
		if not ok then
			logMsg("RemoveBuff failed: " .. tostring(res))
		end
		if ok and res ~= false then
			callSucceeded = true
		end
	end

	local liveState = queryBuffActive(entity)
	if liveState == false then
		return true
	end
	if liveState == true then
		return false
	end
	return callSucceeded
end

local function addBuffToEntity(entity)
	if not (entity and entity.soul and entity.soul.AddBuff) then
		return nil
	end
	local ok, handle = pcall(function()
		return entity.soul:AddBuff(IDF.buffId)
	end)
	if not ok then
		logMsg("AddBuff failed: " .. tostring(handle))
		return nil
	end
	return handle
end

-- Distinguishes between:
--   (false, nil)  -> player/API not ready yet (ownership unknown; do not strip)
--   (true,  nil)  -> confirmed player currently owns no horse (horseId == 0 or nil)
--   (true,  id)   -> confirmed player owns horse with entity id `id`
local function getOwnedHorseId()
	if not (player and player.player and player.player.GetHorseId) then
		return false, nil
	end
	local ok, horseId = pcall(function()
		return player.player:GetHorseId()
	end)
	if not ok then
		return false, nil
	end
	if not horseId or horseId == 0 then
		return true, nil
	end
	return true, horseId
end

local function queuePendingHorse(horseId, handle)
	if not horseId then
		return
	end
	local existing = IDF.pendingCleanupHorses[horseId]
	if handle then
		IDF.pendingCleanupHorses[horseId] = handle
		return
	end
	if existing == nil then
		IDF.pendingCleanupHorses[horseId] = true
	end
end

local function cleanupPendingHorses(skipHorseId)
	local toClear = {}
	for horseId, savedHandle in pairs(IDF.pendingCleanupHorses) do
		if not (skipHorseId and horseId == skipHorseId) then
			local oldHorse = getEntityById(horseId)
			if oldHorse and oldHorse.soul then
				local handle = (type(savedHandle) ~= "boolean") and savedHandle or nil
				if removeBuffFromEntity(oldHorse, handle) then
					toClear[#toClear + 1] = horseId
					logMsg("Removed deferred durability buff from former horse entity " .. tostring(horseId))
				end
			end
		end
	end
	for i = 1, #toClear do
		IDF.pendingCleanupHorses[toClear[i]] = nil
	end
end

local function releaseTrackedHorse(reason)
	if not IDF.horseEntityId then
		IDF.horseBuffHandle = nil
		IDF.horseNeedsReapply = false
		return
	end

	local oldId = IDF.horseEntityId
	local oldHandle = IDF.horseBuffHandle
	IDF.horseEntityId = nil
	IDF.horseBuffHandle = nil
	IDF.horseNeedsReapply = false

	local oldHorse = getEntityById(oldId)
	if oldHorse and oldHorse.soul and removeBuffFromEntity(oldHorse, oldHandle) then
		IDF.pendingCleanupHorses[oldId] = nil
		logMsg("Removed durability buff from former horse entity " .. tostring(oldId) .. " (" .. tostring(reason) .. ")")
		return
	end

	queuePendingHorse(oldId, oldHandle)
	logMsg("Queued former horse entity " .. tostring(oldId) .. " for deferred cleanup (" .. tostring(reason) .. ")")
end

local function syncEntityBuff(entity, trackedId, trackedHandle, forceReapply, label)
	if not (entity and entity.id and entity.soul) then
		return trackedId, trackedHandle, false
	end

	local entityChanged = trackedId ~= entity.id
	if entityChanged and trackedId then
		removeBuffFromEntity(getEntityById(trackedId), trackedHandle)
		trackedHandle = nil
	end

	local liveState = queryBuffActive(entity)
	if liveState == true and not entityChanged then
		return entity.id, trackedHandle, true
	end

	local mustApply = entityChanged or liveState == false or forceReapply or trackedHandle == nil
	if not mustApply then
		return entity.id, trackedHandle, true
	end

	-- When refreshing a tracked handle without GUID query, verify old handle removal
	-- before clearing it or stacking a new buff; retain old handle for guard retry on failure.
	if forceReapply and liveState == nil and trackedHandle then
		local removed = removeBuffFromEntity(entity, trackedHandle)
		if not removed then
			logMsg("Deferred reapply for " .. label .. " entity " .. tostring(entity.id) .. ": previous handle removal failed")
			return entity.id, trackedHandle, false
		end
		trackedHandle = nil
	end

	local newHandle = addBuffToEntity(entity)
	local verified = queryBuffActive(entity)
	local mounted = (verified == true) or (verified == nil and newHandle ~= nil)
	if mounted then
		logMsg("Applied durability buff to " .. label .. " entity " .. tostring(entity.id))
		return entity.id, newHandle, true
	end

	return entity.id, trackedHandle, false
end

function IDF.ClearHandles()
	IDF.playerEntityId = nil
	IDF.playerBuffHandle = nil
	IDF.playerNeedsReapply = false
	IDF.horseEntityId = nil
	IDF.horseBuffHandle = nil
	IDF.horseNeedsReapply = false
end

function IDF.RemoveActiveBuffs()
	local playerRemoved = true
	if player and player.soul and (IDF.playerBuffHandle or player.soul.RemoveAllBuffsByGuid) then
		playerRemoved = removeBuffFromEntity(player, IDF.playerBuffHandle)
	end
	if IDF.playerEntityId and (not player or player.id ~= IDF.playerEntityId) then
		local oldPlayer = getEntityById(IDF.playerEntityId)
		if oldPlayer and oldPlayer.soul then
			removeBuffFromEntity(oldPlayer, IDF.playerBuffHandle)
		end
	end

	local justReleasedId = IDF.horseEntityId
	if IDF.horseEntityId then
		releaseTrackedHorse("disabled")
	end

	cleanupPendingHorses(justReleasedId)
	if playerRemoved then
		IDF.playerEntityId = nil
		IDF.playerBuffHandle = nil
	end
	IDF.playerNeedsReapply = false
end

-- Returns true when no owned horse is currently loaded, or when the loaded owned
-- horse is mounted and not awaiting reapply.
local function isLoadedHorseReady()
	local horseKnown, ownedHorseId = getOwnedHorseId()
	if not horseKnown or not ownedHorseId then
		return true
	end
	local horse = getEntityById(ownedHorseId)
	if not horse then
		return true
	end
	if not horse.soul then
		return false
	end
	if IDF.horseNeedsReapply then
		return false
	end
	local liveState = queryBuffActive(horse)
	if liveState == true then
		return true
	end
	if liveState == false then
		return false
	end
	return IDF.horseEntityId == ownedHorseId and IDF.horseBuffHandle ~= nil
end

function IDF.ScheduleLoadToastIfNeeded()
	if IDF.loadNotified or IDF.toastScheduled then
		return
	end
	if not (IDF.inWorld and IDF.gameplayReady and IDF.enabled and IDF.notifyOnLoad) then
		return
	end
	if IDF.playerNeedsReapply or not isLoadedHorseReady() then
		return
	end
	if not (Script and Script.SetTimer) then
		IDF.loadNotified = true
		showToast("@idf_hud_active")
		return
	end

	IDF.toastScheduled = true
	IDF.toastGen = IDF.toastGen + 1
	local gen = IDF.toastGen

	local ok = pcall(Script.SetTimer, IDF.toastDelayMs, function()
		if gen ~= IDF.toastGen then
			return
		end
		IDF.toastScheduled = false
		if not (IDF.inWorld and IDF.gameplayReady and IDF.enabled and IDF.notifyOnLoad) or IDF.loadNotified then
			return
		end
		if IDF.playerNeedsReapply or not isLoadedHorseReady() then
			return
		end
		local liveState = queryBuffActive(player)
		local active = (liveState == true) or (liveState == nil and IDF.playerBuffHandle ~= nil)
		if not active then
			return
		end
		IDF.loadNotified = true
		showToast("@idf_hud_active")
	end)

	if not ok then
		IDF.toastScheduled = false
	end
end

-- Hands back any queued handle for a re-owned / re-enabled horse before removing
-- its pendingCleanupHorses entry so handle-only souls never lose track of it.
local function reclaimQueuedHorse(ownedHorseId, horseEntity)
	local queued = IDF.pendingCleanupHorses[ownedHorseId]
	if queued == nil then
		return
	end

	local queuedHandle = (type(queued) ~= "boolean") and queued or nil

	if not horseEntity then
		if IDF.horseEntityId ~= ownedHorseId then
			IDF.horseEntityId = ownedHorseId
			IDF.horseBuffHandle = queuedHandle
			IDF.horseNeedsReapply = true
			IDF.pendingCleanupHorses[ownedHorseId] = nil
			return
		end
		if not IDF.horseBuffHandle and queuedHandle then
			IDF.horseBuffHandle = queuedHandle
			IDF.horseNeedsReapply = true
			IDF.pendingCleanupHorses[ownedHorseId] = nil
			return
		end
		if not queuedHandle or queuedHandle == IDF.horseBuffHandle then
			IDF.horseNeedsReapply = true
			IDF.pendingCleanupHorses[ownedHorseId] = nil
		end
		return
	end

	if not IDF.horseBuffHandle and queuedHandle then
		IDF.horseEntityId = ownedHorseId
		IDF.horseBuffHandle = queuedHandle
		IDF.horseNeedsReapply = true
		IDF.pendingCleanupHorses[ownedHorseId] = nil
		return
	end

	if queuedHandle and queuedHandle ~= IDF.horseBuffHandle then
		if removeBuffFromEntity(horseEntity, queuedHandle) then
			IDF.pendingCleanupHorses[ownedHorseId] = nil
		end
		return
	end

	IDF.horseNeedsReapply = true
	IDF.pendingCleanupHorses[ownedHorseId] = nil
end

function IDF.SyncBuffs(forceReapply, suppressLoadToast)
	if not IDF.inWorld then
		return false
	end

	local horseKnown, ownedHorseId = getOwnedHorseId()
	if not IDF.enabled then
		if IDF.playerBuffHandle and player and player.soul and removeBuffFromEntity(player, IDF.playerBuffHandle) then
			IDF.playerEntityId = nil
			IDF.playerBuffHandle = nil
		end
		cleanupPendingHorses(nil)
		return false
	end

	local playerMounted = false
	if player and player.id and player.soul then
		local reapplyPlayer = (forceReapply == true) or IDF.playerNeedsReapply
		IDF.playerEntityId, IDF.playerBuffHandle, playerMounted = syncEntityBuff(
			player,
			IDF.playerEntityId,
			IDF.playerBuffHandle,
			reapplyPlayer,
			"player"
		)
		if playerMounted then
			IDF.playerNeedsReapply = false
		end
	end
	if not playerMounted and IDF.playerNeedsReapply then
		cancelPendingToast()
	end

	if horseKnown then
		if not ownedHorseId and IDF.horseEntityId then
			releaseTrackedHorse("ownership lost")
		end
		if ownedHorseId then
			if IDF.horseEntityId and IDF.horseEntityId ~= ownedHorseId then
				releaseTrackedHorse("horse changed")
			end
			local horse = getEntityById(ownedHorseId)
			reclaimQueuedHorse(ownedHorseId, horse)

			if horse and horse.id and horse.soul then
				local reapplyHorse = (forceReapply == true) or IDF.horseNeedsReapply
				local horseMounted
				IDF.horseEntityId, IDF.horseBuffHandle, horseMounted = syncEntityBuff(
					horse,
					IDF.horseEntityId,
					IDF.horseBuffHandle,
					reapplyHorse,
					"horse"
				)
				if horseMounted then
					IDF.horseNeedsReapply = false
				end
			end
			if not horse then
				if IDF.horseEntityId ~= ownedHorseId then
					IDF.horseEntityId = ownedHorseId
					IDF.horseBuffHandle = nil
				end
				IDF.horseNeedsReapply = true
			end
		end
	end

	cleanupPendingHorses(horseKnown and ownedHorseId or nil)

	local horseReady = isLoadedHorseReady()
	if not horseReady then
		cancelPendingToast()
	end

	if playerMounted and horseReady and IDF.gameplayReady and not suppressLoadToast then
		IDF.ScheduleLoadToastIfNeeded()
	end

	return playerMounted
end

local function scheduleGuard(gen)
	if not (Script and Script.SetTimer) then
		return
	end
	pcall(Script.SetTimer, IDF.guardIntervalMs, function()
		if gen ~= IDF.guardGen or not IDF.inWorld then
			return
		end
		IDF.SyncBuffs(false, false)
		scheduleGuard(gen)
	end)
end

function IDF.OnLoadingComplete()
	IDF.inWorld = true
	IDF.gameplayReady = false
	IDF.loadEventsSeen = { OnLoadingComplete = true }
	IDF.loadNotified = false
	cancelPendingToast()

	-- Pre-mount early, but withhold HUD toast until OnGameplayStarted confirms
	-- save restoration has finished.
	IDF.playerNeedsReapply = true
	IDF.horseNeedsReapply = true
	IDF.SyncBuffs(true, true)

	IDF.guardGen = IDF.guardGen + 1
	scheduleGuard(IDF.guardGen)

	logMsg("Loading complete (awaiting OnGameplayStarted for toast), enabled=" .. tostring(IDF.enabled))
end

function IDF.OnGameplayStarted()
	local wasInWorld = IDF.inWorld
	local newLoad = (not wasInWorld) or (IDF.loadEventsSeen["OnGameplayStarted"] == true)
	IDF.inWorld = true
	IDF.gameplayReady = true

	if newLoad then
		IDF.loadEventsSeen = {}
		IDF.loadNotified = false
		cancelPendingToast()
	end
	IDF.loadEventsSeen["OnGameplayStarted"] = true

	-- Save restoration is complete; force fresh mount before scheduling toast.
	IDF.playerNeedsReapply = true
	IDF.horseNeedsReapply = true
	IDF.SyncBuffs(true, false)

	IDF.guardGen = IDF.guardGen + 1
	scheduleGuard(IDF.guardGen)

	logMsg("Gameplay started, newLoad=" .. tostring(newLoad) .. ", enabled=" .. tostring(IDF.enabled))
end

function IDF.StopWorldSession(reason)
	IDF.inWorld = false
	IDF.gameplayReady = false
	IDF.loadNotified = false
	IDF.loadEventsSeen = {}
	IDF.pendingCleanupHorses = {}
	cancelPendingToast()
	IDF.guardGen = IDF.guardGen + 1
	IDF.ClearHandles()
	logMsg("World session stopped (" .. tostring(reason) .. ")")
end

local function formatEntityBuffState(entity, isOwned, handle, needsReapply)
	if not isOwned then
		return "NONE"
	end
	if not entity then
		return "NOT_LOADED"
	end
	local liveState = queryBuffActive(entity)
	if liveState == true then
		return "ACTIVE"
	end
	if liveState == false then
		return "INACTIVE"
	end
	if needsReapply then
		return "INACTIVE"
	end
	if IDF.enabled and handle then
		return "UNVERIFIED"
	end
	return "INACTIVE"
end

function IDF.Status()
	local playerEnt = (player and player.id) and player or nil
	local playerState = formatEntityBuffState(playerEnt, playerEnt ~= nil, IDF.playerBuffHandle, IDF.playerNeedsReapply)

	local horseKnown, ownedHorseId = getOwnedHorseId()
	local horseId = horseKnown and ownedHorseId or IDF.horseEntityId
	local horseEnt = getEntityById(horseId)
	local horseState = formatEntityBuffState(horseEnt, horseId ~= nil, IDF.horseBuffHandle, IDF.horseNeedsReapply)

	local pendingCount = 0
	for _ in pairs(IDF.pendingCleanupHorses) do
		pendingCount = pendingCount + 1
	end

	local summary = string.format(
		"v%s | enabled=%s | notify=%s | inWorld=%s | ready=%s | playerBuff=%s (ent=%s) | horseBuff=%s (ent=%s) | pendingHorseCleanup=%d",
		IDF.version,
		tostring(IDF.enabled),
		tostring(IDF.notifyOnLoad),
		tostring(IDF.inWorld),
		tostring(IDF.gameplayReady),
		playerState,
		tostring(playerEnt and playerEnt.id or nil),
		horseState,
		tostring(horseId),
		pendingCount
	)
	logMsg(summary)
end

function IDF.Toggle()
	IDF.enabled = not IDF.enabled
	if not IDF.enabled then
		cancelPendingToast()
		IDF.RemoveActiveBuffs()
		logMsg("Durability buff disabled (food/herb DecayTime=0 PTF remains active until mod unload)")
		showToast("@idf_hud_disabled")
		return
	end
	IDF.playerNeedsReapply = true
	IDF.horseNeedsReapply = true
	IDF.SyncBuffs(true, true)
	logMsg("Durability buff enabled")
	showToast("@idf_hud_enabled")
end

function IDF.Reapply()
	if not IDF.enabled then
		logMsg("Mod is currently disabled; run idf_toggle first")
		return
	end
	IDF.RemoveActiveBuffs()
	IDF.playerNeedsReapply = true
	IDF.horseNeedsReapply = true
	local ok = IDF.SyncBuffs(true, true)
	local state = queryBuffActive(player)
	local label = (state == true) and "ACTIVE" or ((ok and state == nil) and "UNVERIFIED" or "INACTIVE")
	logMsg("Reapply finished, playerBuff=" .. label)
end

function IDF.ToggleNotify()
	IDF.notifyOnLoad = not IDF.notifyOnLoad
	if not IDF.notifyOnLoad then
		cancelPendingToast()
	end
	logMsg("Load toast notification set to " .. tostring(IDF.notifyOnLoad))
end

function IDF:OnUIEvent(actionName, eventName)
	if actionName ~= "System" then
		return
	end
	if eventName == "OnLoadingComplete" then
		IDF.OnLoadingComplete()
		return
	end
	if eventName == "OnGameplayStarted" then
		IDF.OnGameplayStarted()
		return
	end
	if eventName == "OnGameplayEnded" or eventName == "OnUnloadStart" then
		IDF.StopWorldSession(eventName)
	end
end

local function registerCommand(name, code, help)
	if not (System and System.AddCCommand) then
		return
	end
	local ok, err = pcall(System.AddCCommand, name, code, help)
	if not ok then
		logMsg("Failed to register command " .. name .. ": " .. tostring(err))
	end
end

registerCommand("idf_status",  "InfiniteDurabilityFreshness.Status()",       "Print Infinite Durability & Freshness status")
registerCommand("idf_toggle",  "InfiniteDurabilityFreshness.Toggle()",       "Toggle player and horse durability buff on/off")
registerCommand("idf_reapply", "InfiniteDurabilityFreshness.Reapply()",      "Force reapply durability buff to player and horse")
registerCommand("idf_notify",  "InfiniteDurabilityFreshness.ToggleNotify()", "Toggle save-load HUD toast notification")

if UIAction and UIAction.RegisterEventSystemListener then
	local ok, err = pcall(UIAction.RegisterEventSystemListener, IDF, "", "", "OnUIEvent")
	if not ok then
		logMsg("Event listener registration failed: " .. tostring(err))
	end
end

logMsg("Loaded v" .. IDF.version .. " (buffId=" .. IDF.buffId .. ")")
