local S    = core.get_mod_translator()
local spec = core.formspec


core.register_privilege("delprotect", S("Ignore player protection"))


-- get static spawn position
local statspawn = (core.setting_get_pos("static_spawnpoint") or {x = 0, y = 2, z = 0})

protector = {}
protector.mod = "redo"
protector.radius = math.floor(tonumber(core.settings:get("protector_radius")) or 5)
protector.pvp = core.settings:get_bool("protector_pvp")
protector.spawn = (tonumber(core.settings:get("protector_pvp_spawn")) or 0)
protector.damage = (tonumber(core.settings:get("protector_damage")) or 1)

protector.get_member_list = function(meta)
	return meta:get_string("members"):split(" ")
end

protector.set_member_list = function(meta, list)
	meta:set_string("members", table.concat(list, " "))
end

protector.is_member = function (meta, name)
	for _, n in ipairs(protector.get_member_list(meta)) do
		if n == name then
			return true
		end
	end
	return false
end

protector.add_member = function(meta, name)
	if protector.is_member(meta, name) then return end
	local list = protector.get_member_list(meta)
	table.insert(list, name)
	protector.set_member_list(meta,list)
end

protector.del_member = function(meta, name)
	local list = protector.get_member_list(meta)
	for i, n in ipairs(list) do
		if n == name then
			table.remove(list, i)
			break
		end
	end
	protector.set_member_list(meta, list)
end

-- Protector Interface

protector.generate_formspec = function(meta)
	local formspec = ""
		.. spec.size(8, 7)
		.. spec.style_type("label", { font_size = '+5', font = 'bold' })
		.. spec.label(3, 0, S("Protection"))
		.. spec.style_type("label", { font_size = '+0', font = 'normal', textcolor = '#fbb' })
		.. spec.label(0, 0.7, protector.form_error or '')
		.. spec.style_type("label", { font_size = '+0', font = 'normal', textcolor = '#ddd' })
		.. spec.label(0, 1.5, S("PUNCH node to show protected area or USE for area check"))
		.. spec.style_type("label", { font_size = '+0', font = 'normal', textcolor = '#fff' })
		.. spec.label(0, 2, S("Members: (type player name then press Enter to add)"))

	protector.form_error = nil

	local members = protector.get_member_list(meta)
	local npp = 12
	local i = 0
	for _, member in ipairs(members) do
			if i < npp then
				local pos_x = i % 4 * 2
				local pos_y = math.floor(i / 4 + 3)
				formspec = formspec
					.. spec.button(pos_x, pos_y, 1.5, .5, "protector_member", member)
					.. spec.button(pos_x + 1.25, pos_y, .75, .5, "protector_del_member_"..member, "X")
			end
			i = i + 1
	end

	if i < npp then
		local pos_x = i % 4 * 2
		local pos_y = math.floor(i / 4 + 3)
		formspec = formspec
			.. spec.field(pos_x + 0.3, pos_y + 0.3, 1.433, .5, "protector_add_member", "", "")
			.. spec.button(pos_x + 1.25, pos_y, 0.75, .5, "add", "+")
			.. spec.field_enter_after_edit("protector_add_member", "true")
			.. spec.field_close_on_enter("protector_add_member", "false")
	end

	formspec = formspec .. spec.button_exit(2.5, 6.5, 3, 0.5, "close_me", S("Close"))

	return formspec
end

-- ACTUAL PROTECTION SECTION

-- Infolevel:
-- 0 for no info
-- 1 for "This area is owned by <owner> !" if you can't dig
-- 2 for "This area is owned by <owner>.
-- 3 for checking protector overlaps

--- bones mod compatibility: the owner of a corpse is allowed to dig it
--- @param pos    Position
--- @param digger string
--- @return boolean
local function is_corpse_owner(pos, digger)
	local nodedef = core.registered_nodes[core.get_node(pos).name]
	if nodedef ~= nil and nodedef.groups['corpse'] then
		return core.get_meta(pos):get_string('owner') == digger
	end

	return false
