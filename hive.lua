-- HIVE: turtle colony for CC:Tweaked (ATM10, Minecraft 1.21.1)
--   hive base [x y z]    control room (computer + monitors + speakers + modem); with its own coordinates it is a GPS host too
--   hive farm crop [plots] farm turtle: wheat, carrot, potato, beetroot, melon, pumpkin or a full seed id; plots of 9x9
--   hive tree [trees]    tree farm turtle, default 8 trees
--   hive mine [width] [depth] [length] [all]  ore miner, default 16 wide, 20 blocks under the dock, 64 long
--                        add "shift 14" to dig 14 blocks further right, so that docks can stand side by side
--                        "all" searches every height: use it outside the Overworld
--   hive url link         main computer: fetch new versions from this link by itself ("hive url off" stops it)
--   hive gps x y z       GPS host computer (4 needed), its own F3 block coords
-- The miner only touches the 1x1 column under its dock until it is [depth] blocks down.
-- Dock for turtles: storage chest BEHIND, fuel chest ON TOP, work area in FRONT and to its RIGHT.
local args = { ... }
local job = args[1]
local BUILD = 21 -- raise with every release: only higher builds are fetched automatically
local PROTO, STATE = "hive", "hive.state"
local ORES = { "iron", "copper", "coal", "diamond", "osmium", "gold", "redstone", "lapis", "emerald", "other" } -- other = every other ore
-- Overworld heights (real Y) worth searching for each ore, 1.21. Tune here if your world differs.
local BAND = { iron = { 0, 32 }, copper = { 32, 64 }, coal = { 20, 136 }, diamond = { -64, -48 }, osmium = { -20, 12 }, gold = { -32, 0 },
  redstone = { -64, -48 }, lapis = { -16, 16 }, emerald = { 60, 320 }, other = { -64, 320 } }
-- Filters are words: a name above, or your own such as tin, alltheores:tin_ore, #c:ores/tin or tin@-20@40 (with heights)
-- More ores the ADD page recognises in ATM10. {} = height not known, so every height is searched.
local KNOWN = { tin = { 20, 110 }, zinc = { 12, 50 }, silver = { -20, 12 }, lead = { -20, 12 }, nickel = { -20, 12 },
  aluminum = { 20, 196 }, uranium = { -40, -8 }, platinum = { -30, 2 }, iridium = { -32, 0 }, ruby = { 20, 140 },
  sapphire = { 20, 200 }, peridot = { 20, 110 }, fluorite = { 20, 140 }, cinnabar = { 20, 140 }, salt = { 20, 140 },
  sulfur = { -36, -4 } }
for n in ("antimony arcane_crystal black_quartz certus_quartz quartz dark inferium prosperity lignite_coal mithril monazite tungsten uraninite xychorium ancient_debris clay obsidian glowstone"):gmatch("%S+") do KNOWN[n] = {} end
local ALIAS = { aluminium = "aluminum", lapis_lazuli = "lapis", nickle = "nickel", debris = "ancient_debris", certus = "certus_quartz" }
-- tin, tin ore, alltheores:deepslate_tin_ore, nether_tin_ore and #c:ores/tin all become tin
local function normal(text)
  text = text:lower():gsub("^#", ""):gsub("^.*[:/]", "")
  local ore, n = text:gsub("_ores?$", "")
  if n > 0 then
    text = ore
    for _, p in ipairs({ "deepslate_", "nether_", "end_", "other_", "stone_" }) do
      if #text > #p and text:sub(1, #p) == p then text = text:sub(#p + 1) end
    end
  end
  return ALIAS[text] or text
end
local function hasWord(id, name) -- whole words only: tin is not in platinum
  return ("_" .. id:gsub("^.*:", "") .. "_"):find("_" .. name .. "_", 1, true) ~= nil
end
local function label(word) return (word:match("^[^@]+")) end
local function band(word)
  local lo, hi = word:match("@(-?%d+)@(-?%d+)$")
  if lo then return { tonumber(lo), tonumber(hi) } end
  return BAND[word] or BAND.other
end
-- Height where each ore is most common (ATM10 Overworld); your own filters use the middle of their range
local BEST = { iron = 16, copper = 48, coal = 96, diamond = -58, osmium = -4, gold = -16, redstone = -58, lapis = 0, emerald = 232, other = 16 }
local JUNK = {}
for n in ("cobblestone cobbled_deepslate stone deepslate dirt grass_block gravel tuff granite diorite andesite netherrack sand sandstone calcite end_stone blackstone basalt"):gmatch("%S+") do
  JUNK["minecraft:" .. n] = true
end
local WOOD = { "saplings", "sticks", "apples", "other" } -- what lumber turtles may bring home besides logs
local function has(list, ore) return (" " .. list .. " "):find(" " .. ore .. " ", 1, true) ~= nil end

-- Our own source and a fingerprint of it, so the control room can spot and update old copies
local PROGRAM = shell.getRunningProgram()
local function source()
  local f = fs.open(PROGRAM, "r"); local text = f.readAll(); f.close()
  return text
end
local function fingerprint(text)
  local n = 7
  for i = 1, #text do n = (n * 31 + text:byte(i)) % 2147483648 end
  return n
end

local function openModem()
  for _, s in ipairs(peripheral.getNames()) do
    if peripheral.hasType(s, "modem") and peripheral.call(s, "isWireless") then rednet.open(s) end
  end
  return rednet.isOpen()
end

local function autostart(cmd)
  local f = fs.open("startup.lua", "w")
  f.write(("shell.run(%q)\n"):format("hive " .. cmd))
  f.close()
end

---------------------------------------------------------------- GPS HOST
if job == "gps" then
  local x, y, z = tonumber(args[2]), tonumber(args[3]), tonumber(args[4])
  if not (x and y and z) then error("Usage: hive gps x y z", 0) end
  autostart(("gps %d %d %d"):format(x, y, z))
  shell.run("gps", "host", x, y, z)
  return
end

if job == "url" then
  local link = args[2] or ""
  if link == "off" then fs.delete("hive.url"); print("Automatic updates are off"); return end
  local ok, why = http.checkURL(link)
  if not ok then error("That link does not work here: " .. tostring(why), 0) end
  local f = fs.open("hive.url", "w"); f.write(link); f.close()
  print("Saved. Now run: hive base")
  return
end

