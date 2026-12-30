local RESOURCE = '/deliveries'

--- @class web_api.api.Deliveries: http.Resource
local Deliveries = {
	resource = RESOURCE,
}

setmetatable(Deliveries, { __index = http.Resource })

--- @private
--- @param on_success http.Client.callback
--- @param on_error   http.Client.callback
--- @return http.Client
function Deliveries:with_callbacks(on_success, on_error)
	assert(type(on_error) == 'function', 'Expected a delivery error callback')

	return self.client:on_success(on_success):on_error(on_error)
end

--- Pending deliveries for all players on the server.
--- @param on_success http.Client.callback
--- @param on_error   http.Client.callback
function Deliveries:list(on_success, on_error)
	self:with_callbacks(on_success, on_error):get(self.resource)
end

--- Pending deliveries for one player.
--- @param player_name string
--- @param on_success  http.Client.callback
--- @param on_error    http.Client.callback
function Deliveries:for_player(player_name, on_success, on_error)
	assert(player_name and player_name ~= '', 'Expected a player name')
	local url = self.resource .. '?player=' .. core.urlencode(player_name)

	self:with_callbacks(on_success, on_error):get(url)
end

--- Repeated confirmations succeed. A canceled delivery returns 409, an unknown delivery returns 404.
--- @param delivery_id number
--- @param on_success  http.Client.callback
--- @param on_error    http.Client.callback
function Deliveries:confirm(delivery_id, on_success, on_error)
	local url = self.resource .. '/' .. delivery_id .. '/confirm'
	self:with_callbacks(on_success, on_error):post(url)
end


return Deliveries