end

--- @param digger    string
--- @param owner     string
--- @param pos       Position position of the protector
--- @param members   string
local function send_area_info(digger, owner, pos, members)
	core.chat_send_player(digger,
	S('This area is owned by')..' ' .. owner .. '.')
	core.chat_send_player(digger,
	S('Protection located at:')..' ' .. core.pos_to_string(pos))
	if members ~= '' then
		core.chat_send_player(digger,
		S('Members:')..' '.. members .. '.')
	end
end

--- Tells the digger that the area is protected (and punishes if it is needed).
--- @param digger    string
--- @param infolevel integer
--- @param owner     string
--- @param pos       Position position of the protector
--- @param members   string
local function notify_dig_denied(digger, infolevel, owner, pos, members)
	if infolevel == 1 then
		local dig_player = core.get_player_by_name(digger)
		dig_player:set_hp(dig_player:get_hp()-protector.damage)
		core.chat_send_player(digger,
		S('This area is owned by')..' ' .. owner .. '!')
	elseif infolevel == 2 then
		send_area_info(digger, owner, pos, members)
	end
end

--- @param positions Position[] positions of the protectors
--- @param digger    string
local function notify_can_build(positions, digger)
	if #positions < 1 then
		core.chat_send_player(digger,
		S('This area is not protected.'))
	end
	core.chat_send_player(digger, S('You can build here.'))
end

--- @param digger    string
--- @param owner     string
--- @param meta      MetaDataRef
--- @param onlyowner boolean
--- @return boolean
local function is_dig_denied(digger, owner, meta, onlyowner)
	return owner ~= digger and (onlyowner or not protector.is_member(meta, digger))
end

--- Delprotect privileged users can override protections, and the owner of a corpse is allowed to dig it.
--- @param pos       Position
--- @param digger    string
--- @param infolevel integer
--- @return boolean
local function is_dig_always_allowed(pos, digger, infolevel)
	if core.check_player_privs(digger, {delprotect = true}) and infolevel == 1 then
		return true
	end

	return is_corpse_owner(pos, digger)
end

--- Checks if the digger is allowed to dig in the protector area.
---
--- @param  r         integer     radius of the area to check
--- @param  pos       MapPosition position of the node to dig
--- @param  digger    string      player name of the digger
--- @param  onlyowner boolean     if `true`, only the owner can dig, members are not allowed
--- @param  infolevel integer     `0` for no info:
---   * 1 for "This area is owned by <owner> !" if you can't dig,
---   * 2 for "This area is owned by <owner>." and
---   * 3 for checking protector overlaps
---
--- @return
--- | boolean whether digger is allowed to dig in the protector area
--- | nil     there are no protectors nearby
protector.can_dig = function(r, pos, digger, onlyowner, infolevel)
	if not digger then return false end
	if not core.get_player_by_name(digger) then return false end

	if is_dig_always_allowed(pos, digger, infolevel) then
		return true
	end

	if infolevel == 3 then infolevel = 1 end

	-- Find the protector nodes

	local positions = core.find_nodes_in_area(
		{x = pos.x - r, y = pos.y - r, z = pos.z - r},
		{x = pos.x + r, y = pos.y + r, z = pos.z + r},
		{'group:protector'})

	local protectors_count = 0
	for _, p in ipairs(positions) do
		protectors_count = protectors_count + 1
		local meta    = core.get_meta(p)
		local owner   = meta:get_string('owner')
		local members = meta:get_string('members')

		if is_dig_denied(digger, owner, meta, onlyowner) then
			notify_dig_denied(digger, infolevel, owner, p, members)

			return false
		end

		if infolevel == 2 then
			send_area_info(digger, owner, positions[1]--[[@as MapVector we inside `for`, so `1` is present]], members)
			break
		end
	end

	if infolevel == 2 then
		notify_can_build(positions, digger)
	end

	if protectors_count == 0 then
		return nil
	end

	return true
