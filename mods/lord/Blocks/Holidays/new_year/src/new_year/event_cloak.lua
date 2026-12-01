local S    = core.get_mod_translator()
local spec = core.formspec


local function register_new_year_event_cloaks()
	local exchange_it_message_2026 = ''
		.. S('One of the server\'s mighty guardians') .. '\n'
		.. S('Whose power to send players into oblivion') .. '\n'
		.. S('And turn back time') .. '\n'
		.. S('Whose hands never tire of punishing with the banhammer') .. '\n'
		.. S('. . .') .. '\n'
		.. S('In rare moments of peace') .. '\n'
		.. S('He sewed this wonderful cloak for You') .. '\n'
		.. S('In honor of the New Year 2026!')

	local exchange_it_message_2027 = ''
		.. S('Let this cloak be your') .. '\n'
		.. S('companion in the new year,') .. '\n'
		.. S('will protect from cold winds,') .. '\n'
		.. S('will keep you warm on long journeys') .. '\n'
		.. S('and will bring a bit of coziness,') .. '\n'
		.. S('even on the most difficult days.') .. '\n'
		.. S('. . .') .. '\n'
		.. S('Happy New Year 2027!')

	core.register_tool('new_year:cloak_2026', {
		description     = S('Cloak of the 2026'),
		_rank           = item_rank.Type.EPIC,
		_collection     = item_collection.Id.NEW_YEAR,
		inventory_image = 'new_year_cloak_2026_inv.png',
		groups          = { clothes = 1, no_preview = 1, clothes_cloak = 1 },
		wear            = 0,
		on_use          = function(itemstack, user)
			if not user or not user:is_player() then
				return itemstack
			end
			--- @cast user Player -- we checked is_player above
			local player_name = user:get_player_name()

			if not player_name or player_name == '' then
				return itemstack
			end
			local formspec = spec.formspec_version(4)
				.. spec.size(8, 7)
				.. spec.label(0.5, 0.6, itemstack:get_short_description())
				.. spec.label(0.5, 1.2, exchange_it_message_2026)
				.. spec.button_exit(2.5, 5.7, 3, 0.8, 'close', 'OK')

			core.show_formspec(player_name, 'event_cloak_message', formspec)

			return itemstack
		end,
	})

	core.register_tool('new_year:cloak_2027', {
		description     = S('Cloak of the 2027'),
		_rank           = item_rank.Type.EPIC,
		_collection     = item_collection.Id.NEW_YEAR,
		inventory_image = 'new_year_cloak_2027_inv.png',
		groups          = { clothes = 1, no_preview = 1, clothes_cloak = 1 },
		wear            = 0,
		on_use          = function(itemstack, user)
			if not user or not user:is_player() then
				return itemstack
			end
			--- @cast user Player -- we checked is_player above
			local player_name = user:get_player_name()

			if not player_name or player_name == '' then
				return itemstack
			end
			local formspec = spec.formspec_version(4)
				.. spec.size(8, 7)
				.. spec.label(0.5, 0.6, itemstack:get_short_description())
				.. spec.label(0.5, 1.2, exchange_it_message_2027)
				.. spec.button_exit(2.5, 5.7, 3, 0.8, 'close', 'OK')

			core.show_formspec(player_name, 'event_cloak_message', formspec)

			return itemstack
		end,
	})
end


return {
	register = register_new_year_event_cloaks,
}
