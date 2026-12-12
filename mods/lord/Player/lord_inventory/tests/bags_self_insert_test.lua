-- Standalone test for BagsTab: a bag must not be put into its own contents.
-- Run from the repository root: lua mods/lord/Player/lord_inventory/tests/bags_self_insert_test.lua

local DEFINITIONS = {
	['bags:small'] = { groups = { bagslots = 8 } },
	['default:stone'] = { groups = {} },
}

local allow_callback = nil

_G.core = {
	get_mod_translator = function() return function(text) return text end end,
	register_on_joinplayer = function() end,
	register_allow_player_inventory_action = function(callback) allow_callback = callback end,
}

_G.base_classes = {
	Form = {
		Element = {
			Tab = {
				extended = function(_, obj) return obj or {} end,
			},
		},
	},
}

local script_dir = arg[0]:match('^(.*)/[^/]*$') or '.'
dofile(script_dir .. '/../src/inventory/Form/BagsTab.lua')

local function stack(name)
	return {
		name = name,
		is_empty = function(self) return self.name == '' end,
		get_definition = function(self) return DEFINITIONS[self.name] or DEFINITIONS['default:stone'] end,
	}
end

local function make_inventory(slots)
	return {
		get_stack = function(_, list, index)
			return slots[list] or stack('')
		end,
	}
end

local failures = 0

local function check(name, actual, expected)
	if actual ~= expected then
		failures = failures + 1
		print(('FAIL %s: expected %s, got %s'):format(name, tostring(expected), tostring(actual)))
	else
		print(('ok   %s'):format(name))
	end
end

local function run(inventory, action, info)
	if allow_callback == nil then
		return 'no callback'
	end
	return allow_callback(nil, action, inventory, info)
end

-- Bag 1 was picked up from its slot (slot is empty), its contents are still open.
local empty_bag1 = make_inventory({ bag1 = stack(''), bag2 = stack('bags:small') })
check('self-insert by put is denied', run(empty_bag1, 'put',
	{ listname = 'bag1contents', index = 1, stack = stack('bags:small') }), 0)
check('self-insert by move is denied', run(make_inventory({
	bag1 = stack(''),
	main = stack('bags:small'),
}), 'move', { from_list = 'main', from_index = 1, to_list = 'bag1contents', to_index = 1, count = 1 }), 0)

-- Bag 1 is still in its slot, so a different bag may be put into its contents.
local full_bag1 = make_inventory({ bag1 = stack('bags:small'), bag2 = stack('bags:small') })
check('other bag into filled bag is allowed', run(full_bag1, 'put',
	{ listname = 'bag1contents', index = 1, stack = stack('bags:small') }), nil)

-- Items that are not bags are not affected.
check('non-bag into empty bag contents is allowed', run(empty_bag1, 'put',
	{ listname = 'bag1contents', index = 1, stack = stack('default:stone') }), nil)

-- Other lists are not affected.
check('bag put into main is allowed', run(empty_bag1, 'put',
	{ listname = 'main', index = 1, stack = stack('bags:small') }), nil)

if failures > 0 then
	print(('%d check(s) failed'):format(failures))
	os.exit(1)
end
print('all checks passed')
