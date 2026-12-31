-- HIVE: turtle colony for CC:Tweaked (ATM10, Minecraft 1.21.1)
--   hive base [x y z]    control room (computer + monitors + speakers + modem); a GPS host too: it finds its own
--                        place from three "hive gps" computers high above it, or type the coordinates
--   hive                 on a turtle: its own screen. Choose the job there, set everything up, start and stop it, see what
--                        went wrong. Arrow keys, Enter and Backspace; advanced turtles also take clicks. The lines below
--                        do the same by typing
--                        COPY TO OTHER TURTLES there gives the same settings to the turtles you pick from a list: those with
--                        the same job, and those without a job, which then wait for START. Each keeps its name and its place
--   hive farm crop [plots] farm turtle: wheat, carrot, potato, beetroot, melon, pumpkin or a full seed id
--                        plots of 9x9: 4 is a line of four straight ahead, 3x3 is a square (ahead x right), up to 10x10
--                        wheat,carrot,melon gives every plot its own crop, in turn; the FARM page changes them later
--   hive magic crop [plots]  Mystical Agriculture farm: hive magic iron,gold 2x1. A farm that also puts growth accelerators
--                        under the crops, upgrades the soil, fertilizes, and makes its own seeds on an infusion altar
--                        that it builds behind the field (keep the 9 blocks behind plot 1 free)
--   any turtle with an RS Bridge (Advanced Peripherals, on your Refined Storage) UNDER its dock empties its chest into
--                        the storage, and orders or crafts what it needs. A miner then steps one block forward and digs
--                        its way down there: keep that block and the ones below it free of cables
--                        Such a turtle fuels itself from the storage (lava buckets first) and never calls the tanker. For lava
--                        kept as a FLUID in the storage, put a fluid tank ON TOP of the dock instead of the fuel chest
--                        A farm fills its water buckets there too, if the storage keeps water as a fluid. Farms that have
--                        their pond keep two water buckets in the storage for the next farm
--                        SETUP has a switch: REFINED STORAGE OFF makes every turtle use its chests and the tanker again
--   hive ranch animal [size] [keep]  breeds cow, sheep, pig, chicken or goat in a fenced pen (5x5), keeps 8 adults
--   hive tank            brings lava or coal from the chest behind it to every turtle that runs low (needs the GPS);
--                        a diamond pickaxe lets it cut leaves in its way, it never digs anything else;
--                        with a tank or cauldron in front it fills buckets there, and keeps spare ones in the chest.
--                        Turtles put their empty buckets in the fuel chest on top; when it has none left it fetches them there
--   hive tree [trees]    tree farm turtle, default 8 trees
--   hive mine [width] [depth] [length] [all] [scan]  ore miner, default 16 wide, 20 blocks under the dock, 64 long
--                        add "shift 14" to dig 14 blocks further right, so that docks can stand side by side
--                        "all" searches every height: use it outside the Overworld
--                        "scan" (or GEO SCANNER in its settings) lets it look through rock with a Geo Scanner of Advanced
--                        Peripherals: fewer tunnels, and it digs straight to the ores you chose; with "all" to every ore
--                        The control room switches it too, for one miner or all of them: SCANNER on the ORES page
--   hive scout 5x5 [x y z]  finds Allthemodium in the Mining Dimension: 5 chunks ahead, 5 to the right. It never digs that ore
--                        (only a player can), it lists where every vein is: on its screen, under STATS > RARE and in hive find.
--                        x y z is its dock (F3), not needed with a GPS. Give it a Geo Scanner of Advanced Peripherals; with a
--                        Chunk Controller too it keeps its own chunk loaded, and only calls the control room at every stop
--   hive gps x y z       on a turtle, in a world without GPS: it builds one high above its dock, then goes back to its old job.
--                        x y z is its dock (F3). It takes 4 computers, 4 wireless or ender modems, a disk drive and a floppy disk,
--                        or makes them from the storage. The chunk of the dock has to stay loaded
--   hive find            pocket computer (just "hive" does it too): what every turtle is doing, who needs help, the rare ore and
--                        the way to the main computer, an arrow that leads you there, and buttons to call a turtle home or
--                        send it to work. Open it once within 16 blocks of the main computer: only then may it give orders
--   hive url link         main computer: fetch new versions from this link by itself ("hive url off" stops it)
--                        CHECK UPDATE on the SETUP page looks right away, also when that is off
--   hive gps x y z       on a computer: a GPS host (4 needed), its own F3 block coords
-- Its tunnels are two blocks high, so that a person can walk through them.
-- The miner only touches the 1x1 column under its dock (in front of it, with a bridge under the dock) until it is [depth] blocks down.
-- Dock for turtles: storage chest BEHIND, fuel chest ON TOP, work area in FRONT and to its RIGHT.
local args = { ... }
local job = args[1] or pocket and "find"
local BUILD = 67 -- raise with every release: only higher builds are fetched automatically. Run test/locals.py: too many locals and the game refuses it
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
local ALIAS = { aluminium = "aluminum", lapis_lazuli = "lapis", nickle = "nickel", debris = "ancient_debris", certus = "certus_quartz", nether_quartz = "quartz" }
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
-- A computer cannot ask Minecraft for its block list, so names are checked against the known ATM10
-- ores plus every ore the miners have really seen in this world.
local function checkOre(text, seen) -- returns "ok", "unknown" or "bad", a message, and name, low, high
  local RARE = { allthemodium = true, vibranium = true, unobtainium = true }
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
  if KNOWN[name] or seen[name] then return "ok", "Found: " .. name .. ", " .. where, name, lo, hi end
  return "unknown", "Not an ore I know. Enter twice to add anyway", name, lo, hi
end
local WOOD = { "saplings", "sticks", "apples", "other" } -- what lumber turtles may bring home besides logs
local function has(list, ore) return (" " .. list .. " "):find(" " .. ore .. " ", 1, true) ~= nil end

