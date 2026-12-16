local DefaultStyle = require('forms.DefaultStyle')
local FormsPrepend = require('forms.prepend')
local FormsSpec    = require('forms.Spec')


--- @class (partial) forms
forms = {}

local function register_api()
	--- @class (partial) forms
	forms = {
		DefaultStyle = DefaultStyle,
		Spec         = FormsSpec,
	}
end


return {
	--- @param mod core.Mod
	init = function(mod)
		register_api()
		FormsPrepend.register()
	end
}