end

-- Can node be added or removed, if so return node else true (for protected)

function protector.drop_wielded_item(digger)
	local player = core.get_player_by_name(digger)

	-- Stop random crashes
	if player == nil then
		return
	end

	if player:get_hp() == 0 then
		player:set_wielded_item("")
	else
		local itemstack = player:get_wielded_item()
		core.item_drop(itemstack, player, player:get_pos()) -- Drop entire itemstack
		player:set_wielded_item("") -- Remove itemstack from inventory
	end
end

-- Punish the player for unauthorized interaction
function protector.punish_for_unauthorized(digger)
	-- The hack explained:
	-- 1. Player places the node
	-- 2. Server returns the node to player's inventory
	-- 3. Some time (like 0.1s, nobody will feel this lag) passes and we
	--    drop the item
	-- 4. ???
	-- 5. PROFIT

	local dig_player = core.get_player_by_name(digger)
	if dig_player ~= nil then
		dig_player:set_hp(dig_player:get_hp()-protector.damage)
		core.after(0.1, protector.drop_wielded_item, digger)
	end
end

protector.old_is_protected = core.is_protected

-- Protector's is_protected function logic table (0 represents false, 1 represents true):
-- ===============================================
-- can_dig_result     |  nil   nil   0   1   0   1
-- old_is_protected   |  0     1     0   0   1   1
--                    -----------------------------
-- return             |  0     1     0   0   1   0
-- ===============================================
-- Discussion: https://github.com/lord-server/lord/issues/2388
function core.is_protected(pos, digger)
	local can_dig_result = protector.can_dig(protector.radius, pos, digger, false, 1)

	-- Situation A: if the node is possibly protected by other mod
	if protector.old_is_protected(pos, digger) then
		-- no protectors nearby - other mod decides if the node is protected
		if can_dig_result == nil then
			return true
		end

		-- the node is protected if all mods agree on that
		if not can_dig_result then
			protector.punish_for_unauthorized(digger)

			return true
		end
	end

	-- Situation B: if Protector is the only mod to decide
	--                           OR
	--              if other mod's opinion is irrelevant
	if can_dig_result ~= nil then
		-- if the node is in a protector's area
		if not can_dig_result then
			protector.punish_for_unauthorized(digger)
		end

		return not can_dig_result
	else
		-- if no protectors nearby
		return false
	end
end

--- Check if there is an overlap with another mod's area
--- @param  pos  Position  position of a protector sign
--- @param  user string    player name
--- @return      boolean   true if overlap exists and false if none
function protector.old_is_protected_overlap(pos, user)
	local min = vector.add(pos, -protector.radius)
	local max = vector.add(pos,  protector.radius)

	for x = min.x, max.x do
		for y = min.y, max.y do
			for z = min.z, max.z do
				if protector.old_is_protected({x = x, y = y, z = z}, user) then
					return true
				end
			end
		end
	end

	return false
end

-- Make sure protection block doesn't overlap another protector's area

protector.old_node_place = core.item_place

function core.item_place(itemstack, placer, pointed_thing, param2)

	local item_definition = core.registered_items[itemstack:get_name()]
	if item_definition then
	    if item_definition.groups and item_definition.groups.protector then
			local user = placer:get_player_name()
			local pos  = pointed_thing.under
			local can_dig_result = protector.can_dig(protector.radius * 2, pos, user, true, 3)
			if can_dig_result ~= nil then
				if not can_dig_result then
					-- Situation A: a protector nearby forbids placing a new protector here
					core.chat_send_player(user, S("Overlaps into another protected area!"))

					return itemstack
				else
					-- Situation B: a protector nearby allows placing a new protector here
					-- check if there is a mod that controls whether a node is protected
					if protector.old_is_protected_overlap(pos, user) then
						core.chat_send_player(user, S("Overlaps into another protected area!"))

						return itemstack
					end
				end
			else
				-- Situation C: no protectors nearby to allow or forbid placing a new protector here
				-- check if there is a mod that controls whether a node is protected
				if protector.old_is_protected_overlap(pos, user) then
					core.chat_send_player(user, S("Overlaps into another protected area!"))

					return itemstack
				end
			end
	    end
	end

	return protector.old_node_place(itemstack, placer, pointed_thing, param2)
