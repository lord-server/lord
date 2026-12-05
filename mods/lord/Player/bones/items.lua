local S = core.get_mod_translator()

core.register_craftitem('bones:bonedust', {
	description       = S('Bone Dust'),
	inventory_image   = 'bones_bonedust.png',
	liquids_pointable = false,
	stack_max         = 99,
})

core.register_craftitem('bones:bone', {
	description     = S('Bone'),
	inventory_image = 'bones_bone_inv.png',
	on_place        = function(itemstack, placer, pointed_thing)
		if pointed_thing.type ~= 'node' then
			return itemstack
		end
		-- bone nodes are `buildable_to`, so don't let one bone replace another
		local under       = core.get_node(pointed_thing.under).name
		local under_def   = core.registered_nodes[under]
		local target_name = (under_def and under_def.buildable_to)
			and under
			or  core.get_node(pointed_thing.above).name
		if target_name == 'bones:bone_1' or target_name == 'bones:bone_2' then
			return itemstack
		end

		local stack  = ItemStack('bones:bone_' .. math.random(1, 2))
		local placed = core.item_place(stack, placer, pointed_thing, math.random(0, 3))

		return placed
			and ItemStack('bones:bone ' .. (itemstack:get_count() - (1 - placed:get_count())))
			or  itemstack
	end,
})

local px = 1 / 16
local common_definition = {
	description         = S('Bone'),
	inventory_image     = 'bones_bone_inv.png',
	wield_image         = 'bones_bone_inv.png',
	paramtype           = 'light',
	paramtype2          = 'facedir',
	sunlight_propagates = true,
	is_ground_content   = false,
	buildable_to        = true,
	drawtype            = 'nodebox',
	tiles               = { 'bones_bone.png' },
	groups              = { dig_immediate = 2, not_in_creative_inventory = 1 },
	drop                = 'bones:bone',
	sounds              = {
		footstep = { name = 'walk_on_bones', gain = 0.25 },
		dug      = { name = 'walk_on_bones', gain = 0.25 },
		dig      = { name = 'walk_on_bones', gain = 0.25 },
		place    = { name = 'walk_on_bones', gain = 0.25 },
	},
}

--- Registers bone node variant with given nodebox.
--- @param name           string     node name
--- @param fixed_node_box number[][] list of nodebox boxes
local function register_bone(name, fixed_node_box)
	local def = table.copy(common_definition)
	def.node_box = { type = 'fixed', fixed = fixed_node_box }
	core.register_node(name, def)
end
register_bone('bones:bone_1', {
	{ -6*px, -8*px, -7*px,  -4*px, -7*px, -5*px },
	{ -7*px, -8*px, -6*px,  -5*px, -7*px, -4*px },

	{  6*px, -8*px,  7*px,   4*px, -7*px,  5*px },
	{  7*px, -8*px,  6*px,   5*px, -7*px,  4*px },

	{ -6*px, -8*px, -6*px,  -4*px, -7*px, -4*px },
	{ -5*px, -8*px, -5*px,  -3*px, -7*px, -3*px },
	{ -4*px, -8*px, -4*px,  -2*px, -7*px, -2*px },
	{ -3*px, -8*px, -3*px,  -1*px, -7*px, -1*px },
	{ -2*px, -8*px, -2*px,   0*px, -7*px,  0*px },
	{ -1*px, -8*px, -1*px,   1*px, -7*px,  1*px },
	{  0*px, -8*px,  0*px,   2*px, -7*px,  2*px },
	{  1*px, -8*px,  1*px,   3*px, -7*px,  3*px },
	{  2*px, -8*px,  2*px,   4*px, -7*px,  4*px },
	{  3*px, -8*px,  3*px,   5*px, -7*px,  5*px },
	{  4*px, -8*px,  4*px,   6*px, -7*px,  6*px },
})
register_bone('bones:bone_2', {
	{ -2*px, -8*px, -3*px,  -4*px, -7*px, -5*px },
	{ -5*px, -8*px, -4*px,  -3*px, -7*px, -2*px },
	{ -3*px, -8*px, -3*px,  -1*px, -7*px, -1*px },
	{ -2*px, -8*px, -2*px,   0*px, -7*px,  0*px },
	{ -1*px, -8*px, -1*px,   1*px, -7*px,  1*px },
	{  0*px, -8*px,  0*px,   2*px, -7*px,  2*px },
	{  2*px, -8*px,  3*px,   4*px, -7*px,  5*px },
	{  3*px, -8*px,  2*px,   5*px, -7*px,  4*px },
	{  1*px, -8*px,  1*px,   3*px, -7*px,  3*px },
})

core.register_tool('bones:bone_scythe', {
	description       = S('Bone Scythe'),
	inventory_image   = 'bones_scythe.png',
	range             = 7,
	tool_capabilities = {
		full_punch_interval = 1.5,
		max_drop_level      = 1,
		groupcaps           = {
			snappy = { times = { [1] = 2.0, [2] = 1.00, [3] = 0.35 }, uses = 30, maxlevel = 3 },
		},
		damage_groups       = { fleshy = 4 },
	},
})
