------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--// DESCRIPTION //--
------------------------------------------------------------------------------------------------------------------------------------------------------------------------

-- NAME: ReplicationService

------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--// CODE //--
------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local ClientHandling = require(script.ClientHandling)
local ServerHandling = require(script.ServerHandling)

local ReplicationService = {}

local CurrentlyReplicating = {}
function ReplicationService:StartReplication(Channel :string, Table, GuardCallback :(Player :Player) -> (boolean))
	if CurrentlyReplicating[Channel] then error("Tried To Replicate On One Channel Twice! ", Channel) end
	
	return ServerHandling.New(Channel, Table, GuardCallback)
end

local CachedChannels = {}
function ReplicationService:RequstReplication(Channel :string)
	
	local CachedChannel = CachedChannels[Channel]
	if CachedChannel then return CachedChannel end
	
	return ClientHandling.New(Channel)
end

return ReplicationService
