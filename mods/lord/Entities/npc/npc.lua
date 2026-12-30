local S = core.get_mod_translator()
local esc = core.formspec_escape

npc = {
	["required_priv"] = "server",
	["player_mobs"] = {},
}

---allow place if admin or mob allows
---@param definition table mob definition
---@param playername string playername
---@return boolean
local function can_place(definition, playername)
	local allowed = core.get_player_privs(playername)[npc.required_priv]
	if definition.can_place then
		allowed = allowed or definition.can_place(playername)
	end
	return allowed
end

---allow edit if admin or mob allows
---@param self table mob object
---@param playername string playername
---@return boolean
local function can_edit(self, playername)
	local allowed = core.get_player_privs(playername)[npc.required_priv]
	if self.definition.can_edit then
		allowed = allowed or self.definition.can_edit(self, playername)
	end
	return allowed
end

local function build_main_form(self)
	--- build main form for not admin
	local width = self.width
	local bw = width - 0.5
	local pos = 0
	local formspec = ""

	-- show greeting
	formspec = formspec.."textarea[0.5,"..pos..";"..bw..",1.5;;;"..esc(self.greeting).."]"
	pos = pos + 1.5

	-- show mob content
	local content, newpos = self:user_mob_content(width, pos)
	formspec = formspec..content
	pos = newpos

	-- show Close button
	pos = pos + 0.2
	formspec = formspec.."button_exit[0.25,"..pos..";"..bw..",1;close_form;"..esc(S("Close")).."]"
	pos = pos + 1
	formspec = "size["..width..","..pos.."]"..formspec
	return formspec
end

---show mobname and greeting editable fields
---@param self table mob object
---@param formspec string current formspec
---@param pos number current position
---@param bw number width
---@return string, number
local function build_edit_header(self, formspec, pos, bw)
	formspec = formspec.."field[0.5,"..pos..";"..bw..",0.5;edit_name;;"..esc(self.mobname).."]"
	pos = pos + 1
	formspec = formspec.."field[0.5,"..pos..";"..bw..",0.5;edit_color;;"..esc(self.color).."]"
	pos = pos + 1
	formspec = formspec.."field[0.5,"..pos..";"..bw..",0.5;edit_texture;;"..esc(self.texture).."]"
	pos = pos + 1
	formspec = formspec.."textarea[0.5,"..pos..";"..bw..",1.5;edit_greeting;;"..esc(self.greeting).."]"
	pos = pos + 1.5
	return formspec, pos
end

---build main form for mob owner or admin
---@param self table mob object
---@return string
local function build_main_form_editable(self)
	local width = self.width
	local bw = width - 0.5
	local pos = 0.5
	local formspec = ""

	if self.build_edit_header == nil then
		formspec, pos = build_edit_header(self, formspec, pos, bw)
	else
		formspec, pos = self:build_edit_header(formspec, pos, bw)
	end

	-- show mob content (editable)
	local content, newpos = self:admin_mob_content(width, pos)
	formspec = formspec..content
	pos = newpos

	-- show Take and Close buttons
	pos = pos + 0.5
	formspec = formspec.."button[0.25,"..pos..";"..bw..",1;save_main;"..esc(S("Save")).."]"
	pos = pos + 1
	formspec = formspec.."button_exit[0.25,"..pos..";"..bw..",1;take_mob;"..esc(S("Take")).."]"
	pos = pos + 1
	formspec = formspec.."button_exit[0.25,"..pos..";"..bw..",1;close_form;"..esc(S("Close")).."]"
	pos = pos + 1
	formspec = "size["..width..","..pos.."]"..formspec
	return formspec
end

local function show_main(self, clicker)
	local player = clicker:get_player_name()

	if can_edit(self, player) and not clicker:get_player_control().aux1 then
		local can_edit_mobname = true
		if self.definition.can_edit_mobname ~= nil then
			can_edit_mobname = self.definition.can_edit_mobname
		end
		core.show_formspec(player, "npc:main_form", build_main_form_editable(self, can_edit_mobname))
	else
		core.show_formspec(player, "npc:main_form", build_main_form(self))
	end
end

core.register_on_player_receive_fields(function(clicker, formname, fields)
	local player = clicker:get_player_name()

	local self = npc.player_mobs[player]
	if self == nil then
		return
	end

	local player_can_edit = can_edit(self, player)
	if formname == "npc:main_form" then
		-- handling main form
		if fields["save_main"] ~= nil then
			-- save mob name and greeting
			if self.header_form_handler then
				self:header_form_handler(fields)
			else
				self.mobname  = fields["edit_name"]
				self.color    = fields["edit_color"]
				self.greeting = fields["edit_greeting"]
				self.texture  = fields["edit_texture"]
				self.object:set_properties({
				    nametag       = self.mobname,
				    nametag_color = self.color,
				    textures      = {self.texture},
				})
			end
			self:show_main(clicker)
		elseif fields["take_mob"] ~= nil then
			-- take mob to inventory
			local inventory = clicker:get_inventory()
			if inventory:room_for_item("main", self.name) then
				local new_stack = ItemStack(self.name.."_egg")

				local data_str = self:get_staticdata()
				new_stack:set_metadata(data_str)

				local inv = clicker:get_inventory()
				if inv:room_for_item("main", new_stack) then
					inv:add_item("main", new_stack)
				else
					core.add_item(clicker:get_pos(), new_stack)
				end

				self.object:remove()
				npc.player_mobs[player] = nil
			end
		elseif fields["close_form"] ~= nil then
			-- form will close automatically
			npc.player_mobs[player] = nil
		else
			-- call mob content
			self:main_form_handle(clicker, fields, player_can_edit)
		end
	else
		-- handle mob content
		self:form_handle(clicker, formname, fields, player_can_edit)
	end
end)

