-- Dynamic Sequential Mission Campaign -- HOOKS module


-- ## LIBS	
module('HOOK', package.seeall)
base 						= _G	
require 					= base.require		
io 							= require('io')
lfs 						= require('lfs')
os 							= require('os')
minizip 					= require('minizip')
DSMCdir						= lfs.writedir() .. "DSMC/"
DSOdir						= lfs.writedir()

guiBindPath = './dxgui/bind/?.lua;' .. 
              './dxgui/loader/?.lua;' .. 
              './dxgui/skins/skinME/?.lua;' .. 
              './dxgui/skins/common/?.lua;'

package.path = 
	''
	..  DSMCdir..'?.lua;'
    .. guiBindPath
	.. './MissionEditor/?.lua;'
    .. './MissionEditor/modules/?.lua;'	
    .. './Scripts/?.lua;'
    .. './LuaSocket/?.lua;'
	.. './Scripts/UI/?.lua;'
	.. './Scripts/UI/Multiplayer/?.lua;'
	.. './Scripts/DemoScenes/?.lua;'
	.. './MAC_Gui/?.lua;'	
	.. package.path

DSMC_ModuleName  			= "HOOKS"
DSMC_MainVersion 			= "1"
DSMC_SubVersion 			= "5"
DSMC_SubSubVersion 			= "0"
DSMC_Build 					= "3399"
DSMC_Date					= "2026/12/07"

-- ## DEBUG TO TEXT FUNCTION DO NOT TOUCH THIS
local forceServerMode 		= false

-- keep old DSMC.log file as "old"
local cur_debuglogfile  = io.open(lfs.writedir() .. "Logs/" .. "DSMC.log", "r")
local old_debuglogfile  = io.open(lfs.writedir() .. "Logs/" .. "DSMC_old.log", "w")
if cur_debuglogfile then
	old_debuglogfile:write(cur_debuglogfile:read("*a"))
	old_debuglogfile:close()
	cur_debuglogfile:close()
end	

-- set new DSMC.log file
debuglogfile 	= io.open(lfs.writedir() .. "Logs/" .. "DSMC.log", "w")
debuglogfile:close()
function writeDebugBase(debuglog, othervar)
	if debuglog then
		f = io.open(lfs.writedir() .. "Logs/" .. "DSMC.log", "r")		
		oldDebug = f:read("*all")
		f:close()
		newDebug = oldDebug .. "\n" .. os.date("%H:%M:%S") .. " - " .. debuglog
		n = io.open(lfs.writedir() .. "Logs/" .. "DSMC.log", "w")		
		n:write(newDebug)
		if othervar then n:write("othervar exist\n") end
		n:close()
	end
end
function writeDebugDetail(debuglog, othervar)
	if debuglog and debugProcessDetail then
		f = io.open(lfs.writedir() .. "Logs/" .. "DSMC.log", "r")		
		oldDebug = f:read("*all")
		f:close()
		newDebug = oldDebug .. "\n" .. os.date("%H:%M:%S") .. " - " .. debuglog
		n = io.open(lfs.writedir() .. "Logs/" .. "DSMC.log", "w")		
		n:write(newDebug)
		if othervar then n:write("othervar exist\n") end
		n:close()
	end
end
writeDebugDetail(DSMC_ModuleName .. ": local required and debug functions loaded")

--## MAIN VARIABLES
DSMC 						= {} -- main plugin table. Sim callback are here, while function is int the module (HOOK) 
tempEnv 					= {} -- 
StartFilterCode				= "DSMC"
writeDebugBase(DSMC_ModuleName .. ": main variables loaded")

-- ## LOCAL VARIABLES
loadedMizFileName 			= nil
loadedMissionPath 			= nil
DSMCloader 					= false
DCSshouldCloseNow			= false
mapObj_deathcounter 		= 0
baseGcounter 				= 100000 -- placeholder
baseUcounter		 		= 110000 -- placeholder
saveCounter					= 0 
StaticStartNumber 			= 0
NEWstartTime 				= nil
NEWstartDateYear			= nil
NEWstartDateMonth			= nil
NEWstartDateDay				= nil
NEWstartTime				= nil			
NEWstartDateDay				= nil
NEWstartDateYear			= nil
NEWstartDateMonth			= nil
NEWweather 					= nil 
strDeadUnits				= nil
strScenObj					= nil
strUnitsUpdate				= nil
strAirbases					= nil
strWeather					= nil
strSpawned					= nil
tempWeatherTable			= nil
trackspawnedinfantry		= true
autosavefrequency			= nil -- minutes
DCS_Multy					= nil
DCS_Server					= nil
DSMC_isRecovering			= false
local alreadyStarted		= false
writeDebugDetail(DSMC_ModuleName .. ": local variables loaded")

-- ## PATHS VARIABLES
missionfilesdirectory 		= lfs.writedir() .. "Missions/"
DSMCdirectory				= DSMCdir
DSMCtemp					= missionfilesdirectory .. "Temp/"
DSMCfiles					= missionfilesdirectory .. "Temp/Files/"  
tempmissionfilesdirectory	= lfs.tempdir() .. "DSMCunpack/"
configfilesdirectory		= lfs.writedir() .. "Config/"
NewMizTempDir 				= "SAVE_TempMix/"	
OldMissionPath 				= missionfilesdirectory .. "Temp/" .. "mission"
NewMissionPath 				= missionfilesdirectory .. "Temp/" .. NewMizTempDir .. "mission"
OldDictPath 				= missionfilesdirectory .. "Temp/" .. "dictionary"
NewDictPath 				= missionfilesdirectory .. "Temp/" .. NewMizTempDir .."l10n/" .. "DEFAULT/" .. "dictionary"	
OldMResPath 				= missionfilesdirectory .. "Temp/" .. "mapResource"
NewMResPath 				= missionfilesdirectory .. "Temp/" .. NewMizTempDir .."l10n/" .. "DEFAULT/" .. "mapResource"
NewFilesDir					= missionfilesdirectory .. "Temp/" .. NewMizTempDir .."l10n/" .. "DEFAULT/"
OldWrhsPath 				= missionfilesdirectory .. "Temp/" .. "warehouses"
NewWrhsPath 				= missionfilesdirectory .. "Temp/" .. NewMizTempDir .."warehouses"
ImagesPath 					= lfs.writedir() .. "DSMC/Images/"
logpath 					= lfs.writedir() .. "Logs/mixpath.txt"
tempPath 					= missionfilesdirectory .. "DSMC_tempFile.miz"
missionscriptingluaPath		= lfs.currentdir() .. "Scripts/MissionScripting.lua"
autoexeccfgluaPath			= lfs.writedir() .. "Config/autoexec.cfg"
writeDebugDetail(DSMC_ModuleName .. ": paths variable loaded")
DSMC_AutoModifyAutoexeccfg = false -- true / false. If true, DSMC will modify autoexec.cfg to allow net.dostring_in for userhooks and scripting. If false, it will not modify the file. don't use till ED put again the new system in place

local function missionscripting_modifier()
	local function escapePattern(pattern)
		local specials = "().%+-*?[^$"
		return pattern:gsub("[" .. specials .. "]", "%%%1")
	end

	local function replaceText(oldText, findText, replaceText)
		local escapedFindText = escapePattern(findText)
		return oldText:gsub(escapedFindText, replaceText)
	end

	local function contains(haystack, needle)
		-- Effettua l'escape dei caratteri speciali nella stringa 'needle'
		local function escape_special_characters(str)
			local replacements = {
				['%'] = '%%',
				['^'] = '%^',
				['$'] = '%$',
				['('] = '%(',
				[')'] = '%)',
				['%['] = '%[%]',
				['{'] = '%{',
				['}'] = '%}',
				['.'] = '%.',
				['*'] = '%*',
				['+'] = '%+',
				['-'] = '%-',
				['?'] = '%?',
				['\0'] = '%z'
			}
			
			return (str:gsub(".", replacements))
		end
	
		-- Escape della stringa 'needle'
		local escaped_needle = escape_special_characters(needle)
		
		-- Controlla se 'needle' è contenuta in 'haystack'
		return haystack:find(escaped_needle) ~= nil
	end

	-- Add missionscripting.lua line abrest
	local f=io.open(missionscriptingluaPath,"r")
	if f~=nil then 
		local oldText = f:read("*all")
		io.close(f)
		local alreadyModified = false		
		if contains(oldText, [[pcall(dofile, lfs.writedir() .. "DSMC/EMBD_inj.lua")]]) then
			alreadyModified = true
		end
		
		if alreadyModified == false then
			local check = contains(oldText, [[dofile('Scripts/ScriptingSystem.lua')]])
			local newText = replaceText(oldText, [[dofile('Scripts/ScriptingSystem.lua')]], [[dofile('Scripts/ScriptingSystem.lua')]] .. "\n" .. [[pcall(dofile, lfs.writedir() .. "DSMC/EMBD_inj.lua")]])
			local o = io.open(missionscriptingluaPath, "w")
			o:write(newText)
			o:close()
			writeDebugBase(DSMC_ModuleName .. ": added missionscripting.lua code")
			return true
		
		else
			writeDebugBase(DSMC_ModuleName .. ": missionscripting.lua already modified for EMBD module")
			return true
		end
	else 
		io.close(f) 
	end



