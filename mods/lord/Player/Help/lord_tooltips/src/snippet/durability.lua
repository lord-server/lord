local math_floor, table_concat, pairs, items,                 colorize
    = math.floor, table.concat, pairs, core.registered_items, core.colorize

local S = core.get_mod_translator()




--- @param item_string string
--- @return string|nil
return function(item_string)
	local tool_capabilities = items[item_string].tool_capabilities
	if not tool_capabilities or not tool_capabilities.groupcaps then return nil end

	local strength_strings = {}
	for group, caps in pairs(tool_capabilities.groupcaps) do
		if caps.uses then
			local list_item = S('@1: @2', colorize('#bbb', S(group)), math_floor(caps.uses))
			strength_strings[#strength_strings + 1] = '  • ' .. list_item
		end
	end

	return #strength_strings ~= 0
		and ('\n' ..
			colorize('#ee8', S('Durability')) .. ':\n' ..
				table_concat(strength_strings, '\n')
		)
		or nil
end
