-- A small town, built the way a player would. Try it with
--   millionfold run-script docs/first_town.lua --days 60

local function level_ground(size)
    local n = city.size()
    for y = math.floor(n * 0.4), n - size, 8 do
        for x = math.floor(n * 0.3), n - size, 8 do
            local good = true
            for dy = 0, size, 4 do
                for dx = 0, size, 4 do
                    local t = city.tile(x + dx, y + dy)
                    if not t or t.water or t.height > 12 then good = false end
                end
            end
            if good then return x, y end
        end
    end
end

function on_start()
    local x, y = level_ground(32)
    assert(x, "no level ground")
    for k = 0, 32, 8 do
        assert(city.road(x, y + k, x + 32, y + k, "street"))
        assert(city.road(x + k, y, x + k, y + 32, "street"))
    end
    city.zone(x, y, x + 32, y + 15, "homes_low")
    city.zone(x, y + 16, x + 15, y + 24, "shops_low")
    city.zone(x + 16, y + 16, x + 32, y + 32, "industry")
    for _, what in ipairs({ "gas_plant", "pump", "clinic", "school", "fire_house", "park" }) do
        local sx, sy = city.find_site(what, x + 16, y + 16)
        local id, why = city.place(what, sx, sy)
        if not id then error("no " .. what .. ": " .. why) end
    end
    memory.x, memory.y = x, y
    print("founded at " .. x .. ", " .. y .. " with " .. city.stat("money") .. " left")
end

function on_building(b)
    memory.houses = (memory.houses or 0) + 1
end

function on_day(day)
    if day == 60 then
        print("houses and shops raised: " .. memory.houses)
        assert(city.stat("people") > 100, "nobody came")
    end
end

function on_notice(topic, text)
    print("notice: " .. topic .. ": " .. text)
end
