-- Mod Name: Roll Selected
local supported_build = "2026.11.27-76d72f4"
local entry_path = "src/states/controls.lua"
local buttons_module = "src.entities.buttons_clump"
local buttons_path = "src/entities/buttons_clump.lua"
local action_id = "roll_selected"

-- The save directory shadows controls.lua. Read the original entry from the
-- game directory or from the ZIP appended to the fused executable.
local function little_endian(bytes, position, size)
	local number = 0
	for index = position + size - 1, position, -1 do
		number = number * 256 + bytes:byte(index)
	end
	return number
end

local function read_zip_entry(file)
	local size = assert(file:seek("end"))
	local tail_start = math.max(0, size - 65557)
	assert(file:seek("set", tail_start))
	local tail = assert(file:read("*a"))
	local eocd
	for position = #tail - 21, 1, -1 do
		if tail:sub(position, position + 3) == "PK\5\6"
			and little_endian(tail, position + 20, 2) == #tail - position - 21
		then
			eocd = position
			break
		end
	end
	assert(eocd, "installed game ZIP directory is missing")

	local directory_size = little_endian(tail, eocd + 12, 4)
	local directory_start = tail_start + eocd - 1 - directory_size
	local zip_start = directory_start - little_endian(tail, eocd + 16, 4)
	assert(file:seek("set", directory_start))
	local directory = assert(file:read(directory_size))
	local position = 1
	while position + 45 <= #directory do
		assert(directory:sub(position, position + 3) == "PK\1\2", "invalid game ZIP directory entry")
		local name_length = little_endian(directory, position + 28, 2)
		local extra_length = little_endian(directory, position + 30, 2)
		local comment_length = little_endian(directory, position + 32, 2)
		local name_start = position + 46
		if directory:sub(name_start, name_start + name_length - 1) == entry_path then
			local offset = little_endian(directory, position + 42, 4)
			local compressed_size = little_endian(directory, position + 20, 4)
			local method = little_endian(directory, position + 10, 2)
			assert(file:seek("set", zip_start + offset))
			local header = assert(file:read(30))
			assert(header:sub(1, 4) == "PK\3\4", "invalid game ZIP entry")
			assert(file:seek("cur", little_endian(header, 27, 2) + little_endian(header, 29, 2)))
			local content = assert(file:read(compressed_size))
			if method == 0 then return content end
			assert(method == 8, "unsupported compression in game ZIP entry")
			return love.data.decompress("string", "deflate", content)
		end
		position = name_start + name_length + extra_length + comment_length
	end
	error("missing game file: " .. entry_path)
end

local function original_controls()
	local source = love.filesystem.getSource()
	local file = io.open(source .. "/" .. entry_path, "rb")
	if file then
		local content = file:read("*a")
		file:close()
		return content
	end

	file = assert(io.open(source, "rb"))
	local ok, result = pcall(read_zip_entry, file)
	file:close()
	assert(ok, result)
	return result
end

local function patch_once(source, marker, replacement)
	source = source:gsub("\r\n", "\n")
	local first, last = source:find(marker, 1, true)
	assert(first and not source:find(marker, last + 1, true), "game source structure changed: " .. marker)
	return source:sub(1, first - 1) .. replacement .. source:sub(last + 1)
end

local function prepare(controls_source)
	assert(not package.loaded[buttons_module] and not package.preload[buttons_module],
		"roll button module is already registered")

	local controls = patch_once(controls_source, "label = function(b) return TS(action.label) end,", [[
label = function(b)
				if action.id == roll_selected_action then
					return require("locale").get_code() == "ru" and "Бросить выбранные" or action.label
				end
				return TS(action.label)
			end,]])
	local buttons = patch_once(assert(love.filesystem.read(buttons_path)),
		'if require("src.keybinds"):just_pressed("roll") then', [[
local keybinds = require("src.keybinds")
			local selected_pressed = keybinds:just_pressed(roll_selected_action)
			if (selected_pressed and self.roll_state == "selected")
				or (keybinds:just_pressed("roll")
					and (not selected_pressed or keybinds:get("roll") ~= keybinds:get(roll_selected_action)))
			then]])

	local scope = "local roll_selected_action = select(2, ...)\n"
	return assert(loadstring(scope .. controls, "@" .. entry_path)),
		assert(loadstring(scope .. buttons, "@" .. buttons_path))
end

local function register_action(keybinds)
	local roll_index
	for index, action in ipairs(keybinds.actions) do
		assert(action.id ~= action_id, "the Roll Selected action is already registered")
		if action.id == "roll" then roll_index = index end
	end
	assert(roll_index, "the original Roll action is missing")

	local preferred_key = "f"
	local original_default = keybinds.default
	function keybinds:default(id)
		if id ~= action_id then return original_default(self, id) end

		-- Existing profiles may already use F for a different action.
		local assigned = {}
		for _, action in ipairs(self.actions) do
			if action.id ~= action_id then assigned[self:get(action.id)] = true end
		end
		if not assigned[preferred_key] then return preferred_key end
		for _, key in ipairs(input.keyboard.all_keys) do
			if key ~= "escape" and key ~= "unknown" and not assigned[key] then return key end
		end
		return preferred_key
	end

	table.insert(keybinds.actions, roll_index + 1, {
		id = action_id,
		label = "Roll Selected",
		default = preferred_key,
	})
end

local source = original_controls()
if BUILD_ID ~= supported_build then
	print("Roll Selected was tested on " .. supported_build .. ", running on " .. tostring(BUILD_ID))
end
local ok, controls = pcall(function(...)
	local patched_controls, patched_buttons = prepare(source)
	local state = patched_controls(..., action_id)
	register_action(require("src.keybinds"))
	package.preload[buttons_module] = function(name)
		return patched_buttons(name, action_id)
	end
	return state
end, ...)
if ok then
	print("Roll Selected enabled for " .. tostring(BUILD_ID))
	return controls
end
print("Roll Selected skipped: " .. tostring(controls))
return assert(loadstring(source, "@" .. entry_path))(...)
