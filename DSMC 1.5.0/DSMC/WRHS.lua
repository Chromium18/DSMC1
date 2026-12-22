-- Dynamic Sequential Mission Campaign -- WAREHOUSES module

local ModuleName  	= "WRHS"
local MainVersion 	= HOOK.DSMC_MainVersion
local SubVersion 	= HOOK.DSMC_SubVersion
local Build 		= HOOK.DSMC_Build
local Date			= HOOK.DSMC_Date

--## LIBS
local base 			= _G
module('WRHS', package.seeall)
local require 		= base.require		
local io 			= require('io')
local lfs 			= require('lfs')
local os 			= require('os')

HOOK.writeDebugDetail(ModuleName .. ": local required loaded")

-- ## LOCAL VARIABLES
WRHSloaded						= false
tblWarehouses					= nil

-- the live inventory read in the mission lists only what is still in stock: an aircraft type or a
-- weapon that dropped to 0 is missing from it. Those must be written as 0, or the saved warehouse
-- keeps the previous amount and every loss down to the last airframe or weapon comes back
local function findLiveContent(list, whId)
	for _, aData in pairs(list) do
		if tonumber(aData.id) == tonumber(whId) and type(aData.wh) == "table" then
			return aData.wh
		end
	end
	return nil
end

local function updateAircraftAmounts(whData, live, whId)
	local stock = live.aircraft or {}
	local zeroed = 0
	for _, aCatData in pairs(whData.aircrafts) do
		for aType, aTypeData in pairs(aCatData) do
			if type(aTypeData) == "table" then
				local n = stock[aType] or 0
				if n == 0 and (aTypeData.initialAmount or 0) > 0 then
					zeroed = zeroed + 1
				end
				aTypeData.initialAmount = n
			end
		end
	end
	if zeroed > 0 then
		HOOK.writeDebugDetail(ModuleName .. ": updateWarehouses whId " .. tostring(whId) .. ", aircraft types out of stock set to 0: " .. tostring(zeroed))
	end
end

local function updateWeaponAmounts(whData, live, whId)
	local qty = {}
	for wpnId, wpnData in pairs(live.weapon or {}) do
		if type(wpnData) == 'table' then
			if type(wpnData.wsd) == 'table' and type(wpnData.wsd[4]) == "number" then
				local k = wsTypeToString(wpnData.wsd)
				qty[k] = math.max(qty[k] or 0, wpnData.qty or 0)
			end
		else
			HOOK.writeDebugBase(ModuleName .. ": updateWarehouses wpnId " .. tostring(wpnId) .. " ERROR: something has been added in the wrong way or with DCS bug")
		end
	end
	local zeroed = 0
	for _, iData in pairs(whData.weapons) do
		-- an entry with an incomplete wsType cannot be matched: it is left as it is
		if type(iData) == "table" and type(iData.wsType) == "table" and type(iData.wsType[4]) == "number" then
			local wConv = {}
			for i = 1, 4 do wConv[i] = iData.wsType[i] end
			local n = qty[wsTypeToString(wConv)] or 0
			if n == 0 and (iData.initialAmount or 0) > 0 then
				zeroed = zeroed + 1
			end
			iData.initialAmount = n
		end
	end
	if zeroed > 0 then
		HOOK.writeDebugDetail(ModuleName .. ": updateWarehouses whId " .. tostring(whId) .. ", weapons out of stock set to 0: " .. tostring(zeroed))
	end
end