end

local function autoexec_cfg_modifier()

	if DSMC_AutoModifyAutoexeccfg == true then

		local function escapePattern(pattern)
			local specials = "().%+-*?[^$"
			return pattern:gsub("[" .. specials .. "]", "%%%1")
		end

		local function replaceText(oldText, findText, replaceText)
			local escapedFindText = escapePattern(findText)
			return oldText:gsub(escapedFindText, replaceText)
		end

		local function contains(haystack, needle)
			-- Effettua l'escape dei caratteri speciali nella stringa 'needle'
			local function escape_special_characters(str)
				local replacements = {
					['%'] = '%%',
					['^'] = '%^',
					['$'] = '%$',
					['('] = '%(',
					[')'] = '%)',
					['%['] = '%[%]',
					['{'] = '%{',
					['}'] = '%}',
					['.'] = '%.',
					['*'] = '%*',
					['+'] = '%+',
					['-'] = '%-',
					['?'] = '%?',
					['\0'] = '%z'
				}
				
				return (str:gsub(".", replacements))
			end
		
			-- Escape della stringa 'needle'
			local escaped_needle = escape_special_characters(needle)
			
			-- Controlla se 'needle' è contenuta in 'haystack'
			return haystack:find(escaped_needle) ~= nil
		end

		local codel1 = [=[if not net then net = {} end]=]
		local codel2 = [=[net.allow_unsafe_api = { "userhooks", "scripting", "gui" }]=]
		local codel3 = [=[net.allow_dostring_in = { "mission", "scripting", "gui", "export", "config" }]=]

		local codel2b = [=[net.allow_unsafe_api = { "userhooks" }]=]
		local codel3b = [=[net.allow_dostring_in = { "mission" }]=]

		local checkSnippet1 = [=[net.allow_unsafe_api = { "userhooks"]=]
		local checkSnippet2 = [=[net.allow_dostring_in = { "mission"]=]

		-- Add autoexec.cfg lines
		local f=io.open(autoexeccfgluaPath,"r")
		if f~=nil then 
			local oldText = f:read("*all")
			io.close(f)
			local alreadyModified = false		
			if contains(oldText, checkSnippet1) and contains(oldText, checkSnippet2) then
				alreadyModified = true
			end
			
			if alreadyModified == false then
				local newText = oldText .. "\n" .. codel1
				newText = newText .. "\n" .. codel2b
				newText = newText .. "\n" .. codel3b

				local o = io.open(autoexeccfgluaPath, "w")
				o:write(newText)
				o:close()
				writeDebugBase(DSMC_ModuleName .. ": added autoexec.cfg code")
				return true
			
			else
				writeDebugBase(DSMC_ModuleName .. ": autoexec.cfg already modified for net_dostring_in")
				return true
			end
		else 
			io.close(f) 
		end
	else
		writeDebugBase(DSMC_ModuleName .. ": autoexec.cfg skip check, DSMC_AutoModifyAutoexeccfg is false")
		return true
	end
end

local function loadDSMCHooks()

	-- ## DSMC CORE MODULES
	UTIL						= require("UTIL")
	writeDebugBase(DSMC_ModuleName .. ": loaded UTIL module")
	SAVE 						= require("SAVE")
	writeDebugBase(DSMC_ModuleName .. ": loaded SAVE module")

			
	missionscripting_modifier()
	autoexec_cfg_modifier()
	
	-- built wpn database if version is changed
	UTIL.createAircraftsDb()
	UTIL.createWeaponsDb()

	if UTIL and SAVE then

		DSMCloader = true
		local autosaveVal = nil
		if DCS.getConfigValue("norender") == 0 or forceServerMode == true then
			--writeDebugBase(DSMC_ModuleName .. ": autosaveVal, server mode")

			local dso_fcn, dso_err = dofile(DSOdir .. "DSMC_Dedicated_Server_options.lua")
			--writeDebugBase(DSMC_ModuleName .. ": autosaveVal, file loaded")
			if DSMC_AutosaveProcess == true then
				writeDebugBase(DSMC_ModuleName .. ": autosaveVal, DSMC_AutosaveProcess is true")
				autosaveVal = true
			end
		else
			local opt_fcn, opt_err = dofile(lfs.writedir() .. "Config/options.lua")
			--writeDebugBase(DSMC_ModuleName .. ": autosaveVal, options loaded")
			if options then
				for opt_id, opt_data in pairs(options) do
					if opt_id == "plugins" then
						for pl_id, pl_data in pairs (opt_data) do
							if pl_id == "DSMC" then				
								--writeDebugBase(DSMC_ModuleName .. ": autosaveVal, options DSMC identified: " .. tostring(pl_data.ATRL))		
								autosaveVal = pl_data.ATRL
							end
						end
					end
				end
			end	
		end

	else
		writeDebugBase(DSMC_ModuleName .. ": SAVER or UTIL failed loading, stop process")
		return
	end

end

--## PROCESS FUNCTIONS

local function cleanTemp()

	local deletedir
	deletedir = function(dir)
		for file in lfs.dir(dir) do
			if file then
				local file_path = dir..'/'..file
				if file ~= "." and file ~= ".." then
					if lfs.attributes(file_path, 'mode') == 'file' then
						os.remove(file_path)
						--print('remove file',file_path)
					elseif lfs.attributes(file_path, 'mode') == 'directory' then
						--print('dir', file_path)
						deletedir(file_path)
					end
				end
			end
		end
		lfs.rmdir(dir)
		--print('remove dir',dir)
	end


	deletedir(DSMCtemp)
end

local function recoverAutosave()
	if 	UTIL.fileExist(DSMCfiles .. "tblDeadUnits.lua") and 
		UTIL.fileExist(DSMCfiles .. "tblDeadScenObj.lua") and
		UTIL.fileExist(DSMCfiles .. "tblUnitsUpdate.lua") and
		UTIL.fileExist(DSMCfiles .. "tblAirbases.lua") and
		UTIL.fileExist(DSMCfiles .. "tblSpawned.lua") and
		UTIL.fileExist(DSMCfiles .. "tblWarehousesContent.lua") and
		UTIL.fileExist(DSMCfiles .. "tblConquer.lua") and
		UTIL.fileExist(DSMCfiles .. "tblCoaChanges.lua") then

		--old_TAIR_var = TAIR_var
		--TAIR_var = false
		writeDebugBase(DSMC_ModuleName .. ": there are recoverable files, recovering mission")
		loadedMissionPath = DSMCfiles .. "tempFile.miz"
		DSMC_isRecovering = true
		SAVE.getMizFiles(loadedMissionPath)
		batchSaveProcess()	
		os.remove(DSMCfiles .. "tempFile.miz")
		lfs.rmdir(DSMCfiles)
		lfs.rmdir(DSMCtemp)	

		writeDebugBase(DSMC_ModuleName .. ": mission recovered")
		--TAIR_var = old_TAIR_var

		if UTIL.fileExist(lfs.writedir() .. "Logs/" .. "dcs.log.old") then
			UTIL.copyFile(lfs.writedir() .. "Logs/" .. "dcs.log.old", lfs.writedir() .. "Logs/" .. "dcs.log.old.crashed")
		end
		cleanTemp()

	else
		writeDebugBase(DSMC_ModuleName .. ": no mission to recover")
		cleanTemp()
	end
end

local function extractMissionNameDSMC(path)
    -- Estrae il nome del file che inizia con DSMC
    local filename = string.match(path, "([\\/]DSMC[^\\/]+)$")
    if filename then
        -- Rimuove lo slash iniziale
        filename = filename:sub(2)
        -- Rimuove l'estensione, se presente (.miz, .sav o qualsiasi altra)
        return string.match(filename, "^(.-)%.[^%.]+$") or filename
    else
        return nil
    end
end

local function startDSMCprocess()

	if UTIL and SAVE then
		
		DCS_Multy	= DCS.isMultiplayer()
		DCS_Server 	= DCS.isServer()
		DCS_HasGraphics = false

		local function is_norender()
			return DCS.getConfigValue("norender")
		end
		if is_norender() == 0 then
			DCS_HasGraphics = true
		end

		writeDebugBase(DSMC_ModuleName .. ": DCS_Multy: " .. tostring(DCS.isMultiplayer()))		
		writeDebugBase(DSMC_ModuleName .. ": DCS_Server: " .. tostring(DCS.isServer()))	
		
		--local optCode = DCS.getMissionOptions()

		local usingInternalOptions = true
		if DCS_HasGraphics == false or forceServerMode == true then -- DCS_Multy

			writeDebugBase(DSMC_ModuleName .. ": Server mode active")
			writeDebugBase(DSMC_ModuleName .. ": forceServerMode: " .. tostring(forceServerMode))
			local dso_fcn, dso_err = dofile(DSOdir .. "DSMC_Dedicated_Server_options.lua")
			usingInternalOptions = false
			if dso_err then
				writeDebugBase(DSMC_ModuleName .. ": dso_fcn error = " .. tostring(dso_fcn))
				writeDebugBase(DSMC_ModuleName .. ": dso_err error = " .. tostring(dso_err))
			end
		else
			writeDebugBase(DSMC_ModuleName .. ": Standard mode active")

			local opt_fcn, opt_err = dofile(lfs.writedir() .. "Config/options.lua")
			if opt_err then
				writeDebugBase(DSMC_ModuleName .. ": opt_fcn error = " .. tostring(opt_fcn))
				writeDebugBase(DSMC_ModuleName .. ": opt_err error = " .. tostring(opt_err))
			end
			if options then
				for opt_id, opt_data in pairs(options) do
					if opt_id == "plugins" then
						for pl_id, pl_data in pairs (opt_data) do
							if pl_id == "DSMC" then						
								
								opt_CRST_var 		= pl_data.CRST	
								opt_TMUP_cont_var	= pl_data.TMUP_opt	or 2
								opt_TMUP_min_var 	= pl_data.TMUP_min	
								opt_TMUP_max_var 	= pl_data.TMUP_max								
								
								opt_WRHS_var 		= pl_data.WRHS	
								opt_WTHR_var 		= pl_data.WTHR

								opt_ATRL_var		= pl_data.ATRL
								opt_ATRL_time_var	= pl_data.ATRL_time
								opt_S247_var		= pl_data.S247
								opt_S247_time_var	= pl_data.S247_time
								opt_RF10_var		= pl_data.RF10

								opt_EMDB_var		= pl_data.EXCL_var
								opt_DYNC_var		= pl_data.DYNC
								opt_DEBUG_var		= pl_data.DEBUG
								opt_AIEN_var		= pl_data.AIEN
								opt_AIEN_AS_var		= pl_data.AIEN_AS
								opt_AIEN_reac_var	= pl_data.AIEN_reactions
								opt_AIEN_supr_var	= pl_data.AIEN_suppression
								opt_AIEN_dism_var	= pl_data.AIEN_dismount
								opt_AIEN_arty_var	= pl_data.AIEN_firemissions

								--opt_CTLD1_var		= pl_data.CTLD1
								--opt_CTLD2_var		= pl_data.CTLD2
								--opt_MOBJ_var 		= true -- pl_data.MOBJ
								--opt_TMUP_var		= true -- pl_data.TMUP
								--opt_SPWN_var		= true -- pl_data.SPWN	
								--opt_FLAG_var		= pl_data.FLAG	

							end
						end
					end
				end
			end	
			
			if opt_S247_var == false then
				opt_S247_time_var = nil
			end

		end

		writeDebugBase(DSMC_ModuleName .. ": opt_EMDB_var: " ..tostring(opt_EMDB_var))
		if opt_EMDB_var == 0 then
			opt_EMDB_var = "Exclude"
		elseif opt_EMDB_var == 1 then
			opt_EMDB_var = "XCL"
		elseif opt_EMDB_var == 2 then
			opt_EMDB_var = "NoTrack"
		elseif opt_EMDB_var == 3 then
			opt_EMDB_var = "NoSave"	
		elseif opt_EMDB_var == 4 then
			opt_EMDB_var = "NoUpdate"	
		elseif opt_EMDB_var == 5 then
			opt_EMDB_var = "NoUP"	
		elseif opt_EMDB_var == 6 then
			opt_EMDB_var = "NoKill"	
		elseif opt_EMDB_var == 7 then
			opt_EMDB_var = "NoDeath"				
		end
		writeDebugBase(DSMC_ModuleName .. ": opt_EMDB_var: " ..tostring(opt_EMDB_var))

		if opt_TMUP_min_var == 0 then
			opt_TMUP_min_var = 4
		elseif opt_TMUP_min_var == 1 then
			opt_TMUP_min_var = 6
		elseif opt_TMUP_min_var == 2 then
			opt_TMUP_min_var = 8
		elseif opt_TMUP_min_var == 3 then
			opt_TMUP_min_var = 10
		elseif opt_TMUP_min_var == 4 then
			opt_TMUP_min_var = 12
		elseif opt_TMUP_min_var == 5 then
			opt_TMUP_min_var = 14
		end

		if opt_TMUP_max_var == 0 then
			opt_TMUP_max_var = 15
		elseif opt_TMUP_max_var == 1 then
			opt_TMUP_max_var = 17
		elseif opt_TMUP_max_var == 2 then
			opt_TMUP_max_var = 19
		elseif opt_TMUP_max_var == 3 then
			opt_TMUP_max_var = 21
		elseif opt_TMUP_max_var == 4 then
			opt_TMUP_max_var = 23
		end
		

		--###################################################################################################

		-- fixed on variables
		MOBJ_var 							= true -- opt_MOBJ_var or DSMC_MapPersistence
		TMUP_var							= true -- opt_TMUP_var or DSMC_UpdateStartTime	
		WRHS_var							= true -- opt_WRHS_var or DSMC_TrackWarehouses
		SPWN_var							= true -- opt_SPWN_var or DSMC_TrackSpawnedUnits
		
		-- mixed variables
		if usingInternalOptions == true then
			DEBUG_var							= opt_DEBUG_var
			CRST_var 							= opt_CRST_var	
			TMUP_cont_var						= opt_TMUP_cont_var
			TMUP_min_var						= opt_TMUP_min_var
			TMUP_max_var						= opt_TMUP_max_var
			WRHS_rblt							= opt_WRHS_var
			WTHR_var							= opt_WTHR_var
			ATRL_var							= opt_ATRL_var
			ATRL_time_var						= opt_ATRL_time_var
			S247_var							= opt_S247_time_var
			RF10_var							= opt_RF10_var 
			EMBD_var							= opt_EMDB_var 
			DYNC_var 							= opt_DYNC_var
			AIEN_var							= opt_AIEN_var ~= false -- default on, as in optionsDb
			AIEN_AS_var							= opt_AIEN_AS_var == true -- default off, as in optionsDb
			AIEN_reac_var						= opt_AIEN_reac_var ~= false -- defaults on, as in optionsDb
			AIEN_supr_var						= opt_AIEN_supr_var ~= false
			AIEN_dism_var						= opt_AIEN_dism_var ~= false
			AIEN_arty_var						= opt_AIEN_arty_var ~= false

		else
			DEBUG_var							= DSMC_DebugMode
			CRST_var 							= DSMC_StaticDeadUnits		
			TMUP_cont_var						= DSMC_UpdateStartTime_mode
			TMUP_min_var						= DSMC_StarTimeHourMin
			TMUP_max_var						= DSMC_StarTimeHourMax
			WRHS_rblt							= DSMC_WarehouseAutoSetup
			WTHR_var							= DSMC_WeatherUpdate
			ATRL_var							= DSMC_AutosaveProcess 
			ATRL_time_var						= DSMC_AutosaveProcess_min 
			S247_var							= DSMC_24_7_serverStandardSetup
			RF10_var							= DSMC_DisableF10save
			EMBD_var							= DSMC_Excl_Tag
			DYNC_var 							= DSMC_DynamicCoalitions
			AIEN_var							= DSMC_enhancedAIbehaviour
			AIEN_AS_var							= DSMC_AIEN_airSupport == true
			AIEN_reac_var						= DSMC_AIEN_reactions ~= false
			AIEN_supr_var						= DSMC_AIEN_suppression ~= false
			AIEN_dism_var						= DSMC_AIEN_dismount ~= false
			AIEN_arty_var						= DSMC_AIEN_firemissions ~= false

		end

		-- server only variables
		STOP_var							= DSMC_AutosaveExit_hours
		STOP_var_time						= DSMC_AutosaveExit_time
		STOP_var_safe						= DSMC_AutosaveExit_safe
		RSTS_var							= DSMC_AutoRestart_active
		UMLS_var							= DSMC_updateMissionList	

		-- CTLD support variables
		CTLD1_var							= true -- DSMC_ctld_recognizeHelos or false
		CTLD2_var							= true -- DSMC_ctld_recognizeVehicles or false		
		
		--------------------------------------------------------------------------------
		--WRHS_real							= opt_WRHS_real or DSMC_WarehouseConvoyResupply


		--###################################################################################################


		-- debug call
		debugProcessDetail = DEBUG_var

		-- test fast server reload
		--S247_var = 0.025

		writeDebugBase(DSMC_ModuleName .. ": S247_var (pre edit) = " ..tostring(S247_var))

		--test standard setup
		if DCS_Multy == true then
			if S247_var == false or S247_var == nil then
				writeDebugBase(DSMC_ModuleName .. ": S247_var is false")
				S247_var = 0
			elseif type(S247_var) == "number" then
				writeDebugBase(DSMC_ModuleName .. ": S247_var is a valid setting: " ..tostring(S247_var))
				if S247_var > 24 then S247_var = 0 end
				writeDebugBase(DSMC_ModuleName .. ": S247_var filtered: " ..tostring(S247_var))
				
				if S247_var > 0 then
					writeDebugBase(DSMC_ModuleName .. ": S247_var filtered child variables")
					UMLS_var = true
					STOP_var = S247_var
					STOP_var_time = 0
					STOP_var_safe = true
					RSTS_var = true
				end			
			elseif type(S247_var) == "string" then
				writeDebugBase(DSMC_ModuleName .. ": S247_var is a string")
				
				local _getParsedHour = function()
					--pcall(function()
						local h = string.sub(S247_var,1,2)
						local m = string.sub(S247_var,4,5) 
						writeDebugBase(DSMC_ModuleName .. ": S247_var parsed h: " ..tostring(h))
						writeDebugBase(DSMC_ModuleName .. ": S247_var parsed h: " ..tostring(m))
						if h ~= nil and m ~= nil then
							local hn = tonumber(h)
							local mn = tonumber(m)

							writeDebugBase(DSMC_ModuleName .. ": S247_var parsed hn: " ..tostring(h))
							writeDebugBase(DSMC_ModuleName .. ": S247_var parsed mn: " ..tostring(mn))

							if type(hn) == "number" and type(mn) == "number" then
								local mnh = mn/60
								writeDebugBase(DSMC_ModuleName .. ": S247_var parsed mnh: " ..tostring(mnh))
								local totVal =  hn + mnh
								writeDebugBase(DSMC_ModuleName .. ": S247_var parsed totVal: " ..tostring(totVal))
								return totVal
							end
						end
					--end)
				end

				local val = _getParsedHour()

				writeDebugBase(DSMC_ModuleName .. ": S247_var parsed: " ..tostring(val))

				S247_var = 0
				UMLS_var = true
				STOP_var = nil
				STOP_var_time = val
				STOP_var_safe = false
				RSTS_var = true
			end
		end

		-- reset variable depending from DSMC_24_7_serverStandardSetup
		--if DCS_Multy == true and S247_var and S247_var > 0 then

		--end

		writeDebugBase(DSMC_ModuleName .. ": S247_var = " ..tostring(S247_var))
		writeDebugBase(DSMC_ModuleName .. ": RF10_var = " ..tostring(RF10_var))
		writeDebugBase(DSMC_ModuleName .. ": MOBJ_var = " ..tostring(MOBJ_var))
		writeDebugBase(DSMC_ModuleName .. ": CRST_var = " ..tostring(CRST_var))
		writeDebugBase(DSMC_ModuleName .. ": WTHR_var = " ..tostring(WTHR_var))
		writeDebugBase(DSMC_ModuleName .. ": TMUP_var = " ..tostring(TMUP_var))
		writeDebugBase(DSMC_ModuleName .. ": TMUP_cont_var = " ..tostring(TMUP_cont_var))
		writeDebugBase(DSMC_ModuleName .. ": TMUP_max_var = " ..tostring(TMUP_max_var))
		writeDebugBase(DSMC_ModuleName .. ": TMUP_min_var = " ..tostring(TMUP_min_var))
		writeDebugBase(DSMC_ModuleName .. ": WRHS_var = " ..tostring(WRHS_var))
		writeDebugBase(DSMC_ModuleName .. ": SPWN_var = " ..tostring(SPWN_var))
		writeDebugBase(DSMC_ModuleName .. ": DEBUG_var = " ..tostring(DEBUG_var))
		writeDebugBase(DSMC_ModuleName .. ": ATRL_var = " ..tostring(ATRL_var))
		writeDebugBase(DSMC_ModuleName .. ": ATRL_time_var = " ..tostring(ATRL_time_var))
		writeDebugBase(DSMC_ModuleName .. ": STOP_var = " ..tostring(STOP_var))
		writeDebugBase(DSMC_ModuleName .. ": STOP_var_time = " ..tostring(STOP_var_time))
		writeDebugBase(DSMC_ModuleName .. ": STOP_var_safe = " ..tostring(STOP_var_safe))
		writeDebugBase(DSMC_ModuleName .. ": RSTS_var = " ..tostring(RSTS_var))
		writeDebugBase(DSMC_ModuleName .. ": UMLS_var = " ..tostring(UMLS_var))
		--writeDebugBase(DSMC_ModuleName .. ": CTLD1_var = " ..tostring(CTLD1_var))
		--writeDebugBase(DSMC_ModuleName .. ": CTLD2_var = " ..tostring(CTLD2_var))
		writeDebugBase(DSMC_ModuleName .. ": EMBD_var = " ..tostring(EMBD_var))
		--writeDebugBase(DSMC_ModuleName .. ": FLAG_var = " ..tostring(FLAG_var))
		writeDebugBase(DSMC_ModuleName .. ": DYNC_var = " ..tostring(DYNC_var))
		writeDebugBase(DSMC_ModuleName .. ": AIEN_var = " ..tostring(AIEN_var))
		writeDebugBase(DSMC_ModuleName .. ": AIEN_AS_var = " ..tostring(AIEN_AS_var))
		writeDebugBase(DSMC_ModuleName .. ": AIEN_reac_var = " ..tostring(AIEN_reac_var))
		writeDebugBase(DSMC_ModuleName .. ": AIEN_supr_var = " ..tostring(AIEN_supr_var))
		writeDebugBase(DSMC_ModuleName .. ": AIEN_dism_var = " ..tostring(AIEN_dism_var))
		writeDebugBase(DSMC_ModuleName .. ": AIEN_arty_var = " ..tostring(AIEN_arty_var))
		writeDebugBase(DSMC_ModuleName .. ": STTS_var = " ..tostring(STTS_var))
		writeDebugBase(DSMC_ModuleName .. ": STTS_path = " ..tostring(STTS_path))
		writeDebugBase(DSMC_ModuleName .. ": STTS_rAM = " ..tostring(STTS_rAM))
		writeDebugBase(DSMC_ModuleName .. ": STTS_rFM = " ..tostring(STTS_rFM))
		writeDebugBase(DSMC_ModuleName .. ": STTS_type = " ..tostring(STTS_type))

		-- ## DSMC ADDITIONAL MODULES
		if UTIL.fileExist(DSMCdir .. "MOBJ" .. ".lua") == true and MOBJ_var == true then
			MOBJ 						= require("MOBJ")
			writeDebugBase(DSMC_ModuleName .. ": loaded MOBJ module")
		end
		if UTIL.fileExist(DSMCdir .. "CRST" .. ".lua") == true and CRST_var == true then
			CRST 						= require("CRST")
			writeDebugBase(DSMC_ModuleName .. ": loaded in CRST module")
		end
		if UTIL.fileExist(DSMCdir .. "WRHS" .. ".lua") == true and WRHS_var == true then
			WRHS 						= require("WRHS")
			writeDebugBase(DSMC_ModuleName .. ": loaded in WRHS module")
		end
		if UTIL.fileExist(DSMCdir .. "WTHR" .. ".lua") == true and WTHR_var == true then
			WTHR 						= require("WTHR")
			writeDebugBase(DSMC_ModuleName .. ": loaded WTHR module")
		end			
		if UTIL.fileExist(DSMCdir .. "TMUP" .. ".lua") == true and TMUP_var == true then
			TMUP 						= require("TMUP")
			writeDebugBase(DSMC_ModuleName .. ": loaded in TMUP module")
		end
		if UTIL.fileExist(DSMCdir .. "SPWN" .. ".lua") == true and SPWN_var == true then
			SPWN 						= require("SPWN")
			writeDebugBase(DSMC_ModuleName .. ": loaded in SPWN module")
		end
		if UTIL.fileExist(DSMCdir .. "ADTR" .. ".lua") == true then
			ADTR 						= require("ADTR")
			writeDebugBase(DSMC_ModuleName .. ": loaded in ADTR module")
		end

		-- debug call check (doesn't print if debugProcessDetail is false!)
		writeDebugDetail(DSMC_ModuleName .. ": debugProcessDetail = " .. tostring(debugProcessDetail))
	
		-- assign auto save frequency in minutes
		if ATRL_var then
			autosavefrequency = tonumber(ATRL_time_var) * 60
		else
			ATRL_var = true
			autosavefrequency = 24*3600+1
		end
		
		-- check STOP_var
		if STOP_var then
			if type(STOP_var) == 'number' then
				if STOP_var > 24 then
					STOP_var = nil
				end
			else
				STOP_var = nil
			end
		end
	
		-- check STOP_var_time
		if STOP_var_time then
			if not STOP_var then
				if type(STOP_var_time) == 'number' then
					if STOP_var_time > 23 or STOP_var_time < 1 then
						STOP_var_time = nil
					end
				else
					STOP_var_time = nil
				end
			else
				STOP_var_time = nil
			end
		end
		writeDebugBase(DSMC_ModuleName .. ": STOP_var_time = " ..tostring(STOP_var_time))
	
		-- ## DSMC LOCAL MODULES
		
		if loadedMizFileName and loadedMissionPath then				
			if string.sub(loadedMizFileName,1,4) == StartFilterCode then
				alreadyStarted = true

				SAVE.getMizFiles(loadedMissionPath)
				if SAVE.tempEnv.mission and SAVE.tempEnv.warehouses and SAVE.tempEnv.dictionary and SAVE.tempEnv.mapResource then

					--if ATRL_var == true then -- Funzione per SIG
					--	writeDebugDetail(DSMC_ModuleName .. ": exporting shared data tables")
					--	UTIL.saveTable("DSMC_warehouse.lua", SAVE.tempEnv.warehouses, lfs.writedir() .. "Missions/DSMC_sharedData/", "int") -- shareddatadirectory
					--	writeDebugDetail(DSMC_ModuleName .. ": exporting done")
					--end


					writeDebugDetail(DSMC_ModuleName .. ": tempEnv.files available")
					--## FILTER PASSED, NOW LOADING EXTERNAL CODE INTO MISSION ENV (INJECTING)
					
					-- check group & unit max ID
					function setMaxId(mixfile)
						local curvalG = 0
						local curvalU = 0
						for coalitionID,coalition in pairs(mixfile["coalition"]) do
							for countryID,country in pairs(coalition["country"]) do
								for attrID,attr in pairs(country) do
									if (type(attr)=="table") then		
										for groupID,group in pairs(attr["group"]) do
											if (group) then
												if group.groupId then
													if curvalG < group.groupId then
														curvalG = group.groupId
													end
												end

												for unitID,unit in pairs(group["units"]) do
													if unit.unitId then
														if curvalU < unit.unitId then
															curvalU = unit.unitId
														end
													end
												end
											end
										end
									end
								end
							end
						end

						if curvalG > 0 and curvalU > 0 then
							writeDebugDetail(DSMC_ModuleName .. ": setMaxId baseGcounter= " .. tostring(curvalG) .. ", baseUcounter= " .. tostring(curvalU))
							return curvalG, curvalU
						else
							writeDebugDetail(DSMC_ModuleName .. ": setMaxId failed to get id results")
							return nil
						end
					end
					local baseGcounter, baseUcounter = setMaxId(SAVE.tempEnv.mission)

					if baseUcounter and baseGcounter then
						baseGcounter = baseGcounter + 1
						baseUcounter = baseUcounter + 1

						writeDebugDetail(DSMC_ModuleName .. ": creating temp folders...")
						lfs.mkdir(DSMCtemp)
						lfs.mkdir(DSMCfiles)
						writeDebugDetail(DSMC_ModuleName .. ": created dir = " .. tostring(missionfilesdirectory .. "Temp/"))

						-- filter units table
						
						UTIL.filterNamingTables(SAVE.tempEnv.mission) --SAVE.tempEnv.dictionary

						-- inject version
						local filtered = "'" .. string.sub(loadedMizFileName,1,4) .. "'"
						writeDebugDetail(DSMC_ModuleName .. ": filtered = " .. tostring(filtered))
						writeDebugDetail(DSMC_ModuleName .. ": DSMC_mizName = " .. tostring(loadedMizFileName))
						UTIL.inJectCode("DSMC_code", "DSMC_code = " .. tostring(filtered) )
						UTIL.inJectCode("DSMC_mizName", "DSMC_mizName = " .. '"' .. tostring(loadedMizFileName) .. '"' )
						UTIL.inJectCode("DSMC_MainVersion", "DSMC_MainVersion = " .. tostring(DSMC_MainVersion))
						UTIL.inJectCode("DSMC_SubVersion", "DSMC_SubVersion = " .. tostring(DSMC_SubVersion))
						UTIL.inJectCode("DSMC_Build", "DSMC_Build = " .. tostring(DSMC_Build))
						UTIL.inJectCode("DSMC_Date", "DSMC_Date = " .. tostring(DSMC_Date))

						-- inject variables
						UTIL.inJectCode("DSMC_F10save", "DSMC_DisableF10save = " .. tostring(RF10_var)) -- DSMC_disableF10  menu option
						UTIL.inJectCode("DSMC_ServerMode", "DSMC_ServerMode = " .. tostring(DCS_Multy)) -- DSMC_dediserv
						UTIL.inJectCode("DCSmulty", "DSMC_multy = " .. tostring(DCS.isMultiplayer()))
						UTIL.inJectCode("DCSserver", "DSMC_server = " .. tostring(DCS.isServer()))
						UTIL.inJectCode("debugProcessDetail", "DSMC_debugProcessDetail = " .. tostring(debugProcessDetail))
						UTIL.inJectCode("autosavefrequency", "DSMC_autosavefrequency = " .. tostring(autosavefrequency))
						UTIL.inJectCode("baseGcounter", "DSMC_baseGcounter = " .. tostring(baseGcounter))
						UTIL.inJectCode("baseUcounter", "DSMC_baseUcounter = " .. tostring(baseUcounter))
						UTIL.inJectCode("EMBD_var", "DSMC_ExclusionTag = " .. '"' .. tostring(EMBD_var) .. '"')

						-- inject tables
						if UTIL.ctryList then
							writeDebugBase(DSMC_ModuleName .. ": injecting ctryList")
							UTIL.inJectTable("ctryList", UTIL.ctryList)
						end

						--## EXPORT IN SSE ENVIRONMENT THE SAVE MODULE
						if STOP_var then
							UTIL.inJectCode("autoexitvar", "DSMC_AutosaveExit_timer = " .. tostring(STOP_var*3600))
						elseif STOP_var_time then
							
							local date_table = os.date("*t")
							local hour, minute, second = date_table.hour, date_table.min, date_table.sec
							local hour_s = hour*3600
							local min_s = minute*60
							local curSec = second+min_s+hour_s
							local stopSec = STOP_var_time*3600
							writeDebugDetail(DSMC_ModuleName .. ": curSec = " .. tostring(curSec))
							writeDebugDetail(DSMC_ModuleName .. ": stopSec = " .. tostring(stopSec))

							local deltaSeconds = nil
							if stopSec > curSec then
								writeDebugDetail(DSMC_ModuleName .. ": curSec higher than stopSec")
								deltaSeconds = (stopSec) - curSec 
							else
								writeDebugDetail(DSMC_ModuleName .. ": curSec lower than stopSec")
								deltaSeconds = (24*3600) - curSec + (stopSec)
							end

							writeDebugDetail(DSMC_ModuleName .. ": deltaSeconds = " .. tostring(deltaSeconds))
							if deltaSeconds then								
								UTIL.inJectCode("autoexitvar", "DSMC_AutosaveExit_timer = " .. tostring(deltaSeconds))
							end
						end

						-- from old wrhs module
						UTIL.inJectCode("WRHS_active", "WRHS_module_active = true")
						UTIL.inJectTable("dbWarehouse", SAVE.tempEnv.warehouses)
						UTIL.inJectTable("dbPlanesPayload", db_planes)

						-- code from WRHS module
						local wsTypesTbl = {}
						local found = false
						for wCat, wTbl in pairs(SAVE.tempEnv.warehouses) do
							if found == false then
								--writeDebugDetail(DSMC_ModuleName .. ": found not found yet")
								for wSec, wData in pairs(wTbl) do
									if wData.unlimitedMunitions == false and wData.unlimitedAircrafts == false then
										
										-- acf
										for acCategory, acNames in pairs(wData.aircrafts) do
											for acName, acData in pairs(acNames) do
												
												local data = acData.wsType
												for attID, attData in pairs(data) do
													if attID > 4 then
														data[attID] = nil
													end
												end
	
												wsTypesTbl[#wsTypesTbl+1] = data
											end
										end
	
	
										-- acf
										for xId, xData in pairs(wData.weapons) do
	
											local data = xData.wsType
											for attID, attData in pairs(data) do
												if attID > 4 then
													data[attID] = nil
												end
											end
	
											wsTypesTbl[#wsTypesTbl+1] = data
										end
	
										found = true
										--writeDebugDetail(DSMC_ModuleName .. ": collect done")
	
									end
								end
								
							end
						end
						UTIL.inJectTable("wsTypesTbl", wsTypesTbl)

						-- code from SPWN module
						if SPWN_var then
							writeDebugDetail(DSMC_ModuleName .. ": configuring inside mission trackspawnedinfantry = " .. tostring(trackspawnedinfantry))
							UTIL.inJectCode("DSMC_trackspawnedinfantry", "DSMC_trackspawnedinfantry = true")
						else
							writeDebugBase(DSMC_ModuleName .. ": SPWN not required")	
						end
						
						-- CTLD Supports
						if CTLD1_var == true then
							UTIL.inJectCode("CTLD1_var_code", "DSMC_ctld_var1 = true")
						end
						if CTLD2_var == true then
							UTIL.inJectCode("CTLD2_var_code", "DSMC_ctld_var2 = true")
						end

						--[[
						local e = io.open(DSMCdir .. "EMBD_inj.lua", "r")
						local Embeddedcode = nil
						if e then
							Embeddedcode = tostring(e:read("*all"))
							e:close()
						else
							writeDebugBase(DSMC_ModuleName .. ": EMBD_inj.lua not found")
						end			
						UTIL.inJectCode("Embeddedcode", Embeddedcode)
						writeDebugDetail(DSMC_ModuleName .. ": EMBD injected")
						--]]--

						local tblThreats = UTIL.getUnitData()
						if tblThreats then
							UTIL.inJectTable("EMBD.tblThreatsRange", tblThreats)
							writeDebugDetail(DSMC_ModuleName .. ": tblThreats injected in EMBD")
						else
							writeDebugDetail(DSMC_ModuleName .. ": can't inject tblThreats in EMBD")
						end

						-- AIEN script integration: loaded after EMBD.tblThreatsRange, so AIEN can use DSMC threat ranges
						if AIEN_var == true then
							local a = io.open(DSMCdir .. "AIEN.lua", "r")
							if a then
								local AIENcode = tostring(a:read("*all"))
								a:close()
								UTIL.inJectCode("AIENcode", AIENcode)
								-- the sub-options only count when the master option (AIEN_var) is on, which is the case here
								local AIENcfg = "AIEN.config.reactions = " .. tostring(AIEN_reac_var) ..
												"; AIEN.config.suppression = " .. tostring(AIEN_supr_var) ..
												"; AIEN.config.dismount = " .. tostring(AIEN_dism_var) ..
												"; AIEN.config.airsupport = " .. tostring(AIEN_AS_var) ..
												"; AIEN.config.firemissions = " .. tostring(AIEN_arty_var)
								UTIL.inJectCode("AIENconfig", "if AIEN and AIEN.config and AIEN.performPhaseCycle then " .. AIENcfg .. "; timer.scheduleFunction(AIEN.performPhaseCycle, {}, timer.getTime() + 3); env.info(\"AIEN: initialized by DSMC\") end")
								writeDebugDetail(DSMC_ModuleName .. ": AIEN injected, config: " .. AIENcfg)
							else
								writeDebugBase(DSMC_ModuleName .. ": AIEN.lua not found")
							end
						else
							writeDebugDetail(DSMC_ModuleName .. ": AIEN not required")
						end

						writeDebugDetail(DSMC_ModuleName .. ": loaded all variables")
						
						UTIL.copyFile(loadedMissionPath, DSMCfiles .. "tempFile.miz")		
						writeDebugDetail(DSMC_ModuleName .. ": base file copied")

						writeDebugBase(DSMC_ModuleName .. ": Initial loop done, loading testfunctions if there")
						writeDebugBase(DSMC_ModuleName .. ": Initial loop done, mission is started now!")
					else
						writeDebugDetail(DSMC_ModuleName .. ": setMaxId failed to get base counters! HALT ALL")
						return false
					end					

				else
					writeDebugBase(DSMC_ModuleName .. ": SAVE.getMizFiles failed. Stop process")
				end	
			else
				writeDebugBase(DSMC_ModuleName .. ": Filename is not -DSMC(something)- format. Stop process")			
			end
		else
			writeDebugBase(DSMC_ModuleName .. ": Failed to retrieve mission name information. Stop process")
		end

	else
		writeDebugBase(DSMC_ModuleName .. ": ERROR: SAVE or UTIL module not available")
	end
end

local function loadtables()
	writeDebugBase(DSMC_ModuleName .. ": loadtables started")
	for entry in lfs.dir(DSMCfiles) do
		if entry ~= "." and entry ~= ".." then
			local attr = lfs.attributes(DSMCfiles .. entry)
			if attr.mode == "file" then
				writeDebugDetail(DSMC_ModuleName .. ": loadtables : checking file = " .. tostring(entry))
				if string.find(entry, ".lua") and string.sub(entry, 1, 3) == "tbl" then
					local path = DSMCfiles .. entry
					local tbl_fcn, tbl_err = dofile(path)
					if tbl_err then
						writeDebugDetail(DSMC_ModuleName .. ": loadtables : tbl_fcn = " .. tostring(tbl_fcn))
						writeDebugDetail(DSMC_ModuleName .. ": loadtables : tbl_err = " .. tostring(tbl_err))
					else
						writeDebugDetail(DSMC_ModuleName .. ": loadtables : imported table = " .. tostring(entry))
						os.remove(path)
					end
					
				end
			end
		end
	end

	-- debug utility
	if debugProcessDetail == true then
		writeDebugDetail(DSMC_ModuleName .. ": dumping tables..")
		UTIL.dumpTable("tblDeadUnits.lua", tblDeadUnits, "int")
		UTIL.dumpTable("tblDeadScenObj.lua", tblDeadScenObj, "int")
		UTIL.dumpTable("tblUnitsUpdate.lua", tblUnitsUpdate, "int")
		UTIL.dumpTable("tblAirbases.lua", tblAirbases, "int")
		UTIL.dumpTable("tblSpawned.lua", tblSpawned, "int")
		UTIL.dumpTable("tblConquer.lua", tblConquer, "int")
		UTIL.dumpTable("tblCoaChanges.lua", tblCoaChanges, "int")		
		UTIL.dumpTable("tblWarehouseChangeCoa.lua", tblWarehouseChangeCoa, "int")
		UTIL.dumpTable("tblWarehousesContent.lua", tblWarehousesContent, "int")
	end
end

local function makefirstmission(missionPath)
	if missionPath then -- only server mode
		local future_file_path = missionPath
		if future_file_path then -- a mission file was found
			writeDebugDetail(DSMC_ModuleName .. ": makefirstmission future_file_path = " .. tostring(future_file_path))
			--UTIL.copyFile(SAVE.NewMizPath, future_file_path)			
			local serSettingPath = configfilesdirectory .. "serverSettings.lua"
			if UTIL.fileExist(serSettingPath) then
				local serSettingString = nil
				if serSettingPath then
					local f = io.open(serSettingPath, 'r')
					if f then
						serSettingString = f:read('*all')
						f:close()
					end
				end		
				
				local serEnv = {}
				if serSettingString then
					writeDebugDetail(DSMC_ModuleName .. ": makefirstmission serSettingString table exist")
					local sResFun, sErrStr 	= loadstring(serSettingString);
					
					if sResFun then
						writeDebugDetail(DSMC_ModuleName .. ": makefirstmission sResFun table exist")
						setfenv(sResFun, serEnv)
						sResFun()								
						if serEnv.cfg then
							writeDebugDetail(DSMC_ModuleName .. ": makefirstmission serEnv is readable")
							local mizList = serEnv.cfg["missionList"]
							if #mizList < 2 then
								writeDebugDetail(DSMC_ModuleName .. ": makefirstmission mizList is one mission only, replacing")
								serEnv.cfg["missionList"][1] = future_file_path
								serEnv.cfg["current"] = 1
								writeDebugDetail(DSMC_ModuleName .. ": makefirstmission serSetting modified")
							else
								writeDebugBase(DSMC_ModuleName .. ": WARNING: mission list is made by more than 1 mission: DSMC will remove all the other entries")
								for mId, mData in pairs(serEnv.cfg["missionList"]) do
									if mId > 1 then
										serEnv.cfg["missionList"][mId] = nil
									end
								end
								serEnv.cfg["missionList"][1] = future_file_path
								serEnv.cfg["current"] = 1
								writeDebugDetail(DSMC_ModuleName .. ": makefirstmission serSetting modified")
							end
						end
					end
				end
				local outFile = io.open(serSettingPath, "w");
				local newSrvConfigStr = UTIL.Integratedserialize('cfg', serEnv.cfg); -- check for 2204
				outFile:write(newSrvConfigStr);
				io.close(outFile);
			else
				writeDebugDetail(DSMC_ModuleName .. ": makefirstmission can't find serversettings")
			end			
		end
		local stringOK = "trigger.action.outText('setup done!', 5)"
		if DSMC_isRecovering == false then
			UTIL.inJectCode("makefirstmission", stringOK)
		end
		DSMC_isRecovering = false
	else	
		writeDebugBase(DSMC_ModuleName .. ": makefirstmission stopped, no multy or no server")
	end

end

local function batchSaveProcess()	
	writeDebugDetail(DSMC_ModuleName .. ": batchSaveProcess started")
	if SAVE and UTIL then
		writeDebugDetail(DSMC_ModuleName .. ": batchSaveProcess SAVE and UTIL are there")
		SAVE.NewMizPath = nil
		
		-- load tables
		loadtables()
		
		-- save updated mission file
		if tblAirbases and tblDeadUnits and tblDeadScenObj and tblUnitsUpdate and tblWarehousesContent and tblSpawned and tblConquer then
			writeDebugBase(DSMC_ModuleName .. ": batchSaveProcess loading SAVE.buildNewMizFile..")
			local saveComplete = SAVE.buildNewMizFile(loadedMissionPath, loadedMizFileName)
			writeDebugBase(DSMC_ModuleName .. ": batchSaveProcess SAVE.buildNewMizFile done, valid save: " .. tostring(saveComplete))
		else
			writeDebugBase(DSMC_ModuleName .. ": batchSaveProcess SAVE.buildNewMizFile failed, missing one or more table files")
			return
		end

		-- update serverSettings.lua
		if UMLS_var then
			if SAVE.NewMizPath then
				makefirstmission(SAVE.NewMizPath)
			else
				writeDebugDetail(DSMC_ModuleName .. ": onPlayerDisconnect SAVE.NewMizPath not found!")
			end
		end
		
		-- clean old shared data
		tblAirbases = nil
		tblDeadUnits = nil 
		tblDeadScenObj = nil 
		tblUnitsUpdate = nil 
		tblSpawned = nil 
		tblConquer = nil
		tblWarehousesContent = nil

	end
end

local function saveOnDisconnect()
	local multy = DCS.isMultiplayer()
	local isServer 	= DCS.isServer()
	if multy == true and isServer == true then
		writeDebugDetail(DSMC_ModuleName .. ": onPlayerDisconnect checking for autosave")
		local num_clients = nil
		local player_tbl = net.get_player_list()
		if player_tbl then
			num_clients = tonumber(#player_tbl) - 1
			writeDebugDetail(DSMC_ModuleName .. ": there are " .. tostring(num_clients) .. " clients connected")
			if num_clients == 0 then
				UTIL.inJectCode("DSCMsave", "if EMBD then EMBD.executeSAVE('recall') end")
				writeDebugDetail(DSMC_ModuleName .. ": autosave scheduled!")
			end			
		end	
	end
end

local function loadRestart()
	writeDebugBase(DSMC_ModuleName .. ": checking new file name...")
	local n = SAVE.getNewMissionName(loadedMizFileName)
	local p = missionfilesdirectory .. n
	writeDebugBase(DSMC_ModuleName .. ": new file name: " .. tostring(p) )
	if UTIL.fileExist(p) then
		writeDebugBase(DSMC_ModuleName .. ": file exist, restart")
		net.load_mission(p)
	else
		writeDebugBase(DSMC_ModuleName .. ": file does not exist, halting restart")
	end
end

--## CALLBACKS
DSMC_metarWeatherAtStart = false
if DSMC_metarWeatherAtStart == true then
	wh_update = false -- when true, DSMC will updating the loadedMissionPath variable. everthing work inside the pushRealTimeWeather function
	function DSMC.onMissionLoadEnd()
		writeDebugDetail(DSMC_ModuleName .. ": onMissionLoadEnd, called")		
		if wh_update == false then
			WTHR.pushRealTimeWeather(loadedMissionPath) --- , DCS.getMissionName()
		else
			wh_update = false
			writeDebugDetail(DSMC_ModuleName .. ": onMissionLoadEnd, wh_update: " .. tostring(wh_update))			
		end
	end
end

function DSMC.onMissionLoadBegin()
	writeDebugBase(DSMC_ModuleName .. ": onMissionLoadBegin, called")		
	local lpath = DCS.getMissionFilename()
	if lpath and string.find(lpath, StartFilterCode) then
		loadedMissionPath = lpath
		if string.find(lpath, StartFilterCode) then
			loadedMissionPath = lpath
			writeDebugBase(DSMC_ModuleName .. ": onMissionLoadBegin, loadedMissionPath: " .. tostring(loadedMissionPath))	
			if string.sub(DCS.getMissionName(),1,4) == "temp" then
				loadedMizFileName = extractMissionNameDSMC(loadedMissionPath)
				writeDebugBase(DSMC_ModuleName .. ": onMissionLoadBegin, loadedMizFileName: " .. tostring(loadedMizFileName))	
			else
				loadedMizFileName = DCS.getMissionName()
				writeDebugBase(DSMC_ModuleName .. ": onMissionLoadBegin, loadedMizFileName: " .. tostring(loadedMizFileName))	
			end
		end		
	end
	writeDebugBase(DSMC_ModuleName .. ": onMissionLoadBegin, done")	
end

function DSMC.onSimulationStart()
	if string.find(DCS.getMissionFilename(), StartFilterCode) then
		startDSMCprocess()
	end
end

function DSMC.onTriggerMessage(message)	
	local isServer 	= DCS.isServer()
	--writeDebugDetail(DSMC_ModuleName .. ": onTriggerMessage: isServer = " .. tostring(isServer))
	if isServer == true then
		if string.find(DCS.getMissionFilename(), StartFilterCode) then
			if string.sub(message, 1, 3) == "tbl" then	-- this will import & save any table that starts with "tbl"					
				local tableName = string.sub(message, 1, string.find(message, "=")-2)
				writeDebugDetail(DSMC_ModuleName .. ": tableName = " .. tostring(tableName))
				local str, str_err = loadstring(tostring(message))
				if not str_err then -- check errors  -- == true 
					str()
					
					if tableName == "tblAirbases" then
						UTIL.saveTable(tableName, tblAirbases, DSMCfiles)
						writeDebugDetail(DSMC_ModuleName .. ": recognized & saved " .. tostring(tableName))
					elseif tableName == "tblDeadUnits" then
						UTIL.saveTable(tableName, tblDeadUnits, DSMCfiles)
						writeDebugDetail(DSMC_ModuleName .. ": recognized & saved " .. tostring(tableName))						
					elseif tableName == "tblDeadScenObj" then
						UTIL.saveTable(tableName, tblDeadScenObj, DSMCfiles)
						writeDebugDetail(DSMC_ModuleName .. ": recognized & saved " .. tostring(tableName))						
					elseif tableName == "tblUnitsUpdate" then
						UTIL.saveTable(tableName, tblUnitsUpdate, DSMCfiles)
						writeDebugDetail(DSMC_ModuleName .. ": recognized & saved " .. tostring(tableName))	
					elseif tableName == "tblWarehousesContent" then
						UTIL.saveTable(tableName, tblWarehousesContent, DSMCfiles)
						writeDebugDetail(DSMC_ModuleName .. ": recognized & saved " .. tostring(tableName))							
					elseif tableName == "tblSpawned" then
						UTIL.saveTable(tableName, tblSpawned, DSMCfiles)
						writeDebugDetail(DSMC_ModuleName .. ": recognized & saved " .. tostring(tableName))						
					elseif tableName == "tblConquer" then
						UTIL.saveTable(tableName, tblConquer, DSMCfiles)
						writeDebugDetail(DSMC_ModuleName .. ": recognized & saved " .. tostring(tableName))
					elseif tableName == "tblCoaChanges" then
						UTIL.saveTable(tableName, tblCoaChanges, DSMCfiles)
						writeDebugDetail(DSMC_ModuleName .. ": recognized & saved " .. tostring(tableName))		
					elseif tableName == "tblFlags" then
						UTIL.saveTable(tableName, tblFlags, DSMCfiles)
						writeDebugDetail(DSMC_ModuleName .. ": recognized & saved " .. tostring(tableName))		
					end			
					writeDebugDetail(DSMC_ModuleName .. ": table loaded")			
				else
					writeDebugBase(DSMC_ModuleName .. ": error loading table")
					writeDebugBase(DSMC_ModuleName .. ": table:\n" .. tostring(message) .. "\nError: " .. tostring(str))	
				end		

			elseif message == "DSMC save..." then			
				--command save actions
				batchSaveProcess()

			elseif message == "DSMC is trying to restart the server! land or disconnect as soon as you can: DSMC will try again in 10 minutes" then			
				--command server closeup
				writeDebugDetail(DSMC_ModuleName .. ": checking restart, STOP_var_safe = " .. tostring(STOP_var_safe))

				if STOP_var_safe == true then

					local num_clients = false
					local player_tbl = net.get_player_list()
					if player_tbl then
						num_clients = tonumber(#player_tbl) - 1
						writeDebugDetail(DSMC_ModuleName .. ": there are " .. tostring(num_clients) .. " clients connected")
						if num_clients < 1 then

							writeDebugDetail(DSMC_ModuleName .. ": performing save process batchSaveProcess..")
							batchSaveProcess()
							writeDebugDetail(DSMC_ModuleName .. ": batchSaveProcess done..")

							if RSTS_var == true and DCS.isMultiplayer() == true then
								DCSshouldCloseNow = true
								writeDebugBase(DSMC_ModuleName .. ": RSTS_var is true, activating autorestart")
								loadRestart()
							else
								writeDebugBase(DSMC_ModuleName .. ": Closing DCS!")
								DCS.stopMission()
								DCSshouldCloseNow = true
							end

							--writeDebugBase(DSMC_ModuleName .. ": Closing DCS!")
							--DCS.stopMission()
							--DCSshouldCloseNow = true
						else
							writeDebugBase(DSMC_ModuleName .. ": there are " .. tostring(num_clients) .. " clients connected, can't close DCS: delayed 10 mins")	
						end			
					end	
				else
					writeDebugBase(DSMC_ModuleName .. ": Closing DCS without checking clients!")

					writeDebugDetail(DSMC_ModuleName .. ": performing save process batchSaveProcess..")
					batchSaveProcess()
					writeDebugDetail(DSMC_ModuleName .. ": batchSaveProcess done..")

					if RSTS_var == true and DCS.isMultiplayer() == true then
						DCSshouldCloseNow = true
						writeDebugBase(DSMC_ModuleName .. ": RSTS_var is true, activating autorestart")
						loadRestart()
					else
						writeDebugBase(DSMC_ModuleName .. ": Closing DCS!")
						DCS.stopMission()
						DCSshouldCloseNow = true
					end

				end

			elseif message == "DSMC debug exit" then
				DCSshouldCloseNow = true
				DSMC.onSimulationStop()
			end
		end
	end

end

function DSMC.onPlayerConnect()
	if alreadyStarted == true then
		if string.find(DCS.getMissionFilename(), StartFilterCode) then
			writeDebugDetail(DSMC_ModuleName .. ": client starting, DSMC_resetSceneryDestruction is resetting")
			UTIL.inJectCode("DSMC_resetSceneryDestruction", "EMBD.sceneryDestroyRefreshRemote()")
		end
	else
		writeDebugDetail(DSMC_ModuleName .. ": client connecting before simulation start, DSMC_resetSceneryDestruction is skipped")
	end
end

function DSMC.onPlayerStart()
	if alreadyStarted == true then
		if string.find(DCS.getMissionFilename(), StartFilterCode) then
			writeDebugDetail(DSMC_ModuleName .. ": client starting, DSMC_resetSceneryDestruction is resetting")
			UTIL.inJectCode("DSMC_resetSceneryDestruction", "EMBD.sceneryDestroyRefreshRemote()")
		end
	else
		writeDebugDetail(DSMC_ModuleName .. ": client connecting before simulation start, DSMC_resetSceneryDestruction is skipped")
	end
end

function DSMC.onPlayerDisconnect()
	saveOnDisconnect()
end

function DSMC.onSimulationStop()
	alreadyStarted = false

	if string.find(DCS.getMissionFilename(), StartFilterCode) then

		writeDebugBase(DSMC_ModuleName .. ": starting DSMC.onSimulationStop() call..")
		if ATRL_var then
			writeDebugBase(DSMC_ModuleName .. ": ATRL_var true")
			batchSaveProcess()
			writeDebugBase(DSMC_ModuleName .. ": DSMC.onSimulationStop() autosave file built process done - check if ok!")
		end

		cleanTemp()

		DCS_Multy = nil
		DCS_Server = nil
		
		if DCSshouldCloseNow == true then
			writeDebugBase(DSMC_ModuleName .. ": DSMC.onSimulationStop() is calling the exitProcess, DCS is closing")
			DCS.exitProcess()
		end
	end

end

loadDSMCHooks()
writeDebugDetail(DSMC_ModuleName .. ": HOOKs code loaded")

DCS.setUserCallbacks(DSMC)
writeDebugDetail(DSMC_ModuleName .. ": callbacks loaded")

recoverAutosave()

writeDebugBase(DSMC_ModuleName .. ": Loaded " .. DSMC_MainVersion .. "." .. DSMC_SubVersion .. "." .. DSMC_SubSubVersion .. "." .. DSMC_Build .. ", released " .. DSMC_Date)
--~=