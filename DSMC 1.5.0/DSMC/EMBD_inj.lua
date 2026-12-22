-- Dynamic Sequential Mission Campaign -- DSMC core injected functions module

local ModuleName  	= "EMBD"

env.setErrorMessageBoxEnabled(false)
local DSMC_io 					= _G.io  	-- check if io is available in mission environment
local DSMC_lfs 					= _G.lfs		-- check if lfs is available in mission environment
local DSMC_allowStop			= true

local texttimer					= 1
local mapObj_deathcounter 		= 0
--local baseGcounter				= DSMC_baseGcounter or 20000000
--local baseUcounter				= DSMC_baseUcounter or 19000000
if not DSMC_baseGcounter then
	DSMC_baseGcounter = 20000000
end

if not DSMC_baseUcounter then
	DSMC_baseUcounter = 19000000
end

local limitTimeForFirstSave		= 300
local messageunitId				= 1
local tblSpawnedcounter			= 0
local playerShutEngine			= false
local playerCrashed				= false
local playerShutEngine			= false
local firstNeutralCountry		= 2	
local nearestAFBonLand			= 5000 -- this should be really improved, but atm no other solution than a fixed number.

local ExclusionTag				= "notdefinedyet"
local persistedFlags			= 1000

DSMC_firstSaveAllowed			= false

strAirbases						= ""
completeStringstrAirbases		= ""
strDeadUnits					= ""
completeStringstrDeadUnits		= ""
strDeadScenObj					= ""
completeStringstrUnitsUpdate	= ""
--strLogistic						= ""
--completeStringstrLogistic		= ""
strSpawned						= ""
completeStringstrSpawned		= ""
strConquer						= ""
completeStringstrConquer		= ""
--strinlogisticUnits				= ""
--completeStringstrlogisticUnits	= ""

EMBD 							= {}
tblDeadUnits					= {}
tblMissingUnits					= {}
tblDeadScenObj					= {}
tblUnitsUpdate					= {}
tblAirbases						= {}
EMBD.tblResMap					= {}
tblSpawned						= {}
tblConquer						= {}
tblWarehouseChangeCoa 			= {}
tblWarehousesContent			= {}
tblAircraftInFlightFix			= {}
tblCoaChanges					= {}
tblUncontrolledAcf				= {}	
tblFlags						= {}	

-- airlift crates cross support
local checkLOGIandCTLD = function()
	if LOGI then
		spawnableCrates					= LOGI.spawnableCrates
		upscaleResupplyFactor    		= LOGI.upscaleResupplyFactor
	elseif ctld_c then
		spawnableCrates					= ctld_c.spawnableCrates
		upscaleResupplyFactor    		= ctld_c.upscaleResupplyFactor
	end
end
timer.scheduleFunction(checkLOGIandCTLD, {}, timer.getTime() + 20)

--### UTILS	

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

local function getDist(point1, point2) -- needed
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

if DSMC_io and DSMC_lfs then
	env.info(("EMBD loading desanitized additional function"))
	
	DSMC_EMBDmodule 	= "funzia"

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

	function EMBD.saveTable(fname, tabledata, optPath)		
		if DSMC_lfs and DSMC_io then
			local DSMCfiles = optPath or DSMC_lfs.writedir() .. "Missions/Temp/Files/"
			local fdir = DSMCfiles .. fname .. ".lua"
			local f = DSMC_io.open(fdir, 'w')
			local str = IntegratedserializeWithCycles(fname, tabledata)
			if f then
				f:write(str)
				f:close()
			else
				env.info(("EMBD saveTable f missing"))
			end
		end
	end
	
	env.info(("EMBD desanitized additional function loaded"))
end

local function pcallGetCategory(obj) -- done to avoid DCS errors 
    local function effectiveCheck(obj)
        if obj then
           	--if obj.isExist and obj:isExist() then
                if obj.getPosition and obj:getPosition() then
                    if Object.getCategory(obj) then
						env.info(string.format("EMBD pcallGetCategory, issue 5")) 
                        return Object.getCategory(obj)
                    else
						env.info(string.format("EMBD pcallGetCategory, issue 4"))    
                        return nil
                    end
                else
					env.info(string.format("EMBD pcallGetCategory, issue 3"))  
                    return nil
                end
            --else
				--env.info(string.format("EMBD pcallGetCategory, issue 2"))    
                --return nil 
            --end
        else
			env.info(string.format("EMBD pcallGetCategory, issue 1"))  
            return nil 
        end
    end
    local noError, errorOrResult = pcall(effectiveCheck, obj)
    if noError then
        return errorOrResult
    else
        env.info(string.format("EMBD pcallGetCategory, error returned when calling the function: %s", errorOrResult or ""))
    end
end

function EMBD.dumpTable(fname, tabledata, varInt)
	if DSMC_lfs and DSMC_io then
		local fdir = DSMC_lfs.writedir() .. [[DSMC\Debug\]] .. fname
		local f = DSMC_io.open(fdir, 'w')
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

