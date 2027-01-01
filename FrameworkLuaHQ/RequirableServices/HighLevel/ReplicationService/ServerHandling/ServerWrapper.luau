------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--// DESCRIPTION //--
------------------------------------------------------------------------------------------------------------------------------------------------------------------------

-- NAME: ServerWrapper

------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--// CODE //--
------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FLHQ = require(ReplicatedStorage.FrameworkLuaHQ)
local InternalService = FLHQ("InternalService")
local ConfigService = FLHQ("ConfigService") ConfigService:Load("ReplicationService")

local RAW_GET_KEYWORDS = "SELF"

local function ReplicateData(Handle, Path, Index, Value)
	for _, Player in pairs(Handle._AllowedPlayers) do
		Handle._ChannelRemote:Send(Player, ConfigService.REQUEST_TYPE_REPLICATION, Path, Index, Value)
	end
end

local function IncrementPath(OldPath, Index)
	local NewPath = table.clone(OldPath)
	table.insert(NewPath, Index)
	return NewPath
end

local ServerWrapper = {}

function ServerWrapper:CreateProxy(Handle, Data, Path, Proxy, DEBUG_CALLBACK)

	local Children = table.clone(Proxy)
	table.clear(Proxy)

	local MetaTable = {}

	MetaTable.__index = function(_, Index)
		
		local ChildProxy = Children[Index]
		if ChildProxy then return ChildProxy end

		return Data[Index]
	end

	MetaTable.__newindex = function(_, Index, Value)

		print(Index, Value)

		if not (type(Value) == "table") then 
			Data[Index] = Value
			Children[Index] = nil

			ReplicateData(Handle, Path, Index, Value)
			return	
		end

		local ClonedValue = InternalService:DeepCloneTable(Value)
		print(Index, ClonedValue)

		Data[Index] = ClonedValue
		print(Data[Index])

		DEBUG_CALLBACK()

		Children[Index] = ServerWrapper:AddRecursively(Handle, Value, ClonedValue, IncrementPath(Path, Index), {})

		ReplicateData(Handle, Path, Index, ClonedValue)
	end

	MetaTable.__iter = function(_, LastIndex)
		return next, Data
	end

	MetaTable.__len = function()
		return #Data
	end

	setmetatable(Proxy, MetaTable)
end

function ServerWrapper:AddRecursively(Handle, Data, ClonedData, Path, Visited)
	if Visited[ClonedData] then return Visited[ClonedData] end
	Visited[ClonedData] = Data

	InternalService:ClearTableExcept(Data, {"table"})

	for Index, Value in pairs(Data) do
		Data[Index] = ServerWrapper:AddRecursively(Handle, Value, ClonedData[Index], IncrementPath(Path, Index), Visited)
	end

	ServerWrapper:CreateProxy(Handle, ClonedData, Path, Data)

	return Data
end

function ServerWrapper:WrapRecursively(Handle, Data, Path, Visited, DEBUG_CALLBACK)
	if Visited[Data] then return Visited[Data] end

	local Proxy = {}
	Visited[Data] = Proxy

	for Index, Value in pairs(Data) do
		if not (type(Value) == "table") then continue end
		Proxy[Index] = ServerWrapper:WrapRecursively(Handle, Value, IncrementPath(Path, Index), Visited, DEBUG_CALLBACK)
	end

	ServerWrapper:CreateProxy(Handle, Data, Path, Proxy, DEBUG_CALLBACK)

	return Proxy
end

function ServerWrapper:WrapData(Handle, Data, DEBUG_CALLBACK)
	return ServerWrapper:WrapRecursively(Handle, Data, {}, {}, DEBUG_CALLBACK)
end

return ServerWrapper