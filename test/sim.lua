-- A small CC: Tweaked world for hive.lua. W is the scenario
local W = ...
local clock, S = W.clock or 0, W
S.blocks = S.blocks or {}
S.net = S.net or {}
local real = { pcall = pcall, load = load, print = print }
local function key(a, b, y) return a .. "," .. b .. "," .. y end
local T = S.T
local function err(...) error("SIM: " .. table.concat({ ... }, " "), 0) end
S.errors = S.errors or {}
-- blocks
local function raw(a, b, y)
  local v = S.blocks[key(a, b, y)]
  if v ~= nil then return v or nil end
  if y >= 0 then return nil end
  if S.mining then local Y = y + S.mining -- the Mining Dimension of ATM10
    return { name = "minecraft:" .. (Y > 251 and "grass_block" or Y > 247 and "dirt" or Y > 128 and "stone" or Y > 64 and "deepslate" or Y > 0 and "netherrack" or "end_stone") } end
  if y == -1 then return { name = "minecraft:grass_block" } end
  if y < -60 then return { name = "minecraft:bedrock", fixed = true } end
  if y < -10 and (a * 7 + b * 13 + y * 5) % 97 == 0 then return { name = "minecraft:iron_ore" } end
  return { name = y > -4 and "minecraft:dirt" or "minecraft:stone" }
end
local function isSource(v) return v and v.name == "minecraft:water" and v.state.level == 0 end
local function get(a, b, y)
  local v = raw(a, b, y)
  if not v and y == -1 then
    local n, any = 0, false
    for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do if isSource(raw(a + d[1], b + d[2], y)) then n = n + 1 end end
    if n >= 2 then v = { name = "minecraft:water", state = { level = 0 } }; S.blocks[key(a, b, y)] = v
    elseif n == 1 then v = { name = "minecraft:water", state = { level = 1 } } end
  end
  if v and v.planted then
    local under = raw(a, b, y - 2)
    local n = 0; for d = 2, 11 do local u = raw(a, b, y - d); if u and u.name:find("accelerator") then n = n + 1 end end
    local grow = v.grow / (1 + 6.8 * n)
    if v.crux and not (under and under.name == v.crux) then grow = 1e9 end
    v.state.age = math.min(v.max, v.age0 + math.floor((clock - v.planted) / grow))
  end
  return v
end
local function set(a, b, y, v) S.blocks[key(a, b, y)] = v or false end
local function liquid(v) return not v or v.name == "minecraft:water" or v.name == "minecraft:lava" end
-- items
local function maxStack(n) return (n:find('soul_jar') or n:find("diamond_") or n:find("_bucket$") or n:find("shears") or n:find("master_infusion")) and 1 or n == "minecraft:bucket" and 16 or 64 end
local function add(inv, size, name, count, from, to)
  for pass = 1, 2 do for s = from or 1, to or size do
    if count == 0 then return 0 end
    local i = inv[s]
    if pass == 1 and i and i.name == name or pass == 2 and not i then
      local n = math.min(count, (inv.limit or maxStack(name)) - (i and i.count or 0))
      if n > 0 then inv[s] = { name = name, count = (i and i.count or 0) + n }; count = count - n end
    end
  end end
  return count
end
local function takeFrom(inv, s, n)
  local i = inv[s]; n = math.min(n, i.count)
  i.count = i.count - n; if i.count == 0 then inv[s] = nil end
  return i.name, n
end
S.ground = S.ground or {}
local function give(name, count) -- into the turtle, from the selected slot on
  local left = add(T.inv, 16, name, count, T.sel, 16); left = add(T.inv, 16, name, left)
  if left > 0 then S.ground[name] = (S.ground[name] or 0) + left end
end
local DIR = { [0] = { 1, 0 }, { 0, 1 }, { -1, 0 }, { 0, -1 } }
local function at(d)
  if d == "up" then return T.a, T.b, T.y + 1 elseif d == "down" then return T.a, T.b, T.y - 1 end
  local s = d == "back" and -1 or 1
  return T.a + s * DIR[T.h][1], T.b + s * DIR[T.h][2], T.y