local CROPS = { -- seed item, age when ripe, the fruit for crops that grow it next to a stem, and the plant itself
  wheat = { "minecraft:wheat_seeds", 7, nil, "wheat" }, carrot = { "minecraft:carrot", 7, nil, "carrots" },
  potato = { "minecraft:potato", 7, nil, "potatoes" }, beetroot = { "minecraft:beetroot_seeds", 3, nil, "beetroots" },
  melon = { "minecraft:melon_seeds", 7, "minecraft:melon", "melon_stem" },
  pumpkin = { "minecraft:pumpkin_seeds", 7, "minecraft:pumpkin", "pumpkin_stem" },
}
local FOOD = { cow = "wheat", sheep = "wheat", goat = "wheat", pig = "carrot", chicken = "wheat_seeds" }
local function words(text) local t = {}; for w in text:gmatch("%S+") do t[#t + 1] = w end return t end

---------------------------------------------------------------- MYSTICAL AGRICULTURE AND THE STORAGE NETWORK
-- seed, tier, and what the infusion altar wants four of (beside four essences of that tier). - = the turtle only plants it.
-- A number is a mob: four soul jars with that many souls, which a Soul Extractor fills from its drops.
-- ">" means: the first of these that exists in the pack. Made from the ATM10 7.x scripts and Mystical Agriculture 8.0.30.
local MA = "mysticalagriculture:"
local MAGIC, JAR = {}, MA .. "soul_jar"
local function full(id) return (id:gsub("mc:", "minecraft:"):gsub("ma:", MA):gsub("mg:", "mysticalagradditions:"):gsub("ac:", "allthecompressed:")) end
for name, tier, mat in ([[
air 1 ma:air_agglomeratio deepslate 1 mc:deepslate dirt 1 mc:dirt earth 1 ma:earth_agglomeratio fire 1 ma:fire_agglomeratio ice 1 mc:ice inferium 1 -
stone 1 mc:stone water 1 ma:water_agglomeratio wood 1 #mc:logs aluminum 2 #c:ingots/aluminum amethyst 2 mc:amethyst_shard apatite 2 #c:gems/apatite
armadillo 2 6 basalt 2 #chisel:basalt chicken 2 8 coal 2 mc:coal coral 2 ma:coral_agglomeratio cow 2 8 dye 2 ma:dye_agglomeratio fish 2 6
grains_of_infinity 2 enderio:grains_of_infinity honey 2 ma:honey_agglomeratio kivi 2 xycraft_world:kivi limestone 2 #ma:material/limestone
marble 2 #ma:material/marble menril 2 integrateddynamics:menril_berries nature 2 ma:nature_agglomeratio nether 2 ma:nether_agglomeratio pig 2 8
rubber 2 #c:rubber saltpeter 2 #c:dusts/saltpeter sheep 2 8 silicon 2 #c:silicon slime 2 12 squid 2 6 sulfur 2 #c:dusts/sulfur turtle 2 6
unexplored_wood 2 #regions_unexplored:logs azure_silver 3 #c:ingots/azure_silver black_quartz 3 #c:gems/black_quartz
brass 3 ac:brass_block_1x>alltheores:brass_block bronze 3 ac:bronze_block_1x>#c:storage_blocks/bronze
certus_quartz 3 ac:certus_quartz_block_1x>ae2:quartz_block conductive_alloy 3 ac:conductive_alloy_block_1x>#c:storage_blocks/conductive_alloy
copper 3 #c:ingots/copper copper_alloy 3 ac:copper_alloy_block_1x>#c:storage_blocks/copper_alloy creeper 3 10 crimson_iron 3 #c:ingots/crimson_iron
darkstone 3 forbidden_arcanus:darkstone glowstone 3 #c:dusts/glowstone graphite 3 ac:graphite_block_1x>bigreactors:graphite_block iron 3 #c:ingots/iron
lead 3 #c:ingots/lead nether_quartz 3 #c:gems/quartz obsidian 3 mc:obsidian prismarine 3 ma:prismarine_agglomeratio rabbit 3 6
redstone 3 #c:dusts/redstone redstone_alloy 3 ac:redstone_alloy_block_1x>#c:storage_blocks/redstone_alloy silver 3 #c:ingots/silver skeleton 3 10
sky_stone 3 ae2:sky_stone_block spider 3 10 tin 3 #c:ingots/tin xychorium_gem 3 #c:gems/xychorium zinc 3 #c:ingots/zinc zombie 3 10 blaze 4 10
blazing_crystal 4 ac:blazing_crystal_block_1x>#c:storage_blocks/blazing_crystal breeze 4 4
compressed_iron 4 ac:compressed_iron_block_1x>#c:storage_blocks/compressed_iron constantan 4 ac:constantan_block_1x>#c:storage_blocks/constantan
dark_steel 4 ac:dark_steel_block_1x>#c:storage_blocks/dark_steel electrum 4 ac:electrum_block_1x>#c:storage_blocks/electrum end 4 ma:end_agglomeratio
enderman 4 8 energetic_alloy 4 ac:energetic_alloy_block_1x>#c:storage_blocks/energetic_alloy
energized_steel 4 ac:energized_steel_block_1x>#c:storage_blocks/energized_steel experience 4 - fluix 4 ac:fluix_block_1x>ae2:fluix_block
fluorite 4 #c:gems/fluorite ghast 4 4 gold 4 #c:ingots/gold hop_graphite 4 #c:dusts/hop_graphite invar 4 ac:invar_block_1x>#c:storage_blocks/invar
lapis_lazuli 4 #c:gems/lapis nickel 4 #c:ingots/nickel osmium 4 #c:ingots/osmium peridot 4 #c:gems/peridot
pulsating_alloy 4 ac:pulsating_alloy_block_1x>#c:storage_blocks/pulsating_alloy
refined_glowstone 4 ac:refined_glowstone_block_1x>mekanism:block_refined_glowstone
refined_obsidian 4 ac:refined_obsidian_block_1x>mekanism:block_refined_obsidian ruby 4 #c:gems/ruby sapphire 4 #c:gems/sapphire
soularium 4 ac:soularium_block_1x>#c:storage_blocks/soularium soulium 4 ma:soulium_dust steel 4 ac:steel_block_1x>#c:storage_blocks/steel
uranium 4 #c:ingots/uranium cyanite 5 ac:cyanite_block_1x>bigreactors:cyanite_block diamond 5 #c:gems/diamond emerald 5 #c:gems/emerald
end_steel 5 ac:end_steel_block_1x>#c:storage_blocks/end_steel entro 5 ac:entro_block_1x iridium 5 #c:ingots/iridium netherite 5 mc:netherite_ingot
niotic_crystal 5 ac:niotic_crystal_block_1x>#c:storage_blocks/niotic_crystal platinum 5 #c:ingots/platinum sky_steel 5 ac:sky_steel_block_1x
spirited_crystal 5 ac:spirited_crystal_block_1x>#c:storage_blocks/spirited_crystal uraninite 5 powah:uraninite
vibrant_alloy 5 ac:vibrant_alloy_block_1x>#c:storage_blocks/vibrant_alloy wither_skeleton 5 8 yellorium 5 #c:ingots/yellorium
dragon_egg 6 mg:dragon_scale nether_star 6 mc:nether_star nitro_crystal 6 ac:nitro_crystal_block_1x>#c:storage_blocks/nitro_crystal
allthemodium 7 #c:storage_blocks/allthemodium unobtainium 7 #c:storage_blocks/unobtainium vibranium 7 #c:storage_blocks/vibranium
]]):gmatch("(%S+) (%d) (%S+)") do 
  local souls = mat:match("^%d+$")
  if souls then mat = ('%s{"%s":{type:"%s%s",souls:%s.0d}}'):format(JAR, JAR, MA, name, souls) elseif mat == "-" then mat = nil else mat = full(mat) end
  MAGIC[name] = { name = name, tier = tonumber(tier), mat = mat, mob = souls ~= nil }
 end
local function seedId(m) return (m.tier == 6 and "mysticalagradditions:" or MA) .. m.name .. "_seeds" end
local function magic(id) return MAGIC[id:match("^mystical%w+:(.+)_seeds$") or id:match("^mystical%w+:(.+)_crop$") or ""] end
local function pretty(word) return (word:gsub("^.*:", ""):gsub("_seeds$", ""):gsub("@.*$", ""):gsub("_", " ")) end
local function search(list, find, name) -- names that begin with it come first: iron before crimson iron
  local first, rest = {}, {}
  for _, o in ipairs(list) do
    local at = name(o):find(find, 1, true)
    if at then table.insert(at == 1 and first or rest, o) end
  end
  for _, o in ipairs(rest) do first[#first + 1] = o end
  return first
end
local function cropList(magicOnly) -- { name, seed or word, tier }, plain crops first, then magic ones by tier
  local list, spells = {}, {}
  if not magicOnly then for _, c in ipairs({ "wheat", "carrot", "potato", "beetroot", "melon", "pumpkin" }) do list[#list + 1] = { c, c } end end
  for _, m in pairs(MAGIC) do spells[#spells + 1] = { pretty(m.name), seedId(m), m.tier } end
  table.sort(spells, function(p, q) if p[3] ~= q[3] then return p[3] < q[3] end return p[1] < q[1] end)
  for _, m in ipairs(spells) do list[#list + 1] = m end
  return list
end


-- Our own source and a fingerprint of it, so the control room can spot and update old copies
local PROGRAM = shell.getRunningProgram()
local RUN = ("%s.%d"):format(tostring(os.epoch and os.epoch("utc") or os.clock()), math.random(1, 1e9)) -- different every time a turtle starts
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
  f.write(("if not fs.exists(%q) and fs.exists('hive.new') then fs.move('hive.new', %q) end\n"):format(PROGRAM, PROGRAM)) -- power cut during an update
  f.write(("shell.run(%q)\n"):format("hive " .. cmd))
  f.close()
end

local function way(dx, dz) -- 120 NE
  local name = (math.abs(dz) * 2 > math.abs(dx) and (dz > 0 and "S" or "N") or "") .. (math.abs(dx) * 2 > math.abs(dz) and (dx > 0 and "E" or "W") or "")
  return ("%d %s"):format(math.sqrt(dx * dx + dz * dz) + 0.5, name)
end

---------------------------------------------------------------- FINDER
if job == "find" then
  if not openModem() then error("This needs a wireless or ender modem", 0) end
  local real = term.current()
  local w, h = real.getSize()
  local t = window.create(real, 1, 1, w, h, false) -- drawn hidden, so it does not flicker
  local all, me, heard, boss, trusted = {}, nil, nil, nil, false -- everything the main computer knows, our place, when it last answered, its ID, does it take our orders
  local tab, page, sel, focus, note = "TURTLES", "list", nil, 1, nil -- page: list, one or guide; sel: the one chosen by hand, else it is the first; focus: the button that Enter presses
  local since, world, hits = os.clock(), {}, {} -- since: when we started; senders heard with a distance are in our dimension; buttons of this page: x1, x2, y1, y2, action
  local anchor, heading -- where we last measured our walking direction, and that direction (0 = north, clockwise)
  local atan = math.atan2 or math.atan
  local function put(x, y, text, color, bg)
    t.setCursorPos(x, y); t.setTextColor(color or colors.white); t.setBackgroundColor(bg or colors.black); t.write(tostring(text):sub(1, w - x + 1))
  end
  local function mid(y, text, color) put(math.max(1, math.floor((w - #text) / 2) + 1), y, text, color) end
  local function button(x, y, bw, bh, text, bg, fn, fg)
    for i = 0, bh - 1 do put(x, y + i, (" "):rep(bw), fg, bg) end
    put(x + math.floor((bw - #text) / 2), y + math.floor((bh - 1) / 2), text, fg, bg)
    hits[#hits + 1] = { x, x + bw - 1, y, y + bh - 1, fn }
  end
  local function wrap(y, rows, text, color)
    for i = 1, rows do
      local cut = #text > w and (text:sub(1, w + 1):match("^.*() ") or w + 1) or #text + 1
      put(1, y + i - 1, text:sub(1, cut - 1), color); text = text:sub(cut):gsub("^ ", "")
    end
  end
  local function key(p) return p.id or p.name end
  local function height(p) -- up or down from our feet
    local up = p.y - math.floor(me[2] - 1.5)
    return math.abs(up) > 2 and ("%d %s"):format(math.abs(up), up > 0 and "up" or "down") or nil
  end
  local function silent(p) return p.old > math.max(60, p.quiet or 0) end
  local function trouble(p) -- why it needs a person
    if p.rare or p.spot then return end
    if silent(p) then return "Silent for " .. (p.old < 5400 and ("%d min"):format(p.old / 60) or ("%d hours"):format(p.old / 3600 + 0.5)) end
    if p.state and p.state:sub(1, 1) == "!" then return p.state:sub(3) end
    if p.job ~= "tank" and p.box and p.box >= 0.8 then return ("Storage chest %d%% full"):format(p.box * 100) end
  end
  local function elsewhere(p) -- in another dimension than we are
    if world[p.id] ~= nil then return not world[p.id] end
    return (p.away or false) ~= (world[boss] == false) -- ponytail: two different other dimensions look the same until we hear the turtle itself
  end
  local function shown(name) -- what is on a tab: the nearest first
    local out, far = {}, {}
    for _, p in ipairs(all) do
      local place = p.rare or p.spot
      if name == "PLACES" and place or name == "TURTLES" and not place or name == "HELP" and trouble(p) then
        out[#out + 1] = p
        far[p] = p.spot and -1 or (not p.x or elsewhere(p)) and math.huge or me and (p.x - me[1]) ^ 2 + (p.z - me[3]) ^ 2 or 0
      end
    end
    table.sort(out, function(p, q) if far[p] ~= far[q] then return far[p] < far[q] end return p.name < q.name end)
    return out
  end
  local function chosen(list) for i, p in ipairs(list or all) do if key(p) == sel then return i, p end end end
  local function tell(message) if boss then rednet.send(boss, message, PROTO) else rednet.broadcast(message, PROTO) end end
  local function show(name) page, focus, note = name, 1, nil end
  local function pick(step)
    local list = shown(tab)
    local p = list[math.max(1, math.min(#list, (chosen(list) or 1) + step))]
    sel = p and key(p)
  end
  local function away() -- the main computer is out of reach: what we show is old
    return os.clock() - (heard or since) > 10
  end
  local function drawList()
    local help = #shown("HELP")
    for i, name in ipairs({ "TURTLES", "HELP", "PLACES" }) do
      local x, on = (i - 1) * 9 + 1, name == tab
      local color = on and colors.white or name == "HELP" and help > 0 and colors.red or colors.gray
      button(x, 1, 8, 1, name == "HELP" and help > 0 and "HELP " .. help or name, color, function() tab, sel = name, nil end, on and colors.black or colors.white)
      put(x, 2, ("\143"):rep(8), color); hits[#hits][4] = 2
    end
    local list = shown(tab)
    if not list[1] then
      if not heard then wrap(5, 4, away() and "The main computer does not answer. Is it running, and its chunk loaded?" or "Asking the main computer...", away() and colors.red or colors.white)
      else wrap(5, 3, tab == "HELP" and "Nobody needs help" or tab == "PLACES" and "Nothing yet. The rare ore that a scout finds is listed here" or "No turtles yet", colors.lime) end
    end
    local fit = math.floor((h - 4) / 3)
    local at = chosen(list) or 1
    local first = math.max(1, math.min(at - math.floor(fit / 2), #list - fit + 1))
    for i = first, math.min(#list, first + fit - 1) do
      local p, y = list[i], 4 + (i - first) * 3
      local why, bg = trouble(p), i == at and colors.gray or colors.black
      local where = not p.x and "" or elsewhere(p) and "other dim" or me and way(p.x + 0.5 - me[1], p.z + 0.5 - me[3]) or ""
      put(1, y, (" "):rep(w), nil, bg); put(1, y + 1, (" "):rep(w), nil, bg)
      put(1, y, (i == at and ">" or " ") .. p.name:sub(1, w - 2 - #where), why and colors.red or p.rare and colors.yellow or colors.lime, bg)
      put(w - #where + 1, y, where, colors.lightBlue, bg)
      put(2, y + 1, why or p.state or p.x and ("%d %d %d"):format(p.x, p.y, p.z) or "", why and colors.orange or colors.white, bg)
      hits[#hits + 1] = { 1, w, y, y + 1, function() sel = key(p); show("one") end }
    end
    mid(h - 1, #list > fit and ("%d-%d/%d Q:quit"):format(first, first + fit - 1, #list) or "Q:quit", colors.lightGray)
    if heard and away() then mid(h, "No main PC", colors.red)
    elseif me then mid(h, ("%d %d %d"):format(math.floor(me[1]), math.floor(me[2] - 1.5), math.floor(me[3])), colors.lightGray)
    else mid(h, "No GPS here", colors.orange) end
    if #list > fit then
      button(1, h - 1, 5, 2, "\30", first > 1 and colors.blue or colors.gray, function() sel = key(list[math.max(1, first - math.ceil(fit / 2))]) end)
      button(w - 4, h - 1, 5, 2, "\31", first + fit <= #list and colors.blue or colors.gray, function() sel = key(list[math.min(#list, first + fit + math.floor(fit / 2))]) end)
    end
  end
  local function drawOne(p) -- everything about one turtle, and what we can do with it
    local why = trouble(p)
    button(1, 1, 8, 1, "< BACK", colors.gray, function() show("list") end); put(1, 2, ("\143"):rep(8), colors.gray); hits[1][4] = 2
    put(10, 1, p.name, why and colors.red or p.rare and colors.yellow or colors.lime)
    if p.rare then wrap(4, 3, "Only you can mine this, with a netherite pickaxe", colors.white)
    elseif p.spot then put(1, 4, "The way home")
    else wrap(4, 4, why or p.state or "", why and colors.red or colors.white) end
    if p.fuel and not silent(p) then
      put(1, 8, "Fuel " .. p.fuel, p.fuel < 400 and colors.red or colors.lightGray)
      if p.box then put(14, 8, ("Chest %d%%"):format(p.box * 100), p.box >= 0.8 and colors.red or colors.lightGray) end
    end
    if p.x then
      put(1, 9, ("At %d %d %d"):format(p.x, p.y, p.z) .. (p.about and " or so" or ""), colors.lightGray)
      put(1, 10, elsewhere(p) and "In another dimension" or me and way(p.x + 0.5 - me[1], p.z + 0.5 - me[3]) .. (height(p) and ", " .. height(p) or "") or "No GPS signal here", colors.lightBlue)
    else put(1, 9, "It does not know its place", colors.orange) end
    local acts = {}
    if p.x then acts[1] = { "GUIDE ME THERE", colors.blue, function() show("guide") end } end
    local function command(message, done) return function()
      if not trusted then note = "Come within 16 blocks of the main computer once, first"; return end
      tell(message); note = done
      return true
    end end
    if p.rare then acts[#acts + 1] = { "I MINED IT", colors.green, function() -- off the list, here and on the wall
      tell({ ask = "mined", id = p.id }); table.remove(all, (chosen())); sel = nil; show("list")
    end }
    elseif silent(p) and not p.spot then acts[#acts + 1] = { "TAKE OFF THE LIST", colors.red, function()
      if command({ ask = "forget", id = p.id })() then table.remove(all, (chosen())); sel = nil; show("list") end
    end }
    elseif p.order == "home" then acts[#acts + 1] = { "SEND IT TO WORK", trusted and colors.green or colors.gray, command({ ask = "order", id = p.id, order = "go" }, "Told it to go to work") }
    elseif p.order == "go" then acts[#acts + 1] = { "CALL IT HOME", trusted and colors.red or colors.gray, command({ ask = "order", id = p.id, order = "home" }, "Told it to come home") } end
    focus = math.max(1, math.min(focus, #acts))
    for i, b in ipairs(acts) do button(2, 8 + 4 * i, w - 2, 3, i == focus and "> " .. b[1] .. " <" or b[1], b[2], b[3]) end
    wrap(h - 1, 2, note or away() and "The main computer does not answer" or "", (note or ""):find("^Told") and colors.lime or colors.orange)
  end
  local function arrow(turn, top, rows, color) -- pixels are 2 x 3 per character
    local pw, ph = w * 2, rows * 3
    local size = math.min(pw, ph) / 2
    local sin, cos = math.sin(turn), math.cos(turn)
    local function inside(px, py)
      local x, y = (px + 0.5 - pw / 2) / size, (py + 0.5 - ph / 2) / size
      local ahead, side = x * sin - y * cos, math.abs(x * cos + y * sin)
      return ahead > 0 and side <= (1 - ahead) * 0.75 or ahead <= 0 and ahead > -0.85 and side < 0.24
    end
    for row = 0, rows - 1 do
      for col = 0, w - 1 do
        local bits = 0
        for i = 0, 5 do if inside(col * 2 + i % 2, row * 3 + math.floor(i / 2)) then bits = bits + 2 ^ i end end
        if bits >= 32 then put(col + 1, top + row, string.char(128 + 63 - bits), colors.black, color)
        elseif bits > 0 then put(col + 1, top + row, string.char(128 + bits), color) end
      end
    end
  end
  local function drawGuide(p)
    button(1, 1, 8, 1, "< BACK", colors.gray, function() show("one") end); put(1, 2, ("\143"):rep(8), colors.gray); hits[1][4] = 2
    put(10, 1, p.name, trouble(p) and colors.red or p.rare and colors.yellow or colors.lime)
    if not me or elsewhere(p) then
      wrap(8, 2, me and "It is in another dimension" or "No GPS signal here", colors.red); mid(11, ("%d %d %d"):format(p.x, p.y, p.z)); return
    end
    local dx, dz = p.x + 0.5 - me[1], p.z + 0.5 - me[3]
    local far = math.sqrt(dx * dx + dz * dz)
    mid(h - 1, ("%d blocks"):format(far + 0.5), colors.yellow)
    if height(p) then mid(h, height(p), colors.lightBlue) end
    if far < 2.5 then
      mid(8, "IT IS RIGHT HERE", colors.lime)
      if height(p) then mid(10, "Look " .. (p.y > me[2] and "up" or "down")) end
      return
    end
    local bearing = atan(dx, -dz)
    local turn = bearing - (heading or 0)
    turn = atan(math.sin(turn), math.cos(turn)) -- between half a turn left and half a turn right
    arrow(turn, 5, h - 7, math.abs(turn) < 0.45 and heading and colors.lime or colors.orange)
    if not heading then mid(3, "Up is north. Walk!", colors.lightGray)
    else
      local side, size = turn < 0 and "left" or "right", math.abs(turn)
      mid(3, size < 0.45 and "Straight ahead" or size < 1.2 and "Bear " .. side or size < 2.4 and "Turn " .. side or "Turn around")
    end
  end
  local function draw()
    t.setVisible(false)
    t.setBackgroundColor(colors.black); t.clear()
    hits = {}
    local _, p = chosen()
    if page ~= "list" and not p then show("list") end -- it is gone
    if page == "one" then drawOne(p) elseif page == "guide" and p.x then drawGuide(p) else drawList() end
    t.setVisible(true)
  end
  local ok, err = pcall(parallel.waitForAny, function()
    draw()
    while true do
      local ev, a, x, y, _, distance = os.pullEvent()
      if ev == "modem_message" then world[y] = distance ~= nil
      elseif ev == "key" then
        local back = a == keys.backspace or a == keys.left
        if page == "list" then
          if a == keys.q then return
          elseif a == keys.enter or a == keys.numPadEnter then pick(0); if sel then show("one") end
          elseif a == keys.down then pick(1)
          elseif a == keys.up then pick(-1)
          elseif a == keys.pageDown then pick(5)
          elseif a == keys.pageUp then pick(-5)
          elseif a == keys.tab or a == keys.right then tab, sel = ({ TURTLES = "HELP", HELP = "PLACES", PLACES = "TURTLES" })[tab], nil
          elseif a == keys.left then tab, sel = ({ TURTLES = "PLACES", HELP = "TURTLES", PLACES = "HELP" })[tab], nil end
        elseif back then show(page == "guide" and "one" or "list")
        elseif page == "one" then
          if a == keys.down then focus = focus + 1
          elseif a == keys.up then focus = focus - 1
          elseif (a == keys.enter or a == keys.numPadEnter) and hits[1 + focus] then hits[1 + focus][5]() end -- the first one is BACK
        end
      elseif ev == "mouse_scroll" and page == "list" then pick(a)
      elseif ev == "mouse_click" then -- advanced pocket computers have a touch screen
        for _, b in ipairs(hits) do if x >= b[1] and x <= b[2] and y >= b[3] and y <= b[4] then b[5](); break end end
      end
      if ev ~= "modem_message" and ev ~= "rednet_message" then draw() end -- a busy server sends hundreds of those
    end
  end, function()
    while true do
      local x, y, z = gps.locate(1)
      me = x and { x, y, z } or nil
      if me then
        anchor = anchor or me
        local dx, dz = x - anchor[1], z - anchor[3]
        local moved = dx * dx + dz * dz
        if moved > 1600 then anchor = me -- teleported
        elseif moved > 1.5 then heading, anchor = atan(dx, -dz), me end
      end
      os.queueEvent("hive_draw")
      sleep(0.2)
    end
  end, function()
    while true do
      rednet.broadcast({ ask = "where", build = BUILD }, PROTO)
      local stop = os.clock() + 2
      while os.clock() < stop do
        local from, m = rednet.receive(PROTO, math.max(0.05, stop - os.clock()))
        if type(m) == "table" and type(m.where) == "table" and (not boss or from == boss or m.trusted and not trusted) then -- somebody else on the server may have a HIVE too
          if type(m.code) == "string" and load(m.code, "=hive", "t", {}) then -- a newer version
            local f = fs.open("hive.new", "w"); f.write(m.code); f.close()
            fs.delete(PROGRAM); fs.move("hive.new", PROGRAM)
            shell.run(PROGRAM, "find")
            return
          end
          all, heard, boss, trusted = m.where, os.clock(), from, m.trusted == true
          os.queueEvent("hive_draw")
        end
      end
    end
  end)
  t.setVisible(false)
  term.setBackgroundColor(colors.black); term.setTextColor(colors.white); term.clear(); term.setCursorPos(1, 1)
  if not ok and err ~= "Terminated" then print(err) end
  print("Stopped. Start again with:\nhive find")
  return
end

---------------------------------------------------------------- GPS HOST
if job == "gps" and not turtle then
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
  local away = {} -- turtles in another dimension: their messages arrive without a distance
  local runs, twins = {}, {} -- starts heard per ID: when an earlier one speaks again, two turtles share that ID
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
  ores.farm = ores.farm or {} -- crops per farm turtle, one word per plot
  ores.pockets = ores.pockets or {} -- pocket computers that may give orders
  ores.own = ores.own or {} -- wood, seeds and storage of single turtles, when chosen on the turtle itself
  local function pref(id, key) -- a switch on the wall is for all turtles, until one of them is set differently
    local own = ores.own[id] and ores.own[id][key]
    if own ~= nil then return own end
    if key == "wood" then return ores.wood end
    return ores[key] ~= false
  end
  local function forAll(key) for _, own in pairs(ores.own) do own[key] = nil end end
  local function scans(id) -- a miner's scanner: what was chosen here, else what the miner has itself
    local own = ores.own[id] and ores.own[id].scan
    if own ~= nil then return own end
    return crew[id].scan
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
    ores.wood = table.concat(list, " "); forAll("wood"); saveOres()
  end
  local function adopt(id, set) -- somebody changed this on the turtle: from now on it is what we want too
    if type(set.ores) == "string" then
      local list = {}
      for word in set.ores:gmatch("%S+") do
        if not BAND[word] then
          local mine
          for _, c in ipairs(ores.custom) do if label(c) == label(word) then mine = c end end
          if not mine then table.insert(ores.custom, word) end
          word = mine or word
        end
        list[#list + 1] = word
      end
      ores.one[id] = table.concat(list, " ")
    end
    if type(set.crops) == "string" then ores.farm[id] = set.crops end
    ores.own[id] = ores.own[id] or {}
    if type(set.wood) == "string" then ores.own[id].wood = set.wood end
    if type(set.seeds) == "boolean" then ores.own[id].seeds = set.seeds end
    if type(set.storage) == "boolean" then ores.own[id].storage = set.storage end
    if type(set.scan) == "boolean" then ores.own[id].scan = set.scan end
    saveOres()
  end
  local look = {} -- asked: somebody pressed CHECK UPDATE and waits for the answer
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
  local function check(text) return checkOre(text, ores.seen) end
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
    if ores.mute then return end
    for _, s in ipairs({ peripheral.find("speaker") }) do pcall(s.playNote, "bell", 3, pitch) end
  end
  local function alert(key, text, hold, wait) -- once; again only after it was gone for hold seconds, and not before it lasted for wait seconds
    local now, s = os.clock(), seen[key]
    if not s or now - s.last > (hold or math.huge) then s = { first = now }; seen[key] = s end
    s.last = now
    if s.rung or now - s.first < (wait or 0) then return end
    s.rung = true
    table.insert(alerts, 1, { at = os.date("%H:%M"), text = text })
    alerts[31] = nil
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

  ---- Statistics: totals kept here, so they survive a turtle being reset. Sampled every minute.
  local book = { life = {}, by = {}, last = {} } -- all items, items per turtle, last report per turtle
  if fs.exists("hive.stats") then
    local f = fs.open("hive.stats", "r"); local t = textutils.unserialize(f.readAll()); f.close()
    if type(t) == "table" and t.life and t.by and t.last then book = t end
  end
  book.lava, book.rare, book.where = book.lava or {}, book.rare or {}, book.where or {} -- where: last known place of every turtle, kept when it goes silent
  local function countLava(list) -- the same pool seen by several miners is one pool
    for _, l in ipairs(list) do
      local known
      for _, k in ipairs(book.lava) do
        if math.abs(l.x - k.x) <= 16 and math.abs(l.z - k.z) <= 16 and math.abs(l.y - k.y) <= 8 then known = k; break end
      end
      if known then known.n, known.x, known.y, known.z = math.max(known.n, l.n), l.x, l.y, l.z
      else table.insert(book.lava, { x = l.x, y = l.y, z = l.z, n = l.n }) end
    end
  end
  local function countRare(id, list) -- what a scout found: { x, y, z, blocks, name }. The scout knows what is still there, we know what was crossed off
    local gone, new = {}, {}
    for _, v in ipairs(book.rare[id] or {}) do gone[v.id] = v.gone end
    for i, v in ipairs(list) do
      local key = ("%s %s %s"):format(v[1], v[2], v[3])
      new[i] = { id = key, x = v[1], y = v[2], z = v[3], n = v[4], name = v[5], gone = gone[key], away = away[id] or nil }
    end
    book.rare[id] = new
  end
  local function rares() -- of all scouts, in the order in which they were found: neighbours follow each other
    local all, ids = {}, {}
    for id in pairs(book.rare) do ids[#ids + 1] = id end
    table.sort(ids)
    for _, id in ipairs(ids) do for _, v in ipairs(book.rare[id]) do if not v.gone then all[#all + 1] = v end end end
    return all
  end
  local near = {} -- how far away the last message of each sender came from
  local function directory(to, build) -- for hive find: turtles, rare ore and ourselves
    if near[to] and near[to] <= 16 and not ores.pockets[to] then ores.pockets[to] = true; saveOres() end -- whoever stood next to us may give orders. ponytail: IDs can be faked, as everywhere here
    local list, ids = {}, {}
    for id in pairs(book.where) do ids[id] = true end
    for id in pairs(crew) do ids[id] = true end
    for id in pairs(ids) do
      local p, c = book.where[id] or {}, crew[id] or {}
      list[#list + 1] = { id = id, name = c.name or p.name or "ID " .. id, x = p.x, y = p.y, z = p.z, about = p.about, away = p.away or away[id] or nil, old = c.at and os.clock() - c.at or (os.epoch("utc") - p.t) / 1000,
        quiet = c.quiet, state = c.state, fuel = c.fuel, box = c.box, job = c.job, order = want[id] or c.order }
    end
    for i, v in ipairs(rares()) do list[#list + 1] = { id = v.id, name = ("%03d %s x%d"):format(i, v.name, v.n), x = v.x, y = v.y, z = v.z, away = v.away, old = 0, rare = true } end
    if here then list[#list + 1] = { id = "base", name = "Main computer", x = here[1], y = here[2], z = here[3], old = 0, spot = true } end
    rednet.send(to, { where = list, trusted = ores.pockets[to], code = type(build) == "number" and build < BUILD and code or nil }, PROTO)
  end
  local samples = {} -- one copy of the totals per minute, for the last hour
  local track = {} -- per turtle: progress, speed and working time since this screen started
  local function count(id, got)
    local last = book.last[id] or {}
    for n, k in pairs(got) do
      local new = k - (last[n] or 0)
      if new < 0 then new = k end -- the turtle started counting again
      book.life[n] = (book.life[n] or 0) + new
      book.by[id] = (book.by[id] or 0) + new
    end
    local copy = {}
    for n, k in pairs(got) do copy[n] = k end
    book.last[id] = copy
  end
  local function sum(t) local n = 0; for _, k in pairs(t) do n = n + k end return n end
  local function sample()
    local copy = {}
    for n, k in pairs(book.life) do copy[n] = k end
    table.insert(samples, { at = os.clock(), life = copy, total = sum(copy) })
    if samples[62] then table.remove(samples, 1) end
    local f = fs.open("hive.stats", "w"); f.write(textutils.serialize(book)); f.close()
  end
  local function perHour(name) -- nil until there are two minutes to go by
    local old = samples[1]
    if not old or os.clock() - old.at < 120 then return end
    local now = name and (book.life[name] or 0) or sum(book.life)
    return math.floor((now - (name and (old.life[name] or 0) or old.total)) * 3600 / (os.clock() - old.at) + 0.5)
  end
  local function resting(s) return s:sub(1, 1) == "!" or s:find("^Docked") or s:find("^Growing") or s:find("^%a+ %d+/%d+$") and not s:find("^T") or s:find("^Done") end
  local function follow(id, c)
    local t = track[id] or { at = os.clock(), busy = 0, time = 0 }
    track[id] = t
    local dt = math.min(10, os.clock() - t.at)
    t.at, t.time = os.clock(), t.time + dt
    if not resting(c.state) then t.busy = t.busy + dt end
    local n, m = c.state:match("(%d+)/(%d+)")
    n, m = tonumber(n), tonumber(m)
    if n and m and m > 0 then
      if c.state:find("^Tunnel") then
        if t.of ~= m or n < (t.n or 0) then t.of, t.n0, t.t0 = m, n, os.clock() end
        t.n, t.done = n, (n - 1) / m
        local speed = (n - t.n0) / math.max(1, os.clock() - t.t0)
        t.left = speed > 0 and (m - n + 1) / speed or nil
      else t.done = n / m end
    elseif c.state:match("(%d+)%%") then t.done = tonumber(c.state:match("(%d+)%%")) / 100 end
  end
  local function short(n) return n >= 1e6 and ("%.1fM"):format(n / 1e6) or n >= 1e4 and ("%.1fk"):format(n / 1e3) or tostring(n) end
  local function span(s) return s >= 5400 and ("%.0fh"):format(s / 3600) or ("%.0fmin"):format(math.max(1, s / 60)) end

  ---- Screen. Every page is drawn hidden and shown in one go, so nothing flickers.
  local TABS = { "TURTLES", "ORES", "FARM", "STATS", "ALERTS", "SETUP" }
  local view = { term = "TURTLES", wall = ores.wall or "TURTLES" }
  local store, stockPage = nil, 0 -- what the storage system holds, refreshed by stocker()
  local farm = { at = 0, sel = {}, open = {}, find = "", page = 0 } -- FARM page: which turtle, the plots picked, screens showing the crops, and the search there
  local part = "ITEMS" -- section of the STATS page
  local roll = { top = 0, held = -60, on = {} } -- turtle lists: turtles above the first line, when that was changed, what each screen shows
  function roll.to(name, top)
    local r = roll.on[name]
    if not r then return end
    r.at = math.max(0, math.min(r.max, top))
    roll.top, roll.held = r.at, os.clock()
  end
  local function miners()
    local ids = {}
    for _, id in ipairs(sorted()) do if crew[id].ores then ids[#ids + 1] = id end end
    return ids
  end
  -- Text can only sit in whole rows, so a two-row button cannot have its text in the middle. Colors are kept in
  -- thirds of a row instead (the block characters allow that): one row of text, and equal padding on both sides.
  local function page(name, screen, active)
    local w, h = screen.getSize()
    local t, mine = window.create(screen, 1, 1, w, h, false), {}
    local u = { w = w, h = h, here = name == "term" and "term" or "wall" }
    local art = {} -- cells of the icons: character, color, background
    local ground, letters, ink = {}, {}, {} -- color per third, then text and its color per cell
    for i = 1, 3 * h do ground[i] = {} end
    for y = 1, h do letters[y], ink[y], art[y] = {}, {}, {} end
    local function fill(x, bw, from, to, color)
      for i = math.max(1, from), math.min(3 * h, to) do
        for c = math.max(1, x), math.min(w, x + bw - 1) do ground[i][c] = color end
      end
    end
    function u.put(x, y, text, fg, bg)
      if y > h or y < 1 then return end
      text = tostring(text)
      fill(x, #text, 3 * y - 2, 3 * y, bg or colors.black)
      for i = 1, #text do letters[y][x + i - 1], ink[y][x + i - 1] = text:sub(i, i), fg or colors.white end
    end
    function u.big(x, y, bw, pad, text, bg, fn, fg) -- y is the row of the text, pad the thirds above and below it
      text = text:sub(1, bw)
      local from, to = 3 * y - 2 - pad, 3 * y + pad
      fill(x, bw, from, to, bg)
      u.put(x + math.floor((bw - #text) / 2), y, text, fg, bg)
      if fn then mine[#mine + 1] = { x, x + bw - 1, math.floor((from - 1) / 3) + 1, math.floor((to - 1) / 3) + 1, fn } end
    end
    function u.box(x, y, bw, bh, color, fn, slim) -- a button of whole rows; slim leaves the last third free, where rows cannot
      fill(x, bw, 3 * y - 2, 3 * (y + bh - 1) - (slim and 1 or 0), color)
      if fn then mine[#mine + 1] = { x, x + bw - 1, y, y + bh - 1, fn } end
    end
    function u.icon(x, y, size, crop, back, low) -- 4 x 3 characters times size, 4 x 2 when low. Every character has 2 x 3 dots in two colors
      local dots, tint = farm.icon(crop)
      local lines = low and { 2, 3, 4, 5, 6, 8 } or { 1, 2, 3, 4, 5, 6, 7, 8, 9 }
      for cy = 0, #lines / 3 * size - 1 do for cx = 0, 4 * size - 1 do
        local cell, n = {}, {}
        for i = 0, 5 do
          local line = lines[math.floor((3 * cy + math.floor(i / 2)) / size) + 1]
          local column = math.floor((2 * cx + i % 2) / size) + 1
          local color = tint[dots[line]:sub(column, column)] or back
          cell[i], n[color] = color, (n[color] or 0) + 1
        end
        local one, two
        for color, k in pairs(n) do if not one or k > n[one] or k == n[one] and color < one then one = color end end
        for color, k in pairs(n) do if color ~= one and (not two or k > n[two] or k == n[two] and color < two) then two = color end end
        if two and y + cy <= h then
          if one == back then one, two = two, one end -- a third color becomes part of the icon, not a hole in it
          local bits, flip = 0, cell[5] ~= two -- the last dot always has the background color
          for i = 0, 4 do if (cell[i] ~= two) ~= flip then bits = bits + 2 ^ i end end
          art[y + cy][x + cx] = { string.char(128 + bits), flip and two or one, flip and one or two }
        elseif y + cy <= h then art[y + cy][x + cx] = { " ", one, one } end
      end end
    end
    function u.row(y, pad, list) -- buttons sharing the full width: { text, color, action, text color }
      local space, bw = 2 -- columns between two buttons, 1 when the texts would not fit
      repeat
        bw = math.floor((w - 2 + space) / #list) - space
        local fits = space == 1
        if not fits then fits = true; for _, b in ipairs(list) do if #b[1] > bw then fits = false end end end
        if not fits then space = 1 end
      until fits
      for i, b in ipairs(list) do u.big(2 + (i - 1) * (bw + space), y, bw, pad, b[1], b[2], b[3], b[4]) end
    end
    function u.bar(x, y, bw, frac, color, text, pad) -- the text sits on the bar
      pad = pad or 0
      frac = math.max(0, math.min(1, frac))
      text = (" " .. (text or "") .. (" "):rep(bw)):sub(1, bw)
      local full = math.floor(frac * bw + 0.5)
      fill(x, full, 3 * y - 2 - pad, 3 * y + pad, color)
      fill(x + full, bw - full, 3 * y - 2 - pad, 3 * y + pad, colors.gray)
      u.put(x, y, text:sub(1, full), colors.white, color)
      u.put(x + full, y, text:sub(full + 1), colors.white, colors.gray)
    end
    function u.show()
      for y = 1, h do
        local text, fg, bg = {}, {}, {}
        for x = 1, w do
          local top, mid, low = ground[3 * y - 2][x] or colors.black, ground[3 * y - 1][x] or colors.black, ground[3 * y][x] or colors.black
          local char, front, back = letters[y][x] or " ", ink[y][x] or colors.white, low
          if top == mid and mid == low then -- one color: room for text
          elseif top == mid then char, front = "\143", top
          elseif top == low then char, front = "\140", mid
          else char, front = "\131", top end -- with three colors the middle one gives way
          if art[y][x] then char, front, back = table.unpack(art[y][x]) end
          text[x], fg[x], bg[x] = char, colors.toBlit(front), colors.toBlit(back)
        end
        t.setCursorPos(1, y); t.blit(table.concat(text), table.concat(fg), table.concat(bg))
      end
      t.setVisible(true); buttons[name] = mine
    end
    local trouble, tabs = 0, {}
    for _, c in pairs(crew) do if c.state:sub(1, 1) == "!" then trouble = trouble + 1 end end
    for i, tab in ipairs(TABS) do
      local behind = tab == "SETUP" and not updating and outdated() or 0
      local text = tab == "ALERTS" and trouble > 0 and "ALERT " .. trouble or behind > 0 and "UPDATE" or tab
      local on = tab == active
      tabs[i] = { text, on and colors.white or tab == "ALERTS" and trouble > 0 and colors.red or behind > 0 and colors.orange or colors.gray, function()
        typing, sure, view[u.here], farm.open[u.here] = nil, nil, tab, nil
        if u.here == "wall" then ores.wall = tab; saveOres() end
      end, on and colors.black or colors.white }
    end
    u.row(2, 3, tabs)
    local clock = "v" .. BUILD .. " " .. os.date("%H:%M:%S") -- real time with seconds: shows that the screen is alive
    if active == "TURTLES" then u.clock = clock else u.put(w - #clock, 4, clock, colors.lightBlue) end
    local line = active == "TURTLES" and w - 2 or w - #clock - 4 -- room left on line 4
    if updating then -- progress of an update replaces the line under the tabs on every page
      local n, done, all = 0, 0, 0
      for id in pairs(batch) do local k = step(id); n, all, done = n + 1, all + k, done + (k == 4 and 1 or 0) end
      local frac = n > 0 and all / (4 * n) or 1
      u.bar(2, 4, line, frac, colors.green, ("%s %d/%d  %d%%"):format(done == n and "UPDATE DONE" or "UPDATING", done, n, frac * 100))
    elseif hint then u.put(2, 4, hint:sub(1, line), colors.lime) end
    u.free = not updating and not hint -- may the page use line 4?
    roll.on[name] = nil
    function u.list(n, fit, from, to) -- scroll bar on the right edge; returns how many turtles are above the first line, and how many can be
      local max = math.max(0, n - fit)
      if max == 0 then return 0, 0 end
      local at = math.min(roll.top, max)
      if u.here == "wall" and os.clock() - roll.held >= 60 then -- nobody is scrolling: the wall shows everyone in turn
        at = math.min(max, math.floor(os.clock() / 8) % math.ceil(n / fit) * fit)
      end
      roll.on[name] = { at = at, max = max, fit = fit }
      local rows = to - from + 1
      local size = math.max(1, math.floor(rows * fit / n))
      local first = from + math.floor((rows - size) * at / max + 0.5)
      for y = from, to do
        u.big(w, y, 1, 0, " ", y >= first and y < first + size and colors.white or colors.gray, function() roll.to(name, math.floor((y - from) / (rows - 1) * max + 0.5)) end)
      end
      return at, max
    end
    return u
  end

  local function drawTurtles(name, screen)
    local u = page(name, screen, "TURTLES")
    local w, h, ids = u.w, u.h, sorted()
    local room = h - 10 -- rows between the first and the last line of text
    local fit = math.floor(room / 3) + 1 -- three rows each, so that the buttons do not touch
    local at, max = u.list(#ids, fit, 6, h - 3)
    local gap = max == 0 and #ids > 1 and math.max(3, math.min(4, math.floor(room / (#ids - 1)))) or 3
    local pad = gap - 2
    local sx, fx, bx = 14, w - 17, w - 9
    local cx = w >= 70 and fx - 9 or nil -- room for a column with the chests
    if u.free then
      u.put(2, 4, "TURTLE", colors.orange); u.put(sx, 4, "STATUS", colors.orange)
      if cx then u.put(cx, 4, "CHEST", colors.orange) end
      u.put(fx, 4, "FUEL", colors.orange); u.put(bx + 1, 4, "SEND", colors.orange)
    end
    if not ids[1] then u.put(2, 7, "Waiting for turtles...", colors.lightGray) end
    for i = at + 1, math.min(#ids, at + fit) do
      local id, y = ids[i], 6 + (i - at - 1) * gap
      local c, t, odd = crew[id], track[id] or {}, i % 2 == 1
      local lost, bad = os.clock() - c.at > (c.quiet or 15), c.state:sub(1, 1) == "!"
      local status = bad and c.state:sub(3) or c.state
      if not c.version then status = "OLD: reload me"
      elseif updating and batch[id] and not bad then
        status = "Update: " .. STEPS[step(id)]
        if step(id) < 4 and c.refused then status = "Refused: " .. c.refused end
        if step(id) == 3 and lost then status = "Update: open it" end
      end
      if lost then status = ("No signal %s"):format(span(os.clock() - c.at)) end
      if c.ores and not lost then
        u.big(2, y, 11, pad, c.name, odd and colors.blue or colors.cyan, function() picked = id; view[u.here] = "ORES" end)
      else u.big(2, y, 11, pad, c.name, odd and colors.gray or colors.brown, function() part = "TURTLES"; view[u.here] = "STATS" end) end
      local sw = (cx or fx) - sx - 1
      local rest = ""
      if #status > sw then
        local cut = status:sub(1, sw + 1):match("^.*() ") or sw + 1 -- break at a space
        status, rest = status:sub(1, cut - 1), status:sub(cut):gsub("^ ", "")
      end
      u.put(sx, y, status:sub(1, sw), lost and colors.lightGray or bad and colors.red or colors.white)
      if bad and not lost then u.put(sx, y + 1, rest:sub(1, sw), colors.red) -- the rest of the message
      elseif lost and book.where[id] then
        local p = book.where[id]
        u.put(sx, y + 1, ("at %d %d %d"):format(p.x, p.y, p.z):sub(1, sw), colors.orange)
      elseif not cx and c.job ~= "tank" and c.box and c.box >= 0.8 then u.put(sx, y + 1, ("Chest %d%% full"):format(c.box * 100), colors.orange)
      elseif t.done then
        local note = ("%d%%"):format(t.done * 100)
        if t.left and not resting(c.state) then note = note .. "  " .. span(t.left) .. " left" end
        u.bar(sx, y + 1, sw, t.done, colors.purple, note)
      else u.put(sx, y + 1, (c.ores and oresOf(id):gsub("@%S+", ""):gsub(" ", ", ") or ""):sub(1, sw), colors.lightGray) end
      if cx and c.box then u.bar(cx, y, 7, c.box, c.job == "tank" and colors.green or c.box >= 0.9 and colors.red or c.box >= 0.7 and colors.orange or colors.green, ("%d%%"):format(c.box * 100), pad) end
      local fuel = math.min(1, c.fuel / 2000)
      local shade = fuel > 0.5 and colors.green or fuel > 0.2 and colors.orange or colors.red
      u.bar(fx, y, 7, fuel, shade, ("%d%%"):format(fuel * 100), pad)
      local go = (want[id] or c.order) == "go"
      u.big(bx, y, max > 0 and 8 or 9, pad, go and "HOME" or "GO", go and (odd and colors.red or colors.brown) or (odd and colors.green or colors.lime),
        function() order(id, go and "home" or "go") end, not go and not odd and colors.black or colors.white)
    end
    -- under the outer columns, so that they never touch the last progress bar
    u.big(2, h - 1, 11, 2, "ALL GO", colors.green, function() for id in pairs(crew) do order(id, "go") end end)
    u.big(fx, h - 1, w - fx, 2, "ALL HOME", colors.red, function() for id in pairs(crew) do order(id, "home") end end)
    if max > 0 then
      local function arrow(x, char, from, to, top) -- red when a turtle out of sight in that direction needs help
        local color = from > to and colors.gray or colors.blue
        for i = from, to do if crew[ids[i]].state:sub(1, 1) == "!" then color = colors.red end end
        for y = h - 1, h do u.big(x, y, 4, 0, y < h and char or "", color, function() roll.to(name, top) end) end -- two rows, clear of the last progress bar
      end
      arrow(sx + 1, "\30", 1, at, at - fit + 1)
      arrow(fx - 6, "\31", at + fit + 1, #ids, at + fit - 1)
      local text = ("%d-%d/%d"):format(at + 1, at + fit, #ids)
      u.put(sx + 5 + math.floor((fx - sx - 11 - #text) / 2), h - 1, text, colors.lightBlue)
    else u.put(sx, h - 1, u.clock, colors.lightBlue) end
    u.show()
  end

  -- ORES page: every ore sits at the height where a miner would really look for it
  local ZONES = { { 30, "TOP" }, { 8, "HIGH" }, { -10, "MID" }, { -40, "LOW" }, { -999, "DEEP" } }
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
    local u = page(name, screen, "ORES")
    local w, h, ceil, now = u.w, u.h, ceiling(), oresOf(picked)
    local tabs = { { "ALL", picked and colors.gray or colors.blue, function() picked = nil end } }
    for _, id in ipairs(miners()) do
      tabs[#tabs + 1] = { (crew[id].name:gsub("^Miner%-", "#")), picked == id and colors.blue or colors.gray, function() picked = id end }
    end
    local longest = 0
    for _, b in ipairs(tabs) do longest = math.max(longest, #b[1]) end
    if math.floor((w - 1) / #tabs) - 1 < longest then -- too many miners for a button each: step through them
      local ids, at = miners(), 0
      for i, id in ipairs(ids) do if id == picked then at = i end end
      tabs = { tabs[1], { "\17", colors.blue, function() picked = ids[(at < 1 and #ids or at - 1)] end },
        { picked and crew[picked].name or #ids .. " MINERS", picked and colors.blue or colors.gray, function() picked = ids[math.max(1, at)] end },
        { "\16", colors.blue, function() picked = ids[at % #ids + 1] end } }
    end
    if u.free then u.put(2, 4, ("Choosing for: " .. (picked and crew[picked].name or "ALL MINERS")):sub(1, w - 16), colors.orange) end
    u.row(6, 2, tabs)
    local columns, used, high, most = {}, {}, {}, 1
    for i in ipairs(ZONES) do columns[i] = {} end
    for _, o in ipairs(filters()) do
      local at = o ~= "other" and height(o, ceil)
      if at then
        local col = columns[zone(at)]
        col[#col + 1] = o
        col.low, col.high = math.min(col.low or at, at), math.max(col.high or at, at)
        most = math.max(most, #col)
        if has(now, o) then used[zone(at)] = true end
      elseif o ~= "other" then high[#high + 1] = label(o) end
    end
    local top, bottom = 9, h - 4 -- rows for the ore buttons
    local gap = 1
    for g = 4, 2, -1 do if math.floor((bottom - top - (g > 2 and 2 or 0)) / g) + 1 >= most then gap = g; break end end
    local cw = math.floor((w - 1) / #ZONES) - 1
    for i, z in ipairs(ZONES) do -- one column per height, highest on the left
      local x, col = 2 + (i - 1) * (cw + 1), columns[i]
      u.put(x, 8, (z[2] .. (col.low and " Y" .. (col.low == col.high and col.low or col.high .. "/" .. col.low) or "")):sub(1, cw), colors.orange)
      for k, o in ipairs(col) do -- + or - so it also reads on a gray monitor
        local y, on = (gap > 2 and top + 1 or top) + (k - 1) * gap, has(now, o)
        if y <= bottom then
          u.big(x, y, cw, math.max(0, gap - 2), (on and "+" or "-") .. label(o), on and (k % 2 == 1 and colors.green or colors.lime) or (k % 2 == 1 and colors.gray or colors.lightGray),
            function() toggle(o) end, k % 2 == 0 and colors.black or colors.white)
        end
      end
    end
    local zones = 0
    for _ in pairs(used) do zones = zones + 1 end
    local text, color = "Good: all at about the same height", colors.lime
    if not picked and next(ores.one) then text, color = "Miners have their own lists. A change here resets them", colors.lightGray
    elseif has(now, "other") then text, color = "Every height: slow for each single ore", colors.orange
    elseif zones == 0 then text, color = "Nothing chosen", colors.red
    elseif zones > 1 then text, color = zones .. " heights: takes turns, so each ore is slower", colors.orange end
    if high[1] and w >= #text + 20 then u.put(w - #("Too high: " .. table.concat(high, ", ")), h - 3, "Too high: " .. table.concat(high, ", "), colors.lightGray) end
    u.put(2, h - 3, text:sub(1, w - 2), color)
    local all = has(now, "other")
    local foots = { { "ADD ORE", colors.blue, function() typing, hint, sure = "", nil, nil end },
      { (all and "+" or "-") .. "EVERYTHING", all and colors.green or colors.gray, function() toggle("other") end } }
    if not picked then foots[3] = { "SPLIT WORK", colors.purple, split } end
    local able, on, wait = {}, true, false -- miners that know about the scanner
    for _, id in ipairs(picked and { picked } or miners()) do
      if crew[id].scan ~= nil then able[#able + 1] = id; on = on and scans(id); wait = wait or scans(id) ~= crew[id].scan end
    end
    if able[1] then -- orange: still on its way home to change over
      foots[#foots + 1] = { on and "SCANNER ON" or "SCANNER OFF", wait and colors.orange or on and colors.green or colors.gray, function()
        for _, id in ipairs(able) do ores.own[id] = ores.own[id] or {}; ores.own[id].scan = not on end
        saveOres()
      end }
    end
    u.row(h - 1, 2, foots)
    u.show()
  end

  local function drawStats(name, screen)
    local u = page(name, screen, "STATS")
    local w, h, total = u.w, u.h, sum(book.life)
    local sections = {}
    for i, p in ipairs({ "ITEMS", "TURTLES", "HOUR", "LAVA", "STORAGE", "RARE" }) do
      sections[i] = { p, part == p and colors.blue or colors.gray, function() part = p end }
    end
    u.row(6, 2, sections)
    local speed = perHour()
    if u.free then u.put(2, 4, ("TOTAL %s   %s"):format(short(total), speed and "+" .. short(speed) .. " per hour" or "measuring speed"), colors.lime) end
    local bx = 26
    local bw = w - bx - 10
    if part == "ITEMS" then
      local names = {}
      for n in pairs(book.life) do names[#names + 1] = n end
      table.sort(names, function(p, q) if book.life[p] ~= book.life[q] then return book.life[p] > book.life[q] end return p < q end)
      u.put(2, 8, "ITEM", colors.orange); u.put(18, 8, "COUNT", colors.orange); u.put(bx, 8, "SHARE", colors.orange); u.put(w - 8, 8, "PER HOUR", colors.orange)
      if not names[1] then u.put(2, 11, "Nothing collected yet", colors.lightGray) end
      local rows = h - 8
      for i = 1, math.min(#names, rows) do
        local n, y = names[i], 8 + i
        if i == rows and #names > rows then u.put(2, y, ("...and %d more"):format(#names - rows + 1), colors.lightGray); break end
        local k = book.life[n]
        u.put(2, y, n:sub(1, 15)); u.put(18, y, short(k), colors.yellow)
        u.bar(bx, y, bw, k / math.max(1, total), i % 2 == 1 and colors.green or colors.cyan, ("%.1f%%"):format(100 * k / math.max(1, total)))
        local r = perHour(n)
        u.put(w - 8, y, r and "+" .. short(r) or "...", r and r > 0 and colors.lime or colors.lightGray)
      end
    elseif part == "LAVA" then
      local pools = {}
      for _, l in ipairs(book.lava) do
        if not l.gone then pools[#pools + 1] = { l = l, far = here and math.sqrt((l.x - here[1]) ^ 2 + (l.z - here[3]) ^ 2) or 0 } end
      end
      table.sort(pools, function(p, q) if p.far ~= q.far then return p.far < q.far end return p.l.n > q.l.n end)
      u.put(2, 8, "X      Y     Z", colors.orange); u.put(22, 8, "SEEN", colors.orange); u.put(29, 8, here and "FROM HERE" or "", colors.orange); u.put(w - 6, 8, "HIDE", colors.orange)
      if not pools[1] then u.put(2, 10, "No lava found yet. Miners mark it as they pass", colors.lightGray) end
      local fit = math.floor((h - 7) / 2) -- every other row, so that the buttons do not touch
      local at = u.list(#pools, fit, 9, h)
      for i = at + 1, math.min(#pools, at + fit) do
        local l, y = pools[i].l, 7 + 2 * (i - at)
        u.put(2, y, ("%-6d %-5d %d"):format(l.x, l.y, l.z)); u.put(22, y, short(l.n), colors.orange)
        if here then
          u.put(29, y, way(l.x - here[1], l.z - here[3]), colors.lightBlue)
        end
        u.big(w - 6, y, 5, 0, "x", i % 2 == 1 and colors.red or colors.brown, function() l.gone = true end)
      end
    elseif part == "RARE" then
      local all = rares()
      u.put(2, 8, "X      Y     Z", colors.orange); u.put(22, 8, "ORE", colors.orange); u.put(w - 6, 8, "MINED", colors.orange)
      if not all[1] then u.put(2, 10, "Nothing yet. A SCOUT turtle looks for Allthemodium", colors.lightGray) end
      local fit = math.floor((h - 7) / 2)
      local at = u.list(#all, fit, 9, h)
      for i = at + 1, math.min(#all, at + fit) do
        local v, y = all[i], 7 + 2 * (i - at)
        u.put(2, y, ("%-6d %-5d %d"):format(v.x, v.y, v.z)); u.put(22, y, (v.n .. " " .. v.name):sub(1, w - 30), colors.yellow)
        u.big(w - 6, y, 5, 0, "x", i % 2 == 1 and colors.red or colors.brown, function() v.gone = true end)
      end
    elseif part == "STORAGE" then
      if not store then
        u.put(2, 9, "No storage system connected.", colors.lightGray)
        u.put(2, 10, "Put an RS Bridge or ME Bridge (Advanced", colors.lightGray)
        u.put(2, 11, "Peripherals) against this computer, on your network", colors.lightGray)
      elseif not store.items then u.put(2, 9, ("Storage does not answer: " .. store.why):sub(1, w - 2), colors.red)
      else
        local cols, rows = w >= 70 and 2 or 1, h - 9
        local cw, fit = math.floor((w - 2) / cols), rows * cols
        local pages = math.max(1, math.ceil(#store.items / fit))
        local at = (u.here == "wall" and math.floor(os.clock() / 8) or stockPage) % pages
        u.put(2, 8, ("%s ITEMS, %s KINDS%s"):format(short(store.total), short(#store.items), store.size > 0 and (", %d%% FULL"):format(100 * store.used / store.size) or ""), colors.orange)
        for i = 1, math.min(fit, #store.items - at * fit) do
          local item = store.items[at * fit + i]
          local x, y = 2 + math.floor((i - 1) / rows) * cw, 9 + (i - 1) % rows
          u.put(x, y, item.name:sub(1, cw - 9)); u.put(x + cw - 8, y, short(item.count), colors.yellow)
        end
        if pages > 1 then u.big(w - 14, h, 14, 0, ("PAGE %d/%d >"):format(at + 1, pages), colors.blue, function() stockPage = at + 1 end) end
      end
    elseif part == "TURTLES" then
      u.put(2, 8, "TURTLE", colors.orange); u.put(14, 8, "X Y Z", colors.orange); u.put(31, 8, here and "FROM ME" or "", colors.orange)
      u.put(39, 8, "ITEMS", colors.orange); u.put(46, 8, "BUSY", colors.orange)
      local ids = {}
      for id in pairs(book.where) do ids[#ids + 1] = id end
      for id in pairs(crew) do if not book.where[id] then ids[#ids + 1] = id end end
      table.sort(ids)
      local fit = h - 8
      local at = u.list(#ids, fit, 9, h)
      for i = at + 1, math.min(#ids, at + fit) do
        local id = ids[i]
        local y, c, p, t = 8 + i - at, crew[id], book.where[id], track[id]
        local quiet = not c or os.clock() - c.at > (c.quiet or 60)
        u.put(2, y, (c and c.name or p.name):sub(1, 11), quiet and colors.red or colors.white)
        u.put(14, y, p and ((p.about and "~" or "") .. ("%d %d %d"):format(p.x, p.y, p.z)) or "unknown", p and colors.white or colors.lightGray)
        if p and here then u.put(31, y, p.away and "other" or way(p.x - here[1], p.z - here[3]), colors.lightBlue) end -- other dimension
        u.put(39, y, short(book.by[id] or 0), colors.yellow)
        if quiet then u.put(46, y, p and span((os.epoch("utc") - p.t) / 1000) or "gone", colors.red)
        elseif t and t.time > 0 then u.put(46, y, ("%d%%"):format(100 * t.busy / t.time), t.busy / t.time > 0.5 and colors.lime or colors.orange) end
      end
    else -- items per five minutes
      local slots, peak = {}, 0
      for i = 1, 12 do -- 12 is now
        local late, early = samples[#samples - (12 - i) * 5], samples[#samples - (13 - i) * 5]
        if late and not early and #samples - (12 - i) * 5 > 1 then early = samples[1] end
        slots[i] = late and early and late.total - early.total or 0
        peak = math.max(peak, slots[i])
      end
      local low, rows = h - 1, h - 10
      local cw = math.floor((w - 2) / 12)
      u.put(2, 8, "ITEMS EVERY 5 MINUTES", colors.orange); u.put(w - 12, 8, "best " .. short(peak), colors.lightGray)
      for i, k in ipairs(slots) do
        local x, tall = 2 + (i - 1) * cw, peak > 0 and math.ceil(k / peak * (rows - 1)) or 0
        for row = 0, tall - 1 do u.put(x, low - row, (" "):rep(cw - 1), nil, i == 12 and colors.lime or colors.green) end
        if k > 0 then u.put(x, low - tall, short(k):sub(1, cw)) end
      end
      u.put(2, h, "1 hour ago", colors.lightGray); u.put(w - 4, h, "now", colors.lightGray)
      if #samples < 3 then u.put(2, 11, "Filling up, give it a few minutes", colors.lightGray) end
    end
    u.show()
  end

  ---- FARM page: the field as it lies there, one square button per plot. ComputerCraft cannot show the pictures of the
  -- game's items, so the icons are small drawings: a shape for the kind of thing, and its color.
  -- 8 x 9 dots; c = its color, h = lighter, d = darker, others are fixed colors.
  local SHAPES = {
    ingot = "........|...hhhhh|..hhhhhc|.hhhhhcc|cccccccc|cccccccd|ccccccd.|........|........",
    gem = "..cccc..|.hhccdd.|hhhccddd|hhhccddd|.hhccdd.|.hhccdd.|..hccd..|..hccd..|...cc...",
    dust = "........|........|...hh...|..hhcc..|..hccc..|.hcchcc.|.ccccccd|hcchcccd|ccccccdd",
    block = "hhhhhhhh|hccccccd|hcchhccd|hccccccd|hcdcccc.|hccccdcd|hcccccc.|hchccccd|dddddddd",
    orb = "..hhhh..|.hhcccc.|hhcccccc|hccccccc|cccccccd|cccccccd|ccccccdd|.ccccdd.|..dddd..",
    mob = "hhhhhhhh|cccccccc|cccccccc|ckkcckkc|ckkcckkc|cccccccc|ccckkccc|cckkkkcc|cccccccc",
    wheat = "y..yy..y|yy.yy.yy|oy.oy.oy|yy.yy.yy|oy.oy.oy|.y.yy.y.|.gggggg.|..gggg..|..gggg..",
    carrot = ".....g.g|....ggg.|...gggg.|..oooog.|.ooooo..|.ooyoo..|.oooo...|ooo.....|oo......",
    potato = "........|..yyyy..|.yynnyy.|yynnnnnn|ynnnynnn|nnnnnnnn|nynnnnn.|.nnnnnn.|..nnnn..",
    beetroot = "..g..g..|...gg...|...gg...|.rprrrr.|rprrrrrr|rrrrrrrr|rrrrrrrr|.rrrrrr.|...rr...",
    melon = "gggggggg|glgglggl|glgglggl|glgglggl|glgglggl|glgglggl|glgglggl|glgglggl|gggggggg",
    pumpkin = "...gg...|...gg...|oooooooo|okkookko|okkookko|oooooooo|okkkkkko|ookkkkoo|oooooooo",
  }
  local TINTS = {} -- magic crops by color
  for color, list in pairs({
    white = "air ghast",
    lightGray = "iron stone aluminum armadillo limestone marble silicon silver skeleton tin nether_quartz certus_quartz sheep steel platinum iridium lead graphite invar nickel",
    yellow = "gold glowstone honey sulfur brass blaze electrum energized_steel refined_glowstone yellorium nether_star sky_steel end end_steel",
    orange = "fire copper bronze copper_alloy blazing_crystal conductive_alloy energetic_alloy allthemodium constantan",
    red = "redstone redstone_alloy ruby crimson_iron nether dye spirited_crystal chicken",
    brown = "dirt wood unexplored_wood rubber cow basalt soularium soulium netherite rabbit",
    lime = "inferium creeper slime experience peridot emerald uranium uraninite xychorium_gem vibrant_alloy",
    green = "earth nature turtle zombie kivi",
    cyan = "prismarine cyanite osmium pulsating_alloy menril vibranium zinc azure_silver breeze entro",
    lightBlue = "diamond ice water fish apatite niotic_crystal hop_graphite fluorite saltpeter",
    blue = "lapis_lazuli sapphire squid sky_stone",
    purple = "obsidian amethyst fluix enderman unobtainium refined_obsidian dragon_egg",
    magenta = "coral nitro_crystal", pink = "pig",
    black = "coal deepslate spider black_quartz darkstone wither_skeleton grains_of_infinity dark_steel compressed_iron",
  }) do for word in list:gmatch("%S+") do TINTS[word] = colors[color] end end
  local LIGHTER = { white = "white", lightGray = "white", yellow = "white", orange = "yellow", red = "pink", brown = "orange", lime = "yellow", green = "lime",
    cyan = "lightBlue", lightBlue = "white", blue = "lightBlue", purple = "magenta", magenta = "pink", pink = "white", black = "lightGray" }
  local DARKER = { white = "lightGray", lightGray = "cyan", yellow = "orange", orange = "brown", red = "brown", brown = "black", lime = "green", green = "black",
    cyan = "blue", lightBlue = "cyan", blue = "black", purple = "black", magenta = "purple", pink = "magenta", black = "black" }
  local icons = {}
  function farm.icon(crop) -- its dots, and what color each letter in them is; .c is the color of the crop
    if icons[crop] then return icons[crop][1], icons[crop][2] end
    local m = magic(crop)
    local mat, shape = m and m.mat or "", "orb"
    if CROPS[crop] then shape = crop
    elseif not m or mat == "" or mat:find("agglomeratio") then shape = "orb"
    elseif m.mob then shape = "mob"
    elseif mat:find("ingot") or mat:find("alloy") or mat:find("steel") or mat:find("brass") or mat:find("bronze") or mat:find("electrum") or mat:find("invar") or m.tier == 7 then shape = "ingot"
    elseif mat:find("gem") or mat:find("crystal") or mat:find("quartz") or mat:find("shard") or mat:find("fluix") or mat:find("nether_star") then shape = "gem"
    elseif mat:find("dust") or mat:find("silicon") or mat:find("grains") then shape = "dust"
    else shape = "block" end
    local main = ({ wheat = colors.yellow, carrot = colors.orange, potato = colors.brown, beetroot = colors.red, melon = colors.green, pumpkin = colors.orange })[crop]
      or m and TINTS[m.name] or colors.lime
    local tint = { c = main, k = colors.black, y = colors.yellow, o = colors.orange, g = colors.green, l = colors.lime, n = colors.brown, r = colors.red, p = colors.pink }
    for color in pairs(LIGHTER) do if colors[color] == main then tint.h, tint.d = colors[LIGHTER[color]], colors[DARKER[color]] end end
    local dots = {}
    for line in SHAPES[shape]:gmatch("[^|]+") do dots[#dots + 1] = line end
    icons[crop] = { dots, tint }
    return dots, tint
  end
  function farm.typing() return not typing and view.term == "FARM" and farm.open.term end
  local function center(text, width)
    text = text:sub(1, width)
    local left = math.floor((width - #text) / 2)
    return (" "):rep(left) .. text .. (" "):rep(width - #text - left)
  end

  local function drawCrops(u, title, all, choose) -- every crop as a tile; choose(crop)
    local w, h = u.w, u.h
    if u.free then u.put(2, 4, title .. (u.here == "term" and ", type to search: " .. farm.find:sub(-(w - #title - 32)) .. "_" or " GROWS:"), colors.orange) end
    local find = u.here == "term" and farm.find:lower():gsub("_", " ") or ""
    local list = search(cropList(), find, function(c) return c[1] end)
    if u.here == "term" and farm.find:lower():find("^[%w_%.%-]+:[%w_/%.%-]+$") then list = { { pretty(farm.find:lower()), farm.find:lower() } } end -- a seed of another mod
    local across, down = math.floor((w - 1) / 10), math.floor((h - 7) / 6)
    local fit = across * down
    local pages = math.max(1, math.ceil(#list / fit))
    farm.page = math.min(farm.page, pages - 1)
    if u.here == "term" then farm.first = list[1] and function() choose(list[1][2]) end end
    if not list[1] then
      u.put(2, 7, "I do not know that one. For another mod,", colors.lightGray)
      u.put(2, 8, "type its full seed id, like mod:rice_seeds", colors.lightGray)
    end
    for i = 1, math.min(fit, #list - farm.page * fit) do
      local c = list[farm.page * fit + i]
      local x, y = 2 + (i - 1) % across * 10, 5 + math.floor((i - 1) / across) * 6
      local back, front = all[c[2]] and colors.white or colors.gray, all[c[2]] and colors.black or colors.white
      u.box(x, y, 9, 5, back, function() choose(c[2]) end)
      u.icon(x + 2, y, 1, c[2], back)
      if c[3] then u.put(x + 7, y, "T" .. c[3], all[c[2]] and colors.gray or colors.lightGray, back) end
      local name, rest = c[1], ""
      if #name > 9 then
        local cut = name:sub(1, 10):match("^.*() ") or name:find(" ") or 10 -- break at a space
        name, rest = name:sub(1, cut - 1), name:sub(cut):gsub("^ ", "")
      end
      u.put(x, y + 3, center(name, 9), front, back); u.put(x, y + 4, center(rest, 9), front, back)
    end
    local function turn(by) return function() farm.page = (farm.page + by) % pages end end
    local go = pages > 1 and colors.blue or colors.gray
    u.row(h - 1, 2, { { "< BACK", go, turn(-1) }, { ("NEXT %d/%d >"):format(farm.page + 1, pages), go, turn(1) }, { "CANCEL", colors.red, function() farm.open[u.here] = nil end } })
    u.show()
  end

  local function drawFarm(name, screen)
    local u = page(name, screen, "FARM")
    local w, h, farms = u.w, u.h, {}
    for _, id in ipairs(sorted()) do if crew[id].crops then farms[#farms + 1] = id end end
    if not farms[1] then
      u.put(2, 6, "No farm turtle yet", colors.lightGray)
      u.put(2, 8, "Open a turtle, type: hive", colors.lightGray)
      u.put(2, 9, "and choose FARM or MAGIC FARM there", colors.lightGray)
      return u.show()
    end
    local id = farms[farm.at % #farms + 1]
    if farm.id ~= id then farm.id, farm.sel = id, {} end -- turtles may come and go
    local c = crew[id]
    local now, wanted, grow = words(c.crops), words(ores.farm[id] or c.crops), c.grow or {}
    if #wanted ~= #now then wanted = words(c.crops) end
    local picks, only = 0, nil
    for p in pairs(farm.sel) do if p > #now then farm.sel[p] = nil else picks, only = picks + 1, p end end
    local counts, kinds = {}, {} -- what grows on the chosen plots
    for p, crop in ipairs(wanted) do
      if picks == 0 or farm.sel[p] then
        if not counts[crop] then counts[crop] = 0; kinds[#kinds + 1] = crop end
        counts[crop] = counts[crop] + 1
      end
    end
    table.sort(kinds, function(p, q) if counts[p] ~= counts[q] then return counts[p] > counts[q] end return p < q end)
    local what = picks == 1 and "PLOT " .. only or picks > 1 and picks .. " PLOTS" or #now > 1 and "ALL PLOTS" or "THE PLOT"
    if farm.open[u.here] then
      return drawCrops(u, what, kinds[2] and {} or counts, function(crop)
        for p = 1, #wanted do if picks == 0 or farm.sel[p] then wanted[p] = crop end end
        ores.farm[id] = table.concat(wanted, " "); saveOres()
        rednet.send(id, { crops = ores.farm[id] }, PROTO)
        farm.open[u.here], farm.sel = nil, {}
      end)
    end
    if u.free then u.put(2, 4, (c.name .. ": " .. (c.state:gsub("^! ", ""))):sub(1, w - 15), c.state:sub(1, 1) == "!" and colors.red or colors.lime) end

    -- The grid: as large as it gets, beside 18 columns for the buttons. A character is 6 x 9 dots, so 3 x 2 of them are a square.
    local cols = math.max(1, c.cols or 1)
    local rows = math.ceil(#now / cols)
    local line = #now > 5 and (rows == 1 or cols == 1) -- a long line is folded, or its buttons would be tiny
    if line then cols, rows = 5, math.ceil(#now / 5) end
    local bh = math.floor((h - 3) / rows) - 1
    local slim = bh < 1 -- more than eight rows on a small screen: only a third of a row is left between them
    bh = math.max(1, bh)
    local bw = math.max(1, math.min(math.floor(1.5 * bh + 0.5), math.floor((w - 20) / cols) - 1))
    bh = math.min(bh, math.max(1, math.floor(bw / 1.5 + 0.5)))
    for p = 1, #now do
      local r = math.floor((p - 1) / cols)
      local x, y = 2 + (p - 1) % cols * (bw + 1), 5 + (line and r or rows - 1 - r) * (bh + (slim and 0 or 1)) -- seen from the turtle: far plots on top
      local on, crop, g = farm.sel[p], wanted[p], grow[p]
      local back, front = on and colors.white or colors.gray, on and colors.black or colors.white
      local _, tint = farm.icon(crop)
      local function press() farm.sel[p] = not farm.sel[p] or nil end
      if bh < 3 then
        local shade = tint.c == colors.black and colors.gray or tint.c -- black would not show on this page
        u.box(x, y, bw, bh, on and bh == 1 and colors.white or shade, press, slim)
        if not slim then
          local dark = shade == colors.gray or shade == colors.blue or shade == colors.brown or shade == colors.purple or shade == colors.green
          if bh == 2 then u.put(x, y + 1, center(pretty(crop), bw), front, back) else u.put(x, y, center(pretty(crop), bw), not on and dark and colors.white or colors.black, on and colors.white or shade) end
        end
      else
        u.box(x, y, bw, bh, back, press)
        local tall = bh >= 7 -- room for the percentage
        local space = bh - (tall and 2 or 1)
        local size = math.max(1, math.min(math.floor(bw / 4), math.floor(space / 3)))
        local high = space < 3 and 2 or 3 * size
        if bw >= 4 then u.icon(x + math.floor((bw - 4 * size) / 2), y + math.floor((space - high) / 2), size, crop, back, space < 3) end
        local full = now[p] ~= crop and bw or math.floor((g or 0) / 100 * bw + 0.5) -- the name fills up with green while the plot grows
        local text = center(pretty(crop), bw)
        u.put(x, y + bh - 1, text:sub(1, full), now[p] == crop and on and front or colors.white, now[p] ~= crop and colors.purple or on and back or colors.green)
        u.put(x + full, y + bh - 1, text:sub(full + 1), front, back)
        if tall then u.put(x, y + bh - 2, center(now[p] ~= crop and "changing" or g and g .. "%" or "", bw), front, back) end
      end
    end

    local px = 3 + cols * (bw + 1)
    local pw = w - px
    local function say(y, text, color) u.put(px, y, text:sub(1, pw), color) end
    local function legend(y, last) for i = 1, math.min(#kinds, last - y + 1) do
      local _, tint = farm.icon(kinds[i])
      u.put(px, y + i - 1, " ", nil, tint.c == colors.black and colors.gray or tint.c)
      u.put(px + 2, y + i - 1, (counts[kinds[i]] .. " " .. pretty(kinds[i])):sub(1, pw - 2), colors.white)
    end end
    local old = c.version and c.version ~= version
    say(5, what, colors.orange)
    if picks == 1 then
      say(6, pretty(wanted[only]), colors.white)
      if now[only] ~= wanted[only] then say(7, "was " .. pretty(now[only]), colors.magenta)
      else say(7, grow[only] and grow[only] .. "% grown" or "not measured yet", colors.lightGray) end
    elseif old or c.pond ~= "endless" then
      say(6, old and "Old version" or "WATER:", colors.orange); say(7, old and "on this turtle" or c.pond or "?", colors.orange)
    elseif picks > 1 or slim then legend(6, 7)
    else say(6, line and "Plot 1: top left" or "Turtle: lower left", colors.lightGray); say(7, "Tap plots to pick", colors.lightGray) end
    local function side(y, text, color, fn) u.big(px, y, pw, 2, text, color, fn) end
    side(9, picks == 0 and #now > 1 and "CHANGE ALL" or "CHANGE CROP", colors.green, function() farm.open[u.here], farm.find, farm.page = true, "", 0 end)
    if picks > 0 then side(12, "UNSELECT", colors.blue, function() farm.sel = {} end) end
    side(15, ores.seeds ~= false and "EXTRA SEEDS: KEEP" or "EXTRA SEEDS: THROW", ores.seeds ~= false and colors.cyan or colors.brown, function() ores.seeds = ores.seeds == false; forAll("seeds"); saveOres() end)
    if farms[2] then side(18, ("NEXT FARM %d/%d >"):format(farm.at % #farms + 1, #farms), colors.blue, function() farm.at = farm.at + 1 end) end
    if h > 24 then legend(21, h) end
    u.show()
  end

  local function drawAlerts(name, screen)
    local u = page(name, screen, "ALERTS")
    local w, h, y = u.w, u.h, 5
    u.put(2, y, "RIGHT NOW", colors.orange)
    for _, id in ipairs(sorted()) do
      local c = crew[id]
      local text = c.state:sub(1, 1) == "!" and c.state:sub(3) or os.clock() - c.at > (c.quiet or 60) and "no signal for " .. span(os.clock() - c.at)
        or c.job ~= "tank" and c.box and c.box >= 0.8 and ("storage chest %d%% full"):format(c.box * 100)
      if text and y < h - 6 then y = y + 1; u.put(2, y, (c.name .. ": " .. text):sub(1, w - 2), colors.red) end
    end
    if y == 5 then y = 6; u.put(2, y, "All good, nothing needs you", colors.lime) end
    y = y + 2
    u.put(2, y, "EARLIER", colors.orange)
    for _, a in ipairs(alerts) do
      y = y + 1
      if y > h - 3 then break end
      u.put(2, y, a.at, colors.lightGray); u.put(8, y, a.text:sub(1, w - 8))
    end
    u.row(h - 1, 2, { { "CLEAR LIST", colors.blue, function() alerts = {} end } })
    u.show()
  end

  local function drawSetup(name, screen)
    local u = page(name, screen, "SETUP")
    local w, h = u.w, u.h
    local wood, walls = {}, {}
    for i, k in ipairs(WOOD) do
      local on = has(ores.wood, k)
      wood[i] = { (on and "+" or "-") .. k, on and colors.green or colors.gray, function() toggleWood(k) end }
    end
    u.put(2, 5, "LUMBER brings logs, and:", colors.orange); u.row(7, 1, wood)
    for i = 1, #TABS - 1 do
      walls[i] = { TABS[i], view.wall == TABS[i] and colors.blue or colors.gray, function() view.wall, ores.wall = TABS[i], TABS[i]; saveOres() end }
    end
    u.put(2, 9, "THE WALL shows:", colors.orange); u.row(11, 1, walls)
    local old = outdated()
    u.row(14, 1, { { old == 0 and "TURTLES OK" or updating and "UPDATING..." or ("UPDATE %d OLD"):format(old), old > 0 and colors.orange or colors.gray, function()
      if old == 0 or updating then return end
      updating, sentAt, batch, doneAt = true, {}, {}, nil
      for id, c in pairs(crew) do if c.version and c.version ~= version then batch[id] = true end end
    end }, { look.asked and "CHECKING..." or "CHECK UPDATE", look.asked and colors.gray or colors.blue, function() look.asked = true end }, { ores.mute and "SOUND: OFF" or "SOUND: ON", ores.mute and colors.gray or colors.green, function() ores.mute = not ores.mute; saveOres() end } })
    local linked, alone = 0, {}
    for _, id in ipairs(sorted()) do
      local c = crew[id]
      if c.linked then linked = linked + 1 elseif c.job ~= "tank" and c.job ~= "none" then alone[#alone + 1] = c.name end
    end
    u.big(2, 17, w - 2, 1, ores.storage == false and "REFINED STORAGE: OFF, using chests and the tanker"
      or "REFINED STORAGE: ON" .. (alone[1] and ", no bridge at " .. table.concat(alone, ", ") or linked > 0 and ", no tanker needed" or ""),
      ores.storage == false and colors.gray or colors.green, function() ores.storage = ores.storage == false; forAll("storage"); saveOres() end)
    u.put(2, 19, "Automatic updates: " .. (fs.exists("hive.url") and "on" or "off") .. "   GPS: " .. (here and ("%d %d %d"):format(here[1], here[2], here[3]) or "not found"), colors.lightGray)
    local env = peripheral.find("environment_detector")
    if env then
      local ok, line = pcall(function()
        return (env.isThunder() and "Thunder" or env.isRaining() and "Rain" or "Clear") .. ", " .. env.getMoonName() .. ", "
          .. env.getBiome():gsub("^.*:", "") .. (env.isSlimeChunk() and ", slime chunk" or "")
      end)
      if ok and u.free then u.put(2, 4, line:sub(1, w - 17), colors.lightBlue) end
    end
    u.show()
  end

  local function drawAdd(name, screen)
    local u = page(name, screen, "ORES")
    local w, h = u.w, u.h
    u.put(2, 5, "ADD: ", colors.orange)
    u.put(7, 5, ((typing .. "_"):sub(-(w - 8)) .. (" "):rep(w)):sub(1, w - 8), colors.white, colors.gray)
    local verdict, message = check(typing)
    if typing == "" then message, verdict = "Type a name, or click one. Any version counts", "bad" end
    if verdict == "unknown" and sure == typing then message = "Not an ore I know. Press Enter again to add it" end
    u.put(2, 6, message:sub(1, w - 2), verdict == "ok" and colors.lime or verdict == "unknown" and colors.orange or colors.lightGray)
    local list, want, all = {}, normal((typing:gsub("%s+-?%d+", ""):gsub("%s+$", ""):gsub("%s+", "_"))), {}
    for n in pairs(KNOWN) do all[n] = true end
    for n in pairs(BAND) do if n ~= "other" then all[n] = true end end
    for n in pairs(ores.seen) do all[n] = true end
    for n in pairs(all) do if n:find(want, 1, true) then list[#list + 1] = n end end
    table.sort(list)
    local x, y = 2, 8
    for i, n in ipairs(list) do
      if x + #n + 2 > w then x, y = 2, y + 2 end
      if y > h - (ores.custom[1] and 6 or 4) then break end
      u.big(x, y, #n + 2, 0, n, i % 2 == 1 and colors.gray or colors.blue, function() typing, sure = n, nil end)
      x = x + #n + 3
    end
    if ores.custom[1] then
      u.put(2, h - 4, "Click to remove:", colors.orange)
      x = 19
      for i, word in ipairs(ores.custom) do
        local n = label(word)
        if x + #n + 2 > w then break end
        u.big(x, h - 4, #n + 2, 0, n, i % 2 == 1 and colors.red or colors.magenta, function() drop(n) end)
        x = x + #n + 3
      end
    end
    u.row(h - 1, 2, { { "ADD IT", verdict == "bad" and colors.gray or colors.green, submit }, { "CANCEL", colors.red, function() typing, sure = nil, nil end } })
    u.show()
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

  local DRAW = { TURTLES = drawTurtles, ORES = drawOres, FARM = drawFarm, STATS = drawStats, ALERTS = drawAlerts, SETUP = drawSetup }
  local function drawAll()
    local show = typing and drawAdd or DRAW[view.term]
    show("term", term.current())
    for _, m in ipairs({ peripheral.find("monitor") }) do
      local pick = 0.5 -- biggest text that still fits a page, worked out without touching the screen
      local now, w, h = m.getTextScale(), m.getSize()
      for _, s in ipairs({ 2, 1.5, 1 }) do
        if w * now / s >= 51 and h * now / s >= 19 then pick = s; break end
      end
      if pick ~= now then m.setTextScale(pick) end
      DRAW[view.wall](peripheral.getName(m), m)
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
      if not ok then
        if err == "Terminated" then error(err, 0) end
        term.setBackgroundColor(colors.black); term.setTextColor(colors.red); term.setCursorPos(1, 1); print("Screen error: " .. tostring(err))
      end
      local timer = os.startTimer(1)
      repeat local ev, id = os.pullEvent() until ev == "hive_draw" or (ev == "timer" and id == timer)
    end
  end
  local function listener()
    while true do
      local ev, a, b, c, d, distance = os.pullEvent()
      if ev == "modem_message" and type(d) == "table" and d.sProtocol == PROTO then away[c], near[c] = distance == nil, distance end -- comes just before its rednet_message
      if ev == "modem_message" and here and b == GPS and d == "PING" and distance then
        peripheral.call(a, "transmit", c, GPS, here)
      elseif ev == "rednet_message" and c == PROTO and type(b) == "table" and b.state then
        b.at = os.clock()
        local before = crew[a]
        local r = runs[a] or {}
        runs[a] = r
        if b.run and b.run ~= r.last then
          if not b.boss and ores.own[a] then ores.own[a].scan = nil end -- the job was typed in again
          if r[b.run] then twins[a] = { at = os.clock(), text = twins[a] and twins[a].text or b.name == before.name and "Two turtles named " .. b.name .. " share it" or before.name .. " and " .. b.name .. " share it" } end
          r[b.run], r.last = true, b.run
        end
        if twins[a] then
          if os.clock() - twins[a].at > 30 then twins[a] = nil
          else b.name, b.state = "ID " .. a, "! " .. twins[a].text .. ", replace one" end
        end
        local was = before and before.state:sub(1, 1) == "!" and before.state:gsub("%d+", "#")
        if b.state:sub(1, 1) == "!" then b.since = was and before.since or b.at
        elseif was and b.at - (before.since or b.at) > 180 then seen[a .. was] = nil end -- it really stood still and was helped: may be reported again. Short notes come back every round
        crew[a] = b
        follow(a, b)
        if b.got then count(a, b.got) end
        if b.lava then countLava(b.lava) end
        if type(b.rare) == "table" then
          countRare(a, b.rare)
          if b.state:find("^Done") and b.rare[1] then alert(a .. b.run .. b.state, b.name .. ": " .. b.state) end
        end
        if b.pos and not twins[a] then book.where[a] = { name = b.name, x = b.pos.x, y = b.pos.y, z = b.pos.z, about = b.pos.about, away = away[a] or nil, t = os.epoch("utc") } end
        if want[a] == b.order then want[a] = nil end
        if want[a] then rednet.send(a, { order = want[a] }, PROTO) end
        if type(b.edit) == "table" and type(b.edit.set) == "table" and (not b.boss or b.boss == os.getComputerID()) then
          adopt(a, b.edit.set); rednet.send(a, { took = b.edit.n }, PROTO)
        end
        if b.ores and b.ores ~= oresOf(a) then rednet.send(a, { ores = oresOf(a) }, PROTO) end
        if b.storage ~= nil and b.storage ~= pref(a, "storage") then rednet.send(a, { storage = pref(a, "storage") }, PROTO) end
        if b.scan ~= nil and b.scan ~= scans(a) then rednet.send(a, { scan = scans(a) }, PROTO) end
        if b.wood and b.wood ~= pref(a, "wood") then rednet.send(a, { wood = pref(a, "wood") }, PROTO) end
        if b.crops then
          if not b.boss or #words(ores.farm[a] or "") ~= #words(b.crops) then ores.farm[a] = nil end -- the job was typed in again
          local crops = ores.farm[a] ~= b.crops and ores.farm[a] or nil
          if crops or (b.seeds or false) ~= pref(a, "seeds") then rednet.send(a, { crops = crops, seeds = pref(a, "seeds") }, PROTO) end
        end
        if (b.need or b.cans) and b.home and not away[a] then -- ask the tankers
          for id, c in pairs(crew) do
            if c.job == "tank" and id ~= a then rednet.send(id, { call = { id = a, name = b.name, x = b.home.x, y = b.home.y, z = b.home.z, need = b.need or false, cans = b.cans } }, PROTO) end
          end
        end
        if b.job ~= "tank" and b.box and b.box >= 0.8 then alert(a .. "box", ("%s: storage chest %d%% full"):format(b.name, b.box * 100)) elseif b.box and b.box < 0.6 then seen[a .. "box"] = nil end
        if b.boss and b.boss ~= os.getComputerID() then b.state = "! Linked to another PC" end
        if updating and b.version and b.version ~= version then batch[a] = true end
        if updating and b.version ~= version and b.version and os.clock() - (sentAt[a] or -60) > 10 then
          sentAt[a] = os.clock(); rednet.send(a, { code = code }, PROTO)
          if not b.boss then sendAsCrew(a, { code = code }) end
        end
        if b.nogps then alert("nogps" .. tostring(away[a]), b.name .. " finds no GPS. See its screen") end
        if b.state:sub(1, 1) == "!" then
          local wait = 0 -- these mostly solve themselves: a tanker comes, the other turtle moves on, the GPS wakes up
          for _, t in ipairs({ "Needs fuel", "Blocked by", "No GPS signal", "Storage chest is full" }) do if b.state:find(t, 3, true) == 3 then wait = 90 end end
          alert(a .. b.state:gsub("%d+", "#"), b.name .. ": " .. b.state:sub(3), 1200, wait)
        end
        for _, f in ipairs(b.finds or {}) do alert(f, f) end
        for n in pairs(b.seen or {}) do if not ores.seen[n] then ores.seen[n] = true; saveOres() end end
      elseif ev == "rednet_message" and c == PROTO and type(b) == "table" and b.ask == "where" then -- hive find
        directory(a, b.build)
      elseif ev == "rednet_message" and c == PROTO and type(b) == "table" and (b.ask == "order" or b.ask == "forget") then -- buttons of hive find
        if ores.pockets[a] and b.ask == "order" and crew[b.id] and (b.order == "go" or b.order == "home") then order(b.id, b.order)
        elseif ores.pockets[a] and b.ask == "forget" and b.id then crew[b.id], book.where[b.id], want[b.id] = nil, nil, nil end -- comes back by itself when it is heard again
        directory(a, BUILD)
      elseif ev == "rednet_message" and c == PROTO and type(b) == "table" and b.ask == "mined" then
        for _, v in ipairs(rares()) do if v.id == b.id then v.gone = true end end
      elseif typing and (ev == "char" or ev == "paste") then
        typing = (typing .. a):sub(1, 40); os.queueEvent("hive_draw")
      elseif typing and ev == "key" and a == keys.backspace then
        typing = typing:sub(1, -2); os.queueEvent("hive_draw")
      elseif typing and ev == "key" and (a == keys.enter or a == keys.numPadEnter) then
        submit(); os.queueEvent("hive_draw")
      elseif farm.typing() and (ev == "char" or ev == "paste") then
        farm.find, farm.page = (farm.find .. a):sub(1, 40), 0; os.queueEvent("hive_draw")
      elseif farm.typing() and ev == "key" and a == keys.backspace then
        farm.find, farm.page = farm.find:sub(1, -2), 0; os.queueEvent("hive_draw")
      elseif farm.typing() and ev == "key" and (a == keys.enter or a == keys.numPadEnter) then
        if farm.find ~= "" and farm.first then farm.first() end
        os.queueEvent("hive_draw")
      elseif farm.typing() and (ev == "mouse_scroll" or ev == "key" and (a == keys.pageUp or a == keys.pageDown)) then
        farm.page = math.max(0, farm.page + (ev == "mouse_scroll" and a or a == keys.pageUp and -1 or 1)); os.queueEvent("hive_draw")
      elseif not typing and roll.on.term and (ev == "mouse_scroll" or ev == "key") then
        local r = roll.on.term
        local by = ev == "mouse_scroll" and a or ({ [keys.up] = -1, [keys.down] = 1, [keys.pageUp] = 1 - r.fit, [keys.pageDown] = r.fit - 1, [keys.home] = -r.max, [keys["end"]] = r.max })[a]
        if by then roll.to("term", r.at + by); os.queueEvent("hive_draw") end
      elseif ev == "monitor_touch" or ev == "mouse_click" then
        hint = nil
        for _, btn in ipairs(buttons[ev == "mouse_click" and "term" or a] or {}) do
          if b >= btn[1] and b <= btn[2] and c >= btn[3] and c <= btn[4] then btn[5](); os.queueEvent("hive_draw"); chime(6); break end
        end
      end
    end
  end
  local function fetcher() -- looks for a newer version every minute, and right away when CHECK UPDATE is pressed
    while true do
      local asked, said = look.asked, nil
      local link = asked and "https://raw.githubusercontent.com/KnottyCord/hive/main/hive.lua" -- the button also works without "hive url"
      if fs.exists("hive.url") then
        local f = fs.open("hive.url", "r"); link = f.readAll(); f.close()
      end
      if link and http then
        local answer, exact
        if asked then -- the plain link can be 5 minutes behind, GitHub's API is not. It allows 60 questions an hour, so only for the button
          local owner, repo, branch, path = link:gsub("%?.*", ""):gsub("/refs/heads/", "/"):match("^https://raw%.githubusercontent%.com/([^/]+)/([^/]+)/([^/]+)/(.+)$")
          if owner then
            answer = http.get(("https://api.github.com/repos/%s/%s/contents/%s?ref=%s"):format(owner, repo, path, branch), { Accept = "application/vnd.github.raw", ["User-Agent"] = "computercraft" })
            exact = answer ~= nil
          else exact = true end
        end
        answer = answer or http.get(link .. (link:find("?", 1, true) and "&" or "?") .. "t=" .. os.epoch("utc"))
        if answer then
          local text = answer.readAll() or ""; answer.close()
          local build = tonumber(text:match("local BUILD = (%d+)"))
          if build and build > BUILD and load(text, "=hive", "t", {}) then
            if asked then hint = ("Installing version %d..."):format(build); os.queueEvent("hive_draw") end
            while typing do sleep(1) end
            local out = fs.open("hive.new", "w"); out.write(text); out.close()
            local flag = fs.open("hive.push", "w"); flag.write("1"); flag.close()
            fs.delete(PROGRAM); fs.move("hive.new", PROGRAM)
            os.reboot()
          end
          said = (not build or build > BUILD) and "The download is broken, try again" or exact and ("v%d is the newest version"):format(BUILD) or "Nothing new yet, try in 5 minutes"
        end
      end
      if asked then
        hint, look.asked = said or http and "No answer from GitHub, try again" or "The server has HTTP turned off", nil
        os.queueEvent("hive_draw")
      end
      for _ = 1, 60 do if look.asked then break end sleep(1) end
      if said and hint == said then hint = nil end -- old news
    end
  end
  -- Where am I? Three GPS hosts leave two answers, mirrored in their plane. They hang in the sky, so it is the lower one.
  local function place(p, q, s) -- each { x, y, z, distance }
    local function sub(a, b) return { a[1] - b[1], a[2] - b[2], a[3] - b[3] } end
    local function dot(a, b) return a[1] * b[1] + a[2] * b[2] + a[3] * b[3] end
    local function mix(a, k, b) return { a[1] + k * b[1], a[2] + k * b[2], a[3] + k * b[3] } end
    local o, pq, ps = { 0, 0, 0 }, sub(q, p), sub(s, p)
    local d = math.sqrt(dot(pq, pq))
    if d < 1 then return end
    local ex = mix(o, 1 / d, pq)
    local i = dot(ex, ps)
    local ey = mix(ps, -i, ex)
    local j = math.sqrt(dot(ey, ey))
    if j < 1 then return end -- in one line
    ey = mix(o, 1 / j, ey)
    local ez = { ex[2] * ey[3] - ex[3] * ey[2], ex[3] * ey[1] - ex[1] * ey[3], ex[1] * ey[2] - ex[2] * ey[1] }
    local x = (p[4] ^ 2 - q[4] ^ 2 + d ^ 2) / (2 * d)
    local y = (p[4] ^ 2 - s[4] ^ 2 - x ^ 2 + (x - i) ^ 2 + j ^ 2) / (2 * j)
    local z = math.sqrt(math.max(0, p[4] ^ 2 - x ^ 2 - y ^ 2))
    if ez[2] > 0 then z = -z end
    local at, off = mix(mix(mix(p, x, ex), y, ey), z, ez), 0
    for n = 1, 3 do local whole = math.floor(at[n] + 0.5); off = math.max(off, math.abs(at[n] - whole)); at[n] = whole end
    return off < 0.2 and at or nil -- modems measure exactly, so anything else means a host with wrong coordinates
  end
  local function surveyor()
    while true do
      local modem = peripheral.find("modem", function(_, m) return m.isWireless() end)
      if modem then
        modem.open(GPS); modem.transmit(GPS, GPS, "PING")
        local hosts, known, side, timer = {}, {}, peripheral.getName(modem), os.startTimer(2)
        while true do
          local ev, id, channel, _, m, far = os.pullEvent()
          if ev == "timer" and id == timer then break end
          if ev == "modem_message" and id == side and channel == GPS and far and type(m) == "table" and tonumber(m[1]) and tonumber(m[2]) and tonumber(m[3]) then
            local k = table.concat({ m[1], m[2], m[3], far }, " ") -- we also hear every answer to every turtle: count each host once
            if not known[k] and #hosts < 16 then known[k] = true; hosts[#hosts + 1] = { m[1], m[2], m[3], far } end -- more hosts than that take too long to compare
          end
        end
        local at
        for a = 1, #hosts do for b = a + 1, #hosts do for c = b + 1, #hosts do if not at then
          at = place(hosts[a], hosts[b], hosts[c])
          for _, p in ipairs(at and hosts or {}) do -- a fourth one settles which of the two it is
            if at and math.abs(math.sqrt((p[1] - at[1]) ^ 2 + (p[2] - at[2]) ^ 2 + (p[3] - at[3]) ^ 2) - p[4]) > 0.1 then at = nil end
          end
        end end end end
        if at and not (here and here[1] == at[1] and here[2] == at[2] and here[3] == at[3]) then
          here = at
          local f = fs.open("hive.pos", "w"); f.write(textutils.serialize(at)); f.close()
          hint = ("My position: %d %d %d"):format(at[1], at[2], at[3])
        end
      end
      sleep(60)
    end
  end
  local function clerk() while true do sample(); sleep(60) end end
  local function stocker() -- Refined Storage or AE2 through a bridge from Advanced Peripherals
    while true do
      local bridge = peripheral.find("rs_bridge") or peripheral.find("me_bridge")
      if bridge then
        local ok, why = pcall(function()
          local list, whyNot = bridge.getItems()
          if not list then error(whyNot or "no answer", 0) end
          local items, total = {}, 0
          for _, i in pairs(list) do
            local text = (i.displayName or i.name):gsub("^%[(.*)%]$", "%1")
            if text:find("[\128-\255]") then text = i.name:gsub("^.*:", ""):gsub("_", " ") end -- letters a monitor cannot show
            items[#items + 1] = { name = text, count = i.count or 0 }; total = total + (i.count or 0)
          end
          table.sort(items, function(p, q) if p.count ~= q.count then return p.count > q.count end return p.name < q.name end)
          store = { items = items, total = total, used = bridge.getUsedItemStorage() or 0, size = bridge.getTotalItemStorage() or 0 }
        end)
        if not ok then if why == "Terminated" then error(why, 0) end store = { why = tostring(why) } end
      else store = nil end
      sleep(20)
    end
  end
  chime(12)
  local ok, err = pcall(parallel.waitForAny, painter, listener, fetcher, clerk, stocker, surveyor)
  if not ok and err ~= "Terminated" then -- keep looking for a repaired version, whatever went wrong
    term.setBackgroundColor(colors.black); term.clear(); term.setCursorPos(1, 1)
    print("The control room stopped: " .. tostring(err))
    print("Waiting for a repaired version. Hold Ctrl+T and type hive base to try again.")
    typing = nil
    fetcher()
  end
  term.setBackgroundColor(colors.black); term.setTextColor(colors.white); term.clear(); term.setCursorPos(1, 1)
  print("HIVE is stopped. You can type here now.\nTo start it again: hive base")
  return
end

---------------------------------------------------------------- TURTLES
local setup -- chosen on the turtle's own screen, just before it started again
if turtle and (not job or job == "setup") then
  local f = fs.open("hive.setup", "r")
  if f then setup = textutils.unserialize(f.readAll()); f.close() end
  if type(setup) == "table" and type(setup.args) == "table" then args = setup.args else setup = nil end
  job = setup and args[1] or fs.exists("hive.state") and "resume" or "none"
end
if job == "magic" then
  if not args[2] or tonumber(args[2]) then table.insert(args, 2, "inferium") end
  job, args[1] = "farm", "farm"
  args.magic = true -- so that "coal" or "nether" can only mean the mystical crop
end
if job == "scout" then -- a miner that looks instead of digs: same dock, same way home
  local rows, cols = (args[2] or "3x3"):lower():match("^(%d+)x(%d+)$")
  rows, cols = tonumber(rows or args[2]), tonumber(cols or rows and 1 or args[2])
  if not rows or not cols or rows < 1 or cols < 1 or rows > 50 or cols > 50 then error("Usage: hive scout 5x5 x y z  (chunks ahead x chunks to the right, and the F3 position of my dock)", 0) end
  local x, y, z = tonumber(args[3]), tonumber(args[4]), tonumber(args[5])
  if args[3] and not (x and y and z) then error("The position of my dock is three numbers, like 120 253 -340", 0) end
  job, args = "mine", { "mine", tostring(16 * cols), "10", tostring(16 * rows), "all", scout = { rows, cols }, dock = x and { x = math.floor(x), y = math.floor(y), z = math.floor(z) } or nil }
end
if job == "gps" then
  local x, y, z = tonumber(args[2]), tonumber(args[3]), tonumber(args[4])
  if not (x and y and z) then error("Usage: hive gps x y z  (the F3 position of my dock, like 120 253 -340)", 0) end
  args = { "gps", dock = { x = math.floor(x), y = math.floor(y), z = math.floor(z) } }
end
if job ~= "gps" and job ~= "tree" and job ~= "mine" and job ~= "farm" and job ~= "ranch" and job ~= "tank" and job ~= "resume" and job ~= "none" then
  print("Usage:\n hive (on a turtle)\n hive base\n hive farm crop [plots]\n hive magic crop [plots]\n hive ranch animal [size] [keep]\n hive tank\n hive tree [trees]\n hive mine [width] [depth] [length] [shift N] [all] [scan]\n hive scout chunks [x y z]\n hive gps x y z (builds a GPS, x y z is my dock)")
  return
end
if not turtle then error("This job needs a turtle", 0) end
-- From here on the screen belongs to panel(). Problems are remembered for it, also over a restart.
local ui = { trouble = {}, near = {}, answers = {} } -- stuck: waiting for a person after an error; redock: somebody put us back on the dock
if fs.exists("hive.log") then
  local f = fs.open("hive.log", "r"); ui.trouble = textutils.unserialize(f.readAll()) or {}; f.close()
end
function ui.complain(text)
  local n = 1
  for i, p in ipairs(ui.trouble) do if p.text == text then n = p.n + 1; table.remove(ui.trouble, i); break end end
  table.insert(ui.trouble, 1, { at = os.date("%H:%M"), text = text, n = n }); ui.trouble[21] = nil
  local f = fs.open("hive.log", "w"); f.write(textutils.serialize(ui.trouble)); f.close()
end

---------------------------------------------------------------- THE INFUSION ALTAR AND THE STORAGE NETWORK
local TIERS = { "inferium", "prudentium", "tertium", "imperium", "supremium" }
local INFERIUM, ACCEL, ALTAR, PEDESTAL = MA .. "inferium_seeds", MA .. "inferium_growth_accelerator", MA .. "infusion_altar", MA .. "infusion_pedestal"
local ESSENCE = { [6] = "mysticalagradditions:insanium_essence", [7] = "mysticalagradditions:insanium_block" }
for t, name in ipairs(TIERS) do ESSENCE[t] = MA .. name .. "_essence" end
local FERTILIZERS = { MA .. "mystical_fertilizer", MA .. "fertilized_essence" }
local function cruxOf(m) -- tiers 6 and 7 only grow with their own block under the farmland
  return m.tier == 6 and "mysticalagradditions:" .. m.name .. "_crux" or m.tier == 7 and "kubejs:magical_soil" or nil
end
local function farmlandOf(m) -- essence worth putting on the soil: +10% harvest up to tier 4; inferium itself just gives more on better soil
  local tier = m.name == "inferium" and 3 or m.tier
  return tier <= 4 and tier or nil
end

---------------------------------------------------------------- THE TURTLE'S OWN SCREEN
-- 39 x 13 characters on every turtle. Normal ones only get keys, so everything works with arrows, Enter and Backspace;
-- advanced ones may click too. A page is a function that lists its rows afresh for every drawing.
-- It stands up here because the game allows 200 local variables in use at once, enclosing functions included: from here
-- few are in reach. What it needs from the turtle comes in through ui.
local function panel()
  local st, fuel, save, store = ui.st, ui.fuel, ui.save, ui.store
  local real = term.current()
  local w, h = real.getSize()
  local t = window.create(real, 1, 1, w, h, false) -- drawn hidden, so it does not flicker
  local stack, clicks = {}, {}
  local function open(build) stack[#stack + 1] = { build = build, at = 1, top = 1, text = "" } end
  local function close() if stack[2] then stack[#stack] = nil end end
  local function home() while stack[2] do stack[#stack] = nil end stack[1].at = 1 end
  local function put(x, y, text, fg, bg)
    t.setCursorPos(x, y); t.setTextColor(fg or colors.white); t.setBackgroundColor(bg or colors.black)
    t.write(tostring(text):sub(1, math.max(0, w - x + 1)))
  end
  local function wrap(text, width)
    local lines = {}
    while #text > width do
      local cut = text:sub(1, width + 1):match("^.*() ") or width + 1 -- break at a space
      lines[#lines + 1] = text:sub(1, cut - 1); text = text:sub(cut):gsub("^ ", "")
    end
    lines[#lines + 1] = text
    return lines
  end

  -- kinds of rows
  local function button(text, go, color) return { text = text, go = go, color = color } end
  local function choice(text, value, set) return { text = text, value = value, set = set, go = function() set(1) end } end
  local function switch(text, on, set, yes, no) return choice(text, on and (yes or "yes") or no or "no", function() set(not on) end) end
  local function number(text, t, key, low, high) -- arrows, or type the digits
    local function set(n) t[key] = math.max(low, math.min(high, n)) end
    return { text = text, value = t[key], number = true, set = function(step) set(t[key] + step) end, write = function(typed) set(tonumber(typed) or low) end }
  end

  ---- What can be configured. A draft holds the choices until they are saved.
  local JOB = {
    { "farm", "FARM", "wheat, carrots, melons...", "Farm-", "a diamond hoe, seeds, 2 water buckets, torches and dirt" },
    { "magic", "MAGIC FARM", "Mystical Agriculture", "Magic-", "a diamond hoe, 2 water buckets, torches, dirt. Best with an RS Bridge" },
    { "tree", "LUMBER", "cuts and replants trees", "Lumber-", "saplings" },
    { "mine", "MINER", "digs for the ores you pick", "Miner-", "an empty bucket, to fetch lava" },
    { "scout", "SCOUT", "finds Allthemodium", "Scout-", "a Geo Scanner, and a Chunk Controller to keep my chunk loaded. Put me in the Mining Dimension" },
    { "ranch", "RANCH", "breeds animals", "Ranch-", "the food of the animals, and a closed pen 2 blocks ahead" },
    { "tank", "TANKER", "brings fuel to the others", "Tanker-", "lava or coal in the chest behind me" },
    { "gps", "GPS BUILDER", "for a world without GPS", nil, "4 computers, 4 modems (Ender is best), a disk drive, a floppy disk and open sky" },
  }
  local function info(job) for _, j in ipairs(JOB) do if j[1] == job then return j end end end
  local function kind() return store.magic() and "magic" or st.scout and "scout" or st.job end
  local function draft(job, same)
    local d = { job = job, same = same, name = os.getComputerLabel() or "", plots = {}, crop = job == "magic" and INFERIUM or "wheat", rows = 1, cols = 1, seeds = true,
      storage = st.storage ~= false, animal = "cow", pen = 5, adults = 8, trees = 8, wood = "saplings", width = 16, depth = 20, length = 64, shift = 0, all = false, scan = false,
      ores = "iron copper coal diamond", far = 3, wide = 3, place = "" }
    if not same then
      if job == "gps" then d.place = st.dock and ("%d %d %d"):format(st.dock.x, st.dock.y, st.dock.z) or "" -- it keeps its name: this job is only for a while
      elseif d.name == "" or d.name:find("^%a+%-%d+$") then d.name = info(job)[4] .. os.getComputerID() end -- a name you chose stays
      return d
    end
    d.seeds, d.wood, d.ores, d.animal = st.seeds ~= false, st.wood, st.ores, st.crop
    if st.job == "farm" then
      local list = words(st.crops)
      d.rows, d.cols = (st.plots or { st.size, 1 })[1], (st.plots or { st.size, 1 })[2]
      d.crop = list[1]
      for p, crop in ipairs(list) do d.plots[math.floor((p - 1) / d.cols) * 100 + (p - 1) % d.cols] = crop end
    elseif st.job == "ranch" then d.pen, d.adults = st.size, st.keepers
    elseif st.job == "tree" then d.trees = st.size
    elseif st.scout then d.far, d.wide, d.place = st.scout[1], st.scout[2], st.dock and ("%d %d %d"):format(st.dock.x, st.dock.y, st.dock.z) or ""
    elseif st.job == "gps" then d.place = ("%d %d %d"):format(st.dock.x, st.dock.y, st.dock.z)
    elseif st.job == "mine" then d.width, d.depth, d.length, d.shift, d.all, d.scan = st.size, st.depth or -st.level, st.length, st.shift, st.all or false, st.scan or false end
    return d
  end
  local function cropsOf(d)
    local list = {}
    for r = 0, d.rows - 1 do for c = 0, d.cols - 1 do list[#list + 1] = d.plots[r * 100 + c] or d.crop end end
    return list
  end
  local function shape(d) -- what cannot change while it works: these are the words of the typed command
    if d.job == "farm" or d.job == "magic" then return { d.rows .. "x" .. d.cols }
    elseif d.job == "scout" then return { d.far .. "x" .. d.wide, table.unpack(words(d.place)) }
    elseif d.job == "gps" then return words(d.place)
    elseif d.job == "tree" then return { tostring(d.trees) }
    elseif d.job == "ranch" then return { d.animal, tostring(d.pen), tostring(d.adults) }
    elseif d.job == "mine" then
      local list = { tostring(d.width), tostring(d.depth), tostring(d.length), "shift", tostring(d.shift) }
      if d.all then list[#list + 1] = "all" end
      if d.scan then list[#list + 1] = "scan" end
      return list
    end
    return {}
  end
  local function live(d) -- what can
    local farm = d.job == "farm" or d.job == "magic"
    local set = { storage = d.storage, wood = d.job == "tree" and d.wood or nil, ores = d.job == "mine" and d.ores or nil }
    if farm then set.crops, set.seeds = table.concat(cropsOf(d), " "), d.seeds end
    return set
  end
  local function apply(d)
    if d.name ~= "" then os.setComputerLabel(d.name) end
    local set, args = live(d), shape(d)
    if d.same and table.concat(args, " ") == table.concat(shape(draft(d.job, true)), " ") then
      local changed = st.edit and st.edit.set or {}
      for k, v in pairs(set) do
        if k == "storage" and v ~= (st.storage ~= false) or k == "seeds" and v ~= (st.seeds ~= false) or k ~= "storage" and k ~= "seeds" and v ~= st[k] then
          changed[k], st[k] = v, v
          if k == "crops" then st.full, st.grow, st.fresh = false, nil, true end
          if k == "storage" and not v then st.linked = nil end
        end
      end
      if next(changed) then st.edit = { n = math.random(1, 1e9), set = changed } end -- the control room has to agree, see handle()
      save()
    elseif not ui.pending() then
      if d.job == "mine" then set.scan = d.scan end
      if set.crops then table.insert(args, 1, (set.crops:gsub(" ", ","))) end
      table.insert(args, 1, d.job == "magic" and "farm" or d.job)
      ui.setup({ args = args, set = set, same = d.same, quiet = d.quiet, order = d.order or d.same and st.order or "go" })
    end
    home()
  end

  ---- Pages
  local function write(title, get, set, hint) -- one line of text
    open(function(me)
      if not me.ready then me.ready, me.text = true, get() end
      return { title = title, typing = true, foot = "Type, then Enter", rows = { button("OK", function() set(me.text); close() end) }, head = hint }
    end)
  end
  local function crops(magicOnly, set)
    local list = cropList(magicOnly)
    for _, c in ipairs(list) do if c[3] then c[1] = ("%s  (magic, tier %d)"):format(c[1], c[3]) end end
    open(function(me)
      local rows, find = {}, me.text:lower():gsub("_", " ")
      for _, c in ipairs(search(list, find, function(c) return c[1] end)) do rows[#rows + 1] = button(c[1], function() set(c[2]); close() end) end
      local id = me.text:lower()
      if not magicOnly and id:find("^[%w_%.%-]+:[%w_/%.%-]+$") then rows[#rows + 1] = button("Use the seed " .. id, function() set(id); close() end) end
      return { title = "WHICH CROP?", typing = true, foot = "Type to search. Enter: choose", rows = rows,
        head = not rows[1] and { "Not in my list. For another mod, type", "its full seed id, like mod:rice_seeds" } or nil }
    end)
  end
  local function plots(d)
    open(function()
      local rows = {}
      for r = 0, d.rows - 1 do for c = 0, d.cols - 1 do
        local key = r * 100 + c
        rows[#rows + 1] = { text = ("Plot %d ahead, %d right"):format(r + 1, c + 1), value = pretty(d.plots[key] or d.crop), go = function() crops(d.job == "magic", function(word) d.plots[key] = word end) end }
      end end
      return { title = "CROP OF EVERY PLOT", rows = rows, foot = "Enter: change   Backspace: back" }
    end)
  end
  local function oresPage(d)
    local all, list = {}, {}
    for _, o in ipairs(ORES) do all[o] = true end
    for o in pairs(KNOWN) do all[o] = true end
    for o in pairs(st.seen) do all[o] = true end
    for word in d.ores:gmatch("%S+") do all[label(word)] = true end
    for o in pairs(all) do list[#list + 1] = o end
    local function chosen(name) for word in d.ores:gmatch("%S+") do if label(word) == name then return word end end end
    table.sort(list, function(p, q) -- chosen ones first
      local a, b = chosen(p) ~= nil, chosen(q) ~= nil
      if a ~= b then return a end
      return p < q
    end)
    local function flip(name, word)
      local had, out = chosen(name), {}
      for o in d.ores:gmatch("%S+") do if o ~= had then out[#out + 1] = o end end
      if not had then out[#out + 1] = word end
      d.ores = table.concat(out, " ")
    end
    open(function(me)
      local rows, find = {}, normal((me.text:gsub("%s+-?%d+", ""):gsub("%s+$", ""):gsub("%s+", "_")))
      local function called(o) return o == "quartz" and "nether_quartz" or o end
      for _, o in ipairs(search(list, find, called)) do
        rows[#rows + 1] = button((chosen(o) and "[x] " or "[ ] ") .. (o == "other" and "every other ore" or pretty(called(o))), function()
          local _, _, _, lo, hi = checkOre(o, st.seen)
          flip(o, not BAND[o] and lo and ("%s@%d@%d"):format(o, lo, hi) or o)
          if me.text ~= "" then me.text, me.at = "", 1 end
        end)
      end
      local verdict, message, name, lo, hi = checkOre(me.text, st.seen)
      if me.text ~= "" and verdict ~= "bad" and (not all[name] or me.text:find("%d")) then
        table.insert(rows, 1, button(("Add %s%s"):format(name, lo and (", Y %d to %d"):format(lo, hi) or ""), function()
          if chosen(name) then flip(name) end
          flip(name, lo and ("%s@%d@%d"):format(name, lo, hi) or name)
          if not all[name] then all[name] = true; table.insert(list, 1, name) end
          me.text = ""
        end))
      end
      return { title = "WHICH ORES?", typing = true, rows = rows, foot = "Type to search. Enter: on/off",
        head = not rows[1] and { message } or nil }
    end)
  end
  local function start(d) -- last page before a new job begins
    open(function()
      local j = info(d.job)
      local head = wrap("Storage chest BEHIND me, fuel chest ON TOP, free space ahead and to my right.", w - 2)
      for _, line in ipairs(wrap("Give me " .. j[5] .. (d.job == "mine" and d.scan and ", and a Geo Scanner" or "") .. ".", w - 2)) do head[#head + 1] = line end
      for _, line in ipairs(d.job == "tank" and {} or wrap(d.storage and "An RS Bridge UNDER me lets me get all this from Refined Storage." or "Refined Storage is off for me.", w - 2)) do head[#head + 1] = line end
      if not rednet.isOpen() then head[#head + 1] = "! I have no wireless or ender modem" end
      if d.job == "gps" and d.place == "" then return { title = "WHERE IS MY DOCK?", head = { "I cannot find that out without a GPS.", "Go back and type it in." }, rows = { button("BACK", close) } } end
      return { title = "BEFORE I START", head = head, rows = { button("START", function() apply(d) end), button("BACK", close) } }
    end)
  end
  local function settings(d)
    open(function()
      local rows = {}
      local function add(r) rows[#rows + 1] = r end
      if d.job == "farm" or d.job == "magic" then
        local list, mixed = cropsOf(d), false
        local function most(n) return math.max(math.floor(25 / n), n <= 10 and 10 or 1) end -- up to 10x10, or a line of 25
        for _, c in ipairs(list) do mixed = mixed or c ~= list[1] end
        add({ text = "Crop", value = mixed and "mixed" or pretty(list[1]), go = function() crops(d.job == "magic", function(word) d.crop, d.plots = word, {} end) end })
        add(number("Plots ahead (9x9 each)", d, "rows", 1, most(d.cols)))
        add(number("Plots to the right", d, "cols", 1, most(d.rows)))
        if list[2] then add(button("Another crop per plot...", function() plots(d) end)) end
        add(switch("Extra seeds", d.seeds, function(v) d.seeds = v end, "keep", "throw away"))
      elseif d.job == "tree" then
        add(number("Trees", d, "trees", 1, 64))
        for _, k in ipairs(WOOD) do
          add(switch("Bring home " .. (k == "other" and "other things" or k), has(d.wood, k), function(on)
            local list = {}
            for _, o in ipairs(WOOD) do if o == k and on or o ~= k and has(d.wood, o) then list[#list + 1] = o end end
            d.wood = table.concat(list, " ")
          end))
        end
      elseif d.job == "mine" then
        add({ text = "Ores", value = #words(d.ores) .. " chosen", go = function() oresPage(d) end })
        add(number("Blocks wide, to the right", d, "width", 1, 200))
        add(number("Blocks long, ahead", d, "length", 1, 1000))
        add(number("Dig from this far below me", d, "depth", 0, 380))
        add(number("Begin further to the right", d, "shift", -200, 200))
        add(switch("Search", d.all, function(v) d.all = v end, "every height", "best heights"))
        add(switch("Geo Scanner", d.scan, function(v) d.scan = v end, "use it", "none"))
      elseif d.job == "scout" or d.job == "gps" then
        if d.job == "scout" then
          add(number("Chunks ahead", d, "far", 1, 50))
          add(number("Chunks to the right", d, "wide", 1, 50))
        end
        add({ text = "My dock is at", value = d.place == "" and (d.job == "gps" and "type it in" or "ask the GPS") or d.place, go = function()
          write("WHERE IS MY DOCK?", function() return d.place end, function(s)
            local x, y, z = s:match("^%D-(%-?%d+)[%s,/]+(%-?%d+)[%s,/]+(%-?%d+)%s*$")
            d.place = x and x .. " " .. y .. " " .. z or ""
          end, { "Look at me, press F3, read Targeted", "Block. Type it like 120 253 -340" })
        end })
      elseif d.job == "ranch" then
        local animals = { "cow", "sheep", "pig", "chicken", "goat" }
        add(choice("Animal", d.animal, function(step)
          for i, a in ipairs(animals) do if a == d.animal then d.animal = animals[(i - 1 + step) % #animals + 1]; return end end
        end))
        add(number("Pen, blocks on each side", d, "pen", 2, 16))
        add(number("Adults to keep", d, "adults", 2, 100))
      end
      add(switch("Refined Storage", d.storage, function(v) d.storage = v end, "on", "off"))
      add({ text = "Name", value = d.name, go = function()
        write("MY NAME", function() return d.name end, function(s) s = s:gsub("^%s+", ""):gsub("%s+$", ""); if s ~= "" then d.name = s end end)
      end })
      add(d.same and button("SAVE", function() apply(d) end, colors.lime) or button("NEXT", function() start(d) end, colors.lime))
      return { title = info(d.job)[2] .. (d.same and " SETTINGS" or ": NEW JOB"), rows = rows, foot = "Left/Right or digits: change" }
    end)
  end
  local function jobs()
    open(function()
      local rows = {}
      for _, j in ipairs(JOB) do rows[#rows + 1] = { text = j[2], value = j[3], go = function() settings(draft(j[1])) end } end
      return { title = "WHAT SHOULD I DO?", rows = rows, foot = st.job == "none" and "Up/Down, then Enter" or "Forgets the old job. Backspace: back" }
    end)
  end
  local OWN = { name = true, place = true, shift = true, same = true, job = true } -- never copied: they belong to one turtle and its dock
  function ui.take(new, quiet) -- quiet: the control room did it, no need to tell it; another turtle sends us its settings; returns what to tell it
    local same = kind() == new.job
    if not info(new.job) or new.job == "gps" or not same and st.job ~= "none" then return "has another job" end
    if not ui.ready or ui.pending() then return "busy, try later" end
    local d = draft(new.job, same)
    for k, v in pairs(new) do if not OWN[k] and type(v) == type(d[k]) then d[k] = v end end
    d.quiet = quiet
    if not same then d.order = "home" end -- a new job from afar: nobody checked its dock, so it waits for START or GO
    apply(d)
    return "done"
  end
  local function copies() -- our settings for other turtles, picked from those we hear
    local ids, shown, picked, sent = {}, {}, {}, nil -- a row never moves while the page is open: newcomers go to the end
    open(function(me)
      if ui.pending() then return { title = "COPY MY SETTINGS TO", head = { "Wait until I am home and have my own", "new settings." }, rows = { button("BACK", close) } } end
      local rows, new, chosen = {}, {}, 0
      for id, c in pairs(ui.near) do
        if not shown[id] and (c.kind == kind() or c.kind == "none") and not (c.boss and st.base and c.boss ~= st.base) and os.clock() - c.at < 30 then shown[id] = true; new[#new + 1] = id end
      end
      table.sort(new)
      for _, id in ipairs(new) do ids[#ids + 1] = id end
      for _ in pairs(picked) do chosen = chosen + 1 end
      if sent and os.clock() - sent.last >= 2 and os.clock() - sent.at < 20 then -- again until it answers: it may be asking the GPS just now
        sent.last = os.clock()
        for id in pairs(sent.to) do if not ui.answers[id] then rednet.send(id, { copy = sent.set, n = ui.answers.n, boss = st.base }, PROTO) end end
      end
      if ids[1] then
        rows[1] = button(("SEND TO %d TURTLE%s"):format(chosen, chosen == 1 and "" or "S"), function()
          if chosen == 0 then return end
          ui.answers = { n = math.random(1, 1e9) }
          sent = { at = os.clock(), last = -9, set = draft(kind(), true), to = {} }
          for id in pairs(picked) do sent.to[id] = true end
        end, chosen > 0 and colors.lime or colors.gray)
        rows[2] = button((chosen == #ids and "[x]" or "[ ]") .. " ALL OF THEM", function() for _, id in ipairs(ids) do picked[id] = chosen < #ids or nil end end)
        if not me.ready then me.ready, me.at = true, 2 end
      end
      for _, id in ipairs(ids) do
        rows[#rows + 1] = { text = (picked[id] and "[x] " or "[ ] ") .. ui.near[id].name, go = function() picked[id] = not picked[id] or nil end,
          value = sent and sent.to[id] and (ui.answers[id] or os.clock() - sent.at < 20 and "sending" or "no answer") or ui.near[id].kind == "none" and "no job yet" or nil }
      end
      return { title = "COPY MY SETTINGS TO", rows = rows, foot = "Enter: on/off   Backspace: back",
        head = not rednet.isOpen() and { "! I have no wireless or ender modem" } or not ids[1] and { "I hear no turtle with my job, and none", "without a job. Wait a few seconds." }
          or { "Each one keeps its name and place" .. (st.job == "mine" and not st.scout and "," or ""), st.job == "mine" and not st.scout and "and how far to the right it begins." or nil } }
    end)
  end
  local function problems()
    open(function()
      local rows = {}
      for _, p in ipairs(ui.trouble) do
        for i, line in ipairs(wrap(p.text .. (p.n > 1 and (" (%d times)"):format(p.n) or ""), w - 8)) do rows[#rows + 1] = { text = (i == 1 and p.at or "     ") .. " " .. line } end
      end
      if rows[1] then rows[#rows + 1] = button("CLEAR THIS LIST", function() ui.trouble = {}; fs.delete("hive.log"); close() end) end
      return { title = "PROBLEMS, NEWEST FIRST", rows = rows, head = not rows[1] and { "Nothing went wrong so far" } or nil, foot = "Backspace: back" }
    end)
  end
  local function items()
    open(function()
      local rows = {}
      for n, k in pairs(st.got) do rows[#rows + 1] = { text = n, value = k } end
      table.sort(rows, function(p, q) if p.value ~= q.value then return p.value > q.value end return p.text < q.text end)
      return { title = "BROUGHT HOME", rows = rows, head = not rows[1] and { "Nothing yet" } or nil, foot = "Backspace: back" }
    end)
  end
  local function rares()
    open(function()
      local rows = {}
      for _, v in ipairs(ui.rare) do rows[#rows + 1] = { text = ("%d %d %d"):format(v.x, v.y, v.z), value = v.n .. " " .. v.name } end
      return { title = "RARE ORES, X Y Z", rows = rows, head = not rows[1] and { "Nothing found yet" } or nil, foot = "Backspace: back" }
    end)
  end
  open(function()
    local state = ui.state()
    local bad = state:sub(1, 1) == "!"
    local head, rows = {}, {}
    local lines = wrap(bad and state:sub(3) or type(ui.pending()) == "table" and "Coming home for the new settings" or state, w - 2)
    for i = 1, 3 do head[i] = lines[i] and { lines[i], bad and colors.white or colors.lime, bad and colors.red or nil } or i == 3 and "" or nil end
    if st.job == "none" then
      return { title = os.getComputerLabel() or "HIVE TURTLE", head = { "Hello! I have no job yet." }, rows = { button("CHOOSE MY JOB", jobs) }, foot = "Enter: choose" }
    end
    while #head < 3 do head[#head + 1] = "" end
    local f = fuel()
    head[#head + 1] = { ("Fuel %s"):format(f == math.huge and "unlimited" or f), f < 1000 and colors.orange or nil, nil, math.min(1, f / 5000) }
    if st.box then head[#head + 1] = { ("Chest %d%% full"):format(st.box * 100), st.box >= 0.8 and colors.orange or nil, nil, st.box } end
    local function side(n, plus, minus) return ("%d %s"):format(math.abs(n), n < 0 and minus or plus) end
    head[#head + 1] = st.a == 0 and st.b == 0 and st.y == 0 and "On my dock" or
      ("%s, %s, %s"):format(side(st.a, "ahead", "behind"), side(st.b, "right", "left"), side(st.y, "up", "down"))
    if state:find("^! Lost") or state:find("^! No GPS") then rows[1] = button("I AM ON MY DOCK NOW", function() ui.redock = true end)
    elseif ui.stuck then rows[1] = button("TRY AGAIN", function() ui.stuck = false end) end
    rows[#rows + 1] = st.order == "go" and button("STOP AND COME HOME", function() st.order = "home"; save() end) or button("START WORKING", function() st.order = "go"; save() end)
    if st.scout then rows[#rows + 1] = button(("RARE ORES (%d)"):format(#ui.rare), rares) end
    rows[#rows + 1] = button("SETTINGS", function() settings(draft(kind(), true)) end)
    if st.job ~= "gps" then rows[#rows + 1] = button("COPY TO OTHER TURTLES", copies) end
    rows[#rows + 1] = button("PROBLEMS" .. (ui.trouble[1] and " (" .. #ui.trouble .. ")" or ""), problems)
    rows[#rows + 1] = button("BROUGHT HOME", items)
    if st.nogps and st.job ~= "gps" then rows[#rows + 1] = button("BUILD A GPS HERE", function() settings(draft("gps")) end, colors.lime) end
    rows[#rows + 1] = button("CHANGE JOB", jobs)
    return { title = (os.getComputerLabel() or "") .. "  " .. (info(kind()) or { "", "" })[2], head = head, rows = rows, foot = "Up/Down, Enter.  Hold Ctrl+T: quit" }
  end)
  if st.job == "none" then jobs() end
  ui.kind = kind

  local function draw()
    local me = stack[#stack]
    local p = me.build(me)
    if stack[#stack] ~= me then return draw() end
    t.setVisible(false); t.setBackgroundColor(colors.black); t.clear()
    clicks = {}
    put(1, 1, (" " .. p.title .. (" "):rep(w)):sub(1, w - 4) .. ("v%d "):format(BUILD), colors.black, colors.white)
    local y = 2
    if p.typing then put(2, y, "> " .. me.text:sub(-(w - 5)) .. "_", colors.yellow); y = y + 1 end
    for _, line in ipairs(p.head or {}) do
      if type(line) == "string" then line = { line } end
      put(2, y, line[1], line[2] or colors.lightGray, line[3])
      if line[4] then
        local x, long = 20, w - 20
        local full = math.floor(line[4] * long + 0.5)
        put(x, y, (" "):rep(full), nil, line[2] or colors.lime); put(x + full, y, (" "):rep(long - full), nil, colors.gray)
      end
      y = y + 1
    end
    local fit = h - y -- the last line is for help
    me.rows = p.rows
    me.at = math.max(1, math.min(me.at, #p.rows))
    me.top = math.max(1, math.min(math.max(me.at - fit + 1, math.min(me.top, me.at)), #p.rows - fit + 1))
    me.fit = fit
    for i = me.top, math.min(#p.rows, me.top + fit - 1) do
      local r, on = p.rows[i], i == me.at
      local fg, bg = on and colors.black or r.color or colors.white, on and colors.white or colors.black
      put(1, y, (on and ">" or " ") .. (r.text .. (" "):rep(w)):sub(1, w - 1), fg, bg)
      if r.value ~= nil then
        local value = tostring(r.value):sub(1, w - 4)
        if r.set then value = "< " .. value .. " >" end
        put(math.max(3, w - #value), y, value, on and colors.black or colors.yellow, bg)
      end
      clicks[y] = i
      y = y + 1
    end
    put(1, h, p.foot or "", colors.lightGray)
    local more = (me.top > 1 and "^" or " ") .. (me.top + fit <= #p.rows and "v" or " ")
    put(w - 1, h, more, colors.white)
    t.setVisible(true)
    me.typing = p.typing
  end
  local function press(me, r) if r and r.go then r.go() elseif r and r.set then r.set(1) end end

  while true do
    draw()
    local timer = os.startTimer(1)
    local ev, a, x, y
    repeat ev, a, x, y = os.pullEvent() until ev == "key" or ev == "char" or ev == "paste" or ev == "mouse_click" or ev == "mouse_scroll" or ev == "timer" and a == timer
    local me = stack[#stack]
    local r = me.rows[me.at]
    if ev == "key" then
      if a == keys.up or a == keys.down then
        me.digits = nil
        me.at = (me.at - 1 + (a == keys.up and -1 or 1)) % math.max(1, #me.rows) + 1
      elseif a == keys.pageUp or a == keys.pageDown then me.at = me.at + (a == keys.pageUp and -me.fit or me.fit)
      elseif a == keys.left or a == keys.right then
        me.digits = nil
        if r and r.set then r.set(a == keys.left and -1 or 1) end
      elseif (a == keys.enter or a == keys.numPadEnter) and not x then me.digits = nil; press(me, r) -- x: the key is being held down
      elseif a == keys.backspace then
        if me.typing and me.text ~= "" then me.text = me.text:sub(1, -2)
        elseif me.digits and me.digits ~= "" then me.digits = me.digits:sub(1, -2); r.write(me.digits)
        elseif not x then close() end
      end
    elseif ev == "char" or ev == "paste" then
      if me.typing then me.text, me.at = (me.text .. a):sub(1, 60), 1
      elseif r and r.number and a:find("^[%d%-]$") then me.digits = ((me.digits or "") .. a):sub(1, 5); if tonumber(me.digits) then r.write(me.digits) end end
    elseif ev == "mouse_scroll" then me.at = me.at + a
    elseif ev == "mouse_click" then
      if clicks[y] then
        me.at, me.digits = clicks[y], nil
        r = me.rows[me.at]
        if r.set and x >= w - #tostring(r.value) - 5 and x <= w - #tostring(r.value) - 3 then r.set(-1) else press(me, r) end
      elseif y == h then close() end
    end
  end
end

-- What a turtle can craft itself: how many it makes, the grid row by row, the ingredients ("a|b": either will do)
local RECIPES = {}
for name, makes, grid, rest in ([[
mc:oak_planks 4 a........ a=mc:oak_log
mc:stick 4 a..a..... a=#mc:planks|mc:oak_planks
mc:torch 4 a..b..... a=mc:coal|mc:charcoal b=mc:stick
mc:diamond_hoe 1 aa..b..b. a=#c:gems/diamond b=mc:stick
mc:bucket 1 a.a.a.... a=#c:ingots/iron
mc:shears 1 .a.a..... a=#c:ingots/iron
mc:bone_meal 3 a........ a=mc:bone
mc:paper 3 aaa...... a=mc:sugar_cane
mc:glass_pane 16 aaaaaa... a=mc:glass
computercraft:computer_normal 1 ssssrssgs s=mc:stone r=mc:redstone g=mc:glass_pane
computercraft:wireless_modem_normal 1 sssspssss s=mc:stone p=mc:ender_pearl
computercraft:disk_drive 1 ssssrssrs s=mc:stone r=mc:redstone
computercraft:disk 1 prd...... p=mc:paper r=mc:redstone d=#c:dyes
mc:red_wool 1 ab....... a=mc:red_dye b=mc:white_wool
ma:infusion_altar 1 gwg.s.sss g=#c:ingots/gold w=mc:red_wool s=mc:stone
ma:infusion_pedestal 1 gwg.s..s. g=#c:ingots/gold w=mc:red_wool s=mc:stone
ma:infusion_crystal 1 ipipdpipi p=ma:prosperity_shard i=ma:inferium_essence d=#c:gems/diamond
ma:prudentium_essence 1 .e.exe.e. e=ma:inferium_essence x=ma:master_infusion_crystal|ma:infusion_crystal
ma:tertium_essence 1 .e.exe.e. e=ma:prudentium_essence x=ma:master_infusion_crystal|ma:infusion_crystal
ma:imperium_essence 1 .e.exe.e. e=ma:tertium_essence x=ma:master_infusion_crystal|ma:infusion_crystal
ma:supremium_essence 1 .e.exe.e. e=ma:imperium_essence x=ma:master_infusion_crystal|ma:infusion_crystal
ma:prosperity_seed_base 1 .p.pwp.p. p=ma:prosperity_shard w=mc:wheat_seeds
ma:prosperity_gemstone 1 .p.pdp.p. p=ma:prosperity_shard d=#c:gems/diamond
ma:inferium_gemstone 1 gii...... g=ma:prosperity_gemstone i=ma:inferium_essence
ma:inferium_growth_accelerator 3 isisgsisi i=ma:inferium_essence s=mc:stone g=ma:inferium_gemstone
ma:inferium_seeds 1 iiiiwiiii i=ma:inferium_essence w=mc:wheat_seeds
mg:insanium_essence 1 .e.exe.e. e=ma:supremium_essence x=ma:master_infusion_crystal|ma:infusion_crystal
mg:insanium_block 1 eeeeeeeee e=mg:insanium_essence
mc:diamond_block 1 ddddddddd d=#c:gems/diamond
mg:nether_star_crux 1 esewdwese e=mg:insanium_essence s=mc:nether_star w=mg:withering_soul d=#c:storage_blocks/diamond|mc:diamond_block
mg:dragon_egg_crux 1 ececdcece e=mg:insanium_essence c=mg:dragon_scale d=#c:storage_blocks/diamond|mc:diamond_block
mg:nitro_crystal_crux 1 ecefdfece e=mg:insanium_essence c=powah:crystal_nitro f=powah:capacitor_nitro d=#c:storage_blocks/diamond|mc:diamond_block
ma:soulium_seed_base 1 bd.d..... b=ma:prosperity_seed_base d=ma:soulium_dust
ma:mystical_fertilizer 8 ififdfifi i=ma:inferium_essence f=ma:fertilized_essence d=#c:gems/diamond
ma:nature_agglomeratio 1 ab.cd.... a=mc:pumpkin b=mc:potato c=mc:cactus d=mc:sugar_cane
ma:nether_agglomeratio 1 ab.cd.... a=mc:netherrack b=mc:soul_sand c=mc:nether_bricks d=mc:nether_wart
ma:dye_agglomeratio 1 ab.cd.... a=#c:dyes/cyan b=#c:dyes/orange c=#c:dyes/pink d=#c:dyes/lime
ma:coral_agglomeratio 1 ab.cd.... a=mc:brain_coral_block b=mc:tube_coral_block c=mc:fire_coral_block d=mc:horn_coral_block
ma:honey_agglomeratio 1 ab.ba.... a=mc:honey_bottle b=mc:honeycomb
ma:end_agglomeratio 1 ab.ca.... a=mc:end_stone b=mc:chorus_fruit c=mc:purpur_block
ma:prismarine_agglomeratio 1 ab.ba.... a=mc:prismarine_crystals b=mc:prismarine_shard
ma:earth_agglomeratio 1 ab.cd.... a=mc:short_grass b=mc:gravel c=mc:dirt d=mc:clay_ball
ma:air_agglomeratio 1 ab.cd.... a=mc:glass_bottle b=mc:gravel c=mc:dirt d=mc:clay_ball
ma:water_agglomeratio 1 ab.cd.... a=mc:water_bucket b=mc:gravel c=mc:dirt d=mc:clay_ball
ma:fire_agglomeratio 1 ab.cd.... a=mc:lava_bucket b=mc:gravel c=mc:dirt d=mc:clay_ball
]]):gmatch("(%S+) (%d+) (%S+) ([^\n]+)") do
  local parts = {}
  for key, what in rest:gmatch("(%S)=(%S+)") do parts[key] = what end
  RECIPES[name] = { makes = tonumber(makes), grid = grid, parts = parts }
end
do
  local list = {}
  for name, r in pairs(RECIPES) do
    for key, what in pairs(r.parts) do r.parts[key] = full(what) end
    list[full(name)] = r
  end
  RECIPES = list
end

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
if job == "resume" then
  local f = fs.open(STATE, "r")
  if not f then error("Nothing to resume", 0) end
  st = textutils.unserialize(f.readAll()); f.close()
  if not st then error("Saved state is damaged: put me on the dock and start the job again", 0) end
  -- Broken and placed again? The game then drops everything on board and forgets the selected slot, which is back at 1. A restart
  -- on the spot keeps both, and ui.rest() sees to it that we never stay on an empty slot 1. st.placed: wait for a person
  if st.rest and st.job ~= "none" and turtle.getSelectedSlot() == 1 then
    local n = 0
    for s = 1, 16 do n = n + turtle.getItemCount(s) end
    if n == 0 then st.placed = true; save() end
  end
else
  local size = tonumber(args[2]) or (job == "tree" and 8 or 16)
  local crop, plots, crops, keep
  if job == "ranch" then
    crop = (args[2] or ""):lower():gsub("^(%a+)s$", "%1")
    size, keep = tonumber(args[3] or 5), tonumber(args[4] or 8)
    if not FOOD[crop] or not size or not keep or size < 2 or size > 16 or keep < 2 then error("Usage: hive ranch cow 5 8  (or sheep, pig, chicken, goat; pen size; adults to keep)", 0) end
  end
  if job == "farm" then
    local list = {}
    for word in (args[2] or ""):lower():gmatch("[^,]+") do
      local m = MAGIC[word] or MAGIC[word:match("^mystical%w+:(.+)_seeds$") or word:match("^(.+)_seeds$") or ""]
      if m and not (CROPS[word] and not args.magic) then word = seedId(m)
      elseif args.magic then error("I do not know the crop " .. word .. ". Write it like its seed: iron, nether_quartz, lapis_lazuli", 0) end
      word = word:gsub("^(%a+)s$", "%1"):gsub("oe$", "o")
      if not CROPS[word] and not word:find("^[%w_%.%-]+:[%w_/%.%-]+$") then list = {}; break end
      list[#list + 1] = word
    end
    if not list[1] then
      error("Usage: hive farm wheat 1  (or carrot, potato, beetroot, melon, pumpkin, or a full seed id)", 0)
    end
    crop = list[1]
    local rows, cols = (args[3] or "1"):lower():match("^(%d+)x(%d+)$")
    rows, cols = tonumber(rows or args[3] or 1), tonumber(cols or 1)
    if not rows or rows < 1 or cols < 1 or rows * cols > 25 and math.max(rows, cols) > 10 then error("Plots: 4 for a line of four, or 3x3 for a square, up to 10x10", 0) end
    size, plots = rows * cols, { rows, cols }
    crops = {}
    for p = 1, size do crops[p] = list[(p - 1) % #list + 1] end
    crops = table.concat(crops, " ")
  end
  local all, shift, scan = false, 0, nil
  for i, word in ipairs(args) do
    if word == "all" then all = true end
    if word == "scan" and job == "mine" then scan = true end
    if word == "shift" then shift = tonumber(args[i + 1]) or error("Usage: shift needs a number, like shift 14", 0) end
  end
  local depth = job == "mine" and math.max(0, tonumber(args[3]) or 20) or 0
  st = { job = job, crop = crop, crops = crops, keepers = keep, plots = plots, size = size, level = job == "tank" and 3 or -depth, depth = depth, all = all, shift = shift, length = math.max(1, tonumber(args[4]) or 64), got = {}, a = 0, b = 0, y = 0, h = 0, next = 1, order = job == "gps" and "go" or "home", finds = {},
    scout = args.scout, dock = args.dock, scan = scan }
  if setup then
    local old
    local f = setup.same and fs.open(STATE, "r")
    if f then old = textutils.unserialize(f.readAll()); f.close() end
    if type(old) == "table" and old.job == job then -- the same dock and work, only other sizes: keep what we know about the place
      for _, k in ipairs({ "home", "y0", "base", "got", "finds", "keep", "known", "seen", "lava", "roof", "pond", "ends", "aside", "placed" }) do st[k] = old[k] or st[k] end
      if old.plots and plots and old.plots[1] == plots[1] then st.altar = old.altar end -- it stands behind the last plot
    end
    if args.dock then st.home, st.y0 = nil, nil end -- typed in: look again which way we stand
    for k, v in pairs(setup.set) do st[k] = v end
    st.order, st.edit = setup.order, not setup.quiet and { n = math.random(1, 1e9), set = setup.set }
  elseif job == "none" then st.size = 1 end
  local f = job == "gps" and fs.open(STATE, "r")
  if f then -- only for a while: what we were doing goes on afterwards
    local old = textutils.unserialize(f.readAll()); f.close()
    if type(old) == "table" and old.job == "gps" then old = old.after end
    if type(old) == "table" and old.job ~= "none" then st.after = old; if st.storage == nil then st.storage = old.storage end end
  end
  if not os.getComputerLabel() then
    os.setComputerLabel((({ none = "Turtle-", tree = "Lumber-", farm = args.magic and "Magic-" or "Farm-", ranch = "Ranch-", tank = "Tanker-", gps = "Turtle-" })[job] or st.scout and "Scout-" or "Miner-") .. os.getComputerID())
  end
end

-- A scout with a Chunk Controller keeps that on its left for good, and changes tools on its right: pickaxe, scanner, modem
st.chunky = (st.scout or st.after and st.after.scout) and (peripheral.find("chunky") ~= nil or equipFrom("^advancedperipherals:chunk_controller$", "equipLeft")) or nil
if not peripheral.find("modem") then equipFrom("^computercraft:wireless_modem", st.chunky and "equipRight" or "equipLeft") end
if not st.chunky then equipFrom("^minecraft:diamond_pickaxe$", peripheral.hasType("right", "modem") and "equipLeft" or "equipRight") end
openModem() -- without a modem it works too, but without the control room

st.level, st.length, st.got = st.level or 0, st.length or st.size, st.got or {}
if st.job == "mine" and not st.plan then st.next = 1 end
st.shift, st.roof = st.shift or 0, st.roof or {}
st.ores = st.ores or "iron copper coal diamond"
st.keep, st.known, st.seen = st.keep or {}, st.known or {}, st.seen or {} -- what ores were seen to drop
local state, version, pending, refused = "Starting", fingerprint(source()), false, nil -- pending: a new version, or a new setup
st.wood = st.wood or "saplings"
if st.job == "farm" then st.crops = st.crops or (st.crop .. " "):rep(st.size):sub(1, -2) end
local function say(s) if s ~= state then state = s; if s:sub(1, 1) == "!" then ui.complain(s:sub(3)) end end end
local function fuel() local f = turtle.getFuelLevel(); return f == "unlimited" and math.huge or f end

function ui.rest() -- the slot to stay on: 1, but never while it is empty (see st.placed)
  turtle.select(turtle.getItemCount(1) > 0 and 1 or 2)
  st.rest = true
end
local function intend(op)
  if turtle.getSelectedSlot() == 1 and turtle.getItemCount(1) == 0 then ui.rest() end
  st.op, st.fuel = op, fuel(); save() end -- noted before every step, see settle()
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
local function note(b, d, at_) -- at_: seen by the scanner, not next to us
  if st.scout then return end -- it has its own list
  local a, r, y = cell(d)
  if at_ then a, r, y = at_[1], at_[2], at_[3] end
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
local function network(b) return b.name:find("^advancedperipherals:") or b.name:find("^refinedstorage") or b.name:find("^ae2:cable") end
local function protected(b, d)
  return b.name:find("^computercraft:") or network(b) or b.name:find("spawner") or peripheral.hasType(SIDE[d], "inventory")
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
local held = peripheral.find("workbench") and "crafting_table" or peripheral.find("geo_scanner") and "scanner" or st.chunky and peripheral.find("modem") and "modem" or "pickaxe" -- (stopped while crafting); the farm turtle swaps its pickaxe for a hoe when it has to till
local function tool(kind)
  if held == kind then return true end
  for s = 1, 16 do
    local i = turtle.getItemDetail(s)
    if i and (i.name == "minecraft:diamond_" .. kind or kind == "scanner" and i.name == "advancedperipherals:geo_scanner" or kind == "modem" and i.name:find("^computercraft:wireless_modem")) then
      turtle.select(s)
      if turtle[not st.chunky and peripheral.hasType("right", "modem") and "equipLeft" or "equipRight"]() then held = kind; return true end
    end
  end
  return false
end
function ui.call() if st.chunky and tool("modem") then openModem() end end -- so that the control room can hear us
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
      if st.job == "ranch" or (st.job == "tank" or st.job == "gps") and not why:find("leaves") then return false, why end -- these never dig, except leaves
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
local driving = false -- opening a new tunnel, where veins are followed
local function headroom() -- make the tunnel two high; never above the depth asked for
  if st.y >= -(st.depth or -st.level) then return end
  for _ = 1, 8 do
    local ok, b = turtle.inspectUp()
    if not ok or b.name == "minecraft:lava" or b.name == "minecraft:water" then return end
    if isRare(b) then return note(b, "up") end
    if driving and (isOre(b) or custom(b)) then return end -- the start of a vein: follow() takes it
    if protected(b, "up") or not dig("up", b) then return end
    if not (b.name:find("gravel") or b.name:find("sand") or b.name:find("powder")) then return end
    sleep(0.5) -- more of it may be falling down
  end
end
local function travel() -- one step sideways; underground, pass below whatever cannot be dug (turtles, chests, rare ore)
  if st.job ~= "mine" or st.y >= 0 then return must("forward") end
  for _ = 1, 10 do
    if move("forward", math.random(3, 8)) then return headroom() end -- random, so two turtles do not dodge in step
    must("down")
  end
  must("forward")
end
-- A miner's own way down: the column under its dock, or the one in front of it once a bridge or cable is under the dock.
local function column() return st.aside and 1 or 0 end
local function inColumn() return st.b == 0 and st.a >= 0 and st.a <= column() end
local function climb(d) -- one step up or down; deep in the mine, step aside when the way cannot be dug
  if st.job ~= "mine" or st.y >= -(st.depth or -st.level) or inColumn() then return must(d) end
  local ok, why = move(d, math.random(3, 8))
  if ok then return end
  for _ = 1, 4 do
    if move("forward", 2) then return end
    turn(true)
  end
  error("Blocked by " .. why:gsub("^.*:", ""):gsub("_", " "), 0)
end
local function leave() -- off the dock, on the side where the way down is
  if st.job ~= "mine" or st.a ~= 0 or st.b ~= 0 or st.y ~= 0 then return end
  local ok, b = turtle.inspectDown()
  if ok and network(b) then st.aside = true; save() end
  if st.aside then face(0); must("forward") end
end
local function goY(y) if y < 0 then leave() end while st.y < y do climb("up") end while st.y > y do climb("down") end end
local function goA(a) if st.a ~= a then face(a > st.a and 0 or 2) end while st.a ~= a do travel() end end
local function goB(b) if st.b ~= b then face(b > st.b and 1 or 3) end while st.b ~= b do travel() end end
-- Look for a way around: plan the shortest route as if everything unknown were air, walk it, remember what
-- turns out to be in the way and plan again.
local function around(a, b, y, cap) -- cap: never higher than this
  local wall, why = {}, "?"
  local function key(p, q, r) return p .. "," .. q .. "," .. r end
  local lo = { math.min(st.a, a) - 12, math.min(st.b, b) - 12, math.min(st.y, y) - 6 }
  local hi = { math.max(st.a, a) + 12, math.max(st.b, b) + 12, math.min(math.max(st.y, y) + 12, cap or math.huge) }
  for _ = 1, 300 do
    if st.a == a and st.b == b and st.y == y then return end
    local function far(n) return math.abs(n[1] - a) + math.abs(n[2] - b) + math.abs(n[3] - y) end
    local start = { st.a, st.b, st.y, g = 0 }
    local f, seen, goal, looked = far(start), { [key(st.a, st.b, st.y)] = true }, nil, 0
    local open, top = { [f] = { start } }, f
    while not goal and f <= top and looked < 8000 do
      local n = open[f] and table.remove(open[f])
      if not n then f = f + 1
      elseif far(n) == 0 then goal = n
      else
        looked = looked + 1
        if looked % 500 == 0 then sleep(0) end
        for d = 1, 6 do
          local m = { n[1], n[2], n[3], g = n.g + 1, from = n }
          if d == 5 then m[3], m.d = m[3] + 1, "up" elseif d == 6 then m[3], m.d = m[3] - 1, "down"
          else m[1], m[2], m.d = m[1] + DIR[d - 1][1], m[2] + DIR[d - 1][2], d - 1 end
          local k = key(m[1], m[2], m[3])
          if not seen[k] and not wall[k] and m[1] >= lo[1] and m[1] <= hi[1] and m[2] >= lo[2] and m[2] <= hi[2] and m[3] >= lo[3] and m[3] <= hi[3] then
            seen[k] = true
            local e = m.g + far(m)
            open[e] = open[e] or {}
            table.insert(open[e], m)
            top = math.max(top, e)
          end
        end
      end
    end
    if not goal then break end
    local steps = {}
    while goal.from do table.insert(steps, 1, goal); goal = goal.from end
    for _, n in ipairs(steps) do
      if type(n.d) == "number" then face(n.d) end
      local ok, what = move(type(n.d) == "number" and "forward" or n.d, 3)
      if not ok then wall[key(n[1], n[2], n[3])], why = true, what; break end
    end
  end
  if st.a ~= a or st.b ~= b or st.y ~= y then error("Blocked by " .. why:gsub("^.*:", ""):gsub("_", " ") .. ", no way around", 0) end
end
local function rise(y) -- to this height, straight up if possible
  while st.y < y do
    if not move("up", 3) then
      local ok, why
      for extra = 0, 12, 4 do -- the spot right above may be solid too
        ok, why = pcall(around, st.a, st.b, y + extra)
        if ok then break end
        if not tostring(why):find("^Blocked") then break end
      end
      if not ok then error(why, 0) end
    end
  end
end
local function fly(a, b, y) -- through open air: over whatever stands in the way, and down again
  if st.a ~= a or st.b ~= b then
    rise(math.max(0, y) + 6)
    for _, leg in ipairs({ { "a", a, 0, 2 }, { "b", b, 1, 3 } }) do
      while st[leg[1]] ~= leg[2] do
        face(leg[2] > st[leg[1]] and leg[3] or leg[4])
        if not move("forward", 3) then rise(st.y + 1) end
      end
    end
  end
  while st.y ~= y do if not move(st.y > y and "down" or "up", 3) then return around(a, b, y) end end
end
local each, toss
local function goHome() -- sideways travel only happens at st.level, never up near the base
  if st.job == "mine" and st.y < 0 then toss() end
  if st.job == "tank" then fly(0, 0, 0); return face(0) end
  if st.job == "gps" then around(0, 0, 0); return face(0) end
  local field = st.job == "farm" or st.job == "ranch"
  if field and (st.a > 1 or st.b ~= 0) then -- fly over the crops or animals; the way down is the block before the field
    goY(st.job == "ranch" and 2 or 1); goA(1); goB(0)
  elseif st.job == "mine" then
    if st.y ~= 0 or not inColumn() then
      if st.a ~= column() or st.b ~= 0 then
        goY(st.level)
        if st.a ~= column() then goB(st.shift); goA(column()) end
        goB(0)
      end
      while st.y < 0 and not st.aside do -- a bridge may have been put under the dock while we were away
        local ok, b = turtle.inspectUp()
        if ok and network(b) then st.aside = true; save(); goA(1) else climb("up") end
      end
      goY(0)
    end
    goA(0)
  elseif not field and (st.a ~= 0 or st.b ~= 0) then
    goY(st.level)
    if st.a ~= 0 then goB(st.shift); goA(0) end
    goB(0)
  end
  if field then goY(0); goA(0) end
  goY(0); face(0)
end

function each(fn) -- fn(name) for every used slot, with that slot selected
  for s = 1, 16 do
    local i = turtle.getItemDetail(s)
    if i then turtle.select(s); fn(i.name, s) end
  end
  ui.rest()
end
local function worthy(slot) -- ores, gems, your own filters and tools; everything else is rubbish
  local i = turtle.getItemDetail(slot, true)
  if st.keep[i.name] or i.name:find("^computercraft:") or i.name:find("^advancedperipherals:") or i.name:find("pickaxe") then return true end
  if JUNK[i.name] then return false end
  if isOre(i) or i.name:find("raw_") or i.name:find("coal") or i.name:find("bucket") or custom(i) then return true end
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
local FUEL = { ["minecraft:coal"] = true, ["minecraft:charcoal"] = true, ["minecraft:coal_block"] = true,
  ["minecraft:lava_bucket"] = true, ["minecraft:blaze_rod"] = true }
local function isFuel(n) return FUEL[n] end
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
    if n:find("_log$") or isFuel(n) or n:find("bucket") or n:find("pickaxe") or n:find("^computercraft:") or n:find("^advancedperipherals:") then return end
    if roofBlock(n) and not blocks then blocks = true; return end -- for the roofs above oak saplings
    if has(st.wood, kind) then return end
    if kind == "saplings" and not spareSaplings then spareSaplings = true; return end -- always keep a stack to replant
    turtle.drop()
  end)
end
local function hasRoom() for s = 1, 16 do if turtle.getItemCount(s) == 0 then return true end end end
local function burn(goal, logs)
  each(function(n)
    if isFuel(n) or (logs and n:find("_log$")) then
      while fuel() < goal and turtle.refuel(1) do end
    end
  end)
end

local function burnAny(goal) -- out of fuel and waiting at the dock: take anything that burns, except what the job needs
  each(function(n)
    if n:find("sapling") or n:find("propagule") or n:find("seed") or n:find("^computercraft:") or n:find("^advancedperipherals:") or n:find("^minecraft:diamond_") then return end
    while fuel() < goal and turtle.refuel(0) and turtle.refuel(1) do end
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
    if st.job == "mine" then toss() elseif st.job == "tree" then tossWood() end
    if not hasRoom() then error("FULL", 0) end
  end
end

local function plotsWith(item) -- how many plots of our field use this seed
  local n = 0
  for w in st.crops:gmatch("%S+") do if (CROPS[w] and CROPS[w][1] or w) == item then n = n + 1 end end
  return n
end
local function count(name) name = name:match("^[^{]+"); local n = 0; for s = 1, 16 do local i = turtle.getItemDetail(s); if i and i.name == name then n = n + i.count end end return n end
local UNITS = { ["minecraft:lava_bucket"] = 1000, ["minecraft:coal_block"] = 800, ["minecraft:blaze_rod"] = 120, ["minecraft:coal"] = 80, ["minecraft:charcoal"] = 80 }
local function contents(side) -- how full a chest is (0 to 1), how much fuel is in it, and how many of each item
  local list, used, units, items = peripheral.call(side, "list"), 0, 0, {}
  if type(list) ~= "table" then return nil, 0, items end
  for _, i in pairs(list) do
    used, units, items[i.name] = used + 1, units + (UNITS[i.name] or 0) * i.count, (items[i.name] or 0) + i.count
  end
  return used / math.max(1, peripheral.call(side, "size") or 1), units, items
end
-- The storage network: an RS Bridge (or ME Bridge) of Advanced Peripherals that touches the turtle on its dock.
local store, lacks, over, nice, fuelChest
do -- the names in here are out of reach further down, which keeps us under the 200 (test/locals.py)
local BENCH, PICKAXE = "minecraft:crafting_table", "minecraft:diamond_pickaxe"
local RAW = 32 -- crafting never takes the last 32 of your own materials
local function spare(name) -- (4 for the very rare ones, and everything of Mystical Agriculture is for us)
  if name:find("^mystical") then return 0 end
  return (name:find("nether_star") or name:find("nitro") or name:find("allthemodium") or name:find("vibranium") or name:find("unobtainium")) and 4 or RAW
end
local SIDES = { "@up", "@down", "@north", "@south", "@east", "@west" }
local GRID = { 1, 2, 3, 5, 6, 7, 9, 10, 11 }
store = { short = {} } -- short: what we could not get, for the screen
function lacks(what) if not store.quiet then store.short[what] = true end end
function over() return st.order == "home" or pending end
function store.find()
  if st.a ~= 0 or st.b ~= 0 or st.y ~= 0 then return nil end
  if st.storage == false and held ~= "crafting_table" then return nil end -- switched off on the wall; but first get the pickaxe back
  return peripheral.find("rs_bridge") or peripheral.find("me_bridge")
end
function store.ask(what, ...) -- nil when the network is off, or a reason comes back
  local b = store.find()
  if not b then return nil, "no bridge" end
  local r = { pcall(b[what], ...) }
  if not r[1] then
    if r[2] == "Terminated" then error(r[2], 0) end
    return nil, tostring(r[2])
  end
  return r[2], r[3]
end
local function plain(name, t) -- turtles only accept tools without enchantments
  t.name, t.components = name:match("^([^{]+)(.*)$")
  if t.components == "" then t.components = nil end -- soul jars are told apart by what is in them
  if name:find("^minecraft:diamond_") then t.nbtHash = "" end
  return t
end
function store.stock(spec) -- a name or a #tag: the item we have most of, and how many
  local list, why = store.ask("getItems", plain(spec, {}))
  local sums, best = {}, nil
  for _, i in pairs(type(list) == "table" and list or {}) do
    sums[i.name] = (sums[i.name] or 0) + (i.count or 0)
    if not best or sums[i.name] > sums[best] then best = i.name end
  end
  return best and spec:find("{", 1, true) and spec or best, best and sums[best] or 0, not list and why
end
function store.take(name, n, slot) -- an exact item; returns how many came
  local had = count(name)
  local function pull(side, k) return tonumber(store.ask("exportItem", side, plain(name, { count = k, toSlot = slot })) or 0) or 0 end
  if not store.mouth then -- first time: which way is the turtle, seen from the bridge?
    for _, side in ipairs(SIDES) do
      if pull(side, 1) > 0 then
        if count(name) > had then store.mouth = side; n = n - 1; break end
        store.ask("importItem", side, plain(name, { count = 1 })) -- it went into another chest: back with it
      end
    end
  end
  if store.mouth and n > 0 then pull(store.mouth, n) end
  return count(name) - had
end
function store.give(keep) -- everything on board into the network; false when it does not all fit
  local clean = true
  each(function(n, s)
    if keep and keep(n) then return end
    for _, side in ipairs(store.mouth and {} or SIDES) do
      local had, got = turtle.getItemCount(s), store.ask("importItem", side, { name = n, count = 1, fromSlot = s })
      if (tonumber(got) or 0) > 0 then
        if turtle.getItemCount(s) < had then store.mouth = side; break end
        store.ask("exportItem", side, { name = n, count = 1 }) -- that was another chest: back with it
      end
    end
    if not store.mouth then clean = false; return end
    if turtle.getItemCount(s) == 0 then return end
    store.ask("importItem", store.mouth, { name = n, count = turtle.getItemCount(s), fromSlot = s })
    if turtle.getItemCount(s) > 0 then clean = false end
  end)
  return clean
end
function nice(spec) return spec:find("{", 1, true) and "full soul jars of " .. spec:match('type:".-:([%w_]+)') or (spec:gsub("^.*[|>]", ""):gsub("^.*[:/]", ""):gsub("_", " ")) end
function store.unbench() -- pickaxe back in hand
  while held == "crafting_table" and not pending do
    if (count(PICKAXE) > 0 or store.take(PICKAXE, 1) > 0) and tool("pickaxe") then break end
    say("! I need a plain diamond pickaxe back from the storage"); sleep(5)
  end
end
function store.bench() -- crafting table in hand and nothing on board: only then can a turtle craft
  if held ~= "crafting_table" then
    if not store.mouth then store.give() end
    if count(BENCH) == 0 and (store.have(BENCH, 1, 0) == nil or store.take(BENCH, 1) == 0) then lacks("crafting table"); return false end
    tool("pickaxe") -- the hoe must not stay behind
    for s = 1, 16 do
      local i = turtle.getItemDetail(s)
      if i and i.name == BENCH then turtle.select(s); break end
    end
    if not turtle[peripheral.hasType("right", "modem") and "equipLeft" or "equipRight"]() then return false end
    held = "crafting_table"
    sleep(0.2)
    if not store.find() then -- the table is between us and the bridge
      tool("pickaxe"); sleep(0.2)
      lacks("an RS Bridge UNDER me, to craft")
      return false
    end
  end
  if store.give() then return true end
  lacks("room in the storage")
  return false
end
function store.order(name, n) -- let the network craft it, if it knows how; returns the item and how many it made
  local list = store.ask("getCraftableItems", plain(name, {}))
  local item = type(list) == "table" and list[1] and list[1].name
  if not item then return nil, 0 end
  for _, lot in ipairs({ n, math.ceil(n / 8) }) do -- not enough for all of it? Then a few
    local _, had = store.stock(item)
    local job = not store.ask("isCrafting", { name = item }) and store.ask("craftItem", { name = item, count = lot })
    say("Ordering " .. nice(item))
    local now, bad = had, false
    for _ = 1, 90 do
      if over() or bad or now >= had + lot then break end
      sleep(1)
      now = select(2, store.stock(item))
      if type(job) == "table" and job.hasErrorOccurred then
        local ok, failed = pcall(job.hasErrorOccurred)
        bad = ok and failed
      end
    end
    if now > had then return item, math.min(n, now - had) end
    if not bad then break end
  end
  return item, 0
end
-- Make sure that the storage holds n of something, ordering or crafting what is missing.
-- Returns the exact item and how many there are (at most n). deep: how many recipes we are into.
function store.have(spec, n, deep)
  local best, most, last = nil, 0, nil
  for word in spec:gmatch("[^|>]+") do
    local item, got, why = store.stock(word)
    if deep > 0 and item then got = got - spare(item) end
    if got > most then best, most = item, got end
    if why ~= "ITEM_NOT_FOUND" then last = word; if spec:find(">", 1, true) then break end end
  end
  if most >= n then return best, n end
  if not last or deep > 8 or over() then return best, most end
  local item, got = store.order(last, n - most)
  if got > 0 then best, most = item, best == item and most + got or got end -- what was made for us is ours: no reserve
  if most >= n then return best, n end
  if RECIPES[last] and not over() then
    local made = store.craft(last, n - most, deep)
    if made > 0 then return last, math.min(n, best == last and most + made or made) end
  elseif most == 0 and not (magic(last) and magic(last).mat) then lacks(nice(last)) end
  return best, most
end
function store.craft(name, n, deep)
  local r = RECIPES[name]
  local times, need, order, real = math.ceil(n / r.makes), {}, {}, {}
  for key in r.grid:gmatch("%a") do
    if not need[key] then order[#order + 1] = key end
    need[key] = (need[key] or 0) + 1
  end
  -- what we have to make first, because making it may eat into the rest
  local function rank(key) return RECIPES[r.parts[key]:match("[^|]+$")] and 0 or 1 end
  table.sort(order, function(p, q) if rank(p) ~= rank(q) then return rank(p) < rank(q) end return p < q end)
  local function tool(key) return r.parts[key]:find("crystal$") ~= nil end -- used, not used up
  local first = {}
  for _, key in ipairs(order) do if rank(key) == 1 then first[#first + 1] = key end end
  for k, key in ipairs(first) do table.insert(order, k, key) end -- nothing is made in vain: look at the rest before too
  for _, key in ipairs(order) do
    local item, got = store.have(r.parts[key], tool(key) and 1 or need[key] * times, deep + 1)
    real[key] = item
    times = math.min(times, tool(key) and got * times or math.floor(got / need[key]))
    if times < 1 then
      if not RECIPES[r.parts[key]:match("[^|]+$")] then lacks(nice(r.parts[key])) end
      return 0
    end
  end
  if over() or not store.bench() then return 0 end
  say("Crafting " .. nice(name))
  local made = 0
  while times > 0 do
    local lot = math.min(times, 64)
    for at = 1, 9 do
      local key = r.grid:sub(at, at)
      if key ~= "." then
        local got = store.take(real[key], tool(key) and 1 or lot, GRID[at])
        lot = math.min(lot, tool(key) and got * lot or got)
      end
    end
    local before = count(name)
    if lot > 0 then
      turtle.select(1)
      local table_ = peripheral.find("workbench")
      if table_ then table_.craft(lot) end
    end
    local new = count(name) - before
    if not store.give() then break end
    if new < 1 then break end
    made, times = made + new, times - lot
  end
  return made
end
function store.collect(side) -- the storage chest behind the dock is emptied into the network
  if store.find() and peripheral.hasType(side, "inventory") then store.ask("importItem", side, {}) end
end
function fuelChest() -- on top; a fluid tank there may call itself an inventory too
  return peripheral.hasType("top", "inventory") and not peripheral.hasType("top", "fluid_storage") and not pcall(peripheral.call, "top", "getStored")
end
function store.scoop(fluid, full) -- one bucket out of the tank on top, into which the network pours what it keeps as a fluid
  local had = count(full)
  if count("minecraft:bucket") == 0 then store.take("minecraft:bucket", 1) end
  store.ask("exportFluid", "top", { name = fluid, amount = 1000 })
  each(function(n) if n == "minecraft:bucket" and count(full) == had then turtle.placeUp() end end)
  return count(full) > had
end
function store.refuel(side, goal) -- fill the fuel chest up, or take some on board until we have goal
  if not store.find() then return end
  goal = goal or 4000
  local chest = side == "back" or fuelChest()
  if chest and select(2, contents(side)) >= 2500 or not chest and fuel() >= goal then return end
  if not chest and turtle.detectUp() then -- a tank: the network pours its lava in, we take it out by the bucket
    while fuel() < goal and not pending and store.scoop("minecraft:lava", "minecraft:lava_bucket") do
      each(function(n) if n == "minecraft:lava_bucket" then turtle.refuel() end end)
    end
    if fuel() >= goal then return end
  end
  for _, name in ipairs({ "minecraft:lava_bucket", "minecraft:charcoal", "minecraft:coal", "minecraft:coal_block" }) do
    local item, got = store.stock(name)
    local n = name:find("lava") and math.min(got, 4) or math.min(got - RAW, name:find("block") and 8 or 64)
    if item and n > 0 then
      if chest then store.ask("exportItem", side, { name = item, count = n }) else store.take(item, n) end
      return
    end
  end
end
function store.wants() -- what this job likes to have on board
  local list = {}
  local function want(name, n) if n > 0 then list[#list + 1] = { name, n } end end
  if st.job == "ranch" then
    want("minecraft:" .. FOOD[st.crop], 128)
    if st.crop == "sheep" then want("minecraft:shears", 1) end
  elseif st.job == "tree" then
    local any = false
    each(function(n) any = any or goodSapling(n) end)
    if not any then want("minecraft:oak_sapling", 8) end
    if st.bare then want("minecraft:cobblestone", 8) end
  elseif st.job == "gps" then
    local ender, plain_, n = "computercraft:wireless_modem_advanced", "computercraft:wireless_modem_normal", 4 - (st.built or 0) - (st.mid and 1 or 0)
    want("computercraft:computer_normal", n - count("computercraft:computer_advanced"))
    local own = st.chunky and held ~= "modem" and 1 or 0 -- in our pocket at the moment
    if count(ender) + select(2, store.stock(ender)) >= n + own then want(ender, n + own) else want(plain_, n + own - count(ender)) end
    if not st.mid then want("computercraft:disk_drive", 1); want("computercraft:disk", 1) end
    if held ~= "pickaxe" then want("minecraft:diamond_pickaxe", 1) end
  elseif st.scout then
    if held ~= "scanner" then want("advancedperipherals:geo_scanner", 1) end
    if held ~= "pickaxe" then want("minecraft:diamond_pickaxe", 1) end
  elseif st.job == "mine" then
    if st.scan and held ~= "scanner" then want("advancedperipherals:geo_scanner", 1) end
    if not st.dry and turtle.getFuelLimit() ~= "unlimited" and count("minecraft:lava_bucket") == 0 then want("minecraft:bucket", 1) end
  elseif st.job == "farm" then
    want("minecraft:diamond_hoe", 1)
    if not st.pond then
      local full = count("minecraft:water_bucket")
      want("minecraft:water_bucket", 2)
      if full < 2 then want("minecraft:bucket", 1) end
    else -- an endless pond: keep two buckets of water in the storage, enough to start another farm
      st.spare = math.max(0, 2 - select(2, store.stock("minecraft:water_bucket")))
      want("minecraft:bucket", 1 + st.spare); list[#list].soft = true
    end
    want("minecraft:dirt", 16)
    want("minecraft:torch", math.min(64, st.dark or 4 * st.size))
    local rich = store.magic() and select(2, store.stock(ESSENCE[1])) >= 1000 -- better soil comes after seeds and accelerators
    local lack, need, done, spells = st.lack, st.need, {}, false
    for w in st.crops:gmatch("%S+") do
      local seed = CROPS[w] and CROPS[w][1] or w
      local m = magic(seed)
      if not done[seed] then
        done[seed] = true
        want(seed, math.min(64, lack and lack[seed] or not lack and 64 or 0))
        if m then
          list.later = list.later or {}
          if cruxOf(m) then table.insert(list.later, { cruxOf(m), math.min(64, count(seed) + select(2, store.stock(seed))) }) end
          if not need then
            table.insert(list.later, { ACCEL, 64 })
            if farmlandOf(m) and rich then table.insert(list.later, { ESSENCE[farmlandOf(m)], 64 }) end
          end
        end
        if m and (not lack or (lack[seed] or 0) > 0) then spells = spells or m.mat ~= nil; if not done[INFERIUM] then done[INFERIUM] = true; want(INFERIUM, 16) end end
      end
    end
    for _, w in ipairs(list.later or {}) do want(w[1], w[2]) end
    -- One growth accelerator under every plant comes first; more go under it when there are diamonds and shards to spare
    st.deep = store.magic() and select(2, store.stock("minecraft:diamond")) >= 128 and select(2, store.stock(MA .. "prosperity_shard")) >= 256 or nil
    if st.deep and st.more and st.more > 0 then need[ACCEL] = st.more end
    if need then want(ACCEL, math.min(64, need[ACCEL] or 0)) end
    for name, n in pairs(need or {}) do if name ~= ACCEL and (rich or not name:find("_essence$")) then want(name, math.min(64, n)) end end
    if store.magic() then for _, f in ipairs(FERTILIZERS) do want(f, 64); list[#list].soft = true end end
    if spells and not st.altar then want(ALTAR, 1); want(PEDESTAL, 8) end
  end
  return list
end
function store.magic() return st.job == "farm" and st.crops:find("mystical", 1, true) ~= nil end
function store.kit(n) -- magic things that stay on board
  if not store.magic() then return false end
  for _, f in ipairs(FERTILIZERS) do if n == f then return true end end
  return n == ACCEL or n == ALTAR or n == PEDESTAL or n == INFERIUM or n:find("_crux$") ~= nil or n == "kubejs:magical_soil" or st.need ~= nil and st.need[n] ~= nil
end
function store.restock() -- at the dock, after unloading: first make what is missing, then load it all at once
  if not store.find() then return end
  store.short = {}
  if st.job == "farm" and not st.pond and not fuelChest() and turtle.detectUp() then -- water kept as a fluid
    local n = 2 - count("minecraft:water_bucket") - select(2, store.stock("minecraft:water_bucket"))
    if n > 0 then
      store.have("minecraft:bucket", n, 0); store.unbench()
      store.take("minecraft:bucket", n - count("minecraft:bucket"))
      while n > 0 and store.scoop("minecraft:water", "minecraft:water_bucket") do n = n - 1 end
    end
  end
  local list = store.wants()
  for _, w in ipairs(list) do
    local n = w[2] - count(w[1])
    store.quiet = w.soft -- nice to have, not worth a message
    if n > 0 and not over() then store.have(w[1], n, 0) end
  end
  store.quiet = nil
  store.unbench()
  for _, w in ipairs(list) do
    local free, n = 0, w[2] - count(w[1])
    for s = 1, 16 do if turtle.getItemCount(s) == 0 then free = free + 1 end end
    if n > 0 and free > 5 then store.take(w[1], n) end -- the rest is room for the harvest
  end
  ui.rest()
end
function store.why() -- short of what?
  local list = {}
  for n in pairs(store.short) do list[#list + 1] = n end
  table.sort(list)
  return list[1] and "short of " .. table.concat(list, ", ") or nil
end
end

local function measure() -- for the wall: only possible while we stand on the dock
  if st.a ~= 0 or st.b ~= 0 or st.y ~= 0 or st.h ~= 0 or st.op then return end
  if peripheral.hasType("back", "inventory") then st.box = contents("back") end
  if st.job ~= "tank" then
    local chest, _, fuels, items = fuelChest()
    if chest then _, fuels, items = contents("top") end
    st.top, st.cans = fuels or 0, items and items["minecraft:bucket"] or nil
  end
end
local function reach() -- steps to the far end of the work
  return st.job == "gps" and 400 or st.scout and st.length + st.size + 250 or st.job == "mine" and st.length + st.size + math.abs(st.shift) + 130 or st.job == "farm" and 45 * st.size + 60 or st.job == "ranch" and 7 * st.size * st.size + 60 or 0
end
local function hungry() -- should a tanker come by?
  if st.job == "tank" or st.linked or fuel() == math.huge then return false end -- linked: it fuels itself from the storage
  return fuel() + (st.top or 0) < (st.job == "tree" and 1000 or 1500 + 2 * reach())
end
local function waitForChest() -- facing it
  while not peripheral.hasType("front", "inventory") do
    if pending then return false end -- an update never waits for a chest or fuel
    say("! No storage chest behind the dock"); sleep(5)
  end
  return true
end
-- The tanker: takes fuel out of the chest behind it, or lava out of a tank or cauldron in front of it
local BUCKET, LAVA = "minecraft:bucket", "minecraft:lava_bucket"
local foul -- block that gave us another fluid
local function inTank() -- fluid and amount in the block ahead, nil when it does not say; every mod has its own way
  if peripheral.hasType("front", "fluid_storage") then
    local list = peripheral.call("front", "tanks")
    for _, t in pairs(type(list) == "table" and list or {}) do
      if t.name and t.name ~= "minecraft:empty" and (t.amount or 0) > 0 then return t.name, t.amount end
    end
    return "nothing", 0
  end
  local ok, t = pcall(peripheral.call, "front", "getStored") -- Mekanism
  if ok and type(t) == "table" and t.name then
    if t.name == "minecraft:empty" or (t.amount or 0) == 0 then return "nothing", 0 end
    return t.name, t.amount
  end
end
local function scoop() -- fill one bucket; returns whether there is a tank, and what is wrong with it
  local ok, b = turtle.inspect()
  if not ok or peripheral.hasType("front", "inventory") and not peripheral.hasType("front", "fluid_storage") then return false end
  local fluid, amount = inTank()
  local tank = fluid ~= nil or st.pot == b.name or b.name:find("cauldron") ~= nil or b.name:find("tank") ~= nil
  if fluid and fluid ~= "minecraft:lava" and amount > 0 then return true, "The tank has " .. fluid:gsub("^.*:", ""):gsub("_", " ") .. " in it, not lava" end
  if foul == b.name then return true, "The tank does not have lava in it" end
  local had, empty = count(LAVA), count(BUCKET)
  if had >= 12 or empty == 0 or not hasRoom() or fluid and amount < 1000 then return tank end
  for s = 1, 16 do
    local i = turtle.getItemDetail(s)
    if i and i.name == BUCKET then turtle.select(s); turtle.place(); break end
  end
  if count(LAVA) > had then
    if st.pot ~= b.name then st.pot = b.name; save() end
    return true
  end
  if count(BUCKET) < empty then foul = b.name; return true, "The tank does not have lava in it" end
  if fluid then return true, "Cannot take lava from this block, use a Mekanism tank" end
  return tank
end
local function loadTank()
  face(0)
  equipFrom("^minecraft:diamond_pickaxe$", peripheral.hasType("right", "modem") and "equipLeft" or "equipRight") -- to cut leaves with
  local pot = scoop()
  burn(4000)
  face(2)
  if not waitForChest() then return end
  local function sort() -- into the chest: everything that is no use on board, and with a tank the spare lava too
    local lava, empty = 0, 0
    each(function(n)
      if n == LAVA then lava = lava + 1 elseif n == BUCKET then empty = empty + 1 end
      if n == LAVA and pot and lava > 8 or n == BUCKET and (not pot or empty > 3) or n ~= BUCKET and not isFuel(n) then turtle.drop() end
    end)
  end
  sort()
  local _, stock, items = contents("front")
  if not pot or count(LAVA) < 8 and stock > 0 or count(BUCKET) == 0 and items[BUCKET] then
    -- ponytail: sees the first dozen stacks of the chest only, so keep other things out of it
    for _ = 1, 12 do
      local free = 0
      for s = 1, 16 do if turtle.getItemCount(s) == 0 then free = free + 1 end end
      if free < 4 or not turtle.suck() then break end
    end
    burn(4000)
    sort()
  end
  face(0)
end
local function emptyBucket()
  for s = 1, 16 do local i = turtle.getItemDetail(s); if i and i.name == "minecraft:bucket" then return true end end
  return false
end
local function canHunt() return st.job == "mine" and st.y0 and not st.all and not st.dry and turtle.getFuelLimit() ~= "unlimited" end
local function service() -- at the dock: unload and refuel
  if store.find() then store.unbench() end
  if held == "scanner" and not st.scout then tool("pickaxe") end -- stopped while scanning: the pickaxe must not go into the chest
  ui.call()
  st.linked = store.find() ~= nil or nil
  store.refuel(st.job == "tank" and "back" or "top", 2000 + 2 * reach())
  if st.job == "tank" then loadTank(); return measure() end
  store.collect("back")
  local far = reach()
  local MIN = 1000 + 2 * far -- enough for a round trip to the far end plus one deep shaft
  if canHunt() then
    if not emptyBucket() and fuel() < turtle.getFuelLimit() - 1000 then -- turn a full bucket into the empty one we need
      each(function(n) if n == "minecraft:lava_bucket" and not emptyBucket() then turtle.refuel(1) end end)
    end
    if emptyBucket() then MIN = 700 end -- enough to go down and look for lava
  end
  local GOAL = MIN + 1000
  local hasTop = fuelChest
  if st.out and st.job == "mine" and hasTop() then -- mined coal goes on top, so count it here
    each(function(n)
      if isFuel(n) then local k = n:gsub("^.*:", ""):gsub("_", " "); st.got[k] = (st.got[k] or 0) + turtle.getItemCount() end
    end)
    st.out = false; save()
  end
  local function topUp() -- out of the fuel chest until there is enough, past the empty buckets that may lie in front
    if not hasTop() then return end
    local _, units, items = contents("top")
    items[BUCKET] = nil
    if not next(items) then return end
    for _ = 1, 15 do
      if fuel() >= GOAL or not hasRoom() or not turtle.suckUp() then break end
      burn(GOAL)
      if units == 0 then burnAny(GOAL) end
    end
  end
  local function empties(drop) -- two are enough to fetch water or lava with; the tanker fills the others again
    local n = count(BUCKET) - ((st.job == "tree" or st.job == "ranch") and 0 or 2)
    each(function(name)
      if name ~= BUCKET or n < 1 then return end
      local had = turtle.getItemCount()
      drop(math.min(n, had))
      n = n - had + turtle.getItemCount()
    end)
  end
  burn(GOAL)
  if fuel() < MIN then topUp() end
  if st.job == "tree" then burn(MIN, true) end -- no coal left: live off our own logs
  if fuel() < MIN then burnAny(GOAL) end -- before it would go into the storage chest
  if hasTop() then
    each(function(n) if isFuel(n) then turtle.dropUp() end end)
    if not st.linked then empties(turtle.dropUp) end
  end
  face(2)
  if not waitForChest() then return end
  empties(turtle.drop) -- into the storage, or no room on top
  local kept, keptLogs, keptBlocks, keptBuckets
  local stacks, extra, stored, others = {}, {}, select(3, contents("front")), 0
  local function supply(n) -- what a farm or ranch turtle needs to keep on board
    stacks[n] = (stacks[n] or 0) + 1
    if st.job == "gps" then
      if n:find("^computercraft:") or n:find("^advancedperipherals:") or n:find("pickaxe") then return true end
      others = others + 1
      return others <= 5 -- what the old job had on board, as far as there is room
    end
    if store.kit(n) then return stacks[n] <= 1 end
    if st.job == "ranch" then return n == "minecraft:shears" or n == "minecraft:" .. FOOD[st.crop] and stacks[n] <= 4 end
    local plots = plotsWith(n)
    if plots > 0 then return stacks[n] <= (st.full and 1 or math.min(4, plots + 1)) end
    return n:find("^minecraft:diamond_") or n == "minecraft:torch" or n == "minecraft:bucket" and stacks[n] == 1 or n == "minecraft:water_bucket" and stacks[n] <= (st.pond and 1 or 9) or n == "minecraft:dirt"
  end
  st.out = false
  each(function(n)
    if not kept and (st.job == "tree" and goodSapling(n) or st.job == "mine" and JUNK[n]) then kept = true; return end
    if (st.job == "farm" or st.job == "ranch" or st.job == "gps") and supply(n) then return end
    if st.scout and (n:find("^computercraft:") or n:find("^advancedperipherals:") or n == "minecraft:diamond_pickaxe") then return end -- its tools
    if st.job == "mine" and n == "advancedperipherals:geo_scanner" then return end -- also while it is switched off
    if st.job == "farm" and st.seeds == false and n:find("^minecraft:.*_seeds$") and (stored[n] or 0) >= 128 then
      extra[#extra + 1] = turtle.getSelectedSlot(); return -- two stacks in the chest are plenty
    end
    if st.job == "mine" and not keptBuckets and n == "minecraft:bucket" then keptBuckets = true; return end -- to scoop lava with
    if st.job == "tree" and not keptBlocks and roofBlock(n) then keptBlocks = true; return end
    if st.job == "tree" and not keptLogs and fuel() < 1500 and n:find("_log$") then keptLogs = true; return end -- spare fuel, only when it runs low
    local had = turtle.getItemCount()
    while turtle.getItemCount() > 0 and not pending and not turtle.drop() do
      store.collect("front")
      if not turtle.drop() then say("! Storage chest is full"); sleep(5) end
    end
    if n:find("_log$") or st.job == "farm" or st.job == "ranch" or (st.job == "mine" and not JUNK[n] and not n:find("^computercraft:") and not n:find("^advancedperipherals:")) then
      local short = n:gsub("^.*:", ""):gsub("_", " ")
      st.got[short] = (st.got[short] or 0) + had - turtle.getItemCount(); save()
    end
  end)
  face(0)
  for _, s in ipairs(extra) do turtle.select(s); turtle.drop() end
  ui.rest()
  if st.job == "farm" and (st.short ~= false or not st.pond and count("minecraft:water_bucket") < 2) or st.job == "ranch" and count("minecraft:" .. FOOD[st.crop]) < 64 or st.job == "gps" then -- supplies may wait in either chest
    local function pull(suck, drop)
      for _ = 1, 15 do if not hasRoom() or not suck() then break end end
      stacks, others = {}, 0
      each(function(n) if not supply(n) then drop() end end)
      empties(drop)
    end
    if hasTop() then pull(turtle.suckUp, turtle.dropUp) end
    face(2); pull(turtle.suck, turtle.drop); face(0)
  end
  if store.find() then store.collect("back"); store.restock() end
  while fuel() < MIN and not pending do
    store.refuel("top", GOAL)
    topUp()
    burn(GOAL, st.job == "tree")
    if fuel() < MIN then burnAny(GOAL) end
    if hasTop() and not st.linked then empties(turtle.dropUp) end -- also while we wait: the tanker may have no others
    measure()
    if fuel() < MIN then say("! Needs fuel (coal, lava, anything that burns)"); sleep(5) end
  end
  if hasTop() then
    each(function(n) if isFuel(n) then turtle.dropUp() end end)
    if not st.linked then empties(turtle.dropUp) end
  end
  measure()
end

-- Follow connected blocks. rule(block, a, b, y) returns "enter", "dig" or nil
local path, dug = {}, 0 -- cells of the vein we are inside, so that a trip home can be finished later
local function veinCheck()
  local ok, why = pcall(check)
  if not ok then st.vein = path; save(); error(why, 0) end
end
-- Lava: remember where it is, and burn it on the spot when there is an empty bucket on board
local function lava(b, d)
  if not (b.state and b.state.level == 0) then return end -- flowing lava cannot be scooped
  if st.home then
    local a, r, y = cell(d)
    local f, s = DIR[st.home.h], DIR[(st.home.h + 1) % 4]
    local x, z, known = st.home.x + a * f[1] + r * s[1], st.home.z + a * f[2] + r * s[2], nil
    y = y + st.home.y
    st.lava = st.lava or {}
    for _, l in ipairs(st.lava) do
      if math.abs(l.x - x) <= 16 and math.abs(l.z - z) <= 16 and math.abs(l.y - y) <= 8 then known = l; break end
    end
    if known then known.n, known.x, known.y, known.z, known.dry = known.n + 1, x, y, z, nil -- the last block seen has the best chance of having more around it
    else table.insert(st.lava, 1, { x = x, y = y, z = z, n = 1 }); st.lava[21] = nil end
  end
  local limit = turtle.getFuelLimit()
  if limit == "unlimited" then return end
  local slot, empty = nil, 0
  for s = 1, 16 do
    local i = turtle.getItemDetail(s)
    if i and i.name == "minecraft:bucket" then slot, empty = slot or s, empty + i.count end
  end
  if not slot then return end
  local hungry = fuel() < math.min(10000, limit - 1000)
  if not hungry and empty < 2 and fuel() > limit - 1000 then return end -- full: leave the lava for later
  if not hungry and empty > 1 and not hasRoom() then return end
  turtle.select(slot)
  if turtle["place" .. SFX[d]]() and (hungry or empty < 2) then -- otherwise keep the full bucket and bring it home
    for s = 1, 16 do
      local i = turtle.getItemDetail(s)
      if i and i.name == "minecraft:lava_bucket" then turtle.select(s); turtle.refuel(1); break end
    end
  end
  ui.rest()
end
local function follow(rule, depth, mode)
  if depth == 0 then dug = 0 end
  local function try(d)
    local ok, blk = turtle["inspect" .. SFX[d]]()
    if not ok then return end
    if isRare(blk) then return note(blk, d) end
    if st.job == "mine" and blk.name == "minecraft:lava" then return lava(blk, d) end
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

-- The Mining Dimension of ATM10 is flat: deepslate from Y 65 to 128, with one small vein of Allthemodium per chunk, most often
-- around Y 97. The scanner sees 8 blocks far, so four stops above each other in the middle of a chunk see all of it.
ui.rare = {}
if st.scout and fs.exists("hive.rare") then
  local f = fs.open("hive.rare", "r"); ui.rare = textutils.unserialize(f.readAll()) or {}; f.close()
end
function ui.scan(r) -- everything up to r blocks away, x to the east and z to the south
  local why = "no answer"
  for _ = 1, 10 do
    tool("scanner")
    local ok, list, reason = pcall(function()
      local g = peripheral.find("geo_scanner")
      local see = g.scanBlocks or g.scan -- Advanced Peripherals 0.8, and before
      if see then return see(r) end
      local can = {}
      for name in pairs(g) do can[#can + 1] = name end
      table.sort(can)
      error("it only knows " .. table.concat(can, ", "), 0)
    end)
    if list == "Terminated" then error(list, 0) end
    if ok and type(list) == "table" then return list end
    why = ok and reason or list
    sleep(1) -- it rests for two seconds between scans
  end
  error("The Geo Scanner does not work: " .. tostring(why), 0)
end
function ui.facing() -- on the dock: the scanner thinks in north and south, the chest behind us tells which way we stand
  face(2)
  local _, chest = turtle.inspect()
  face(0)
  local h, n = nil, 0
  for _, b in ipairs(ui.scan(1)) do
    for k = 0, 3 do if b.y == 0 and b.name == chest.name and b.x == -DIR[k][1] and b.z == -DIR[k][2] then h, n = k, n + 1 end end
  end
  if n ~= 1 then error("Only my own storage chest may stand next to me, no other one like it", 0) end
  return h
end
function JOBS.scout()
  for tool_, what in pairs({ pickaxe = "a plain diamond pickaxe", scanner = "a Geo Scanner (Advanced Peripherals)" }) do
    if not tool(tool_) then error("I need " .. what, 0) end
  end
  if not st.home then
    if not st.dock then error("Where is my dock? Type it in under SETTINGS", 0) end
    st.home = { x = st.dock.x, y = st.dock.y, z = st.dock.z, h = ui.facing() }
  end
  st.y0 = st.home.y; save()
  local f, s = DIR[st.home.h], DIR[(st.home.h + 1) % 4]
  local function middle(v) return v - v % 16 + 8 end -- of the chunk
  local cx, cz = middle(st.home.x) - st.home.x, middle(st.home.z) - st.home.z
  local a0, b0 = cx * f[1] + cz * f[2], cx * s[1] + cz * s[2]
  local layers = {}
  for _, y in ipairs({ 105, 89, 121, 73 }) do if y - st.y0 < -st.depth then layers[#layers + 1] = y - st.y0 end end -- where most of it is comes first
  if not layers[1] then error("My dock is too low: put it above Y 131, best on the surface", 0) end
  if not layers[4] then ui.complain("My dock is below Y 132: I only look at what is deeper than me") end
  local rows, cols = st.scout[1], st.scout[2]
  local total = #layers * rows * cols
  local function place(n) -- back and forth, one layer after the other
    n = n - 1
    local lane = math.floor(n / rows) % cols
    local row = lane % 2 == 0 and n % rows or rows - 1 - n % rows
    return a0 + 16 * row, b0 + 16 * lane, layers[math.floor(n / (rows * cols)) + 1]
  end
  local called = os.clock()
  local function report() -- with a Chunk Controller: the only moment in which the control room hears us, and we hear it
    if not st.chunky then return end
    ui.call(); ui.heard = false
    for _ = 1, 8 do if ui.heard then sleep(2); break end sleep(0.25) end
    called = os.clock()
  end
  local function walk(axis, to, plus, minus)
    while st[axis] ~= to do
      if os.clock() - called > 60 then report() end
      check()
      face(to > st[axis] and plus or minus)
      travel()
      if st.y < st.level then move("up", 2) end -- back up after passing below something
    end
  end
  local function look()
    local x, y, z = st.home.x + st.a * f[1] + st.b * s[1], st.home.y + st.y, st.home.z + st.a * f[2] + st.b * s[2]
    local here, changed = {}, false
    for _, b in ipairs(ui.scan(8)) do if isRare(b) then here[("%d %d %d"):format(x + b.x, y + b.y, z + b.z)] = { x + b.x, y + b.y, z + b.z, b.name } end end
    for i = #ui.rare, 1, -1 do -- what we saw here before and is gone now, has been mined
      local v = ui.rare[i]
      for key, c in pairs(v.cells) do
        if here[key] then here[key] = nil
        elseif math.abs(c[1] - x) <= 8 and math.abs(c[2] - y) <= 8 and math.abs(c[3] - z) <= 8 then v.cells[key], v.n, changed = nil, v.n - 1, true end
      end
      if v.n < 1 then table.remove(ui.rare, i) end
    end
    for key, c in pairs(here) do
      local vein
      for _, v in ipairs(ui.rare) do if math.abs(v.x - c[1]) <= 4 and math.abs(v.y - c[2]) <= 4 and math.abs(v.z - c[3]) <= 4 then vein = v; break end end
      if not vein then
        vein = { x = c[1], y = c[2], z = c[3], n = 0, cells = {}, name = c[4]:gsub("^.*:", ""):gsub("_.*$", "") }
        ui.rare[#ui.rare + 1] = vein
      end
      vein.cells[key], vein.n, changed = c, vein.n + 1, true
    end
    if changed then local out = fs.open("hive.rare", "w"); out.write(textutils.serialize(ui.rare)); out.close() end
  end
  if st.next > total then st.next = 1 end
  st.out = true
  st.level = select(3, place(st.next)); save() -- only changed in the dock column
  while st.next <= total do
    local a, b, y = place(st.next)
    say(("Tunnel %d/%d"):format(st.next, total))
    if y ~= st.level then
      walk("b", 0, 1, 3); walk("a", column(), 0, 2)
      st.level = y; save()
    end
    check(); goY(y)
    walk("b", b, 1, 3); walk("a", a, 0, 2)
    look()
    st.next = st.next + 1; save()
    report()
  end
  goHome(); service()
  st.next, st.order = 1, "home"; save() -- GO looks again, and forgets what was mined
  return ("Done: %d veins of rare ore, see STATS, RARE"):format(#ui.rare)
end

function JOBS.mine() -- 1x1 tunnels, like a player: out along one, back along the next, best height first
  if st.scout then return JOBS.scout() end
  local ceil = -(st.depth or -st.level) -- nothing is dug above this
  local function ore(b, _, _, y)
    if y > ceil then return end
    return (custom(b) or isOre(b)) and "enter" or nil -- the choices set the heights; any ore on the way is taken
  end
  local north = st.scan and st.home and st.home.h
  if st.scan then
    local n = 0
    while not tool("scanner") do
      check()
      say("! Give me a Geo Scanner, or turn it off in my SETTINGS"); sleep(5)
      n = n + 1
      if n % 12 == 0 then store.restock() end -- the storage may have one by now
    end
    north = north or ui.facing()
    tool("pickaxe")
  end
  if not st.y0 and not st.all then -- no GPS: measure the height from bedrock, straight down our own hole
    say("Measuring height")
    local ok, why
    leave()
    repeat check(); ok, why = move("down") until not ok
    if why ~= "minecraft:bedrock" then goHome(); error("Blocked by " .. tostring(why):gsub("^.*:", ""):gsub("_", " ") .. " under the dock", 0) end
    st.y0 = -61 - st.y; save() -- bedrock is uneven, its top lies between Y -64 and -60: right to about 2 blocks
  end
  -- (with a scanner, which sees 8 blocks up and down: 16 apart, the last ones at the very ends)
  local step = st.scan and 16 or 4
  -- Layers four blocks apart around the best height of every chosen ore, taking turns between the ores
  local layers = {}
  local function layer(y, low, high) -- y is relative to the dock
    if st.scan and high >= low then y = math.max(low, math.min(high, y)) end
    if y > high or y < low then return end
    for _, l in ipairs(layers) do if math.abs(l - y) < (st.scan and 8 or 3) then return end end
    layers[#layers + 1] = y
  end
  local top = ceil - 1 -- room for the upper half of the tunnel
  if st.all then
    local low = st.y0 and -59 - st.y0 or -400
    for y = st.scan and top - 7 or top, st.scan and low - 8 or low, -step do layer(y, low, top) end
  else
    for k = 0, 40 do for o in st.ores:gmatch("%S+") do
      local range = band(o)
      local low, high = math.max(range[1], -59) - st.y0, math.min(range[2] - st.y0, top)
      local best = math.max(low, math.min(high, (BEST[o] or math.floor((range[1] + range[2]) / 2)) - st.y0))
      if low <= high then layer(best + step * k, low, high); layer(best - step * k, low, high) end
    end end
  end
  if not layers[1] then goHome(); error("None of the chosen ores are below me", 0) end
  if st.plan ~= st.ores then st.plan, st.next = st.ores, 1 end -- other ores, other layers
  local lanes = math.ceil(st.size / 17) -- with a scanner
  local pairsPerLayer = math.max(1, st.scan and math.ceil(lanes / 2) or math.ceil(st.size / 8))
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
  local function inside(a, b) return a >= 1 and a <= st.length + 2 and b >= st.shift - 2 and b <= st.shift + st.size + 1 end -- stay where chunks are loaded
  local function chosen(b) -- worth a detour?
    if custom(b) then return true end
    if not isOre(b) then return false end
    if st.all then return true end
    for _, o in ipairs(ORES) do if o == "other" or hasWord(b.name, o) then return has(st.ores, o) end end
  end
  local function look() -- scan, then dig to every chosen ore, always the nearest one next, and come back
    local a0, b0, y0, f, s = st.a, st.b, st.y, DIR[north], DIR[(north + 1) % 4]
    local list, rare = {}, false
    for _, o in ipairs(ui.scan(8)) do
      local at = { a0 + o.x * f[1] + o.z * f[2], b0 + o.x * s[1] + o.z * s[2], y0 + o.y }
      local tags = {}
      for k, v in pairs(o.tags or {}) do if tostring(k):find("c:ores$") or tostring(v):find("c:ores$") then tags["c:ores"] = true end end -- a list here, a set when we inspect
      local b = { name = o.name, tags = tags }
      if isRare(b) then
        if not rare then rare = true; note(b, "up", at) end
      elseif at[3] <= ceil and inside(at[1], at[2]) and chosen(b) then list[#list + 1] = at end
    end
    tool("pickaxe") -- at once: it is our sword too
    while list[1] do
      local best, near
      for i, c in ipairs(list) do
        local far = math.abs(c[1] - st.a) + math.abs(c[2] - st.b) + math.abs(c[3] - st.y)
        if not near or far < near then best, near = i, far end
      end
      local c = table.remove(list, best)
      check()
      local ok, why = pcall(around, c[1], c[2], c[3], ceil)
      if not ok and not tostring(why):find("^Blocked") then error(why, 0) end -- one we cannot reach is left where it is
    end
    around(a0, b0, y0, ceil)
  end
  local function drive(a, stop, eyes) -- one tunnel; up, ahead and down are seen without turning
    while st.a ~= a do
      if stop and stop() then return true end
      face(a > st.a and 0 or 2)
      check()
      local ok, ahead = turtle.inspect()
      if ok and ahead.name == "minecraft:lava" then lava(ahead, "forward") end
      local hit = ok and ore(ahead, 0, 0, st.y) ~= nil
      driving = true; travel(); driving = false
      if st.y < st.level then move("up", 2) end -- back up after passing below something
      follow(ore, 0, not hit and "ends" or nil)
      if eyes and st.y == st.level and (st.a % 17 == 8 or st.a == st.length and st.length % 17 < 8) then look() end
    end
  end
  -- Lava hunt: when fuel gets low, fetch a full tank from the depth where caves are filled with lava
  local function full() return fuel() > turtle.getFuelLimit() - 1000 end
  local function isLava(ok, b) return ok and b.name == "minecraft:lava" and b.state and b.state.level == 0 end
  local function drink(depth) -- empty the pool around us, deeper and deeper, until the tank is full
    check()
    local function try(d)
      if full() then return end
      local ok, b = turtle["inspect" .. SFX[d]]()
      if not isLava(ok, b) then return end
      lava(b, d)
      local a, c = cell(d)
      if not full() and depth < 12 and inside(a, c) and move(d) then
        drink(depth + 1)
        if d == "up" then must("down") elseif d == "down" then must("up") else back() end
      end
    end
    try("up"); try("down")
    for _ = 1, 4 do try("forward"); turn(true) end
  end
  local function sip() -- used at every step of the search: true when the tank is full
    for _, d in ipairs({ "forward", "up", "down" }) do
      if isLava(turtle["inspect" .. SFX[d]]()) then drink(0); break end
    end
    return full()
  end
  if canHunt() and fuel() < 5000 and -55 - st.y0 <= ceil then
    if not emptyBucket() then say("! Give me an empty bucket to fetch lava"); sleep(4)
    else
      say("Lava hunt")
      if st.home then
        local f, s = DIR[st.home.h], DIR[(st.home.h + 1) % 4]
        for _, l in ipairs(st.lava or {}) do -- pools we know in our own area first
          local dx, dz, y = l.x - st.home.x, l.z - st.home.z, l.y - st.home.y
          local a, b = dx * f[1] + dz * f[2], dx * s[1] + dz * s[2]
          if not l.dry and not full() and inside(a, b) and y <= ceil then
            local before = fuel()
            goB(st.shift); goA(column()); goB(0)
            st.level = y; save(); goY(y)
            goB(b); goA(a)
            drink(0)
            if fuel() <= before + 500 then l.dry = true end
          end
        end
      end
      local lanes = math.max(2, math.ceil(st.size / 3))
      st.hunt = st.hunt or 0
      if not full() then
        goB(st.shift); goA(column()); goB(0)
        st.level = -55 - st.y0; save(); goY(st.level)
        goB(st.shift); goA(1)
      end
      while not full() and st.hunt < lanes do
        goB(st.shift + math.min(st.size - 1, st.hunt * 3))
        if drive(st.length, sip) then break end
        goB(st.shift + math.min(st.size - 1, st.hunt * 3 + 3))
        if drive(1, sip) then break end
        st.hunt = st.hunt + 2; save()
      end
      if st.hunt >= lanes and not full() and fuel() < 5000 then
        st.dry = true; save()
        say("! No lava in my area, I will use coal"); sleep(4)
      end
      goB(st.shift); goA(column()); goB(0)
    end
  end
  while st.next <= total do
    local k = st.next - 1
    local n = math.floor(k / pairsPerLayer) + 1
    local level = layers[n]
    if level ~= st.level then -- next layer: change height in the dock column
      goB(st.shift); goA(column()); goB(0)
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
    local out, back_ = st.shift + math.floor(first * gap), st.shift + math.min(st.size - 1, math.floor((first + 1) * gap))
    if st.scan then
      local function middle(lane) return st.shift + math.floor((lane + 0.5) * st.size / lanes) end
      out = 2 * (k % pairsPerLayer)
      back_ = middle(math.min(out + 1, lanes - 1)); out = middle(out)
    end
    goA(1); goB(out); drive(st.length, nil, st.scan)
    goB(back_); drive(1, nil, st.scan and out ~= back_)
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
  local function block() local slot; each(function(n, s) if roofBlock(n) then slot = slot or s end end); return slot end
  local function roof(i, sapling) -- from the lane, facing the spot; ends in the same place
    local want = sapling:gsub("^.*:", "") == "oak_sapling"
    if (st.roof[i] or false) == want then return true end
    goY(ROOF); face(1) -- look first: mostly it is still there, and then no block is needed
    local ok, b = turtle.inspect()
    local there = ok and not tag(b, "leaves")
    local slot = want and not there and block()
    if slot then
      if ok then turtle.dig() end
      turtle.select(slot); there = turtle.place(); ui.rest()
    elseif not want and ok and JUNK[b.name] then turtle.dig() end
    if not want or there then st.roof[i] = want end
    goY(0); face(1)
    return not want or there or slot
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
    if slot then turtle.select(slot); turtle.place(); ui.rest() end
    if turtle.detect() then planted = planted + 1 end
  end
  st.bare = noBlocks or nil -- the storage may have some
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
    if blocked then say((blocked == "a mob" and "" or "! ") .. "Pickup blocked by " .. blocked); sleep(3) end -- a mob walks off by itself
    loop({ 3, 1, 2, long, 1, 1 }) -- the row on the open side, on the way home
  end
  lane(1)
  tossWood()
  goHome(); service()
  if noBlocks and not block() then say("! Oak needs a roof: put 8 cobblestone in me"); sleep(3) end
  say(planted == 0 and "! Out of saplings (oak, birch, spruce, jungle)" or ("Growing %d/%d"):format(planted, st.size))
  for _ = 1, 180 do if st.order == "home" or pending then break end sleep(1) end
end

local farmGrowth = {} -- per plot: ages added up, and plants seen this round
local farmRows, farmNext = {}, 1 -- result per row of the field, and the row to go on with after a trip home
local refusedSeeds = {} -- what the altar would not make, until the next restart
function JOBS.farm() -- 9x9 plots in a line or a square; every round checks every block, so it builds, repairs and harvests alike
  local crops = words(st.crops)
  local seed, ripe, fruit -- of the plot we are over
  local missing, planted, total = {}, 0, 0
  local spell -- the mystical crop of this plot, nil for ordinary ones
  local lack, need, dark = {}, {}, 0 -- seeds, magic blocks and essences, and torches that we could have used
  local soil_ = {} -- what we did to the ground: "ahead,right" = what is under it, and the level of the farmland
  if fs.exists("hive.soil") then
    local f = fs.open("hive.soil", "r"); soil_ = textutils.unserialize(f.readAll()) or {}; f.close()
  end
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
  local more = 0 -- growth accelerators that could still go in
  local LAYERS = 3 -- under each plant; each one gives a growth tick every 10 seconds, and beyond three we cannot harvest fast enough
  local function under() -- what enrich() did here: the crux or "-", how many accelerators below it, and the level of the farmland
    local crux, n, level = (soil_[st.a .. "," .. st.b] or "- 0 0"):match("(%S+) (%d) (%d)")
    return crux, tonumber(n), tonumber(level)
  end
  local function ready() -- there is a seed, and what it cannot grow without
    if not find(seed) then return false end
    local crux = spell and cruxOf(spell)
    if not crux or under() == crux then return true end
    if find(crux) then return true end
    need[crux] = (need[crux] or 0) + 1
    return false
  end
  local function enrich() -- nothing grows below us now: the moment to improve the ground
    local was, n, top = under()
    local crux, level, goal = ready() and cruxOf(spell), farmlandOf(spell), st.deep and LAYERS or 1
    local old, had = top, n
    if crux and was ~= crux or n < goal and find(ACCEL) then
      crux = crux or was ~= "-" and was or nil -- do not lose one that is there
      local layers = math.min(math.max(goal, n), n + count(ACCEL))
      local deep = layers + ((crux or cruxOf(spell)) and 1 or 0) -- leaves room for a crux
      must("down")
      for _ = 1, deep do must("down") end -- takes out what is there
      n, was = 0, "-"
      for k = deep, 1, -1 do
        local name = k == 1 and deep > layers and (crux or "minecraft:dirt") or ACCEL
        local ok, b = turtle.inspectDown()
        if not (ok and b.name == name) then clear(); if find(name) then turtle.placeDown() end; ok, b = turtle.inspectDown() end
        if ok and b.name == ACCEL then n = n + 1 elseif ok and b.name == crux then was = crux end
        must("up")
      end
      use("minecraft:dirt", "dirt"); must("up")
      top = 0
    end
    if n < 1 then need[ACCEL] = (need[ACCEL] or 0) + 1 end
    more = more + math.max(0, LAYERS - n)
    if level and top ~= level then
      local essence = ESSENCE[level]
      if not find(essence) then need[essence] = (need[essence] or 0) + 1
      elseif tool("hoe") then
        turtle.digDown() -- tills the earth two below, if it is not farmland yet
        if find(essence) and turtle.placeDown() then top = level end
      end
    end
    if crux and was == crux or top ~= old or n ~= had then
      soil_[st.a .. "," .. st.b] = was .. " " .. n .. " " .. top
      local f = fs.open("hive.soil", "w"); f.write(textutils.serialize(soil_)); f.close()
    end
  end
  local function plant()
    total = total + 1
    if spell then enrich() end
    local seed, target = seed, seed
    if not ready() then
      lack[seed] = (lack[seed] or 0) + 1
      if not (spell and store.mouth) then missing[(seed:gsub("^.*:", ""):gsub("_", " "))] = true end
      if not spell or not find(INFERIUM) then return end
      seed = INFERIUM -- better than bare ground, until there are enough seeds
    end
    if turtle.placeDown() then planted = planted + (seed == target and 1 or 0); return end
    for try = 1, 2 do
      if tool("hoe") then turtle.digDown() else missing["diamond hoe"] = true; return end -- tills the earth two below
      if find(seed) and turtle.placeDown() then planted = planted + (seed == target and 1 or 0); return end
      if try == 1 then must("down"); soil(); must("up") end
    end
  end
  local rows, cols = (st.plots or { st.size, 1 })[1], (st.plots or { st.size, 1 })[2]
  -- Plot 1 has a pond of three blocks in a row: with a source at both ends, the middle one fills itself again and again.
  local function source(ok, b) return ok and b.name == "minecraft:water" and not (b.state and (b.state.level or 0) > 0) end
  local function draw() -- have a full bucket, from the pond if need be; ends where it began, one block above the plants
    if find("minecraft:water_bucket") then return true end
    if not find("minecraft:bucket") then return false end
    local a, b = st.a, st.b
    goA(6); goB(4); must("down")
    if source(turtle.inspectDown()) and find("minecraft:bucket") then turtle.placeDown() end
    must("up"); goA(a); goB(b)
    return find("minecraft:water_bucket")
  end
  local function well(p, x) -- standing over the middle of plot p (x = 4), or over an end of the pond (x = 3 or 5)
    clear(); must("down")
    local ok, b = turtle.inspectDown()
    local good = source(ok, b) or x == 4 and ok and b.name == "minecraft:water"
    if not good then
      local fills = p == 0 and x == 4 and st.pond -- flows in from both sides
      must("up")
      local full = fills or draw() -- water first: no hole without it
      if full then
        must("down"); clear(); must("down") -- the hole needs a floor
        if not turtle.detectDown() then use("minecraft:dirt", "dirt") end
        must("up")
        st.leak = nil
        if fills then sleep(1)
        elseif find("minecraft:water_bucket") then
          local poured, why = turtle.placeDown()
          if not poured then st.leak = "cannot pour water: " .. tostring(why) end
        end
        ok, b = turtle.inspectDown()
        good = source(ok, b) or x == 4 and ok and b.name == "minecraft:water"
        if not good then st.leak = st.leak or "it does not stay in plot " .. p + 1; missing["help with water, " .. st.leak] = true end
      else missing["water bucket"] = true; must("down") end
    end
    while good and x == 4 and p == 0 and st.pond and st.linked and (st.spare or 0) > 0 and count("minecraft:bucket") > 1 and find("minecraft:bucket") and turtle.placeDown() do
      st.spare = st.spare - 1; sleep(1) -- it fills itself again
    end
    if x == 4 then st.wet[p] = good or nil
    else st.ends = st.ends or {}; st.ends[x] = good or nil; st.pond = st.ends[3] and st.ends[5] or nil end
    must("up"); save()
  end
  local function water(p, x)
    goY(1); goA(9 * math.floor(p / cols) + 2 + x); goB(9 * (p % cols) + 4) -- the field starts at a = 2
    well(p, x)
  end
  local function tend(x, y, p) -- x, y from 0 to 8 inside plot p
    local info = CROPS[crops[p + 1]] or { crops[p + 1], 7 }
    seed, ripe, fruit = info[1], info[2], info[3]
    spell = magic(seed)
    if y == 4 and (x == 4 or p == 0 and (x == 3 or x == 5) and (st.ends and st.ends[x] or st.pond or find("minecraft:water_bucket"))) then return well(p, x) end -- looked at every round, in case somebody took the water
    local ok, b = turtle.inspectDown()
    if (x == 2 or x == 6) and (y == 2 or y == 6) then -- four torches light every block enough to grow at night
      if ok and b.name:find("torch") then return end
      clear()
      if find("minecraft:torch") and not turtle.placeDown() then must("down"); soil(); must("up"); use("minecraft:torch", "torches") end
      if not find("minecraft:torch") then ok, b = turtle.inspectDown(); if not ok then missing["torches"] = true; dark = dark + 1 end end
      return
    end
    if fruit and y % 3 ~= 1 then -- free row next to the stems, where the fruit appears
      if ok then clear() end
      return
    end
    local g = farmGrowth[p + 1] or { 0, 0 }
    farmGrowth[p + 1] = g
    g[2] = g[2] + 1
    local foreign = false -- another crop, from before this plot was changed
    for k, v in pairs(CROPS) do if ok and k ~= crops[p + 1] and b.name:find(v[4] .. "$") then foreign = true end end
    local other = ok and magic(b.name)
    if other and b.name ~= seed:gsub("_seeds$", "_crop") then foreign = true end
    if other and other.tier <= 5 and (b.state and b.state.age or 7) < 7 and not (foreign and ready()) and (find(FERTILIZERS[1]) or find(FERTILIZERS[2])) then
      turtle.placeDown(); ok, b = turtle.inspectDown()
    end
    if foreign and not ready() and not (other and b.state and b.state.age == 7) then -- let it stand until there are seeds for the new one
      lack[seed] = (lack[seed] or 0) + 1; total = total + 1
      if not (spell and store.mouth) then missing[(seed:gsub("^.*:", ""):gsub("_", " "))] = true; planted = planted + 1 end
      return
    end
    if ok and not foreign then
      if b.state and b.state.age then g[1] = g[1] + math.min(1, b.state.age / ripe) elseif b.name:find("stem") then g[1] = g[1] + 1 end
      if b.name:find("stem") or (b.state and b.state.age and (fruit or b.state.age < ripe)) then
        total, planted = total + 1, planted + 1
        return
      end
    end
    if ok then clear() end
    plant()
  end

  -- The infusion altar stands behind plot 1, its eight pedestals around it. A seed takes one base on the altar, four of its
  -- material and four essences on the pedestals, and a redstone pulse, which we give it from above.
  local RING = { { -3, 0 }, { -2, 2 }, { 0, 3 }, { 2, 2 }, { 3, 0 }, { 2, -2 }, { 0, -3 }, { -2, -2 } }
  local function infuse(id, n, essence, mat) -- everything is on board; returns how many seeds we made
    local ca, cb, base, made = 9 * rows + 6, 4, MA .. (magic(id).mob and "soulium_seed_base" or "prosperity_seed_base"), 0
    mat = mat:match("^[^{]+")
    local function over(spot) goA(ca + spot[1]); goB(cb + spot[2]) end
    local function stand(name) -- the altar or a pedestal below us, built if need be
      local ok, b = turtle.inspectDown()
      if ok and b.name == name then return true end
      clear()
      if find(name) and turtle.placeDown() then return true end
      missing["a free spot for the altar, behind plot 1"] = true
      st.altar = nil; save()
      return false
    end
    local function put(name) -- take out what an earlier, broken off round left there
      if find(name) and turtle.dropDown(1) then return true end
      turtle.suckDown(); turtle.suckDown()
      return find(name) and turtle.dropDown(1)
    end
    goA(1); goY(1)
    while made < n do
      check(200)
      say(("Infusing %s %d/%d"):format(magic(id).name:gsub("_", " "), made + 1, n))
      for i, spot in ipairs(RING) do
        over(spot)
        if not stand(PEDESTAL) or not put(i % 2 == 1 and mat or essence) then return made end
      end
      over({ 0, 0 })
      if not stand(ALTAR) or not put(base) then return made end
      if not st.altar then st.altar = true; save() end
      local had = count(id)
      redstone.setOutput("bottom", true); sleep(1); redstone.setOutput("bottom", false)
      for _ = 1, 20 do
        local list = peripheral.call("bottom", "list")
        if type(list) ~= "table" or list[2] or not list[1] then break end
        sleep(1)
      end
      turtle.suckDown()
      if count(id) == had then -- the altar did not want this: collect everything again
        turtle.suckDown()
        for _, spot in ipairs(RING) do over(spot); turtle.suckDown() end
        refusedSeeds[id] = true
        return made
      end
      made = made + 1
    end
    return made
  end
  local function study() -- at the dock: make seeds for the empty spots, cheapest crops first
    local list, total = {}, 0
    for id in pairs(lack) do local m = magic(id); if m and m.mat and not refusedSeeds[id] then list[#list + 1] = id end end
    table.sort(list, function(p, q) if magic(p).tier ~= magic(q).tier then return magic(p).tier < magic(q).tier end return p < q end)
    for _, id in ipairs(list) do
      if not store.find() or st.order == "home" or pending then break end
      local m, n = magic(id), math.min(lack[id], magic(id).mob and 2 or cruxOf(magic(id)) and 1 or 8) -- soul jars do not stack
      local stones = st.altar and 0 or 8
      if stones > 0 then
        for name, k in pairs({ [ALTAR] = 1, [PEDESTAL] = 8 }) do
          k = k - count(name)
          if k > 0 and select(2, store.have(name, k, 0)) < k then n = 0 end
        end
      end
      local essence, base, mat, got = ESSENCE[m.tier], MA .. (m.mob and "soulium_seed_base" or "prosperity_seed_base"), nil, 0
      if n > 0 and cruxOf(m) and count(cruxOf(m)) == 0 then _, n = store.have(cruxOf(m), 1, 1) end -- useless without
      if n > 0 then mat, got = store.have(m.mat, 4 * n, 1); n = math.min(n, math.floor(got / 4)); if n < 1 then lacks("4 " .. nice(m.mat)) end end
      if n > 0 then _, got = store.have(essence, 4 * n, 1); n = math.min(n, math.floor(got / 4)) end
      if n > 0 then _, got = store.have(base, n, 1); n = math.min(n, got) end
      store.unbench()
      if n > 0 then
        store.give()
        if stones > 0 then store.take(ALTAR, 1); store.take(PEDESTAL, 8) end
        n = math.min(n, store.take(base, n), math.floor(store.take(essence, 4 * n) / 4), math.floor(store.take(mat, 4 * n) / 4))
        if n > 0 then total = total + infuse(id, n, essence, mat) end
        goHome(); service()
      end
    end
    return total
  end

  st.wet, st.ends = st.wet or {}, st.ends or {}
  -- Water belongs at both ends of the pond. Older versions poured it in the middle of the plots: that can be moved.
  local function poured() local n = 0; for p = 0, st.size - 1 do if st.wet[p] then n = n + 1 end end return n end
  local function lacking() -- buckets still needed from a person
    local ends = (st.ends[3] and 1 or 0) + (st.ends[5] and 1 or 0)
    return 2 - ends - count("minecraft:water_bucket") - (count("minecraft:bucket") > 0 and poured() or 0)
  end
  local function salvage() -- scoop the middle of a plot, plot 1 last
    if find("minecraft:water_bucket") then return true end
    for p = st.size - 1, 0, -1 do
      if st.wet[p] and find("minecraft:bucket") then
        goY(1); goA(9 * math.floor(p / cols) + 6); goB(9 * (p % cols) + 4); must("down")
        if source(turtle.inspectDown()) and find("minecraft:bucket") then turtle.placeDown() end
        st.wet[p] = nil
        must("up"); save()
        if find("minecraft:water_bucket") then return true end
      end
    end
    return false
  end
  if not st.pond and farmNext == 1 then
    for k = 1, 60 do -- say so before the long round begins, not after it
      local n = lacking()
      if n <= 0 or st.order == "home" or pending then break end
      say(("! Put %d water bucket%s in me%s"):format(n, n == 1 and "" or "s", st.linked and " or in the storage" or "")); sleep(2)
      if k % 5 == 0 then store.restock() end
    end
  end
  goA(1); goY(1) -- the coal chest is above the dock, so step out first
  if not st.pond and lacking() <= 0 then
    check(200)
    for _, x in ipairs({ 3, 5 }) do if not st.ends[x] and salvage() then water(0, x) end end
  end
  for p = 0, st.size - 1 do if not st.wet[p] then check(200); water(p, 4) end end
  local deep, wide = 9 * rows, 9 * cols
  for a = farmNext, deep do
    say(("%s %d%%"):format("Farming", math.floor(100 * a / deep)))
    farmNext = a
    goA(a + 1)
    planted, total = 0, 0
    local up = st.b < wide / 2 -- start from the nearest side
    for step = 0, wide - 1 do
      local b = up and step or wide - 1 - step
      goB(b); check(150); tend((a - 1) % 9, b % 9, math.floor((a - 1) / 9) * cols + math.floor(b / 9))
    end
    farmRows[a] = { planted, total }
  end
  farmNext = 1
  st.grow = st.grow or {}
  for p, g in pairs(farmGrowth) do if g[2] > 0 then st.grow[p] = math.floor(100 * g[1] / g[2] + 0.5) end end
  farmGrowth = {}
  tool("pickaxe")
  planted, total = 0, 0
  for a = 1, deep do
    local row = farmRows[a] or { 0, 1 } -- not seen since a restart: count it as unfinished
    planted, total = planted + row[1], total + row[2]
  end
  st.full = planted == total
  st.short = next(missing) ~= nil or next(need) ~= nil
  st.lack, st.need, st.more, st.dark = lack, need, more, dark; save()
  goHome(); service()
  local made = next(lack) and study() or 0
  need = {}
  for n in pairs(missing) do need[#need + 1] = n end
  table.sort(need)
  if need[1] then say("! Farm needs " .. table.concat(need, ", ") .. (store.why() and " (storage " .. store.why() .. ")" or "")); sleep(4)
  elseif store.why() then say("Storage " .. store.why()); sleep(4) end
  if next(refusedSeeds) then say("! The altar refused " .. nice(next(refusedSeeds))); sleep(4) end
  local mixed = false
  for _, c in ipairs(crops) do if c ~= crops[1] then mixed = true end end
  local title = mixed and "Crops" or crops[1]:gsub("^.*:", ""):gsub("_seeds$", "")
  say(("%s %d/%d"):format(title, planted, total))
  st.fresh = nil
  if made > 0 then return end -- plant them now
  local had = count("minecraft:water_bucket")
  for _ = 1, store.magic() and 60 or need[1] and 120 or st.full and 900 or 300 do 
    if st.order == "home" or pending or st.fresh or not st.pond and count("minecraft:water_bucket") > had then break end -- new water: use it now
    sleep(1)
  end
end

-- Animals in a pen of size x size, the fence around it starting two blocks ahead of the dock. We fly two blocks above
-- the ground: from there a turtle reaches adults, and no piglets or chicks (calves and lambs need a floor half a block lower).
function JOBS.ranch()
  local food, n, fed, empty = "minecraft:" .. FOOD[st.crop], st.size, 0, false
  local function pick(name) for s = 1, 16 do local i = turtle.getItemDetail(s); if i and i.name == name then turtle.select(s); return true end end end
  local function meat() return count("minecraft:beef") + count("minecraft:mutton") + count("minecraft:porkchop") + count("minecraft:chicken") end
  local function sweep(fn) -- over every block of the pen, until fn returns true
    for a = 3, n + 2 do
      goA(a)
      local up = st.b < n / 2
      for i = 0, n - 1 do goB(up and i or n - 1 - i); check(80); if fn() then return true end end
    end
  end
  if st.crop == "goat" then meat = function() return 0 end end -- goats drop nothing to count, so they are only bred
  goA(1); goY(2)
  say("Feeding")
  for _ = 1, 2 do sweep(function() -- twice, because they walk around
    if st.crop == "sheep" and pick("minecraft:shears") then turtle.placeDown() end
    if not pick(food) then empty = true; return end
    local had = count(food)
    turtle.placeDown()
    if count(food) < had then fed = fed + 1 end -- only an adult that is ready to breed eats
  end) end
  local extra, killed = st.crop ~= "goat" and fed - st.keepers - 1 or 0, 0
  if extra > 0 then
    say(("Harvesting %d"):format(extra))
    for _ = 1, 20 do check(80); sleep(1) end -- let them find each other first
    for _ = 1, 4 do
      if sweep(function()
        for _ = 1, 6 do
          local had = meat()
          if not turtle.attackDown() then break end
          if meat() > had then killed = killed + 1; break end
          sleep(0.5)
        end
        return killed >= extra
      end) then break end
    end
  end
  goHome(); service()
  if empty then say("! Ranch needs " .. FOOD[st.crop]:gsub("_", " ")); sleep(4) end
  say(("Herd %d/%d"):format(fed, st.keepers))
  for _ = 1, 330 do if st.order == "home" or pending then break end sleep(1) end -- they can breed again after five minutes
end

local calls, served = {}, {} -- who asked for fuel and when; when we last went there
function JOBS.tank()
  if not st.home then say("! Tanker needs the GPS"); sleep(10); return end
  for _ = 1, 60 do
    if st.order == "home" or pending then return end
    local pot, wrong = scoop()
    local units, full, empty = 0, count(LAVA), count(BUCKET)
    for n, k in pairs(UNITS) do units = units + k * count(n) end
    local able, short = units > 0 and (units >= 2000 or not pot), pot and empty == 0 and full < 8 -- short of buckets to fill
    local pick, fetch
    for id, c in pairs(calls) do
      local bring = c.need and able
      if (bring or short and c.cans > 0) and os.clock() - c.at < 20 and os.clock() - (served[bring and id or "cans" .. id] or -1000) > 600
        and (not pick or bring and fetch or bring == not fetch and c.at < pick.at) then pick, fetch = c, not bring end
    end
    if wrong then say("! " .. wrong)
    elseif pot and empty == 0 and (st.box or 0) < 1 and not pick then say(units >= 2000 and "! Out of empty buckets, add more" or "! Out of buckets, add empty ones") -- the chest could hold more
    elseif pot and full >= 12 then say((st.box or 0) < 1 and "Filling the chest" or "Docked, all full of lava")
    elseif units == 0 then
      say(pot and "Docked, waiting for lava" or "! No lava or coal in my chest")
    else say((full > 0 and ("Docked with %d lava"):format(full) or "Docked with coal")) end
    if pick then
      local f, s = DIR[st.home.h], DIR[(st.home.h + 1) % 4]
      local dx, dz = pick.x - st.home.x, pick.z - st.home.z
      local a, b, y = dx * f[1] + dz * f[2], dx * s[1] + dz * s[2], pick.y - st.home.y + 2
      local trip = 2 * (math.abs(a) + math.abs(b) + math.abs(y) + 60)
      burn(trip)
      if fuel() < trip then say("! Tanker needs more lava or coal"); sleep(5); return end
      served[fetch and "cans" .. pick.id or pick.id] = os.clock()
      say((fetch and "Fetching empty buckets at " or "Flying to ") .. pick.name)
      fly(a, b, y)
      if peripheral.hasType("bottom", "inventory") then
        local _, there, items = contents("bottom")
        local keep, given = {}, pick.need and there or 2000 -- two buckets of lava are enough, or as much coal
        for _, n in ipairs({ LAVA, "minecraft:coal_block", "minecraft:blaze_rod", "minecraft:charcoal", "minecraft:coal" }) do
          keep[n] = count(n)
          while given < 2000 and keep[n] > 0 do keep[n], given = keep[n] - 1, given + UNITS[n] end
        end
        each(function(n) keep[n] = keep[n] or count(n) end) -- twigs and saplings from leaves stay with us
        if items["minecraft:bucket"] then for _ = 1, 15 do if not hasRoom() or not turtle.suckDown() then break end end end
        each(function(n) -- the gift, and whatever came along with the empty buckets
          local spare = n ~= BUCKET and count(n) - (keep[n] or 0) or 0
          if spare > 0 then turtle.dropDown(math.min(spare, turtle.getItemCount())) end
        end)
      else say("! No fuel chest on top of " .. pick.name); sleep(6) end
      return
    end
    if pot and full >= 12 and (st.box or 0) < 1 then return "Filling the chest" end -- make room on board
    sleep(1)
  end
end

---- finding our place again
local function locate() local x, y, z = gps.locate(2); if x then return { x = x, y = y, z = z } end end
local atDock, findHome, findPlace
do -- the names in here are out of reach further down, which keeps us under the 200 (test/locals.py)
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
function atDock()
  for _ = 1, 4 do
    if peripheral.hasType("back", "inventory") then
      st.a, st.b, st.y, st.h = 0, 0, 0, 0
      if st.placed then -- maybe another dock: look again where we are, and which way we stand
        local p = st.job ~= "gps" and locate()
        if p then
          if st.home and (p.x ~= st.home.x or p.y ~= st.home.y or p.z ~= st.home.z) then st.next = 1 end
          st.home, st.dock = nil, st.dock and p
        end
        st.placed, st.op, st.real, st.seek = nil, nil, nil, nil
      end
      save(); return true
    end
    turtle.turnRight()
  end
end
function findHome() -- on the dock: learn the real coordinates as soon as there is a GPS
  if st.home and not st.dock or st.job == "gps" then return end
  local p = locate()
  st.nogps = not p and rednet.isOpen() or nil -- somebody could build one: see JOBS.gps
  if not p or st.dock then return end
  if st.job == "tank" then for _ = 1, 3 do if not move("up", 3) then break end end -- clear of walls, if there is room
  else goY(st.level) end -- the heading takes a step sideways, so miners do that underground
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
      for _ = 1, st.aside and st.y >= -2 and 4 or 0 do -- we came up in front of the dock: it is the place above the bridge
        intend("forward")
        if turtle.forward() then
          st.a, st.b = cell("forward"); st.op = nil; save()
          local ok, b = turtle.inspectDown()
          if ok and network(b) and atDock() then seek, st.real = nil, nil; save(); return true end
          back()
        end
        st.op = nil; turn(true)
      end
    end
    goY(st.level)
  end
  for _, off in ipairs({ 0, 1, 3, 2 }) do
    seek = { a = a0, b = b0, off = off }
    st.h = (h0 + off) % 4
    if st.a ~= column() then goB(st.shift); goA(column()) end
    goB(0)
    for ring = 0, 2 do for a = -ring, ring do for b = -ring, ring do
      if math.max(math.abs(a), math.abs(b)) == ring then
        goA(column() + a); goB(b)
        if st.y ~= st.level then goY(st.level) end
        if not turtle.detectUp() and rise() then return true end
      end
    end end end
    goB(0); goA(column()) -- wrong heading: same way back, then try the next one
    if a0 ~= column() then goB(st.shift); goA(a0) end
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
function findPlace()
  settle()
  if st.a == 0 and st.b == 0 and st.y == 0 and atDock() then return true end
  if st.job == "gps" then return true end -- ponytail: trusts settle(). It digs nothing, so the worst that a wrong turn does is a call for help
  if not st.home or st.dock then return peripheral.hasType("back", "inventory") and atDock() or searchHome() end
  if st.job == "mine" then -- any height between the tunnel and the ceiling will do; the tunnel itself may be out of reach
    local ceil = -(st.depth or -st.level)
    st.level = math.min(ceil, math.max(st.y, st.level))
    if inColumn() and st.y > ceil then goY(ceil) end -- in the dock column: no digging sideways here
  end
  if st.job == "tank" then for _ = 1, 6 do if not move("up", 1) then break end end end -- clear of walls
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
end

-- A GPS for a world that has none: four computers with modems, high above the dock and all in its chunk, so that one loaded
-- chunk is enough. Each one starts from a floppy disk that writes its position into it. Seen from the side:
--   modem      <- turtle, second
--   computer   <- turtle, first; and last, to switch it on
--   disk drive <- turtle, third; taken along again afterwards
function JOBS.gps()
  local MODEM, x0, y0, z0 = "^computercraft:wireless_modem", st.dock.x, st.dock.y, st.dock.z
  local function find(pattern)
    local first, n = nil, 0
    for s = 1, 16 do
      local i = turtle.getItemDetail(s)
      if i and i.name:find(pattern) then first, n = first or s, n + i.count end
    end
    if first then turtle.select(first) end
    return n
  end
  local function put(pattern, what) -- in front of us, unless it is there already
    local ok, b = turtle.inspect()
    if ok and b.name:find(pattern) then return b end
    if find(pattern) == 0 then error("I need " .. what .. " for the GPS", 0) end
    if not turtle.place() then error("Cannot place " .. what .. ", is this land protected?", 0) end
    sleep(0.5)
    ok, b = turtle.inspect()
    return ok and b or {}
  end
  local function world(a, b, y)
    local f, s = DIR[st.home.h], DIR[(st.home.h + 1) % 4]
    return x0 + a * f[1] + b * s[1], y0 + y, z0 + a * f[2] + b * s[2]
  end
  local function answers(x, y, z) -- does this one host answer?
    ui.call()
    local GPS, modem = 65534, peripheral.find("modem", function(_, m) return m.isWireless() end)
    if not modem then error("I need a modem myself too", 0) end
    for _ = 1, 8 do
      modem.open(GPS); modem.transmit(GPS, GPS, "PING")
      local timer = os.startTimer(2)
      while true do
        local ev, id, channel, _, m, far = os.pullEvent()
        if ev == "timer" and id == timer then break end
        if ev == "modem_message" and channel == GPS and far and type(m) == "table" and m[1] == x and m[2] == y and m[3] == z then return true end
      end
    end
    return false
  end

  st.built = st.built or 0
  if st.built == 0 and not st.mid then
    if locate() then st.built = 4
    else
      local need = {}
      local function want(pattern, n, what) n = n - find(pattern); if n > 0 then need[#need + 1] = n .. " " .. what end end
      want("^computercraft:computer_", 4, "computers")
      want(MODEM, 4 + (st.chunky and held ~= "modem" and 1 or 0), "modems")
      want("^computercraft:disk_drive$", 1, "disk drive"); want("^computercraft:disk$", 1, "floppy disk")
      if held ~= "pickaxe" then want("^minecraft:diamond_pickaxe$", 1, "diamond pickaxe") end
      if need[1] then say("! To build a GPS I need " .. table.concat(need, ", ")); sleep(10); return end
      if not st.tall then
        say("Climbing, to build a GPS")
        find(MODEM) -- normal modems reach further the higher they hang, ender modems reach everywhere
        local ender = find("^computercraft:wireless_modem_advanced$") >= 4
        local top = math.max(8, ender and 0 or 280 - y0)
        check(2 * top + 200)
        around(1, 0, 0)
        while st.y < top + 7 and move("up", 3) do end
        if st.y < 10 and not pcall(rise, 10) then error("I need open sky above my dock to build a GPS", 0) end
        st.tall = math.min(top, st.y - 7); save()
      end
    end
  end
  local sx, sz = x0 % 16 < 8 and 6 or -6, z0 % 16 < 8 and 6 or -6 -- stay in the chunk of the dock
  while st.built < 4 do
    check()
    local n = st.built + 1
    say(("Building GPS host %d/4"):format(n))
    local o = ({ { 0, 0, 0 }, { sx, 0, 0 }, { 0, 0, sz }, { sx, 6, sz } })[n]
    local a, b, y = 0, 0, st.tall + o[2]
    if st.home then
      local f, s = DIR[st.home.h], DIR[(st.home.h + 1) % 4]
      a, b = o[1] * f[1] + o[3] * f[2], o[1] * s[1] + o[3] * s[2]
    end
    around(a + 1, b, y); face(2)
    st.mid = true; save()
    local c = put("^computercraft:computer_", "a computer")
    if not st.home then -- its screen faces us, and the game says which way that is
      local h = c.state and ({ east = 0, south = 1, west = 2, north = 3 })[c.state.facing]
      if not h then error("Cannot see which way the computer looks", 0) end
      st.home = { x = x0, y = y0, z = z0, h = h }; st.y0 = y0; save()
    end
    local x, up, z = world(a, b, y)
    must("up"); put(MODEM, "a modem")
    must("down"); must("down"); put("^computercraft:disk_drive$", "a disk drive")
    if not peripheral.call("front", "isDiskPresent") then
      if find("^computercraft:disk$") == 0 or not turtle.drop(1) then error("I need a floppy disk for the GPS", 0) end
    end
    local disk
    for _ = 1, 20 do disk = peripheral.call("front", "getMountPath"); if disk then break end sleep(0.25) end
    if not disk then error("The floppy disk does not work", 0) end
    local run = ("shell.run('gps host %d %d %d')"):format(x, up, z)
    fs.delete(disk .. "/startup"); fs.delete(disk .. "/startup.lua")
    local f = fs.open(disk .. "/startup.lua", "w")
    if not f then error("Cannot write on the floppy disk", 0) end
    f.write("if turtle then shell.run('/startup.lua') return end\n") -- we start from this disk too, if the server restarts just now
    f.write(("fs.delete('/startup')\nlocal f = fs.open('/startup.lua', 'w') f.write(%q) f.close()\nos.setComputerLabel('GPS %d')\n%s\n"):format(run, n, run))
    f.close()
    must("up")
    peripheral.call("front", peripheral.call("front", "isOn") and "reboot" or "turnOn")
    if not answers(x, up, z) then error(("GPS computer %d does not answer"):format(n), 0) end
    must("down")
    if not tool("pickaxe") then error("I need my diamond pickaxe to take the disk drive along", 0) end
    turtle.select(1); turtle.suck(); turtle.dig()
    if turtle.detect() then error("Cannot take the disk drive along", 0) end
    st.built, st.mid = n, nil; save()
  end
  if st.home and (st.a ~= 0 or st.b ~= 0 or st.y ~= 0) then -- does it all fit together?
    ui.call()
    local x, y, z = world(st.a, st.b, st.y)
    local p = locate() or locate() or locate()
    if not p or p.x ~= x or p.y ~= y or p.z ~= z then error("The GPS is built, but it gives " .. (p and "a wrong place" or "no signal"), 0) end
  end
  say("GPS works, coming home")
  goHome(); service()
  local old = st.after
  if old then -- back to the old job
    old.home, old.y0 = st.home or old.home, st.home and st.home.y or old.y0
    old.a, old.b, old.y, old.h, old.op, old.real, old.nogps = 0, 0, 0, 0, nil, nil, nil
    for k in pairs(st) do st[k] = nil end
    for k, v in pairs(old) do st[k] = v end
    save(); os.reboot()
  end
  st.order = "home"; save()
  return "Done: GPS works. Choose my next job"
end

-- We obey the first control room that talks to us, until a job is typed in by hand again.
-- ponytail: rednet ids can be faked by a determined player; sign the messages if that ever matters.
local function handle(from, m)
  if type(m) == "table" and m.state and m.job then ui.near[from] = { name = tostring(m.name), kind = m.kind or m.job, boss = m.boss, at = os.clock() } end
  if type(m) == "table" and m.copied and m.copied == ui.answers.n then ui.answers[from] = tostring(m.answer) end
  if type(m) == "table" and type(m.copy) == "table" and ui.take then -- settings of another turtle; it repeats them until it hears our answer
    if not ui.took or ui.took.n ~= m.n then
      local _, answer = nil, "has another boss"
      if not (m.boss and st.base and m.boss ~= st.base) then _, answer = pcall(ui.take, m.copy) end
      ui.took = { n = m.n, answer = answer }
    end
    rednet.send(from, { copied = m.n, answer = ui.took.answer }, PROTO)
    return
  end
  if type(m) ~= "table" or m.state then return end -- m.state: another turtle reporting, not an order
  if st.edit and (not st.base or st.base == from) then
    if m.took == st.edit.n then st.base, st.edit = from, nil; save()
    else for k in pairs(st.edit.set) do m[k] = nil end end -- changed here, and the control room does not know yet
  end
  local isOrder = m.order == "go" or m.order == "home"
  local crops = st.job == "farm" and type(m.crops) == "string" and #words(m.crops) == st.size and m.crops
  local call = type(m.call) == "table" and m.call
  if not (isOrder or crops or call or type(m.seeds) == "boolean" or type(m.storage) == "boolean" or type(m.scan) == "boolean" or type(m.ores) == "string" or type(m.wood) == "string" or type(m.code) == "string") then return end
  if not st.base then st.base = from end
  if st.base ~= from then return end
  if type(m.ores) == "string" then st.ores = m.ores end
  if type(m.wood) == "string" then st.wood = m.wood end
  if crops and crops ~= st.crops then st.crops, st.full, st.grow, st.fresh = crops, false, nil, true end -- fresh: start the next round now
  if type(m.seeds) == "boolean" then st.seeds = m.seeds end
  if type(m.storage) == "boolean" then st.storage = m.storage; if not m.storage then st.linked = nil end end
  if type(m.scan) == "boolean" and st.job == "mine" and not st.scout and not st.edit and ui.take and m.scan ~= (st.scan or false) then
    local ok, why = pcall(ui.take, { job = "mine", scan = m.scan }, true) -- other tunnels: it comes home first. When busy, the control room asks again
    if not ok then ui.complain(tostring(why)) end
  end
  if call and st.job == "tank" and type(call.x) == "number" and type(call.y) == "number" and type(call.z) == "number" and call.id then
    if st.home and math.abs(call.x - st.home.x) + math.abs(call.z - st.home.z) > 500 then return end -- in another dimension, or too far to fly
    calls[call.id] = { id = call.id, name = tostring(call.name), x = call.x, y = call.y, z = call.z, need = call.need ~= false, cans = tonumber(call.cans) or 0, at = os.clock() }
    return
  end
  if isOrder then st.order = m.order end
  save()
  if type(m.code) == "string" and not pending and fingerprint(m.code) ~= version then
    local good, why = load(m.code, "=hive", "t", {})
    if not good then refused = tostring(why); ui.complain("Update refused: " .. refused); return end
    local f = fs.open("hive.new", "w")
    if not f then refused = "cannot write the file"; ui.complain("Update refused: " .. refused); return end
    f.write(m.code); f.close()
    pending, refused = m.code, nil -- kept in memory too, see install()
  end
end
local function install() -- only ever called on the dock, where a restart is always safe
  ui.rest()
  if type(pending) == "table" then
    local f = fs.open("hive.setup", "w"); f.write(textutils.serialize(pending)); f.close()
    autostart("setup")
    os.reboot()
  end
  if not fs.exists("hive.new") then -- it did vanish once: write it again from memory
    local f = fs.open("hive.new", "w"); f.write(pending); f.close()
  end
  autostart("resume")
  fs.delete(PROGRAM); fs.move("hive.new", PROGRAM)
  os.reboot()
end

local function radio()
  local turns = 0
  while true do
    if rednet.isOpen() then
      local pos
      if st.home and not state:find("^! Lost") and not state:find("^! No GPS") then
        local f, s = DIR[st.home.h], DIR[(st.home.h + 1) % 4]
        pos = { x = st.home.x + st.a * f[1] + st.b * s[1], y = st.home.y + st.y, z = st.home.z + st.a * f[2] + st.b * s[2] }
      elseif turns % 5 == 0 then -- not sure of ourselves: ask the GPS, now and then
        local x, y, z = gps.locate(1)
        if x then pos = { x = math.floor(x + 0.5), y = math.floor(y + 0.5), z = math.floor(z + 0.5) }
        elseif st.home and not st.placed then -- lost, but the last known place is right to about a block
          local f, s = DIR[st.home.h], DIR[(st.home.h + 1) % 4]
          pos = { x = st.home.x + st.a * f[1] + st.b * s[1], y = st.home.y + st.y, z = st.home.z + st.a * f[2] + st.b * s[2], about = true }
        end
      end
      turns = turns + 1
      local f = fuel()
      if state:find("^Docked") or state:find("%d/%d+$") then measure() end
      local where = st.y0 and (state:find("^Tunnel") or state:find("^Lava")) and (" Y" .. st.y0 + st.y)
        or not st.home and not st.placed and state:find("^! Lost") and (" (%d ahead, %d right, %d down from its dock)"):format(st.a, st.b, -st.y) or ""
      local rare
      if st.scout then rare = {}; for i, v in ipairs(ui.rare) do rare[i] = { v.x, v.y, v.z, v.n, v.name } end end
      local scan
      if st.job == "mine" and not st.scout then scan = st.scan or false end
      rednet.broadcast({ scan = scan, run = RUN, pos = pos, name = os.getComputerLabel(), state = state .. where, version = version, order = st.order,
        fuel = f == math.huge and 2000 or f, finds = st.finds, got = st.got, lava = st.lava,
        rare = rare, nogps = st.nogps, quiet = st.chunky and 300 or nil, ores = st.job == "mine" and not st.scout and st.ores or nil, seen = st.seen, y0 = st.y0, depth = st.depth,
        job = st.job, kind = ui.kind and ui.kind(), box = st.box, need = hungry() or nil, cans = not st.linked and st.a == 0 and st.b == 0 and st.y == 0 and st.cans or nil, storage = st.storage ~= false, linked = st.linked, home = st.home,
        crops = st.crops, grow = st.grow, pond = st.job == "farm" and (st.pond and "endless" or st.leak or count("minecraft:water_bucket") .. " of 2 buckets") or nil, cols = st.plots and st.plots[2], seeds = st.job == "farm" and st.seeds ~= false or nil,
        wood = st.job == "tree" and st.wood or nil, boss = st.base, refused = refused, edit = st.edit }, PROTO)
      ui.heard = true
      if turns == 60 and st.edit then ui.complain("The control room does not answer. If it is in another world, its computer needs an Ender Modem") end
      local stop = os.clock() + 2
      while os.clock() < stop do
        local from, m = rednet.receive(PROTO, math.max(0.05, stop - os.clock()))
        if from then handle(from, m) end
      end
    else sleep(st.chunky and 0.5 or 5) end -- a scout puts its modem on for a moment only
  end
end

local function work()
  local function guard(fn, ...)
    local ok, r = pcall(fn, ...)
    if not ok and r == "Terminated" then error(r, 0) end
    return ok, r
  end
  if job == "none" or st.job == "none" then
    autostart("resume"); save()
    say("No job yet")
    ui.ready = true
    while not pending do sleep(1) end
    install()
  end
  if fuel() < 10 then burn(500, true) end
  while fuel() < 10 do
    say("! Needs fuel (coal, lava, anything that burns)"); sleep(3); burn(500, true); burnAny(500)
    if type(pending) == "table" and st.a == 0 and st.b == 0 and st.y == 0 then install() end
  end
  if job == "resume" then
    say("Locating")
    local ok, r
    if not st.placed then ok, r = guard(findPlace) end -- else a person has to say so: no step before that
    while not (ok and r) do
      ui.call()
      say(st.placed and "! Lost: somebody picked me up. Put me on my dock, then press the button on my screen" or st.home and not st.dock and not locate() and "! No GPS signal: waiting for it to find my place" or "! Lost: put me back on my dock and tell me so on my screen")
      for _ = 1, 5 do if not ui.redock then sleep(1) end end
      if ui.redock then
        ui.redock = false
        if atDock() then break end
        say("! Lost: there is no chest next to me, this is not my dock"); sleep(5)
      end
      if pending then install() end
      if not st.placed and st.home and locate() then ok, r = guard(findPlace) end -- after a server restart the GPS may wake up later than we do
    end
  else
    while not atDock() do say("! Place a chest behind me"); sleep(3); if type(pending) == "table" then install() end end
    if fs.exists("hive.soil") and not (setup and setup.same or st.job == "gps") then fs.delete("hive.soil") end -- another field
    local ok, why = guard(findHome)
    if not ok then ui.complain(tostring(why)) end
    save(); autostart("resume")
    if setup then fs.delete("hive.setup") end
    if not rednet.isOpen() then st.order = "go" end
  end
  local idle = "Docked"
  ui.ready = true -- we know where we are: from now on others may send us settings
  while true do
    local ok, r
    if pending then
      say(type(pending) == "table" and "Coming home" or "Updating")
      ok, r = guard(goHome)
      if ok then install() end
      if type(pending) == "table" then say("! " .. tostring(r)); sleep(10); ok = true -- keep trying: a person asked for it
      else pending = false end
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
    if not ok then -- stop and wait for a person: TRY AGAIN on our screen, or HOME then GO on the wall
      ui.call()
      say("! " .. tostring(r))
      local was = st.order
      local wait = tostring(r):find("^Blocked") and 30 or math.huge -- often just another turtle: try again
      ui.stuck = true
      while ui.stuck and st.order == was and not pending and wait > 0 do sleep(1); wait = wait - 1 end
      ui.stuck = false
    end
  end
end

ui.st, ui.fuel, ui.save, ui.store = st, fuel, save, store
function ui.state() return state end
function ui.pending() return pending end
function ui.setup(new) pending = new end
local function screen() -- a mistake in drawing must never stop the work
  while true do
    local ok, why = pcall(panel)
    if not ok and why == "Terminated" then error(why, 0) end
    ui.complain("Screen: " .. tostring(why)); sleep(5)
  end
end
local ok, why = pcall(parallel.waitForAny, work, radio, screen)
term.setBackgroundColor(colors.black); term.setTextColor(colors.white); term.clear(); term.setCursorPos(1, 1)
if not ok and why ~= "Terminated" then print(why) end
print("Stopped. To start me again, type: hive")
