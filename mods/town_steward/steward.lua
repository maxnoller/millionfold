-- Keeps power and water ahead of demand, as long as there is money to spare.
-- Everything worth keeping goes into 'memory', which is saved with the city.

local RESERVE = 20000   -- never spend the last of the money

function on_start()
    memory.built = 0
    memory.spent = 0
    memory.rest = 0     -- days to wait before looking again
end

-- Any building of ours will do as a place to start looking.
local function near_town()
    local homes = city.buildings("homes")
    if #homes == 0 then return nil end
    local b = city.building(homes[math.random(#homes)])
    return b.x, b.y
end

local function build(what, why)
    local price = city.price(what)
    if city.stat("money") < price + RESERVE then return end
    local x, y = near_town()
    if not x then return end
    local sx, sy = city.find_site(what, x, y, 48)
    if not sx then return end
    local id = city.place(what, sx, sy)
    if id then
        memory.built = memory.built + 1
        memory.spent = memory.spent + price
        city.say(why .. " That was €" .. price .. ".")
    end
end

function on_day(day)
    if not memory.rest then on_start() end      -- the mod was added to a running city
    if memory.rest > 0 then
        memory.rest = memory.rest - 1
        return
    end
    local s = city.stats()
    if s.power_need * 1.2 + 50 > s.power_made then
        build("wind_farm", "The lamps were flickering, so I ordered a wind farm.")
        memory.rest = 2
    elseif s.water_need * 1.2 + 50 > s.water_made then
        build("pump", "The taps ran slow, so I ordered a pump.")
        memory.rest = 2
    end
end

function on_notice(topic, text)
    if topic == "debt" then city.warn("We are in the red. I have stopped building.") end
end