end
-- GPS hosts: computers with a modem on top, started from a floppy disk
local function real_place(a, b, y) local D, w = S.dock, DIR[S.turned or 0]; return D[1] + a * w[1] - b * w[2], D[2] + y, D[3] + a * w[2] + b * w[1] end
S.hosts = S.hosts or {}
local function boot(a, b, y)
  local c = get(a, b, y); c.on = true; S.hosts[key(a, b, y)] = nil
  local m = get(a, b, y + 1); if not (m and m.name:find("modem")) then return end
  local code = c.startup
  for _, o in ipairs({ { 0, 0, -1 }, { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 } }) do
    local d = get(a + o[1], b + o[2], y + o[3]); if d and d.name == "computercraft:disk_drive" and d.inv[1] then code = S.files["disk/startup.lua"] end
  end
  if not code or S.dead then return end
  local own = { delete = function() end, open = function(n) assert(n == "/startup.lua"); return { write = function(t) c.startup = t end, close = function() end } end }
  assert(load(code, "=host", "t", { fs = own, os = { setComputerLabel = function() end }, shell = { run = function(line)
    local x, h, z = line:match("^gps host (%-?%d+) (%-?%d+) (%-?%d+)$"); assert(x, line)
    S.hosts[key(a, b, y)] = { a, b, y, tonumber(x), tonumber(h), tonumber(z), at = clock + 1 }
  end } }))()
