------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--// DESCRIPTION //--
------------------------------------------------------------------------------------------------------------------------------------------------------------------------

-- NAME: ClientHandling

------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--// CODE //--
------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local FLHQ = require(ReplicatedStorage.FrameworkLuaHQ)

local Player = Players.LocalPlayer

local ObjectService = FLHQ("ObjectService")
local ConfigService = FLHQ("ConfigService") ConfigService:Load("ReplicationService")
local NetworkService = FLHQ("NetworkService")
local AtomService = FLHQ("AtomService")
local CollectService = FLHQ("CollectService")

type SelfType = {
	
	_Data :any,
	_ObserverTree :any,
	
	_ChannelRemote :any,
	
	_CollectionInstance :any,
	
	_CanReplicate :boolean,
	_Disconnected :boolean,
}

local function RepeatUntill(TryCallback, CountCallback)
	if TryCallback() then return true end
	
	local Count = 0
	repeat
		if CountCallback(Count) then return false end
		RunService.Stepped:Wait()
		Count += 1
		
	until TryCallback()
	
	return true
end

local ReguestHandling = {
	[ConfigService.REQUEST_TYPE_PERMISSION] = function(self :SelfType, CanReplicate, ...)
		if not CanReplicate then self:Disconnect() return end

		self._CanReplicate = true
	end,
	
	[ConfigService.REQUEST_TYPE_SNAPSHOT] = function(self :SelfType, Data, ...)
		if self._Data then return end

		self._Data = Data
	end,
	
	[ConfigService.REQUEST_TYPE_REPLICATION] = function(self :SelfType, Path, Index, Value)
		
		if not RepeatUntill(function()
				if self._Data then return true end
			end, function()
				if self._Disconnected then return true end
			end) 
		then return end

		local CurrentDataNode = self._Data
		local CurrentObserverNode, ValidObserver = self._ObserverTree, true
		for _, Key in ipairs(Path) do
			CurrentDataNode = CurrentDataNode[Key]
			
			if not ValidObserver then continue end
			
			local NextObserverNode = CurrentObserverNode[Key]
			if not NextObserverNode then ValidObserver = false continue end
			
			CurrentObserverNode = NextObserverNode
		end
		
		CurrentDataNode[Index] = Value

		if not ValidObserver then return end
		
		local ObserverCallback = CurrentObserverNode[ConfigService.INDEX_CALLBACK_INDENTIFIER..tostring(Index)]
		if not ObserverCallback then return end
		
		local ReturnValue = ObserverCallback(Value)
		if ReturnValue == nil then return end
		
		CurrentDataNode[Index] = ReturnValue
	end,	
}

local ClientHandling = {}

function ClientHandling.New(Channel :string)

	local self :SelfType = {}
	
	self["<RL>_Data"] = "__ALLOC__"
	self["<RL>_ObserverTree"] = {}
	
	self["<RL>_ChannelRemote"] = NetworkService(Channel, ConfigService.NETWORK_MAX_YIELD_TIME)
	
	self["<RL>_CollectionInstance"] = CollectService(nil)
	
	self["<L>_CanReplicate"] = false
	self["<L>_Disconnected"] = false
	
	return ObjectService(script, self)
end

ClientHandling["<M>Initialize"] = function(self :SelfType)
	
	self._CollectionInstance(self._ChannelRemote(function(RequestType, ...)
		local HandlingFunction = ReguestHandling[RequestType]
		if not HandlingFunction then return end
		
		HandlingFunction(self, ...)
	end))
	
	if not RepeatUntill(function() return self._CanReplicate end, 
		function(Count)
			if Count >= ConfigService.HANDSHAKE_MAX_YIELD_TIME then Player:Kick(ConfigService.HANDSHAKE_TIMEOUT_KICK_MSG) return true end
			if not (Count%ConfigService.HANDSHAKE_INTERVALTS == 0) then return false end
		
			self._ChannelRemote:Send(ConfigService.REQUEST_TYPE_PERMISSION)
			
			return self._Disconnected
		end) 
	then return end
	
	if not RepeatUntill(function() return self._Data end, 
		function(Count)
			if Count >= ConfigService.HANDSHAKE_MAX_YIELD_TIME then Player:Kick(ConfigService.HANDSHAKE_TIMEOUT_KICK_MSG) return true end
			if not (Count%ConfigService.HANDSHAKE_INTERVALTS == 0) then return false end

			self._ChannelRemote:Send(ConfigService.REQUEST_TYPE_SNAPSHOT)
			
			return self._Disconnected
		end) 
	then return end
end

ClientHandling["<I>Observe"] = function(self :SelfType, Path, Index, Callback)

	local CurrentNode = self._ObserverTree
	for _, Key in ipairs(Path) do
		
		local NextNode = CurrentNode[Key]
		if not NextNode then NextNode = {} CurrentNode[Key] = NextNode end
		
		CurrentNode = NextNode
	end
	
	CurrentNode[ConfigService.INDEX_CALLBACK_INDENTIFIER..tostring(Index)] = Callback
	
	return {
		Disconnect = function()
			CurrentNode[ConfigService.INDEX_CALLBACK_INDENTIFIER..tostring(Index)] = nil
		end,
	}
end

ClientHandling["<I>GetData"] = function(self :SelfType)
	
	if not RepeatUntill(function() return self._Data end, 
		function()
			return self._Disconnected
		end) 
	then return {} end
	
	print(self._Data)
	
	return self._Data
end

ClientHandling["<I>Disconnect"] = function(self :SelfType)
	if self._Disconnected then return end
	self._Disconnected = true
	
	self._CollectionInstance:Destroy()
end

return ClientHandling