---------------------------------------------------------------- CONTROL ROOM
if job == "base" then
  if not openModem() then error("Attach a wireless or ender modem first", 0) end
  autostart("base")
  if args[2] then
    local x, y, z = tonumber(args[2]), tonumber(args[3]), tonumber(args[4])
    if not (x and y and z) then error("Usage: hive base x y z", 0) end
    local f = fs.open("hive.pos", "w"); f.write(textutils.serialize({ x, y, z })); f.close()
  end
  local GPS, here = 65534, nil -- the channel turtles ask for their position on
  if fs.exists("hive.pos") then
    local f = fs.open("hive.pos", "r"); here = textutils.unserialize(f.readAll()); f.close()
    for _, side in ipairs(peripheral.getNames()) do
      if here and peripheral.hasType(side, "modem") and peripheral.call(side, "isWireless") then peripheral.call(side, "open", GPS) end
    end
  end
  local crew, want, alerts, seen, buttons = {}, {}, {}, {}, {}
  local code = source()
  local version, updating, sentAt = fingerprint(code), false, {}
  if fs.exists("hive.push") then fs.delete("hive.push"); updating = true end -- we just fetched a new version: pass it on
  local batch, doneAt = {}, nil -- turtles in the running update, and when the last one finished
  local picked -- turtle whose ores are being edited, nil = all miners
  local ores = { all = "iron copper coal diamond", one = {}, custom = {}, seen = {}, wood = "saplings" } -- changed with the buttons
  if fs.exists("hive.ores") then
    local f = fs.open("hive.ores", "r"); local text = f.readAll(); f.close()
    local t = textutils.unserialize(text)
    if type(t) == "table" and t.all and t.one then ores = t; ores.custom, ores.seen = t.custom or {}, t.seen or {}; ores.wood = t.wood or "saplings" end
  end
  local function oresOf(id) return id and ores.one[id] or ores.all end
  local function filters() -- built-in ones, then your own
    local list = {}
    for _, o in ipairs(ORES) do list[#list + 1] = o end
    for _, o in ipairs(ores.custom) do list[#list + 1] = o end
    return list
  end
  local function saveOres()
    local f = fs.open("hive.ores", "w"); f.write(textutils.serialize(ores)); f.close()
  end
  local function toggle(ore)
    local list, old = {}, oresOf(picked)
    for _, o in ipairs(filters()) do if has(old, o) ~= (o == ore) then list[#list + 1] = o end end
    local new = table.concat(list, " ")
    if picked then ores.one[picked] = new else ores.all, ores.one = new, {} end
    saveOres()
  end
  local function toggleWood(kind)
    local list = {}
    for _, k in ipairs(WOOD) do if has(ores.wood, k) ~= (k == kind) then list[#list + 1] = k end end
    ores.wood = table.concat(list, " "); saveOres()
  end
  local typing, hint, sure -- text in the ADD page, result shown on the main page, name confirmed although unknown
  local function drop(name) -- forget one of your own filters everywhere
    local found = false
    for i = #ores.custom, 1, -1 do
      local word = ores.custom[i]
      if label(word) == name then
        found = true; table.remove(ores.custom, i)
        local function without(list) return ((" " .. list .. " "):gsub(" " .. word:gsub("%p", "%%%0") .. " ", " "):gsub("^ +", ""):gsub(" +$", "")) end
        ores.all = without(ores.all)
        for id, list in pairs(ores.one) do ores.one[id] = without(list) end
      end
    end
    saveOres()
    return found
  end
  local RARE = { allthemodium = true, vibranium = true, unobtainium = true }
  -- A computer cannot ask Minecraft for its block list, so names are checked against the known ATM10
  -- ores plus every ore the miners have really seen in this world.
  local function check(text) -- returns "ok", "unknown" or "bad", a message, and name, low, high
    local name, lo, hi = text:match("^%s*(.-)%s+(-?%d+)%s+(-?%d+)%s*$")
    name = normal((name or text):gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", "_"))
    if #name < 3 or not name:match("^[%w_%.%-]+$") then return "bad", "Type an ore name, like tin" end
    if RARE[name] then return "bad", "Turtles cannot mine it. ALERTS shows where it is" end
    if JUNK["minecraft:" .. name] then return "bad", "That is junk, it would dig forever" end
    if BAND[name] and not lo then return "ok", "Found: " .. name, name end
    if lo then lo, hi = math.min(tonumber(lo), tonumber(hi)), math.max(tonumber(lo), tonumber(hi))
    elseif KNOWN[name] then lo, hi = KNOWN[name][1], KNOWN[name][2] end
    local where = lo and ("Y %d to %d"):format(lo, hi) or "every height"
    if BAND[name] then return "bad", name .. " already has its own heights" end
    if KNOWN[name] or ores.seen[name] then return "ok", "Found: " .. name .. ", " .. where, name, lo, hi end
    return "unknown", "Not an ore I know. Enter twice to add anyway", name, lo, hi
  end
  local function submit()
    local verdict, message, name, lo, hi = check(typing)
    if verdict == "bad" then return end
    if verdict == "unknown" and sure ~= typing then sure = typing; return end
    local word = name
    if not BAND[name] then
      drop(name)
      if lo then word = ("%s@%d@%d"):format(name, lo, hi) end
      table.insert(ores.custom, word)
    end
    if not has(oresOf(picked), word) then toggle(word) end
    typing, sure, hint = nil, nil, "Added "  .. name .. (lo and (", Y %d to %d"):format(lo, hi) or "")
  end
  local function outdated()
    local n = 0
    for _, c in pairs(crew) do if c.version and c.version ~= version then n = n + 1 end end
    return n
  end

  local function chime(pitch)
    for _, s in ipairs({ peripheral.find("speaker") }) do pcall(s.playNote, "bell", 3, pitch) end
  end
  local function alert(key, text)
    if seen[key] then return end
    seen[key] = true
    table.insert(alerts, 1, text)
    alerts[7] = nil
    chime(18)
  end
  local function order(id, o) want[id] = o; rednet.send(id, { order = o }, PROTO) end
  local function sorted()
    local ids = {}
    for id in pairs(crew) do ids[#ids + 1] = id end
    table.sort(ids)
    return ids
  end

  -- 0 waiting, 1 sent, 2 coming home, 3 installing, 4 done
  local STEPS = { [0] = "waiting for signal", "sent", "coming home", "installing", "updated" }
  local function step(id)
    local c = crew[id]
    if c.version == version then return 4 end
    if c.state == "Updating" then return 3 end
    if not sentAt[id] then return 0 end
    return c.state == "Coming home" and 2 or 1
  end

  local function page(screen, title) -- a hidden page with its header, shown in one go: no flicker
    local w, h = screen.getSize()
    local t, mine = window.create(screen, 1, 1, w, h, false), {}
    local function put(x, y, text, fg, bg)
      if y > h then return end
      t.setCursorPos(x, y); t.setTextColor(fg or colors.white); t.setBackgroundColor(bg or colors.black)
      t.write(text)
    end
    local function button(x, y, text, bg, fn)
      put(x, y, text, colors.white, bg)
      table.insert(mine, { x, x + #text - 1, y, fn })
    end
    t.setBackgroundColor(colors.black); t.clear()
    put(1, 1, (" "):rep(w), nil, colors.blue)
    put(2, 1, title, colors.yellow, colors.blue)
    local clock = os.date("%H:%M:%S") -- real time with seconds: shows that the screen is alive
    put(w - #clock, 1, clock, nil, colors.blue)
    return t, mine, put, button, w, h
  end

  local function drawAdd(name, screen)
    local t, mine, put, button, w, h = page(screen, "ADD AN ORE")
    put(2, 3, "Name: ", colors.orange)
    put(8, 3, (" "):rep(w - 9), nil, colors.gray)
    put(8, 3, (typing .. "_"):sub(-(w - 9)), colors.white, colors.gray)
    local verdict, message = check(typing)
    if typing == "" then message, verdict = "Any version counts: stone, deepslate, nether...", "bad" end
    if verdict == "unknown" and sure == typing then message = "Not an ore I know. Press Enter again to add it" end
    put(2, 5, message:sub(1, w - 2), verdict == "ok" and colors.lime or verdict == "unknown" and colors.orange or colors.lightGray)
    put(2, 7, typing == "" and "Known ores (click one):" or "Matches (click one):", colors.orange)
    local list, want = {}, normal((typing:gsub("%s+-?%d+", ""):gsub("%s+$", ""):gsub("%s+", "_")))
    local all = {}
    for n in pairs(KNOWN) do all[n] = true end
    for n in pairs(BAND) do if n ~= "other" then all[n] = true end end
    for n in pairs(ores.seen) do all[n] = true end
    for n in pairs(all) do if n:find(want, 1, true) then list[#list + 1] = n end end
    table.sort(list)
    local x, y = 2, 8
    for _, n in ipairs(list) do
      if x + #n > w then x, y = 2, y + 1 end
      if y > h - 5 then break end
      button(x, y, n, colors.gray, function() typing, sure = n, nil end)
      x = x + #n + 1
    end
    if ores.custom[1] then
      put(2, h - 3, "Yours, click to remove:", colors.orange)
      x = 26
      for _, word in ipairs(ores.custom) do
        local n = label(word)
        if x + #n > w then break end
        button(x, h - 3, n, colors.red, function() drop(n) end)
        x = x + #n + 1
      end
    end
    button(2, h - 1, verdict == "bad" and "        " or " ADD IT ", verdict == "bad" and colors.black or colors.green, submit)
    button(12, h - 1, " CANCEL ", colors.red, function() typing, sure = nil, nil end)
    t.setVisible(true)
    buttons[name] = mine
  end

  local ore = { open = { computer = false, wall = false } } -- which screens show the ORES page
  local stats = { computer = false, wall = false } -- which screens show the stats page
  local function drawStats(name, screen)
    local t, mine, put, button, w, h = page(screen, "HIVE STATS")
    local here = name == "term" and "computer" or "wall"
    button(2, 2, " BACK ", colors.red, function() stats[here] = false end)
    if here == "computer" and peripheral.find("monitor") then
      button(10, 2, stats.wall and " WALL: STATS " or " WALL: TURTLES ", colors.blue, function() stats.wall = not stats.wall end)
    end
    local total, names, ids = {}, {}, sorted()
    for _, c in pairs(crew) do for n, k in pairs(c.got or {}) do
      if not total[n] then names[#names + 1] = n end
      total[n] = (total[n] or 0) + k
    end end
    table.sort(names, function(p, q) if total[p] ~= total[q] then return total[p] > total[q] end return p < q end)
    put(2, 4, "COLLECTED", colors.orange)
    if not names[1] then put(2, 5, "Nothing yet", colors.lightGray) end
    local cols = math.max(1, math.floor((w - 2) / 24))
    local rows = math.max(1, math.min(math.ceil(#names / cols), h - 8 - #ids))
    for i = 1, math.min(#names, cols * rows) do
      put(2 + ((i - 1) % cols) * 24, 5 + math.floor((i - 1) / cols), (total[names[i]] .. " " .. names[i]):sub(1, 23))
    end
    if #names > cols * rows then put(13, 4, "(top " .. cols * rows .. " of " .. #names .. ")", colors.lightGray) end
    local y = 6 + rows
    put(2, y, "BY TURTLE", colors.orange)
    for i, id in ipairs(ids) do
      local sum, best = 0, nil
      for n, k in pairs(crew[id].got or {}) do
        sum = sum + k
        if not best or k > crew[id].got[best] then best = n end
      end
      put(2, y + i, crew[id].name:sub(1, 11), colors.yellow)
      put(14, y + i, (sum .. " items" .. (best and ", mostly " .. best or "")):sub(1, w - 14))
    end
    t.setVisible(true)
    buttons[name] = mine
  end

  -- ORES page: every ore sits at the height where a miner would really look for it
  local ZONES = { { 30, "TOP" }, { 8, "UPPER" }, { -10, "MIDDLE" }, { -40, "LOWER" }, { -999, "BOTTOM" } }
  local function miners()
    local ids = {}
    for _, id in ipairs(sorted()) do if crew[id].ores then ids[#ids + 1] = id end end
    return ids
  end
  local function ceiling() -- highest Y the chosen miner may dig at (the highest of all for ALL)
    local top
    for _, id in ipairs(picked and { picked } or miners()) do
      local c = crew[id]
      if c and c.y0 and c.depth then top = math.max(top or -999, c.y0 - c.depth) end
    end
    return top or 44
  end
  local function height(o, ceil) -- nil when the ore only exists above the ceiling
    local range = band(o)
    if range[1] > ceil then return end
    return math.max(-59, range[1], math.min(ceil, range[2], BEST[o] or math.floor((range[1] + range[2]) / 2)))
  end
  local function zone(y) for i, z in ipairs(ZONES) do if y >= z[1] then return i end end end
  local function split() -- share the ores chosen for ALL, so that every miner gets neighbouring heights
    local ids, ceil, groups = miners(), ceiling(), {}
    for _, o in ipairs(filters()) do
      if o ~= "other" and has(ores.all, o) and height(o, ceil) then groups[#groups + 1] = { o, y = height(o, ceil) } end
    end
    if not ids[1] or not groups[1] then hint = "Choose ores for ALL first"; return end
    table.sort(groups, function(p, q) if p.y ~= q.y then return p.y > q.y end return p[1] < q[1] end)
    while #groups > #ids do -- join the two neighbours that are closest in height
      local at
      for i = 1, #groups - 1 do if not at or groups[i].y - groups[i + 1].y < groups[at].y - groups[at + 1].y then at = i end end
      for _, o in ipairs(groups[at + 1]) do table.insert(groups[at], o) end
      groups[at].y = groups[at + 1].y
      table.remove(groups, at + 1)
    end
    for i, id in ipairs(ids) do ores.one[id] = table.concat(groups[(i - 1) % #groups + 1], " ") end
    if has(ores.all, "other") then ores.one[ids[1]] = ores.one[ids[1]] .. " other" end
    saveOres()
  end
  local function drawOres(name, screen)
    if picked and not (crew[picked] and crew[picked].ores) then picked = nil end
    local t, mine, put, button, w, h = page(screen, "ORES: " .. (picked and crew[picked].name or "ALL MINERS"))
    local here = name == "term" and "computer" or "wall"
    button(2, 2, " BACK ", colors.red, function() ore.open[here] = false end)
    button(9, 2, " ADD ORE ", colors.blue, function() typing, hint, sure = "", nil, nil end)
    if not picked then button(19, 2, " SPLIT BETWEEN MINERS ", colors.green, split) end
    button(2, 3, " ALL ", picked and colors.gray or colors.blue, function() picked = nil end)
    local x = 8
    for _, id in ipairs(miners()) do
      local tab = " " .. crew[id].name:gsub("^Miner%-", "#"):sub(1, 9) .. " "
      if x + #tab > w then break end
      button(x, 3, tab, picked == id and colors.blue or colors.gray, function() picked = id end)
      x = x + #tab + 1
    end
    local ceil, now, used, y = ceiling(), oresOf(picked), {}, 5
    local rows, high = {}, {}
    for _, o in ipairs(filters()) do
      local at = o ~= "other" and height(o, ceil)
      if at then
        local z = zone(at)
        rows[z] = rows[z] or { low = at, high = at }
        rows[z].low, rows[z].high = math.min(rows[z].low, at), math.max(rows[z].high, at)
        table.insert(rows[z], o)
        if has(now, o) then used[z] = true end
      elseif o ~= "other" then high[#high + 1] = o end
    end
    local function list(title, words)
      put(2, y, title, colors.orange)
      x = 21
      for _, o in ipairs(words) do -- + or - so it also reads on a gray monitor
        local on = has(now, o)
        local text = (on and "+" or "-") .. label(o)
        if x + #text > w then x, y = 21, y + 1 end
        button(x, y, text, on and colors.green or colors.gray, function() toggle(o) end)
        x = x + #text + 1
      end
      y = y + 1
    end
    for i, z in ipairs(ZONES) do
      local row = rows[i]
      if row then list(("%-7s Y %s"):format(z[2], row.low == row.high and row.low or row.high .. "/" .. row.low), row) end
    end
    list("ALL     every Y", { "other" })
    if high[1] then list("TOO HIGH for you", high) end
    local zones = 0
    for _ in pairs(used) do zones = zones + 1 end
    y = math.min(y + 1, h - 1)
    if not picked and next(ores.one) then put(2, y, "Miners have their own lists. A change here resets them", colors.lightGray)
    elseif has(now, "other") then put(2, y, "Searches every height: slow for each single ore", colors.orange)
    elseif zones == 0 then put(2, y, "Nothing chosen", colors.red)
    elseif zones == 1 then put(2, y, "Good: everything is at about the same height", colors.lime)
    else put(2, y, (zones .. " heights: takes turns, so each ore comes slower"):sub(1, w - 2), colors.orange) end
    t.setVisible(true)
    buttons[name] = mine
  end

  local function draw(name, screen)
    local t, mine, put, button, w, h = page(screen, "HIVE CONTROL v" .. BUILD)
    local here = name == "term" and "computer" or "wall"
    local env = peripheral.find("environment_detector")
    if env then
      local ok, line = pcall(function()
        local sky = env.isThunder() and "Thunder" or env.isRaining() and "Rain" or "Clear"
        return sky .. " | " .. env.getMoonName() .. " | " .. env.getBiome()
          .. (env.isSlimeChunk() and " | slime chunk" or "")
      end)
      if ok then put(2, 2, line:sub(1, w - 2), colors.lightBlue) end
    end
    local top = env and 3 or 2 -- no detector, no weather line: use the row
    button(2, top, " ALL GO ", colors.green, function() for id in pairs(crew) do order(id, "go") end end)
    button(12, top, " ALL HOME ", colors.red, function() for id in pairs(crew) do order(id, "home") end end)

    local old = outdated()
    button(24, top, " STATS ", colors.blue, function() stats[name == "term" and "computer" or "wall"] = true end)
    button(32, top, " ORES ", colors.blue, function() ore.open[name == "term" and "computer" or "wall"] = true end)
    if old > 0 and not updating then
      button(39, top, " UPDATE " .. old .. " ", colors.orange, function()
        updating, sentAt, batch, doneAt = true, {}, {}, nil
        for id, c in pairs(crew) do if c.version and c.version ~= version then batch[id] = true end end
      end)
    end
    if updating then
      local n, done, sum = 0, 0, 0
      for id in pairs(batch) do
        local k = step(id)
        n, sum, done = n + 1, sum + k, done + (k == 4 and 1 or 0)
      end
      local frac = n > 0 and sum / (4 * n) or 1
      local label = (done == n and "UPDATE DONE " or "UPDATING ") .. done .. "/" .. n .. " "
      local size = math.max(5, math.min(30, w - #label - 8))
      local fill = math.floor(frac * size + 0.5)
      put(2, top + 1, label, colors.orange)
      put(2 + #label, top + 1, ("#"):rep(fill), colors.white, colors.green) -- # and - so it reads on a gray monitor
      put(2 + #label + fill, top + 1, ("-"):rep(size - fill), colors.white, colors.gray)
      put(3 + #label + size, top + 1, math.floor(frac * 100) .. "%")
    end
    local x, y, bar = 2, top + 2, 6
    put(2, y, typing and "Type the ore on the main computer" or hint or "MINERS: click ORES, or a miner's name", colors.orange)
    local lumber = false
    for _, c in pairs(crew) do if c.wood then lumber = true end end
    if lumber then
      y = y + 2; x = 15
      put(2, y, "LUMBER: logs", colors.orange)
      for _, k in ipairs(WOOD) do
        local on = has(ores.wood, k)
        button(x, y, (on and "+" or "-") .. k, on and colors.green or colors.gray, function() toggleWood(k) end)
        x = x + #k + 2
      end
    end
    y = y + 2
    y = y + 1 -- room for the column names
    local gap = h >= 19 + 2 * #sorted() and 2 or 1
    local stateW = math.max(8, w - 12 - bar - 5 - 8)
    if not next(crew) then put(2, y, "Waiting for turtles...", colors.lightGray)
    else
      put(2, y - 1, "TURTLE", colors.orange); put(14, y - 1, "STATUS", colors.orange)
      put(w - 7 - bar, y - 1, "FUEL", colors.orange); put(w - 5, y - 1, "SEND", colors.orange)
    end
    for _, id in ipairs(sorted()) do
      local c = crew[id]
      local lost = os.clock() - c.at > 15
      local status = c.state
      if not c.version then status = "OLD: reload me"
      elseif updating and batch[id] and c.state:sub(1, 1) ~= "!" then
        status = "Update: " .. STEPS[step(id)]
        if step(id) < 4 and c.refused then status = "Update refused: " .. c.refused end
        if step(id) == 3 and lost then status = "Update: not back, open it" end
      end
      local bad = c.state:sub(1, 1) == "!"
      if c.ores then button(2, y, c.name:sub(1, 11), colors.blue, function() picked = id; ore.open[here] = true end)
      else put(2, y, c.name:sub(1, 11), colors.yellow) end
      if gap == 2 and c.ores then put(14, y + 1, oresOf(id):gsub("@%S+", ""):gsub(" ", ", "):sub(1, w - 15), colors.lightGray) end
      put(14, y, ((lost and ("(no signal %ds) "):format(os.clock() - c.at) or "") .. status):sub(1, stateW),
        lost and colors.gray or bad and colors.red or colors.white)
      local frac = math.min(1, c.fuel / 2000)
      local full, fx = math.floor(frac * bar + 0.5), w - 7 - bar
      put(fx, y, (" "):rep(bar), nil, colors.gray)
      local shade = frac > 0.5 and colors.green or frac > 0.2 and colors.orange or colors.red
      local text = ("%d%%"):format(frac * 100)
      text = (" "):rep(math.floor((bar - #text) / 2)) .. text
      text = text .. (" "):rep(bar - #text)
      put(fx, y, text:sub(1, full), colors.white, shade)
      put(fx + full, y, text:sub(full + 1), colors.white, colors.gray)
      local cur = want[id] or c.order
      button(w - 5, y, cur == "go" and " HOME" or "  GO ", cur == "go" and colors.red or colors.green,
        function() order(id, cur == "go" and "home" or "go") end)
      y = y + gap
    end
    y = y + 2 - gap
    y = y + 1
    if alerts[1] then put(2, y, "ALERTS", colors.orange) end
    for i, a in ipairs(alerts) do put(2, y + i, a:sub(1, w - 2), i == 1 and colors.white or colors.lightGray) end
    t.setVisible(true)
    buttons[name] = mine
  end

  -- Older copies could take another turtle for the control room and then ignore this one. They only
  -- accept an update that carries that turtle's id. ponytail: delete once no old copies are left.
  local function sendAsCrew(to, message)
    local modem = peripheral.find("modem", function(_, m) return m.isWireless() end)
    if not modem then return end
    for id in pairs(crew) do
      if id ~= to then
        modem.transmit(to, id, { nMessageID = math.random(1, 2147483647), nRecipient = to, nSender = id,
          message = message, sProtocol = PROTO })
      end
    end
  end

  local function drawAll()
    if typing then drawAdd("term", term.current())
    elseif stats.computer then drawStats("term", term.current())
    elseif ore.open.computer then drawOres("term", term.current())
    else draw("term", term.current()) end
    for _, m in ipairs({ peripheral.find("monitor") }) do
      local pick = 0.5 -- biggest text that still fits the table, worked out without touching the screen
      local now, w, h = m.getTextScale(), m.getSize()
      for _, s in ipairs({ 2, 1.5, 1 }) do
        if w * now / s >= 51 and h * now / s >= 19 + 2 * #sorted() then pick = s; break end
      end
      if pick ~= now then m.setTextScale(pick) end
      local show = stats.wall and drawStats or ore.open.wall and drawOres or draw
      show(peripheral.getName(m), m)
    end
  end

  -- Drawing and listening run side by side: some peripherals make the program wait, which used to
  -- swallow the refresh timer and turtle messages.
  local function painter()
    while true do
      if updating then -- leave the finished bar up for 15 seconds
        local left = 0
        for id in pairs(batch) do if step(id) < 4 then left = left + 1 end end
        if left > 0 then doneAt = nil
        elseif not doneAt then doneAt = os.clock(); chime(24)
        elseif os.clock() - doneAt > 15 then updating = false end
      end
      local ok, err = pcall(drawAll) -- a monitor being broken or replaced must not stop the control room
      if not ok and err == "Terminated" then error(err, 0) end
      local timer = os.startTimer(1)
      repeat local ev, id = os.pullEvent() until ev == "hive_draw" or (ev == "timer" and id == timer)
    end
  end
  local function listener()
    while true do
      local ev, a, b, c, d, distance = os.pullEvent()
      if ev == "modem_message" and here and b == GPS and d == "PING" and distance then
        peripheral.call(a, "transmit", c, GPS, here)
      elseif ev == "rednet_message" and c == PROTO and type(b) == "table" and b.state then
        b.at = os.clock(); crew[a] = b
        if want[a] == b.order then want[a] = nil end
        if want[a] then rednet.send(a, { order = want[a] }, PROTO) end
        if b.ores and b.ores ~= oresOf(a) then rednet.send(a, { ores = oresOf(a) }, PROTO) end
        if b.wood and b.wood ~= ores.wood then rednet.send(a, { wood = ores.wood }, PROTO) end
        if b.boss and b.boss ~= os.getComputerID() then b.state = "! Linked to another PC" end
        if updating and b.version and b.version ~= version then batch[a] = true end
        if updating and b.version ~= version and b.version and os.clock() - (sentAt[a] or -60) > 10 then
          sentAt[a] = os.clock(); rednet.send(a, { code = code }, PROTO)
          if not b.boss then sendAsCrew(a, { code = code }) end
        end
        if b.state:sub(1, 1) == "!" then alert(a .. b.state, b.name .. ": " .. b.state:sub(2)) end
        for _, f in ipairs(b.finds or {}) do alert(f, f) end
        for n in pairs(b.seen or {}) do if not ores.seen[n] then ores.seen[n] = true; saveOres() end end
      elseif typing and (ev == "char" or ev == "paste") then
        typing = (typing .. a):sub(1, 40); os.queueEvent("hive_draw")
      elseif typing and ev == "key" and a == keys.backspace then
        typing = typing:sub(1, -2); os.queueEvent("hive_draw")
      elseif typing and ev == "key" and (a == keys.enter or a == keys.numPadEnter) then
        submit(); os.queueEvent("hive_draw")
      elseif ev == "monitor_touch" or ev == "mouse_click" then
        hint = nil
        for _, btn in ipairs(buttons[ev == "mouse_click" and "term" or a] or {}) do
          if b >= btn[1] and b <= btn[2] and c == btn[3] then btn[4](); os.queueEvent("hive_draw"); chime(6); break end
        end
      end
    end
  end
  local function fetcher() -- looks for a newer version every minute
    while true do
      if fs.exists("hive.url") and http then
        local f = fs.open("hive.url", "r"); local link = f.readAll(); f.close()
        local answer = http.get(link .. (link:find("?", 1, true) and "&" or "?") .. "t=" .. os.epoch("utc"))
        if answer then
          local text = answer.readAll(); answer.close()
          local build = tonumber(text:match("local BUILD = (%d+)"))
          if build and build > BUILD and load(text, "=hive", "t", {}) then
            while typing do sleep(1) end
            local out = fs.open("hive.new", "w"); out.write(text); out.close()
            local flag = fs.open("hive.push", "w"); flag.write("1"); flag.close()
            fs.delete(PROGRAM); fs.move("hive.new", PROGRAM)
            os.reboot()
          end
        end
      end
      sleep(60)
    end
  end
  chime(12)
  parallel.waitForAny(painter, listener, fetcher)
  return
end

---------------------------------------------------------------- TURTLES
if job ~= "tree" and job ~= "mine" and job ~= "farm" and job ~= "resume" then
  print("Usage:\n hive base\n hive farm crop [plots]\n hive tree [trees]\n hive mine [width] [depth] [length] [shift N] [all]\n hive gps x y z")
  return
end
if not turtle then error("This job needs a turtle", 0) end

-- Equip pickaxe + modem from the inventory (a removed environment detector lands in the inventory)
local function equipFrom(pattern, side)
  for s = 1, 16 do
    local i = turtle.getItemDetail(s)
    if i and i.name:find(pattern) then
      turtle.select(s)
      return turtle[side]()
    end
  end
end
if not peripheral.find("modem") then equipFrom("^computercraft:wireless_modem", "equipLeft") end
equipFrom("^minecraft:diamond_pickaxe$", peripheral.hasType("right", "modem") and "equipLeft" or "equipRight")
if not openModem() then print("No modem: working without the control room") end

-- Position is relative to the dock: a = forward, b = right, y = up. h: 0 forward, 1 right, 2 back, 3 left
local DIR = { [0] = { 1, 0 }, { 0, 1 }, { -1, 0 }, { 0, -1 } }
local st
local seek -- while searching for the dock with a guessed heading: where the search began, and the guess
local function save()
  if seek then -- also note the position without the guess, in case we are interrupted
    local a, b = st.a - seek.a, st.b - seek.b
    for _ = 1, (4 - seek.off) % 4 do a, b = -b, a end
    st.real, st.seek = { seek.a + a, seek.b + b, (st.h - seek.off) % 4 }, seek
  end
  local f = fs.open(STATE, "w"); f.write(textutils.serialize(st)); f.close()
end
local CROPS = { -- seed item, age when ripe, and the fruit for crops that grow it next to a stem
  wheat = { "minecraft:wheat_seeds", 7 }, carrot = { "minecraft:carrot", 7 }, potato = { "minecraft:potato", 7 },
  beetroot = { "minecraft:beetroot_seeds", 3 },
  melon = { "minecraft:melon_seeds", 7, "minecraft:melon" }, pumpkin = { "minecraft:pumpkin_seeds", 7, "minecraft:pumpkin" },
}
if job == "resume" then
  local f = fs.open(STATE, "r")
  if not f then error("Nothing to resume", 0) end
  st = textutils.unserialize(f.readAll()); f.close()
  if not st then error("Saved state is damaged: put me on the dock and start the job again", 0) end
else
  local size = tonumber(args[2]) or (job == "tree" and 8 or 16)
  local crop
  if job == "farm" then
    crop = (args[2] or ""):lower():gsub("^(%a+)s$", "%1"):gsub("oe$", "o")
    if not CROPS[crop] and not crop:find(":") then
      error("Usage: hive farm wheat 1  (or carrot, potato, beetroot, melon, pumpkin, or a full seed id)", 0)
    end
    size = math.max(1, tonumber(args[3]) or 1)
  end
  local all, shift = false, 0
  for i, word in ipairs(args) do
    if word == "all" then all = true end
    if word == "shift" then shift = tonumber(args[i + 1]) or error("Usage: shift needs a number, like shift 14", 0) end
  end
  local depth = job == "mine" and math.max(0, tonumber(args[3]) or 20) or 0
  st = { job = job, crop = crop, size = size, level = -depth, depth = depth, all = all, shift = shift, length = math.max(1, tonumber(args[4]) or 64), got = {}, a = 0, b = 0, y = 0, h = 0, next = 1, order = "home", finds = {} }
  if not os.getComputerLabel() then
    os.setComputerLabel((({ tree = "Lumber-", farm = "Farm-" })[job] or "Miner-") .. os.getComputerID())
  end
end

st.level, st.length, st.got = st.level or 0, st.length or st.size, st.got or {}
if st.job == "mine" and not st.plan then st.next = 1 end
st.shift, st.roof = st.shift or 0, st.roof or {}
st.ores = st.ores or "iron copper coal diamond"
st.keep, st.known, st.seen = st.keep or {}, st.known or {}, st.seen or {} -- what ores were seen to drop
local state, version, pending, refused = "Starting", fingerprint(source()), false, nil
st.wood = st.wood or "saplings"
local function say(s) if s ~= state then state = s; print(s) end end
local function fuel() local f = turtle.getFuelLevel(); return f == "unlimited" and math.huge or f end

local function intend(op) st.op, st.fuel = op, fuel(); save() end -- noted before every step, see settle()
local function turn(right)
  intend(right and "right" or "left")
  if right then turtle.turnRight() else turtle.turnLeft() end
  st.h, st.op = (st.h + (right and 1 or 3)) % 4, nil; save()
end
local function face(h)
  if (st.h + 3) % 4 == h then turn(false) end
  while st.h ~= h do turn(true) end
end

local SFX = { forward = "", up = "Up", down = "Down" }
local SIDE = { forward = "front", up = "top", down = "bottom" }
local function cell(d) -- position of the block in that direction
  if d == "up" then return st.a, st.b, st.y + 1 elseif d == "down" then return st.a, st.b, st.y - 1 end
  return st.a + DIR[st.h][1], st.b + DIR[st.h][2], st.y
end

-- Allthemodium-tier ores are never dug: a diamond pickaxe could destroy them. They get reported instead.
local function isRare(b) return b.name:find("^allthemodium:.*ore") ~= nil end
local function note(b, d)
  local a, r, y = cell(d)
  local at
  if st.home then
    local f, s = DIR[st.home.h], DIR[(st.home.h + 1) % 4]
    at = ("x %d y %d z %d"):format(st.home.x + a * f[1] + r * s[1], st.home.y + y, st.home.z + a * f[2] + r * s[2])
  else
    at = ("%d fwd, %d right, %d down from %s"):format(a, r, -y, os.getComputerLabel())
  end
  local text = b.name:gsub("^.*:", ""):gsub("_", " ") .. " at " .. at
  for _, f in ipairs(st.finds) do if f == text then return end end
  table.insert(st.finds, 1, text); st.finds[9] = nil; save()
end
local function protected(b, d)
  return b.name:find("^computercraft:") or b.name:find("spawner") or peripheral.hasType(SIDE[d], "inventory")
end

local function builtin(word) return BAND[word] ~= nil end
local function matches(b, word) -- one of your own filters against a block or item
  return hasWord(b.name, normal(label(word))) -- any version: stone, deepslate, nether, end
end
local function custom(b)
  for word in st.ores:gmatch("%S+") do if not builtin(word) and matches(b, word) then return word end end
end
local function isOre(b) return b.tags and b.tags["c:ores"] or b.name:find("_ore$") end
local function names()
  local set = {}
  for s = 1, 16 do local i = turtle.getItemDetail(s); if i then set[i.name] = true end end
  return set
end
local held = "pickaxe" -- the farm turtle swaps its pickaxe for a hoe when it has to till
local function tool(kind)
  if held == kind then return true end
  for s = 1, 16 do
    local i = turtle.getItemDetail(s)
    if i and i.name == "minecraft:diamond_" .. kind then
      turtle.select(s)
      if turtle[peripheral.hasType("right", "modem") and "equipLeft" or "equipRight"]() then held = kind; return true end
    end
  end
  return false
end
local function dig(d, b) -- learns what each ore drops, so odd drops (essence, shards) are never thrown out
  tool("pickaxe")
  local before = st.job == "mine" and b.name and not st.known[b.name] and (isOre(b) or custom(b)) and names()
  if not turtle["dig" .. SFX[d]]() then return false end
  if before then
    for n in pairs(names()) do if not before[n] then st.keep[n] = true; st.known[b.name] = true end end
  end
  return true
end

local function move(d, tries) -- digs its way; returns false and a reason when it cannot
  local why = "a mob"
  for _ = 1, tries or 40 do
    if fuel() == 0 then error("FUEL", 0) end
    intend(d)
    if turtle[d]() then st.a, st.b, st.y = cell(d); st.op = nil; save(); return true end
    st.op = nil
    if turtle["detect" .. SFX[d]]() then
      local _, b = turtle["inspect" .. SFX[d]]()
      why = b.name or "?"
      if b.name and isRare(b) then note(b, d); return false, why end
      if b.name and protected(b, d) then sleep(1) -- maybe another turtle passing by
      elseif not dig(d, b) then return false, why end
    else
      turtle["attack" .. SFX[d]](); sleep(0.3)
    end
  end
  return false, why
end
local function must(d)
  local ok, why = move(d)
  if not ok then error("Blocked by " .. why:gsub("^.*:", ""):gsub("_", " "), 0) end
end
local function back()
  intend("back")
  if turtle.back() then
    st.a, st.b, st.op = st.a - DIR[st.h][1], st.b - DIR[st.h][2], nil; save()
  else
    st.op = nil
    turn(true); turn(true); must("forward"); turn(true); turn(true)
  end
end
local function travel() -- one step sideways; underground, pass below whatever cannot be dug (turtles, chests, rare ore)
  if st.job ~= "mine" or st.y >= 0 then return must("forward") end
  for _ = 1, 10 do
    if move("forward", math.random(3, 8)) then return end -- random, so two turtles do not dodge in step
    must("down")
  end
  must("forward")
end
local function climb(d) -- one step up or down; deep in the mine, step aside when the way cannot be dug
  if st.job ~= "mine" or st.y >= -(st.depth or -st.level) or (st.a == 0 and st.b == 0) then return must(d) end
  local ok, why = move(d, math.random(3, 8))
  if ok then return end
  for _ = 1, 4 do
    if move("forward", 2) then return end
    turn(true)
  end
  error("Blocked by " .. why:gsub("^.*:", ""):gsub("_", " "), 0)
end
local function goY(y) while st.y < y do climb("up") end while st.y > y do climb("down") end end
local function goA(a) if st.a ~= a then face(a > st.a and 0 or 2) end while st.a ~= a do travel() end end
local function goB(b) if st.b ~= b then face(b > st.b and 1 or 3) end while st.b ~= b do travel() end end
local each, toss
local function goHome() -- sideways travel only happens at st.level, never up near the base
  if st.job == "mine" and st.y < 0 then toss() end
  if st.job == "farm" and (st.a > 1 or st.b ~= 0) then -- fly over the crops; the way down is the block before the field
    goY(1); goA(1); goB(0)
  elseif st.job ~= "farm" and (st.a ~= 0 or st.b ~= 0) then
    goY(st.level)
    if st.a ~= 0 then goB(st.shift); goA(0) end
    goB(0)
  end
  if st.job == "farm" then goY(0); goA(0) end
  goY(0); face(0)
end

function each(fn) -- fn(name) for every used slot, with that slot selected
  for s = 1, 16 do
    local i = turtle.getItemDetail(s)
    if i then turtle.select(s); fn(i.name, s) end
  end
  turtle.select(1)
end
local function worthy(slot) -- ores, gems, your own filters and tools; everything else is rubbish
  local i = turtle.getItemDetail(slot, true)
  if st.keep[i.name] or i.name:find("^computercraft:") or i.name:find("^advancedperipherals:") or i.name:find("pickaxe") then return true end
  if JUNK[i.name] then return false end
  if isOre(i) or i.name:find("raw_") or i.name:find("coal") or custom(i) then return true end
  for t in pairs(i.tags or {}) do
    if t:find("^c:ores") or t:find("^c:raw_materials") or t:find("^c:gems") or t:find("^c:dusts") then return true end
  end
end
function toss() -- throw rubbish out on the spot, keeping one stack of blocks to close holes with
  local spare = false
  each(function(n, s)
    if worthy(s) then return end
    if JUNK[n] and not spare then spare = true else turtle.drop() end
  end)
end
local function isCoal(n) return n == "minecraft:coal" or n == "minecraft:charcoal" or n == "minecraft:coal_block" end
local BRANCHY = { acacia_sapling = true, cherry_sapling = true, dark_oak_sapling = true, pale_oak_sapling = true, mangrove_propagule = true }
local function goodSapling(n) -- grows from one sapling into a trunk the turtle can cut
  return n:find("sapling") ~= nil and not BRANCHY[(n:gsub("^.*:", ""))]
end
local function roofBlock(n) -- trees grow through dirt, and sand and gravel fall
  return JUNK[n] and not (n:find("dirt") or n:find("grass") or n:find("gravel") or n:find("sand$"))
end
local function tossWood() -- beside the lane, on the side without trees, so it is never picked up again
  local spareSaplings, blocks = false, false
  face(3)
  each(function(n)
    local kind = n:find("sapling") and "saplings" or n == "minecraft:stick" and "sticks" or n == "minecraft:apple" and "apples" or "other"
    if n:find("_log$") or isCoal(n) or n:find("pickaxe") or n:find("^computercraft:") or n:find("^advancedperipherals:") then return end
    if roofBlock(n) and not blocks then blocks = true; return end -- for the roofs above oak saplings
    if has(st.wood, kind) then return end
    if kind == "saplings" and not spareSaplings then spareSaplings = true; return end -- always keep a stack to replant
    turtle.drop()
  end)
end
local function hasRoom() for s = 1, 16 do if turtle.getItemCount(s) == 0 then return true end end end
local function burn(goal, logs)
  each(function(n)
    if isCoal(n) or (logs and n:find("_log$")) then
      while fuel() < goal and turtle.refuel(1) do end
    end
  end)
end

local function check(reserve)
  if st.order == "home" then error("RECALL", 0) end
  if pending then error("UPDATE", 0) end
  local need = math.abs(st.a) + math.abs(st.b) + math.abs(st.y) + (reserve or 100)
  if fuel() < need then
    burn(need + 500)
    if fuel() < need then error("FUEL", 0) end
  end
  if not hasRoom() then
    if st.job == "mine" then toss() else tossWood() end
    if not hasRoom() then error("FULL", 0) end
  end
end

local function seedItem() return CROPS[st.crop] and CROPS[st.crop][1] or st.crop end
local function service() -- at the dock: unload and refuel
  local far = st.job == "mine" and st.length + st.size + math.abs(st.shift) + 130 or 0
  local MIN = 1000 + 2 * far -- enough for a round trip to the far end plus one deep shaft
  local GOAL = MIN + 1000
  local function hasTop() return peripheral.hasType("top", "inventory") end
  if st.out and st.job == "mine" and hasTop() then -- mined coal goes on top, so count it here
    each(function(n)
      if isCoal(n) then local k = n:gsub("^.*:", ""):gsub("_", " "); st.got[k] = (st.got[k] or 0) + turtle.getItemCount() end
    end)
    st.out = false; save()
  end
  burn(GOAL)
  if fuel() < MIN and hasTop() then turtle.suckUp(); burn(GOAL) end
  if st.job == "tree" then burn(MIN, true) end -- no coal left: live off our own logs
  if hasTop() then each(function(n) if isCoal(n) then turtle.dropUp() end end) end
  face(2)
  while not peripheral.hasType("front", "inventory") do
    if pending then return end -- an update never waits for a chest or fuel
    say("! No storage chest behind the dock"); sleep(5)
  end
  local kept, keptLogs, keptBlocks
  local seedStacks = 0
  local function supply(n) -- what a farm turtle needs to keep on board
    if n == seedItem() then
      seedStacks = seedStacks + 1
      return seedStacks <= (st.full and 1 or st.size + 1)
    end
    return n:find("^minecraft:diamond_") or n == "minecraft:torch" or n == "minecraft:water_bucket" or n == "minecraft:dirt"
  end
  st.out = false
  each(function(n)
    if not kept and (st.job == "tree" and goodSapling(n) or st.job == "mine" and JUNK[n]) then kept = true; return end
    if st.job == "farm" and supply(n) then return end
    if st.job == "tree" and not keptBlocks and roofBlock(n) then keptBlocks = true; return end
    if st.job == "tree" and not keptLogs and fuel() < 1500 and n:find("_log$") then keptLogs = true; return end -- spare fuel, only when it runs low
    local had = turtle.getItemCount()
    while turtle.getItemCount() > 0 and not pending and not turtle.drop() do say("! Storage chest is full"); sleep(5) end
    if n:find("_log$") or st.job == "farm" or (st.job == "mine" and not JUNK[n] and not n:find("^computercraft:") and not n:find("^advancedperipherals:")) then
      local short = n:gsub("^.*:", ""):gsub("_", " ")
      st.got[short] = (st.got[short] or 0) + had - turtle.getItemCount(); save()
    end
  end)
  face(0)
  while fuel() < MIN and not pending do
    if hasTop() then turtle.suckUp() end
    burn(GOAL, st.job == "tree")
    if fuel() < MIN then say("! Needs fuel: put coal in my inventory or the top chest"); sleep(5) end
  end
  if hasTop() then each(function(n) if isCoal(n) then turtle.dropUp() end end) end
end

-- Follow connected blocks. rule(block, a, b, y) returns "enter", "dig" or nil
local path, dug = {}, 0 -- cells of the vein we are inside, so that a trip home can be finished later
local function veinCheck()
  local ok, why = pcall(check)
  if not ok then st.vein = path; save(); error(why, 0) end
end
local function follow(rule, depth, mode)
  if depth == 0 then dug = 0 end
  local function try(d)
    local ok, blk = turtle["inspect" .. SFX[d]]()
    if not ok then return end
    if isRare(blk) then return note(blk, d) end
    if st.job == "mine" and isOre(blk) then st.seen[normal(blk.name)] = true end
    local r = rule(blk, cell(d))
    if r == "dig" then turtle["dig" .. SFX[d]]()
    elseif r == "enter" and depth < 100 and dug < 400 and move(d) then -- limits only matter for lakes of clay and the like
      dug = dug + 1
      path[#path + 1] = { st.a, st.b, st.y }
      if st.job == "mine" then veinCheck() end
      follow(rule, depth + 1)
      path[#path] = nil
      if d == "up" then must("down") elseif d == "down" then must("up") else back() end
    end
  end
  if mode ~= "sides" then try("up"); try("down") end
  if mode == "ends" then return end
  for _ = 1, 4 do try("forward"); turn(true) end
end

local JOBS = {}

function JOBS.mine() -- 1x1 tunnels, like a player: out along one, back along the next, best height first
  local ceil = -(st.depth or -st.level) -- nothing is dug above this
  local function ore(b, _, _, y)
    if y > ceil then return end
    return (custom(b) or isOre(b)) and "enter" or nil -- the choices set the heights; any ore on the way is taken
  end
  if not st.y0 and not st.all then -- no GPS: measure the height from bedrock, straight down our own hole
    say("Measuring height")
    local ok, why
    repeat check(); ok, why = move("down") until not ok
    if why ~= "minecraft:bedrock" then goHome(); error("Blocked by " .. tostring(why):gsub("^.*:", ""):gsub("_", " ") .. " under the dock", 0) end
    st.y0 = -61 - st.y; save() -- bedrock is uneven, its top lies between Y -64 and -60: right to about 2 blocks
    print("My dock is at about Y " .. st.y0)
  end
  -- Layers four blocks apart around the best height of every chosen ore, taking turns between the ores
  local layers = {}
  local function layer(y, low, high) -- y is relative to the dock
    if y > high or y < low then return end
    for _, l in ipairs(layers) do if math.abs(l - y) < 3 then return end end
    layers[#layers + 1] = y
  end
  if st.all then
    local low = st.y0 and -59 - st.y0 or -400
    for y = ceil, low, -4 do layer(y, low, ceil) end
  else
    for k = 0, 40 do for o in st.ores:gmatch("%S+") do
      local range = band(o)
      local low, high = math.max(range[1], -59) - st.y0, math.min(range[2] - st.y0, ceil)
      local best = math.max(low, math.min(high, (BEST[o] or math.floor((range[1] + range[2]) / 2)) - st.y0))
      if low <= high then layer(best + 4 * k, low, high); layer(best - 4 * k, low, high) end
    end end
  end
  if not layers[1] then goHome(); error("None of the chosen ores are below me", 0) end
  if st.plan ~= st.ores then st.plan, st.next = st.ores, 1 end -- other ores, other layers
  local pairsPerLayer = math.max(1, math.ceil(st.size / 8))
  local total = #layers * pairsPerLayer
  st.out = true
  if st.next <= total then st.level = layers[math.floor((st.next - 1) / pairsPerLayer) + 1] end -- only changed in the dock column
  save()
  if st.vein and st.vein[1] then -- a vein was left half done: finish it first, from its far end back
    say("Finishing vein")
    path, st.vein = st.vein, nil
    local c = path[#path]
    goY(st.level); goB(st.shift); goA(c[1]); goB(c[2])
    while path[1] do
      c = path[#path]
      goY(c[3]); goA(c[1]); goB(c[2])
      if st.y ~= c[3] then goY(c[3]) end
      veinCheck(); follow(ore, 0)
      path[#path] = nil
    end
    save()
    goY(st.level)
  end
  path = {}
  local function drive(a) -- one tunnel; up, ahead and down are seen without turning
    while st.a ~= a do
      face(a > st.a and 0 or 2)
      check()
      local ok, ahead = turtle.inspect()
      local hit = ok and ore(ahead, 0, 0, st.y) ~= nil
      travel()
      if st.y < st.level then move("up", 2) end -- back up after passing below something
      follow(ore, 0, not hit and "ends" or nil)
    end
  end
  while st.next <= total do
    local k = st.next - 1
    local n = math.floor(k / pairsPerLayer) + 1
    local level = layers[n]
    if level ~= st.level then -- next layer: change height in the dock column
      goB(st.shift); goA(0); goB(0)
      st.level = level; save()
    end
    local ok, why = pcall(goY, level)
    if not ok then
      if tostring(why):find("bedrock") then break end
      error(why, 0)
    end
    say(("Tunnel %d/%d"):format(st.next, total))
    local gap = st.size / (2 * pairsPerLayer)
    local first = 2 * (k % pairsPerLayer) + (n % 2 == 0 and 0.5 or 0) -- every other layer is staggered
    if st.a == 0 then goB(st.shift) end
    goA(1); goB(st.shift + math.floor(first * gap)); drive(st.length)
    goB(st.shift + math.min(st.size - 1, math.floor((first + 1) * gap))); drive(1)
    st.next = st.next + 1; save()
  end
  goHome(); service()
  st.order = "home"; save()
  return "Done: move dock"
end

function JOBS.tree() -- lane straight ahead, one tree every 5 blocks on the right side of it
  -- Leaves fall by themselves here once the logs are gone, so: cut the trunk, then pick up what fell.
  local first, last, cut
  local planted, noBlocks = 0, false
  local function grab() for _ = 1, 12 do if not turtle.suck() then break end end end -- everything lying in front, not just one item
  local function lane(a) while st.a ~= a do face(a > st.a and 0 or 2); grab(); must("forward") end end
  local function tag(b, t) return b.tags and b.tags["minecraft:" .. t] end
  -- Oak: a block 8 above the sapling still lets every normal oak grow, but clips a big one to a plain
  -- trunk. Other saplings get no roof, since it would only slow them down.
  local ROOF = 8
  local function roof(i, sapling) -- from the lane, facing the spot; ends in the same place
    local want = sapling:gsub("^.*:", "") == "oak_sapling"
    if (st.roof[i] or false) == want then return true end
    local slot
    each(function(n, s) if roofBlock(n) then slot = slot or s end end)
    if want and not slot then return false end
    goY(ROOF); face(1)
    local ok, b = turtle.inspect()
    if want and not ok then turtle.select(slot); turtle.place(); turtle.select(1)
    elseif not want and ok and JUNK[b.name] then turtle.dig() end
    st.roof[i] = want
    goY(0); face(1)
    return true
  end
  local function near(ta, tb, reach) -- for trees with branches: go through leaves too, but stay off the next tree
    return function(b, a, r, y)
      if y < 1 or math.abs(a - ta) > math.min(reach, 2) or math.abs(r - tb) > reach then return end
      return (tag(b, "logs") or tag(b, "leaves")) and "enter" or nil
    end
  end
  local function fell(ta, tb) -- from the lane, facing the trunk; ends in the same place
    must("forward")
    while true do
      local ok, b = turtle.inspectUp()
      if not (ok and tag(b, "logs")) then break end
      must("up")
    end
    for reach = 1, 3 do -- leaves still hanging mean that a branch is left: look a little further each time
      sleep(1)
      local ok, b = turtle.inspectUp()
      if not (ok and tag(b, "leaves")) then break end
      st.roof[(ta + 2) / 5] = nil -- a big tree got through: look at its roof again
      follow(near(ta, tb, reach), 0)
    end
    goY(0)
    for _ = 1, 4 do grab(); turn(true) end
    back()
  end
  for i = 1, st.size do
    local ta = 5 * i - 2
    say(("Tree %d/%d"):format(i, st.size))
    check(500)
    lane(ta); face(1)
    local ok, blk = turtle.inspect()
    if ok and tag(blk, "logs") then
      fell(ta, 1)
      cut, first, last = true, first or ta, ta
    end
    grab(); turtle.suckDown()
    ok, blk = turtle.inspect()
    local kind, slot = ok and blk.name:find("sapling") and blk.name or nil, nil
    if not ok then
      each(function(n, s) if not slot and goodSapling(n) then kind, slot = n, s end end)
    end
    if kind and not roof(i, kind) then noBlocks = true end
    if slot then turtle.select(slot); turtle.place(); turtle.select(1) end
    if turtle.detect() then planted = planted + 1 end
  end
  if noBlocks then say("! Oak needs a roof: put 8 cobblestone in me"); sleep(3) end
  if cut then -- walk the rows around the trees and pick up; never breaks anything but plants
    say("Picking up")
    lane(last + 2)
    local from = math.max(2, first - 2) -- block 1 is where rubbish gets thrown
    local long, blocked = last + 2 - from, nil
    local function loop(path) -- path = { heading, steps, ... }; comes back the same way when it is blocked
      local trail = {}
      for i = 1, #path, 2 do
        for _ = 1, path[i + 1] do
          face(path[i]); grab()
          local ok, b = turtle.inspect()
          if ok and (tag(b, "replaceable") or tag(b, "flowers") or tag(b, "leaves")) then turtle.dig() end
          intend("forward")
          if not turtle.forward() then
            st.op = nil
            blocked = ok and b.name:gsub("^.*:", ""):gsub("_", " ") or "a mob"
            for k = #trail, 1, -1 do face((trail[k] + 2) % 4); must("forward") end
            return false
          end
          st.a, st.b, st.y = cell("forward"); st.op = nil; trail[#trail + 1] = path[i]; save()
        end
      end
      return true
    end
    -- two rows behind the trees; if that is blocked, at least the nearer one
    if not loop({ 1, 3, 2, long, 3, 1, 0, long, 3, 2 }) then loop({ 1, 2, 2, long, 0, long, 3, 2 }) end
    if blocked then say("! Pickup blocked by " .. blocked); sleep(3) end
    loop({ 3, 1, 2, long, 1, 1 }) -- the row on the open side, on the way home
  end
  lane(1)
  tossWood()
  goHome(); service()
  say(planted == 0 and "! Out of saplings (oak, birch, spruce, jungle)" or ("Growing %d/%d"):format(planted, st.size))
  for _ = 1, 180 do if st.order == "home" or pending then break end sleep(1) end
end

function JOBS.farm() -- 9x9 plots in a row; every round checks every block, so it builds, repairs and harvests alike
  local info = CROPS[st.crop] or { st.crop, 7 }
  local seed, ripe, fruit = info[1], info[2], info[3]
  local missing, planted, total = {}, 0, 0
  local function find(name) for s = 1, 16 do local i = turtle.getItemDetail(s); if i and i.name == name then turtle.select(s); return true end end end
  local function use(name, label) -- put an item down below us
    if not find(name) then missing[label] = true; return false end
    return turtle.placeDown()
  end
  local function clear() -- remove whatever is right below us
    local ok, b = turtle.inspectDown()
    if ok and b.name ~= "minecraft:water" and not protected(b, "down") then tool("pickaxe"); turtle.digDown() end
  end
  local function soil() -- standing on the block that has to be earth
    local ok, b = turtle.inspectDown()
    if ok and b.name ~= "minecraft:water" and (b.name:find("dirt") or b.name:find("grass_block") or b.name:find("farmland")) then return end
    if ok and b.name ~= "minecraft:water" then clear() end
    use("minecraft:dirt", "dirt")
  end
  local function plant()
    total = total + 1
    if not find(seed) then missing["seeds"] = true; return end
    if turtle.placeDown() then planted = planted + 1; return end
    for try = 1, 2 do
      if tool("hoe") then turtle.digDown() else missing["diamond hoe"] = true; return end -- tills the earth two below
      if find(seed) and turtle.placeDown() then planted = planted + 1; return end
      if try == 1 then must("down"); soil(); must("up") end
    end
  end
  local function water(p) -- one source in the middle keeps the whole plot wet
    goY(1); goA(9 * p + 6); goB(4) -- the field starts at a = 2
    clear(); must("down")
    local ok, b = turtle.inspectDown()
    if not (ok and b.name == "minecraft:water") then
      if not find("minecraft:water_bucket") then missing["water bucket"] = true
      else
        clear(); must("down") -- the hole needs a floor
        if not turtle.detectDown() then use("minecraft:dirt", "dirt") end
        must("up")
        use("minecraft:water_bucket", "water bucket")
        ok, b = turtle.inspectDown()
      end
    end
    st.wet[p] = ok and b.name == "minecraft:water" or nil
    must("up"); save()
  end
  local function tend(x, y) -- x, y from 0 to 8 inside the plot
    if x == 4 and y == 4 then return clear() end
    local ok, b = turtle.inspectDown()
    if (x == 2 or x == 6) and (y == 2 or y == 6) then -- four torches light every block enough to grow at night
      if ok and b.name:find("torch") then return end
      clear()
      if find("minecraft:torch") and not turtle.placeDown() then must("down"); soil(); must("up"); use("minecraft:torch", "torches") end
      if not find("minecraft:torch") then ok, b = turtle.inspectDown(); if not ok then missing["torches"] = true end end
      return
    end
    if fruit and y % 3 ~= 1 then -- free row next to the stems, where the fruit appears
      if ok then clear() end
      return
    end
    if ok then
      if b.name:find("stem") or (b.state and b.state.age and (fruit or b.state.age < ripe)) then
        total, planted = total + 1, planted + 1
        return
      end
      clear()
    end
    plant()
  end

  st.wet = st.wet or {}
  goA(1); goY(1) -- the coal chest is above the dock, so step out first
  for p = 0, st.size - 1 do if not st.wet[p] then check(200); water(p) end end
  local up = st.b < 4
  for a = 1, 9 * st.size do
    say(("%s %d%%"):format("Farming", math.floor(100 * a / (9 * st.size))))
    goA(a + 1)
    if a == 1 then goB(0); up = true end
    for step = 0, 8 do
      local b = up and step or 8 - step
      goB(b); check(150); tend((a - 1) % 9, b)
    end
    up = not up
  end
  tool("pickaxe")
  st.full = planted == total
  goHome(); service()
  local need = {}
  for n in pairs(missing) do need[#need + 1] = n end
  table.sort(need)
  if need[1] then say("! Farm needs " .. table.concat(need, ", ")); sleep(4) end
  say(("%s %d/%d"):format(label(st.crop):gsub("^.*:", ""):gsub("_seeds$", ""), planted, total))
  for _ = 1, need[1] and 120 or 480 do if st.order == "home" or pending then break end sleep(1) end
end

---- finding our place again
local function locate() local x, y, z = gps.locate(2); if x then return { x = x, y = y, z = z } end end
local function gpsHeading(p) -- steps forward once to learn the heading; returns it and the new position
  for _ = 1, 4 do
    if move("forward") then
      local q = locate()
      if not q then return end
      for h = 0, 3 do if q.x - p.x == DIR[h][1] and q.z - p.z == DIR[h][2] then return h, q end end
      return
    end
    turn(true)
  end
end
local function atDock()
  for _ = 1, 4 do
    if peripheral.hasType("back", "inventory") then st.a, st.b, st.y, st.h = 0, 0, 0, 0; save(); return true end
    turtle.turnRight()
  end
end
local function findHome() -- on the dock: learn the real coordinates as soon as there is a GPS
  if st.home then return end
  local p = locate()
  if not p then return end
  goY(st.level) -- the heading takes a step sideways, so miners do that underground
  local under = locate()
  local h = under and gpsHeading(under)
  if h then st.home = { x = p.x, y = p.y, z = p.z, h = (h - st.h) % 4 }; st.y0 = p.y; save() end
  goHome()
end
-- No GPS: the saved position is right to about one block, but the last turn may be missing from it. So walk
-- home by dead reckoning for each possible heading, and look for the open hole that leads up to the dock.
-- Never digs upwards above the travel level.
local function searchHome()
  if st.job ~= "mine" then return false end
  say("Finding my way")
  st.level = math.min(-(st.depth or -st.level), math.max(st.y, st.level))
  if st.real then -- st.real was noted before the last step
    st.a, st.b, st.h = st.real[1], st.real[2], st.real[3]
  end
  goY(st.level)
  if st.real and st.start then goA(st.start[1]); goB(st.start[2]); goY(st.level); face(st.start[3]) end
  st.real = nil
  local a0, b0, h0 = st.a, st.b, st.h
  st.start = { a0, b0, h0 }; save()
  local function rise() -- up through open air only; true when this is our dock
    while st.y < 3 do
      intend("up")
      if not turtle.up() then st.op = nil; break end
      st.y, st.op = st.y + 1, nil; save()
      if peripheral.hasType("top", "inventory") and atDock() then seek, st.real = nil, nil; save(); return true end
    end
    goY(st.level)
  end
  for _, off in ipairs({ 0, 1, 3, 2 }) do
    seek = { a = a0, b = b0, off = off }
    st.h = (h0 + off) % 4
    if st.a ~= 0 then goB(st.shift); goA(0) end
    goB(0)
    for ring = 0, 2 do for a = -ring, ring do for b = -ring, ring do
      if math.max(math.abs(a), math.abs(b)) == ring then
        goA(a); goB(b)
        if st.y ~= st.level then goY(st.level) end
        if not turtle.detectUp() and rise() then return true end
      end
    end end end
    goB(0); goA(0) -- wrong heading: same way back, then try the next one
    if a0 ~= 0 then goB(st.shift); goA(a0) end
    goB(b0); goY(st.level); face((h0 + off) % 4)
  end
  seek, st.real = nil, nil
  st.a, st.b, st.h = a0, b0, h0; save()
  return false
end
local function settle() -- the step we were taking when everything stopped: a move shows in the fuel, a turn nearly always happened
  local op = st.op
  st.op = nil
  if st.real then seek = st.seek end
  if op == "right" or op == "left" then st.h = (st.h + (op == "right" and 1 or 3)) % 4
  elseif op and fuel() < (st.fuel or 0) then
    if op == "back" then st.a, st.b = st.a - DIR[st.h][1], st.b - DIR[st.h][2] else st.a, st.b, st.y = cell(op) end
  end
  save()
  seek = nil
end
local function findPlace()
  settle()
  if st.a == 0 and st.b == 0 and st.y == 0 and atDock() then return true end
  if not st.home then return peripheral.hasType("back", "inventory") and atDock() or searchHome() end
  if st.job == "mine" then -- any height between the tunnel and the ceiling will do; the tunnel itself may be out of reach
    local ceil = -(st.depth or -st.level)
    st.level = math.min(ceil, math.max(st.y, st.level))
    if st.a == 0 and st.b == 0 and st.y > ceil then goY(ceil) end -- in the dock column: no digging sideways here
  end
  local p = locate()
  local top = st.job == "mine" and -(st.depth or -st.level) or st.level
  while not p and st.y < top do -- too deep for the GPS signal: climb, but stay under the base
    for _ = 1, 8 do if st.y < top then must("up") end end
    p = locate()
  end
  if not p then return searchHome() end -- the GPS is down
  local h, q = gpsHeading(p)
  if not h then return false end
  local f, s = DIR[st.home.h], DIR[(st.home.h + 1) % 4]
  local dx, dz = q.x - st.home.x, q.z - st.home.z
  st.a, st.b, st.y = dx * f[1] + dz * f[2], dx * s[1] + dz * s[2], q.y - st.home.y
  st.h = (h - st.home.h) % 4; save()
  return true
end

-- We obey the first control room that talks to us, until a job is typed in by hand again.
-- ponytail: rednet ids can be faked by a determined player; sign the messages if that ever matters.
local function handle(from, m)
  if type(m) ~= "table" or m.state then return end -- m.state: another turtle reporting, not an order
  local isOrder = m.order == "go" or m.order == "home"
  if not (isOrder or type(m.ores) == "string" or type(m.wood) == "string" or type(m.code) == "string") then return end
  if not st.base then st.base = from end
  if st.base ~= from then return end
  if type(m.ores) == "string" then st.ores = m.ores end
  if type(m.wood) == "string" then st.wood = m.wood end
  if isOrder then st.order = m.order end
  save()
  if type(m.code) == "string" and not pending and fingerprint(m.code) ~= version then
    local good, why = load(m.code, "=hive", "t", {})
    if not good then refused = tostring(why); return end
    local f = fs.open("hive.new", "w")
    if not f then refused = "cannot write the file"; return end
    f.write(m.code); f.close()
    pending, refused = true, nil
    print("Update received")
  end
end
local function install() -- only ever called on the dock, where a restart is always safe
  fs.delete(PROGRAM); fs.move("hive.new", PROGRAM)
  os.reboot()
end

local function radio()
  while true do
    if rednet.isOpen() then
      local f = fuel()
      local where = st.y0 and state:find("^Tunnel") and (" Y" .. st.y0 + st.y) or ""
      rednet.broadcast({ name = os.getComputerLabel(), state = state .. where, version = version, order = st.order,
        fuel = f == math.huge and 2000 or f, finds = st.finds, got = st.got,
        ores = st.job == "mine" and st.ores or nil, seen = st.seen, y0 = st.y0, depth = st.depth,
        wood = st.job == "tree" and st.wood or nil, boss = st.base, refused = refused }, PROTO)
      local stop = os.clock() + 2
      while os.clock() < stop do
        local from, m = rednet.receive(PROTO, math.max(0.05, stop - os.clock()))
        if from then handle(from, m) end
      end
    else sleep(5) end
  end
end

local function work()
  local function guard(fn, ...)
    local ok, r = pcall(fn, ...)
    if not ok and r == "Terminated" then error(r, 0) end
    return ok, r
  end
  if fuel() < 10 then burn(500, true) end
  while fuel() < 10 do say("! Needs fuel: put coal in my inventory"); sleep(3); burn(500, true) end
  if job == "resume" then
    say("Locating")
    local ok, r = guard(findPlace)
    while not (ok and r) do say("! Lost: put me back on the dock, run my job again"); sleep(5); if pending then install() end end
  else
    while not atDock() do say("! Place a chest behind me"); sleep(3) end
    findHome()
    print(st.home and "GPS found: I can resume after a restart" or "No GPS: leave me docked before you quit")
    autostart("resume"); save()
    if not rednet.isOpen() then st.order = "go" end
  end
  local idle = "Docked"
  while true do
    local ok, r
    if pending then
      say("Updating")
      ok, r = guard(goHome)
      if ok then install() end
      pending = false
    elseif st.order == "go" then
      ok, r = guard(function() goHome(); service(); findHome(); return JOBS[st.job]() end)
      idle = ok and r or "Docked"
      if not ok and (r == "RECALL" or r == "UPDATE" or r == "FULL" or r == "FUEL") then
        say(r == "FULL" and "Unloading" or r == "FUEL" and "Going to refuel" or "Coming home")
        ok, r = guard(function() goHome(); service() end)
      end
    else
      ok, r = guard(function() goHome(); service() end)
      if ok then say(idle); while st.order == "home" and not pending do sleep(1) end end
    end
    if not ok then -- stop and wait for a person: HOME then GO on the wall, to retry
      say("! " .. tostring(r))
      local was = st.order
      local wait = tostring(r):find("^Blocked") and 30 or math.huge -- often just another turtle: try again
      while st.order == was and not pending and wait > 0 do sleep(1); wait = wait - 1 end
    end
  end
end

parallel.waitForAny(work, radio)
