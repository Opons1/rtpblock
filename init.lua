
rtpblock = {}
rtpblock.max_uses = 5
core.register_privilege("rtp")
local cd = {}

function rtpblock.teleport(name, pos1, pos2)
    local player = core.get_player_by_name(name)
    if not player then return end
	local min_x = math.min(pos1.x, pos2.x)
	local max_x = math.max(pos1.x, pos2.x)
	local min_z = math.min(pos1.z, pos2.z)
	local max_z = math.max(pos1.z, pos2.z)
    local pos = {}
    local repeats = 0
    while not pos.y do
	    pos.x = math.random(min_x, max_x)
	    pos.z = math.random(min_z, max_z)
        pos.y = core.get_spawn_level(pos.x, pos.z)
        if repeats > 20 then
            core.chat_send_player(name, "Teleport Failed!")
            return
        end
        repeats = repeats + 1
    end    
	player:set_pos(pos)
    return true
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
    on_punch = function(pos, node, puncher)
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
    on_use = function(itemstack, user, pointed_thing)
        if type(user) == "userdata" then
            rtpblock.teleport(user:get_player_name(), {x = -25000, z = -25000}, {x = 25000, z = 25000})
            itemstack:take_item()
            return itemstack
        end
    end,
})