end

-- END

--= Protection Logo

core.register_node("protector_lott:protect2", {
	description = S("Protection Logo"),
	tiles = {"protector_logo.png"},
	wield_image = "protector_logo.png",
	inventory_image = "protector_logo.png",
	sounds = default.node_sound_stone_defaults(),
	groups = {dig_immediate = 2, unbreakable = 1, protector = 1},
	paramtype = 'light',
	paramtype2 = "wallmounted",
	light_source = 2,
	drawtype = "nodebox",
	sunlight_propagates = true,
	walkable = true,
	use_texture_alpha = "clip",
	node_box = {
		type = "wallmounted",
		wall_top    = {-0.375, 0.4375, -0.5, 0.375, 0.5, 0.5},
		wall_bottom = {-0.375, -0.5, -0.5, 0.375, -0.4375, 0.5},
		wall_side   = {-0.5, -0.5, -0.375, -0.4375, 0.5, 0.375},
	},
	selection_box = {type = "wallmounted"},

	after_place_node = function(pos, placer)
		local meta = core.get_meta(pos)
		meta:set_string("owner", placer:get_player_name() or "")
		meta:set_string("infotext", S("Protection").." ("..S("owned by").." " .. meta:get_string("owner") .. ")")
		meta:set_string("members", "")
	end,

	on_use = function(itemstack, user, pointed_thing)
		if pointed_thing.type ~= "node" then return end
		protector.can_dig(protector.radius, pointed_thing.under, user:get_player_name(), false, 2)
	end,

	on_rightclick = function(pos, node, clicker, itemstack)
		local meta = core.get_meta(pos)
		if protector.can_dig(1, pos, clicker:get_player_name(), true, 1) then
			core.show_formspec(clicker:get_player_name(),
			"protector_lott:node_" .. core.pos_to_string(pos), protector.generate_formspec(meta))
		end
	end,

	on_punch = function(pos, node, puncher)
		if not protector.can_dig(1, pos, puncher:get_player_name(), true, 1) then
			return
		end
		core.add_entity(pos, "protector_lott:display")
	end,

	can_dig = function(pos, player)
		return protector.can_dig(1, pos, player:get_player_name(), true, 1)
	end,
})

core.register_craft({
	output = "protector_lott:protect2 4",
	recipe = {
		{"default:stone", "default:stone", "default:stone"},
		{"default:stone", "default:copper_ingot", "default:stone"},
		{"default:stone", "default:stone", "default:stone"},
	}
})

--- Adds the members typed in the field.
--- @param meta   MetaDataRef
--- @param fields table
local function add_members(meta, fields)
	if not ((fields.key_enter and fields.key_enter_field == 'protector_add_member') or fields.add) then
		return
	end

	if spec.escape(fields.protector_add_member) ~= fields.protector_add_member then
		protector.form_error = S('Invalid player name')
	else
		for _, i in ipairs(fields.protector_add_member:split(' ')) do
			protector.add_member(meta, i)
		end
	end
end

--- Deletes the member whose "X" button was pressed.
--- @param meta   MetaDataRef
--- @param fields table
local function delete_members(meta, fields)
	local prefix = 'protector_del_member_'
	for field, _ in pairs(fields) do
		if string.sub(field, 0, string.len(prefix)) == prefix then
			protector.del_member(meta, string.sub(field, string.len(prefix) + 1))
		end
	end
end

