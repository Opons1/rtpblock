
rtpblock = {}
rtpblock.max_uses = 5
core.register_privilege("rtp")
local cd = {}

--make life not pain
local blacklisted_biomes = {
    ["desert"] = true,
    ["icesheet"] = true,
    ["fiery"] = true,

}

local blacklisted_ids = {}
core.register_on_mods_loaded(function()
    for name, _ in pairs(blacklisted_biomes) do
        local id = core.get_biome_id(name)
        if id then
            blacklisted_ids[id] = true
        end
    end
end)

function rtpblock.teleport(name, pos1, pos2, safe)
    local player = core.get_player_by_name(name)
    if not player then return end
	local min_x = math.min(pos1.x, pos2.x)
	local max_x = math.max(pos1.x, pos2.x)
	local min_z = math.min(pos1.z, pos2.z)
	local max_z = math.max(pos1.z, pos2.z)
    local pos = {}
    local repeats = 0
    local successful
    while not successful do
	    pos.x = math.random(min_x, max_x)
	    pos.z = math.random(min_z, max_z)
        pos.y = core.get_spawn_level(pos.x, pos.z)
        if pos.y and not core.is_protected(pos, name) then
            local biome_data = core.get_biome_data(pos)
            if not (biome_data and blacklisted_ids[biome_data.biome]) or not safe then
                successful = true
            end
        end
        if repeats > 250 then
            core.chat_send_player(name, "Teleport Failed!")
            return false
        end
        repeats = repeats + 1
    end
	player:set_pos(pos)
    return pos
end

core.register_chatcommand("rtp", {
    privs = {rtp = true},
    func = function(name)
        local cooldown = cd[name]
        local can_tp
        if not cooldown then
            can_tp = true
        else
            if (cooldown + 10000000) < core.get_us_time() then
                can_tp = true
            else
                core.chat_send_player(name, "Wait 10 seconds before trying again")
            end
        end
        if can_tp then
            cd[name] = core.get_us_time()
            rtpblock.teleport(name, {x = -30000, z = -30000}, {x = 30000, z = 30000})
        end
    end
})

core.register_node("rtpblock:block", {
    description = "Random Teleport Block",
    tiles = {"rtpblock.png"},
    groups = {oddly_breakable_by_hand = 1},
    on_punch = function(pos, _, puncher)
        if puncher and puncher:is_player() and type(puncher) == "userdata" then
            local meta = core.get_meta(pos)
            local name = puncher:get_player_name()
            local uses = meta:get_int(name)
            if uses < rtpblock.max_uses then
                meta:set_int(name, uses + 1)
                core.chat_send_player(name, (4-uses) .. " uses left!")
                rtpblock.teleport(name, {x = -15000, z = -15000}, {x = 15000, z = 15000})
            else
                core.chat_send_player(name, "You have already reached the maximum number of teleports!")
            end
        end
    end
})

core.register_craftitem("rtpblock:rtpcoin", {
    description = "Random Teleport Coin",
    inventory_image = "rtpcoin.png",
    on_use = function(itemstack, user, _)
        if type(user) == "userdata" then
            rtpblock.teleport(user:get_player_name(), {x = -25000, z = -25000}, {x = 25000, z = 25000})
            itemstack:take_item()
            return itemstack
        end
    end,
})


spawn.register_on_spawn(function(player, _)
    local name = player:get_player_name() or nil

    local has_bed = beds.spawn[name]
    if not has_bed then
        local meta = player:get_meta()
        local stringpos = meta:get_string("rtphomespawn")
        local pos
        if stringpos == "" then
            pos = rtpblock.teleport(name, {x = -20000, z = -20000}, {x = 20000, z = 20000}, true)
            if not pos then
                core.chat_send_player(name,
                    "Your spawn location could not be found, please do /homespawn to find a suitable location")
                return
            end
            meta:set_string("rtphomespawn", core.pos_to_string(pos))
        else
            pos = core.string_to_pos(stringpos)
            player:set_pos(pos)
        end
        return true
    end
end)

core.register_chatcommand("homespawn", {
    func = function(name)
        local player = core.get_player_by_name(name)
        if not player then return "You dont exist apparently, try again." end
        local meta = player:get_meta()
        local pos = meta:get_string("rtphomespawn")
        if pos == "" then
            local newpos = rtpblock.teleport(name, {x = -20000, z = -20000}, {x = 20000, z = 20000}, true)
            if not newpos then
                return "Your spawn location could not be found, please do /homespawn again to find a suitable location"
            end
            meta:set_string("rtphomespawn", core.pos_to_string(newpos))
            return "Successfully returned to spawn point."
        else
            local newpos = core.string_to_pos(pos)
            player:set_pos(newpos)
            return "Successfully returned to spawn point."
        end
    end
})