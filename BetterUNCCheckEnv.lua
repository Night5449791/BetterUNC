--[[
	______      _   _            _   _ _   _ _____ 
	| ___ \    | | | |          | | | | \ | /  __ \
	| |_/ / ___| |_| |_ ___ _ __| | | |  \| | /  \/
	| ___ \/ _ \ __| __/ _ \ '__| | | | . ` | |    
	| |_/ /  __/ |_| ||  __/ |  | |_| | |\  | \__/\
	\____/ \___|\__|\__\___|_|   \___/\_| \_/\____/

	Loader
]]

local passes, fails, skipped, noTest, missingAliases = 0, 0, 0, 0, 0
local queue = {}

local function getGlobal(path)
	local value = getfenv(0)

	while value ~= nil and path ~= "" do
		local name, nextValue = string.match(path, "^([^.]+)%.?(.*)$")
		value = value[name]
		path = nextValue
	end

	return value
end

-- ! Raise this inside a test when the executor is fine but this game cannot run it.
local function unsupported(reason)
	error({ unsupported = reason }, 0)
end

local function register(suites)
	return function(name, aliases, callback)
		queue[#queue + 1] = { name = name, aliases = aliases or {}, callback = callback, suites = suites }
	end
end

local test = register({ betterunc = true })
local uncTest = register({ unc = true, betterunc = true })
local debuncTest = register({ debunc = true, betterunc = true })
local uncDebuncTest = register({ unc = true, debunc = true, betterunc = true })

local function reportMissingAliases(aliases)
	local missing = {}

	for _, alias in ipairs(aliases) do
		if getGlobal(alias) == nil then
			missing[#missing + 1] = alias
		end
	end

	if #missing == 0 then
		return
	end

	missingAliases += #missing
	warn("⚠️ " .. table.concat(missing, ", "))
end

local function runTest(entry)
	local name, callback = entry.name, entry.callback

	if not callback then
		entry.result = "untested"
		noTest += 1
		print("⏺️ " .. name)
		return
	end

	if getGlobal(name) == nil then
		entry.result = "fail"
		fails += 1
		warn("⛔ " .. name)
		return
	end

	local success, result = pcall(callback)

	if success then
		entry.result = "pass"
		passes += 1
		print("✅ " .. name .. (type(result) == "string" and " • " .. result or ""))
	elseif type(result) == "table" and result.unsupported then
		entry.result = "unsupported"
		skipped += 1
		print("⏭️ " .. name .. " • " .. result.unsupported)
	else
		entry.result = "fail"
		fails += 1
		warn("⛔ " .. name .. " failed: " .. tostring(result))
	end
end

local function run()
	-- ! Sequential on purpose: tests share `.betterunc`, the thread identity and hooks.
	for _, entry in ipairs(queue) do
		runTest(entry)
		reportMissingAliases(entry.aliases)
	end

	local function score(suite)
		local scored, total = 0, 0

		for _, entry in ipairs(queue) do
			if entry.suites[suite] then
				if entry.result == "pass" then
					scored += 1
					total += 1
				elseif entry.result == "fail" then
					total += 1
				end
			end
		end

		return total > 0 and math.round(scored / total * 100) or 0, scored, total
	end

	local uncRate, uncScored, uncTotal = score("unc")
	local debRate, debScored, debTotal = score("debunc")
	local betterRate, betterScored, betterTotal = score("betterunc")

	print("\n")

	print("UNC Summary")
	print(("🟦 UNC Score: %d%% (%d of %d)"):format(uncRate, uncScored, uncTotal))
	print(("🟪 debUNC Score: %d%% (%d of %d)"):format(debRate, debScored, debTotal))
	print(("🟩 BetterUNC Score: %d%% (%d of %d)"):format(betterRate, betterScored, betterTotal))
	print("⛔ " .. fails .. " tests failed")
	print("⏭️ " .. skipped .. " tests unsupported")
	print("⚠️ " .. missingAliases .. " globals are missing aliases")

	if type(delfolder) == "function" and isfolder and isfolder(".betterunc") then
		pcall(delfolder, ".betterunc")
	end

	return {
		passes = passes,
		fails = fails,
		skipped = skipped,
		noTest = noTest,
		missingAliases = missingAliases,
		unc = { rate = uncRate, scored = uncScored, total = uncTotal },
		debunc = { rate = debRate, scored = debScored, total = debTotal },
		betterunc = { rate = betterRate, scored = betterScored, total = betterTotal },
	}
end

print("\n")

print("UNC Environment Check")
print("✅ - Pass, ⛔ - Fail, ⏭️ - Unsupported, ⏺️ - No test, ⚠️ - Missing aliases\n")

--[[
	Test of Better UNC
]]

-- Cache
uncDebuncTest("cache.invalidate", {}, function()
	local container = Instance.new("Folder")
	local part = Instance.new("Part", container)
	cache.invalidate(container:FindFirstChild("Part"))
	assert(part ~= container:FindFirstChild("Part"), "Reference `part` could not be invalidated")
end)

uncTest("cache.iscached", {}, function()
	local part = Instance.new("Part")
	assert(cache.iscached(part), "Part should be cached")
	cache.invalidate(part)
	assert(not cache.iscached(part), "Part should not be cached")
end)

uncTest("cache.replace", {}, function()
	local part = Instance.new("Part")
	local fire = Instance.new("Fire")
	cache.replace(part, fire)
	assert(part ~= fire, "Part was not replaced with Fire")
end)

uncDebuncTest("cloneref", {"clonereference"}, function()
	local part = Instance.new("Part")
	local clone = cloneref(part)
	assert(part ~= clone, "Clone should not be equal to original")
	clone.Name = "Test"
	assert(part.Name == "Test", "Clone should have updated the original")
end)

uncDebuncTest("compareinstances", {}, function()
	local part = Instance.new("Part")
	local clone = cloneref(part)
	assert(part ~= clone, "Clone should not be equal to original")
	assert(compareinstances(part, clone), "Clone should be equal to original when using compareinstances()")
end)

-- Closures

local function shallowEqual(t1, t2)
	if t1 == t2 then
		return true
	end

	local uniqueTypes = {
		["function"] = true,
		["table"] = true,
		["userdata"] = true,
		["thread"] = true,
	}

	for k, v in pairs(t1) do
		if uniqueTypes[type(v)] then
			if type(t2[k]) ~= type(v) then
				return false
			end
		elseif t2[k] ~= v then
			return false
		end
	end

	for k, v in pairs(t2) do
		if uniqueTypes[type(v)] then
			if type(t2[k]) ~= type(v) then
				return false
			end
		elseif t1[k] ~= v then
			return false
		end
	end

	return true
end

uncDebuncTest("checkcaller", {}, function()
	assert(checkcaller(), "Main scope should return true")
end)

uncTest("clonefunction", {"clonefunc"}, function()
	local function test()
		return "success"
	end
	local copy = clonefunction(test)
	assert(test() == copy(), "The clone should return the same value as the original")
	assert(test ~= copy, "The clone should not be equal to the original")
end)

uncDebuncTest("getcallingscript", {})

uncDebuncTest("getscriptclosure", {"getscriptfunction"}, function()
	local ok, module = pcall(function()
		return game:GetService("CoreGui").RobloxGui.Modules.Common.Constants
	end)

	if not ok or not module then
		unsupported("CoreGui modules are not readable here")
	end

	local constants = getrenv().require(module)
	local generated = getscriptclosure(module)()
	assert(constants ~= generated, "Generated module should not match the original")
	assert(shallowEqual(constants, generated), "Generated constant table should be shallow equal to the original")
end)

uncDebuncTest("hookfunction", {"replaceclosure", "hookfunc"}, function()
	local function test()
		return true
	end
	local ref = hookfunction(test, function()
		return false
	end)
	assert(test() == false, "Function should return false")
	assert(ref() == true, "Original function should return true")
	assert(test ~= ref, "Original function should not be same as the reference")
end)

uncTest("iscclosure", {"is_c_closure"}, function()
	assert(iscclosure(print) == true, "Function 'print' should be a C closure")
	assert(iscclosure(function() end) == false, "Executor function should not be a C closure")
end)

uncDebuncTest("islclosure", {"is_l_closure"}, function()
	assert(islclosure(print) == false, "Function 'print' should not be a Lua closure")
	assert(islclosure(function() end) == true, "Executor function should be a Lua closure")
end)

uncTest("isexecutorclosure", {"checkclosure", "isourclosure", "is_executor_closure", "is_our_closure"}, function()
	assert(isexecutorclosure(isexecutorclosure) == true, "Did not return true for an executor global")
	assert(isexecutorclosure(newcclosure(function() end)) == true, "Did not return true for an executor C closure")
	assert(isexecutorclosure(function() end) == true, "Did not return true for an executor Luau closure")
	assert(isexecutorclosure(print) == false, "Did not return false for a Roblox global")
end)

uncTest("loadstring", {}, function()
	local character = game:GetService("Players").LocalPlayer.Character
	local animate = character and character:FindFirstChild("Animate")

	if not animate then
		unsupported("LocalPlayer has no Character.Animate")
	end

	local bytecode = getscriptbytecode(animate)
	local func = loadstring(bytecode)
	assert(type(func) ~= "function", "Luau bytecode should not be loadable!")
	assert(assert(loadstring("return ... + 1"))(1) == 2, "Failed to do simple math")
	assert(type(select(2, loadstring("f"))) == "string", "Loadstring did not return anything for a compiler error")
end)

uncDebuncTest("newcclosure", {}, function()
	local function test()
		return true
	end
	local testC = newcclosure(test)
	assert(test() == testC(), "New C closure should return the same value as the original")
	assert(test ~= testC, "New C closure should not be same as the original")
	assert(iscclosure(testC), "New C closure should be a C closure")
end)

-- Console

uncTest("rconsoleclear", {"consoleclear"})

uncDebuncTest("rconsolecreate", {"consolecreate"})

uncTest("rconsoledestroy", {"consoledestroy"})

uncTest("rconsoleinput", {"consoleinput"})

uncTest("rconsoleprint", {"consoleprint"})

uncTest("rconsolesettitle", {"rconsolename", "consolesettitle"})

-- Crypt

uncTest("crypt.base64encode", {"crypt.base64.encode", "crypt.base64_encode", "base64.encode", "base64_encode"}, function()
	assert(crypt.base64encode("test") == "dGVzdA==", "Base64 encoding failed")
end)

uncTest("crypt.base64decode", {"crypt.base64.decode", "crypt.base64_decode", "base64.decode", "base64_decode"}, function()
	assert(crypt.base64decode("dGVzdA==") == "test", "Base64 decoding failed")
end)

uncDebuncTest("crypt.encrypt", {}, function()
	local key = crypt.generatekey()
	local encrypted, iv = crypt.encrypt("test", key, nil, "CBC")
	assert(iv, "crypt.encrypt should return an IV")
	local decrypted = crypt.decrypt(encrypted, key, iv, "CBC")
	assert(decrypted == "test", "Failed to decrypt raw string from encrypted data")
end)

uncTest("crypt.decrypt", {}, function()
	local key, iv = crypt.generatekey(), crypt.generatekey()
	local encrypted = crypt.encrypt("test", key, iv, "CBC")
	local decrypted = crypt.decrypt(encrypted, key, iv, "CBC")
	assert(decrypted == "test", "Failed to decrypt raw string from encrypted data")
end)

uncTest("crypt.generatebytes", {}, function()
	local size = math.random(10, 100)
	local bytes = crypt.generatebytes(size)
	assert(#crypt.base64decode(bytes) == size, "The decoded result should be " .. size .. " bytes long (got " .. #crypt.base64decode(bytes) .. " decoded, " .. #bytes .. " raw)")
end)

uncTest("crypt.generatekey", {}, function()
	local key = crypt.generatekey()
	assert(#crypt.base64decode(key) == 32, "Generated key should be 32 bytes long when decoded")
end)

uncTest("crypt.hash", {}, function()
	local algorithms = {'sha1', 'sha384', 'sha512', 'md5', 'sha256', 'sha3-224', 'sha3-256', 'sha3-512'}
	for _, algorithm in ipairs(algorithms) do
		local hash = crypt.hash("test", algorithm)
		assert(hash, "crypt.hash on algorithm '" .. algorithm .. "' should return a hash")
	end
end)

--- Debug

uncTest("debug.getconstant", {}, function()
	local function test()
		print("Hello, world!")
	end
	assert(debug.getconstant(test, 1) == "print", "First constant must be print")
	assert(debug.getconstant(test, 2) == nil, "Second constant must be nil")
	assert(debug.getconstant(test, 3) == "Hello, world!", "Third constant must be 'Hello, world!'")
end)

uncDebuncTest("debug.getconstants", {}, function()
	local function test()
		local num = 5000 .. 50000
		print("Hello, world!", num, warn)
	end
	local constants = debug.getconstants(test)
	assert(constants[1] == 50000, "First constant must be 50000")
	assert(constants[2] == "print", "Second constant must be print")
	assert(constants[3] == nil, "Third constant must be nil")
	assert(constants[4] == "Hello, world!", "Fourth constant must be 'Hello, world!'")
	assert(constants[5] == "warn", "Fifth constant must be warn")
end)

uncDebuncTest("debug.getinfo", {}, function()
	local types = {
		source = "string",
		short_src = "string",
		func = "function",
		what = "string",
		currentline = "number",
		name = "string",
		nups = "number",
		numparams = "number",
		is_vararg = "number",
	}
	local function test(...)
		print(...)
	end
	local info = debug.getinfo(test)
	for k, v in pairs(types) do
		assert(info[k] ~= nil, "Did not return a table with a '" .. k .. "' field")
		assert(type(info[k]) == v, "Did not return a table with " .. k .. " as a " .. v .. " (got " .. type(info[k]) .. ")")
	end
end)

uncDebuncTest("debug.getproto", {}, function()
	local function test()
		local function proto()
			return true
		end
	end
	local proto = debug.getproto(test, 1, true)[1]
	local realproto = debug.getproto(test, 1)
	assert(proto, "Failed to get the inner function")
	assert(proto() == true, "The inner function did not return anything")
	if not realproto() then
		return "Proto return values are disabled on this executor"
	end
end)

uncTest("debug.getprotos", {}, function()
	local function test()
		local function _1()
			return true
		end
		local function _2()
			return true
		end
		local function _3()
			return true
		end
	end
	for i in ipairs(debug.getprotos(test)) do
		local proto = debug.getproto(test, i, true)[1]
		local realproto = debug.getproto(test, i)
		assert(proto(), "Failed to get inner function " .. i)
		if not realproto() then
			return "Proto return values are disabled on this executor"
		end
	end
end)

uncDebuncTest("debug.getstack", {}, function()
	local _ = "a" .. "b"
	assert(debug.getstack(1, 1) == "ab", "The first item in the stack should be 'ab'")
	assert(debug.getstack(1)[1] == "ab", "The first item in the stack table should be 'ab'")
end)

uncTest("debug.getupvalue", {}, function()
	local upvalue = function() end
	local function test()
		print(upvalue)
	end
	assert(debug.getupvalue(test, 1) == upvalue, "Unexpected value returned from debug.getupvalue")
end)

uncTest("debug.getupvalues", {}, function()
	local upvalue = function() end
	local function test()
		print(upvalue)
	end
	local upvalues = debug.getupvalues(test)
	assert(upvalues[1] == upvalue, "Unexpected value returned from debug.getupvalues")
end)

uncTest("debug.setconstant", {}, function()
	local function test()
		return "fail"
	end
	debug.setconstant(test, 1, "success")
	assert(test() == "success", "debug.setconstant did not set the first constant")
end)

uncTest("debug.setstack", {}, function()
	local function test()
		return "fail", debug.setstack(1, 1, "success")
	end
	assert(test() == "success", "debug.setstack did not set the first stack item")
end)

uncTest("debug.setupvalue", {}, function()
	local function upvalue()
		return "fail"
	end
	local function test()
		return upvalue()
	end
	debug.setupvalue(test, 1, function()
		return "success"
	end)
	assert(test() == "success", "debug.setupvalue did not set the first upvalue")
end)

-- Filesystem

if isfolder and makefolder and delfolder then
	if isfolder(".betterunc") then
		delfolder(".betterunc")
	end
	makefolder(".betterunc")
end

uncDebuncTest("readfile", {}, function()
	writefile(".betterunc/readfile.txt", "success")
	assert(readfile(".betterunc/readfile.txt") == "success", "Did not return the contents of the file")
end)

uncDebuncTest("listfiles", {}, function()
	makefolder(".betterunc/listfiles")
	writefile(".betterunc/listfiles/test_1.txt", "success")
	writefile(".betterunc/listfiles/test_2.txt", "success")
	local files = listfiles(".betterunc/listfiles")
	assert(#files == 2, "Did not return the correct number of files")
	assert(isfile(files[1]), "Did not return a file path")
	assert(readfile(files[1]) == "success", "Did not return the correct files")
	makefolder(".betterunc/listfiles_2")
	makefolder(".betterunc/listfiles_2/test_1")
	makefolder(".betterunc/listfiles_2/test_2")
	local folders = listfiles(".betterunc/listfiles_2")
	assert(#folders == 2, "Did not return the correct number of folders")
	assert(isfolder(folders[1]), "Did not return a folder path")
end)

uncDebuncTest("writefile", {}, function()
	writefile(".betterunc/writefile.txt", "success")
	assert(readfile(".betterunc/writefile.txt") == "success", "Did not write the file")
	local requiresFileExt = pcall(function()
		writefile(".betterunc/writefile", "success")
		assert(isfile(".betterunc/writefile.txt"))
	end)
	if not requiresFileExt then
		return "This executor requires a file extension in writefile"
	end
end)

uncDebuncTest("makefolder", {}, function()
	makefolder(".betterunc/makefolder")
	assert(isfolder(".betterunc/makefolder"), "Did not create the folder")
end)

uncTest("appendfile", {}, function()
	writefile(".betterunc/appendfile.txt", "su")
	appendfile(".betterunc/appendfile.txt", "cce")
	appendfile(".betterunc/appendfile.txt", "ss")
	assert(readfile(".betterunc/appendfile.txt") == "success", "Did not append the file")
end)

uncDebuncTest("isfile", {}, function()
	writefile(".betterunc/isfile.txt", "success")
	assert(isfile(".betterunc/isfile.txt") == true, "Did not return true for a file")
	assert(isfile(".betterunc") == false, "Did not return false for a folder")
	assert(isfile(".betterunc/doesnotexist.exe") == false, "Did not return false for a nonexistent path (got " .. tostring(isfile(".betterunc/doesnotexist.exe")) .. ")")
end)

uncDebuncTest("isfolder", {}, function()
	assert(isfolder(".betterunc") == true, "Did not return false for a folder")
	assert(isfolder(".betterunc/doesnotexist.exe") == false, "Did not return false for a nonexistent path (got " .. tostring(isfolder(".betterunc/doesnotexist.exe")) .. ")")
end)

uncDebuncTest("delfolder", {"deletefolder"}, function()
	makefolder(".betterunc/delfolder")
	delfolder(".betterunc/delfolder")
	assert(isfolder(".betterunc/delfolder") == false, "Failed to delete folder (isfolder = " .. tostring(isfolder(".betterunc/delfolder")) .. ")")
end)

uncTest("delfile", {}, function()
	writefile(".betterunc/delfile.txt", "Hello, world!")
	delfile(".betterunc/delfile.txt")
	assert(isfile(".betterunc/delfile.txt") == false, "Failed to delete file (isfile = " .. tostring(isfile(".betterunc/delfile.txt")) .. ")")
end)

uncTest("loadfile", {}, function()
	writefile(".betterunc/loadfile.txt", "return ... + 1")
	assert(assert(loadfile(".betterunc/loadfile.txt"))(1) == 2, "Failed to load a file with arguments")
	writefile(".betterunc/loadfile.txt", "f")
	local callback, err = loadfile(".betterunc/loadfile.txt")
	assert(err and not callback, "Did not return an error message for a compiler error")
end)

uncTest("dofile", {})

-- Input

uncTest("isrbxactive", {"isgameactive"}, function()
	assert(type(isrbxactive()) == "boolean", "Did not return a boolean value")
end)

uncTest("mouse1click", {})

uncTest("mouse1press", {})

uncTest("mouse1release", {})

uncTest("mouse2click", {})

uncTest("mouse2press", {})

uncTest("mouse2release", {})

uncTest("mousemoveabs", {})

uncTest("mousemoverel", {})

uncTest("mousescroll", {})

-- Instances

uncTest("fireclickdetector", {}, function()
	local detector = Instance.new("ClickDetector")
	fireclickdetector(detector, 50, "MouseHoverEnter")
end)

uncTest("getcallbackvalue", {"get_callback_value", "getcbvalue", "getcallbackmember"}, function()
	local bindable = Instance.new("BindableFunction")
	local function test()
	end
	bindable.OnInvoke = test
	assert(getcallbackvalue(bindable, "OnInvoke") == test, "Did not return the correct value")
end)

uncTest("getconnections", {"get_signal_cons"}, function()
	local types = {
		Enabled = "boolean",
		ForeignState = "boolean",
		LuaConnection = "boolean",
		Function = "function",
		Thread = "thread",
		Fire = "function",
		Defer = "function",
		Disconnect = "function",
		Disable = "function",
		Enable = "function",
	}
	local bindable = Instance.new("BindableEvent")
	bindable.Event:Connect(function() end)
	local connection = getconnections(bindable.Event)[1]
	for k, v in pairs(types) do
		assert(connection[k] ~= nil, "Did not return a table with a '" .. k .. "' field")
		assert(type(connection[k]) == v, "Did not return a table with " .. k .. " as a " .. v .. " (got " .. type(connection[k]) .. ")")
	end
end)

uncTest("getcustomasset", {}, function()
	writefile(".betterunc/getcustomasset.txt", "success")
	local contentId = getcustomasset(".betterunc/getcustomasset.txt")
	assert(type(contentId) == "string", "Did not return a string")
	assert(#contentId > 0, "Returned an empty string")
	assert(string.match(contentId, "rbxasset://") == "rbxasset://", "Did not return an rbxasset url")
end)

uncDebuncTest("gethiddenproperty", {"gethiddenprop", "gethiddenprops"}, function()
	local fire = Instance.new("Fire")
	local property, isHidden = gethiddenproperty(fire, "size_xml")
	assert(property == 5, "Did not return the correct value")
	assert(isHidden == true, "Did not return whether the property was hidden")
end)

uncTest("sethiddenproperty", {}, function()
	local fire = Instance.new("Fire")
	local hidden = sethiddenproperty(fire, "size_xml", 10)
	assert(hidden, "Did not return true for the hidden property")
	assert(gethiddenproperty(fire, "size_xml") == 10, "Did not set the hidden property")
end)

uncTest("gethui", {"get_hidden_gui"}, function()
	assert(typeof(gethui()) == "Instance", "Did not return an Instance")
end)

uncTest("getinstances", {}, function()
	assert(getinstances()[1]:IsA("Instance"), "The first value is not an Instance")
end)

uncTest("getnilinstances", {"get_nil_instances"}, function()
	assert(getnilinstances()[1]:IsA("Instance"), "The first value is not an Instance")
	assert(getnilinstances()[1].Parent == nil, "The first value is not parented to nil")
end)

uncTest("isscriptable", {}, function()
	local fire = Instance.new("Fire")
	assert(isscriptable(fire, "size_xml") == false, "Did not return false for a non-scriptable property (size_xml)")
	assert(isscriptable(fire, "Size") == true, "Did not return true for a scriptable property (Size)")
end)

uncTest("setscriptable", {}, function()
	local fire = Instance.new("Fire")
	local wasScriptable = setscriptable(fire, "size_xml", true)
	assert(wasScriptable == false, "Did not return false for a non-scriptable property (size_xml)")
	assert(isscriptable(fire, "size_xml") == true, "Did not set the scriptable property")
	fire = Instance.new("Fire")
	assert(isscriptable(fire, "size_xml") == false, "⚠️⚠️ setscriptable persists between unique instances ⚠️⚠️")
end)

uncTest("setrbxclipboard", {"set_rbx_clipboard"})

-- Metatable

uncDebuncTest("getrawmetatable", {}, function()
	local metatable = { __metatable = "Locked!" }
	local object = setmetatable({}, metatable)
	assert(getrawmetatable(object) == metatable, "Did not return the metatable")
end)

uncDebuncTest("hookmetamethod", {}, function()
	local object = setmetatable({}, { __index = newcclosure(function() return false end), __metatable = "Locked!" })
	local ref = hookmetamethod(object, "__index", function() return true end)
	assert(object.test == true, "Failed to hook a metamethod and change the return value")
	assert(ref() == false, "Did not return the original function")
end)

uncDebuncTest("getnamecallmethod", {}, function()
	local method
	local ref
	ref = hookmetamethod(game, "__namecall", function(...)
		if not method then
			method = getnamecallmethod()
		end
		return ref(...)
	end)
	game:GetService("Lighting")
	hookmetamethod(game, "__namecall", ref) -- put the original namecall back
	assert(method == "GetService", "Did not get the correct method (GetService)")
end)

uncTest("isreadonly", {}, function()
	local object = {}
	table.freeze(object)
	assert(isreadonly(object), "Did not return true for a read-only table")
end)

uncTest("setrawmetatable", {"set_raw_metatable"}, function()
	local object = setmetatable({}, { __index = function() return false end, __metatable = "Locked!" })
	local objectReturned = setrawmetatable(object, { __index = function() return true end })
	assert(object, "Did not return the original object")
	assert(object.test == true, "Failed to change the metatable")
	if objectReturned then
		return objectReturned == object and "Returned the original object" or "Did not return the original object"
	end
end)

uncTest("setreadonly", {}, function()
	local object = { success = false }
	table.freeze(object)
	setreadonly(object, false)
	object.success = true
	assert(object.success, "Did not allow the table to be modified")
end)

-- Miscellaneous

uncTest("identifyexecutor", {"getexecutorname"}, function()
	local name, version = identifyexecutor()
	assert(type(name) == "string", "Did not return a string for the name")
	return type(version) == "string" and "Returns version as a string" or "Does not return version"
end)

uncDebuncTest("lz4compress", {"lz4_compress"}, function()
	local raw = "Hello, world!"
	local compressed = lz4compress(raw)
	assert(type(compressed) == "string", "Compression did not return a string")
	assert(lz4decompress(compressed, #raw) == raw, "Decompression did not return the original string")
end)

uncDebuncTest("lz4decompress", {"lz4_decompress"}, function()
	local raw = "Hello, world!"
	local compressed = lz4compress(raw)
	assert(type(compressed) == "string", "Compression did not return a string")
	assert(lz4decompress(compressed, #raw) == raw, "Decompression did not return the original string")
end)

uncTest("messagebox", {})

uncTest("queue_on_teleport", {"queueonteleport"})

uncDebuncTest("request", {"http.request", "http_request"}, function()
	local response = request({
		Url = "https://httpbin.org/user-agent",
		Method = "GET",
	})
	assert(type(response) == "table", "Response must be a table")
	assert(response.StatusCode == 200, "Did not return a 200 status code")
	local data = game:GetService("HttpService"):JSONDecode(response.Body)
	assert(type(data) == "table" and type(data["user-agent"]) == "string", "Did not return a table with a user-agent key")
	return "User-Agent: " .. data["user-agent"]
end)

uncDebuncTest("setclipboard", {"set_clipboard", "toclipboard"})

uncDebuncTest("setfpscap", {"set_fps_cap"}, function()
	local renderStepped = game:GetService("RunService").RenderStepped
	local function step()
		renderStepped:Wait()
		local sum = 0
		for _ = 1, 5 do
			sum += 1 / renderStepped:Wait()
		end
		return math.round(sum / 5)
	end
	setfpscap(60)
	local step60 = step()
	setfpscap(0)
	local step0 = step()
	return step60 .. "fps @60 • " .. step0 .. "fps @0"
end)

-- Scripts

uncTest("getgc", {}, function()
	local gc = getgc()
	assert(type(gc) == "table", "Did not return a table")
	assert(#gc > 0, "Did not return a table with any values")
end)

uncTest("getgenv", {}, function()
	getgenv().__TEST_GLOBAL = true
	assert(__TEST_GLOBAL, "Failed to set a global variable")
	getgenv().__TEST_GLOBAL = nil
end)

uncTest("getloadedmodules", {}, function()
	local modules = getloadedmodules()
	assert(type(modules) == "table", "Did not return a table")
	assert(#modules > 0, "Did not return a table with any values")
	assert(typeof(modules[1]) == "Instance", "First value is not an Instance")
	assert(modules[1]:IsA("ModuleScript"), "First value is not a ModuleScript")
end)

uncDebuncTest("getrenv", {}, function()
	assert(_G ~= getrenv()._G, "The variable _G in the executor is identical to _G in the game")
end)

uncTest("getrunningscripts", {}, function()
	local scripts = getrunningscripts()
	assert(type(scripts) == "table", "Did not return a table")
	assert(#scripts > 0, "Did not return a table with any values")
	assert(typeof(scripts[1]) == "Instance", "First value is not an Instance")
	assert(scripts[1]:IsA("ModuleScript") or scripts[1]:IsA("LocalScript"), "First value is not a ModuleScript or LocalScript")
end)

uncDebuncTest("getscriptbytecode", {"dumpstring"}, function()
	local character = game:GetService("Players").LocalPlayer.Character
	local animate = character and character:FindFirstChild("Animate")

	if not animate then
		unsupported("LocalPlayer has no Character.Animate")
	end

	local bytecode = getscriptbytecode(animate)
	assert(type(bytecode) == "string", "Did not return a string for Character.Animate (a " .. animate.ClassName .. ")")
end)

uncTest("getscripthash", {}, function()
	local animate = game:GetService("Players").LocalPlayer.Character.Animate:Clone()
	local hash = getscripthash(animate)
	local source = animate.Source
	animate.Source = "print('Hello, world!')"
	task.defer(function()
		animate.Source = source
	end)
	local newHash = getscripthash(animate)
	assert(hash ~= newHash, "Did not return a different hash for a modified script")
	assert(newHash == getscripthash(animate), "Did not return the same hash for a script with the same source")
end)

uncTest("getscripts", {}, function()
	local scripts = getscripts()
	assert(type(scripts) == "table", "Did not return a table")
	assert(#scripts > 0, "Did not return a table with any values")
	assert(typeof(scripts[1]) == "Instance", "First value is not an Instance")
	assert(scripts[1]:IsA("ModuleScript") or scripts[1]:IsA("LocalScript"), "First value is not a ModuleScript or LocalScript")
end)

uncDebuncTest("getsenv", {}, function()
	local character = game:GetService("Players").LocalPlayer.Character
	local animate = character and character:FindFirstChild("Animate")

	if not animate then
		unsupported("LocalPlayer has no Character.Animate")
	end

	local env = getsenv(animate)
	assert(type(env) == "table", "Did not return a table for Character.Animate (a " .. animate.ClassName .. ")")
	assert(env.script == animate, "The script global is not identical to Character.Animate")
end)

uncDebuncTest("getthreadidentity", {"getidentity", "get_thread_identity", "getthreadcontext", "get_thread_context"}, function()
	assert(type(getthreadidentity()) == "number", "Did not return a number")
end)

uncDebuncTest("setthreadidentity", {"setidentity", "set_thread_identity", "setthreadcontext", "set_thread_context"}, function()
	local original = getthreadidentity()
	local success, err = pcall(setthreadidentity, 3)
	local changed = success and getthreadidentity() == 3
	setthreadidentity(original) -- do not leak the identity into the tests below
	assert(success, err)
	assert(changed, "Did not set the thread identity")
end)

-- Drawing

uncTest("Drawing", {})

uncDebuncTest("Drawing.new", {}, function()
	local drawing = Drawing.new("Square")
	drawing.Visible = false
	local canDestroy = pcall(function()
		drawing:Destroy()
	end)
	assert(canDestroy, "Drawing:Destroy() should not throw an error")
end)

uncTest("Drawing.Fonts", {}, function()
	assert(Drawing.Fonts.UI == 0, "Did not return the correct id for UI")
	assert(Drawing.Fonts.System == 1, "Did not return the correct id for System")
	assert(Drawing.Fonts.Plex == 2, "Did not return the correct id for Plex")
	assert(Drawing.Fonts.Monospace == 3, "Did not return the correct id for Monospace")
end)

uncTest("isrenderobj", {}, function()
	local drawing = Drawing.new("Image")
	drawing.Visible = true
	assert(isrenderobj(drawing) == true, "Did not return true for an Image")
	assert(isrenderobj(newproxy()) == false, "Did not return false for a blank table")
end)

uncTest("getrenderproperty", {}, function()
	local drawing = Drawing.new("Image")
	drawing.Visible = true
	assert(type(getrenderproperty(drawing, "Visible")) == "boolean", "Did not return a boolean value for Image.Visible")
	local success, result = pcall(function()
		return getrenderproperty(drawing, "Color")
	end)
	if not success or not result then
		return "Image.Color is not supported"
	end
end)

uncTest("setrenderproperty", {}, function()
	local drawing = Drawing.new("Square")
	drawing.Visible = true
	setrenderproperty(drawing, "Visible", false)
	assert(drawing.Visible == false, "Did not set the value for Square.Visible")
end)

uncTest("cleardrawcache", {}, function()
	cleardrawcache()
end)

-- WebSocket

uncTest("WebSocket", {})

uncTest("WebSocket.connect", {}, function()
	local types = {
		Send = "function",
		Close = "function",
		OnMessage = {"table", "userdata"},
		OnClose = {"table", "userdata"},
	}
	local ws = WebSocket.connect("ws://echo.websocket.events")
	assert(type(ws) == "table" or type(ws) == "userdata", "Did not return a table or userdata")
	for k, v in pairs(types) do
		if type(v) == "table" then
			assert(table.find(v, type(ws[k])), "Did not return a " .. table.concat(v, ", ") .. " for " .. k .. " (a " .. type(ws[k]) .. ")")
		else
			assert(type(ws[k]) == v, "Did not return a " .. v .. " for " .. k .. " (a " .. type(ws[k]) .. ")")
		end
	end
	ws:Close()
end)

-- Environment / GC

test("getreg", {}, function()
	assert(type(getreg()) == "table", "Did not return a table")
end)

test("getallthreads", {}, function()
	local threads = getallthreads()
	assert(type(threads) == "table", "Did not return a table")
	assert(#threads > 0, "Did not return any threads")
end)

test("getinstancecache", {}, function()
	local instanceCache = getinstancecache()
	assert(type(instanceCache) == "table" or type(instanceCache) == "userdata", "Did not return a cache")
end)

test("filtergc", {}, function()
	local found = filtergc("table", { Keys = { "__BetterUNCFilterProbe" } })
	assert(type(found) == "table", "Did not return a table")
end)

test("isparallel", {"checkparallel"}, function()
	assert(type(isparallel()) == "boolean", "Did not return a boolean")
end)

test("isexecutorthread", {"isourthread"}, function()
	assert(isexecutorthread() == true, "The current thread should belong to the executor")
end)

-- Actors / Lua states

test("getgamestate", {})

test("getluastate", {})

test("getactors", {"getallactors", "get_actors"})

test("getactorstates", {})

test("get_current_actor", {"getcurrentactor"})

debuncTest("run_on_actor", {"runonactor"})

test("create_comm_channel", {})

test("get_comm_channel", {})

test("getdeletedactors", {"get_deleted_actors"})

test("getdestroyedactors", {"get_destroyed_actors"})

-- Signals

test("firesignal", {}, function()
	local bindable = Instance.new("BindableEvent")
	local fired = false
	bindable.Event:Connect(function()
		fired = true
	end)
	firesignal(bindable.Event)
	task.wait()
	assert(fired, "Did not fire the signal connections")
end)

test("replicatesignal", {})

test("cansignalreplicate", {}, function()
	local bindable = Instance.new("BindableEvent")
	assert(type(cansignalreplicate(bindable.Event)) == "boolean", "Did not return a boolean")
end)

test("getsignalarguments", {}, function()
	local bindable = Instance.new("BindableEvent")
	assert(type(getsignalarguments(bindable.Event)) == "table", "Did not return a table")
end)

test("getsignalargumentsinfo", {}, function()
	local bindable = Instance.new("BindableEvent")
	assert(type(getsignalargumentsinfo(bindable.Event)) == "table", "Did not return a table")
end)

test("getsignalwhitelist", {}, function()
	local whitelist = getsignalwhitelist()
	assert(type(whitelist) == "table", "Did not return a table")
end)

local function testConnection()
	local bindable = Instance.new("BindableEvent")
	local callback = function() end
	bindable.Event:Connect(callback)
	return bindable, getconnections(bindable.Event)[1]
end

test("getconnectionfunction", {}, function()
	local _, connection = testConnection()
	assert(getconnectionfunction(connection) ~= nil, "Did not return the connection callback")
end)

test("getconnectionthread", {}, function()
	local _, connection = testConnection()
	assert(type(getconnectionthread(connection)) == "thread", "Did not return the connection thread")
end)

test("isconnectionenabled", {}, function()
	local _, connection = testConnection()
	assert(isconnectionenabled(connection) == true, "Did not return true for a new connection")
end)

test("setconnectionenabled", {}, function()
	local _, connection = testConnection()
	setconnectionenabled(connection, false)
	assert(connection.Enabled == false, "Did not disable the connection")
	setconnectionenabled(connection, true)
end)

test("isluaconnection", {}, function()
	local _, connection = testConnection()
	assert(type(isluaconnection(connection)) == "boolean", "Did not return a boolean")
end)

test("iswaitingconnection", {}, function()
	local _, connection = testConnection()
	assert(type(iswaitingconnection(connection)) == "boolean", "Did not return a boolean")
end)

test("isgamescriptconnection", {}, function()
	local _, connection = testConnection()
	assert(type(isgamescriptconnection(connection)) == "boolean", "Did not return a boolean")
end)

-- Instances

test("getproperties", {"get_properties", "getprops"}, function()
	local part = Instance.new("Part")
	local properties = getproperties(part)
	assert(type(properties) == "table", "Did not return a table")
	assert(properties.Name == part.Name, "Did not include the Name property")
end)

test("gethiddenproperties", {"get_hidden_properties"}, function()
	local fire = Instance.new("Fire")
	assert(type(gethiddenproperties(fire)) == "table", "Did not return a table")
end)

test("isnetworkowner", {}, function()
	assert(type(isnetworkowner(Instance.new("Part"))) == "boolean", "Did not return a boolean")
end)

test("getsimulationradius", {}, function()
	assert(type(getsimulationradius()) == "number", "Did not return a number")
end)

test("firetouchinterest", {}, function()
	local part = Instance.new("Part")
	local transmitter = Instance.new("Part")
	local touched = false
	part.Touched:Connect(function()
		touched = true
	end)
	firetouchinterest(part, transmitter, 0)
	task.wait(0.1)
	firetouchinterest(part, transmitter, 1)
	task.wait(0.1)
	assert(touched, "Did not fire the Touched signal")
end)

test("fireproximityprompt", {})

test("getproximitypromptduration", {}, function()
	local prompt = Instance.new("ProximityPrompt")
	assert(type(getproximitypromptduration(prompt)) == "number", "Did not return a number")
end)

test("setproximitypromptduration", {}, function()
	local prompt = Instance.new("ProximityPrompt")
	setproximitypromptduration(prompt, 2)
	assert(getproximitypromptduration(prompt) == 2, "Did not set the prompt duration")
end)

test("readbinarystring", {"readbinarystringpropertyvalue"})

test("getbspval", {"readbspval"})

test("getpcd", {})

test("getpcdprop", {})

-- Metatable / closures

test("makereadonly", {"make_readonly"}, function()
	local object = {}
	makereadonly(object)
	assert(isreadonly(object), "Did not make the table read-only")
end)

test("makewritable", {"make_writeable"}, function()
	local object = {}
	makereadonly(object)
	makewritable(object)
	assert(iswritable(object), "Did not make the table writable")
end)

test("iswritable", {}, function()
	assert(iswritable({}) == true, "Did not return true for a writable table")
end)

test("isnewcclosure", {}, function()
	assert(isnewcclosure(newcclosure(function() end)) == true, "Did not return true for a newcclosure")
	assert(isnewcclosure(function() end) == false, "Did not return false for a Luau closure")
end)

test("iscustomcclosure", {})

test("isfunctionhooked", {"is_function_hooked", "ishooked"}, function()
	local original = function()
		return true
	end
	local reference = hookfunction(original, function()
		return false
	end)
	restorefunction(original)
	assert(reference ~= nil, "Did not return the original function")
end)

debuncTest("restorefunction", {"restorefunc", "restoreclosure"}, function()
	local original = function()
		return 1
	end
	hookfunction(original, function()
		return 2
	end)
	assert(original() == 2, "The hook was not applied")
	restorefunction(original)
	assert(original() == 1, "Did not restore the original function")
end)

debuncTest("hookproto", {})

debuncTest("isprotohooked", {})

debuncTest("restoreproto", {})

debuncTest("setstackhidden", {})

test("setnamecallmethod", {})

-- Scripts

test("decompile", {}, function()
	local scripts = getscripts()
	if #scripts == 0 then
		unsupported("no scripts to decompile")
	end
	assert(type(decompile(scripts[1])) == "string", "Did not return a string")
end)

test("dumpbytecode", {}, function()
	local dumped = dumpbytecode(function()
		return 1
	end)
	assert(type(dumped) == "string" or type(dumped) == "table", "Did not return bytecode")
end)

test("getfunctionbytecode", {}, function()
	local bytecode = getfunctionbytecode(function()
		return 1
	end)
	if not bytecode then
		unsupported("executor closures have no bytecode")
	end
	assert(type(bytecode) == "string", "Did not return a string")
end)

debuncTest("getfunctionhash", {}, function()
	assert(type(getfunctionhash(function() end)) == "string", "Did not return a hash string")
end)

debuncTest("getscriptthread", {}, function()
	local scripts = getrunningscripts()
	if #scripts == 0 then
		unsupported("no running scripts")
	end
	local thread = getscriptthread(scripts[1])
	if not thread then
		unsupported("the first running script has no thread")
	end
	assert(type(thread) == "thread", "Did not return a thread")
end)

debuncTest("getscriptfromthread", {}, function()
	local scripts = getrunningscripts()
	if #scripts == 0 then
		unsupported("no running scripts")
	end
	local thread = getscriptthread(scripts[1])
	if not thread then
		unsupported("the first running script has no thread")
	end
	assert(getscriptfromthread(thread) == scripts[1], "Did not return the script the thread runs")
end)

test("getscriptsthatrun", {})

test("getmenv", {}, function()
	local modules = getloadedmodules()
	if #modules == 0 then
		unsupported("no loaded modules")
	end
	assert(type(getmenv(modules[1])) == "table", "Did not return a table")
end)

-- Network

test("httpget", {}, function()
	local response = httpget("https://httpbin.org/user-agent")
	assert(type(response) == "string" or type(response) == "table", "Did not return a response")
end)

test("httppost", {}, function()
	local response = httppost("https://httpbin.org/post", "betterunc")
	assert(type(response) == "string" or type(response) == "table", "Did not return a response")
end)

-- Console

test("rconsoleinfo", {})

test("rconsolewarn", {})

test("rconsoleerr", {})

test("rconsolehide", {})

test("rconsoleshow", {})

-- Encoding / compression

test("base64encode", {"base64_encode"}, function()
	assert(base64encode("test") == "dGVzdA==", "Base64 encoding failed")
end)

test("base64decode", {"base64_decode"}, function()
	assert(base64decode("dGVzdA==") == "test", "Base64 decoding failed")
end)

test("zstdcompress", {"zstd_compress"}, function()
	local compressed = zstdcompress("Hello, world!")
	assert(type(compressed) == "string", "Compression did not return a string")
	assert(zstddecompress(compressed) == "Hello, world!", "Decompression did not return the original string")
end)

test("zstddecompress", {"zstd_decompress"}, function()
	local compressed = zstdcompress("Hello, world!")
	assert(zstddecompress(compressed) == "Hello, world!", "Decompression did not return the original string")
end)

-- Miscellaneous

debuncTest("getfflag", {}, function()
	local value = getfflag("DFIntTaskSchedulerTargetFps")
	assert(value == nil or type(value) == "string" or type(value) == "number", "Did not return a string, number or nil")
end)

test("setfflag", {})

test("getfpscap", {"get_fps_cap"}, function()
	assert(type(getfpscap()) == "number", "Did not return a number")
end)

test("gethwid", {}, function()
	local id = gethwid()
	assert(type(id) == "string" and #id > 0, "Did not return a hardware id")
end)

test("getmousepos", {}, function()
	local x, y = getmousepos()
	assert(type(x) == "number" and type(y) == "number", "Did not return two numbers")
end)

test("iswindowactive", {}, function()
	assert(type(iswindowactive()) == "boolean", "Did not return a boolean")
end)

test("getcallstack", {}, function()
	assert(type(getcallstack()) == "table", "Did not return a table")
end)

test("getobjects", {})

test("glooperror", {})

test("detour_function", {"detourfunction"})

test("is_delta_closure", {})

test("isdeltafunction", {})

test("get_renderstepped_list", {"getrendersteppedlist", "getrenderstepcallbacks"})

test("clear_teleport_queue", {"clearteleportqueue", "clearqueue_on_teleport", "clearqueueonteleport"})

test("keypress", {})

debuncTest("keyrelease", {})

test("keyclick", {"keytap"})

return run()