-- If name entered or button press
core.register_on_player_receive_fields(function(player,formname,fields)

	if string.sub(formname, 0, string.len('protector_lott:node_')) == 'protector_lott:node_' then

		local pos_s = string.sub(formname, string.len('protector_lott:node_') + 1)
		local pos = core.string_to_pos(pos_s)
		local meta = core.get_meta(pos)

		if not protector.can_dig(1, pos, player:get_player_name(), true, 1) then
			return
		end

		add_members(meta, fields)
		delete_members(meta, fields)

		if not (fields.close_me or fields.quit) then
			core.show_formspec(player:get_player_name(), formname, protector.generate_formspec(meta))
		end

	end

end)

core.register_entity("protector_lott:display", {
	initial_properties = {
		physical = false,
		collisionbox = {0, 0, 0, 0, 0, 0},
		visual = "wielditem",
		-- wielditem seems to be scaled to 1.5 times original node size
		visual_size = {x = 1.0 / 1.5, y = 1.0 / 1.5},
		textures = {"protector_lott:display_node"},
	},
	on_activate = function(self, staticdata)
		if legacy_mobs and legacy_mobs.entity == false then self.object:remove() end
	end,
	on_step = function(self, dtime)
		self.timer = (self.timer or 0) + dtime
		if self.timer > 10 then
			self.object:remove()
		end
	end,
})

-- Display-zone node, Do NOT place the display as a node,
-- it is made to be used as an entity (see above)
local x = protector.radius
core.register_node("protector_lott:display_node", {
	tiles = {"protector_display.png"},
	use_texture_alpha = "clip",
	walkable = false,
	drawtype = "nodebox",
	node_box = {
		type = "fixed",
		fixed = {
			-- sides
			{-(x+.55), -(x+.55), -(x+.55), -(x+.45), (x+.55), (x+.55)},
			{-(x+.55), -(x+.55), (x+.45), (x+.55), (x+.55), (x+.55)},
			{(x+.45), -(x+.55), -(x+.55), (x+.55), (x+.55), (x+.55)},
			{-(x+.55), -(x+.55), -(x+.55), (x+.55), (x+.55), -(x+.45)},
			-- top
			{-(x+.55), (x+.45), -(x+.55), (x+.55), (x+.55), (x+.55)},
			-- bottom
			{-(x+.55), -(x+.55), -(x+.55), (x+.55), -(x+.45), (x+.55)},
			-- middle (surround protector)
			{-.55,-.55,-.55, .55,.55,.55},
		},
	},
	selection_box = {
		type = "regular",
	},
	paramtype = "light",
	groups = {dig_immediate = 3, not_in_creative_inventory = 1},
	drop = "",
})

-- Disable PVP in your own protected areas
if core.settings:get_bool("enable_pvp") and protector.pvp then

	if core.register_on_punchplayer then

		core.register_on_punchplayer(
		function(player, hitter, time_from_last_punch, tool_capabilities, dir, damage)

			if not player or not hitter then
				core.log("warning", "[Protector] on_punchplayer called with nil objects")
				return true -- Запретить обработку удара если функция вызвана с nil аргументами
			end

			if not hitter:is_player() then
				return false -- Разрешить обработку удара от не-игроков (мобов и т.д.)
			end

			-- no pvp at spawn area
			local pos = player:get_pos()
			if pos.x < statspawn.x + protector.spawn
			and pos.x > statspawn.x - protector.spawn
			and pos.y < statspawn.y + protector.spawn
			and pos.y > statspawn.y - protector.spawn
			and pos.z < statspawn.z + protector.spawn
			and pos.z > statspawn.z - protector.spawn then
				return true
			end

			return core.is_protected(pos, hitter:get_player_name())

		end)
	else
		core.log("warning", "[Protector] pvp_protect not active, update your version of Minetest")
	end
else
	core.log("info", "[Protector] pvp_protect is disabled")
end

dofile(core.get_modpath(core.get_current_modname()).."/".."blocks.lua")
dofile(core.get_modpath(core.get_current_modname()).."/".."doors.lua")
dofile(core.get_modpath(core.get_current_modname()).."/".."chests.lua")