end
local function hears() local out = {}
  for _, h in pairs(S.hosts) do if clock >= h.at then out[#out + 1] = h end end return out end
local inbox = {}
local function pause(t) coroutine.yield(clock + (t or 0.4)) end
-- turtle
local turtle = {}
local function goTo(d) return function()
  pause()
  if T.fuel < 1 then return false, "Out of fuel" end
  local a, b, y = at(d)
  if S.limit and y > S.limit then return false, "Too high to move" end
  if not liquid(get(a, b, y)) then return false, "Movement obstructed" end
  T.a, T.b, T.y = a, b, y; T.fuel = T.fuel - 1; S.moves = (S.moves or 0) + 1
  return true
end end
turtle.forward, turtle.back, turtle.up, turtle.down = goTo("forward"), goTo("back"), goTo("up"), goTo("down")
function turtle.turnRight() pause(); T.h = (T.h + 1) % 4; return true end
function turtle.turnLeft() pause(); T.h = (T.h + 3) % 4; return true end
local function drops(v)
  local n = v.name
  local crop = n:match("^(mystical%w+:.+)_crop$")
  if crop then
    if v.state.age < v.max then S.early = (S.early or 0) + 1; give(crop .. "_seeds", 1); return end
    S.harvest[n] = (S.harvest[n] or 0) + 1
    give(crop .. "_seeds", 1); give(crop .. "_essence", 1); return
  end
  if n == "minecraft:wheat" then
    if v.state.age >= v.max then S.harvest[n] = (S.harvest[n] or 0) + 1; give("minecraft:wheat", 1); give("minecraft:wheat_seeds", 2) else give("minecraft:wheat_seeds", 1) end
    return
  end
  if n:find("farmland") or n:find("grass_block") then n = "minecraft:dirt" elseif n == "minecraft:stone" then n = "minecraft:cobblestone" elseif n:find("short_grass") then return end
  give(n, 1)
  if v.inv then for s, i in pairs(v.inv) do if type(s) == "number" then give(i.name, i.count) end end end
end
local function digger(d) return function()
  pause()
  local a, b, y = at(d)
  local v = get(a, b, y)
  if T.right == "minecraft:diamond_hoe" then
    if not v and d == "down" then y = y - 1; v = get(a, b, y) end
    if v and (v.name == "minecraft:dirt" or v.name == "minecraft:grass_block") and not get(a, b, y + 1) then set(a, b, y, { name = "minecraft:farmland" }); return true end
    return false, "Nothing to dig here"
  end
  if T.right ~= "minecraft:diamond_pickaxe" then return false, "No tool to dig with" end
  if not v or liquid(v) then return false, "Nothing to dig here" end
  if v.name == "minecraft:bedrock" then return false, "Unbreakable block detected" end if v.fixed then err("dug " .. v.name) end
  set(a, b, y, nil); drops(v)
  if v.name:find("farmland") or v.name:find("dirt") then -- what stood on it falls off
    local up = get(a, b, y + 1)
    if up and (up.planted or up.name:find("torch")) then set(a, b, y + 1, nil); drops(up) end
  end
  return true
end end
turtle.dig, turtle.digUp, turtle.digDown = digger("forward"), digger("up"), digger("down")
local function look(d) return function() local v = get(at(d)); if not v then return false, "No block to inspect" end return true, { name = v.name, state = v.state or {}, tags = v.mc or {} } end end
turtle.inspect, turtle.inspectUp, turtle.inspectDown = look("forward"), look("up"), look("down")
local function det(d) return function() return not liquid(get(at(d))) end end
turtle.detect, turtle.detectUp, turtle.detectDown = det("forward"), det("up"), det("down")
turtle.attack = function() pause(); return false end; turtle.attackUp, turtle.attackDown = turtle.attack, turtle.attack
local LEVEL = { inferium = 1, prudentium = 2, tertium = 3, imperium = 4, supremium = 5 }
local function placer(d) return function()
  pause()
  local i = T.inv[T.sel]
  if not i then return false, "No items to place" end
  local n, a, b, y = i.name, at(d)
  local v, under = get(a, b, y), get(a, b, y - 1)
  local function used(k) takeFrom(T.inv, T.sel, k or 1) end
  if n == "minecraft:water_bucket" then
    if v and v.name ~= "minecraft:water" then return false, "Cannot place item here" end
    set(a, b, y, { name = "minecraft:water", state = { level = 0 } }); T.inv[T.sel] = { name = "minecraft:bucket", count = 1 }; return true
  elseif n == "minecraft:bucket" then
    if v and v.lava then
      if v.lava < 1000 then return false end
      v.lava = v.lava - 1000; used(); give(v.fluid .. "_bucket", 1); return true
    end
    if not isSource(v) then return false end
    set(a, b, y, nil); used(); give("minecraft:water_bucket", 1); return true
  end
  local crop = n:match("^(.+)_seeds$")
  if crop then
    if v or not (under and under.name:find("farmland")) then return false end
    local magic = n:find("^mystical")
    local crux = n:find("^mysticalagradditions") and crop .. "_crux" or nil
    set(a, b, y, { name = magic and crop .. "_crop" or crop, state = { age = 0 }, planted = clock, age0 = 0, max = 7, grow = S.grow or 60, crux = crux }); used(); return true
  end
  local tier = n:match("^mysticalagriculture:(%a+)_essence$")
  if tier and LEVEL[tier] then
    if v or not (under and under.name:find("farmland")) then return false end
    if under.name == "mysticalagriculture:" .. tier .. "_farmland" then return false end
    set(a, b, y - 1, { name = "mysticalagriculture:" .. tier .. "_farmland" }); used(); return true
  end
  if n:find("mystical_fertilizer") or n:find("fertilized_essence") then
    if not (v and v.planted) or v.state.age >= v.max then return false end
    v.age0 = n:find("mystical_fertilizer") and v.max or math.min(v.max, v.state.age + 3); v.planted = clock; get(a, b, y); used(); return true
  end
  if n:find("diamond_") or n:find("essence") or n:find("ingot") or n:find("coal") or n == "minecraft:stick" then return false end
  if v and not liquid(v) then return false end
  if n:find("torch") and not (under and not liquid(under)) then return false end
  local new = { name = n }
  if n:find("^computercraft:computer") then new.state = { facing = ({ [0] = "east", "south", "west", "north" })[(T.h + (S.turned or 0) + 2) % 4] }
  elseif n:find("modem") then if not (under and under.name:find("^computercraft:computer")) then err("modem beside a computer") end
  elseif n == "computercraft:disk_drive" then new.inv, new.size = { limit = 1 }, 1 end
  if n:find("infusion_altar") then new.inv, new.size = { limit = 1 }, 2 elseif n:find("infusion_pedestal") then new.inv, new.size = { limit = 1 }, 1 end
  set(a, b, y, new); used(); return true
end end
turtle.place, turtle.placeUp, turtle.placeDown = placer("forward"), placer("up"), placer("down")
local function dropper(d) return function(k)
  pause()
  local i = T.inv[T.sel]; if not i then return false end
  local v = get(at(d)); k = math.min(k or 64, i.count)
  if v and v.inv then
    local left = add(v.inv, v.name:find("altar") and 1 or v.size, i.name, k)
    if left == k then return false, "No space for items" end
    takeFrom(T.inv, T.sel, k - left); return true
  end
  local n = i.name; takeFrom(T.inv, T.sel, k); S.ground[n] = (S.ground[n] or 0) + k; return true
end end
turtle.drop, turtle.dropUp, turtle.dropDown = dropper("forward"), dropper("up"), dropper("down")
local function sucker(d) return function(k)
  pause()
  local v = get(at(d)); if not (v and v.inv) then return false end
  for s = 1, v.size do if v.inv[s] then
    local i = v.inv[s]
    local left = add(T.inv, 16, i.name, math.min(k or 64, i.count), T.sel, 16)
    left = add(T.inv, 16, i.name, left)
    local moved = math.min(k or 64, i.count) - left
    if moved == 0 then return false end
    takeFrom(v.inv, s, moved); return true
  end end
  return false
end end
turtle.suck, turtle.suckUp, turtle.suckDown = sucker("forward"), sucker("up"), sucker("down")
function turtle.select(s) T.sel = s; return true end
function turtle.getSelectedSlot() return T.sel end
function turtle.getItemCount(s) local i = T.inv[s or T.sel]; return i and i.count or 0 end
function turtle.getItemDetail(s) local i = T.inv[s or T.sel]; return i and { name = i.name:match('^[^{]+'), count = i.count, tags = {} } or nil end
function turtle.getFuelLevel() return T.fuel end
function turtle.getFuelLimit() return 100000 end
local FUEL = { ["minecraft:coal"] = 80, ["minecraft:charcoal"] = 80, ["minecraft:coal_block"] = 800, ["minecraft:lava_bucket"] = 1000 }
function turtle.refuel(k) local i = T.inv[T.sel]; if not i or not FUEL[i.name] then return false end if k == 0 then return true end
  k = math.min(k or 64, i.count); T.fuel = T.fuel + k * FUEL[i.name]; local lava = takeFrom(T.inv, T.sel, k) == "minecraft:lava_bucket"; if lava then give("minecraft:bucket", k) end return true end
local function equipper(side) return function()
  pause()
  local i, old = T.inv[T.sel], T[side]
  if i and not (i.name:find("modem") or i.name == "minecraft:diamond_pickaxe" or i.name == "minecraft:diamond_hoe" or i.name == "minecraft:crafting_table" or i.name:find("geo_scanner") or i.name:find("chunk_controller")) then return false, "Not a valid upgrade" end
  if i then takeFrom(T.inv, T.sel, 1) end
  if old and old:find("modem") then S.open = false end
  T[side] = i and i.name; if old then give(old, 1) end
  return true
end end
turtle.equipLeft, turtle.equipRight = equipper("left"), equipper("right")
-- crafting
local function fits(spec, name) if spec.item then return spec.item == name end return S.tags[spec.tag] and S.tags[spec.tag][name] end
local function craft(n)
  pause()
  local got = {}
  for s = 1, 16 do if T.inv[s] then
    if s % 4 == 0 or s > 12 then return false, "No matching recipes" end
    got[#got + 1] = { x = (s - 1) % 4, y = math.floor((s - 1) / 4), i = T.inv[s], s = s }
  end end
  if not got[1] then return false end
  local x0, y0 = 9, 9
  for _, g in ipairs(got) do x0, y0 = math.min(x0, g.x), math.min(y0, g.y) end
  for _, r in ipairs(S.recipes) do
    local ok = #got == r.n
    if r.shapeless and ok then
      local left = { table.unpack(r.grid) }
      for _, g in ipairs(got) do local hit; for k, spec in pairs(left) do if fits(spec, g.i.name) then hit = k end end; if hit then left[hit] = nil else ok = false end end
    else for _, g in ipairs(got) do local spec = r.grid[(g.y - y0) * 3 + (g.x - x0) + 1]; if not spec or not fits(spec, g.i.name) then ok = false; break end end end
    if ok then
      for _, g in ipairs(got) do if not g.i.name:find("infusion_crystal") then n = math.min(n, g.i.count) end end
      n = math.min(n, math.floor(64 / r.count))
      for _, g in ipairs(got) do if not g.i.name:find("infusion_crystal") then
        local name = takeFrom(T.inv, g.s, n)
        if name:find("_bucket$") then give("minecraft:bucket", n) end
      end end
      give(r.result, r.count * n); S.crafted[r.result] = (S.crafted[r.result] or 0) + r.count * n
      return true
    end
  end
  return false, "No matching recipes"
end
-- refined storage bridge
local bridge, jobs = {}, {}
local function match(f) local list = {}
  if f.components then return { f.name .. f.components } end
  if not f.name then for n, c in pairs(S.net) do list[#list + 1] = n end return list end
  if f.name:sub(1, 1) == "#" then for n in pairs(S.tags[f.name:sub(2)] or {}) do list[#list + 1] = n end return list end
  if f.name:find("^allthecompressed:") and not (S.exists or {})[f.name] then return nil end
  return { f.name }
end
function bridge.getItems(f) pause(0.05); local m = match(f); if not m then return nil, "ITEM_NOT_FOUND" end
  local out = {}; for _, n in ipairs(m) do if (S.net[n] or 0) > 0 then out[#out + 1] = { name = n, count = S.net[n], displayName = n } end end return out end
function bridge.getCraftableItems(f) pause(0.05); local out = {}; for _, n in ipairs(match(f) or {}) do if S.patterns[n] then out[#out + 1] = { name = n, count = 0 } end end return out end
function bridge.isCrafting(f) for _, j in ipairs(jobs) do if j.name == f.name then return true end end return false end
function bridge.craftItem(f)
  local p = S.patterns[f.name]; if not p then return nil, "NOT_CRAFTABLE" end
  local ok = true
  for n, c in pairs(p) do if (S.net[n] or 0) < c * f.count then ok = false end end
  if ok then for n, c in pairs(p) do S.net[n] = S.net[n] - c * f.count end; jobs[#jobs + 1] = { name = f.name, count = f.count, at = clock + 4 }; S.ordered[f.name] = (S.ordered[f.name] or 0) + f.count end
  return { hasErrorOccurred = function() return not ok end }
end
local function target(side) -- inventory seen from the bridge, or by its name on the turtle
  if side:sub(1, 1) == "@" then
    local B = S.bridge
    local d = ({ ["@up"] = { 0, 0, 1 }, ["@down"] = { 0, 0, -1 }, ["@north"] = { 0, -1, 0 }, ["@south"] = { 0, 1, 0 }, ["@east"] = { 1, 0, 0 }, ["@west"] = { -1, 0, 0 } })[side]
    local a, b, y = B[1] + d[1], B[2] + d[2], B[3] + d[3]
    if T.a == a and T.b == b and T.y == y then return T.inv, 16 end
    local v = get(a, b, y); return v and v.inv, v and v.size
  end
  local v = get(at(({ front = "forward", back = "back", top = "up", bottom = "down" })[side])); return v and v.inv, v and v.size
end
function bridge.exportItem(side, f)
  if f.components then f.name = f.name .. f.components end
  pause(0.05)
  if type(side) ~= "string" then error("bad argument #1", 0) end
  local inv, size = target(side); if not inv then return 0, "INVENTORY_NOT_FOUND" end
  if f.nbtHash and S.enchanted and S.enchanted[f.name] then return 0 end
  local n = math.min(f.count or 64, S.net[f.name] or 0)
  local left = add(inv, size, f.name, n, f.toSlot, f.toSlot)
  if n > 0 then S.net[f.name] = S.net[f.name] - n + left end
  return n - left
end
function bridge.exportFluid(side, f)
  pause(0.05)
  local v = side == "top" and get(at("up"))
  if not (v and v.lava) then return nil, "INVENTORY_NOT_FOUND" end
  if v.lava > 0 and v.fluid ~= f.name then return 0 end
  local from = f.name == "minecraft:water" and "waters" or "fluid"
  local n = math.min(f.amount, S[from] or 0, 14000 - v.lava)
  S[from], v.lava, v.fluid = (S[from] or 0) - n, v.lava + n, f.name
  return n
end
function bridge.importItem(side, f)
  pause(0.05)
  local inv, size = target(side); if not inv then return 0, "INVENTORY_NOT_FOUND" end
  local moved, want = 0, f.count or math.huge
  for s = f.fromSlot or 1, f.fromSlot or size do local i = inv[s]
    if i and (not f.name or i.name:match('^[^{]+') == f.name) and moved < want then local n, c = takeFrom(inv, s, math.min(i.count, want - moved)); S.net[n] = (S.net[n] or 0) + c; moved = moved + c end
  end
  return moved
end
-- peripherals
local SIDE = { front = "forward", back = "back", top = "up", bottom = "down" }
local function on(side)
  if side == "top" and S.wall then return "monitor", { getSize = function() return S.wall[1], S.wall[2] end, getTextScale = function() return 0.5 end, setTextScale = function() end } end
  if side == "left" or side == "right" then local u = T[side]; if u then if u:find("modem") then return "modem", { side = side, isWireless = function() return true end, open = function() end, transmit = function(to, _, m)
      if m ~= "PING" or not S.dock then return end
      local q = {}; inbox[coroutine.running()] = q
      for _, h in ipairs(hears()) do q[#q + 1] = { "modem_message", side, to, to, { h[4], h[5], h[6] }, math.sqrt((h[1] - T.a) ^ 2 + (h[2] - T.b) ^ 2 + (h[3] - T.y) ^ 2) } end end } elseif u:find("chunk_controller") then return "chunky", {} elseif u:find("geo_scanner") then return "geo_scanner", S.oddscan or { scanBlocks = function(r)
      if clock < (S.rest or 0) then return nil, "scanBlocks is on cooldown" end
      S.rest, S.scans = clock + 2, (S.scans or 0) + 1
      local out, w = {}, DIR[S.turned or 0] -- the scanner knows east (x) and south (z), not where the turtle looks
      for a = -r, r do for b = -r, r do for y = -r, r do
        local v = get(T.a + a, T.b + b, T.y + y)
        if v and (r < 2 or v.name:find("ore") or v.tags) then out[#out + 1] = { name = v.name, x = a * w[1] - b * w[2], y = y, z = a * w[2] + b * w[1], tags = v.tags and { ["c:ores"] = true } or {} } end
      end end end
      return out end }
    elseif u:find("crafting_table") then return "workbench", { craft = craft } else return nil end end
    return nil end
  local a, b, y = at(SIDE[side])
  local B = S.bridge
  if B and a == B[1] and b == B[2] and y == B[3] and not S.offline then return "rs_bridge", bridge end
  local v = get(a, b, y)
  if v and v.name:find("^computercraft:computer") then local go = function() boot(a, b, y) end return "computer", { turnOn = go, reboot = go, isOn = function() return v.on == true end } end
  if v and v.name == "computercraft:disk_drive" then return "drive", { isDiskPresent = function() return v.inv[1] ~= nil end, getMountPath = function() return v.inv[1] and "disk" end } end
  if v and v.lava then return "fluid_storage", { tanks = function() return { { name = v.fluid or "minecraft:lava", amount = v.lava } } end } end
  if v and v.inv then return "inventory", { list = function() pause(0.05); local o = {}; for s = 1, v.size do if v.inv[s] then o[s] = { name = v.inv[s].name, count = v.inv[s].count } end end return o end, size = function() return v.size end } end
end
local peripheral = {}
function peripheral.hasType(side, t) local k = on(side); if not k then return nil end return k == t end
function peripheral.getNames() local o = {}; for _, s in ipairs({ "left", "right", "front", "back", "top", "bottom" }) do if on(s) then o[#o + 1] = s end end return o end
function peripheral.find(t) if t == "speaker" and S.bells then return { playNote = function(_, _, pitch) S.bells[#S.bells + 1] = { clock, pitch } end } end for _, s in ipairs(peripheral.getNames()) do local k, p = on(s); if k == t then return p end end end
function peripheral.call(side, m, ...) local _, p = on(side); if not p then return nil end if not p[m] then error("No such method " .. m, 0) end return p[m](...) end
function peripheral.getName(p) return p and p.side or "top" end -- a modem, or the wall
local redstone = {}
function redstone.setOutput(side, v)
  local alt = get(at("down"))
  if side ~= "bottom" or not v or not alt or not alt.name:find("altar") or not alt.inv[1] or alt.inv[2] then return end
  local parts = {}
  for _, o in ipairs({ { 3, 0 }, { -3, 0 }, { 0, 3 }, { 0, -3 }, { 2, 2 }, { 2, -2 }, { -2, 2 }, { -2, -2 } }) do
    local p = get(T.a + o[1], T.b + o[2], T.y - 1)
    if p and p.name:find("pedestal") and p.inv[1] then parts[p.inv[1].name] = (parts[p.inv[1].name] or 0) + 1 end
  end
  for _, r in ipairs(S.infusions) do
    if alt.inv[1].name == r.base and parts[r.essence] == 4 then for m, c in pairs(parts) do if c == 4 and m ~= r.essence and fits(r.mat, m) then
      jobs[#jobs + 1] = { altar = alt, result = r.result, at = clock + 5, T.a, T.b, T.y }
    end end end
  end
end
local function finish() -- crafts that are done
  for k = #jobs, 1, -1 do local j = jobs[k]
    if clock >= j.at then table.remove(jobs, k)
      if j.altar then j.altar.inv[1] = nil; j.altar.inv[2] = { name = j.result, count = 1 }; S.infused[j.result] = (S.infused[j.result] or 0) + 1
        for _, o in ipairs({ { 3, 0 }, { -3, 0 }, { 0, 3 }, { 0, -3 }, { 2, 2 }, { 2, -2 }, { -2, 2 }, { -2, -2 } }) do get(j[1] + o[1], j[2] + o[2], j[3] - 1).inv[1] = nil end
      else S.net[j.name] = (S.net[j.name] or 0) + j.count end
    end
  end
end
-- the rest of CC
local function ser(v, ind)
  if type(v) == "table" then local o = {}
    for k, x in pairs(v) do o[#o + 1] = "[" .. (type(k) == "string" and ("%q"):format(k) or tostring(k)) .. "]=" .. ser(x) end
    return "{" .. table.concat(o, ",") .. "}" end
  if type(v) == "string" then return ("%q"):format(v) end
  return tostring(v)
end
S.files = S.files or {}; S.files["hive.lua"] = "x"
local fs = { exists = function(n) return S.files[n] ~= nil end, delete = function(n) S.files[n] = nil end, move = function(a, b) S.files[b] = S.files[a]; S.files[a] = nil end,
  open = function(n, m) if m == "r" then if not S.files[n] then return nil end return { readAll = function() return S.files[n] end, close = function() end } end
    local buf = { m == "a" and S.files[n] or nil }; return { write = function(s) buf[#buf + 1] = s end, writeLine = function(s) buf[#buf + 1] = s .. "\n" end, close = function() S.files[n] = table.concat(buf); if n == "hive.soil" then S.soils = (S.soils or 0) + 1 end end } end }
local env; env = { turtle = turtle, pocket = S.pocket or false, peripheral = peripheral, redstone = redstone, rs = redstone, fs = fs,
  textutils = { serialize = ser, unserialize = function(s) local f = load("return " .. s, "=u", "t", {}); return f and f() end },
  sleep = function(t) pause(math.max(0.05, t or 0)) end,
  print = function(s) S.log[#S.log + 1] = ("%7.0f %s"):format(clock, tostring(s)); if S.verbose then real.print(S.log[#S.log]) end end,
  gps = { locate = function() pause(0.1)
    if S.dock then
      local l = hears(); if #l < 4 or not S.open then return end
      for _, h in ipairs(l) do local x, y, z = real_place(h[1], h[2], h[3]); if x ~= h[4] or y ~= h[5] or z ~= h[6] then err("a GPS host with a wrong position") end end
      return real_place(T.a, T.b, T.y)
    end
    if S.gps then return T.a, T.y + (S.mining or 70), T.b end end }, http = { get = function(u) S.asked = S.asked or {}; S.asked[#S.asked + 1] = u; pause(0.2); if u:find("api.github", 1, true) then if not S.api then return end local t = S.api; return { readAll = function() return t end, close = function() end } end return S.web and { readAll = function() return S.web end, close = function() end } end },
  rednet = { open = function() S.open = true end, isOpen = function() return S.open == true end, broadcast = function(m) S.last = m; S.casts = (S.casts or 0) + 1 end, send = function(to, m) S.sent = S.sent or {}; S.sent[#S.sent + 1] = { to, m } end, host = function() end,
    receive = function(_, t) if S.open and S.mail[1] then local m = table.remove(S.mail, 1); pause(0.05); return m.from or 1, m end pause(t) end },
  os = { clock = function() return clock end, epoch = function() return clock * 1000 end, getComputerID = function() return 7 end, getComputerLabel = function() return S.label end, setComputerLabel = function(l) S.label = l end,
    queueEvent = function() end, time = function() return 0 end, day = function() return 1 end, startTimer = function() return 0 end, date = function() return "12:00" end,
    pullEvent = function() local me = coroutine.running(); if inbox[me] and inbox[me][1] then return table.unpack(table.remove(inbox[me], 1), 1, 6) end S.read = S.read or {}; local k = (S.read[me] or 0) + 1; local e = S.events and S.events[k]; if e then S.read[me] = k; pause(e.wait or 0.05); return table.unpack(e, 1, 6) end pause(1); return "timer", 0 end, reboot = function() S.rebooted = true; pause(1e9) end },
  shell = { getRunningProgram = function() return "hive.lua" end, run = function() return true end },
  keys = setmetatable({}, { __index = function(_, k) return k end }), window = { create = function() local x, y = 1, 1; S.screen, S.ink, S.ground, S.paint = {}, {}, {}, {} -- the screen drawn last
    local fg, bg = 1, 32768
    local function plain(t) return (t:gsub("[\128-\255]", function(c) return ({ ["\143"] = "\"", ["\140"] = "=", ["\131"] = "'" })[c] or "#" end)) end
    local function put(t) local old = S.screen[y] or ""; old = old .. (" "):rep(x - 1 - #old); S.screen[y] = old:sub(1, x - 1) .. t .. old:sub(x + #t); x = x + #t end
    return { setCursorPos = function(a, b) x, y = a, b end, blit = function(t, fg, bg) S.ink[y], S.ground[y] = fg, bg; S.raw = S.raw or {}; S.raw[y] = t:gsub(".", function(c) return ("%02x"):format(c:byte()) end); put(plain(t)) end, write = function(t) for i = 1, #t do S.paint[y * 100 + x + i - 1] = ("%d %d %d"):format(t:byte(i), fg, bg) end put(plain(t)) end, setVisible = function() end, setTextColor = function(c) fg = c end, setBackgroundColor = function(c) bg = c end,
      clear = function() S.paint = {}; for n = 1, 60 do S.screen[n] = "" end end } end },
  term = { getSize = function() return S.wide or 39, S.wide and (S.tall or 19) or 13 end, native = function() return {} end, redirect = function() end, setCursorBlink = function() end, write = function() end, clear = function() end, setCursorPos = function() end, setTextColor = function() end, setBackgroundColor = function() end, current = function() return env.term end },
  parallel = { waitForAny = function(...)
    local co, wake = {}, {}
    for i, f in ipairs({ ... }) do co[i] = coroutine.create(f); wake[i] = clock end
    while true do
      local i = 1; for k = 2, #co do if wake[k] < wake[i] then i = k end end
      if wake[i] > clock then coroutine.yield(wake[i]) end
      local ok, t = coroutine.resume(co[i])
      if not ok then error(t, 0) end
      if coroutine.status(co[i]) == "dead" then return i end
      wake[i] = t
    end
  end },
  colors = (function() local c = {}
    for i, n in ipairs({ "white", "orange", "magenta", "lightBlue", "yellow", "lime", "pink", "gray", "lightGray", "cyan", "purple", "blue", "brown", "green", "red", "black" }) do c[n] = 2 ^ (i - 1) end
    c.toBlit = function(v) for i = 0, 15 do if v == 2 ^ i then return ("%x"):format(i) end end error("not a color: " .. tostring(v), 2) end
    return c end)(), settings = { get = function() end, set = function() end, save = function() end },
  pcall = pcall, error = error, ipairs = ipairs, pairs = pairs, next = next, type = type, tostring = tostring, tonumber = tonumber, select = select, math = math, string = string, table = table,
  load = load, setmetatable = setmetatable, getmetatable = getmetatable, unpack = table.unpack, utf8 = utf8, bit32 = bit32, assert = assert, coroutine = coroutine, rawget = rawget, rawset = rawset }
env._G = env
setmetatable(env, { __index = function(_, k) S.unknown = k end }) -- a misspelled or out of reach name
-- run until a time, or until stop() says so; returns the reason
function S.run(args, seconds, stop)
  local limit = clock + seconds
  local f, why = load(S.code, "=hive", "t", env)
  if not f then error(why, 0) end
  local co = coroutine.create(f)
  local steps = 0
  while true do
    local ok, t = coroutine.resume(co, table.unpack(args))
    if not ok then error(debug.traceback(co, tostring(t)), 0) end
    if coroutine.status(co) == "dead" then return "ended" end
    if t > clock then clock = t end
    S.clock = clock; finish(); steps = steps + 1
    if S.rebooted then S.rebooted = nil; return "reboot" end
    if clock > limit then return "time" end
    if stop and stop(S) then return "stop" end
  end
end
S.get, S.key = get, key
return S
