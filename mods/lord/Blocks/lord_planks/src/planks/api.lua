local S      = core.get_mod_translator()
local logger = core.get_mod_logger()


local planks = {
	--- @type table<string,NodeDefinition>|NodeDefinition[]
	nodes = {},
	--- @type table<string,NodeDefinition>|NodeDefinition[]
	lord_nodes = {},
}

--- @param node_name string technical node name ("<mod>:<node>").
local function add_existing(node_name)
	local definition = core.registered_nodes[node_name]
	core.override_item(node_name, {
		groups = table.overwrite(definition.groups or {}, { planks = 1 }),
	})
	planks.nodes[node_name] = definition
end

--- @param node_name string       technical node name ("<mod>:<node>").
--- @param hardness  number       how difficult to chop.
--- @param craft?    string|table node name to craft from, or table with own recipe. `nil` to skip craft registration.
--- @param groups?   table        additional or overwrite groups (default: {choppy = hardness, flammable = 3, wood = 1})
--- @param title?    string       prefix to description of nodes or will extracted from `node_bane` (`title`.." Planks")
local function register_planks(node_name, hardness, craft, groups, title)
	local sub_name = node_name:split(":")[2]
	assert(sub_name, "Invalid node name: " .. node_name)
	title = title and title:first_to_upper() or sub_name:first_to_upper()
	local texture = node_name:replace(":", "_") .. ".png"
	if not io.file_exists(core.get_mod_textures_folder() .. texture) then
		logger.warning("Can't find texture: \"%s\". Planks `%s` not registered.", texture, node_name)
		return
	end

	-- bin/minetest --info 2>&1 | grep 'use texture'
	logger.info("use texture: " .. texture .. " at " .. __FILE_LINE__())

	core.register_node(node_name, {
		description  = S(title .. " Planks"),
		tiles        = { texture },
		groups       = table.overwrite({
			choppy         = hardness,
			flammable      = 3,
			wood           = 1,
			planks         = 1,
			wall_connected = 1,
		}, groups or {}),
		sounds       = default.node_sound_wood_defaults(),
		paramtype2   = "facedir",
		place_param2 = 0,
	})

	planks.nodes[node_name]      = core.registered_nodes[node_name]
	planks.lord_nodes[node_name] = core.registered_nodes[node_name]

	local stairs_sub_name = sub_name
	stairs.register_stair_and_slab(
		stairs_sub_name,
		node_name,
		table.overwrite({ choppy = hardness, flammable = 3, wooden = 1 }, groups or {}),
		{ texture },
		S(title .. " Wood Stair"),
		S(title .. " Wood Slab"),
		default.node_sound_wood_defaults(),
		false,
		S("Inner " .. title .. " Wood Stair"),
		S("Outer " .. title .. " Wood Stair")
	)

	if craft == nil then
		return
	end
	core.register_craft({
		output = node_name .. " 4",
		recipe = type(craft) == "string"
			and { { craft } }
			or craft
	})
end


return {
	add_existing    = add_existing,
	register_planks = register_planks,
	--- @return table<string, NodeDefinition>
	get_nodes       = function() return planks.nodes end,
	--- @return table<string, NodeDefinition>
	get_lord_nodes  = function() return planks.lord_nodes end,
}