local function face_pos(self, pos)
	local s = self.object:get_pos()
	local vec = {x=pos.x-s.x, y=pos.y-s.y, z=pos.z-s.z}
	local yaw = math.atan2(vec.z,vec.x)-math.pi/2
	if self.drawtype == "side" then
		yaw = yaw+(math.pi/2)
	end
	self.object:set_yaw(yaw)
	return yaw
end


local function interact_infomob(self, clicker)
	local player = clicker:get_player_name()
	if can_edit(self, player) or self.face_user then
		face_pos(self, clicker:get_pos())
	end
	npc.player_mobs[player] = self
	self:show_main(clicker)
end

local function default_user_mob_content(self, width, pos)
	return "", pos
end

local function default_admin_mob_content(self, width, pos)
	return "", pos
end

local function default_main_form_handle(self, clicker, fields, player_can_edit)
end

local function default_form_handle(self, clicker, formname, fields, player_can_edit)
end

local function default_init_from_staticdata(self, mobdata)
end

local function default_init_new(self)
end

local function default_configure_placed(self, playername)
end

local function default_get_mobdata(self)
	return core.serialize({})
end

local function on_activate(self, staticdata)
	local data = core.deserialize(staticdata)
	if data ~= nil then
		if data["mobdata"] ~= nil then
			self:init_from_staticdata(data["mobdata"])
		else
			self:init_new()
		end

		if data["mobname"] ~= nil then
			self.mobname = data["mobname"]
		else
			self.mobname = self.definition.mobname
		end

		if data["color"] ~= nil then
			self.color = data["color"]
		else
			self.color = self.definition.color
		end

		if data["greeting"] ~= nil then
			self.greeting = data["greeting"]
		else
			self.greeting = self.definition.message
		end

		if data["texture"] ~= nil then
			self.texture = data["texture"]
		else
			self.texture = self.definition.texture
		end
	else
		self.mobname  = self.definition.mobname
		self.color    = self.definition.color
		self.greeting = self.definition.message
		self.texture  = self.definition.texture
		self:init_new()
	end

	self.object:set_armor_groups({immortal = 1})
	self.object:set_properties({
		nametag       = self.mobname,
		nametag_color = self.color,
		textures      = {self.texture},
	})
end

local function get_staticdata(self)
	local data = {
		["mobname"] = self.mobname,
		["color"] = self.color,
		["texture"] = self.texture,
		["greeting"] = self.greeting,
		["mobdata"] = self:get_mobdata(),
	}
	return core.serialize(data)
end

local PROPERTY_DEFAULTS = {
	texture   = 'lottmobs_rohan_guard_2.png',
	mobname   = 'Меродок',
	greeting  = 'Привет! Как дела, что делаешь?',
	color     = '#FFBB00',
	face_user = false,
	width     = 8,
}

-- mob content functions
local FUNCTION_DEFAULTS = {
	user_mob_content     = default_user_mob_content,
	admin_mob_content    = default_admin_mob_content,
	main_form_handle     = default_main_form_handle,
	form_handle          = default_form_handle,
	init_from_staticdata = default_init_from_staticdata,
	init_new             = default_init_new,
	get_mobdata          = default_get_mobdata,
	configure_placed     = default_configure_placed,
}

--- @param name       string
--- @param definition table mob definition
local function register_entity(name, definition)
	local entity = {
		definition = definition,

		initial_properties = {
			physical = true,
			collisionbox = {-0.3,-1.0,-0.3, 0.3,0.8,0.3},
			visual = 'mesh',
			mesh = 'lottarmor_character_old.b3d',
		},

		on_rightclick = interact_infomob,
		on_punch = interact_infomob,
		show_main = show_main,

		build_edit_header = definition.build_edit_header,
		header_form_handler = definition.header_form_handler,

		on_activate = on_activate,
		get_staticdata = get_staticdata,
	}
	for key, default in pairs(PROPERTY_DEFAULTS) do
		entity[key] = definition[key] or default
	end
	for key, default in pairs(FUNCTION_DEFAULTS) do
		entity[key] = definition[key] or default
	end

	core.register_entity(name, entity)
end

--- @param name       string
--- @param definition table mob definition
--- @return function `on_place` callback of the mob's egg
local function make_egg_on_place(name, definition)
	return function(itemstack, placer, pointed_thing)
		local player = placer:get_player_name()
		if not can_place(definition, player) then
			return
		end

		local pos = pointed_thing.above

		-- am I clicking on something with existing on_rightclick function?
		local under = core.get_node(pointed_thing.under)
		local def = core.registered_nodes[under.name]
		if def and def.on_rightclick then
			return def.on_rightclick(pointed_thing.under, under, placer, itemstack, pointed_thing)
		end

		if pos and not core.is_protected(pos, player) then
			pos.y            = pos.y + 0.5

			local data       = itemstack:get_metadata()
			local entity     = core.add_entity(pos, name, data)
			local lua_entity = entity:get_luaentity()

			if not lua_entity then
				entity:remove()
				return
			end

			-- since mob is unique we remove egg once spawned
			itemstack:take_item()

			lua_entity:configure_placed(player)
		end

		return itemstack
	end
end

function npc:register_mob(name, definition)
	register_entity(name, definition)

	core.register_craftitem(name..'_egg', {
		description = definition.description or name..' egg',
		inventory_image = 'npc_info_mob.png',
		groups = {not_in_creative_inventory = 1},
		stack_max = 1,

		on_place = make_egg_on_place(name, definition),
	})
end
