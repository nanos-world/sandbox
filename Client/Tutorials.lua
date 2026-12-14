Tutorials = {}

-- Exposes Tutorials to other packages
Sandbox.Tutorials = Tutorials

-- Friendly names used by the tutorials, mapped to the raw key names GetKeyIcon resolves
-- (it only knows engine key names such as RightMouseButton)
Tutorials.key_aliases = {
	RightClick = "RightMouseButton",
	MiddleClick = "MiddleMouseButton",
}

--- Tutorial instruction entry, as accepted by `Tutorials.Show`.
---@class sandbox.Tutorials.Entry
---@field key? string Binding or key name rendered as an icon.
---@field keys? string[] Key names rendered together, for a key combo.
---@field text string Instruction text shown after the icons.

--- Parsed tutorial entry, ready for the HUD UI.
---@class sandbox.Tutorials.ParsedEntry
---@field image string Icon path of the first key.
---@field images string[] Icon paths of every key.
---@field text string Instruction text shown after the icons.

--- Parses tutorial entries into the format the HUD UI renders.
--- Each entry declares one instruction, with either a single `key` or, for key combos, a `keys` list of every key to display together.
--- `Undo` entries always render last, as it is a global action shared by every tool.
---@param keys_data sandbox.Tutorials.Entry[] Entries to parse.
---@return sandbox.Tutorials.ParsedEntry[] keys_parsed Parsed entries.
function Tutorials.Parse(keys_data)
	local keys_parsed = {}
	local undo_entries = {}

	for i = 1, #keys_data do
		local key_data = keys_data[i]
		-- Accepts a single key or a list of them, for key combos (e.g. Right Mouse + Mouse Wheel)
		local key_bindings = key_data.keys or { key_data.key }
		local key_icons = {}

		for k = 1, #key_bindings do
			local key_binding = key_bindings[k]
			key_binding = Tutorials.key_aliases[key_binding] or key_binding

			-- Get the mapped key or use it as Raw if didn't find (probably it's a raw key)
			local mapped_key = Input.GetMappedKeys(key_binding)[1] or key_binding

			-- Gets the image path
			key_icons[k] = Input.GetKeyIcon(mapped_key)
		end

		local parsed_entry = { image = key_icons[1], images = key_icons, text = key_data.text }

		-- Undo is a global action, so it is always displayed at the bottom
		if (key_data.key == "Undo") then
			table.insert(undo_entries, parsed_entry)
		else
			table.insert(keys_parsed, parsed_entry)
		end
	end

	for i = 1, #undo_entries do
		keys_parsed[#keys_parsed + 1] = undo_entries[i]
	end

	return keys_parsed
end

--- Shows the tutorials UI with the given title, description, and key instructions.
---@param title string Text shown as the header.
---@param description string Text shown under the header.
---@param keys_data sandbox.Tutorials.Entry[] Key instructions to display, one per entry.
---@usage
--- ```
--- Tutorials.Show("Grab", "Holds and moves props.", {
--- 	{ key = "LeftClick", text = "grab object" },
--- 	{ keys = { "RightClick", "MiddleClick" }, text = "change rotation direction" },
--- })
--- ```
function Tutorials.Show(title, description, keys_data)
	local keys_parsed = Tutorials.Parse(keys_data)
	Sandbox.HUD:CallEvent("ToggleTutorial", true, title, description, keys_parsed)
end

--- Hides the tutorials UI.
function Tutorials.Hide()
	Sandbox.HUD:CallEvent("ToggleTutorial", false)
end