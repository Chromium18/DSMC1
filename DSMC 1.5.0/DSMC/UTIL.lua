-- Dynamic Sequential Mission Campaign -- UTIL module

local ModuleName  	= "UTIL"
local MainVersion 	= HOOK.DSMC_MainVersion
local SubVersion 	= HOOK.DSMC_SubVersion
local Build 		= HOOK.DSMC_Build
local Date			= HOOK.DSMC_Date

-- ## LIBS
module('UTIL', package.seeall)
local base			= _G	
local require 		= _G.require		
local io 			= require('io')
local lfs 			= require('lfs')
local os 			= require('os')
local ME_DB   		= require('me_db_api')
local ConfigHelper 	= require('ConfigHelper')
local loadLiveries	= require('loadLiveries')

-- ## DEBUG

if not ME_DB then
	HOOK.writeDebugBase(ModuleName .. ": MD_DB not available")
end


HOOK.writeDebugBase(ModuleName .. ": local required loaded")
if not loadLiveries then
	HOOK.writeDebugBase(ModuleName .. ": loadLiveries missing")
end

-- ## LOCAL VARIABLES
UTILloaded						= false
tblFARP 						= {}
local FEBAmaxDist				= 50000

local tblMonths = {
	[1] = "JAN",
	[2] = "FEB",
	[3] = "MAR",
	[4] = "APR",
	[5] = "MAY",
	[6] = "JUN",
	[7] = "JUL",
	[8] = "AUG",
	[9] = "SEP",
	[10] = "OCT",	
	[11] = "NOV",
	[12] = "DEC",
}

local tbltimeZone = {
	["Syria"] = "C",
	["SinaiMap"] = "C",
	["Caucasus"] = "D",
	["PersianGulf"] = "D",
	["Nevada"] = "T",
	["TheChannel"] = "Z",
	["MarianaIslands"] = "K",
	["Falklands"] = "P",
}

--[[--
local tblWhWpnMultiplier = {
	[wsType_AA_Missile] = 20, -- wsType_AA_Missile = 7
	[wsType_AS_Missile] = 30, -- wsType_AS_Missile = 8
	[wsType_Snars] = 100, -- wsType_Snars    = 31
	[wsType_Bomb_A] = 50, -- wsType_Bomb_A       = 9
	[wsType_Bomb_Guided] = 10, -- wsType_Bomb_Guided  = 36
	[wsType_Bomb_BetAB] = 6, -- wsType_Bomb_BetAB   = 37
	[wsType_Bomb_Cluster] = 10, -- wsType_Bomb_Cluster = 38
	[wsType_Bomb_Antisubmarine] = 10, -- wsType_Bomb_Antisubmarine = 39
	[wsType_Bomb_ODAB] = 10, -- wsType_Bomb_ODAB    = 40
	[wsType_Bomb_Fire] = 6, -- wsType_Bomb_Fire    = 41
	[wsType_Bomb_Nuclear] = 1, -- wsType_Bomb_Nuclear = 42
	[wsType_Bomb_Lighter] = 6, -- wsType_Bomb_Lighter = 49
	[wsType_Container] = 100, -- wsType_Container    = 32
	[wsType_Rocket] = 100, -- wsType_Rocket       = 33
}
--]]--

local tblWhWpnMultiplier = {
	["rocket"] = 100,
	["missile"] = 20,
	["other"] = 20,
	["bomb"] = 20,
	["tech"] = 1,
	["fuelTanks"] = 5,
}
local fuelMultiplier = 5

local mission_payloadPref = {
    ["Anti-ship Strike"] = {"missileAG", "bombGuided"},
    ["AFAC"] = {"rocket", "bombUnguided"},
    ["SEAD"] = {"ARM"},
    ["Ground Attack"] = {"missileAG", "bombGuided", "bombUnguided"},
    ["CAS"] = {"missileAG", "bombGuided", "bombUnguided", "bombCluster", "rocket"}, 
    ["Pinpoint Strike"] = {"bombGuided", "missileAG"},
    ["Reconnaissance"] = {"tech"},
    ["Escort"] = {"missileAA"},
    ["Intercept"] = {"missileAA"},
    ["Refueling"] = {"tech"},
    ["Runway Attack"] = {"bombGuided", "bombCluster"},
    ["Fighter Sweep"] = {"missileAA"},
    ["CAP"] = {"missileAA"},
}

local country_keywords = {
    ["Belgium"] = {"BAF", "Belgian", "Florennes"},
    ["Slovakia"] = {"Slovak"},
    ["Greece"] = {"HAF", "Hellenic", "Greek"},
    ["United Kingdom"] = {"RAF", "Sqn", "Coningsby", "Marham", "uk army", "UK Army"},
    ["Third Reich"] = {"Luftwaffe", "Wehrmacht", "Nazi"},
    ["Hungary"] = {"Hungarian", "HuAF"},
    ["Abkhazia"] = {"Abkhazian"},
    ["The Netherlands"] = {"KLu", "RNLAF", "Volkel"},
    ["Morocco"] = {"Moroccan"},
    ["Bolivia"] = {"Bolivian"},
    ["Switzerland"] = {"Swiss", "SwAF"},
    ["Jordan"] = {"RJAF", "Jordanian"},
    ["Vietnam"] = {"VPAF", "Vietnamese"},
    ["China"] = {"PLAAF", "Chinese", "PLA"},
    ["Yemen"] = {"Yemeni"},
    ["USAF Aggressors"] = {"Aggressor", "USAF Aggressors"},
    ["Kuwait"] = {"Kuwaiti"},
    ["Serbia"] = {"Serbian", "SRB"},
    ["Oman"] = {"RAFO", "Omani"},
	["Israel"] = {"IAF", "IDF", "iaf", "106th SQN", "ah-64_d_isr", "Israeli"},
    ["India"] = {"Indian", "iaf - 1956"},
    ["Egypt"] = {"EAF", "Egyptian"},
    ["North Korea"] = {"KPAF", "North Korean"},
    ["Syria"] = {"SyAAF", "Syrian", "SYR"},
    ["South Ossetia"] = {"South Ossetian"},
    ["Kazakhstan"] = {"Kazakh"},
    ["Germany"] = {"Luftwaffe", "Bundeswehr", "JG"},
    ["Sweden"] = {"SwAF", "Swedish", "SE Air Force"},
    ["Indonesia"] = {"Indonesian"},
    ["Croatia"] = {"Croatian"},
    ["Afghanistan"] = {"Afghan"},
    ["GDR"] = {"East German", "GDR"},
    ["Nigeria"] = {"Nigerian"},
    ["Ecuador"] = {"Ecuadorian"},
    ["Portugal"] = {"Portuguese"},
    ["Yugoslavia"] = {"Yugoslav", "YUG"},
    ["Ghana"] = {"Ghanaian"},
    ["Bulgaria"] = {"Bulgarian"},
    ["Cyprus"] = {"Cypriot", "CYP"},
    ["Bahrain"] = {"Bahraini"},
    ["UN"] = {"UN", "United Nations"},
    ["Tunisia"] = {"Tunisian"},
    ["Lebanon"] = {"Lebanese", "LEB"},
    ["Peru"] = {"Peruvian"},
    ["Cuba"] = {"Cuban"},
	["Iran"] = {"IRIAF"},
    ["Finland"] = {"Finnish", "FiAF"},
    ["Insurgents"] = {"Insurgent", "Militia"},
    ["Honduras"] = {"Honduran"},
    ["France"] = {"Mont-de-Marsan", "Alsace", "Lorraine", "FAFL", "Reims", "Colmar Meyenheim", "Dijon"},
    ["USA"] = {"USAF", "Navy", "Marines", "ANG", "FW", "AFRES", "Guard"},
    ["Saudi Arabia"] = {"RSAF", "Saudi"},
    ["Qatar"] = {"Qatari"},
    ["Russia"] = {"VVS", "Russian", "RUAF", "Lipetsk"},
    ["United Arab Emirates"] = {"UAE", "Emirati", "Al Dhafra"},
    ["Italian Social Republic"] = {"RSI", "Italian Social Republic"},
    ["Belarus"] = {"Belarusian", "Belorussian"},
    ["Argentina"] = {"Argentine", "FAA"},
    ["Italy"] = {"AMI", "Aeronautica", "ItAF", "Grosseto", "Grazzanise", "Italian"},
    ["Chile"] = {"Chilean"},
    ["Turkey"] = {"af f16", "TuAF", "Turkish", "Anatolian", "Ankara"},
    ["Philippines"] = {"Philippine"},
    ["Algeria"] = {"Algerian"},
    ["Pakistan"] = {"PAF", "Pakistani"},
    ["Malaysia"] = {"Malaysian"},
    ["Czech Republic"] = {"CzAF", "Czech"},
    ["Iraq"] = {"IQAF", "Iraqi"},
    ["New Zealand"] = {"RNZAF", "Kiwi"},
    ["South Africa"] = {"SAAF", "South African"},
    ["Denmark"] = {"RDAF", "Danish"},
    ["Spain"] = {"Ejército del Aire", "Spanish"},
    ["Ukraine"] = {"limanskoye", "Ukraine", "ukraine", "Ukrainian", "ukrainian"},
	["Mexico"] = {"Mexican", "FAM"},
    ["Brazil"] = {"FAB", "Brazilian"},
    ["South Korea"] = {"ROKAF", "South Korean"},
    ["Austria"] = {"Austrian"},
    ["Canada"] = {"RCAF", "Canadian"},
    ["Poland"] = {"Polish", "Poznan", "Krzesiny"},
    ["Ethiopia"] = {"Ethiopian"},
    ["Japan"] = {"JASDF", "Japan", "Nyutabaru"},
    ["Thailand"] = {"RTAF", "Thai"},
    ["USSR"] = {"Soviet", "USSR", "Red Star", "Red Army"},
}

-- ## UTILS

function getMilitaryDate(missionFile, delay)
	
	local startTime = missionFile.start_time
	if delay and delay > 0 then
		startTime = missionFile.start_time + delay
	end

	local hour 		= string.format("%02d", math.floor(startTime/3600))
	local minute 	= string.format("%02d", math.floor((startTime-hour*3600)/60))
	--local month 	= string.format("%02d", m)
	local day 		= string.format("%02d", missionFile.date.Day)
	local year		= string.sub(tostring(missionFile.date.Year), -2)

	local zone = "e"
	for zId, zVal in pairs(tbltimeZone) do 
		if zId == missionFile.theatre then
			zone = zVal
		end
	end

	local month = tblMonths[missionFile.date.Month]
	local miltime = day .. hour .. minute .. zone .. month .. year
	--HOOK.writeDebugDetail(ModuleName .. ": getMilitaryDate: " .. tostring(miltime))

	return miltime

end

function copyFile(old, new)
	local i = io.open(old, "r")
	local o = io.open(new, "w")
	if i then
		o:write(i:read("*a"))
		o:close()
		i:close()
	end		
end

function moveFile(old, new)
   copyFile(old, new)
   os.remove(old)
end

function get2Ddistance(point1, point2)

    local xUnit = point1.x
    local yUnit = point1.z
    local xZone = point2.x
    local yZone = point2.z
    local xDiff = xUnit - xZone
    local yDiff = yUnit - yZone

    return math.sqrt(xDiff * xDiff + yDiff * yDiff)
end

local function getDist(point1, point2) -- can be Vec2 or Vec3, or mixed.
	
    local xUnit = point1.x
    local yUnit = nil
    local xZone = point2.x
    local yZone = nil	
	if point1.z then
		yUnit = point1.z
	elseif point1.y then
		yUnit = point1.y
	end
	if point2.z then
		yZone = point2.z
	elseif point2.y then
		yZone = point2.y
	end
    local xDiff = xUnit - xZone
    local yDiff = yUnit - yZone
    return math.sqrt(xDiff * xDiff + yDiff * yDiff)
end

local function getMedPoint(p1, p2) -- must be Vec3.
    return {x = (p1.x + p2.x) / 2, y = (p1.y + p2.y) / 2, z = (p1.z + p2.z) / 2}
end

function fileExist(name)
	local f=io.open(name,"r")
	if f~=nil then 
		io.close(f)
		return true 
	else 
		io.close(f) 
		return false 
	end
end

function IntegratedbasicSerialize(s)
	if s == nil then
		return "\"\""
	else
		if ((type(s) == 'number') or (type(s) == 'boolean') or (type(s) == 'function') or (type(s) == 'table') or (type(s) == 'userdata') ) then
			return tostring(s)
		elseif type(s) == 'string' then
			return string.format('%q', s)
		end
	end
end

function Integratedserialize(name, value, level)
	-----Based on ED's serialize_simple2
	local basicSerialize = function (o)
	  if type(o) == "number" then
		return tostring(o)
	  elseif type(o) == "boolean" then
		return tostring(o)
	  else -- assume it is a string
		return IntegratedbasicSerialize(o)
	  end
	end

	local serialize_to_t = function (name, value, level)
	----Based on ED's serialize_simple2


	  local var_str_tbl = {}
	  if level == nil then level = "" end
	  if level ~= "" then level = level.."  " end

	  table.insert(var_str_tbl, level .. name .. " = ")

	  if type(value) == "number" or type(value) == "string" or type(value) == "boolean" then
		table.insert(var_str_tbl, basicSerialize(value) ..  ",\n")
	  elseif type(value) == "table" then
		  table.insert(var_str_tbl, "\n"..level.."{\n")

		  for k,v in pairs(value) do -- serialize its fields
			local key
			if type(k) == "number" then
			  key = string.format("[%s]", k)
			else
			  key = string.format("[%q]", k)
			end

			table.insert(var_str_tbl, Integratedserialize(key, v, level.."  "))

		  end
		  if level == "" then
			table.insert(var_str_tbl, level.."} -- end of "..name.."\n")

		  else
			table.insert(var_str_tbl, level.."}, -- end of "..name.."\n")

		  end
	  else
		print("Cannot serialize a "..type(value))
	  end
	  return var_str_tbl
	end

	local t_str = serialize_to_t(name, value, level)

	return table.concat(t_str)
end

function IntegratedserializeWithCycles(name, value, saved)
	local basicSerialize = function (o)
		if type(o) == "number" then
			return tostring(o)
		elseif type(o) == "boolean" then
			return tostring(o)
		else -- assume it is a string
			return IntegratedbasicSerialize(o)
		end
	end

	local t_str = {}
	saved = saved or {}       -- initial value
	if ((type(value) == 'string') or (type(value) == 'number') or (type(value) == 'table') or (type(value) == 'boolean')) then
		table.insert(t_str, name .. " = ")
		if type(value) == "number" or type(value) == "string" or type(value) == "boolean" then
			table.insert(t_str, basicSerialize(value) ..  "\n")
		else

			if saved[value] then    -- value already saved?
				table.insert(t_str, saved[value] .. "\n")
			else
				saved[value] = name   -- save name for next time
				table.insert(t_str, "{}\n")
				for k,v in pairs(value) do      -- save its fields
					local fieldname = string.format("%s[%s]", name, basicSerialize(k))
					table.insert(t_str, IntegratedserializeWithCycles(fieldname, v, saved))
				end
			end
		end
		return table.concat(t_str)
	else
		return ""
	end
end

