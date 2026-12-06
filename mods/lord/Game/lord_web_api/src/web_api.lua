local Api    = require("web_api.Api")
local config = require("web_api.config") --- @as web_api.config


--- @type web_api.Api
web_api = nil --- @diagnostic disable-line: assign-type-mismatch

local function register_api()
	if not config then
		core.log("warning", "Can't initialize `web_api`: `config` not loaded.")
		return
	end

	local client = http.Client:new(config.base_url, {
		timeout       = config.timeout,
		extra_headers = config.token and { "Authorization: Bearer " .. config.token } or nil,
	})

	_G.web_api = Api:new(client)
end


return {
	--- @param mod core.Mod
	init = function(mod)
		register_api()
	end,
}
