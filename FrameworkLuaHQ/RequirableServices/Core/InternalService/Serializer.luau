------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--// DESCRIPTION //--
------------------------------------------------------------------------------------------------------------------------------------------------------------------------

-- NAME: Serializer

------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--// CODE //--
------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local TOKEN_FALSE = "_0FF"
local TOKEN_TRUE = "_1TT"
local TOKEN_VECTOR3 = "_VC3"
local TOKEN_CFRAME = "_CFR"

local EncodingTable = {
	["number"] = function(Value)
		return tostring(Value)
	end,
	
	["string"] = function(Value)
		return '"'..Value..'"'
	end,
	
	["boolean"] = function(Value)
		if Value then return TOKEN_TRUE end
		return TOKEN_FALSE
	end,
	
	["Vector3"] = function(Value)
		local ValueString = string.format("%f,%f,%f",Value.X, Value.Y, Value.Z)
		return "["..TOKEN_VECTOR3..","..ValueString.."]"
	end,
	
	["CFrame"] = function(Value)
		local ComponentX, ComponentY, ComponentZ,
		MatrixR00, MatrixR01, MatrixR02,
		MatrixR10, MatrixR11, MatrixR12,
		MatrixR20, MatrixR21, MatrixR22 = Value:GetComponents()

		local ValueString = string.format(
			"%f,%f,%f,%f,%f,%f,%f,%f,%f,%f,%f,%f",
			ComponentX, ComponentY, ComponentZ,
			MatrixR00, MatrixR01, MatrixR02,
			MatrixR10, MatrixR11, MatrixR12,
			MatrixR20, MatrixR21, MatrixR22
		)

		return "["..TOKEN_CFRAME..","..ValueString.."]"
	end,	
}

local function ConcatPair(String, Key, Entry)
	return String..Key..":"..Entry
end

local Serializer = {}

local function RecursiveEncode(Table, EncodedString)
	EncodedString = EncodedString.."["
	
	local FirstIteration = true
	for Key, Value in Table do
		
		if not FirstIteration then EncodedString = EncodedString.."," else FirstIteration = false end
		if typeof(Value) == typeof({}) then EncodedString = ConcatPair(EncodedString, tostring(Key), RecursiveEncode(Value, "")) continue end
		
		local EncodingFunction = EncodingTable[typeof(Value)]
		if not EncodingFunction then error("Unidentified Value While Encoding!") end

		EncodedString = ConcatPair(EncodedString, tostring(Key), EncodingFunction(Value))
	end
	
	EncodedString = EncodedString.."]"
	return EncodedString
end

function Serializer:Encode(Table)
	return RecursiveEncode(Table, "")
end

--// The only two vibe coded functions in the whole framework. Behold Deepseeks greatest work, LMAO.
local function ParseValue(String, Pos)
	if String:sub(Pos, Pos) == "[" then
		-- Vector3 token
		if String:sub(Pos, Pos + 4) == "[_VC3" and String:sub(Pos + 5, Pos + 5) == "," then
			local EndPos = String:find("]", Pos, true)
			local Data = String:sub(Pos + 6, EndPos - 1)
			local X, Y, Z = Data:match("([^,]+),([^,]+),([^,]+)")
			return Vector3.new(tonumber(X), tonumber(Y), tonumber(Z)), EndPos + 1
		end

		-- CFrame token
		if String:sub(Pos, Pos + 4) == "[_CFR" and String:sub(Pos + 5, Pos + 5) == "," then
			local EndPos = String:find("]", Pos, true)
			local Data = String:sub(Pos + 6, EndPos - 1)
			local Parts = {}
			for Part in Data:gmatch("[^,]+") do
				table.insert(Parts, tonumber(Part))
			end
			return CFrame.new(table.unpack(Parts)), EndPos + 1
		end

		-- Nested table
		return RecursiveDecode(String, Pos)
	end

	-- Quoted string
	if String:sub(Pos, Pos) == '"' then
		local EndPos = String:find('"', Pos + 1, true)
		if not EndPos then
			error("Decoder: unterminated string at position " .. Pos)
		end
		return String:sub(Pos + 1, EndPos - 1), EndPos + 1
	end

	-- Primitive: read until ',' or ']'
	local EndPos = String:find("[,%]]", Pos)
	local Raw, NewPos
	if EndPos then
		Raw = String:sub(Pos, EndPos - 1)
		NewPos = EndPos
	else
		Raw = String:sub(Pos)
		NewPos = #String + 1
	end

	if Raw == "_1TT" then return true, NewPos end
	if Raw == "_0FF" then return false, NewPos end

	local Num = tonumber(Raw)
	if Num then return Num, NewPos end
	return Raw, NewPos
end

function RecursiveDecode(String, Pos)
	Pos = Pos + 1 -- skip '['
	local Result = {}

	if String:sub(Pos, Pos) == "]" then
		return Result, Pos + 1
	end

	while true do
		-- Parse key (everything up to first ':')
		local ColonPos = String:find(":", Pos, true)
		if not ColonPos then
			error("Decoder: missing ':' at position " .. Pos)
		end
		local Key = String:sub(Pos, ColonPos - 1)
		Pos = ColonPos + 1

		-- Parse value
		local Value
		Value, Pos = ParseValue(String, Pos)

		-- Decode key type
		local NumKey = tonumber(Key)
		if NumKey then
			Result[NumKey] = Value
		else
			Result[Key] = Value
		end

		local Char = String:sub(Pos, Pos)
		if Char == "]" then
			return Result, Pos + 1
		elseif Char == "," then
			Pos = Pos + 1
		else
			error("Decoder: unexpected character '" .. Char .. "' at position " .. Pos)
		end
	end
end

function Serializer:Decode(String)
	local Result = RecursiveDecode(String, 1)
	return Result
end
return Serializer
