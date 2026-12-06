local base_url = core.settings:get("lord_web_api.base_url")
local timeout  = core.settings:get("lord_web_api.timeout")
local token    = core.settings:get("lord_web_api.token")

if not base_url then
	core.log("warning", "Can't find setting `lord_web_api.base_url`.")
	return false
end
if not token then
	core.log("warning", "Can't find setting `lord_web_api.token`. Requests will be sent without authorization.")
end

--- @class web_api.config
local config = {
	--- @type string
	base_url = base_url,
	--- @type number @in seconds
	timeout  = tonumber(timeout) or 5,
	--- @type string|nil
	token    = token,
}


return config
