------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--// DESCRIPTION //--
------------------------------------------------------------------------------------------------------------------------------------------------------------------------

-- NAME: InternalService
-- VERSION: N/A
-- AUTHOR: KML100

------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--// CODE //--
------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local HttpService = game:GetService("HttpService")

local Serializer = require(script.Serializer)

local MAX_THREAD_TRY_COUNT = 5

local ThreadPool = {}
local ThreadPoolSize = 0

local InternalService = {}

local function PooledThreadExecution(Thread, Callback, ...)
	if not Thread then return end
	
	Callback(...)
	
	ThreadPoolSize += 1
	table.insert(ThreadPool, Thread)
end

local function NewThread()
	
	local Thread = coroutine.create(function()
		while true do
			PooledThreadExecution(coroutine.yield())
		end
	end)

	InternalService:SafeCoroutineResume(Thread)
	
	return Thread
end

local function RecursiveDeepClone(Table, Visitted)
	if Visitted[Table] then return Visitted[Table] end

	local ClonedTable = {}
	Visitted[Table] = ClonedTable

	for Key, Entry in pairs(Table) do
		if type(Entry) ~= "table" then ClonedTable[Key] = Entry continue end
		ClonedTable[Key] = RecursiveDeepClone(Entry, Visitted)
	end

	return ClonedTable
end

local function RecursiveDeepClear(Table, Visitted)
	if Visitted[Table] then return end
	Visitted[Table] = true

	for Key, Entry in pairs(Table) do
		if not (type(Entry) ~= "table") then Table[Key] = nil continue end
		
		RecursiveDeepClear(Entry, Visitted)
	end
end

function InternalService:SafeCoroutineResume(Coroutine, ...)
	if not (coroutine.status(Coroutine) == "suspended") then return false, nil end

	local Success, Return = coroutine.resume(Coroutine, ...)
	if not Success then warn(Return) return false end

	return Success, Return
end

function InternalService:TaskSafePooledThread(TryCount, Callback, ...)
	
	local Thread = ThreadPool[ThreadPoolSize]
	if not Thread then Thread = NewThread() ThreadPoolSize = 1 end

	local Success = InternalService:SafeCoroutineResume(Thread, Thread, Callback, ...)
	if Success then 
		ThreadPool[ThreadPoolSize] = nil
		ThreadPoolSize -= 1
		return
	end
	
	if TryCount >= MAX_THREAD_TRY_COUNT then error("Max Retry Count Exceeded!") end

	ThreadPool[ThreadPoolSize] = nil
	InternalService:TaskSafePooledThread(TryCount +1, Callback, ...)
end

function InternalService:TaskPooledThread(Callback, ...)
	InternalService:TaskSafePooledThread(0, Callback, ...)	
end

function InternalService:FireCallbacks(CallbackTable, ...)
	for _, CallbackData in pairs(CallbackTable) do

		local Callback = CallbackData.Callback
		if not CallbackData.Async then Callback(...) continue end

		InternalService:TaskPooledThread(Callback, ...)		
	end	
end

function InternalService:ClearTableExcept(TableToClear, ExceptionList)
	
	local ExceptionHash = {}
	for _, ExceptionName in pairs(ExceptionList) do
		ExceptionHash[ExceptionName] = true
	end
	
	for Key, Value in pairs(TableToClear) do
		if ExceptionHash[type(Value)] then continue end
		
		TableToClear[Key] = nil
	end
end

function InternalService:PrintBitsFromBuffer(Buffer)
	
	local BufferLength = buffer.len(Buffer)
	local BitString = ""
	for Index=0, BufferLength -1 do
		BitString = BitString..tostring(buffer.readbits(Buffer, Index, 1))
	end

	print(BitString)
end

function InternalService:DeepCloneTable(TableToClone)
	return RecursiveDeepClone(TableToClone, {})
end

function InternalService:DeepClearTable(TableToClear)
	return RecursiveDeepClear(TableToClear, {})
end

function InternalService:GetThreadPoolData()
	return ThreadPool, ThreadPoolSize
end

--// HOX HOX, JSON ENCODING SILENTLY DROPS HASH KEYS IF ARRAY ELEMENTS PRESENT NEVER USE JSON FUNCTIONS EVER AGAIN!!!
function InternalService:EncodeTable(...)
	return Serializer:Encode(table.pack(...))
end

function InternalService:DecodeTable(String)
	return table.unpack(Serializer:Decode(String))
end

function InternalService:NewUUID()
	return HttpService:GenerateGUID(false)
end

return InternalService