function tableShow(tbl, loc, indent, tableshow_tbls)
	tableshow_tbls = tableshow_tbls or {} --create table of tables
	loc = loc or ""
	indent = indent or ""
	if type(tbl) == 'table' then --function only works for tables!
		tableshow_tbls[tbl] = loc
		
		local tbl_str = {}

		tbl_str[#tbl_str + 1] = indent .. '{\n'
		
		for ind,val in pairs(tbl) do -- serialize its fields
			if type(ind) == "number" then
				tbl_str[#tbl_str + 1] = indent 
				tbl_str[#tbl_str + 1] = loc .. '['
				tbl_str[#tbl_str + 1] = tostring(ind)
				tbl_str[#tbl_str + 1] = '] = '
			else
				tbl_str[#tbl_str + 1] = indent 
				tbl_str[#tbl_str + 1] = loc .. '['
				tbl_str[#tbl_str + 1] = IntegratedbasicSerialize(ind)
				tbl_str[#tbl_str + 1] = '] = '
			end
					
			if ((type(val) == 'number') or (type(val) == 'boolean')) then
				tbl_str[#tbl_str + 1] = tostring(val)
				tbl_str[#tbl_str + 1] = ',\n'		
			elseif type(val) == 'string' then
				tbl_str[#tbl_str + 1] = IntegratedbasicSerialize(val)
				tbl_str[#tbl_str + 1] = ',\n'
			elseif type(val) == 'nil' then -- won't ever happen, right?
				tbl_str[#tbl_str + 1] = 'nil,\n'
			elseif type(val) == 'table' then
				if tableshow_tbls[val] then
					tbl_str[#tbl_str + 1] = tostring(val) .. ' already defined: ' .. tableshow_tbls[val] .. ',\n'
				else
					tableshow_tbls[val] = loc ..  '[' .. IntegratedbasicSerialize(ind) .. ']'
					tbl_str[#tbl_str + 1] = tostring(val) .. ' '
					tbl_str[#tbl_str + 1] = tableShow(val,  loc .. '[' .. IntegratedbasicSerialize(ind).. ']', indent .. '    ', tableshow_tbls)
					tbl_str[#tbl_str + 1] = ',\n'  
				end
			elseif type(val) == 'function' then
				if debug and debug.getinfo then
					local fcnname = tostring(val)
					local info = debug.getinfo(val, "S")
					if info.what == "C" then
						tbl_str[#tbl_str + 1] = string.format('%q', fcnname .. ', C function') .. ',\n'
					else 
						if (string.sub(info.source, 1, 2) == [[./]]) then
							tbl_str[#tbl_str + 1] = string.format('%q', fcnname .. ', defined in (' .. info.linedefined .. '-' .. info.lastlinedefined .. ')' .. info.source) ..',\n'
						else
							tbl_str[#tbl_str + 1] = string.format('%q', fcnname .. ', defined in (' .. info.linedefined .. '-' .. info.lastlinedefined .. ')') ..',\n'
						end
					end
					
				else
					tbl_str[#tbl_str + 1] = 'a function,\n'	
				end
			else
				tbl_str[#tbl_str + 1] = 'unable to serialize value type ' .. IntegratedbasicSerialize(type(val)) .. ' at index ' .. tostring(ind)
			end
		end
		
		tbl_str[#tbl_str + 1] = indent .. '}'
		return table.concat(tbl_str)
	end
end

function dumpTable(fname, tabledata, varInt)
	if lfs and io then
		local fdir = lfs.writedir() .. [[DSMC\Debug\]] .. fname
		local f = io.open(fdir, 'w')
		local str = nil
		if varInt then
			if varInt == "basic" then
				str = IntegratedbasicSerialize(fname, tabledata)
			elseif varInt == "cycles" then
				str = IntegratedserializeWithCycles(fname, tabledata)
			elseif varInt == "int" then
				str = Integratedserialize(fname, tabledata)
			else
				str = IntegratedserializeWithCycles(fname, tabledata)
			end
		else
			str = IntegratedserializeWithCycles(fname, tabledata)
		end

		f:write(str)
		f:close()

	end
end

function saveTable(fname, tabledata, savedir, varInt)
	local filespath = savedir
	if io then
		local fdir = filespath .. fname .. ".lua"
		local f = io.open(fdir, 'w')
		local str = nil
		if varInt then
			if varInt == "basic" then
				str = IntegratedbasicSerialize(fname, tabledata)
			elseif varInt == "cycles" then
				str = IntegratedserializeWithCycles(fname, tabledata)
			elseif varInt == "int" then
				str = Integratedserialize(fname, tabledata)
			else
				str = IntegratedserializeWithCycles(fname, tabledata)
			end
		else
			str = IntegratedserializeWithCycles(fname, tabledata)
		end
		
		f:write(str)
		f:close()
	end
end

function saveFile(fname, textString, savedir)
	local filespath = savedir or lfs.writedir() .. [[DSMC\Debug\]]
	if io then
		local fdir = filespath .. fname
		local f = io.open(fdir, 'w')
		local str = textString

		f:write(str)
		f:close()
	end
end

function inJectTable(Table_name, Table_code)	
	local tbl_serial = IntegratedserializeWithCycles(Table_name, Table_code)	
	local str, strErr = net.dostring_in("mission", "a_do_script(" .. "[===[" .. tbl_serial .. "]===]" .. ")")
	--local str, strErr = a_do_script( "[===[" .. tbl_serial .. "]===]")
	
	if not strErr then
		HOOK.writeDebugDetail(ModuleName .. ": inject not worked: " .. tostring(strErr) .. ", str= " .. tostring("a_do_script(" .. "[===[" .. tbl_serial .. "]===]" .. ")") )
	else
		HOOK.writeDebugDetail(ModuleName .. ": inject worked: " .. tostring(strErr) .. ", " .. tostring(Table_name) .. " loaded in mission env" )
	end
end

function inJectCode(Code_name, CodeString)		
	local str, strErr = net.dostring_in("mission", "a_do_script(" .. "[===[" .. CodeString .. "]===]" .. ")")	
	--local str, strErr = a_do_script( "[===[" .. CodeString .. "]===]" )
	if not strErr then
		HOOK.writeDebugDetail(ModuleName .. ": inject worked: " .. tostring(strErr) .. ", str: " .. tostring(str))
	else
		HOOK.writeDebugDetail(ModuleName .. ": inject worked: " .. tostring(strErr) .. ", " .. tostring(Code_name) .. " loaded in mission env" )
	end
	return str
end

function IncludeTriggeredScript(missionEnv, code, trigComment)
	HOOK.writeDebugDetail(ModuleName .. ": IncludeTriggeredSCript, starting... ")

	local currentTrigNum = nil
	
	local serializedCode = Integratedserialize(trigComment, code)

	for tgId, tgData in pairs (missionEnv.trigrules) do
		if tgData.comment == "DSMC_adding_files" then
			currentTrigNum = tgId
			HOOK.writeDebugDetail(ModuleName .. ": additional resource trigger already existant. id: " .. tostring(currentTrigNum))
		end
	end

	if not currentTrigNum then 
		currentTrigNum	= table.getn(missionEnv.trig.flag) + 1 
	end

	missionEnv.trigrules[currentTrigNum] = {
		["rules"] = {},
		["eventlist"] = "",
		["comment"] = trigComment,
		["actions"] = {
			[1] = 
			{
				["text"] = serializedCode,
				["predicate"] = "a_do_script",
			}, -- end of [1]
		}, -- end of ["actions"]			
		["predicate"] = "triggerOnce",
	}

	--local actionStr = '"a_do_script(\"' .. serializedCode .. '\"); mission.trig.func[' .. currentTrigNum .. ']=nil;'

	-- trigrules + actions + conditions + funcStartup
	missionEnv.trig.flag[currentTrigNum] = true
	missionEnv.trig.func[currentTrigNum] = "if mission.trig.conditions[" .. currentTrigNum .. "]() then mission.trig.actions[" .. currentTrigNum .. "]() end"
	missionEnv.trig.conditions[currentTrigNum] = "return(true)"
	-- %q quotes the code as a valid Lua string literal (quotes, backslashes and newlines escaped)
	missionEnv.trig.actions[currentTrigNum] = 'a_do_script(' .. string.format("%q", serializedCode) .. '); mission.trig.func[' .. currentTrigNum .. ']=nil;'

	HOOK.writeDebugDetail(ModuleName .. ": IncludeTriggeredScript, done... ")
	
	--return missionEnv

end

function filterNamingTables(mission)	 -- DICTPROBLEM: dictionary

	HOOK.writeDebugDetail(ModuleName .. ": tblFOBnames starting items: " .. tostring(#tblFOBnames))
	
	--DICTPROBLEM (added with new structure)
	for coalitionID,coalition in pairs(mission["coalition"]) do
		for countryID,country in pairs(coalition["country"]) do
			for attrID,attr in pairs(country) do
				if (type(attr)=="table") then
					if attrID == "static" then
						for groupID,group in pairs(attr["group"]) do
							for unitID, unit in pairs(group["units"]) do	
								for aId, aData in pairs(tblFOBnames) do
									local dData = unit.name
									if string.find(dData, aData) then
										HOOK.writeDebugDetail(ModuleName .. ": tblFOBnames removing: " .. tostring(aData))
										table.remove(tblFOBnames, aId)
									end
								end										
							end
						end
					end
				end
			end
		end
	end

	HOOK.writeDebugDetail(ModuleName .. ": tblFOBnames items: " .. tostring(#tblFOBnames))
	if #tblFOBnames > 30 then
		inJectTable("tblFOBnames", tblFOBnames)
		HOOK.writeDebugDetail(ModuleName .. ": tblFOBnames incjected with items: " .. tostring(#tblFOBnames))
	else
		HOOK.writeDebugDetail(ModuleName .. ": tblFOBnames insufficient items, not injecting")
	end
end

function createImagesTbl()
	local function encodeBase64(file_path)
		local file = io.open(file_path, "rb")
		if not file then
			return nil
		end
	
		local content = file:read("*all")
		file:close()
	
		local base64_chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
		local result = {}
		local padding = 0
	
		for i = 1, #content, 3 do
			local byte1, byte2, byte3 = string.byte(content, i, i + 2)
	
			local b64char1 = base64_chars:sub(math.floor(byte1 / 4) + 1, math.floor(byte1 / 4) + 1)
			
			local b64char2
			if byte2 then
				b64char2 = base64_chars:sub(((byte1 % 4) * 16) + math.floor(byte2 / 16) + 1, ((byte1 % 4) * 16) + math.floor(byte2 / 16) + 1)
			else
				b64char2 = "="
				padding = padding + 1
			end
	
			local b64char3
			if byte2 and byte3 then
				b64char3 = base64_chars:sub(((byte2 % 16) * 4) + math.floor(byte3 / 64) + 1, ((byte2 % 16) * 4) + math.floor(byte3 / 64) + 1)
			else
				b64char3 = "="
				padding = padding + 1
			end
	
			local b64char4
			if i + 2 <= #content then
				b64char4 = base64_chars:sub((byte3 % 64) + 1, (byte3 % 64) + 1)
			else
				b64char4 = "="
				padding = padding + 1
			end
	
			table.insert(result, b64char1 .. b64char2 .. b64char3 .. b64char4)
		end
	
		return table.concat(result) .. string.rep("=", padding)
	end

	local t = {}
	for entry in lfs.dir(HOOK.ImagesPath) do
		if entry ~= "." and entry ~= ".." then
			local attr = lfs.attributes(HOOK.ImagesPath .. entry)
			if attr.mode == "file" then
				HOOK.writeDebugDetail(ModuleName .. ": loadtables : checking image = " .. tostring(entry))
				if string.find(entry, ".png") then
					local code = encodeBase64(HOOK.ImagesPath .. entry)
					if code then
						t[entry] = 	code

					end
				end
			end
		end
	end
	return t
end

function getPayloadOfEachAcf()

	local unitPayloadsPaths= {}
	local loadfile = base.loadfile
	local defaultUnitsPayloads
	--local unitPayloadsFilenames
	
	local function recursiveCopyTable(dest, source)
		local _tablesList = {}
		
		function copy(dest, source, tablesList)
			
			for sourceKey, sourceValue in pairs(source) do
				if type(sourceValue) == 'table' then
					if tablesList[sourceValue] == nil then
						dest[sourceKey] = dest[sourceKey] or {}
						tablesList[sourceValue] = dest[sourceKey]                    
						copy(dest[sourceKey], sourceValue, tablesList)
					else
						dest[sourceKey] = tablesList[sourceValue]
					end
				else
					dest[sourceKey] = sourceValue
				end
			end
		end
		
		copy(dest, source, _tablesList)
	
	end
	
	
	local function loadUnitPayloads(a_filenames,a_dir)
		if lfs.attributes(a_dir) then
			for filename in lfs.dir(a_dir) do
				if filename ~= '.' and filename ~= '..' then
					a_filenames[filename] = filename
					unitPayloadsPaths[filename] = a_dir..'/'..filename
					--base.print("----unitPayloadsPaths]",filename,unitPayloadsPaths[filename] )  
				end
			end
		end
	end
	
	local function getUnitPayloadFileNames()
		local filenames = {}
		local unitPayloadsSysFolder = ConfigHelper.getUnitPayloadsSysPath()
		unitPayloadsPaths= {}
		  
		--print("----unitPayloadsSysFolder=",unitPayloadsSysFolder,	writeDirUnitPayloads)
		loadUnitPayloads(filenames, unitPayloadsSysFolder) 
		
		for i,plugin in ipairs(base.plugins) do
			if plugin.applied then
				local dir = plugin.dirName.."/UnitPayloads"
				--print("---dir----",dir)
				loadUnitPayloads(filenames,dir) 
			end
		end    
	   
		return filenames
	end
	
	local function loadPayloads()
		local filenames = getUnitPayloadFileNames()
		
		defaultUnitsPayloads = {}
		local unitsPayloads = {}
		--unitPayloadsFilenames = {}
		
		for i, filename in pairs(filenames) do
			
			HOOK.writeDebugDetail(ModuleName .. ": getPayloadOfEachAcf unitPayloadsPaths")
			local path = unitPayloadsPaths[filename]
			HOOK.writeDebugDetail(ModuleName .. ": getPayloadOfEachAcf unitPayloadsPaths done")
			local f, err = loadfile(path)
			
			if f then
				local ok, res = base.pcall(f)
				if ok then
					local unitPayloads = res
					local unitType = unitPayloads.unitType or unitPayloads.name
					defaultUnitsPayloads[unitType] = unitPayloads
					--unitPayloadsFilenames[unitType] = filename
				else
					HOOK.writeDebugDetail(ModuleName .. ': getPayloadOfEachAcf ERROR: loadPayloads_() failed to pcall "'..filename..'": '..res)
				end				              
			else
				HOOK.writeDebugDetail(ModuleName .. ": getPayloadOfEachAcf error no f file")
			end
		end
		
		recursiveCopyTable(unitsPayloads, defaultUnitsPayloads)
	
		return unitsPayloads
	end
	

	return loadPayloads()

end

function getCountryLivery(acf, countryName)
	local liveryId = nil
	if db_planes[acf] then
		local numLiv = 0
		local livTbl = {}
		for _, lData in pairs(db_planes[acf]["liveries"]) do
			if lData.country == countryName then
				numLiv = numLiv + 1
				livTbl[#livTbl+1] = lData.id
			end
		end
		if numLiv > 0 then
			liveryId = livTbl[math.random(numLiv)]
		end
	end

	return liveryId
end

local function nostar_pathfind( start, goal, nodes, coa, dist ) -- my mod code to get as many point as possibile 

	-- dist eval function
	local function checkDist(point1, point2)
		local xUnit = point1.x
		local yUnit = nil
		local xZone = point2.x
		local yZone = nil	
		if point1.z then
			yUnit = point1.z
		elseif point1.y then
			yUnit = point1.y
		end
		if point2.z then
			yZone = point2.z
		elseif point2.y then
			yZone = point2.y
		end
		local xDiff = xUnit - xZone
		local yDiff = yUnit - yZone
		return math.sqrt(xDiff * xDiff + yDiff * yDiff)
	end

	-- nearestCorrectNode function
	local function nearNodeToGoal(point)
		local dc = checkDist(point, goal)
		local distVal = 1000
		while distVal < 400000 do
			for nId, nData in pairs(nodes) do
				if nData.id ~= point.id then
					local stack = checkDist(point, nData)
					if stack < distVal then
						local cur = checkDist(nData, goal) 
						if cur < dc then
							return nData
						end
					end
				end
			end
			distVal = distVal + 1000
		end
		return false
	end

	local current = start
	local solved = false
	local path = {}

	while solved == false do
		if current.id == goal.id then
			solved = true
			HOOK.writeDebugDetail(ModuleName .. ": nostar_pathfind solved")
			return path
		end
		HOOK.writeDebugDetail(ModuleName .. ": nostar_pathfind not solved yet, current id: " .. tostring(current.id))

		path[#path+1] = current

		current = nearNodeToGoal(current)
		if not current then
			HOOK.writeDebugDetail(ModuleName .. ": nostar_pathfind error getting current")
		end

	end

	return nil -- no valid nostar_path
end

function getFEBA(cTbl, coalition) -- OLD?
	local FEBA = nil
	local vertices = {}
	local vert_id = 1
	for cId, cData in pairs(cTbl) do

		local skip = false
		if cData.a_owner == 0 or cData.b_owner == 0 then
			skip = true
		end

		if skip == false then
			--[[
			local o1 = nil 
			local o2 = nil
			if cData.a_owner == coalition or cData.b_owner == 9 then
				o1 = cData.a_owner
			end
			if cData.b_owner == coalition or cData.b_owner == 9 then
				o2 = cData.a_owner
			end
			--]]--

			if cData.a_owner == 9 or cData.b_owner == 9 then -- cData.a_owner == 9 or cData.b_owner == 9    --- o1 ~= o2
				local xPos = (cData.a_pos.x + cData.b_pos.x)/2
				local yPos = (cData.a_pos.z + cData.b_pos.z)/2
				vertices[#vertices+1] = {x = xPos, y = yPos, id = vert_id, coa = 0}
				vert_id = vert_id+1
			end
		end
	end
	if vertices and #vertices > 1 then
		
		-- identify the farthest one
		local s = nil
		local a = nil
		local sId = nil
		local maxDist = 0
		for vId, vData in pairs(vertices) do
			for xId, xData in pairs(vertices) do
				local d = getDist(vData, xData)
				if d > maxDist then
					maxDist = d
					s = vData
					a = xData
					sId = vId								
				end
			end
		end

		if s and a then -- s and a

			local p = nostar_pathfind(s, a, vertices, false, 200000)
			if p then
				FEBA = p
			end
		end
	end

	if FEBA then
		return FEBA
	end

end

function getFEBA2(nodes, orbat)
    local FEBA = nil
    local vertices = {}

    -- Estrarre i punti contesi (coa = 9)
    for _, point in ipairs(nodes) do
        if point.owner == 9 then
            table.insert(vertices, {x = point.pos.x, y = point.pos.z})
        end
    end

    -- Se non ci sono abbastanza punti, non possiamo generare la linea
    if #vertices < 2 then
        HOOK.writeDebugDetail(ModuleName .. ": getFEBA2, insufficient contested vertices: " .. tostring(#vertices))
        return nil
    end

    -- Determinare l'orientamento della linea
    local min_x, max_x = math.huge, -math.huge
    local min_y, max_y = math.huge, -math.huge

    for _, v in ipairs(vertices) do
        if v.x < min_x then min_x = v.x end
        if v.x > max_x then max_x = v.x end
        if v.y < min_y then min_y = v.y end
        if v.y > max_y then max_y = v.y end
    end

    local is_horizontal = (max_x - min_x) > (max_y - min_y)  -- Se la dispersione è maggiore su X, ordiniamo per X

    -- Ordinare i punti in base all'orientamento
    table.sort(vertices, function(a, b)
		if a and b then
        	return is_horizontal and (a.x < b.x) or (a.y < b.y)
		end
    end)

    -- Creare una linea media semplificata
    local boundary_line = {}
    local step = math.max(1, math.floor(#vertices / 10))  -- Ridurre il numero di punti mantenendo la forma

    for i = 1, #vertices - 1, step do
        local a = vertices[i]
        local b = vertices[math.min(i + step, #vertices)]
        
        -- Creiamo un punto medio tra "a" e "b"
        local mid_point = {
            x = (a.x + b.x) / 2,
            y = (a.y + b.y) / 2
        }
        table.insert(boundary_line, mid_point)
    end

    -- Aggiungiamo il primo e l'ultimo punto per chiudere la linea
    table.insert(boundary_line, 1, vertices[1])
    table.insert(boundary_line, vertices[#vertices])

    -- Debug log
    HOOK.writeDebugDetail(ModuleName .. ": getFEBA2, generated FEBA with " .. #boundary_line .. " points")
    
    return boundary_line
end





function generate_cap_pairs(flot_points, external_point, leg_distance, distance_from_flot, interasse_cap)
    local dca_points = {}

    -- Prendi il primo e l'ultimo punto della FLOT
    local p1 = flot_points[1]
    local p2 = flot_points[#flot_points]

    HOOK.writeDebugDetail(ModuleName .. ": Inizio generazione CAP pairs.")
    HOOK.writeDebugDetail(ModuleName .. ": P1 = {x = " .. p1.x .. ", y = " .. p1.y .. ", z = " .. p1.z .. "}, P2 = {x = " .. p2.x .. ", y = " .. p2.y .. ", z = " .. p2.z .. "}")

    -- Calcola il vettore che descrive la linea del fronte (p2 - p1)
    local dx_fronte = p2.x - p1.x
    local dz_fronte = p2.z - p1.z
    local length_fronte = math.sqrt(dx_fronte^2 + dz_fronte^2)
    HOOK.writeDebugDetail(ModuleName .. ": Lunghezza fronte = " .. length_fronte)

    -- Calcola la normale alla linea del fronte
    local normal_x = -dz_fronte / length_fronte
    local normal_z = dx_fronte / length_fronte
    HOOK.writeDebugDetail(ModuleName .. ": Normale fronte normal_x = " .. normal_x .. ", normal_z = " .. normal_z)

    -- Calcola il numero di coppie di punti CAP
    local n_caps = math.floor(length_fronte / interasse_cap)
    HOOK.writeDebugDetail(ModuleName .. ": Numero di coppie di CAP da generare = " .. n_caps)

    -- Genera le coppie di CAP
    for i = 0, n_caps do
        -- Calcola la posizione del punto sulla linea del fronte
        local t = i * interasse_cap / length_fronte
        local flot_x = p1.x + t * dx_fronte
        local flot_z = p1.z + t * dz_fronte

        HOOK.writeDebugDetail(ModuleName .. ": Generazione coppia CAP " .. (i + 1) .. ". Flot_x = " .. flot_x .. ", Flot_z = " .. flot_z)

        -- Determina il lato rispetto al punto esterno
        local dx_ext = external_point.x - flot_x
        local dz_ext = external_point.z - flot_z
        local side = (dx_ext * dz_fronte) - (dz_ext * dx_fronte)

        -- Genera i punti CAP a partire dalla normale, in base al lato
        local cap_p1, cap_p2
        if side < 0 then
            -- Lato sinistro del fronte
            cap_p1 = {
                x = flot_x + normal_x * distance_from_flot,
                y = external_point.y,
                z = flot_z + normal_z * distance_from_flot
            }
            cap_p2 = {
                x = cap_p1.x + normal_x * leg_distance,
                y = cap_p1.y,
                z = cap_p1.z + normal_z * leg_distance
            }
        else
            -- Lato destro del fronte
            cap_p1 = {
                x = flot_x - normal_x * distance_from_flot,
                y = external_point.y,
                z = flot_z - normal_z * distance_from_flot
            }
            cap_p2 = {
                x = cap_p1.x - normal_x * leg_distance,
                y = cap_p1.y,
                z = cap_p1.z - normal_z * leg_distance
            }
        end

        -- Aggiunge la coppia di punti CAP alla tabella dca_points
        dca_points[#dca_points + 1] = { p1 = cap_p1, p2 = cap_p2 }

        -- Log dei punti CAP calcolati
        HOOK.writeDebugDetail(ModuleName .. ": CAP " .. (i + 1) .. " generata. p1 = {x = " .. cap_p1.x .. ", y = " .. cap_p1.y .. ", z = " .. cap_p1.z .. "}, p2 = {x = " .. cap_p2.x .. ", y = " .. cap_p2.y .. ", z = " .. cap_p2.z .. "}")
    end

    -- Log di fine funzione
    HOOK.writeDebugDetail(ModuleName .. ": Fine generazione CAP pairs.")

    return dca_points
end



-- ### DATABASES ###


--dumpTable("ME_DB.lua", ME_DB)
--dumpTable("_Goggi.lua", _G)


function getWeaponsDataForDb(unique)
	if unique then
		local data = resource_by_unique_name[unique]
		if data then
			local weapon = {}

			-- wsString, useful for db_plane navigation
			local wsTable = data.wsTypeOfWeapon or data.ws_type or data.attribute
			if type(wsTable) == "table" then
				if #wsTable == 4 and type (wsTable[4]) == "number" then
					local wsString = wsTypeToString(wsTable)	
					weapon.string = wsString
				end
			end

			-- category
			local category = data.type_name or "other"
			if wsTable[1] == 4 and wsTable[2] == 15 then
				category = "tech"
			elseif wsTable[1] == 1 and wsTable[2] == 3 and wsTable[3] == 43 then
				category = "fuelTanks"
			end
			weapon.cat = category

			-- general data
			weapon.mass = data.mass
			weapon.name = data.display_name or data.displayName

			if weapon.name then

				weapon.CLSID = data.CLSID

				-- derived hand-compiled data
				weapon.cat_detail 		= "none"
				weapon.srk 				= "none" 
				weapon.weightClass 		= "none" -- for bombs

				if wsTable[2] == 4 then
					if wsTable[3] == 7 then
						weapon.cat_detail = "missileAA"
						if data.Head_Type then
							if data.Head_Type == 1 then
								weapon.srk = "IR"
							elseif data.Head_Type == 2 then
								weapon.srk = "Active"
							elseif data.Head_Type == 6 then
								weapon.srk = "SemiActive"
							end
						elseif data.server then
							if data.server.Head_Type then
								if data.server.Head_Type == 1 then
									weapon.srk = "IR"
								elseif data.server.Head_Type == 2 then
									weapon.srk = "Active"
								elseif data.server.Head_Type == 6 then
									weapon.srk = "SemiActive"
								end
							end
						end
						
					elseif wsTable[3] == 8 then
						weapon.cat_detail = "missileAG"
						if data.name == "AGM_88" or data.name == "LD-10" or data.name == "AGM_45A" or data.name == "AGM_45B" or data.name == "X_25MR" or data.name == "X_58" or data.name == "X_58" or data.name == "AGM_78B"or data.name == "AGM_78A" or data.name == "ALARM" then
							weapon.srk = "Radiation" -- added by me for managing SEAD
							weapon.cat_detail = "ARM"
						else
							if data.Head_Type then
								if data.Head_Type == 4 then
									weapon.srk = "Laser"
								elseif data.Head_Type == 5 then
									weapon.srk = "Optical"
								elseif data.Head_Type == 2 then
									weapon.srk = "Radar"
								elseif data.Head_Type == 7 then
									weapon.srk = "Beam"
								else
									weapon.srk = "Other"
								end
							elseif data.server then
								if data.server.Head_Type then
									if data.server.Head_Type == 4 then
										weapon.srk = "Laser"
									elseif data.server.Head_Type == 5 then
										weapon.srk = "Optical"
									elseif data.server.Head_Type == 2 then
										weapon.srk = "Radar"
									elseif data.server.Head_Type == 7 then
										weapon.srk = "Beam"
									else
										weapon.srk = "Other"
									end
								end
							end
						end
					end
				
				elseif wsTable[2] == 5 then
					if wsTable[3] == 9 or wsTable[3] == 37 then
						weapon.cat_detail = "bombUnguided"
						local mass = data.mass or data.M
						local massClass = nil
						if mass then
							if mass > 50 then
								if mass < 350 then
									massClass = "Light"
								elseif mass < 700 then
									massClass = "Medium"
								elseif mass < 1300 then
									massClass = "Heavy"
								end
							end
						end
						weapon.weightClass = massClass

					elseif wsTable[3] == 36 then
						weapon.cat_detail = "bombGuided"
						local mass = data.mass or data.M
						local massClass = nil
						if mass then
							if mass < 350 then
								massClass = "Light"
							elseif mass < 700 then
								massClass = "Medium"
							elseif mass < 1300 then
								massClass = "Heavy"
							end
						end
						weapon.weightClass = massClass

					elseif wsTable[3] == 38 then
						weapon.cat_detail = "bombCluster"
						local mass = data.mass or data.M
						local massClass = nil
						if mass then
							if mass < 350 then
								massClass = "Light"
							elseif mass < 700 then
								massClass = "Medium"
							elseif mass < 1300 then
								massClass = "Heavy"
							end
						end
						weapon.weightClass = massClass

					end

				elseif wsTable[2] == 7 then
					if wsTable[3] == 33 then
						weapon.cat_detail = "rocket"
					end

				end

				-- specific data
				weapon.range = data.Range_max
				local advData = data.server or data.client -- useful cause many wpn has two nested dataset instead of a single one
				if advData then	
					if not weapon.Range_max then
						weapon.range = advData.Range_max
					end
				end

				weapon.SeekerGen = data.SeekerGen
				local advData = data.server or data.client -- useful cause many wpn has two nested dataset instead of a single one
				if advData then	
					if not weapon.SeekerGen then
						weapon.SeekerGen = advData.SeekerGen
					end
				end

				return weapon
			else
				return nil
			end

		end
	end
end

function CTLD_integrationWeaponDB()

	HOOK.writeDebugBase(ModuleName .. ": CTLD_integrationWeaponDB starting")

	local ubt = {}
	local wbc = {}
	local rbun = resource_by_unique_name

	local db_loadout = {}
	-- 1st level
	db_loadout.Missiles = {} 			-- 4
	db_loadout.Bombs = {}				-- 5
	db_loadout.Rockets = {}				-- 7
	-- 2nd level
	db_loadout.Missiles.AA = {}			-- 7
	db_loadout.Missiles.AG = {}			-- 8
	db_loadout.Bombs.Guided = {}			-- 36
	db_loadout.Bombs.Cluster = {}		-- 38
	db_loadout.Bombs.Iron = {}			-- 9
	db_loadout.Rockets.Precision = {}
	db_loadout.Rockets.Unguided = {}

	-- 3rd level: western/eastern/country
	db_loadout.Missiles.AA.US = {}
	db_loadout.Missiles.AA.Russia = {}
	db_loadout.Missiles.AA.Other = {}
	db_loadout.Missiles.AG.US = {}
	db_loadout.Missiles.AG.Russia = {}
	db_loadout.Missiles.AG.Other = {}	

	db_loadout.Bombs.Guided.US = {}			-- 36
	db_loadout.Bombs.Guided.Russia = {}			-- 36
	db_loadout.Bombs.Guided.Other = {}			-- 36
	db_loadout.Bombs.Cluster.US = {}			-- 36
	db_loadout.Bombs.Cluster.Russia = {}			-- 36
	db_loadout.Bombs.Cluster.Other = {}			-- 36
	db_loadout.Bombs.Iron.US = {}			-- 36
	db_loadout.Bombs.Iron.Russia = {}			-- 36
	db_loadout.Bombs.Iron.Other = {}			-- 36

	db_loadout.Rockets.Precision.US = {}
	db_loadout.Rockets.Precision.Russia = {}
	db_loadout.Rockets.Precision.France = {}
	db_loadout.Rockets.Precision.Sweden = {}
	db_loadout.Rockets.Precision.China = {}
	db_loadout.Rockets.Precision.Other = {}

	db_loadout.Rockets.Unguided.US = {}
	db_loadout.Rockets.Unguided.Russia = {}
	db_loadout.Rockets.Unguided.France = {}
	db_loadout.Rockets.Unguided.Sweden = {}
	db_loadout.Rockets.Unguided.China = {}
	db_loadout.Rockets.Unguided.Other = {}	

	-- 4rd level: identifier (es. seeker)
	db_loadout.Missiles.AA.US.IR = {}
	db_loadout.Missiles.AA.US.SemiActive = {}
	db_loadout.Missiles.AA.US.Active = {}
	db_loadout.Missiles.AA.Russia.IR = {}
	db_loadout.Missiles.AA.Russia.SemiActive = {}
	db_loadout.Missiles.AA.Russia.Active = {}
	db_loadout.Missiles.AA.Other.IR = {}
	db_loadout.Missiles.AA.Other.SemiActive = {}
	db_loadout.Missiles.AA.Other.Active = {}

	db_loadout.Missiles.AG.US.Laser = {}
	db_loadout.Missiles.AG.US.Optical = {}
	db_loadout.Missiles.AG.US.Radar = {}
	db_loadout.Missiles.AG.US.Other = {}
	db_loadout.Missiles.AG.US.Beam = {}
	db_loadout.Missiles.AG.Russia.Laser = {}
	db_loadout.Missiles.AG.Russia.Optical = {}
	db_loadout.Missiles.AG.Russia.Radar = {}
	db_loadout.Missiles.AG.Russia.Other = {}
	db_loadout.Missiles.AG.Russia.Beam = {}
	db_loadout.Missiles.AG.Other.Laser = {}
	db_loadout.Missiles.AG.Other.Optical = {}
	db_loadout.Missiles.AG.Other.Radar = {}
	db_loadout.Missiles.AG.Other.Other = {}
	db_loadout.Missiles.AG.Other.Beam = {}

	db_loadout.Bombs.Guided.US["Light"] = {}
	db_loadout.Bombs.Guided.US["Medium"] = {}
	db_loadout.Bombs.Guided.US["Heavy"] = {}
	db_loadout.Bombs.Guided.Russia["Light"] = {}
	db_loadout.Bombs.Guided.Russia["Medium"] = {}
	db_loadout.Bombs.Guided.Russia["Heavy"] = {}
	db_loadout.Bombs.Guided.Other["Light"] = {}
	db_loadout.Bombs.Guided.Other["Medium"] = {}
	db_loadout.Bombs.Guided.Other["Heavy"] = {}

	db_loadout.Bombs.Iron.US["Light"] = {}
	db_loadout.Bombs.Iron.US["Medium"] = {}
	db_loadout.Bombs.Iron.US["Heavy"] = {}
	db_loadout.Bombs.Iron.Russia["Light"] = {}
	db_loadout.Bombs.Iron.Russia["Medium"] = {}
	db_loadout.Bombs.Iron.Russia["Heavy"] = {}
	db_loadout.Bombs.Iron.Other["Light"] = {}
	db_loadout.Bombs.Iron.Other["Medium"] = {}
	db_loadout.Bombs.Iron.Other["Heavy"] = {}

	db_loadout.Bombs.Cluster.US["Light"] = {}
	db_loadout.Bombs.Cluster.US["Medium"] = {}
	db_loadout.Bombs.Cluster.US["Heavy"] = {}
	db_loadout.Bombs.Cluster.Russia["Light"] = {}
	db_loadout.Bombs.Cluster.Russia["Medium"] = {}
	db_loadout.Bombs.Cluster.Russia["Heavy"] = {}
	db_loadout.Bombs.Cluster.Other["Light"] = {}
	db_loadout.Bombs.Cluster.Other["Medium"] = {}
	db_loadout.Bombs.Cluster.Other["Heavy"] = {}

	local MissileAAnum = 0
	local MissileAGnum = 0
	local BombGuidednum = 0
	local BombClusternum = 0
	local BombIronnum = 0
	local Rocketnum = 0


	for uniID, uniData in pairs(rbun) do
		if uniData._origin ~= "WWII Armour and Technics" and uniData._origin ~= "South_Atlantic_Assets" and uniData._origin ~= "World War II AI Units by Eagle Dynamics" and uniData._origin ~= "L-39C/ZA by Eagle Dynamics" and uniData._origin ~= "MiG-19P AI by RAZBAM"  and uniData._origin ~= "MiG-15bis AI by Eagle Dynamics" then
			local wsTable = uniData.wsTypeOfWeapon or uniData.ws_type --or uniData.attribute --  <-- last one might be removed to exept fuel tanks etc
			
			if wsTable then
				if type(wsTable) == "table" then
					if #wsTable == 4 then
						local nameMultiVersion = uniData.display_name or uniData.displayName
						HOOK.writeDebugBase(ModuleName .. ": CTLD_integrationWeaponDB, checking " .. tostring(nameMultiVersion) .. ", id " .. tostring(uniID))

						if nameMultiVersion then
							local dataTbl = {weight = 0, desc = nameMultiVersion, unit = "AMMO_CRATE", resname = uniID}

							if wsTable[2] == 4 then
								if wsTable[3] == 7 then
									
									-- name origin
									local org = nil
									if string.find(nameMultiVersion, "AIM") then
										org = "US"
									elseif string.find(nameMultiVersion, "R%-") then
										org = "Russia"
									else
										org = "Other"
									end

									-- seeker subType
									local skr = nil
									if uniData.Head_Type then
										if uniData.Head_Type == 1 then
											skr = "IR"
										elseif uniData.Head_Type == 2 then
											skr = "Active"
										elseif uniData.Head_Type == 6 then
											skr = "SemiActive"
										end
									elseif uniData.server then
										if uniData.server.Head_Type then
											if uniData.server.Head_Type == 1 then
												skr = "IR"
											elseif uniData.server.Head_Type == 2 then
												skr = "Active"
											elseif uniData.server.Head_Type == 6 then
												skr = "SemiActive"
											end
										end
									end
									
									local mass = uniData.mass or uniData.M
									if skr and org and mass then
										dataTbl.weight = mass
										db_loadout.Missiles.AA[org][skr][uniID] = dataTbl
									end

									MissileAAnum = MissileAAnum + 1
								elseif wsTable[3] == 8 then

									-- name origin
									local org = nil
									if string.find(nameMultiVersion, "APKWS") then -- sideways to add rockets APKWS, readed by DCS as "missiles"
										-- name origin
										local org = "US"

										-- weight filter
										local mass = uniData.mass or uniData.M							
										if mass and mass < 30 then
											if org then
												dataTbl.weight = mass
												db_loadout.Rockets.Precision[org][uniID] = dataTbl
											end
										end

										Rocketnum = Rocketnum + 1

									elseif string.find(nameMultiVersion, "Kh") or string.find(nameMultiVersion, "AT") or string.find(nameMultiVersion, "AS") then
										org = "Russia"
									elseif string.find(nameMultiVersion, "AGM") or string.find(nameMultiVersion, "AGR") or string.find(nameMultiVersion, "BGM") then
										org = "US"
									else
										org = "Other"
									end

									-- seeker subType
									local skr = nil
									if uniData.Head_Type then
										if uniData.Head_Type == 4 then
											skr = "Laser"
										elseif uniData.Head_Type == 5 then
											skr = "Optical"
										elseif uniData.Head_Type == 2 then
											skr = "Radar"
										elseif uniData.Head_Type == 7 then
											skr = "Beam"
										else
											skr = "Other"
										end
									elseif uniData.server then
										if uniData.server.Head_Type then
											if uniData.server.Head_Type == 4 then
												skr = "Laser"
											elseif uniData.server.Head_Type == 5 then
												skr = "Optical"
											elseif uniData.server.Head_Type == 2 then
												skr = "Radar"
											elseif uniData.server.Head_Type == 7 then
												skr = "Beam"
											else
												skr = "Other"
											end
										end
									end

									local mass = uniData.mass or uniData.M	
									if skr and org and mass then
										dataTbl.weight = mass
										db_loadout.Missiles.AG[org][skr][uniID] = dataTbl
									end

									MissileAGnum = MissileAGnum + 1
								end
							
							elseif wsTable[2] == 5 then
								if wsTable[3] == 9 or wsTable[3] == 37 then

									-- name origin
									local org = nil
									if string.find(nameMultiVersion, "BDU") then
										org = nil
									elseif string.find(nameMultiVersion, "FAB") or string.find(nameMultiVersion, "RBK") then
										org = "Russia"
									elseif string.find(nameMultiVersion, "GP Mk") or string.find(nameMultiVersion, "Mk") then
										org = "US"
									else
										org = "Other"
									end

									-- weight filter
									local mass = uniData.mass or uniData.M
									local massClass = nil
									
									if mass then
										if mass > 50 then
											if mass < 350 then
												massClass = "Light"
											elseif mass < 700 then
												massClass = "Medium"
											elseif mass < 1300 then
												massClass = "Heavy"
											end
										end
									end

									if massClass and org then
										dataTbl.weight = mass
										db_loadout.Bombs.Iron[org][massClass][uniID] = dataTbl
									end

									BombIronnum = BombIronnum + 1
								elseif wsTable[3] == 36 then

									-- name origin
									local org = nil
									if string.find(nameMultiVersion, "BDU") then
										org = nil
									elseif string.find(nameMultiVersion, "KAB") or string.find(nameMultiVersion, "FAB") then
										org = "Russia"
									elseif string.find(nameMultiVersion, "GBU") or string.find(nameMultiVersion, "AGM") then
										org = "US"
									else
										org = "Other"
									end

									-- weight filter
									local mass = uniData.mass or uniData.M
									local massClass = nil
									
									if mass then
										if mass < 350 then
											massClass = "Light"
										elseif mass < 700 then
											massClass = "Medium"
										elseif mass < 1300 then
											massClass = "Heavy"
										end
									end

									if massClass and org then
										dataTbl.weight = mass
										db_loadout.Bombs.Guided[org][massClass][uniID] = dataTbl
									end

									BombGuidednum = BombGuidednum + 1
								elseif wsTable[3] == 38 then

									-- name origin
									local org = nil
									if string.find(nameMultiVersion, "BDU") then
										org = nil
									elseif string.find(nameMultiVersion, "RBK") or string.find(nameMultiVersion, "BKF") then
										org = "Russia"
									elseif string.find(nameMultiVersion, "BLU") or string.find(nameMultiVersion, "CBU") or string.find(nameMultiVersion, "Mk") then
										org = "US"
									else
										org = "Other"
									end

									-- weight filter
									local mass = uniData.mass or uniData.M
									local massClass = nil
									
									if mass then
										if mass < 350 then
											massClass = "Light"
										elseif mass < 700 then
											massClass = "Medium"
										elseif mass < 1300 then
											massClass = "Heavy"
										end
									end

									if massClass and org then
										dataTbl.weight = mass
										db_loadout.Bombs.Cluster[org][massClass][uniID] = dataTbl
									end

									BombClusternum = BombClusternum + 1
								end

							elseif wsTable[2] == 7 then
								if wsTable[3] == 33 then

									-- name origin
									local org = nil
									if string.find(nameMultiVersion, "8TsM") or string.find(nameMultiVersion, "Hydra 70 M274") or string.find(nameMultiVersion, "Hydra 70 M259") or string.find(nameMultiVersion, "Type 254") or string.find(nameMultiVersion, "Type 259E") then -- excluded
										org = nil
									elseif string.find(nameMultiVersion,  "SNEB") then
										org = "France"
									elseif string.find(nameMultiVersion,  "ARF") then
										org = "Sweden"
									elseif string.find(nameMultiVersion,  "UG_90MM") then
										org = "China"
									elseif string.find(string.lower(nameMultiVersion),  "hydra") or string.find(nameMultiVersion, "AGR") then
										org = "US"
									elseif string.find(nameMultiVersion, "S%-") then
										org = "Russia"
									else
										org = "Other"
									end

									-- weight filter
									local mass = uniData.mass or uniData.M							
									if mass and mass < 30 then
										if org then
											dataTbl.weight = mass
											db_loadout.Rockets.Unguided[org][uniID] = dataTbl
										end
									end

									Rocketnum = Rocketnum + 1
								end


							end

						end

					end
				end
			end
		end
	end
	HOOK.writeDebugBase(ModuleName .. ": CTLD_integrationWeaponDB, MissileAAnum = " .. tostring(MissileAAnum))
	HOOK.writeDebugBase(ModuleName .. ": CTLD_integrationWeaponDB, MissileAGnum = " .. tostring(MissileAGnum))
	HOOK.writeDebugBase(ModuleName .. ": CTLD_integrationWeaponDB, BombGuidednum = " .. tostring(BombGuidednum))
	HOOK.writeDebugBase(ModuleName .. ": CTLD_integrationWeaponDB, BombClusternum = " .. tostring(BombClusternum))
	HOOK.writeDebugBase(ModuleName .. ": CTLD_integrationWeaponDB, BombIronnum = " .. tostring(BombIronnum))
	HOOK.writeDebugBase(ModuleName .. ": CTLD_integrationWeaponDB, Rocketnum = " .. tostring(Rocketnum))

	local function deleteEmptyTables(tbl)
		for k, v in pairs(tbl) do
			if type(v) == "table" then
				if next(v) == nil then -- Check if the table is empty
					tbl[k] = nil -- Delete the empty table
				else
					deleteEmptyTables(v) -- Recursively check nested tables
				end
			end
		end
	end

	deleteEmptyTables(db_loadout)


	saveTable("db_loadout_cltd", db_loadout, lfs.writedir() .. "DSMC/", "int")
end

function createAircraftsDb()

	HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb starting")

	-- check existing
	local fullPath = lfs.writedir() .. "DSMC/db_planes.lua"
	local fileIsThere = fileExist(fullPath)
	HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb fileIsThere " .. tostring(fileIsThere))
	if fileIsThere then
		HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb db_planes file exist")
		dofile(fullPath)
	end

	local proceed = true
	if db_planes then
		HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb db_planes exist and loaded")
		if db_planes.version == _G._APP_VERSION then
			proceed = false
			HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb DCS is the same version, skipping")
		end
	end

	-- debug
	--proceed = true -- (file will be overwritten each time even if it exists)

	if proceed == true then

		local ubt = {}
		local wbc = {}
		local cbn = {}
		local dby = _G.dbYears
		local rbun = resource_by_unique_name
		for dbId, dbData in pairs(ME_DB) do
			if dbId == "unit_by_type" then
				ubt = dbData
			elseif dbId == "category_by_weapon_CLSID" then
				wbc = dbData
			end
		end
		HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb pre db_loadout")

		-- build reference for each wpn
		HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb, building db_loadout")
		db_planes = {}
		db_planes.version = _G._APP_VERSION
		--db_liveries = {}

		--HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb, getPayloadOfEachAcf start")
		local payloads = getPayloadOfEachAcf()
		HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb, getPayloadOfEachAcf done")

		local db_loadout = {}
		for uniID, uniData in pairs(rbun) do
			local wsTable = uniData.wsTypeOfWeapon or uniData.ws_type or uniData.attribute --  <-- last one might be removed to exept fuel tanks etc
			if wsTable then
				--HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb, uniID " .. tostring(uniID) .. ", wsTable found")
				if type(wsTable) == "table" then
					--dumpTable("wsTable.lua", wsTable)
					if #wsTable == 4 and type (wsTable[4]) == "number" then
						--HOOK.writeDebugDetail(ModuleName .. ": createAircraftsDb, wsTable found for " .. tostring(uniID))
						local wsString = wsTypeToString(wsTable)	
						--HOOK.writeDebugDetail(ModuleName .. ": createAircraftsDb, wsString for  " .. tostring(uniID).. " is " .. tostring(wsString))
						local nameMultiVersion = uniData.display_name or uniData.displayName
						local category = uniData.type_name or "other"
						if wsTable[1] == 4 and wsTable[2] == 15 then
							category = "tech"
						elseif wsTable[1] == 1 and wsTable[2] == 3 and wsTable[3] == 43 then
							category = "fuelTanks"
						end
						if nameMultiVersion then
							db_loadout[uniID] = {string = wsString, name = nameMultiVersion, mass = uniData.mass, cat = category, CLSID = uniData.CLSID}
						end
					else
						HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb, wsTable found but not 4 elements")
					end
				end
			end
		end

		HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb done db_loadout")

		local db_CLSID = {} 
		HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb db_CLSID start")
		for dName, dData in pairs(db_loadout) do
			--HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb checking " .. tostring(dName))
			local ws = dData.string
			for wId, wData in pairs(wbc) do
				local found = false
				--while found == false do
					for lId, lData in pairs(wData.Launchers) do
						local parameter = lData.wsTypeOfWeapon or lData.attribute
						if type(parameter) == "string" then
							--HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb, parameter " .. tostring(parameter) .. ", dName " .. tostring(dName))
							if dName == parameter then
								--HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb, item added with parameter")
								db_CLSID[lData.CLSID] = {w = ws, n = dData.name, c = lData.CLSID, u = dName, t = dData.cat, m = dData.mass}
								found = true
							end

						else
							--HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb, parameter: " .. tostring(parameter))
							--for wbId, wbData in pairs(parameter) do
							--	HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb, wbId: " .. tostring(wbId) .. ", val: " .. tostring(wbData))
							--end
							if type(parameter[4]) == "string" then
								--HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb, reverted to attribute")
								parameter = lData.attribute
							end

							local wbc_ws = wsTypeToString(parameter)
							--HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb, passed")

							if ws == wbc_ws then
								--HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb, item added with wbc")
								db_CLSID[lData.CLSID] = {w = ws, n = dData.name, c = lData.CLSID, u = dName, t = dData.cat, m = dData.mass}
								found = true
							end
						end
					end
				--end

				if found == true then
					--HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb, item added")
					break
				end
			end
		end
		HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb db_CLSID done")
		db_loadout = nil

		HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb, building db_planes")
		for uType, uData in pairs(ubt) do
			local typeAcf = nil
			for cId, cData in pairs(uData) do
				if cId == "attribute" then
					for aId, aData in pairs(cData) do
						if aData == "Helicopters" then
							typeAcf = "Helicopters"
							break
						elseif aData == "Planes" then
							typeAcf = "Planes"
						end
					end
				end
			end	
			if typeAcf then
				HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb, adding weapons to " .. tostring(uType))
				local content = {}
				content.category = typeAcf

				-- year & country
				local minYear = 9999
				local dbyData = dby[uType]
				if dbyData and type(dbyData) == "table" then
					for _, ctyDate in pairs(dbyData) do
						if ctyDate and type(ctyDate) == "table" then
							if ctyDate.yStart and ctyDate.yStart < minYear then
								minYear = ctyDate.yStart
							end
						end
					end
				end
				content.year = minYear

				-- check flyable.
				if uData._origin_flyable then
					HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb, found flyable: " .. tostring(uType))
					content.flyable = true
				end

				-- liveries
				local livTbl = {}
				for cName, cData in pairs(ME_DB.db.CountriesByName) do
					if cData.ShortName and cData.ShortName ~= "RED" and cData.ShortName ~= "BLUE" then
						local schemes = loadLiveries.loadSchemes(uType, cData.ShortName)
						--HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb, livery for country: " .. tostring(cName) .. ", tot: " .. tostring(#schemes))
						if #schemes > 0 then
							for _, sData in pairs(schemes) do
								
								--HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb, check livery: " .. tostring(sData.name))
								local found = false
								for lId, lData in pairs(livTbl) do
									if sData.itemId == lData.id then
										found = true
										livTbl[lId]["country"] = "generic"
									end
								end
								if found == false then
									--HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb, added livery: " .. tostring(sData.name))
									livTbl[#livTbl+1] = {id = sData.itemId, name = sData.name, country = cName} 
								end
							end
						end
					end
				end
				if livTbl then -- try to manually refine
					for lId, lData in pairs(livTbl) do
						if lData.country == "generic" then
							for ctry, keywords in pairs(country_keywords) do
								for _, keyword in ipairs(keywords) do
									if string.find(lData.id, keyword) or string.find(lData.name, keyword) or string.find(lData.name, ctry) then
										lData.country = ctry
									end
								end
							end

						end
					end
				end
				content["liveries"] = livTbl

				-- weapons
				local t_cl = {}
				if uData.Pylons then
					for pId, pData in pairs(uData.Pylons) do     --Launchers
						if pData.Launchers then
							for lId, lData in pairs(pData.Launchers) do
								local x = db_CLSID[lData.CLSID]   -- {w = ws, n = dData.name, c = lData.CLSID, u = dName}
								if x then
									
									--addition to dbYears
									local date = nil
									if _G.dbYearsLaunchers then
										if _G.dbYearsLaunchers[x.c] then
											local t = {}
											t["ALL"] = _G.dbYearsLaunchers[x.c]
											dby[x.u] = t
											date = _G.dbYearsLaunchers[x.c]["in_service"]
										end
									end

									local wpdata = getWeaponsDataForDb(x.u, true)
									
									--HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb, identified " .. tostring(x.w) .. ", name " .. tostring(x.n))
									t_cl[x.w] = {unique = x.u, name = x.n, mass = x.m, category = x.t, year = date, cat_detail = wpdata.cat_detail, weightClass = wpdata.weightClass, srk = wpdata.srk, range = wpdata.range }
								
								else
									--HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb, not in database: " .. tostring(lData.CLSID))
								end
							end
						end
					end
					--db_planes[uType] = t_cl
					content["weapons"] = t_cl
				end

				-- pods & tanks?

				-- fuel
				content["fuel"] = tonumber(uData.MaxFuelWeight)

				-- missions
				local t_tsk = {}
				if uData.Tasks then
					for tId, tData in pairs(uData.Tasks) do
						t_tsk[tData.Name] = tData.WorldID
					end
				end
				content["tasks"] = t_tsk

				-- standard payloads
				local uPy = nil
				for pyId, pyData in pairs(payloads) do
					if pyId == uType then
						uPy = pyData.payloads
					end
				end
				if uPy then
					for pId, pData in pairs(uPy) do
						for wId, wData in pairs(pData.pylons) do
							if wData.CLSID then
								if db_CLSID[wData.CLSID] then
									local unique = db_CLSID[wData.CLSID].u
									wData["res"] = unique
								end
							end
						end
					end
				end
				content["payloads"] = uPy

				-- basic payloads data and fuel
				local std_load = {}
				std_load.pylons = {}
				std_load.chaff = nil		
				std_load.flare = nil
				std_load.fuel = "0"
				
				std_load.hardpoint_racks = nil
				if uData.HardpointRacksArg then
					std_load.hardpoint_racks = true
				end
				if typeAcf == "Helicopters" then
					std_load.ropeLength = 15
				end
				if uData.MaxFuelWeight or uData.M_fuel_max then
					std_load.fuel = tonumber(uData.MaxFuelWeight) or tonumber(uData.M_fuel_max)
				end
				if uData.ammo_type_default then
					std_load.ammo_type = uData.ammo_type_default
				end
				std_load.gun = nil
				if uData.Guns and #uData.Guns > 0 then
					for gId, gData in pairs(uData.Guns) do
						if gId == 1 then
							std_load.gun = gData.supply.count
						end
					end
				end
				if uData.passivCounterm then
					if uData.passivCounterm.chaff then
						std_load.chaff = uData.passivCounterm.chaff.default
					end
					if uData.passivCounterm.flare then
						std_load.flare = uData.passivCounterm.flare.default
					end
				end

				content["stdLoadout"] = std_load

				-- close the table
				db_planes[uType] = content
				--db_liveries[uType] = livTbl
			end
		end
		HOOK.writeDebugBase(ModuleName .. ": createAircraftsDb done")

		saveTable("db_planes", db_planes, lfs.writedir() .. "DSMC/", "int")
		--saveTable("db_liveries", db_liveries, lfs.writedir() .. "DSMC/", "int")
		saveTable("db_years", dby, lfs.writedir() .. "DSMC/", "int")
	end
end

function createWeaponsDb()

	HOOK.writeDebugBase(ModuleName .. ": createWeaponsDb starting")

	-- check existing
	local fullPath = lfs.writedir() .. "DSMC/db_weapons.lua"
	local fileIsThere = fileExist(fullPath)
	HOOK.writeDebugBase(ModuleName .. ": createWeaponsDb fileIsThere " .. tostring(fileIsThere))
	if fileIsThere then
		HOOK.writeDebugBase(ModuleName .. ": createWeaponsDb db_weapons file exist")
		dofile(fullPath)
	end

	local proceed = true
	if db_weapons then
		HOOK.writeDebugBase(ModuleName .. ": createWeaponsDb db_weapons exist and loaded")
		if db_weapons.version == _G._APP_VERSION then
			proceed = false
			HOOK.writeDebugBase(ModuleName .. ": createWeaponsDb DCS is the same version, skipping")
		end
	end

	if proceed == true then

		local ubt = {}
		local wbc = {}
		local dby = _G.dbYears
		local rbun = resource_by_unique_name

		db_weapons = {}
		db_weapons.data = {}
		db_weapons.version = _G._APP_VERSION

		for uniID, uniData in pairs(rbun) do
			local wsTable = uniData.wsTypeOfWeapon or uniData.ws_type or uniData.attribute
			if type(wsTable) == "table" and #wsTable == 4 and type(wsTable[4]) == "number" then
				local wsString = wsTypeToString(wsTable)
				local data = getWeaponsDataForDb(uniID)
				if data then
					db_weapons.data[uniID] = data
				end
			end
		end
			
		HOOK.writeDebugBase(ModuleName .. ": createWeaponsDb done")
		saveTable("db_weapons", db_weapons, lfs.writedir() .. "DSMC/", "int")
	end
end


-- #### WAREHOUSE ####


function calculate_weapon_score(weapon, missionType, missionIrl, longRange)
    local score = 0
	local foundPreferred = false
	--HOOK.writeDebugBase(ModuleName .. ": calculate_weapon_score evaluating " .. tostring(weapon["name"]) .. " for " .. tostring(missionType))

    -- Annulla lo score se la categoria è "tech", "other" o "fuelTanks"
    if weapon["category"] == "tech" or weapon["category"] == "other" then
		--HOOK.writeDebugBase(ModuleName .. ": calculate_weapon_score " .. tostring(weapon["name"]) .. " is tech, other or fuelTanks, score " .. tostring(score))
        return 0  -- Score annullato
    end

	-- fuel 
	if weapon["category"] == "fuelTanks" then
		if longRange == true then
			score = score + 20
		else
			return 0  -- Score annullato
		end
	end

    -- Recupera la lista delle armi preferite per il tipo di missione
    local preferredWeapons = mission_payloadPref[missionType]

    -- Punteggio in base al tipo di missione e cat_detail
    if preferredWeapons then
        for _, preferredWeapon in ipairs(preferredWeapons) do
            if weapon["cat_detail"] == preferredWeapon then
                score = score + 100  -- Grande priorità per armi preferite
				foundPreferred = true
				--HOOK.writeDebugBase(ModuleName .. ": calculate_weapon_score " .. tostring(weapon["name"]) .. " is a preferred weapon type, score " .. tostring(score))
            end
        end
    end

    -- Assegna punteggi in base a "weightClass" per le bombe
    if weapon["cat_detail"] and mission_payloadPref[missionType] and missionIrl == "CAS" then
        if weapon["weightClass"] == "Heavy" then
            score = score + 10  -- Bombe pesanti hanno meno priorità in CAS
        elseif weapon["weightClass"] == "Medium" then
            score = score + 20  -- Bombe medie
        elseif weapon["weightClass"] == "Light" then
            score = score + 30  -- Bombe leggere hanno più priorità in CAS
        end
    elseif weapon["cat_detail"] and missionIrl ~= "CAS" then
        if weapon["weightClass"] == "Heavy" then
            score = score + 30  -- Bombe pesanti hanno più priorità
        elseif weapon["weightClass"] == "Medium" then
            score = score + 20  -- Bombe medie
        elseif weapon["weightClass"] == "Light" then
            score = score + 10  -- Bombe leggere
        end
    end
	
	-- improve scoring for guided bombs and missiles
	if weapon["cat_detail"] == "bombGuided" then
		score = score + 30  -- Bombe leggere
	end
	--HOOK.writeDebugBase(ModuleName .. ": calculate_weapon_score " .. tostring(weapon["name"]) .. " after weightclass check, score " .. tostring(score))

    -- Assegna un punteggio basato sull'età dell'armamento -- non funzionante, non si riesce a fare date sugli armamenti
    if weapon["year"] then
        local currentYear = 2030
        local ageDifference = currentYear - weapon["year"]
        -- Aggiunge 10 punti per ogni 5 anni più vicino al 2030
        score = score + math.floor((30 - ageDifference) / 5) * 10
		--HOOK.writeDebugBase(ModuleName .. ": calculate_weapon_score " .. tostring(weapon["name"]) .. " after year check, score " .. tostring(score))
    end

	if weapon["range"] then
		score = score + weapon["range"] / 1000  -- Maggiore range = punteggio più alto
		--HOOK.writeDebugBase(ModuleName .. ": calculate_weapon_score " .. tostring(weapon["name"]) .. " after range check, score " .. tostring(score))
	end

	if weapon["SeekerGen"] then
		score = score + weapon["SeekerGen"]*10  -- Maggiore generazione del seeker = punteggio più alto
		--HOOK.writeDebugBase(ModuleName .. ": calculate_weapon_score " .. tostring(weapon["name"]) .. " after seekerGen check, score " .. tostring(score))
	end

	if missionType == "CAP" or missionType == "Intercept" or missionType == "Fighter Sweep" then
		if weapon.srk then
			if weapon.srk == "Active" then
				score = score + 30  -- long range AA has priority
			end
			--HOOK.writeDebugBase(ModuleName .. ": calculate_weapon_score " .. tostring(weapon["name"]) .. " after seeker check for AA mission, score " .. tostring(score))
		end
	end

    return score, foundPreferred
end

function whAutoPopulateDepotsAndProduction(warehouse, mission)

	HOOK.writeDebugDetail(ModuleName .. ": whAutoPopulateDepotsAndRefineries starting")
	
	-- use unit Types for storage creation: Tank, Tank 2 and Tank 3 are fixed volumes. Ammo dump is ammo deposit, warehouse are fixed quantities
	-- for fuel: automatically set content by model using a static table that rely on tank tipe & volumes.
	-- for ammo: much more complex.. it sums the item content of EACH available ab wh, then multiply by 5.
	
	-- collect all stored items for airbases for each coalition
	local tblCoaAbStores = {}
	for abCat, abTbl in pairs(warehouse) do
		if abCat == "airports" then
			
			for abId, abData in pairs(abTbl) do
				if abData.unlimitedMunitions == false and abData.weapons and #abData.weapons > 0 then
					local tblWpnCount = {}
					for wId, wData in pairs(abData.weapons) do
						if wData.wsType and type(wData.wsType) == 'table' and type(wData.wsType[4]) == "number" then
							local a = wsTypeToString(wData.wsType)
							if tblWpnCount[a] then
								tblWpnCount[a] = tblWpnCount[a] + wData.initialAmount
							else
								tblWpnCount[a] = wData.initialAmount
							end
						end
					end

					local c = nil
					if abData.coalition then
						c = string.lower(abData.coalition)
				
					end

					if c then
						if tblCoaAbStores[c] then
							for lId, lVal in pairs(tblCoaAbStores[c]) do
								for xId, xVal in pairs(tblWpnCount) do
									if xId == lId then									
										tblCoaAbStores[c][lId] = lVal + xVal
									end
								end
							end
						else
							HOOK.writeDebugDetail(ModuleName .. ": tblCoaAbStores c not exist: " .. tostring(c))
							tblCoaAbStores[c] = tblWpnCount
						end
					end
				end
			end
		end
	end


	-- identify zeroized wh
	local stdWh = nil
	local warehouseZero = deepCopy(warehouse) -- copy the warehouse table to avoid modifying the original one
	for ztCat, ztData in pairs(warehouseZero) do			
		for zbId, zbData in pairs(ztData) do
			if zbData.unlimitedAircrafts == false and zbData.unlimitedFuel == false and zbData.unlimitedMunitions == false then
				
				-- ### zeroize wpn
				for _, wpnData in pairs(zbData.weapons) do
					wpnData.initialAmount = 0
				end
				
				-- ### zeroize acf
				for aCat, aTbl in pairs(zbData.aircrafts) do
					for aType, aData in pairs(aTbl) do
						aTbl[aType]["unlimited"] = false
						aTbl[aType]["initialAmount"] = 0
					end
				end	

				-- ### add the DynamicSpawn and the dynamicCargo
				zbData.dynamicSpawn 	= true

				zbData.dynamicCargo 	= true
				zbData.allowHotStart 	= false

				-- ### set base fuel to 10 tons
				zbData.jet_fuel.InitFuel = 0
				zbData.methanol_mixture.InitFuel = 0
				zbData.gasoline.InitFuel = 0
				zbData.diesel.InitFuel = 0

				stdWh = zbData

				HOOK.writeDebugDetail(ModuleName .. ": whAutoPopulateDepotsAndProduction identified limited wh")
				break
			end
		end
	end
	warehouseZero = nil

	if stdWh then
		for whCat, whTbl in pairs(warehouse) do
			if whCat == "warehouses" then
				for whId, whData in pairs(whTbl) do

					--local curWh 		= whData
					local coa 			= whData.coalition
					local ds 			= whData.dynamicSpawn
					local dc 			= whData.dynamicCargo
					local hs 			= whData.allowHotStart
					local typeWh 		= nil
					local catWh 		= nil

					local countAmmoWh	= 0

					-- identify what is the wh, looking only for statics and skipping any heliports and ships!
					for coalitionID,coalition in pairs(mission["coalition"]) do
						for countryID,country in pairs(coalition["country"]) do
							for attrID,attr in pairs(country) do
								if (type(attr)=="table") then
									if attrID == "static" then
										for groupID,group in pairs(attr["group"]) do
											if (group) then
												for unitID,unit in pairs(group["units"]) do	
													if tonumber(unit.unitId) == tonumber(whId) then		
														HOOK.writeDebugDetail(ModuleName .. ": whAutoPopulateDepotsAndProduction found wh in me file: " .. tostring(whId) .. ", type: " .. tostring(unit.type))				
														if unit.category == "Warehouses" then
															if unit.type == "Tank" or unit.type == "Tank 2" or unit.type == "Tank 3" then
																typeWh = unit.type
																catWh = "pol"
															elseif unit.type == ".Ammunition depot" or unit.type == "Warehouse" then
																typeWh = unit.type
																catWh = "ammo"
																countAmmoWh = countAmmoWh + 1
															end
														else
															HOOK.writeDebugDetail(ModuleName .. ": whAutoPopulateDepotsAndProduction found wh in me file not a warehouse object")				
														end
													end
												end
											end
										end
									end
								end
							end
						end
					end

					if typeWh and catWh then

						HOOK.writeDebugDetail(ModuleName .. ": whAutoPopulateDepotsAndProduction found typeWh: " .. tostring(typeWh) .. " whId: " .. tostring(whId))

						-- keep parameteres
						local curWh 				= deepCopy(stdWh) -- copy over the standard one
						curWh.coalition 	= coa
						curWh.dynamicSpawn	= ds
						curWh.dynamicCargo	= dc
						curWh.allowHotStart	= hs

						HOOK.writeDebugDetail(ModuleName .. ": whAutoPopulateDepotsAndProduction coa is " .. tostring(curWh.coalition))
						HOOK.writeDebugDetail(ModuleName .. ": whAutoPopulateDepotsAndProduction countAmmoWh is " .. tostring(countAmmoWh))

						if catWh == "pol" then
							HOOK.writeDebugDetail(ModuleName .. ": whAutoPopulateDepotsAndProduction pol start")
							if typeWh == "Tank" then
								curWh.jet_fuel.InitFuel = 2000
							elseif typeWh == "Tank 2" then
								curWh.jet_fuel.InitFuel = 750
							elseif typeWh == "Tank 3" then
								curWh.jet_fuel.InitFuel = 600
							end
							HOOK.writeDebugDetail(ModuleName .. ": whAutoPopulateDepotsAndProduction pol done")
						
						elseif catWh == "ammo" then
							HOOK.writeDebugDetail(ModuleName .. ": whAutoPopulateDepotsAndProduction ammo start")
							if typeWh == ".Ammunition depot" or typeWh == "Warehouse" then
								for _, wpnData in pairs(curWh.weapons) do
									local amount = nil
									if wpnData.wsType and type(wpnData.wsType) == 'table' and type(wpnData.wsType[4]) == "number" then
										local wCode = wsTypeToString(wpnData.wsType)
										
										
										if wCode then
											for c, cData in pairs(tblCoaAbStores) do
												if string.lower(c) == string.lower(curWh.coalition) then
													local a = cData[wCode]
													if a and type(a) == "number" then
														amount = math.floor(a*2/countAmmoWh) -- check this... 
													end
												end
											end
										end
									end

									if amount then
										--HOOK.writeDebugDetail(ModuleName .. ": whAutoPopulateDepotsAndProduction found wCode: " .. tostring(wCode) .. " amount: " .. tostring(amount))
										wpnData.initialAmount = amount
									else
										wpnData.initialAmount = 0
									end

								end
							end
							HOOK.writeDebugDetail(ModuleName .. ": whAutoPopulateDepotsAndProduction ammo done")
						end

						HOOK.writeDebugDetail(ModuleName .. ": whAutoPopulateDepotsAndProduction updating id: " .. tostring(whId) .. ", coa " .. tostring(curWh.coalition))
						whTbl[whId] = curWh

					end

				end
			end
		end
	else
		HOOK.writeDebugDetail(ModuleName .. ": whAutoPopulateDepotsAndProduction NOTidentified limited wh")
	end
	
end

function whGetHeliportsWarehouses(warehouse, mission, coa)


	HOOK.writeDebugDetail(ModuleName .. ": whGetHeliportsWarehouses started")
	local tblFARPs = {}
	if coa then
		local coaCorr = nil
		if coa == 2 then
			coaCorr = "blue"
		elseif coa == 1 then
			coaCorr = "red"
		elseif coa == 0 then
			coaCorr = "neutrals"
		end
	
		for whCat, whTbl in pairs(warehouse) do
			if whCat == "warehouses" then
				for whId, whData in pairs(whTbl) do
					if string.lower(whData.coalition) == string.lower(coaCorr) then
						-- identify what is the wh, looking only for statics and skipping any heliports and ships!
						for coalitionID,coalition in pairs(mission["coalition"]) do
							for countryID,country in pairs(coalition["country"]) do
								for attrID,attr in pairs(country) do
									if (type(attr)=="table") then
										if attrID == "static" then
											for groupID,group in pairs(attr["group"]) do
												if (group) then
													for unitID,unit in pairs(group["units"]) do	
														if tonumber(unit.unitId) == tonumber(whId) then						
															if unit.category == "Heliports" then
																HOOK.writeDebugDetail(ModuleName .. ": whGetHeliportsWarehouses; adding heliport: " .. tostring(unit.name))
																tblFARPs[#tblFARPs+1] = {id = unit.unitId, x = unit.x, y = unit.y, n = unit.name}
															end
														end
													end
												end
											end
										end
									end
								end
							end
						end
					end
				end
			end
		end
	end

	HOOK.writeDebugDetail(ModuleName .. ": whGetHeliportsWarehouses tblFARPs " .. tostring(#tblFARPs))
	if #tblFARPs > 0 then
		return tblFARPs
	end

end

function whAutoReset(warehouse, mission)

	HOOK.writeDebugDetail(ModuleName .. ": whAutoReset starting")

	local year = mission.date.Year

	for ztCat, ztData in pairs(warehouse) do			
		for zbId, zbData_old in pairs(ztData) do
			HOOK.writeDebugDetail(ModuleName .. ": whAutoReset; checking cat: " .. tostring(ztCat) .. ", zbId " .. tostring(zbId))
			
			local zbData = UTIL.deepCopy(zbData_old) -- copy the warehouse data to avoid modifying the original one
			--zbData.dynamicSpawn = true

			-- ### update fuel ###
			local totalfuel = 0
			if zbData.unlimitedAircrafts == false and zbData.unlimitedFuel == false then -- aircraft
				for aCat, aTbl in pairs(zbData.aircrafts) do
					for aType, aData in pairs(aTbl) do
						local fuelQty= nil
						local acfQty = aData.initialAmount
						if acfQty > 0 then
							for pType, pData in pairs(db_planes) do
								if aType == pType then
									fuelQty = pData.fuel
								end
							end 

							if fuelQty then
								totalfuel = totalfuel + (fuelQty*acfQty) * fuelMultiplier -- (means 5 times max fuel per single aircraft available)
							end
						end
					end
				end
				-- conversion in tons
				local newFuel = math.floor(totalfuel/1000)
				if newFuel > 5000 then
					newFuel = 5000
				end
				-- update value
				zbData.jet_fuel.InitFuel = newFuel
				HOOK.writeDebugDetail(ModuleName .. ": whAutoReset; cat: " .. tostring(ztCat) .. ", zbId " .. tostring(zbId) .. ", new jet fuel " .. tostring(newFuel))
			else
				HOOK.writeDebugDetail(ModuleName .. ": whAutoReset; cat: " .. tostring(ztCat) .. ", zbId " .. tostring(zbId) .. ", warehouse is set aircraft unlimited, so also fuel will be same")
				zbData.jet_fuel.InitFuel = 100
				zbData.unlimitedFuel = true
			end

			-- ### update ammo ###
			if zbData.unlimitedAircrafts == false and zbData.unlimitedMunitions == false then -- aircraft
				for aCat, aTbl in pairs(zbData.aircrafts) do
					for aType, aData in pairs(aTbl) do
						local acfQty  = aData.initialAmount
						 -- MODIFY
						if acfQty > 0 then
							for pType, pData in pairs(db_planes) do
								if aType == pType then
									for wId, wData in pairs(pData.weapons) do 

										local allow = true -- for future year implementation when possible

										if allow == true then
											local multiplier = 20
											for mCat, mNum in pairs(tblWhWpnMultiplier) do
												if mCat == wData.category then
													multiplier = mNum
												end
											end
											local expQty = multiplier * acfQty

											for _, wpnData in pairs(zbData.weapons) do
												if wpnData.wsType and type(wpnData.wsType) == 'table' and type(wpnData.wsType[4]) == "number" then
													local wpnString = wsTypeToString(wpnData.wsType)
													if wpnString == wId then
														wpnData.initialAmount = wpnData.initialAmount + expQty
														HOOK.writeDebugDetail(ModuleName .. ": whAutoReset; cat: " .. tostring(ztCat) .. ", zbId " .. tostring(zbId) .. ", wpnData.initialAmount " .. tostring(wpnData.initialAmount))
													end
												end
											end
										end
									end
								end
							end 
						end
					end
				end
			else
				HOOK.writeDebugDetail(ModuleName .. ": whAutoReset; cat: " .. tostring(ztCat) .. ", zbId " .. tostring(zbId) .. ", warehouse is set aircraft unlimited, so also ammo will be same")
				zbData.unlimitedMunitions = true
				zbData.weapons = {}
			end

			ztData[zbId] = zbData -- update the warehouse data with the modified one

		end
	end
end

--[[
function whAutoZero(warehouse, alsoAcf) -- this is used with mission "reset" to zeroize all the warehouses

	local acfZero = alsoAcf -- alsoAcf or false

	HOOK.writeDebugDetail(ModuleName .. ": whAutoZero starting, checking for valid limited wh")
	local stdAcf 	= {}
	local stdWpn 	= {}

	for ztCat, ztData in pairs(warehouse) do			
		for zbId, zbData in pairs(ztData) do
			if zbData.unlimitedAircrafts == false and zbData.unlimitedFuel == false and zbData.unlimitedMunitions == false then
				
				-- ### zeroize wpn
				for _, wpnData in pairs(zbData.weapons) do
					wpnData.initialAmount = 0
				end
				stdWpn = zbData.weapons
				
				-- ### zeroize acf
				if acfZero == true then
					for aCat, aTbl in pairs(zbData.aircrafts) do
						for aType, aData in pairs(aTbl) do
							aData.unlimited = false
							aData.initialAmount = 0
						end
					end	
					stdAcf = zbData.aircrafts
				end
				
				HOOK.writeDebugDetail(ModuleName .. ": whAutoZero identified limited wh")
				break
			end
		end
	end

	if stdAcf and stdWpn then
		HOOK.writeDebugDetail(ModuleName .. ": whAutoZero resetting everyone")
		for whCat, whData in pairs(warehouse) do			
			for whId, whxData in pairs(whData) do
				HOOK.writeDebugDetail(ModuleName .. ": whAutoZero; checking cat: " .. tostring(whCat) .. ", zbId " .. tostring(whId))
				
				-- resets unlimited
				whxData.unlimitedAircrafts = false
				whxData.unlimitedFuel = false
				whxData.unlimitedMunitions = false
				if acfZero == true then
					whxData.aircrafts 	= stdAcf
				end
				--whxData.aircrafts 	= stdAcf
				whxData.weapons 	= stdWpn
				whxData.jet_fuel.InitFuel = 10
				whxData.methanol_mixture.InitFuel = 0
				whxData.gasoline.InitFuel = 0
				whxData.diesel.InitFuel = 0

				-- make this optional?
				whxData.dynamicSpawn 	= true
				whxData.dynamicCargo 	= true
				whxData.allowHotStart 	= false

			end
		end
	else
		HOOK.writeDebugDetail(ModuleName .. ": whAutoZero not identified limited wh!")
		return false
	end
end
--]]--

function whAutoZero(warehouse) -- this is used with mission "reset" to zeroize all the warehouses

	HOOK.writeDebugDetail(ModuleName .. ": whAutoZero starting, checking for valid limited wh")
	local stdAcf 	= {}
	local stdWpn 	= {}

	-- gather the standard tables
	local warehouseOld = deepCopy(warehouse) -- keep a copy of the original warehouse
	for ztCat, ztData in pairs(warehouseOld) do			
		for zbId, zbData in pairs(ztData) do
			if zbData.unlimitedAircrafts == false and zbData.unlimitedFuel == false and zbData.unlimitedMunitions == false then
				
				-- ### zeroize wpn
				for _, wpnData in pairs(zbData.weapons) do
					wpnData.initialAmount = 0
				end
				stdWpn = zbData.weapons
				
				-- ### zeroize acf
				for aCat, aTbl in pairs(zbData.aircrafts) do
					for aType, aData in pairs(aTbl) do
						aData.unlimited = false
						aData.initialAmount = 0
					end
				end	
				stdAcf = zbData.aircrafts
				
				HOOK.writeDebugDetail(ModuleName .. ": whAutoZero identified limited wh")
				break
			end
		end
	end
	warehouseOld = nil

	if stdAcf and stdWpn then
		HOOK.writeDebugDetail(ModuleName .. ": whAutoZero resetting everyone")
		for whCat, whData in pairs(warehouse) do			
			for whId, whxData in pairs(whData) do
				HOOK.writeDebugDetail(ModuleName .. ": whAutoZero; checking cat: " .. tostring(whCat) .. ", zbId " .. tostring(whId))
				
				if whxData.unlimitedAircrafts == true then
					whxData.aircrafts = stdAcf
				else
					for aCat, aTbl in pairs(whxData.aircrafts) do
						for aType, aData in pairs(aTbl) do
							aData.unlimited = false
							if aData.initialAmount and aData.initialAmount == 100 then -- assume it's a standard DCS behavior
								HOOK.writeDebugDetail(ModuleName .. ": whAutoZero; aType: " .. tostring(aType) .. ", is qty 100, setting 0")
								aData.initialAmount = 0
							end
							--aData.initialAmount = 0
						end
					end	
				end
				
				whxData.weapons 	= stdWpn
				whxData.jet_fuel.InitFuel = 10
				whxData.methanol_mixture.InitFuel = 0
				whxData.gasoline.InitFuel = 0
				whxData.diesel.InitFuel = 0

				-- make this optional?
				if HOOK.DSMC_allowDynamicSpawn == true then -- this is used to allow dynamic spawn of aircrafts, so it is set to true
					whxData.dynamicSpawn 					= true
				end
				if HOOK.DSMC_allowDynamicCargo == true then -- this is used to allow dynamic cargo of aircrafts, so it is set to true
					whxData.dynamicCargo 					= true
				end
				whxData.allowHotStart 	= false

				-- resets unlimited
				whxData.unlimitedAircrafts = false
				whxData.unlimitedFuel = false
				whxData.unlimitedMunitions = false

			end
		end
	else
		HOOK.writeDebugDetail(ModuleName .. ": whAutoZero not identified limited wh!")
		return false
	end
end


function getWhRequirement(whTbl, cat, id, mission)

	HOOK.writeDebugDetail(ModuleName .. ": getWhRequirement, checking cat: " .. tostring(cat) .. ", id " .. tostring(id))
	local year = mission.date.Year

	local curWh = nil
	for whCat, whList in pairs(whTbl) do
		if whCat == cat then
			for whId, whData in pairs(whList) do
				if tonumber(whId) == tonumber(id) then
					curWh = whData
				end
			end
		end
	end
	
	if curWh.unlimitedAircrafts == false then
		local fuel = 0 
		local wpns = {}
		
		-- fuel evaluation
		if curWh.unlimitedFuel == false then
			local reqFuel = 0
			for aCat, aTbl in pairs(curWh.aircrafts) do
				for aType, aData in pairs(aTbl) do
					local fuelQty= nil
					local acfQty = aData.initialAmount
					if acfQty > 0 then
						for pType, pData in pairs(db_planes) do
							if aType == pType then
								fuelQty = pData.fuel
							end
						end 
						if fuelQty then
							reqFuel = reqFuel + (fuelQty*acfQty) * fuelMultiplier -- (means 5 times max fuel per single aircraft available)
						end
					end
				end
			end
				
			-- conversion in tons
			reqFuel = math.floor(reqFuel/1000)
			
			-- set max limits
			if reqFuel > 5000 then
				reqFuel = 5000
			end
			
			-- check difference
			fuel = reqFuel - curWh.jet_fuel.InitFuel
			HOOK.writeDebugDetail(ModuleName .. ": getWhRequirement; fuel " .. tostring(fuel))
			HOOK.writeDebugDetail(ModuleName .. ": getWhRequirement; reqFuel " .. tostring(reqFuel))
			HOOK.writeDebugDetail(ModuleName .. ": getWhRequirement; curWh.jet_fuel.InitFuel " .. tostring(curWh.jet_fuel.InitFuel))
			if fuel > 0 then
				HOOK.writeDebugDetail(ModuleName .. ": getWhRequirement; wh need fuel, request: " .. tostring(fuel))
			else
				fuel = 0
				HOOK.writeDebugDetail(ModuleName .. ": getWhRequirement; wh has sufficient fuel, request: " .. tostring(fuel))
			end
		else
			HOOK.writeDebugDetail(ModuleName .. ": getWhRequirement; unlimitedFuel: " .. tostring(curWh.unlimitedFuel))
		end
		
		-- wpns evaluation
		if curWh.unlimitedMunitions == false then
			local db_planesCopy = deepCopy(db_planes)
			
			local acfTbl = {}
			for aCat, aTbl in pairs(curWh.aircrafts) do
				for aType, aData in pairs(aTbl) do
					local acfQty  = aData.initialAmount
					if acfQty > 0 then
						acfTbl[aType] = {amount = acfQty}
					end
				end
			end

			-- reduce db_planes size to speed up
			for kType, kData in pairs(db_planesCopy) do
				if acfTbl[kType] then
					acfTbl[kType].weapons = kData.weapons
				end
			end

			-- loops weapons
			for _, wpnData in pairs(curWh.weapons) do


				local wpnString = nil
				if wpnData.wsType and type(wpnData.wsType) == 'table' and type(wpnData.wsType[4]) == "number" then
					wpnString = wsTypeToString(wpnData.wsType)
				end
				local required = 0
				local wpnUnique = nil
				local wpnName = nil

				-- cycle any airplane who use that wpn
				if wpnString then
					for pType, pData in pairs(acfTbl) do
						for wId, wData in pairs(pData.weapons) do 
							if wpnString == wId then

								wpnUnique = wData.unique
								wpnName = wData.name

								-- check year restriction
								local allow = false
								if db_years[wpnUnique] then
									if year >= db_years[wpnUnique]["ALL"]["in_service"] then
										allow = true
									else
										HOOK.writeDebugDetail(ModuleName .. ": getWhRequirement; weapons not yet created: " .. tostring(wpnUnique))
									end
								end

								if allow == true then
									-- define multiplier and totals
									local multiplier = 1
									for mCat, mNum in pairs(tblWhWpnMultiplier) do
										if mCat == wData.category then
											multiplier = mNum
										end
									end

									HOOK.writeDebugDetail(ModuleName .. ": getWhRequirement; found wpn: " .. tostring(wpnName) .. " for " .. tostring(pType))
									required = required + multiplier * pData.amount							
								end
							end
						end
					end
				end

				if required > 0 then
					if wpns[wpnUnique] then
						local cur = wpns[wpnUnique].num
						wpns[wpnUnique].num = cur + required
					else
						wpns[wpnUnique] = {name = wpnName, num = required}
					end
				end
			end
		else
			HOOK.writeDebugDetail(ModuleName .. ": getWhRequirement; unlimitedMunitions: " .. tostring(curWh.unlimitedMunitions))
		end		
	
		return fuel, wpns
	
	else
		HOOK.writeDebugDetail(ModuleName .. ": getWhRequirement; cat: " .. tostring(cat) .. ", id " .. tostring(id) .. " is unlimited for acf. No requirement possibile")
		return nil, nil
	end
end

-- #### UNITS DATA INFO UTILITIES

function getUnitData()
	local t = {}
	for dbId, dbData in pairs(ME_DB) do
		if dbId == "car_by_name" then -- "unit_by_type"
			for uType, uData in pairs(dbData) do
				local tr = nil
				local tr_min
				local dt = nil
				local sp = nil
				local ir = nil
				local at = nil
				local ty = nil
				for cId, cData in pairs(uData) do
					if cId == "ThreatRange" then
						tr = cData
					elseif cId == "ThreatRangeMin" then
						tr_min = cData						
					elseif cId == "DetectionRange" then
						dt = cData
					elseif cId == "IR_emission_coeff" then
						ir = cData
					elseif cId == "attribute" then
						at = cData
					elseif cId == "type" then
						ty = cData
					end
				end
				if ty then -- remove for older db
					if tr or dt or ir or at then
						t[ty] = {detection = dt, threat = tr, threatmin = tr_min, irsignature = ir, attr = at} -- t[uType] = 
					end
				end
			end
		end
	end

	return t
end

function populateStandardPlaneTypes(db)
	
	-- reset
	standardPlaneTypes = {}
	standardHeloTypes = {}
	local db_pl = {}
	local db_he = {}
	for dbId, dbData in pairs(db) do
		if dbId == "helicopter_by_type" then
			db_he = dbData
		elseif dbId == "plane_by_type" then
			db_pl = dbData
		end
	end

	-- helos
	for aId, aData in pairs(db_he) do
		local p = {}
		p.type = aId
		p.payload = {}
		p.payload.pylons = {}
		p.payload.chaff = nil		
		p.payload.flare = nil
		p.payload.fuel = "0"

		p.ropeLength = 15
		p.hardpoint_racks = nil
		if aData.HardpointRacksArg then
			p.hardpoint_racks = true
		end

		if aData.ammo_type_default then
			p.payload.ammo_type = aData.ammo_type_default
		end

		if aData.M_fuel_max then
			p.payload.fuel = aData.M_fuel_max
		end

		p.payload.gun = nil
		if aData.Guns and #aData.Guns > 0 then
			for gId, gData in pairs(aData.Guns) do
				if gId == 1 then
					p.payload.gun = gData.supply.count
				end
			end
		end

		if aData.passivCounterm then
			if aData.passivCounterm.chaff then
				p.payload.chaff = aData.passivCounterm.chaff.default
			end
			if aData.passivCounterm.flare then
				p.payload.flare = aData.passivCounterm.flare.default
			end
		end

		standardHeloTypes[aId] = p
	end

	-- planes
	for aId, aData in pairs(db_pl) do

		local p = {}
		p.type = aId
		p.payload = {}
		p.payload.pylons = {}
		p.payload.chaff = nil		
		p.payload.flare = nil
		p.payload.fuel = "0"

		

		if aData.ammo_type_default then
			p.payload.ammo_type = aData.ammo_type_default
		end

		p.payload.gun = nil
		if aData.Guns and #aData.Guns > 0 then
			for gId, gData in pairs(aData.Guns) do
				if gId == 1 then
					p.payload.gun = gData.supply.count
				end
			end
		end

		if aData.passivCounterm then
			if aData.passivCounterm.chaff then
				p.payload.chaff = aData.passivCounterm.chaff.default
			end
			if aData.passivCounterm.flare then
				p.payload.flare = aData.passivCounterm.flare.default
			end
		end

		standardPlaneTypes[aId] = p
	end

end

-- #### CAMPAIGN BUILD UTILITIES, MANUAL CONTROLLED ####

function exportWpnDb()
	
	DSMC_wpnDB = {version = _G._APP_VERSION, database = {}}
	local dbWpn = {}
	
	
	HOOK.writeDebugDetail(ModuleName .. ": createdbWpn, launched")
	for uniID, uniData in pairs(resource_by_unique_name) do
		local wsTable = uniData.wsTypeOfWeapon or uniData.ws_type
		if wsTable then
			if type(wsTable) == "table" then
				if #wsTable == 4 then
					if wsTable and type(wsTable) == 'table' and type(wsTable[4]) == "number" then
						local wsString = wsTypeToString(wsTable)	
						--HOOK.writeDebugDetail(ModuleName .. ": createdbWpn, wsString for  " .. tostring(uniID).. " is " .. tostring(wsString))
						dbWpn[#dbWpn+1] = {unique = uniID, name = uniData.name, wsData = wsString, dis_name = uniData.display_name}
					end
				end
			end
		end
	end

	for dbId, dbData in pairs(ME_DB) do
		if dbId == "unit_by_type" then
			for uType, uData in pairs(dbData) do

				local checkPlaneHelo = false

				for cId, cData in pairs(uData) do
					if cId == "attribute" then
						for aId, aData in pairs(cData) do
							if aData == "Planes" or aData == "Helicopters" then
								checkPlaneHelo = true
							end
						end
					end
				end

				if checkPlaneHelo == true then
					
					HOOK.writeDebugBase(ModuleName .. ": exportWpnDb, adding data for: " .. tostring(uType))

					DSMC_wpnDB.database[uType] = {}
					local tempData = {}

					-- fuel parameter
					if uData.MaxFuelWeight then
						tempData.MaxFuelWeight = tonumber(uData.MaxFuelWeight)
						HOOK.writeDebugBase(ModuleName .. ": exportWpnDb, adding fuel: " .. tostring(tempData.MaxFuelWeight))
					end

					tempData.weapons = {}

					if uData.Pylons then
						--local Piloni = {}
						for pId, pData in pairs(uData.Pylons) do
							if pData.Launchers then
								for lId, lData in pairs(pData.Launchers) do
									if lData.CLSID then
										--HOOK.writeDebugBase(ModuleName .. ": exportWpnDb, pylon CLSID checked")
										for dbId, dbData in pairs(ME_DB) do
											if dbId == "category_by_weapon_CLSID" then
												for cId, cData in pairs(dbData) do
													if cData.Launchers then
														for wId, wData in pairs(cData.Launchers) do												
															if wData.CLSID then
																--HOOK.writeDebugBase(ModuleName .. ": exportWpnDb, weapon CLSID checked")
																if tostring(wData.CLSID) == tostring(lData.CLSID) then
																	--HOOK.writeDebugBase(ModuleName .. ": exportWpnDb, weapon CLSID found!")
																	--HOOK.writeDebugDetail(ModuleName .. ": x3")
																	--local attrTbl 	= wData.attribute
																	local wsData 	= wData.wsTypeOfWeapon or wData.attribute
																	local wsId		= nil
																	local wpnName 	= wData.displayName
																	local wsString  = nil
																	if type(wsData) == "string" then
																		for hId, hData in pairs(dbWpn) do
																			if hData.unique == wsData then
																				wpnName = hData.dis_name
																				wsString = hData.wsData
																			end
																		end
																		wsId = wsData
																		
																	else
																		if wsData and type(wsData) == 'table' and type(wsData[4]) == "number" then
																		
																			--HOOK.writeDebugBase(ModuleName .. ": exportWpnDb, wsId is a table")
																			local wsStr = wsTypeToString(wsData)
																			--HOOK.writeDebugBase(ModuleName .. ": exportWpnDb, wsStr " .. tostring(wsStr))
																			for hId, hData in pairs(dbWpn) do
																				if hData.wsData == wsStr then
																					--HOOK.writeDebugBase(ModuleName .. ": exportWpnDb, found in dbWpn")
																					wsId = hData.unique
																					--HOOK.writeDebugBase(ModuleName .. ": exportWpnDb, wsId " .. tostring(wsId))
																					wpnName = hData.dis_name
																					wsString = hData.wsData
																				end
																			end
																		end
																	end

																	--HOOK.writeDebugBase(ModuleName .. ": exportWpnDb, wsId " .. tostring(wsId))
																	--HOOK.writeDebugBase(ModuleName .. ": exportWpnDb, wpnName " .. tostring(wpnName))

																	--check if there
																	local checkadd = true
																	for xId, xData in pairs(tempData.weapons) do
																		if xData.wsUnique == wsId then
																			checkadd = false
																		end
																	end

																	if checkadd == true then
																		HOOK.writeDebugBase(ModuleName .. ": exportWpnDb, adding weapon: " .. tostring(wpnName))
																		tempData.weapons[#tempData.weapons+1] = {name = wpnName, wsUnique = wsId, wsStr = wsString}
																	end
																end
															end
														end
													end
												end
											end
										end


									end
								end
							end
						end
					end

					DSMC_wpnDB.database[uType] = tempData
					tempData = nil

				end
			end
		end
	end
	HOOK.writeDebugBase(ModuleName .. ": exportWpnDb cycle done")
	saveTable("DSMC_wpnDB", DSMC_wpnDB, HOOK.DSMCdirectory, "int")
end
--]]--

function deepCopy(object)
    local lookup_table = {}
	local function _copy(object)
		if type(object) ~= "table" then
			return object
		elseif lookup_table[object] then
			return lookup_table[object]
		end
		local new_table = {}
		lookup_table[object] = new_table
		for index, value in pairs(object) do
			new_table[_copy(index)] = _copy(value)
		end
		return setmetatable(new_table, getmetatable(object))
	end
	return _copy(object)
end

function addFARPwhBase(unitId, coa, wh, voidIt) -- usato da SPWN

	local defaultWhTbl = {
		["gasoline"] = 
		{
			["InitFuel"] = 10,
		}, -- end of ["gasoline"]
		["unlimitedMunitions"] = true,
		["dynamicSpawn"] = true,
		["allowHotStart"] = false,
		["dynamicCargo"] = true,
		["methanol_mixture"] = 
		{
			["InitFuel"] = 10,
		}, -- end of ["methanol_mixture"]
		["OperatingLevel_Air"] = 1,
		["diesel"] = 
		{
			["InitFuel"] = 10,
		}, -- end of ["diesel"]
		["speed"] = 1,
		["size"] = 1,
		["periodicity"] = 1000,
		["suppliers"] = 
		{
		}, -- end of ["suppliers"]
		["coalition"] = coa,
		["jet_fuel"] = 
		{
			["InitFuel"] = 10,
		}, -- end of ["jet_fuel"]
		["OperatingLevel_Eqp"] = 1,
		["unlimitedFuel"] = true,
		["aircrafts"] = 
		{
		}, -- end of ["aircrafts"]
		["weapons"] = 
		{
		}, -- end of ["weapons"]
		["OperatingLevel_Fuel"] = 1,
		["unlimitedAircrafts"] = true,
	}

	HOOK.writeDebugDetail(ModuleName .. ": addFARPwhBase default warehouse, all void but unlimited, created")

	local toZero = nil
	if voidIt then
		for ztId, ztData in pairs(wh) do			
			for zbId, zbData in pairs(ztData) do
				--HOOK.writeDebugDetail(ModuleName .. ": addFARPwhBase c2")
				if zbData.unlimitedMunitions == false and zbData.unlimitedAircrafts == false and zbData.unlimitedFuel == false then	
					toZero = zbData
					HOOK.writeDebugDetail(ModuleName .. ": addFARPwhBase found a fully not limited warehouse to void")
					--break
				end
			end
		end

		if toZero then
			-- zero weapons
			HOOK.writeDebugDetail(ModuleName .. ": addFARPwhBase: zeroing weapons ")
			for wId, wData in pairs(toZero.weapons) do
				wData.initialAmount = 0
			end

			-- zero aircraft
			HOOK.writeDebugDetail(ModuleName .. ": addFARPwhBase: zeroing aircraft")
			for aTy, aTyData in pairs(toZero.aircrafts) do
				for aId, aData in pairs(aTyData) do
					aData.initialAmount = 0
				end
			end	
			
			-- zero fuel
			toZero.gasoline.InitFuel 			= 0
			toZero.diesel.InitFuel 				= 0
			toZero.methanol_mixture.InitFuel 	= 0
			toZero.jet_fuel.InitFuel 			= 0

			-- reset parameters
			toZero.unlimitedMunitions  			= false
			toZero.unlimitedFuel				= false
			toZero.unlimitedAircrafts			= false

			-- reset others
			toZero.OperatingLevel_Air			= 1
			toZero.OperatingLevel_Eqp			= 1
			toZero.OperatingLevel_Fuel			= 1
			toZero.speed						= 1
			toZero.size							= 1
			toZero.periodicity					= 1000
			toZero.suppliers					= {}
			toZero.dynamicSpawn 				= true
			toZero.allowHotStart 				= false
			toZero.dynamicCargo 				= true
			
			defaultWhTbl 						= toZero

			HOOK.writeDebugDetail(ModuleName .. ": addFARPwhBase: warehouse has been set to all 0, id: " .. tostring(unitId))
		else
			HOOK.writeDebugBase(ModuleName .. ": addFARPwhBase: no zero wh available: cannot reset the FARP wh!")
		end
	end

	tblFARP[unitId] = defaultWhTbl
	HOOK.writeDebugDetail(ModuleName .. ": addFARPwhBase: added entry to tblFARP, id: " .. tostring(unitId))
end

function addFARPwh(wh) -- usato da SAVE
	if tblFARP then
		HOOK.writeDebugDetail(ModuleName .. ": addFARPwh start!")
		for _id, _FARPdata in pairs(tblFARP) do
			HOOK.writeDebugDetail(ModuleName .. ": checking id: " .. tostring(_id))
			wh["warehouses"][tonumber(_id)] = _FARPdata
			HOOK.writeDebugDetail(ModuleName .. ": addFARPwh adding warehouse entry for id: " .. tostring(_id))
		end
		tblFARP = {}
		HOOK.writeDebugDetail(ModuleName .. ": addFARPwh done")
		return wh
	end
	HOOK.writeDebugDetail(ModuleName .. ": addFARPwh done")
end

function makeWhZero(whData, whTbl, base_qty) -- used in whRestart
	local zWpn = nil
	local zAcf = nil
	for ztId, ztData in pairs(whTbl) do			
		for zbId, zbData in pairs(ztData) do
			if zbData.unlimitedMunitions == false and zbData.unlimitedAircrafts == false then

				HOOK.writeDebugDetail(ModuleName .. ": makeWhZero: found limited base")

				-- zero weapons
				for wId, wData in pairs(zbData.weapons) do
					wData.initialAmount = base_qty or 0
				end
				zWpn = zbData.weapons

				-- zero aircraft
				HOOK.writeDebugDetail(ModuleName .. ": makeWhZero: zeroing aircraft also")
				for aTy, aTyData in pairs(zbData.aircrafts) do
					for aId, aData in pairs(aTyData) do
						aData.initialAmount = base_qty or 0
					end
				end	
				zAcf = zbData.aircrafts
				HOOK.writeDebugDetail(ModuleName .. ": makeWhZero: reset complete")

				break
			end
		end
	end
	
	if zAcf and zWpn then
		bData = whData

		-- zero fuel
		bData.gasoline.InitFuel 			= base_qty or 0
		bData.diesel.InitFuel 				= base_qty or 0
		bData.methanol_mixture.InitFuel 	= base_qty or 0
		bData.jet_fuel.InitFuel 			= base_qty or 0

		-- reset parameters
		bData.unlimitedMunitions  			= false
		bData.unlimitedFuel					= false
		bData.unlimitedAircrafts			= false

		-- reset others
		bData.OperatingLevel_Air			= 1
		bData.OperatingLevel_Eqp			= 1
		bData.OperatingLevel_Fuel			= 1
		bData.speed							= 1
		bData.size							= 200
		bData.periodicity					= 1000
		bData.suppliers						= {}				

		-- reset weapons & aircrafts
		bData.weapons = zWpn
		bData.aircrafts = zAcf

		return bData

	else
		HOOK.writeDebugDetail(ModuleName .. ": makeWhZero: zTbl not identified")
	end

end

function getZeroedAirbase(whTbl) -- used here and in SAVE
	local zWpn = nil
	local zAcf = nil
	for ztId, ztData in pairs(whTbl) do			
		for zbId, zbData in pairs(ztData) do
			if zbData.unlimitedMunitions == false and zbData.unlimitedAircrafts == false then

				HOOK.writeDebugDetail(ModuleName .. ": zeroWarehouse: found limited base")

				-- zero weapons
				for wId, wData in pairs(zbData.weapons) do
					wData.initialAmount = 0
				end
				zWpn = zbData.weapons

				-- zero aircraft
				HOOK.writeDebugDetail(ModuleName .. ": zeroWarehouse: zeroing aircraft also")
				for aTy, aTyData in pairs(zbData.aircrafts) do
					for aId, aData in pairs(aTyData) do
						aData.initialAmount = 0
					end
				end	
				zAcf = zbData.aircrafts
				HOOK.writeDebugDetail(ModuleName .. ": zeroWarehouse: reset complete")

				break
			end
		end
	end
	
	if zAcf and zWpn then
		for tId, tData in pairs(whTbl) do			
			for bId, bData in pairs(tData) do
				
				
				-- zero fuel
				bData.gasoline.InitFuel 			= 0
				bData.diesel.InitFuel 				= 0
				bData.methanol_mixture.InitFuel 	= 0
				bData.jet_fuel.InitFuel 			= 0

				-- reset parameters
				bData.unlimitedMunitions  			= false
				bData.unlimitedFuel					= false
				bData.unlimitedAircrafts			= false

				-- reset others
				bData.OperatingLevel_Air			= 1
				bData.OperatingLevel_Eqp			= 1
				bData.OperatingLevel_Fuel			= 1
				bData.speed							= 1
				bData.size							= 200
				bData.periodicity					= 1000
				bData.suppliers					= {}				

				-- reset weapons & aircrafts
				bData.weapons = zWpn
				bData.aircrafts = zAcf

			end
		end
	else
		HOOK.writeDebugDetail(ModuleName .. ": zeroWarehouse: zTbl not identified")
	end
end

local wpnMultiplier = 1 
function setWeaponsAndFuel(whData, wpnDb)
	if whData.jet_fuel.InitFuel and whData.aircrafts.helicopters and whData.aircrafts.planes and table.getn(whData.weapons) > 0 then
		local fuelTot = 0
		for aCat, aIndex in pairs(whData.aircrafts) do
			for aType, aData in pairs(aIndex) do
				local acfQuantity = aData.initialAmount
				if acfQuantity > 0 then
					for bType, bData in pairs(wpnDb) do
						if aType == bType then
							if bData.fuel then
								if type(bData.fuel) == "number" then
									fuelTot = fuelTot + (bData.fuel * wpnMultiplier * acfQuantity)/1000
									HOOK.writeDebugDetail(ModuleName .. ": fuel updated")
								end
							end
							
							if bData.pylons then
								for wId, wData in pairs(whData.weapons) do
									if wData.wsType and type(wData.wsType) == 'table' and type(wData.wsType[4]) == "number" then
										local wString = wsTypeToString(wData.wsType)
										for waId, waData in pairs(bData.pylons) do
											local waString = "none"
											local atString = "none"
											
											if waData.wsStr then
												waString = wsTypeToString(waData.wsStr)
											end
											if waData.atStr then
												atString = wsTypeToString(waData.atStr)
											end

											local check_ws = false
											if wString == waString then
												wData.initialAmount = wData.initialAmount + waData.num * wpnMultiplier * acfQuantity
												HOOK.writeDebugDetail(ModuleName .. ": wpn updated using waString")
												check_ws = true
											end
	
											if check_ws == false then
												if wString == atString then
													wData.initialAmount = wData.initialAmount + waData.num * wpnMultiplier * acfQuantity
													HOOK.writeDebugDetail(ModuleName .. ": wpn updated using atString")
												end
											end
										end	
									end
								end
							end
						end
					end
				end
			end
		end

		whData.jet_fuel.InitFuel = fuelTot

		return whData
	else
		HOOK.writeDebugDetail(ModuleName .. ": setWeaponsAndFuel, error on data format, missing correct structure")
	end
end

local depositMultiplier = 5
function whRestart(warehouse, airbases, mission)
	local supplynet = {deposit = {}, airports = {}, farps  = {}}

	-- this will make unlimited wh void
	local stepDone = false
	for hCat, hIndex in pairs(warehouse) do
		for hId, hData in pairs(hIndex) do
			if hData.unlimitedMunitions == true or hData.unlimitedAircrafts == true or hData.unlimitedFuel == true then
				local voidTable = makeWhZero(hData, warehouse)
				hId = voidTable
			end
		end
	end

	-- this will auto-add weapons & fuel to airports & FARP
	for hCat, hIndex in pairs(warehouse) do
		if hCat == "airports" then
			for hId, hData in pairs(hIndex) do
				for aId, aData in pairs(airbases) do
					if aData.desc.attributes.Airfields then
						if tonumber(hId) == tonumber(aData.id) then
							HOOK.writeDebugDetail(ModuleName .. ": found airbase, id: " .. tostring(aData.id) .. ", name: " .. tostring(aData.desc.displayName))		
							local update = setWeaponsAndFuel(hData, xEnv.wpnDB)
							--dumpTable("update.lua", update)
							hIndex[hId] = update
							HOOK.writeDebugDetail(ModuleName .. ": airbase, id: " .. tostring(aData.id) .. " reset done")
							supplynet.airports[#supplynet.airports+1] = {Id = hId, type = hCat}
						end
					end
				end
			end
		elseif hCat == "warehouses" then
			for hId, hData in pairs(hIndex) do
				for aId, aData in pairs(airbases) do
					if not aData.desc.attributes.Airfields then
						if tonumber(hId) == tonumber(aData.id) then
							HOOK.writeDebugDetail(ModuleName .. ": found helipad or ship, id: " .. tostring(aData.id) .. ", name: " .. tostring(aData.desc.displayName))		
							local update = setWeaponsAndFuel(hData, xEnv.wpnDB)
							hIndex[hId] = update
							HOOK.writeDebugDetail(ModuleName .. ": helipad or ship, id: " .. tostring(aData.id) .. " reset done")
							if not aData.desc.attributes.AircraftCarrier then
								supplynet.farps[#supplynet.farps+1] = {Id = hId, type = hCat}
							end
						end
					end
				end
			end
		end
	end
	
	-- this will calculate the total amount of any resources in any coalition
	local WhTotals = { blue = {weapons = {}, fuel = 0} , red = {weapons = {}, fuel = 0} , neutrals = {weapons = {}, fuel = 0}}
	for hCat, hIndex in pairs(warehouse) do
		for hId, hData in pairs(hIndex) do
			for coa, coaData in pairs(WhTotals) do
				if string.lower(hData.coalition) == string.lower(coa) then
					if hData.jet_fuel.InitFuel then
						if hData.jet_fuel.InitFuel > 0 then
							coaData.fuel = coaData.fuel + hData.jet_fuel.InitFuel * depositMultiplier
						end
					end

					for wId, wData in pairs(hData.weapons) do
						if wData.initialAmount > 0 then
							if wData.wsType and type(wData.wsType) == 'table' and type(wData.wsType[4]) == "number" then
								local ws1 = wsTypeToString(wData.wsType)
								if table.getn(coaData.weapons) > 0 then
									local isThere = false
									for uId, uData in pairs(coaData.weapons) do
										local ws2 = wsTypeToString(uData.wsType)
										if ws1 == ws2 then
											uData.initialAmount = uData.initialAmount + wData.initialAmount * depositMultiplier
											isThere = true
										end
									end

									if isThere == false then
										coaData.weapons[#coaData.weapons+1] = {wsType = wData.wsType, initialAmount = wData.initialAmount * depositMultiplier }
									end
								else
									coaData.weapons[#coaData.weapons+1] = {wsType = wData.wsType, initialAmount = wData.initialAmount * depositMultiplier }
								end
							end
						end
					end
				end
			end
		end
	end
	--dumpTable("WhTotals.lua", WhTotals) 
	--dumpTable("whnuovo_c.lua", warehouse)

	-- this will automatically populate stock warehouses as deposit
	for hCat, hIndex in pairs(warehouse) do
		if hCat == "warehouses" then
			for bId, bData in pairs(hIndex) do
				HOOK.writeDebugDetail(ModuleName .. ": checking id: " .. tostring(bId))
				for _coalitionName, _coalitionData in pairs(mission.coalition) do
					if type(_coalitionData) == 'table' then
						if _coalitionData.country then --there is a country table
							for _, _countryData in pairs(_coalitionData.country) do
					
								if type(_countryData) == 'table' then
									for _objectTypeName, _objectTypeData in pairs(_countryData) do
										if _objectTypeName == "static" then
											HOOK.writeDebugDetail(ModuleName .. ": static found")
											if ((type(_objectTypeData) == 'table')
													and _objectTypeData.group
													and (type(_objectTypeData.group) == 'table')
													and (#_objectTypeData.group > 0)) then
					
												for _groupId, _group in pairs(_objectTypeData.group) do
													if _group and _group.units and type(_group.units) == 'table' then
														for _unitNum, _unit in pairs(_group.units) do
															HOOK.writeDebugDetail(ModuleName .. ": _unit.category: " .. tostring(_unit.category))			
															if _unit.category == "Warehouses" then
																HOOK.writeDebugDetail(ModuleName .. ": _unit.unitId: " .. tostring(_unit.unitId) .. ", bId: " .. tostring(bId))
																if tonumber(_unit.unitId) == tonumber(bId) then
																	HOOK.writeDebugDetail(ModuleName .. ": found warehouse object, id: " .. tostring(_unit.unitId) .. ", type: " .. tostring(_unit.type))		

																	if _unit.type == "Tank" or _unit.type == "Tank2" or _unit.type == "Tank3" then
																		-- zero fuel
																		bData.gasoline.InitFuel 			= 0
																		bData.diesel.InitFuel 				= 0
																		bData.methanol_mixture.InitFuel 	= 0
																		bData.jet_fuel.InitFuel 			= 3000

																		-- reset parameters
																		bData.unlimitedMunitions  			= false
																		bData.unlimitedFuel					= false
																		bData.unlimitedAircrafts			= false

																		-- reset others
																		bData.OperatingLevel_Air			= 1
																		bData.OperatingLevel_Eqp			= 1
																		bData.OperatingLevel_Fuel			= 1
																		bData.speed							= 1
																		bData.size							= 200
																		bData.periodicity					= 1000
																		bData.suppliers						= {}				

																		-- reset weapons & aircrafts
																		--bData.weapons 					= {}
																		--bData.aircrafts 					= {}
																		
																		supplynet.deposit[#supplynet.deposit+1] = {Id = bId, type = hCat}

																	elseif _unit.type == ".Ammunition depot" or _unit.type == "Warehouse" then
																		-- zero fuel
																		bData.gasoline.InitFuel 			= 0
																		bData.diesel.InitFuel 				= 0
																		bData.methanol_mixture.InitFuel 	= 0
																		bData.jet_fuel.InitFuel 			= 0

																		-- reset parameters
																		bData.unlimitedMunitions  			= false
																		bData.unlimitedFuel					= false
																		bData.unlimitedAircrafts			= false

																		-- reset others
																		bData.OperatingLevel_Air			= 1
																		bData.OperatingLevel_Eqp			= 1
																		bData.OperatingLevel_Fuel			= 1
																		bData.speed							= 1
																		bData.size							= 200
																		bData.periodicity					= 1000
																		bData.suppliers						= {}				

																		-- reset weapons & aircrafts
																		--HOOK.writeDebugDetail(ModuleName .. ": f1")
																		for wId, wData in pairs(bData.weapons) do
																			local ws1 = nil		
																			if wData.wsType and type(wData.wsType) == 'table' and type(wData.wsType[4]) == "number" then
																				ws1 = wsTypeToString(wData.wsType)	
																			end
																			if ws1 then
																				for coa, coaData in pairs(WhTotals) do
																					if string.lower(coa) == string.lower(_coalitionName) then
																						--HOOK.writeDebugDetail(ModuleName .. ": f2")
																						if table.getn(coaData.weapons) > 0 then
																							for xId, xData in pairs(coaData.weapons) do
																								local ws2 = nil
																								if xData.wsType and type(xData.wsType) == 'table' and type(xData.wsType[4]) == "number" then
																									ws2 = wsTypeToString(xData.wsType)
																								end

																								if ws1 == ws2 then
																									HOOK.writeDebugDetail(ModuleName .. " xData.initialAmount: " .. tostring(xData.initialAmount))
																									bData.weapons[wId] = xData
																									--wData.InitialAmount = xData.InitialAmount
																								end																						
																							end																						
																						end
																					end
																				end
																			end
																		end

																		supplynet.deposit[#supplynet.deposit+1] = {Id = bId, type = hCat}
																	end
																end
															end
														end
													end
												end
											end
										end
									end
								end
							end
						end
					end
				end
			end
		end
	end

	--dumpTable("supplynet.lua", supplynet)
	--dumpTable("whnuovo_d.lua", warehouse)

	-- create the supply net
	HOOK.writeDebugDetail(ModuleName .. " creating supply net")
	for hCat, hIndex in pairs(warehouse) do
		if hCat == "airports" then
			for hId, hData in pairs(hIndex) do
				if hData.suppliers then		
					for sCat, sIndex in pairs(supplynet) do
						if sCat == "deposit" or sCat == "airports" then
							for sId, sData in pairs(sIndex) do
								if tonumber(sData.Id) ~= tonumber(hId) then
									hData.suppliers[#hData.suppliers+1] = sData
								end
							end
						end
					end
				end
			end
		elseif hCat == "warehouses" then
			HOOK.writeDebugDetail(ModuleName .. " b1")
			for hId, hData in pairs(hIndex) do
				--HOOK.writeDebugDetail(ModuleName .. " checking: " .. tostring(hId))
				if hData.suppliers then		
					--HOOK.writeDebugDetail(ModuleName .. " b1a")
					local isFARP = false
					
					for sCat, sIndex in pairs(supplynet) do
						if sCat == "farps"then
							--HOOK.writeDebugDetail(ModuleName .. " b1b")
							if table.getn(sIndex) > 0 then
								--HOOK.writeDebugDetail(ModuleName .. " b1c")
								for sId, sData in pairs(sIndex) do
									--HOOK.writeDebugDetail(ModuleName .. " sData.Id: " .. tostring(sData.Id) .. ", hId: " .. tostring(hId))
									if tostring(sData.Id) == tostring(hId) then
										--HOOK.writeDebugDetail(ModuleName .. " b2")
										isFARP = true
									end
								end
							end
						end
					end

					if isFARP == true then
						HOOK.writeDebugDetail(ModuleName .. " b3")
						for sCat, sIndex in pairs(supplynet) do
							if sCat == "deposit" or sCat == "airports" then
								for sId, sData in pairs(sIndex) do
									if tonumber(sData.Id) ~= tonumber(hId) then
										--HOOK.writeDebugDetail(ModuleName .. " b4")
										hData.suppliers[#hData.suppliers+1] = sData
									end
								end
							end
						end
					end

					--HOOK.writeDebugDetail(ModuleName .. " c1")
				end
				--HOOK.writeDebugDetail(ModuleName .. " c2")
			end
			--HOOK.writeDebugDetail(ModuleName .. " c3")
		end
		--HOOK.writeDebugDetail(ModuleName .. " c4")
	end
	HOOK.writeDebugDetail(ModuleName .. " c5")

	--dumpTable("whnuovo_e.lua", warehouse) 
end

function getUnlimitedWhTbl(sourceWhMizFile, base_qty)
	
	if sourceWhMizFile then
	
		local  whTableFileStr = nil
		HOOK.writeDebugDetail(ModuleName .. ": getUnlimitedWhTbl starting ")
		--TempMizPath = HOOK.tempmissionfilesdirectory .. HOOK.StartFilterCode .. "-tempfile.miz"
		--HOOK.writeDebugDetail(ModuleName .. ": getUnlimitedWhTbl TempMizPath: " .. tostring(TempMizPath))
		
		HOOK.writeDebugDetail(ModuleName .. ": minizip.unzOpen opening=" .. tostring(sourceWhMizFile))
		local zipFile, err = minizip.unzOpen(sourceWhMizFile, 'rb')
		HOOK.writeDebugDetail(ModuleName .. ": minizip.unzOpen loaded")
		zipFile:unzGoToFirstFile() --vai al primo file dello zip		
		local NewSaveresourceFiles = {}
		local CreatedDirectories = {}
		local function Unpack()
			while true do --scompattalo e passa al prossimo
				local filename = zipFile:unzGetCurrentFileName()
				HOOK.writeDebugDetail(ModuleName .. ": unzipping " .. tostring(filename))
				local BaseTempDir = lfs.writedir() .. "DSMC/Utils/warehouse_fix"
				local fullPath = BaseTempDir .. filename
				
				--create subdirectories
				local subdir1_string = nil
				local subdir2_string = nil
				local subdir3_string = nil
				local subdir4_string = nil
				local subdir5_string = nil
				local subdir6_string = nil
				local subdir7_string = nil
				local subdir8_string = nil
				local subdir9_string = nil
				local subdir1_end = nil
				local subdir2_end = nil
				local subdir3_end = nil
				local subdir4_end = nil
				local subdir5_end = nil
				local subdir6_end = nil
				local subdir7_end = nil
				local subdir8_end = nil
				local subdir9_end = nil
				local subdir1 = nil
				local subdir2 = nil
				local subdir3 = nil
				local subdir4 = nil
				local subdir5 = nil
				local subdir6 = nil
				local subdir7 = nil
				local subdir8 = nil
				local subdir9 = nil				
					
				-- check if a subdir exist
				subdir1_string = string.sub(filename, 1)
				
				-- identify first subdir string
				if subdir1_string then
					subdir1_end = string.find(subdir1_string, "/")
					if subdir1_end then
						subdir1 = string.sub(subdir1_string, 1, subdir1_end-1)					
						lfs.mkdir(BaseTempDir .. subdir1 .. "/")
						CreatedDirectories[#CreatedDirectories + 1] = BaseTempDir .. subdir1 .. "/"
						BaseTempDir = BaseTempDir .. subdir1 .. "/"							
						subdir2_string = string.sub(subdir1_string, subdir1_end+1)
					end	
				end
				
				-- identify second subdir string
				if subdir2_string then
					subdir2_end = string.find(subdir2_string, "/")
					if subdir2_end then
						subdir2 = string.sub(subdir2_string, 1, subdir2_end-1)						
						lfs.mkdir(BaseTempDir .. subdir2 .. "/")
						CreatedDirectories[#CreatedDirectories + 1] = BaseTempDir .. subdir2 .. "/"
						BaseTempDir = BaseTempDir .. subdir2 .. "/"							
						subdir3_string = string.sub(subdir2_string, subdir2_end+1)
					end	
				end				
				
				-- identify third subdir string
				if subdir3_string then
					subdir3_end = string.find(subdir3_string, "/")
					if subdir3_end then
						subdir3 = string.sub(subdir3_string, 1, subdir3_end-1)						
						lfs.mkdir(BaseTempDir .. subdir3 .. "/")
						CreatedDirectories[#CreatedDirectories + 1] = BaseTempDir .. subdir3 .. "/"
						BaseTempDir = BaseTempDir .. subdir3 .. "/"							
						subdir4_string = string.sub(subdir3_string, subdir3_end+1)
					end	
				end							

				-- identify fourth and last subdir string
				if subdir4_string then
					subdir4_end = string.find(subdir4_string, "/")
					if subdir4_end then
						subdir4 = string.sub(subdir4_string, 1, subdir4_end-1)						
						lfs.mkdir(BaseTempDir .. subdir4 .. "/")
						CreatedDirectories[#CreatedDirectories + 1] = BaseTempDir .. subdir4 .. "/"
						BaseTempDir = BaseTempDir .. subdir4 .. "/"	
						subdir5_string = string.sub(subdir4_string, subdir4_end+1)
					end	
				end

				-- identify fifth subdir string
				if subdir5_string then
					subdir5_end = string.find(subdir5_string, "/")
					if subdir5_end then
						subdir5 = string.sub(subdir5_string, 1, subdir5_end-1)						
						lfs.mkdir(BaseTempDir .. subdir5 .. "/")
						CreatedDirectories[#CreatedDirectories + 1] = BaseTempDir .. subdir5 .. "/"
						BaseTempDir = BaseTempDir .. subdir5 .. "/"		
						subdir6_string = string.sub(subdir5_string, subdir5_end+1)
					end	
				end

				-- identify sixth subdir string
				if subdir6_string then
					subdir6_end = string.find(subdir6_string, "/")
					if subdir6_end then
						subdir6 = string.sub(subdir6_string, 1, subdir6_end-1)						
						lfs.mkdir(BaseTempDir .. subdir6 .. "/")
						CreatedDirectories[#CreatedDirectories + 1] = BaseTempDir .. subdir6 .. "/"
						BaseTempDir = BaseTempDir .. subdir6 .. "/"	
						subdir7_string = string.sub(subdir6_string, subdir6_end+1)
					end	
				end

				-- identify seventh subdir string
				if subdir7_string then
					subdir7_end = string.find(subdir7_string, "/")
					if subdir7_end then
						subdir7 = string.sub(subdir7_string, 1, subdir7_end-1)						
						lfs.mkdir(BaseTempDir .. subdir7 .. "/")
						CreatedDirectories[#CreatedDirectories + 1] = BaseTempDir .. subdir7 .. "/"
						BaseTempDir = BaseTempDir .. subdir7 .. "/"	
						subdir8_string = string.sub(subdir7_string, subdir7_end+1)
					end	
				end			


				-- identify eight subdir string
				if subdir8_string then
					subdir8_end = string.find(subdir8_string, "/")
					if subdir8_end then
						subdir8 = string.sub(subdir8_string, 1, subdir8_end-1)						
						lfs.mkdir(BaseTempDir .. subdir8 .. "/")
						CreatedDirectories[#CreatedDirectories + 1] = BaseTempDir .. subdir8 .. "/"
						BaseTempDir = BaseTempDir .. subdir8 .. "/"
						subdir9_string = string.sub(subdir8_string, subdir8_end+1)
					end	
				end	
				

				-- identify nineth subdir string
				if subdir9_string then
					subdir9_end = string.find(subdir9_string, "/")
					if subdir9_end then
						subdir9 = string.sub(subdir9_string, 1, subdir9_end-1)						
						lfs.mkdir(BaseTempDir .. subdir9 .. "/")
						CreatedDirectories[#CreatedDirectories + 1] = BaseTempDir .. subdir9 .. "/"
						BaseTempDir = BaseTempDir .. subdir9 .. "/"								
					end	
				end	
				
				zipFile:unzUnpackCurrentFile(fullPath) 
				NewSaveresourceFiles[filename] = fullPath
				
				if string.find(fullPath, "warehouses") then
					local f = io.open(fullPath, 'r')
					local wrhs_path = nil
					if f then
						local fline = f:read()
						if fline and fline:sub(1,10) == 'warehouses' then
							wrhs_path = fullPath
						end
						f:close()
					end										
					if wrhs_path then 
						local f = io.open(wrhs_path, 'r')
						if f then
							whTableFileStr = f:read('*all')
							f:close()
											
						end
					end										
				end
				
				if not zipFile:unzGoToNextFile() then 
					break
				end
			end
			return NewSaveresourceFiles, whTableFileStr
		end
		Unpack() -- execute the unpacking
		zipFile:unzClose()
		--zipFile = nil
		HOOK.writeDebugDetail(ModuleName .. ": getUnlimitedWhTbl - unpack ok")
		
		local function deleteFiles()
			for file, fullPath in pairs(NewSaveresourceFiles) do
				local fileIsThere = fileExist(fullPath)
				if fileIsThere == true then
					os.remove(fullPath)				
				end
			end
		end
		deleteFiles()	
		HOOK.writeDebugDetail(ModuleName .. ": getUnlimitedWhTbl - files deleted")
		
		-- remove directories
		for id, path in pairs(CreatedDirectories) do		
			lfs.rmdir(path)
		end

		HOOK.writeDebugDetail(ModuleName .. ": getUnlimitedWhTbl - dir removed ok")
		
		if whTableFileStr then
			HOOK.writeDebugDetail(ModuleName .. ": getUnlimitedWhTbl - whTableFileStr returned")
			local wFun = loadstring(whTableFileStr)
			local wEnv = {}
			setfenv(wFun, wEnv)
			wFun()
			

			local wh = nil

			-- now check for fully limited wh and make it zero
			local whZeroed = false
			for hCat, hIndex in pairs(wEnv.warehouses) do
				for hId, hData in pairs(hIndex) do
					if hData.unlimitedMunitions == true and hData.unlimitedAircrafts == true and hData.unlimitedFuel == true then
						HOOK.writeDebugDetail(ModuleName .. ": getUnlimitedWhTbl - found free wh")
						local voidTable = makeWhZero(hData, wEnv.warehouses, base_qty)
						wh = voidTable
						whZeroed = true
					end
				end
			end

			if whZeroed then
				wEnv = nil
				dumpTable("whFixer_wh.lua", wh)
				--local act, actErr = os.remove(sourceWhMizFile)
				--HOOK.writeDebugDetail(ModuleName .. ": getUnlimitedWhTbl - act: " .. tostring(act))
				--HOOK.writeDebugDetail(ModuleName .. ": getUnlimitedWhTbl - actErr: " .. tostring(actErr))
				HOOK.writeDebugDetail(ModuleName .. ": getUnlimitedWhTbl - wh table returned")
				return wh
			else
				HOOK.writeDebugDetail(ModuleName .. ": getUnlimitedWhTbl - unable to find a limite wh in the fixer file")
			end
		else
			HOOK.writeDebugDetail(ModuleName .. ": getUnlimitedWhTbl - whTableFileStr not available!")
		end
	else
		HOOK.writeDebugDetail(ModuleName .. ": getUnlimitedWhTbl - sourceWhMizFile is not available")
	end

end

function getSourceWh(sourceWhMizFile)
	
	if sourceWhMizFile then
	
		local  whTableFileStr = nil
		HOOK.writeDebugDetail(ModuleName .. ": getSourceWh starting ")
		--TempMizPath = HOOK.tempmissionfilesdirectory .. HOOK.StartFilterCode .. "-tempfile.miz"
		--HOOK.writeDebugDetail(ModuleName .. ": getSourceWh TempMizPath: " .. tostring(TempMizPath))
		
		HOOK.writeDebugDetail(ModuleName .. ": minizip.unzOpen opening=" .. tostring(sourceWhMizFile))
		local zipFile, err = minizip.unzOpen(sourceWhMizFile, 'rb')
		HOOK.writeDebugDetail(ModuleName .. ": minizip.unzOpen loaded")
		zipFile:unzGoToFirstFile() --vai al primo file dello zip		
		local NewSaveresourceFiles = {}
		local CreatedDirectories = {}
		local function Unpack()
			while true do --scompattalo e passa al prossimo
				local filename = zipFile:unzGetCurrentFileName()
				HOOK.writeDebugDetail(ModuleName .. ": unzipping " .. tostring(filename))
				local BaseTempDir = lfs.writedir() .. "DSMC/Utils/warehouse_fix"
				local fullPath = BaseTempDir .. filename
				
				--create subdirectories
				local subdir1_string = nil
				local subdir2_string = nil
				local subdir3_string = nil
				local subdir4_string = nil
				local subdir5_string = nil
				local subdir6_string = nil
				local subdir7_string = nil
				local subdir8_string = nil
				local subdir9_string = nil
				local subdir1_end = nil
				local subdir2_end = nil
				local subdir3_end = nil
				local subdir4_end = nil
				local subdir5_end = nil
				local subdir6_end = nil
				local subdir7_end = nil
				local subdir8_end = nil
				local subdir9_end = nil
				local subdir1 = nil
				local subdir2 = nil
				local subdir3 = nil
				local subdir4 = nil
				local subdir5 = nil
				local subdir6 = nil
				local subdir7 = nil
				local subdir8 = nil
				local subdir9 = nil				
					
				-- check if a subdir exist
				subdir1_string = string.sub(filename, 1)
				
				-- identify first subdir string
				if subdir1_string then
					subdir1_end = string.find(subdir1_string, "/")
					if subdir1_end then
						subdir1 = string.sub(subdir1_string, 1, subdir1_end-1)					
						lfs.mkdir(BaseTempDir .. subdir1 .. "/")
						CreatedDirectories[#CreatedDirectories + 1] = BaseTempDir .. subdir1 .. "/"
						BaseTempDir = BaseTempDir .. subdir1 .. "/"							
						subdir2_string = string.sub(subdir1_string, subdir1_end+1)
					end	
				end
				
				-- identify second subdir string
				if subdir2_string then
					subdir2_end = string.find(subdir2_string, "/")
					if subdir2_end then
						subdir2 = string.sub(subdir2_string, 1, subdir2_end-1)						
						lfs.mkdir(BaseTempDir .. subdir2 .. "/")
						CreatedDirectories[#CreatedDirectories + 1] = BaseTempDir .. subdir2 .. "/"
						BaseTempDir = BaseTempDir .. subdir2 .. "/"							
						subdir3_string = string.sub(subdir2_string, subdir2_end+1)
					end	
				end				
				
				-- identify third subdir string
				if subdir3_string then
					subdir3_end = string.find(subdir3_string, "/")
					if subdir3_end then
						subdir3 = string.sub(subdir3_string, 1, subdir3_end-1)						
						lfs.mkdir(BaseTempDir .. subdir3 .. "/")
						CreatedDirectories[#CreatedDirectories + 1] = BaseTempDir .. subdir3 .. "/"
						BaseTempDir = BaseTempDir .. subdir3 .. "/"							
						subdir4_string = string.sub(subdir3_string, subdir3_end+1)
					end	
				end							

				-- identify fourth and last subdir string
				if subdir4_string then
					subdir4_end = string.find(subdir4_string, "/")
					if subdir4_end then
						subdir4 = string.sub(subdir4_string, 1, subdir4_end-1)						
						lfs.mkdir(BaseTempDir .. subdir4 .. "/")
						CreatedDirectories[#CreatedDirectories + 1] = BaseTempDir .. subdir4 .. "/"
						BaseTempDir = BaseTempDir .. subdir4 .. "/"	
						subdir5_string = string.sub(subdir4_string, subdir4_end+1)
					end	
				end

				-- identify fifth subdir string
				if subdir5_string then
					subdir5_end = string.find(subdir5_string, "/")
					if subdir5_end then
						subdir5 = string.sub(subdir5_string, 1, subdir5_end-1)						
						lfs.mkdir(BaseTempDir .. subdir5 .. "/")
						CreatedDirectories[#CreatedDirectories + 1] = BaseTempDir .. subdir5 .. "/"
						BaseTempDir = BaseTempDir .. subdir5 .. "/"		
						subdir6_string = string.sub(subdir5_string, subdir5_end+1)
					end	
				end

				-- identify sixth subdir string
				if subdir6_string then
					subdir6_end = string.find(subdir6_string, "/")
					if subdir6_end then
						subdir6 = string.sub(subdir6_string, 1, subdir6_end-1)						
						lfs.mkdir(BaseTempDir .. subdir6 .. "/")
						CreatedDirectories[#CreatedDirectories + 1] = BaseTempDir .. subdir6 .. "/"
						BaseTempDir = BaseTempDir .. subdir6 .. "/"	
						subdir7_string = string.sub(subdir6_string, subdir6_end+1)
					end	
				end

				-- identify seventh subdir string
				if subdir7_string then
					subdir7_end = string.find(subdir7_string, "/")
					if subdir7_end then
						subdir7 = string.sub(subdir7_string, 1, subdir7_end-1)						
						lfs.mkdir(BaseTempDir .. subdir7 .. "/")
						CreatedDirectories[#CreatedDirectories + 1] = BaseTempDir .. subdir7 .. "/"
						BaseTempDir = BaseTempDir .. subdir7 .. "/"	
						subdir8_string = string.sub(subdir7_string, subdir7_end+1)
					end	
				end			


				-- identify eight subdir string
				if subdir8_string then
					subdir8_end = string.find(subdir8_string, "/")
					if subdir8_end then
						subdir8 = string.sub(subdir8_string, 1, subdir8_end-1)						
						lfs.mkdir(BaseTempDir .. subdir8 .. "/")
						CreatedDirectories[#CreatedDirectories + 1] = BaseTempDir .. subdir8 .. "/"
						BaseTempDir = BaseTempDir .. subdir8 .. "/"
						subdir9_string = string.sub(subdir8_string, subdir8_end+1)
					end	
				end	
				

				-- identify nineth subdir string
				if subdir9_string then
					subdir9_end = string.find(subdir9_string, "/")
					if subdir9_end then
						subdir9 = string.sub(subdir9_string, 1, subdir9_end-1)						
						lfs.mkdir(BaseTempDir .. subdir9 .. "/")
						CreatedDirectories[#CreatedDirectories + 1] = BaseTempDir .. subdir9 .. "/"
						BaseTempDir = BaseTempDir .. subdir9 .. "/"								
					end	
				end	
				
				zipFile:unzUnpackCurrentFile(fullPath) 
				NewSaveresourceFiles[filename] = fullPath
				
				if string.find(fullPath, "warehouses") then
					local f = io.open(fullPath, 'r')
					local wrhs_path = nil
					if f then
						local fline = f:read()
						if fline and fline:sub(1,10) == 'warehouses' then
							wrhs_path = fullPath
						end
						f:close()
					end										
					if wrhs_path then 
						local f = io.open(wrhs_path, 'r')
						if f then
							whTableFileStr = f:read('*all')
							f:close()
											
						end
					end										
				end
				
				if not zipFile:unzGoToNextFile() then 
					break
				end
			end
			return NewSaveresourceFiles, whTableFileStr
		end
		Unpack() -- execute the unpacking
		zipFile:unzClose()
		--zipFile = nil
		HOOK.writeDebugDetail(ModuleName .. ": getSourceWh - unpack ok")
		
		local function deleteFiles()
			for file, fullPath in pairs(NewSaveresourceFiles) do
				local fileIsThere = fileExist(fullPath)
				if fileIsThere == true then
					os.remove(fullPath)				
				end
			end
		end
		deleteFiles()	
		HOOK.writeDebugDetail(ModuleName .. ": getSourceWh - files deleted")
		
		-- remove directories
		for id, path in pairs(CreatedDirectories) do		
			lfs.rmdir(path)
		end

		HOOK.writeDebugDetail(ModuleName .. ": getSourceWh - dir removed ok")
		
		if whTableFileStr then
			HOOK.writeDebugDetail(ModuleName .. ": getSourceWh - whTableFileStr returned")
			local wFun = loadstring(whTableFileStr)
			local wEnv = {}
			setfenv(wFun, wEnv)
			wFun()

			local whD = wEnv.warehouses
			wEnv = nil

			if whD then
				
				dumpTable("whFixer_source.lua", whD)
				os.remove(sourceWhMizFile)
				return whD
			else
				HOOK.writeDebugDetail(ModuleName .. ": getSourceWh - whD missing")
			end
		else
			HOOK.writeDebugDetail(ModuleName .. ": getSourceWh - whTableFileStr not available!")
		end
	else
		HOOK.writeDebugDetail(ModuleName .. ": getSourceWh - sourceWhMizFile is not available")
	end

end

function getAcfItemNumber(wh, whType, whId, acfId)
	for afbType, afbIds in pairs(wh) do
		if whType == afbType then

			for afbId, afbData in pairs(afbIds) do
				
				if afbId == whId then

					--HOOK.writeDebugDetail(ModuleName .. ": getAcfItemNumber, found same wh entry")
					if afbData.unlimitedAircrafts == false then
						for acfCat, acfData in pairs(afbData.aircrafts) do
							for aId, aData in pairs(acfData) do
								--HOOK.writeDebugDetail(ModuleName .. ": getAcfItemNumber, aId: " ..tostring(aId) .. ", acfId: " .. tostring(acfId))
								if aId == acfId then
									--HOOK.writeDebugDetail(ModuleName .. ": getAcfItemNumber, returning " .. tostring(aData.initialAmount) .. ", acfId: " .. tostring(acfId))
									return aData.initialAmount
								end
							end
						end
					else
						HOOK.writeDebugDetail(ModuleName .. ": getAcfItemNumber, unlimitedAircrafts is true, returning nil")
						return nil
					end
				end
			end
		end
	end
end

function getWpnItemNumber(wh, whType, whId, wpnStr)
	for afbType, afbIds in pairs(wh) do
		if whType == afbType then
			for afbId, afbData in pairs(afbIds) do

				if afbId == whId then
					--HOOK.writeDebugDetail(ModuleName .. ": getWpnItemNumber, wpnStr: " .. tostring(wpnStr))
					
					if afbData.unlimitedMunitions == false then
						for lId, lData in pairs(afbData.weapons) do
							local lWs = nil
							if lData.wsType and type(lData.wsType) == 'table' and type(lData.wsType[4]) == "number" then
								lWs = wsTypeToString(lData.wsType)
							end

							if wpnStr == lWs then
								--HOOK.writeDebugDetail(ModuleName .. ": getWpnItemNumber, lData.initialAmount: " .. tostring(lData.initialAmount))
								return lData.initialAmount
							end
						end
					else
						HOOK.writeDebugDetail(ModuleName .. ": getWpnItemNumber, unlimitedMunitions is true, returning nil")
						return nil
					end
				end
			end
		end
	end
end

function getDefaultWh(wh, fwh)
	local twh = deepCopy(wh)
	for afbType, afbIds in pairs(twh) do
		for afbId, afbData in pairs(afbIds) do
			if afbData.unlimitedAircrafts == false then
				afbData.aircrafts = fwh.aircrafts
			end
			if afbData.unlimitedMunitions == false then
				afbData.weapons = fwh.weapons
			end			
		end
	end
	return twh
end

function fixWarehouse(warehouse, base_qty)
	-- source and fixer must be of the same scenery!!!!
	if not base_qty then
		base_qty = 0
	end

	local isFixer = fileExist(lfs.writedir() .. "Missions/DSMC_fix_warehouse.miz")
	
	if isFixer and warehouse then -- 
		local fixTbl = getUnlimitedWhTbl(lfs.writedir() .. "Missions/DSMC_fix_warehouse.miz", base_qty)
		local sourceTbl = warehouse
		local sCopy = deepCopy(sourceTbl)

		if fixTbl and sCopy then
			-- now iterate source to update any basic content with numbers
			local new_wh = getDefaultWh(sourceTbl, fixTbl)

			-- refill
			for afbType, afbIds in pairs(new_wh) do
				for afbId, afbData in pairs(afbIds) do
					HOOK.writeDebugDetail(ModuleName .. ": fixWarehouse - fixing afbId: " .. tostring(afbId))
					if afbData.unlimitedAircrafts == false then
						for acfCat, acfData in pairs(afbData.aircrafts) do
							for aId, aData in pairs(acfData) do
								local oldDAta = aData.initialAmount
								aData.initialAmount = getAcfItemNumber(sCopy, afbType, afbId, aId) or base_qty
								--HOOK.writeDebugDetail(ModuleName .. ": fixWarehouse - " .. tostring(aId) .. " from " .. tostring(oldDAta) .. " to " .. tostring(aData.initialAmount))
								--aData.initialAmount = getAcfItemNumber(sCopy, aId) or base_qty -- remove or 66
							end
						end
					end
					if afbData.unlimitedMunitions == false then
						for wId, wData in pairs(afbData.weapons) do
							local wWs = nil
							if wData.wsType and type(wData.wsType) == 'table' and type(wData.wsType[4]) == "number" then
								wWs = wsTypeToString(wData.wsType)
							end
							--HOOK.writeDebugDetail(ModuleName .. ": fixWarehouse - " .. tostring(wWs) .. " from " .. tostring(wData.initialAmount) .. " to " .. tostring(getWpnItemNumber(sourceTbl, wWs)))
							wData.initialAmount = getWpnItemNumber(sCopy, afbType, afbId, wWs) or base_qty -- remove or 66
							--HOOK.writeDebugDetail(ModuleName .. ": fixWarehouse - wWs: ".. tostring(wWs) .. ", wData.initialAmount: " .. tostring(wData.initialAmount))
						end
					end			
				end
			end

			
			moveFile(lfs.writedir() .. "Missions/DSMC_fix_warehouse.miz", lfs.writedir() .. "Missions/DSMC_fix_warehouse_used.miz")
			return new_wh

		else
			HOOK.writeDebugDetail(ModuleName .. ": fixWarehouse - missing variable")
		end
	else
		HOOK.writeDebugDetail(ModuleName .. ": fixWarehouse - no warehouse to fix")
	end
end

function reBuildSupplyNet(warehouse, mission)
	if warehouse and mission then

		-- set temporary tables
		local fuelDepots = {}
		local ammoDepots = {}
		local heliports = {} -- only 4 slots FARP!

		for afbType, afbIds in pairs(warehouse) do
			if afbType == "warehouses" then
				for afbId, afbData in pairs(afbIds) do
					for coalitionID,coalition in pairs(mission["coalition"]) do
						for countryID,country in pairs(coalition["country"]) do
							for attrID,attr in pairs(country) do
								if (type(attr)=="table") then
									if attrID == "static" then
										for groupID,group in pairs(attr["group"]) do
											if (group) then
												for unitID,unit in pairs(group["units"]) do
													if unit.unitId == afbId then
														local c_w = nil
														if coalitionID == "blue" then
															c_w = 2
														elseif coalitionID == "red" then
															c_w = 1
														elseif coalitionID == "neutrals" then
															c_w = 0
														end

														local un_fuel = afbData.unlimitedFuel
														local un_muni = afbData.unlimitedMunitions
														--HOOK.writeDebugDetail(ModuleName .. ": reBuildSupplyNet: checking un_fuel: " .. tostring(un_fuel) .. ", un_muni:" .. tostring(un_muni))

														if c_w then
															-- check type!
															if unit.type == "Tank" or unit.type == "Tank 2" or unit.type == "Tank 3" then
																fuelDepots[#fuelDepots+1] = {coa = c_w, id = unit.unitId, unlimited = un_fuel}
																HOOK.writeDebugDetail(ModuleName .. ": reBuildSupplyNet: added fuelDepots id:" .. tostring(unit.unitId))
															elseif unit.type == ".Ammunition depot" or unit.type == "Warehouse" then
																ammoDepots[#ammoDepots+1] = {coa = c_w, id = unit.unitId, unlimited = un_muni}
																HOOK.writeDebugDetail(ModuleName .. ": reBuildSupplyNet: added ammoDepots id:" .. tostring(unit.unitId))
															elseif unit.type == "FARP" then
																heliports[#heliports+1] = {coa = c_w, id = unit.unitId}
																HOOK.writeDebugDetail(ModuleName .. ": reBuildSupplyNet: added heliports id:" .. tostring(unit.unitId))
															end
														end
													end
												end
											end
										end
									end	
								end
							end
						end
					end					
				end
			end
		end

		-- now create the net
		for afbType, afbIds in pairs(warehouse) do
			if afbType == "airports" then
				for afbId, afbData in pairs(afbIds) do
					local c_a = nil
					if afbData.coalition == "BLUE" then
						c_a = 2
					elseif afbData.coalition == "RED" then
						c_a = 1
					elseif afbData.coalition == "NEUTRAL" then
						c_a = 0
					end
					
					if c_a then

						HOOK.writeDebugDetail(ModuleName .. ": reBuildSupplyNet: airport id:" .. tostring(afbId) .. ", coa:" .. tostring(c_a))

						-- reset
						afbData.suppliers = {}

						-- built fuel
						if #fuelDepots > 0 then
							for _, fData in pairs(fuelDepots) do
								if fData.coa == c_a then
									--if fData.unlimited == false then
										afbData.suppliers[#afbData.suppliers+1] = {Id = fData.id, type = "warehouses"}
									--end
								end
							end
						end
						
						-- built ammo
						if #ammoDepots > 0 then
							for _, aData in pairs(ammoDepots) do
								if aData.coa == c_a then
									--if aData.unlimited == false then
										afbData.suppliers[#afbData.suppliers+1] = {Id = aData.id, type = "warehouses"}
									--end
								end
							end
						end
					end
				end
			elseif afbType == "warehouses" then
				for afbId, afbData in pairs(afbIds) do
					local c_a = nil
					if afbData.coalition == "blue" then
						c_a = 2
					elseif afbData.coalition == "red" then
						c_a = 1
					elseif afbData.coalition == "neutral" then
						c_a = 0
					end

					if c_a then

						-- reset
						afbData.suppliers = {}

						-- set FARPs
						for _, farps in pairs(heliports) do
							if farps.id == afbId then

								HOOK.writeDebugDetail(ModuleName .. ": reBuildSupplyNet: FARP id:" .. tostring(afbId) .. ", coa:" .. tostring(c_a))

								-- built fuel
								if #fuelDepots > 0 then
									for _, fData in pairs(fuelDepots) do
										if fData.coa == c_a then
											--if fData.unlimited == false then
												afbData.suppliers[#afbData.suppliers+1] = {Id = fData.id, type = "warehouses"}
											--end
										end
									end
								end
								
								-- built ammo
								if #ammoDepots > 0 then
									for _, aData in pairs(ammoDepots) do
										if aData.coa == c_a then
											--if aData.unlimited == false then
												afbData.suppliers[#afbData.suppliers+1] = {Id = aData.id, type = "warehouses"}
											--end
										end
									end
								end
							end
						end

						-- set fuel net
						for _, fuels in pairs(fuelDepots) do
							if fuels.id == afbId then

								HOOK.writeDebugDetail(ModuleName .. ": reBuildSupplyNet: Fuel Depot id:" .. tostring(afbId) .. ", coa:" .. tostring(c_a))

								if afbData.unlimitedFuel == false then

									-- built fuel from "refineries"
									if #fuelDepots > 0 then
										for _, fData in pairs(fuelDepots) do
											if fData.coa == c_a then
												if afbId ~= fData.id then
													if fData.unlimited == true then
														afbData.suppliers[#afbData.suppliers+1] = {Id = fData.id, type = "warehouses"}
													end
												end
											end
										end
									end

								end

							end
						end

						-- set ammo net
						for _, ammos in pairs(ammoDepots) do
							if ammos.id == afbId then

								HOOK.writeDebugDetail(ModuleName .. ": reBuildSupplyNet: Ammo Depot id:" .. tostring(afbId) .. ", coa:" .. tostring(c_a))

								if afbData.unlimitedMunitions == false then

									-- built fuel
									if #ammoDepots > 0 then
										for _, aData in pairs(ammoDepots) do
											if aData.coa == c_a then
												if afbId ~= aData.id then
													if aData.unlimited == true then
														afbData.suppliers[#afbData.suppliers+1] = {Id = aData.id, type = "warehouses"}
													end
												end
											end
										end
									end
								end
							end
						end
					end
				end
			end
		end



	else
		HOOK.writeDebugDetail(ModuleName .. ": reBuildSupplyNet missing variables")
	end

end

function escapeHTML(s)
    local escapeTable = {
        ["&"] = "&amp;",
        ['"'] = '&quot;',
        ["'"] = '&#39;',
        ["<"] = '&lt;',
        [">"] = '&gt;'
    }

    return (string.gsub(s, "[&\"'<>&]", function(c) return escapeTable[c] end))
end

function escapeLuaPattern(text)
    local specialChars = "%%%^%$%(%)%.%[%]%*%+%-%?"
    return text:gsub("([" .. specialChars .. "])", "%%%1")
end


--[[--
local bName = "dbYears.lua"
local bpath = HOOK.DSMCdirectory .. bName
local boutFile = io.open(bpath, "w");
local bStr = Integratedserialize("ctld_c.dbYears", _G.dbYears)
boutFile:write(bStr);
io.close(boutFile);
--]]--

-- ## ADDED GLOBAL TABLES

-- FOB naming
tblFOBnames = {
	[1] = "New York City",
	[2] = "Los Angeles",
	[3] = "Chicago",
	[4] = "Houston",
	[5] = "Phoenix",
	[6] = "Philadelphia",
	[7] = "San Antonio",
	[8] = "San Diego",
	[9] = "Dallas",
	[10] = "San Jose",
	[11] = "Austin",
	[12] = "Jacksonville",
	[13] = "Fort Worth",
	[14] = "Columbus",
	[15] = "Charlotte",
	[16] = "San Francisco",
	[17] = "Indianapolis",
	[18] = "Seattle",
	[19] = "Denver",
	[20] = "Washington",
	[21] = "Boston",
	[22] = "El Paso",
	[23] = "Nashville",
	[24] = "Detroit",
	[25] = "Oklahoma City",
	[26] = "Portland",
	[27] = "Memphis",
	[28] = "Louisville",
	[29] = "Baltimore",
	[30] = "Milwaukee",
	[31] = "Albuquerque",
	[32] = "Tucson",
	[33] = "Fresno",
	[34] = "Mesa",
	[35] = "Sacramento",
	[36] = "Atlanta",
	[37] = "Kansas City",
	[38] = "Colorado Springs",
	[39] = "Omaha",
	[40] = "Raleigh",
	[41] = "Miami",
	[42] = "Long Beach",
	[43] = "Virginia Beach",
	[44] = "Oakland",
	[45] = "Minneapolis",
	[46] = "Tulsa",
	[47] = "Tampa",
	[48] = "Arlington",
	[49] = "New Orleans",
	[50] = "Wichita",
	[51] = "Bakersfield",
	[52] = "Cleveland",
	[53] = "Aurora",
	[54] = "Anaheim",
	[55] = "Honolulu",
	[56] = "Santa Ana",
	[57] = "Riverside",
	[58] = "Corpus Christi",
	[59] = "Lexington",
	[60] = "Stockton",
	[61] = "Saint Paul",
	[62] = "Cincinnati",
	[63] = "St. Louis",
	[64] = "Pittsburgh",
	[65] = "Greensboro",
	[66] = "Lincoln",
	[67] = "Anchorage",
	[68] = "Plano",
	[69] = "Orlando",
	[70] = "Irvine",
	[71] = "Newark",
	[72] = "Durham",
	[73] = "Chula Vista",
	[74] = "Toledo",
	[75] = "Fort Wayne",
	[76] = "St. Petersburg",
	[77] = "Laredo",
	[78] = "Jersey City",
	[79] = "Chandler",
	[80] = "Madison",
	[81] = "Lubbock",
	[82] = "Scottsdale",
	[83] = "Buffalo",
	[84] = "Gilbert",
	[85] = "Glendale",
	[86] = "Winston�Salem",
	[87] = "Chesapeake",
	[88] = "Norfolk",
	[89] = "Fremont",
	[90] = "Garland",
	[91] = "Irving",
	[92] = "Hialeah",
	[93] = "Richmond",
	[94] = "Boise",
	[95] = "Spokane",
	[96] = "Baton Rouge",
	[97] = "Tacoma",
	[98] = "San Bernardino",
	[99] = "Modesto",
	[100] = "Fontana",
	[101] = "Des Moines",
	[102] = "Moreno Valley",
	[103] = "Santa Clarita",
	[104] = "Fayetteville",
	[105] = "Birmingham",
	[106] = "Oxnard",
	[107] = "Rochester",
	[108] = "Port St. Lucie",
	[109] = "Grand Rapids",
	[110] = "Huntsville",
	[111] = "Salt Lake City",
	[112] = "Frisco",
	[113] = "Yonkers",
	[114] = "Amarillo",
	[115] = "Glendale",
	[116] = "Huntington Beach",
	[117] = "McKinney",
	[118] = "Montgomery",
	[119] = "Augusta",
	[120] = "Aurora",
	[121] = "Akron",
	[122] = "Little Rock",
	[123] = "Tempe",
	[124] = "Columbus",
	[125] = "Overland Park",
	[126] = "Grand Prairie",
	[127] = "Tallahassee",
	[128] = "Cape Coral",
	[129] = "Mobile",
	[130] = "Knoxville",
	[131] = "Shreveport",
	[132] = "Worcester",
	[133] = "Ontario",
	[134] = "Vancouver",
	[135] = "Sioux Falls",
	[136] = "Chattanooga",
	[137] = "Brownsville",
	[138] = "Fort Lauderdale",
	[139] = "Providence",
	[140] = "Newport News",
	[141] = "Rancho Cucamonga",
	[142] = "Santa Rosa",
	[143] = "Peoria",
	[144] = "Oceanside",
	[145] = "Elk Grove",
	[146] = "Salem",
	[147] = "Pembroke Pines",
	[148] = "Eugene",
	[149] = "Garden Grove",
	[150] = "Cary",
	[151] = "Fort Collins",
	[152] = "Corona",
	[153] = "Springfield",
	[154] = "Jackson",
	[155] = "Alexandria",
	[156] = "Hayward",
	[157] = "Clarksville",
	[158] = "Lakewood",
	[159] = "Lancaster",
	[160] = "Salinas",
	[161] = "Palmdale",
	[162] = "Hollywood",
	[163] = "Springfield",
	[164] = "Macon",
	[165] = "Kansas City",
	[166] = "Sunnyvale",
	[167] = "Pomona",
	[168] = "Killeen",
	[169] = "Escondido",
	[170] = "Pasadena",
	[171] = "Naperville",
	[172] = "Bellevue",
	[173] = "Joliet",
	[174] = "Murfreesboro",
	[175] = "Midland",
	[176] = "Rockford",
	[177] = "Paterson",
	[178] = "Savannah",
	[179] = "Bridgeport",
	[180] = "Torrance",
	[181] = "McAllen",
	[182] = "Syracuse",
	[183] = "Surprise",
	[184] = "Denton",
	[185] = "Roseville",
	[186] = "Thornton",
	[187] = "Miramar",
	[188] = "Pasadena",
	[189] = "Mesquite",
	[190] = "Olathe",
	[191] = "Dayton",
	[192] = "Carrollton",
	[193] = "Waco",
	[194] = "Orange",
	[195] = "Fullerton",
	[196] = "Charleston",
	[197] = "West Valley City",
	[198] = "Visalia",
	[199] = "Hampton",
	[200] = "Gainesville",
	[201] = "Warren",
	[202] = "Coral Springs",
	[203] = "Cedar Rapids",
	[204] = "Round Rock",
	[205] = "Sterling Heights",
	[206] = "Kent",
	[207] = "Columbia",
	[208] = "Santa Clara",
	[209] = "New Haven",
	[210] = "Stamford",
	[211] = "Concord",
	[212] = "Elizabeth",
	[213] = "Athens",
	[214] = "Thousand Oaks",
	[215] = "Lafayette",
	[216] = "Simi Valley",
	[217] = "Topeka",
	[218] = "Norman",
	[219] = "Fargo",
	[220] = "Wilmington",
	[221] = "Abilene",
	[222] = "Odessa",
	[223] = "Columbia",
	[224] = "Pearland",
	[225] = "Victorville",
	[226] = "Hartford",
	[227] = "Vallejo",
	[228] = "Allentown",
	[229] = "Berkeley",
	[230] = "Richardson",
	[231] = "Arvada",
	[232] = "Ann Arbor",
	[233] = "Rochester",
	[234] = "Cambridge",
	[235] = "Sugar Land",
	[236] = "Lansing",
	[237] = "Evansville",
	[238] = "College Station",
	[239] = "Fairfield",
	[240] = "Clearwater",
	[241] = "Beaumont",
	[242] = "Independence",
	[243] = "Provo",
	[244] = "Murrieta",
	[245] = "Palm Bay",
	[246] = "El Monte",
	[247] = "Carlsbad",
	[248] = "North Charleston",
	[249] = "Temecula",
	[250] = "Clovis",
	[251] = "Springfield",
	[252] = "Meridian",
	[253] = "Westminster",
	[254] = "Costa Mesa",
	[255] = "High Point",
	[256] = "Manchester",
	[257] = "Pueblo",
	[258] = "Lakeland",
	[259] = "Pompano Beach",
	[260] = "West Palm Beach",
	[261] = "Antioch",
	[262] = "Everett",
	[263] = "Downey",
	[264] = "Lowell",
	[265] = "Centennial",
	[266] = "Elgin",
	[267] = "Richmond",
	[268] = "Peoria",
	[269] = "Broken Arrow",
	[270] = "Miami Gardens",
	[271] = "Billings",
	[272] = "Jurupa Valley",
	[273] = "Sandy Springs",
	[274] = "Gresham",
	[275] = "Lewisville",
	[276] = "Hillsboro",
	[277] = "Ventura",
	[278] = "Greeley",
	[279] = "Inglewood",
	[280] = "Waterbury",
	[281] = "League City",
	[282] = "Santa Maria",
	[283] = "Tyler",
	[284] = "Davie",
	[285] = "Daly City",
	[286] = "Boulder",
	[287] = "Allen",
	[288] = "West Covina",
	[289] = "Wichita Falls",
	[290] = "Green Bay",
	[291] = "San Mateo",
	[292] = "Norwalk",
	[293] = "Rialto",
	[294] = "Las Cruces",
	[295] = "Chico",
	[296] = "El Cajon",
	[297] = "Burbank",
	[298] = "South Bend",
	[299] = "Renton",
	[300] = "Vista",
	[301] = "Davenport",
	[302] = "Edinburg",
	[303] = "Tuscaloosa",
	[304] = "Carmel",
	[305] = "Spokane Valley",
	[306] = "San Angelo",
	[307] = "Vacaville",
	[308] = "Bend",
}

-- country table
ctryList = {}
if ME_DB.db.CountriesByName then
	for cName, cData in pairs(ME_DB.db.CountriesByName) do
		ctryList[#ctryList+1] = {n = cName, i = cData.WorldID, sn = cData.ShortName}
	end
end
--dumpTable("ctryList_pre.lua", ctryList, "int")

tblBriefingImages = createImagesTbl()
getPayloadOfEachAcf()
populateStandardPlaneTypes(ME_DB)

HOOK.writeDebugBase(ModuleName .. ": Loaded " .. MainVersion .. "." .. SubVersion .. "." .. Build .. ", released " .. Date)
UTILloaded = true
--~=