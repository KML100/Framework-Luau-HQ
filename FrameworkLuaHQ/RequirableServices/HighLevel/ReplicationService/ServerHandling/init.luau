------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--// DESCRIPTION //--
------------------------------------------------------------------------------------------------------------------------------------------------------------------------

-- NAME: ServerHandling

------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--// CODE //--
------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local FLHQ = require(ReplicatedStorage.FrameworkLuaHQ)

local InternalService = FLHQ("InternalService")
local ObjectService = FLHQ("ObjectService")
local ConfigService = FLHQ("ConfigService") ConfigService:Load("ReplicationService")
local NetworkService = FLHQ("NetworkService")
local CollectService = FLHQ("CollectService")

local ServerWrapper = require(script.ServerWrapper)

type SelfType = {
	_ReplicationTable :any,
	_ProxyTable :any,
	
	_CollectionInstance :any,
	
	_ChannelRemote :any,

	_AllowedPlayers :any,
}

local ServerHandling = {}

function ServerHandling.New(Channel :string, Table, GuardCallback)

	local self :SelfType = {}
	
	self["<RL>_ReplicationTable"] = Table
	self["<RL>_ProxyTable"] = "__ALLOC__"
	
	self["<RL>_CollectionInstance"] = CollectService(nil)
	
	self["<RL>_ChannelRemote"] = NetworkService(Channel, ConfigService.NETWORK_MAX_YIELD_TIME)

	self["<RL>_AllowedPlayers"] = {}

	return ObjectService(script, self, Channel, GuardCallback)
end

ServerHandling["<M>Initialize"] = function(self :SelfType, Channel, GuardCallback)
	
	local HasSnapshot = {}
	local AllowedPlayers = self._AllowedPlayers
	self._CollectionInstance(Players.PlayerRemoving:Connect(function(Player)
		HasSnapshot[Player.UserId] = nil
		AllowedPlayers[Player.UserId] = nil
	end))
	
	local RemoteActionTable = {
		[ConfigService.REQUEST_TYPE_PERMISSION] = function(Player :Player)
			if AllowedPlayers[Player.UserId] then return end
	
			if GuardCallback(Player) then
				AllowedPlayers[Player.UserId] = Player
	
				self._ChannelRemote:Send(Player, ConfigService.REQUEST_TYPE_PERMISSION, true)
			
				return
			end

			self._ChannelRemote:Send(Player, ConfigService.REQUEST_TYPE_PERMISSION, true)

			warn("Player Not Allowed In Channel! ", Player.Name, Channel)

			return
		end,
		
		[ConfigService.REQUEST_TYPE_SNAPSHOT] = function(Player :Player)
			if not AllowedPlayers[Player.UserId] then return end
			if HasSnapshot[Player.UserId] then return end
			HasSnapshot[Player.UserId] = Player

			self._ChannelRemote:Send(Player, ConfigService.REQUEST_TYPE_SNAPSHOT, self._ReplicationTable)

			return
		end,
	}
	
	self._ProxyTable = ServerWrapper:WrapData(self, self._ReplicationTable, function()
		print(self._ReplicationTable)
	end)

	self._CollectionInstance(self._ChannelRemote(function(Player :Player, RequestType)
		
		local RemoteAction = RemoteActionTable[RequestType]
		if RemoteAction then RemoteAction(Player) return end
		
		Player:Kick("Are we probing now? Good idea, may I suggest you a ban?")
	end))
end

ServerHandling["<I>GetProxy"] = function(self :SelfType)
	return self._ProxyTable
end

ServerHandling["<I>Stop"] = function(self :SelfType)
	table.clear(self._AllowedPlayers)
	self._CollectionInstance:Destroy()
end

return ServerHandling
