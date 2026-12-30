local Players    = require('web_api.api.Players')
local Clans      = require('web_api.api.Clans')
local Shops      = require('web_api.api.Shops')
local Deliveries = require('web_api.api.Deliveries')


--- @class web_api.Api
local Api = {
	--- @type web_api.api.Players
	players    = nil, --- @diagnostic disable-line: assign-type-mismatch
	--- @type web_api.api.Clans
	clans      = nil, --- @diagnostic disable-line: assign-type-mismatch
	--- @type web_api.api.Deliveries
	deliveries = nil, --- @diagnostic disable-line: assign-type-mismatch
}

--- @param client http.Client
function Api:new(client)
	local class = self
	self = {}

	self.players    = Players:new(client)
	self.clans      = Clans:new(client)
	self.shops      = Shops:new(client)
	self.deliveries = Deliveries:new(client)

	return setmetatable(self, { __index = class })
end


return Api