function EMBD.getAptInfo(builtResMap)

	tblAirbases = {}
	local apt_Table = world.getAirbases()
	for Aid, Adata in pairs(apt_Table) do

		if builtResMap == true then
			if Aid == 1 then
				local wh = Adata:getWarehouse()
				EMBD.tblResMap	= {}
				EMBD.tblResMap = wh:getResourceMap()

				for rId, rData in pairs(EMBD.tblResMap) do
					if rData[1] == 1 and rData[2] == 1 then
						local description = Unit.getDescByName(rId)
						if description then
							EMBD.tblResMap[rId]["descObj"] = description
							--rData.desc = description
						end
					elseif rData[1] == 1 and rData[2] == 2 then
						local description = Unit.getDescByName(rId)
						if description then
							EMBD.tblResMap[rId]["descObj"] = description
							--rData.desc = description
						end
					end
				end
			end
			env.info(("EMBD EMBD.tblResMap updated"))
			--EMBD.dumpTable("EMBD.tblResMap.lua", EMBD.tblResMap, "int")
		end

		if Adata and Adata:isExist() == true then
			local aptInfo = Adata:getDesc()
			local aptName = Adata:getName()
			local aptID	  = Adata:getID()
			local indexId = Aid
			local aptPos = Adata:getPosition().p
			local aptCoa = Adata:getCoalition()
			local aptWh = Adata:getWarehouse()

			tblAirbases[#tblAirbases+1] = {id = aptID, index = aptID, name = aptName, desc = aptInfo, pos = aptPos, coa = aptCoa, wh = aptWh}
		end
	end
end
                                                                                                                                                           
function EMBD.sendUnitsData(missionEnv)
	tblUnitsUpdate = {}

	-- index of already recorded dead units (by unitId) and of units found alive in this pass,
	-- so we don't scan tblDeadUnits once per unit
	local deadIndex = {}
	for _, dData in pairs(tblDeadUnits) do
		if dData.unitId then
			deadIndex[tonumber(dData.unitId)] = true
		end
	end
	local aliveIds = {}
	local aliveFound = false

	local function markAlive(unitId)
		local id = tonumber(unitId)
		if id and deadIndex[id] then
			aliveIds[id] = true
			aliveFound = true
			deadIndex[id] = nil
		end
	end

	local function addDead(unitId, infantry, checkExisting)
		local id = tonumber(unitId)
		if checkExisting and id and deadIndex[id] then
			return -- already registered with a standard kill or death
		end
		tblDeadUnits[#tblDeadUnits + 1] = {unitId = id, unitInfantry = infantry}
		if id then
			deadIndex[id] = true
		end
	end

	for coalitionID,coalition in pairs(missionEnv["coalition"]) do
		for countryID,country in pairs(coalition["country"]) do
			for attrID,attr in pairs(country) do
				if (type(attr)=="table") then
					for groupID,group in pairs(attr["group"]) do
						if (group) then
							for unitID, unit in pairs(group["units"]) do
								if unit then
									if attrID == "plane" then
										-- planes are skipped

									elseif attrID == "helicopter" then -- IS THIS STILL EFFECTIVELY NEEDED!?
										local curUnit = Unit.getByName(unit.name)
										if curUnit then
											if curUnit:inAir() == false then -- flying things must be grounded!
												local curUnitPos = curUnit:getPosition().p
												tblUnitsUpdate[#tblUnitsUpdate + 1] = {unitId = unit.unitId, x = curUnitPos.x, y = curUnitPos.y, z = curUnitPos.z, aircraft = true, carrier = false}
											end
										end

									elseif attrID == "static" then
										local uName = unit.name
										if not string.find(uName, ExclusionTag) then
											if unit.category == "Cargos" then
												local curUnit = StaticObject.getByName(uName)
												local curUnitPos = curUnit and curUnit:getPosition().p
												if curUnitPos then -- cargo still exist
													tblUnitsUpdate[#tblUnitsUpdate + 1] = {unitId = unit.unitId, x = curUnitPos.x, y = curUnitPos.y, z = curUnitPos.z, aircraft = false, carrier = false}
													markAlive(unit.unitId)
												else
													addDead(unit.unitId, true, false)
												end
											end
										else
											if DSMC_debugProcessDetail == true then
												env.info(("EMBD.sendUnitsData static object excluded"))
											end
										end

									else
										local uName = unit.name
										if uName then
											if not string.find(uName, ExclusionTag) then
												local curUnit = Unit.getByName(uName)
												local curUnitPos = curUnit and curUnit:getPosition().p
												if curUnitPos then
													local curUnitCarrier = curUnit:hasAttribute("Aircraft Carriers")
													tblUnitsUpdate[#tblUnitsUpdate + 1] = {unitId = unit.unitId, x = curUnitPos.x, y = curUnitPos.y, z = curUnitPos.z, aircraft = false, carrier = curUnitCarrier}
													markAlive(unit.unitId)
												else
													-- missing unit or position: assume dead due to ED dead tracking
													addDead(unit.unitId, false, true)
												end
											else
												if DSMC_debugProcessDetail == true then
													env.info(("EMBD.sendUnitsData unit excluded"))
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

	-- remove from the dead table any unit that turned out to be alive (single pass, keeps order)
	if aliveFound then
		local keys = {}
		for k in pairs(tblDeadUnits) do
			keys[#keys + 1] = k
		end
		table.sort(keys)
		local compacted = {}
		for _, k in ipairs(keys) do
			local dData = tblDeadUnits[k]
			if not (dData.unitId and aliveIds[tonumber(dData.unitId)]) then
				compacted[#compacted + 1] = dData
			end
		end
		tblDeadUnits = compacted
	end

	if DSMC_debugProcessDetail == true then
		env.info(("EMBD.sendUnitsData ok"))
	end
end

function EMBD.changeWarehouseCoalition(missionEnv)
	if DSMC_debugProcessDetail == true then
		env.info(("EMBD.changeWarehouseCoalition started"))
	end	
	tblWarehouseChangeCoa = {}
	for coalitionID,coalition in pairs(missionEnv["coalition"]) do
		for countryID,country in pairs(coalition["country"]) do
			for attrID,attr in pairs(country) do
				if (type(attr)=="table") then
					for groupID,group in pairs(attr["group"]) do
						if (group) then						
							for unitID, unit in pairs(group["units"]) do
								if group and unit then
									if attrID == "static" then
										local uName 		= unit.name
										local curUnit 		= StaticObject.getByName(uName)									
										if curUnit then -- obj still exist
											if curUnit:getLife() > 1 then
												local curUnitCat 		= Object.getCategory(curUnit)
												if curUnitCat == 3 then
													local curUnitPos 		= curUnit:getPosition().p
													local curUnitCoa 		= curUnit:getCoalition()
													local _volume = {
														id = world.VolumeType.SPHERE,
														params = {
															point = curUnitPos,
															radius = 1000,
														},
													}

													local t_coa = {red = false, blue = false, neutral = false}
													local o_ctry = nil
													local _search_body = function(_obj) -- defined once, not a new closure per found object
															if _obj ~= nil then
																local o_coa = _obj:getCoalition()
																o_ctry = _obj:getCountry()
																if o_coa == 0 then
																	t_coa["neutral"] = true
																elseif o_coa == 1 then
																	t_coa["red"] = true	
																elseif o_coa == 2 then
																	t_coa["blue"] = true
																end
															end
													end
													local _search = function(_obj)
														pcall(_search_body, _obj)
													end
												
													world.searchObjects(Object.Category.UNIT, _volume, _search)	
													
													if o_ctry then
														if t_coa["neutral"] == true and t_coa["red"] == false and t_coa["blue"] == false and curUnitCoa ~= 0 then
															if DSMC_debugProcessDetail == true then
																env.info(("EMBD.changeWarehouseCoalition, single different than curUnitCoa. unit " .. tostring(uName) .. ", going neutral"))
															end	
															tblWarehouseChangeCoa[#tblWarehouseChangeCoa+1] = {id = curUnit:getID(), coa = 0, name = curUnit:getName(), country = o_ctry}
														elseif t_coa["neutral"] == false and t_coa["red"] == true and t_coa["blue"] == false and curUnitCoa ~= 1 then
															if DSMC_debugProcessDetail == true then
																env.info(("EMBD.changeWarehouseCoalition, single different than curUnitCoa. unit " .. tostring(uName) .. ", going red"))
															end	
															tblWarehouseChangeCoa[#tblWarehouseChangeCoa+1] = {id = curUnit:getID(), coa = 1, name = curUnit:getName(), country = o_ctry}
														elseif t_coa["neutral"] == false and t_coa["red"] == false and t_coa["blue"] == true and curUnitCoa ~= 2 then
															if DSMC_debugProcessDetail == true then
																env.info(("EMBD.changeWarehouseCoalition, single different than curUnitCoa. unit " .. tostring(uName) .. ", going blue"))
															end	
															tblWarehouseChangeCoa[#tblWarehouseChangeCoa+1] = {id = curUnit:getID(), coa = 2, name = curUnit:getName(), country = o_ctry}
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
	if DSMC_debugProcessDetail == true then
		env.info(("EMBD.changeWarehouseCoalition end"))
	end	
end

function EMBD.getNorthCorrection(gPoint)	--gets the correction needed for true north
	local point = deepCopy(gPoint)
	if not point.z then --Vec2; convert to Vec3
		point.z = point.y
		point.y = 0
	end
	local lat, lon = coord.LOtoLL(point)
	local north_posit = coord.LLtoLO(lat + 1, lon)
	return math.atan2(north_posit.z - point.z, north_posit.x - point.x)
end

function EMBD.getHeading(u, rawHeading)
	local unitpos = u:getPosition()
	if unitpos then
		local Heading = math.atan2(unitpos.x.z, unitpos.x.x)
		if not rawHeading then
			Heading = Heading + EMBD.getNorthCorrection(unitpos.p)
		end
		if Heading < 0 then
			Heading = Heading + 2*math.pi	-- put heading in range of 0 to 2*pi
		end
		return Heading
	end
end

function EMBD.updateSpawnedPosition(tblSpawned, missionEnv)	
	if tblSpawned then
		-- names of the groups already in the mission file, built once instead of once per spawned group
		local missionGroupNames = {}
		for coalitionID,coalition in pairs(missionEnv["coalition"]) do
			for countryID,country in pairs(coalition["country"]) do
				for attrID,attr in pairs(country) do
					if (type(attr)=="table") and attr["group"] then
						for groupID,group in pairs(attr["group"]) do
							if group and group.name then
								missionGroupNames[group.name] = true
							end
						end
					end
				end
			end
		end

		for id, idData in pairs(tblSpawned) do	

			if DSMC_debugProcessDetail == true then
				env.info(("EMBD.updateSpawnedPosition checking group " ..tostring(idData.gName)))
			end

			-- verify existing
			local proceed = true
			if idData.gName and missionGroupNames[idData.gName] then
				proceed = false
				tblSpawned[id] = nil
				if DSMC_debugProcessDetail == true then
					env.info(("EMBD.updateSpawnedPosition group already existing, skipping"))
				end
			end

			if proceed == true then				
				if idData.gUnits then			
					if DSMC_debugProcessDetail == true then
						env.info(("EMBD.updateSpawnedPosition idData.gUnits exist"))
					end				
					if tonumber(idData.gCat) == 1 then
						for uId, uData in pairs(idData.gUnits) do
							if DSMC_debugProcessDetail == true then
								env.info(("EMBD.updateSpawnedPosition checking unit " .. tostring(uData.uName)))
							end					
							local unit	 	= Unit.getByName(uData.uName)					
							if unit then
								if unit:getLife() > 1 then
									local unitPos  	= unit:getPosition().p	
									uData.uPos = unitPos
									if 	uData.uHdg then
										local unitHdg	= EMBD.getHeading(unit, true)	
										uData.uHdg = unitHdg
									end
									
									if DSMC_debugProcessDetail == true then
										env.info(("EMBD.updateSpawnedPosition udata updated"))
									end
								else
									uData.uAlive = false
									if DSMC_debugProcessDetail == true then
										env.info(("EMBD.updateSpawnedPosition unit dead, removed"))
									end
								end
							else
								uData.uAlive = false
								if DSMC_debugProcessDetail == true then
									env.info(("EMBD.updateSpawnedPosition unit missing, removed"))		
								end			
							end
							if DSMC_debugProcessDetail == true then
								env.info(("EMBD.updateSpawnedPosition unit check complete"))
							end
						end
					elseif tonumber(idData.gCat) == 3 then --- static
						for uId, uData in pairs(idData.gUnits) do
							if DSMC_debugProcessDetail == true then
								env.info(("EMBD.updateSpawnedPosition checking static " .. tostring(uData.uName)))
							end					
							local object	 	= StaticObject.getByName(uData.uName)					
							if object then
								if object:getLife() > 1 then
									local unitPos  	= object:getPosition().p	
									uData.uPos = unitPos
									if 	uData.uHdg then
										local unitHdg	= EMBD.getHeading(object, true)	
										uData.uHdg = unitHdg
									end
									if DSMC_debugProcessDetail == true then env.info(("EMBD.updateSpawnedPosition udata updated")) end
								else
									tblSpawned[id] = nil
									--idData.gStaticAlive = false
									if DSMC_debugProcessDetail == true then env.info(("EMBD.updateSpawnedPosition static dead, removed")) end
								end
							else
								tblSpawned[id] = nil
								--idData.gStaticAlive = false
								if DSMC_debugProcessDetail == true then env.info(("EMBD.updateSpawnedPosition static missing, removed")) end
							end
							if DSMC_debugProcessDetail == true then
								env.info(("EMBD.updateSpawnedPosition static check complete"))
							end
						end
					elseif tonumber(idData.gCat) == 4 then --- airbase
						for uId, uData in pairs(idData.gUnits) do
							if DSMC_debugProcessDetail == true then
								env.info(("EMBD.updateSpawnedPosition checking airbase " .. tostring(uData.uName)))
							end					
							local object	 	= Airbase.getByName(uData.uName)					
							if object then
								if object:getLife() > 1 then
									local unitPos  	= object:getPosition().p					
									uData.uPos = unitPos
									if DSMC_debugProcessDetail == true then env.info(("EMBD.updateSpawnedPosition udata updated")) end
								else
									tblSpawned[id] = nil
									--idData.gStaticAlive = false
									if DSMC_debugProcessDetail == true then env.info(("EMBD.updateSpawnedPosition airbase dead, removed")) end
								end
							else
								tblSpawned[id] = nil
								--idData.gStaticAlive = false
								if DSMC_debugProcessDetail == true then env.info(("EMBD.updateSpawnedPosition airbase missing, removed")) end
							end
							if DSMC_debugProcessDetail == true then
								env.info(("EMBD.updateSpawnedPosition airbase check complete"))
							end
						end				
					elseif tonumber(idData.gCat) == 6 then --- cargo
						for uId, uData in pairs(idData.gUnits) do
							if DSMC_debugProcessDetail == true then
								env.info(("EMBD.updateSpawnedPosition checking cargo " .. tostring(uData.uName)))
							end					
							local object	 	= StaticObject.getByName(uData.uName)				
							if object then
								if DSMC_debugProcessDetail == true then
									env.info(("EMBD.updateSpawnedPosition cargo life " .. tostring(object:getLife())))
								end							

								if object:getLife() > 1 then
									local unitPos  	= object:getPosition().p					
									uData.uPos = unitPos
									if DSMC_debugProcessDetail == true then env.info(("EMBD.updateSpawnedPosition udata updated")) end
								else
									tblSpawned[id] = nil
									--idData.gStaticAlive = false
									if DSMC_debugProcessDetail == true then env.info(("EMBD.updateSpawnedPosition cargo dead, removed")) end
								end
							else
								if id then
									tblSpawned[id] = nil
									--table.remove(tblSpawned, id) -- modified from "tonumber(id)"
									idData.gStaticAlive = false
									if DSMC_debugProcessDetail == true then env.info(("EMBD.updateSpawnedPosition cargo missing, removed")) end
									--tblDeadUnits[#tblDeadUnits + 1] = {unitId = tonumber(uData.uID), coalitionID = idData.gCoalition, countryID = idData.gCountry, staticTable = nil, objCategory = idData.gCat, objTypeName = uData.uType}
								end
							end
							if DSMC_debugProcessDetail == true then
								env.info(("EMBD.updateSpawnedPosition cargo check complete"))
							end
						end					
					end
				end
			end
		end
	end
	if DSMC_debugProcessDetail == true then
		env.info(("EMBD.updateSpawnedPosition ok"))
	end		
end

function EMBD.getOnGroundAcf()

	tblUncontrolledAcf = {}

	-- airbases and their positions read once, of every coalition: an aircraft parked on a ship or a base of
	-- another coalition (e.g. the neutral Hornets on the Cyprus r05 carrier, whose warehouse is blue) must still be put back in that warehouse,
	-- or each save loses the parked aircraft from the stock (6 Hornets per save on Cyprus r05)
	local abList = {}
	local abs = world.getAirbases()
	if abs then
		for _, aData in pairs(abs) do
			if aData and aData:isExist() then
				abList[#abList+1] = {ab = aData, p = Airbase.getPoint(aData)}
			end
		end
	end

	for i=0, 2 do -- neutrals too: their parked aircraft also leave the base warehouse at mission start

		local function checkGroups(groups)
			for _, gData in pairs(groups) do
				for _, uData in pairs( gData:getUnits() ) do
					if not uData:inAir() then
						local uPoint = uData:getPoint()
						local distMax = 10000
						local ab = nil
						for _, abData in ipairs(abList) do
							local d = getDist(abData.p, uPoint)
							if d and d < distMax then
								distMax = d
								ab = abData.ab
							end
						end

						if ab then
							local wh = ab:getWarehouse()
							tblUncontrolledAcf[#tblUncontrolledAcf+1] = {id = uData:getID(), u = uData, p = ab, w = wh}
						end
					end
				end
			end
		end

		checkGroups(coalition.getGroups(i, 0)) -- planes
		checkGroups(coalition.getGroups(i, 1)) -- helicopters
	end
end

-- the warehouse resource map is the same for every warehouse and does not change during the mission (2300+ entries):
-- read it once and reuse it, instead of rebuilding it for each airbase on every save
local whResMapCache = nil

function EMBD.getWarehouses()
	tblWarehousesContent = {}
	tblWarehousesWsTable = {}
	local wh_Table = world.getAirbases()
	--EMBD.dumpTable("wh_Table.lua", wh_Table)

	-- from uncontrolled
	EMBD.getOnGroundAcf()

	for _, fData in pairs(tblUncontrolledAcf) do
		tblAircraftInFlightFix[#tblAircraftInFlightFix+1] = fData
	end

	-- from wh table
	if DSMC_debugProcessDetail == true then env.info(("EMBD.aliveAcfWhAdder, started")) end
	EMBD.aliveAcfWhAdder()
	if DSMC_debugProcessDetail == true then env.info(("EMBD.aliveAcfWhAdder, done")) end
	
	for Aid, Adata in pairs(wh_Table) do
		if Adata and Adata:isExist() == true then
			local aptName = Adata:getName()
			local aptID	  = Adata:getID()
			local aptCoa = Adata:getCoalition()
			local aptWh = Adata:getWarehouse()
			local aptCat = Object.getCategory(Adata)

			local contentTbl = aptWh:getInventory()
			if whResMapCache == nil then
				whResMapCache = aptWh:getResourceMap()
			end
			local resMap = whResMapCache
			if Aid == 1 then
				tblWarehousesWsTable = resMap
			end

			if contentTbl and resMap and contentTbl.weapon then
				-- direct key lookup: the previous nested loop over the whole resource map was O(weapons x resMap)
				-- for each airbase and caused multi-second freezes on save in missions with many warehouses
				for cIdf, cData in pairs(contentTbl.weapon) do
					local wsData = resMap[cIdf]
					if wsData ~= nil then
						contentTbl.weapon[cIdf] = {qty = cData, wsd = wsData}
					end
				end
			end

			tblWarehousesContent[#tblWarehousesContent+1] = {name = aptName, id = aptID, coa = aptCoa, wh = contentTbl, cat = "base_unit", objCat = aptCat} -- , resmap = resourceMap
		end
	end

	EMBD.aliveAcfWhSubber()

	for tId, tData in pairs(tblAircraftInFlightFix) do
		for _, fData in pairs(tblUncontrolledAcf) do
			if fData.id == tData.id then
				tblAircraftInFlightFix[tId] = nil
			end
		end
	end

end

function EMBD.aliveAcfWhAdder()
	for fId, fData in pairs(tblAircraftInFlightFix) do
		local unit = fData.u
		if unit:isExist() then
			local t = unit:getTypeName()
			local place = fData.p
			if DSMC_debugProcessDetail == true then env.info(("EMBD.aliveAcfWhFixer, adding 1 " .. tostring(t) .. " to " .. tostring(place:getName()))) end
			fData.w:addItem(t, 1)
		end
	end
end

function EMBD.aliveAcfWhSubber()
	for fId, fData in pairs(tblAircraftInFlightFix) do
		local unit = fData.u
		if unit:isExist() then
			local t = unit:getTypeName()
			local place = fData.p
			if DSMC_debugProcessDetail == true then env.info(("EMBD.aliveAcfWhFixer, removing 1 " .. tostring(t) .. " to " .. tostring(place:getName()))) end
			fData.w:removeItem(t, 1)
		end
	end
end

function EMBD.getFlags()
	tblFlags = {}
	for i = 1, persistedFlags do
		local v = trigger.misc.getUserFlag(tostring(i))
		if v == 1 then
			v = true
		elseif v == 0 then
			v = false
		end
		tblFlags[i] = v

	end
end

EMBD.oncallworkflow = function(sanivar, recall)
	env.info(("EMBD.oncallworkflow sanivar: " .. tostring(sanivar) .. ", recall: " .. tostring(recall)))
	DSMC_allowStop = false

	if sanivar == "desanitized" then
		env.info(("EMBD.oncallworkflow (desan) saveProcess start"))
		--not used now
		local msg_duration = 0.05
		local prt_stack = 0.5
		cur_Stack = 0.5 -- start point


		if EMBD.saveCollecting == true then
			env.info(("EMBD.oncallworkflow a save is already collecting data, request skipped"))
			return
		end
		
		
		local function funcAirbases()
			EMBD.saveTable("tblAirbases", tblAirbases)
		end

		local function funcDeadUnits()
			EMBD.saveTable("tblDeadUnits", tblDeadUnits)
		end

		local function funcDeadScenObj()
			EMBD.saveTable("tblDeadScenObj", tblDeadScenObj)
		end

		local function funcUnitsUpdate()
			EMBD.saveTable("tblUnitsUpdate", tblUnitsUpdate)
		end	

		local function funcSpawned()
			EMBD.saveTable("tblSpawned", tblSpawned)
		end

		local function funcConquer()
			EMBD.saveTable("tblConquer", tblConquer)
		end			
		
		local function funcStaticChange()
			EMBD.saveTable("tblWarehouseChangeCoa", tblWarehouseChangeCoa)
		end		

		local function funcWarehouseTrack()
			EMBD.saveTable("tblWarehousesContent", tblWarehousesContent)
		end	

		local function funcFlagsTrack()
			EMBD.saveTable("tblFlags", tblFlags) -- , DSMC_lfs.writedir() .. "DSMC/Files/"
		end			
		
		local function funcCoaChangeTrack()
			EMBD.saveTable("tblCoaChanges", tblCoaChanges)
		end		

		local function saveProcess()
			trigger.action.outText("DSMC saved campaign informations", 10)
		end					
		
		-- file writes, scheduled one every prt_stack seconds once data collection is complete
		local function scheduleWrites()
			timer.scheduleFunction(funcAirbases, {}, timer.getTime() + cur_Stack)
			cur_Stack = cur_Stack + prt_stack
			timer.scheduleFunction(funcDeadUnits, {}, timer.getTime() + cur_Stack)
			cur_Stack = cur_Stack + prt_stack
			timer.scheduleFunction(funcDeadScenObj, {}, timer.getTime() + cur_Stack)
			cur_Stack = cur_Stack + prt_stack
			timer.scheduleFunction(funcUnitsUpdate, {}, timer.getTime() + cur_Stack)
			cur_Stack = cur_Stack + prt_stack
			timer.scheduleFunction(funcSpawned, {}, timer.getTime() + cur_Stack)
			cur_Stack = cur_Stack + prt_stack
			timer.scheduleFunction(funcConquer, {}, timer.getTime() + cur_Stack)
			cur_Stack = cur_Stack + prt_stack	
			timer.scheduleFunction(funcStaticChange, {}, timer.getTime() + cur_Stack)
			cur_Stack = cur_Stack + prt_stack	
			timer.scheduleFunction(funcWarehouseTrack, {}, timer.getTime() + cur_Stack)
			cur_Stack = cur_Stack + prt_stack	
			timer.scheduleFunction(funcFlagsTrack, {}, timer.getTime() + cur_Stack)
			cur_Stack = cur_Stack + prt_stack	
			timer.scheduleFunction(funcCoaChangeTrack, {}, timer.getTime() + cur_Stack)
			cur_Stack = cur_Stack + prt_stack			
	
			if recall == "recall" then
				timer.scheduleFunction(saveProcess, {}, timer.getTime() + cur_Stack)
			end
		
			if DSMC_debugProcessDetail == true then
				env.info(("EMBD.oncallworkflow (desan) scheduled files saving"))
			end
			cur_Stack = 0.5
		end

		if recall == "recall" then
			trigger.action.outText("DSMC info message: DSMC is saving the mission progress. It can take a while, don't force DCS to stop", 20)
		end

		-- data collection, one step per frame-ish (0.1 s) instead of all in the same frame, to avoid a stutter
		local collectSteps = {
			function() EMBD.getAptInfo() end,
			function() EMBD.sendUnitsData(env.mission) end,
			function() EMBD.changeWarehouseCoalition(env.mission) end,
			function() EMBD.updateSpawnedPosition(tblSpawned, env.mission) end,
			function() EMBD.getWarehouses() end,
			function() EMBD.getFlags() end,
		}
		local stepIndex = 0
		local function runNextStep()
			stepIndex = stepIndex + 1
			local step = collectSteps[stepIndex]
			if step then
				local ok, err = pcall(step)
				if not ok then
					-- same outcome as before (no files written for this save), but the lock is released
					EMBD.saveCollecting = false
					env.info(("EMBD.oncallworkflow collection step " .. tostring(stepIndex) .. " failed, save aborted: " .. tostring(err)))
					return
				end
				timer.scheduleFunction(runNextStep, {}, timer.getTime() + 0.1)
			else
				EMBD.saveCollecting = false
				scheduleWrites()
			end
		end
		EMBD.saveCollecting = true
		runNextStep()

	else
		if recall == "recall" then
			trigger.action.outText("DSMC info message: DSMC does not have writing permission, check manual: if not sufficient, report on discord", 20)
		end
	end
	env.info(("EMBD.oncallworkflow saveProcess finished"))
end

EMBD.preSaveCallback = nil
-- original save method, renamed and called from the timer below
EMBD.executeSAVEFunction = function(recall)
	env.info(("EMBD.executeSAVEFunction launched. recall = " .. tostring(recall)))
  
	if DSMC_ServerMode == true then
	  env.info(("EMBD.executeSAVE is in dedicated server mode"))
	  if DSMC_lfs and DSMC_io then
		EMBD.oncallworkflow("desanitized", recall)
	  else
		EMBD.runDesanMessage()
	  end
	else
	  env.info(("EMBD.executeSAVE is in standard mode"))
	  if DSMC_lfs and DSMC_io then
		EMBD.oncallworkflow("desanitized", recall)
	  end  
	end
	--EMBD.dumpTable("wh_after.lua", env.warehouses)
end

-- new entry to make the callback detached and allow DSMC to process any mission changes.
EMBD.executeSAVE = function(recall)
	env.info(("EMBD.executeSAVE launched. recall = " .. tostring(recall)))
	local oksave = false

	oksave = true

	if DSMC_mizName then
		env.info(("EMBD.executeSAVE DSMC_mizName (lower) = " .. tostring(string.lower(DSMC_mizName))))
		if string.find(string.lower(DSMC_mizName), "reset") or string.find(string.lower(DSMC_mizName), "create") then
			env.info(("EMBD.executeSAVE oksave activated! = " .. tostring(oksave)))
			oksave = true
		end
	else
		env.info(("EMBD.executeSAVE DSMC_mizName missing!"))
	end
		
	env.info(("EMBD.executeSAVE oksave  = " .. tostring(oksave)))
	if oksave == true then  -- (timer.getAbsTime() - timer.getTime0()) < limitTimeForFirstSave
		if EMBD.preSaveCallback ~= nil then
			EMBD.preSaveCallback()
		end
		
		timer.scheduleFunction(EMBD.executeSAVEFunction, recall, timer.getTime() + 0.1)
		
	else
		trigger.action.outText("DSMC info message: too soon to create a save point cause initial planning is still working. Please retry after some minutes", 30)
	end
end

EMBD.runDesanMessage = function()
	local function Desanmessage()
		trigger.action.outText("DSMC can't work as required!, you need to desanitize the server or change your options. Check manual!", 10)
		env.info(("DSMC can't work as required!, you need to desanitize the server or change your options. Check manual!"))
	end
	timer.scheduleFunction(Desanmessage, {}, timer.getTime() + 60)
end


--### EVENT HANDLERS

-- single dispatcher: DCS calls one handler per event instead of one per EMBD handler,
-- and each handler only receives the event ids it actually uses
EMBD.eventRoutes = {}
EMBD.eventDispatcher = {}
local eventDispatcherAdded = false
function EMBD.eventDispatcher:onEvent(event)
	local list = EMBD.eventRoutes[event.id]
	if list then
		for i = 1, #list do
			local h = list[i]
			local ok, err = pcall(h.onEvent, h, event) -- one failing handler must not stop the others
			if not ok then
				env.info(("EMBD event handler error, event " .. tostring(event.id) .. ": " .. tostring(err)))
			end
		end
	end
end

function EMBD.routeEvent(handler, ...)
	for _, eventName in ipairs({...}) do
		local id = world.event[eventName]
		if id then
			local list = EMBD.eventRoutes[id] or {}
			list[#list+1] = handler
			EMBD.eventRoutes[id] = list
		end
	end
	if not eventDispatcherAdded then
		world.addEventHandler(EMBD.eventDispatcher)
		eventDispatcherAdded = true
	end
end

local deadScenIndex = {}
local deadScenIndexFor = nil

EMBD.deathRecorder = {}
function EMBD.deathRecorder:onEvent(event)

	if event.id == world.event.S_EVENT_UNIT_LOST or event.id ==  world.event.S_EVENT_CRASH then --world.event.S_EVENT_DEAD
		if event.initiator then
			local SOcategory 	= pcallGetCategory(event.initiator)
			local SOpos 		= event.initiator:getPosition().p
			local SOtypeName	= event.initiator:getTypeName()	
			if DSMC_debugProcessDetail == true then env.info(("EMBD.deathRecorder death event ")) end

			if SOcategory and SOpos and SOtypeName then
				if type(SOcategory) == "number" and type(SOpos) == "table" and type(SOtypeName) == "string" then
				
					if SOcategory == 5 then -- map object
					
						mapObj_deathcounter = mapObj_deathcounter + 1
						if DSMC_debugProcessDetail == true then
							env.info(("EMBD.deathRecorder death event category 5, map object"))		
						end		
						
						-- name index of recorded scenery deaths, rebuilt only if tblDeadScenObj is replaced
						if deadScenIndexFor ~= tblDeadScenObj then
							deadScenIndex = {}
							for _, deadData in pairs(tblDeadScenObj) do
								deadScenIndex[tostring(deadData.objId)] = true
							end
							deadScenIndexFor = tblDeadScenObj
						end
						local objName = tostring(event.initiator:getName())
						local exist = deadScenIndex[objName] == true
						if exist and DSMC_debugProcessDetail == true then
							env.info(("EMBD.deathRecorder death event category 5, skipped cause already there"))
						end
						if exist == false then
							local Objdesc = event.initiator:getDesc()
							if Objdesc.life > 1 then

								local y = env.mission.date.Year
								local m = env.mission.date.Month
								local d = env.mission.date.Day

								local dayValue = nil

								if y and m and d then
									if type(y) == "number" and type(m) == "number" and type(d) == "number" then 
										dayValue = y*365+m*30+d -- (can't use os.time and os.date cause I can't be sure to have os available!)	
									end
								end

								tblDeadScenObj[#tblDeadScenObj + 1] = {id = mapObj_deathcounter, x = SOpos.x, y = SOpos.z, objId = event.initiator:getName(), SOdesc = Objdesc, deathDay = dayValue}
								deadScenIndex[objName] = true
							end
						end


					elseif SOcategory == 3 then 
						local ObjdescCat = event.initiator:getDesc().category
						local objCoalition		= nil
						local objCountry		= nil
						if DSMC_debugProcessDetail == true then
							env.info(("EMBD.deathRecorder death event category 3, static object"))	
							if DSMC_debugProcessDetail == true then env.info(("EMBD.deathRecorder Objdesc: " .. tostring(ObjdescCat))) end
							env.info(("EMBD.deathRecorder SOtypeName: " .. tostring(SOtypeName)))


						end							
						
						local y = env.mission.date.Year
						local m = env.mission.date.Month
						local d = env.mission.date.Day

						local dayValue = nil

						if y and m and d then
							if type(y) == "number" and type(m) == "number" and type(d) == "number" then 
								dayValue = y*365+m*30+d -- (can't use os.time and os.date cause I can't be sure to have os available!)	
							end
						end

						tblDeadUnits[#tblDeadUnits + 1] = {unitId = tonumber(event.initiator:getID()), objCategory = 3, deathDay = dayValue, coalitionID = objCoalition, countryID = objCountry}		

					elseif SOcategory == 1 then -- unit. Cargos, Bases and Weapons are left out 
					
						if DSMC_debugProcessDetail == true then
							env.info(("EMBD.deathRecorder death event di category 1, unit"))	
						end	

						local y = env.mission.date.Year
						local m = env.mission.date.Month
						local d = env.mission.date.Day

						local dayValue = nil

						if y and m and d then
							if type(y) == "number" and type(m) == "number" and type(d) == "number" then 
								dayValue = y*365+m*30+d -- (can't use os.time and os.date cause I can't be sure to have os available!)
							end
						end
					
						--dead
						local unitName		 	= nil
						local unitTable			= nil
						local unitPos			= nil
						local unitCategory		= nil
						local unitCoalition		= nil
						local unitCountry		= nil
						local unitTypeName		= nil
						local unitID			= nil
						local unitCatEnum		= nil
						local unitInfantry		= nil
						local unitShip			= nil
						
						local groupTable 	= {}
						if event.initiator then
							unitName 			= event.initiator:getName()
							if DSMC_debugProcessDetail == true then
								env.info(("EMBD.deathRecorder dead unit name: " .. tostring(unitName)))	
							end					
							unitTable 			= event.initiator -- Unit.getByName(unitName)
							if unitTable then
								unitPos 		= SOpos
								unitCategory 	= unitTable:getDesc().category
								unitCatEnum		= SOcategory
								unitCoalition 	= unitTable:getCoalition()
								unitCountry 	= unitTable:getCountry()
								unitTypeName	= SOtypeName
								unitID			= event.initiator:getID()
								unitInfantry	= event.initiator:hasAttribute("Infantry")
								unitShip		= event.initiator:hasAttribute("Ships")
							end
						end			
						
						if unitName and unitTable and unitCategory and unitCategory ~= 3 and unitInfantry == false and unitShip == false then
						
							local HiddenSet = true		
							
							local correctCategory = nil
							if unitCategory == 0 then
								correctCategory = "Planes"
							elseif unitCategory == 1 then
								correctCategory = "Helicopters"				
							elseif unitCategory == 2 then
								correctCategory = "Unarmed"
							elseif unitCategory == 4 then
								correctCategory = "Fortifications"				
							end
							
							local surface = land.getSurfaceType({x = unitPos.x, y = unitPos.z})

							local groupTable = nil
							if surface == 1 or surface == 2 or surface == 3 then
								DSMC_baseUcounter = DSMC_baseUcounter + 1
								DSMC_baseGcounter = DSMC_baseGcounter + 1
								groupTable = 	{
													["heading"] = 0,
													["route"] = 
													{
														["points"] = 
														{
															[1] = 
															{
																["alt"] = unitPos.y,
																["type"] = "",
																["name"] = "",
																["y"] = unitPos.z,
																["speed"] = 0,
																["x"] = unitPos.x,
																["formation_template"] = "",
																["action"] = "",
															}, -- end of [1]
														}, -- end of ["points"]
													}, -- end of ["route"]
													["groupId"] = DSMC_baseGcounter,
													["hidden"] = true,
													["units"] = 
													{
														[1] = 
														{
															["type"] = unitTypeName,
															["unitId"] = DSMC_baseUcounter,
															["livery_id"] = "autumn",
															["rate"] = 20,
															["y"] = unitPos.z,
															["x"] = unitPos.x,
															["name"] = "DSMC_CreatedStatic_unit_" .. tostring(DSMC_baseUcounter),
															["category"] = correctCategory,
															["canCargo"] = false,
															["heading"] = 0,
														}, -- end of [1]
													}, -- end of ["units"]
													["y"] = unitPos.z,
													["x"] = unitPos.x,
													["name"] = unitName .. "_dsmc_dd_" .. tostring(dayValue),
													["dead"] = true,
												} -- end of [1]			
							else
								groupTable = "none"
							end	
						
							tblDeadUnits[#tblDeadUnits + 1] = {unitId = tonumber(unitID), coalitionID = unitCoalition, countryID = unitCountry, staticTable = groupTable, objCategory = unitCatEnum, objTypeName = unitTypeName, deathDay = dayValue}
							if DSMC_debugProcessDetail == true then
								env.info(("EMBD.deathRecorder added unit"))	
							end	
						elseif unitShip == true then
							tblDeadUnits[#tblDeadUnits + 1] = {unitId = tonumber(unitID), unitShip = true}
							if DSMC_debugProcessDetail == true then
								env.info(("EMBD.deathRecorder added ship"))	
							end	
						elseif unitInfantry == true then
							tblDeadUnits[#tblDeadUnits + 1] = {unitId = tonumber(unitID), unitInfantry = true}
							if DSMC_debugProcessDetail == true then
								env.info(("EMBD.deathRecorder added infantry"))	
							end					
						end
					else
						if DSMC_debugProcessDetail == true then
							env.info(("EMBD.deathRecorder no object found, skip"))	
						end	
					end
				else
					if DSMC_debugProcessDetail == true then
						env.info(("EMBD.deathRecorder skip: SO variable type is wrong!"))	
					end	
				end
			else
				if DSMC_debugProcessDetail == true then
					env.info(("EMBD.deathRecorder skip: missing SO variables"))	
				end	
			end

			-- death in air fixers
			for fId, fData in pairs(tblAircraftInFlightFix) do
				if fData.u == event.initiator then
					tblAircraftInFlightFix[fId] = nil
				end
			end

		end
	end	
end


EMBD.coaChangeEventRecorder = {}
function EMBD.coaChangeEventRecorder:onEvent(event)
	if event.id == world.event.S_EVENT_KILL then
		if event.initiator and event.target and event.weapon then -- weapon required to be sure that the kill is no error
			if pcallGetCategory(event.initiator) == 1 or pcallGetCategory(event.initiator) == 3 then
				if pcallGetCategory(event.target) == 1 or pcallGetCategory(event.target) == 3 then
					local dead_coa 	= event.target:getCoalition()
					if dead_coa and dead_coa == 0 then
						if DSMC_debugProcessDetail == true then
							env.info(("EMBD.coaChangeEventRecorder death event on neutral object"))
						end
						local dead_ctry = event.target:getCountry()
						local init_coa 	= event.initiator:getCoalition()
						local other_coa = nil
						if init_coa == 1 then
							other_coa = 2
						elseif init_coa == 2 then
							other_coa = 1
						end
						if DSMC_debugProcessDetail == true then
							env.info(("EMBD.coaChangeEventRecorder other_coa = " .. tostring(other_coa)))
							env.info(("EMBD.coaChangeEventRecorder dead_ctry = " .. tostring(dead_ctry)))
						end				

						local exCoa = tblCoaChanges[dead_ctry]
						if exCoa then
							if exCoa ~= other_coa then
								tblCoaChanges[dead_ctry] = nil
							end
						else
							if DSMC_debugProcessDetail == true then
								env.info(("EMBD.coaChangeEventRecorder country " .. tostring(dead_ctry) .. " moved to coa " .. tostring(other_coa)))
							end
							tblCoaChanges[dead_ctry] = other_coa
						end

					end
				end
			end
			
		end
	end	
end


local takeofflandLocker = {}

EMBD.systemFail = {}
function EMBD.systemFail:onEvent(event)	
	if event.id == world.event.S_EVENT_HUMAN_FAILURE then 	
		local unit 			= event.initiator
		local unitTypeName	= event.initiator:getTypeName()
		local unitCoalition	= event.initiator:getCoalition()

		if DSMC_debugProcessDetail == true then
			env.info(("EMBD.systemFail ha registrato un danneggiamento, unità: " .. tostring(unitId)))
		end
	end
end


EMBD.baseCapture = {}
function EMBD.baseCapture:onEvent(event)	
	if event.id == world.event.S_EVENT_BASE_CAPTURED then --world.event.S_EVENT_HIT		
		if DSMC_debugProcessDetail == true then
			env.info(("EMBD.baseCapture event happened"))
		end	
		--env.info(("EMBD.baseCapture started"))
		local conquer = event.initiator
		local base = event.place
		if conquer and base then
			local conquerCoa = conquer:getCoalition()
			local conquerCountry = conquer:getCountry()
			local baseID = base:getID()
			local baseName = base:getName()
			--local baseDesc = base:getDesc()	
			local baseTYPE = nil		
			
			if base:hasAttribute("Airfields") then
				baseTYPE = "airports"
			else
				if not base:hasAttribute("Ships")  then -- and base:hasAttribute("Heliports")
					baseTYPE = "warehouses"
				end
			end	

			local proceed = true
			if baseTYPE == "warehouses" then
				if Object.getCategory(base) == 4 then
					local group = base:getGroup()
					if group then
						local groupName = group:getName()
						if string.find(groupName, ExclusionTag) then
							proceed = false
						end
					end
				end
			end

			if proceed == true then
				if DSMC_debugProcessDetail == true then
					--trigger.action.outText("EMBD.baseCapture ha registrato un cambio di fazione della base: " .. tostring(baseID), 10)
					env.info(("EMBD.baseCapture base name: " .. tostring(baseName) .. " has been captured by: " .. tostring(conquerCoa)))
				end	
				tblConquer[#tblConquer+1] = {id = baseID, name = baseName, coa = conquerCoa, country = conquerCountry, baseType = baseTYPE}
				--env.info(("EMBD.baseCapture tblConquer populated"))
			end
		else
			env.info(("EMBD.baseCapture FAILED to return conquer & base"))
		end
	end
end


EMBD.collectSpawned = {} 
function EMBD.collectSpawned:onEvent(event)
	if event.id == world.event.S_EVENT_BIRTH and timer.getTime0() < timer.getAbsTime() then
		if DSMC_debugProcessDetail == true then env.info(("EMBD.collectSpawned started")) end
		
		local uName = event.initiator:getName()

		-- check excluded
		local exclude = false
		if string.find(uName, ExclusionTag) then
			exclude = true
		end

		if exclude == false then
			local catRef = pcallGetCategory(event.initiator)
		
			if catRef == 1 then -- unit
				if event.initiator:hasAttribute("Air") == false then
					if not Unit.getPlayerName(event.initiator) then					
						if DSMC_debugProcessDetail == true then env.info(("EMBD.collectSpawned unit, non-player")) end
						local ei_gName = Unit.getGroup(event.initiator):getName()

						if ei_gName and type(ei_gName) == "string" then
							if string.find(ei_gName, "Downed Pilot") or string.find(string.lower(ei_gName), "dsmc_resupply_") then --  or string.find(ei_gName, ExclusionTag) -- or string.find(string.lower(ei_gName), "dropped") or string.find(string.lower(ei_gName), "Dropped") 
								if DSMC_debugProcessDetail == true then env.info(("EMBD.collectSpawned unit is a downed pilot, a dropped troop or an excluded unit, skipping: " .. tostring(ei_gName))) end
								return
							end
						end


						local ei = Unit.getGroup(event.initiator)
						local ei_pos = event.initiator:getPosition().p
						local ei_unitTableSource = ei:getUnits()
						local ei_unitTable = {}
						local ei_coalition = ei:getCoalition()
						local ei_country = event.initiator:getCountry()
						DSMC_baseGcounter = DSMC_baseGcounter + 1
						local ei_ID = DSMC_baseGcounter -- ei:getID()
						local ei_Altitude = land.getHeight({x = ei_pos.x, y = ei_pos.z})
						if DSMC_debugProcessDetail == true then env.info(("EMBD.collectSpawned unit data collected")) end

						if ei_unitTableSource and #ei_unitTableSource > 0 then
							for _id, _eiUnitData in pairs(ei_unitTableSource) do

								local unitHdg	= EMBD.getHeading(_eiUnitData, true)	
								local uPosition = _eiUnitData:getPosition().p

								if DSMC_trackspawnedinfantry == true then
									DSMC_baseUcounter = DSMC_baseUcounter + 1
									ei_unitTable[#ei_unitTable+1] = {uID = DSMC_baseUcounter, uName = _eiUnitData:getName(), uPos = uPosition, uHdg = unitHdg, uType = _eiUnitData:getTypeName(), uDesc = _eiUnitData:getDesc(), uAlive = true}
								else
									if not _eiUnitData:hasAttribute("Infantry") then  -- infantry wont't be tracked
										DSMC_baseUcounter = DSMC_baseUcounter + 1
										ei_unitTable[#ei_unitTable+1] = {uID = DSMC_baseUcounter, uName = _eiUnitData:getName(), uPos = uPosition, uHdg = unitHdg, uType = _eiUnitData:getTypeName(), uDesc = _eiUnitData:getDesc(), uAlive = true}
									end
								end
							end
						end
						if DSMC_debugProcessDetail == true then env.info(("EMBD.collectSpawned units data collected")) end
						if #ei_unitTable > 0 then
							if ei and not tblSpawned[ei_gName] then
								tblSpawnedcounter = tblSpawnedcounter + 1
								tblSpawned[ei_gName] = {gID = tonumber(ei_ID), gCat = catRef, gAlt= ei_Altitude, gName = ei_gName, gCoalition = ei_coalition, gCountry = ei_country, gType = "vehicle", gCounter = tblSpawnedcounter, gTable = ei, gPos = ei_pos, gUnits = ei_unitTable, gStaticAlive = true}
								if DSMC_debugProcessDetail == true then env.info(("EMBD.collectSpawned data added to tblSpawned")) end
							end
						end
						
					end

				else
					if DSMC_debugProcessDetail == true then env.info(("EMBD.collectSpawned unit is a flying thing, removed")) end
				end

			elseif catRef == 4 then -- FARP
				if DSMC_debugProcessDetail == true then env.info(("EMBD.collectSpawned FARP")) end
				local _eiUnitData = event.initiator
				local ei_gName = Airbase.getName(event.initiator)


				local ei = Airbase.getByName(ei_gName)
				local ei_pos = ei:getPosition().p
				local ei_unitTable = {}
				local ei_coalition = ei:getCoalition()
				local ei_country = event.initiator:getCountry()
				local ei_Altitude = land.getHeight({x = ei_pos.x, y = ei_pos.z})
				DSMC_baseGcounter = DSMC_baseGcounter + 1
				local ei_ID = DSMC_baseGcounter -- ei:getID()
				if DSMC_debugProcessDetail == true then env.info(("EMBD.collectSpawned FARP data collected, ei_gName: " .. tostring(ei_gName))) end
				
				if ei_gName then
					ei_unitTable[#ei_unitTable+1] = {uID = tonumber(_eiUnitData:getID()), uName = _eiUnitData:getName(), uPos = _eiUnitData:getPosition().p, uType = _eiUnitData:getTypeName(), uDesc = _eiUnitData:getDesc(), uAlive = true}
				end

				if ei and not tblSpawned[ei_gName] then
					tblSpawnedcounter = tblSpawnedcounter + 1
					if DSMC_debugProcessDetail == true then env.info(("EMBD.collectSpawned airbase_farp added")) end
					tblSpawned[ei_gName] = {gID = tonumber(ei_ID), gCat = catRef, gAlt= ei_Altitude, gName = ei_gName, gCoalition = ei_coalition, gCountry = ei_country, gType = "static", gCounter = tblSpawnedcounter, gTable = ei, gPos = ei_pos, gUnits = ei_unitTable, gStaticAlive = true}
				end

			elseif catRef == 6 then -- cargo
				if DSMC_debugProcessDetail == true then env.info(("EMBD.collectSpawned cargo")) end
				local _eiUnitData = event.initiator
				local ei_gName = StaticObject.getName(event.initiator)


				local ei = StaticObject.getByName(ei_gName)
				local ei_pos = ei:getPosition().p
				--local ei_unitTableSource = ei:getUnits()
				local ei_unitTable = {}
				local ei_coalition = ei:getCoalition()
				local ei_country = event.initiator:getCountry()
				DSMC_baseGcounter = DSMC_baseGcounter + 1
				local ei_ID = DSMC_baseGcounter -- ei:getID()
				local ei_Weight = event.initiator:getCargoWeight()

				if DSMC_debugProcessDetail == true then env.info(("EMBD.collectSpawned static, ei_gName " .. tostring(ei_gName))) end
				
				if ei_gName then
					ei_unitTable[#ei_unitTable+1] = {uID = tonumber(_eiUnitData:getID()), uName = _eiUnitData:getName(), uPos = _eiUnitData:getPosition().p, uType = _eiUnitData:getTypeName(), uDesc = _eiUnitData:getDesc(), uAlive = true, uWeight = ei_Weight}
				end

				if ei and not tblSpawned[ei_gName] then
					if DSMC_debugProcessDetail == true then env.info(("EMBD.collectSpawned static, adding " .. tostring(ei_gName) .. " to the tblSpawned table")) end
					tblSpawnedcounter = tblSpawnedcounter + 1
					tblSpawned[ei_gName] = {gID = tonumber(ei_ID), gCat = catRef, gAlt= ei_Altitude, gName = ei_gName, gCoalition = ei_coalition, gCountry = ei_country, gType = "static", gCounter = tblSpawnedcounter, gTable = ei, gPos = ei_pos, gUnits = ei_unitTable, gStaticAlive = true}					
				end		
				
			elseif catRef == 3 then -- static
				if DSMC_debugProcessDetail == true then env.info(("EMBD.collectSpawned static")) end
				local _eiUnitData = event.initiator
				local ei_gName = StaticObject.getName(event.initiator)


				local ei = StaticObject.getByName(ei_gName)
				if ei then
					local ei_pos = ei:getPosition().p
					local ei_unitTable = {}
					local ei_coalition = ei:getCoalition()
					local ei_country = event.initiator:getCountry()
					DSMC_baseGcounter = DSMC_baseGcounter + 1
					local ei_ID = DSMC_baseGcounter -- ei:getID()
					if DSMC_debugProcessDetail == true then env.info(("EMBD.collectSpawned static data collected, ei_gName: " .. tostring(ei_gName))) end
					
					if ei_gName then

						local unitHdg	= EMBD.getHeading(_eiUnitData, true)	
						local uPosition = _eiUnitData:getPosition().p

						ei_unitTable[#ei_unitTable+1] = {uID = tonumber(_eiUnitData:getID()), uName = _eiUnitData:getName(), uPos = uPosition, uHdg = unitHdg, uType = _eiUnitData:getTypeName(), uDesc = _eiUnitData:getDesc(), uAlive = true}
					end

					if ei and not tblSpawned[ei_gName] then
						tblSpawnedcounter = tblSpawnedcounter + 1
						if DSMC_debugProcessDetail == true then env.info(("EMBD.collectSpawned static added")) end
						tblSpawned[ei_gName] = {gID = tonumber(ei_ID), gCat = catRef, gAlt= ei_Altitude, gName = ei_gName, gCoalition = ei_coalition, gCountry = ei_country, gType = "static", gCounter = tblSpawnedcounter, gTable = ei, gPos = ei_pos, gUnits = ei_unitTable, gStaticAlive = true}			
					end
				end
			else
				if DSMC_debugProcessDetail == true then env.info(("EMBD.collectSpawned can't add object, category not found: " .. tostring(catRef))) end

			end
		end
	end
end


EMBD.sceneryDestroyRefresh = {}
function EMBD.sceneryDestroyRefresh:onEvent(event)
	if event.id == world.event.S_EVENT_MISSION_START then 

		trigger.action.setUserFlag("12345" , true )
		env.info(("EMBD.sceneryDestroyRefresh at mission start, flag set"))
		local function resetFlag()
			trigger.action.setUserFlag("12345" , false )
			env.info(("EMBD.sceneryDestroyRefresh at mission start, flag reset done"))
		end
		timer.scheduleFunction(resetFlag, {}, timer.getTime() + 5)
	end
end


EMBD.airDeathFixRecorder = {}
function EMBD.airDeathFixRecorder:onEvent(event)
	if event.id == world.event.S_EVENT_TAKEOFF then
		if DSMC_debugProcessDetail == true then env.info(("EMBD.airDeathFixRecorder started")) end
		
		local unit = event.initiator
		local place = event.place
		if place and unit then
			local uId = unit:getID()
			local warehouse = place:getWarehouse()
			tblAircraftInFlightFix[#tblAircraftInFlightFix+1] = {id = uId, u = unit, p = place, w = warehouse}
		end
	elseif event.id == world.event.S_EVENT_LAND then
		-- landed: no longer in flight. While it stays on the ground it is counted at the landing base by
		-- getOnGroundAcf, and when it despawns DCS adds it to that warehouse. Keeping the take-off entry
		-- counted it also at the departure base until the next save
		local unit = event.initiator
		if unit then
			for fId, fData in pairs(tblAircraftInFlightFix) do
				if fData.u == unit then
					tblAircraftInFlightFix[fId] = nil
				end
			end
		end
	end
end


function EMBD.sceneryDestroyRefreshRemote()
	local function setFlag()
		trigger.action.setUserFlag("12345" , true )
		env.info(("EMBD.sceneryDestroyRefreshRemote is a client, flag set done"))
	end	
	local function resetFlag()
		trigger.action.setUserFlag("12345" , false )
		env.info(("EMBD.sceneryDestroyRefreshRemote is a client, flag reset done"))
	end
	timer.scheduleFunction(setFlag, {}, timer.getTime() + 1)	
	timer.scheduleFunction(resetFlag, {}, timer.getTime() + 2)
end

EMBD.airbaseFuelIndex = {}
EMBD.fuelTest = {}
function EMBD.fuelTest:onEvent(event)
	if event.id == world.event.S_EVENT_BIRTH then 
		if event.initiator then
			if pcallGetCategory(event.initiator) == 1 then -- unit. if it's a unit, can have fuel
				local fuel = event.initiator:getFuel()
				
				if fuel then
					local isClient = event.initiator:getPlayerName()
					if fuel == 0 and isClient == false then
						local obj_pos = event.initiator:getPosition().p
						local obj_coa = event.initiator:getCoalition()
						local obj_type = event.initiator:getTypeName()
						local airbases = coalition.getAirbases(obj_coa)

						env.info(("EMBD.fuelTest removing object: " .. tostring(obj_type)))

						local distance_func = function(point1, point2)
							local xUnit = point1.x
							local yUnit = point1.z
							local xZone = point2.x
							local yZone = point2.z
							local xDiff = xUnit - xZone
							local yDiff = yUnit - yZone
							return math.sqrt(xDiff * xDiff + yDiff * yDiff)
						end


						if obj_pos and obj_coa and airbases then
							local nName = nil
							local nDist = 1000000000
							
							for id, data in pairs(airbases) do
								local afb_pos = data:getPosition().p
								if afb_pos then
									local d = distance_func(afb_pos, obj_pos)
									local n = data:getName()
									if d and n then
										if d < nDist then
											nDist = d
											nName = n
										end
									end
								end
							end

							if nName then
								env.info(("EMBD.fuelTest setting airbase not usable: " .. tostring(nName)))
								EMBD.airbaseFuelIndex[nName] = true
							end
						end
						event.initiator:destroy()
					end
				end
			end
		end
	end
end

--### FARP Workaround!
function EMBD.addFARPtoSpawned(object)
	if pcallGetCategory(object) == 4 then -- FARP
		env.info(("EMBD.addFARPtoSpawned farp"))
		local _eiUnitData = object
		local ei_gName = Airbase.getName(object)
		local ei = Airbase.getByName(ei_gName)
		local ei_pos = ei:getPosition().p
		local ei_unitTable = {}
		local ei_coalition = ei:getCoalition()
		local ei_country = object:getCountry()
		local ei_Altitude = land.getHeight({x = ei_pos.x, y = ei_pos.z})
		DSMC_baseGcounter = DSMC_baseGcounter + 1
		local ei_ID = DSMC_baseGcounter -- ei:getID()
		env.info(("EMBD.addFARPtoSpawned FARP data collected, ei_gName: " .. tostring(ei_gName)))
		
		if ei_gName then
			ei_unitTable[#ei_unitTable+1] = {uID = tonumber(_eiUnitData:getID()), uName = _eiUnitData:getName(), uPos = _eiUnitData:getPosition().p, uType = _eiUnitData:getTypeName(), uDesc = _eiUnitData:getDesc(), uAlive = true}
		end

		if ei and not tblSpawned[ei_gName] then
			tblSpawnedcounter = tblSpawnedcounter + 1
			env.info(("EMBD.addFARPtoSpawned FARP added"))
			tblSpawned[ei_gName] = {gID = tonumber(ei_ID), gCat = Object.getCategory(object), gAlt= ei_Altitude, gName = ei_gName, gCoalition = ei_coalition, gCountry = ei_country, gType = "static", gCounter = tblSpawnedcounter, gTable = ei, gPos = ei_pos, gUnits = ei_unitTable, gStaticAlive = true}
		end
	end

end

--### FUNCTION LAUNCH FEATURES

-- at the end this should be removed for the campaign... maybe?
EMBD.createRadioMenu = function()
	--local _basePath = missionCommands.addSubMenuForGroup(_groupId, "DSMC-CTLD")
	DSMC_Rmenu = missionCommands.addSubMenu("DSMC")
	if not DSMC_DisableF10save then
		trigger.action.outText("to save scenery progress, you can use the communication F10 menù and choose DSMC - save mission", 5)
		missionCommands.addCommand("Save scenery", DSMC_Rmenu, EMBD.executeSAVE, "recall")
		--missionCommands.addCommandForCoalition(coalition.side.RED, "Save scenery", DSMC_RmenuRed, EMBD.executeSAVE, "recall")
		
		--]]--
		--missionCommands.addCommand("DSMC - save progress", nil, EMBD.executeSAVE, "recall")
		
		if DSMC_debugProcessDetail == true then
			env.info(("EMBD.CreateRadioMenu ok"))
		end
	else
		env.info(("EMBD.CreateRadioMenu didn't load F10 menù save option cause DSMC_DisableF10save is true"))
	end
end

EMBD.scheduleAutosave = function()
	env.info(("EMBD.scheduleAutosave launched"))
	if DSMC_autosavefrequency then
		env.info(("EMBD.scheduleAutosave DSMC_autosavefrequency = " .. tostring(DSMC_autosavefrequency)))		
		EMBD.executeSAVE()
		env.info(("EMBD.scheduleAutosave automessage message printed!"))
	end
	timer.scheduleFunction(EMBD.scheduleAutosave, {}, timer.getTime() + tonumber(DSMC_autosavefrequency))
end


EMBD.setDestroyedObjectAtStart = function()
	local function fxc()
		trigger.action.setUserFlag("12345" , true )
		local function resetFlag()
			trigger.action.setUserFlag("12345" , false )
			env.info(("EMBD.sceneryDestroyRefresh is a client, flag reset done"))
		end
		timer.scheduleFunction(resetFlag, {}, timer.getTime() + 1)
	end
	timer.scheduleFunction(fxc, {}, timer.getTime() + 1)
end

--### SET FUNCTIONS

--do functions
--EMBD.getFreeCountry()

local checkOptions = function()
	env.info(("EMBD: DSMC_code = " .. tostring(DSMC_code)))
	env.info(("EMBD: DSMC variable settings: DSMC_debugProcessDetail = " ..tostring(DSMC_debugProcessDetail)))
	env.info(("EMBD: DSMC variable settings: DSMC_autosavefrequency = " ..tostring(DSMC_autosavefrequency)))
	env.info(("EMBD: DSMC variable settings: DSMC_AutosaveExit_timer = " ..tostring(DSMC_AutosaveExit_timer)))

	if DSMC_code == "DSMC" then
		
		EMBD.routeEvent(EMBD.deathRecorder, "S_EVENT_UNIT_LOST", "S_EVENT_CRASH")
		EMBD.routeEvent(EMBD.coaChangeEventRecorder, "S_EVENT_KILL")
		EMBD.routeEvent(EMBD.systemFail, "S_EVENT_HUMAN_FAILURE")
		EMBD.routeEvent(EMBD.baseCapture, "S_EVENT_BASE_CAPTURED")
		EMBD.routeEvent(EMBD.collectSpawned, "S_EVENT_BIRTH")
		EMBD.routeEvent(EMBD.sceneryDestroyRefresh, "S_EVENT_MISSION_START")
		EMBD.routeEvent(EMBD.airDeathFixRecorder, "S_EVENT_TAKEOFF")
		EMBD.routeEvent(EMBD.airDeathFixRecorder, "S_EVENT_LAND")

		EMBD.routeEvent(EMBD.fuelTest, "S_EVENT_BIRTH") -- after collectSpawned, as before
		EMBD.setDestroyedObjectAtStart()
		EMBD.getAptInfo(true)

		-- mex
		trigger.action.outText("DSMC is active in this mission", 10)
		if not DSMC_multy then
			trigger.action.outText("DSMC is in single player mode: you must remember to save the mission on your own!", 5)
		end

		-- sets
		ExclusionTag				= DSMC_ExclusionTag or "DSMC_NoUp"

		-- functions
		timer.scheduleFunction(EMBD.createRadioMenu, nil, timer.getTime() + 1)
		

		if DSMC_debugProcessDetail == true then
			local function dumpThreats()
				EMBD.dumpTable("EMBD.tblThreatsRange.lua", EMBD.tblThreatsRange, "int")
			end
			timer.scheduleFunction(dumpThreats, {}, timer.getTime() + 2)
		end


		if DSMC_autosavefrequency and DSMC_multy and DSMC_io and DSMC_lfs then
			timer.scheduleFunction(EMBD.scheduleAutosave, {}, timer.getTime() + tonumber(DSMC_autosavefrequency))
		end
		
		if DSMC_AutosaveExit_timer then
			if DSMC_AutosaveExit_timer > 0 then
				local function autostop()
					if DSMC_allowStop == false then
						trigger.action.outText("DSMC is trying to restart the server! land or disconnect as soon as you can: DSMC will try again in 10 minutes", 10)		
						timer.scheduleFunction(autostop, {}, timer.getTime() + 600)
					else
						timer.scheduleFunction(autostop, {}, timer.getTime() + 10)
					end
				end
				timer.scheduleFunction(autostop, {}, timer.getTime() + tonumber(DSMC_AutosaveExit_timer))
			end
		end

		-- debug
		if DSMC_debugProcessDetail then
			env.info(("EMBD: DSMC variable settings: DSMC_debugProcessDetail = " ..tostring(DSMC_debugProcessDetail)))
			env.info(("EMBD: DSMC variable settings: DSMC_autosavefrequency = " ..tostring(DSMC_autosavefrequency)))
			env.info(("EMBD: DSMC variable settings: DSMC_AutosaveExit_timer = " ..tostring(DSMC_AutosaveExit_timer)))
		end

		if DSMC_debugProcessDetail == true then
			env.info(("EMBD set setErrorMessageBoxEnabled : true"))
			env.info(("EMBD DSMC_ExclusionTag : " .. tostring(DSMC_ExclusionTag)))
			env.info(("EMBD set ExclusionTag : " .. tostring(ExclusionTag)))
			env.info(("EMBD set WRHS_module_active : " .. tostring(WRHS_module_active)))
		end
		
		if wsTypesTbl and DSMC_debugProcessDetail == true then
			env.info(("DSMC wsTypesTbl exist"))
		end

		EMBD.scheduleCTLDsupport()
		EMBD.oncallworkflow("desanitized")
		env.info((ModuleName .. ": Loaded EMBD in the new way"))
	else
		env.info((ModuleName .. ": DSMC EMBD not loaded, mission does not have the tag"))
	end

end
timer.scheduleFunction(checkOptions, {}, timer.getTime() + 1)

EMBD.updateTimedCall = function()
	if updateTimedCall then
		for tlId, tlData in pairs(takeofflandLocker) do
			if (timer.getTime()- tlData.time) > 30 then
				takeofflandLocker[tlId] = nil
				--table.remove(takeofflandLocker, tlId)
			end
		end
	end
	timer.scheduleFunction(EMBD.updateTimedCall, {}, timer.getTime() + 30)
end

-- CTLD support code
EMBD.update_ctld_Tables = function(addHelos, addVehicles)
	env.info("DSMC:  update_ctld_Tables looking for ME helo, IFV, APC for add transport table and infantry groups")
	for _coalitionName, _coalitionData in pairs(env.mission.coalition) do		
		if (_coalitionName == 'red' or _coalitionName == 'blue')
				and type(_coalitionData) == 'table' then
			if _coalitionData.country then --there is a country table
				for _, _countryData in pairs(_coalitionData.country) do

					if type(_countryData) == 'table' then
						for _objectTypeName, _objectTypeData in pairs(_countryData) do
							if _objectTypeName == "vehicle" or _objectTypeName == "helicopter" then

								if ((type(_objectTypeData) == 'table')
										and _objectTypeData.group
										and (type(_objectTypeData.group) == 'table')
										and (#_objectTypeData.group > 0)) then

									for _groupId, _group in pairs(_objectTypeData.group) do
										if _group and _group.units and type(_group.units) == 'table' then
											local infantryCount = 0
											local unitCount = 0		
											local groupName = _group.name
											local Table_group = Group.getByName(groupName)
											local check_JTAC = false
											if Table_group then
												local Table_group_ID = Table_group:getID()
																			
												for _unitNum, _unit in pairs(_group.units) do
													--if _unitNum == 1 then
														-- DICTPROBLEM
														--local unitName = env.getValueDictByKey(_unit.name)
														local unitName = _unit.name

														if unitName then

															local unit = Unit.getByName(unitName)
															if unit then
																if unit:getLife() > 0 then
																	unitCount = unitCount + 1
																	local unitID = unit:getID()
																	if unit:hasAttribute("APC") or unit:hasAttribute("IFV") or unit:hasAttribute("Trucks") then -- preload a ground group in everyone
																		if addVehicles == true then
																			table.insert(ctld.transportPilotNames, unitName)
																			
																			local unit_typeName = unit:getTypeName()
																			if unit_typeName then
																				if unit:hasAttribute("Trucks") then
																					ctld.unitLoadLimits[unit_typeName] = 24
																					ctld.unitActions[unit_typeName] = {crates=true, troops=true}
																				elseif unit:hasAttribute("APC") then
																					ctld.unitLoadLimits[unit_typeName] = 8
																					ctld.unitActions[unit_typeName] = {crates=false, troops=true}
																				elseif unit:hasAttribute("IFV") then
																					ctld.unitLoadLimits[unit_typeName] = 4    
																					ctld.unitActions[unit_typeName] = {crates=false, troops=true}
																				end
																			end     

																			env.info("DSMC:  update_ctld_Tables: unit " .. tostring(unitName) .. " is an APC or IFV, ctld.transportPilotNames updated")																
																		end

																	elseif addHelos == true and unit:hasAttribute("Helicopters") then
																		table.insert(ctld.transportPilotNames, unitName)
																		env.info("DSMC:  update_ctld_Tables: unit " .. tostring(unitName) .. " is an helo, ctld.transportPilotNames updated")																						
																	
																	elseif unit:hasAttribute("Infantry") then
																		infantryCount = infantryCount +1
																		--if unit:hasAttribute("MANPADS") then
																		--    check_JTAC = true
																		--end
																	end
																end
															end
														end
													--end
												end
											end
											
											if infantryCount == unitCount and infantryCount > 0 and addVehicles == true then -- make group with only infantry transportable by default
												local groupTable = Group.getByName(groupName)
												if groupTable then												
													if not ctld.extractableGroups[groupName] then
														table.insert(ctld.extractableGroups, groupName)
														env.info("DSMC:  update_ctld_Tables: group ".. tostring(groupName) .. " of units added as extractable")													
													end
												end
											end
										end
									end
								end
							elseif _objectTypeName == "static" then
								if ((type(_objectTypeData) == 'table')
										and _objectTypeData.group
										and (type(_objectTypeData.group) == 'table')
										and (#_objectTypeData.group > 0)) then
									for _groupId, _group in pairs(_objectTypeData.group) do
										if _group and _group.units and type(_group.units) == 'table' then								
											if _group.dead == false then
												for _unitNum, _unit in pairs(_group.units) do
													local unitName = _unit.name
													if unitName then		
														local unitTable = StaticObject.getByName(unitName)
														local unitCoa = nil
														if unitTable then
															unitCoa = unitTable:getCoalition()
														end

														if _unit.category == "Fortifications" and _unit.type == "outpost" then           
															env.info("DSMC:  update_ctld_Tables: checking FOB, found outpost object:" .. tostring(unitName))	
															local stObject = StaticObject.getByName(unitName)
															if stObject then																	
																local centerposUnit = stObject:getPosition().p
																if centerposUnit then
																	env.info("DSMC:  update_ctld_Tables: checking FOB, outpost has position")
																	
																	local foundUnits = {}
																	local volS = {
																	id = world.VolumeType.SPHERE,
																	params = {
																		point = centerposUnit,
																		radius = 150
																	}
																	}
																	
																	local ifFound = function(foundItem, val)
																		env.info("DSMC:  update_ctld_Tables: checking FOB, proximity object found")	                                                            
																		if foundItem:getTypeName() == "TACAN_beacon" then
																			env.info("DSMC:  update_ctld_Tables: checking FOB, object is a beacon")	 
																			foundUnits[#foundUnits + 1] = foundItem:getName()
																			return true
																		end
																	end                                                           
																	world.searchObjects(Object.Category.UNIT, volS, ifFound)
																	
																	if table.getn(foundUnits) > 0 then -- there's a beacon nearby an outpost: it's a FOB                                                            
																		
																		--adding FOB
																		table.insert(ctld.logisticUnits, unitName)
																		env.info("DSMC:  update_ctld_Tables: checking FOB, outpost added as FOB")	 
																		--if ctld.troopPickupAtFOB == true then
																		table.insert(ctld.builtFOBS, unitName)			
																		--end							
																		env.info("DSMC:  update_ctld_Tables: unit " .. tostring(unitName) .. " is an outpost, ctld.logisticUnits updated")	                                                            
																		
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
	env.info("DSMC:  update_ctld_Tables done")
end

EMBD.scheduleCTLDsupport = function()
	local timesec = timer.getTime() + 15
	env.info((ModuleName .. ": checking CTLD needed support code in " .. tostring(timesec) .. " seconds"))
	local launchCTLDsupport = function()
		if ctld then

			ctld.nextUnitId = DSMC_baseUcounter
			ctld.nextGroupId = DSMC_baseGcounter
			ctld.getNextUnitId = function()
				DSMC_baseUcounter = DSMC_baseUcounter + 1
				return DSMC_baseUcounter
			end
			ctld.getNextGroupId = function()
				DSMC_baseGcounter = DSMC_baseGcounter + 1
				return DSMC_baseGcounter
			end

			local a = DSMC_ctld_var1 or false
			local b = DSMC_ctld_var2 or false
			env.info(ModuleName .. " AddHeloOnBirth DSMC_ctld_var1 " .. tostring(a))
			env.info(ModuleName .. " AddHeloOnBirth DSMC_ctld_var2 " .. tostring(b))

			EMBD.update_ctld_Tables(a, b)

			if a or b then
				function ctld.getGroupId(_unit)
					return _unit:getGroup():getID()
				end
			end

			EMBD.AddHeloOnBirth = {}
			function EMBD.AddHeloOnBirth:onEvent(event)	
				if event.id == world.event.S_EVENT_BIRTH and event.initiator then
					if pcallGetCategory(event.initiator) == 1 then
						local unit 			= event.initiator
						if unit then
							local unitID = unit:getID()	
							local unitName = unit:getName()									
							if a == true and unit:hasAttribute("Helicopters") then
								table.insert(ctld.transportPilotNames, tostring(unitName))
								env.info(ModuleName .. " AddHeloOnBirth unitName " .. tostring(unitName) .. " is an helo, ctld.transportPilotNames updated")
							end	
						end
					end
				end
			end
			EMBD.routeEvent(EMBD.AddHeloOnBirth, "S_EVENT_BIRTH")	

			EMBD.AddVehicleOnBirth = {}
			function EMBD.AddVehicleOnBirth:onEvent(event)	
				if event.id == world.event.S_EVENT_BIRTH and event.initiator then
					if pcallGetCategory(event.initiator) == 1 then
						local unit 			= event.initiator
						if unit then
							local unitID = unit:getID()	
							local unitName = unit:getName()									
							if a == true and unit:hasAttribute("APC") or unit:hasAttribute("IFV") or unit:hasAttribute("Trucks") then
								if b == true then
									table.insert(ctld.transportPilotNames, unitName)

									env.info(ModuleName .. " AddVehicleOnBirth unit " .. tostring(unitName) .. " is an APC or IFV, ctld.transportPilotNames updated")

								end
							end	
						end
					end
				end
			end
			EMBD.routeEvent(EMBD.AddVehicleOnBirth, "S_EVENT_BIRTH")	

			EMBD.AddInfantriesOnBirth = {}
			function EMBD.AddInfantriesOnBirth:onEvent(event)	
				if	b == true then
					if event.id == world.event.S_EVENT_BIRTH and event.initiator then
						if pcallGetCategory(event.initiator) == 1 then	
							local unit = event.initiator
							if unit then
								--local unitID = unit:getID()					
								if unit:hasAttribute("Infantry") then

									env.info(ModuleName .. " AddInfantriesOnBirth unit " .. tostring(unit:getName()) .. " is an infantry, evaluating group composition")

									
									local group = unit:getGroup()
									if group then
										local countTot = 0
										local countInf = 0
										local unitsCoa = nil
										for units_id, units_data in pairs(group:getUnits()) do
											countTot = countTot + 1
											if units_data:hasAttribute("Infantry") then
												countInf = countInf +1
												unitsCoa = units_data:getCoalition()
											end
										end
										
										if countInf == countTot and unitsCoa then

											env.info(ModuleName .. " AddInfantriesOnBirth all units in the group are infantry")
											local groupID = group:getID()
											local groupName = group:getName()
											local placefree = true
											if not ctld.extractableGroups[groupName] then
												table.insert(ctld.extractableGroups, groupName)
				
												if unitsCoa == 1 then
													table.insert(ctld.droppedTroopsRED, groupName)
													env.info(ModuleName .. " added group to RED dropped: " .. tostring(groupName))
												elseif unitsCoa == 2 then
													table.insert(ctld.droppedTroopsBLUE, groupName)
													env.info(ModuleName .. " added group to BLUE dropped: " .. tostring(groupName))
												else 
													table.insert(ctld.droppedTroopsNEUTRAL, groupName)
													env.info(ModuleName .. " added group to RED dropped: " .. tostring(groupName))
												end
				
												env.info(ModuleName .. " AddInfantriesOnBirth group of units added as extractable")
											end
										end
									end
								end			
							end
						end
					end					
				end
			end
			EMBD.routeEvent(EMBD.AddInfantriesOnBirth, "S_EVENT_BIRTH")

		end
	end

	timer.scheduleFunction(launchCTLDsupport, {}, timesec)
end
--~=