function updateWarehouses(tblContent, tempWarehouses)

	HOOK.writeDebugDetail(ModuleName .. ": updateWarehouses cycle started")

	if tblContent and tempWarehouses then

		local tblContent_a = {}
		local tblContent_w = {}
		for cId, cData in pairs(tblContent) do
			if type(cData.id) == "number" then -- find a more solid way?
				tblContent_a[#tblContent_a+1] = cData

			elseif type(cData.id) == "string" then
				tblContent_w[#tblContent_w+1] = cData
			end
		end
		HOOK.writeDebugDetail(ModuleName .. ": updateWarehouses tblContent_w and a created")
		--UTIL.dumpTable("tblContent_a.lua", tblContent_a, "int")
		--UTIL.dumpTable("tblContent_w.lua", tblContent_w, "int")

		for whCat, whTbl in pairs(tempWarehouses) do -- cycle in warehouse table
			if whCat == "airports" then
				HOOK.writeDebugDetail(ModuleName .. ": updateWarehouses checking airports")
				for whId, whData in pairs(whTbl) do -- cycle in warehouse table

					-- set specific values as on
					--whData.allowHotStart = false
					--whData.dynamicSpawn = true

					if HOOK.WRHS_real then
						HOOK.writeDebugDetail(ModuleName .. ": physical convoys mode active, resetting wh to zero: " .. tostring(whId))
						whData.OperatingLevel_Eqp 	= 0
						whData.OperatingLevel_Air 	= 0
						whData.OperatingLevel_Fuel 	= 0
					end

					-- small interposition to update airbaseTbl
					if tblAirbases then
						for aId, aData in pairs(tblContent_a) do
							if tonumber(aData.id) == tonumber(whId) then
								for bId, bData in pairs(tblAirbases) do
									if aData.name == bData.name then
										--HOOK.writeDebugDetail(ModuleName .. ": updating tblAirbases: " .. tostring(aData.name))
										bData.unlimitedFuel = whData.unlimitedFuel
										bData.unlimitedAcf = whData.unlimitedAircrafts
										bData.unlimitedWpn= whData.unlimitedMunitions
									end
								end
							end
						end
					end
					
					-- do fuel
					if whData.unlimitedFuel == false then
						--HOOK.writeDebugDetail(ModuleName .. ": updateWarehouses whId " .. tostring(whId) .. " fuel limited")
						for aId, aData in pairs(tblContent_a) do
							if tonumber(aData.id) == tonumber(whId) then
								for aCat, aCont in pairs(aData.wh) do
									if aCat == "liquids" then
										--HOOK.writeDebugDetail(ModuleName .. ": updateWarehouses whId " .. tostring(whId) .. " fuel data found and set")
										whData.jet_fuel.InitFuel 			= aCont[0]/1000
										whData.gasoline.InitFuel 			= aCont[1]/1000
										whData.methanol_mixture.InitFuel 	= aCont[2]/1000
										whData.diesel.InitFuel 				= aCont[3]/1000
									end
								end
							end
						end
					end

					-- do aircrafts
					if whData.unlimitedAircrafts == false then
						local live = findLiveContent(tblContent_a, whId)
						if live then
							updateAircraftAmounts(whData, live, whId)
						end
					end

					-- do items
					if whData.unlimitedMunitions == false then
						--HOOK.writeDebugDetail(ModuleName .. ": updateWarehouses whId " .. tostring(whId) .. " weapons limited")
						local live = findLiveContent(tblContent_a, whId)
						if live then
							updateWeaponAmounts(whData, live, whId)
						end
					end
				end

			elseif whCat == "warehouses" then

				--HOOK.writeDebugDetail(ModuleName .. ": updateWarehouses checking warehouses")
				for whId, whData in pairs(whTbl) do -- cycle in warehouse table

					--whData.dynamicSpawn = true
					-- small interposition to update airbaseTbl
					if tblAirbases then
						for aId, aData in pairs(tblContent_w) do
							if tonumber(aData.id) == tonumber(whId) then
								for bId, bData in pairs(tblAirbases) do
									if aData.name == bData.name then
										--HOOK.writeDebugDetail(ModuleName .. ": updating tblAirbases: " .. tostring(aData.name))
										bData.unlimitedFuel = whData.unlimitedFuel
										bData.unlimitedAcf = whData.unlimitedAircrafts
										bData.unlimitedWpn= whData.unlimitedMunitions
									end
								end
							end
						end
					end


					if HOOK.WRHS_real then
						--HOOK.writeDebugDetail(ModuleName .. ": physical convoys mode active, resetting wh to zero")
						whData.OperatingLevel_Eqp 	= 0
						whData.OperatingLevel_Air 	= 0
						whData.OperatingLevel_Fuel 	= 0
					end

					-- do fuel
					if whData.unlimitedFuel == false then
						for aId, aData in pairs(tblContent_w) do
							if tonumber(aData.id) == tonumber(whId) then
								for aCat, aCont in pairs(aData.wh) do
									if aCat == "liquids" then
										whData.jet_fuel.InitFuel 			= aCont[0]/1000
										whData.gasoline.InitFuel 			= aCont[1]/1000
										whData.methanol_mixture.InitFuel 	= aCont[2]/1000
										whData.diesel.InitFuel 				= aCont[3]/1000
									end
								end
							end
						end
					end

					-- do aircrafts
					if whData.unlimitedAircrafts == false then
						local live = findLiveContent(tblContent_w, whId)
						if live then
							updateAircraftAmounts(whData, live, whId)
						end
					end

					-- do items
					if whData.unlimitedMunitions == false then
						--HOOK.writeDebugDetail(ModuleName .. ": updateWarehouses whId " .. tostring(whId) .. " weapons limited")
						local live = findLiveContent(tblContent_w, whId)
						if live then
							updateWeaponAmounts(whData, live, whId)
						end
					end

				end

			end
		end

		return tempWarehouses

	else
		HOOK.writeDebugDetail(ModuleName .. ": updateWarehouses missing variables")
	end
end

function warehouseUpdateCycle(tblWarehousesContent, tblWh)

	HOOK.writeDebugDetail(ModuleName .. ": warehouseUpdateCycle start!")

	local updatedWh = updateWarehouses(tblWarehousesContent, tblWh)

	if updatedWh then
		tblWarehouses = updatedWh
		HOOK.writeDebugDetail(ModuleName .. ": warehouseUpdateCycle updated wh")
	else
		HOOK.writeDebugDetail(ModuleName .. ": warehouseUpdateCycle didn't work!")
	end
end



HOOK.writeDebugBase(ModuleName .. ": Loaded " .. MainVersion .. "." .. SubVersion .. "." .. Build .. ", released " .. Date)
WRHSloaded = true
