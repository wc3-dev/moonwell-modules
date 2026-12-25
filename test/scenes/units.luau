-- What the units module promises.
local Places, Units = require "@places", require "@units"
local Combat, Spells = require "@combat", require "@spells"
local at, distance = Places.at, Places.distance
local alive, armor = Units.alive, Units.armor
local attackSpeed, damage, died = Units.attackSpeed, Units.damage, Units.died
local invulnerable, near = Units.invulnerable, Units.near
local paused, spawn, speed = Units.paused, Units.spawn, Units.speed
local hurt = Combat.hurt
local teach = Spells.teach
local skyfall, types = require "skyfall", require "types"

local function close(a: number, b: number, by: number?): boolean
  return math.abs(a - b) <= (by or 0.05)
end

-- Hurts a unit by a plain amount that armor takes its part of.
local function blow(by: unit, target: unit, amount: number): ()
  UnitDamageTarget(by, target, amount, true, false, ATTACK_TYPE_HERO, DAMAGE_TYPE_NORMAL, nil)
end

local function pair(): (unit, unit)
  local a, b = spawn("hfoo", Player(0), at(0, 0)), spawn("hfoo", Player(1), at(200, 0))
  give(a, paused, true)
  give(b, paused, true)
  return a, b
end

-- Lets a unit hit an ogre, and gives what each blow deals
local function blows(u: unit): {number}
  local x, y = GetUnitX(u), GetUnitY(u)
  local foe, list = spawn("ogru", Player(1), at(x - 250, y)), {} :: {number}
  give(foe, paused, true)
  multiply(foe, armor, 0)
  BlzSetUnitMaxHP(foe, 9000)
  SetWidgetLife(foe, 9000)
  hurt(foe, u):on(function(h) if h.attack then list[#list + 1] = h.amount end end)
  IssueTargetOrder(u, "attack", foe)
  return list
end

scene("died: on, wait and ends", function()
  local a, b = pair()
  local heard: {string}, ended = {}, false
  died(a):on(function(d)
    table.insert(heard, if d.unit == a and d.killer == b then "a by b" else "?")
  end)
  died(nil, b):on(function() table.insert(heard, "by b") end)
  died():on(function() table.insert(heard, "any") end)
  died(b):on(function() table.insert(heard, "b") end)
  run("until he dies", function()
    atEnd(function() ended = true end)
    died(a):ends()
    wait(9)
  end)
  run("kills", function()
    wait(0.1)
    blow(b, a, 9999)
  end)
  local d = died(a):wait()
  check("what happened is given", d.unit == a and d.killer == b)
  check("the script ended with him", ended)
  wait(0.02) -- a script that waits goes on at once, before those that are told after it
  table.sort(heard)
  local all = table.concat(heard, ", ")
  check("to him, by the other, and any", all == "a by b, any, by b", all)
end)

scene("a unit that is dead or removed counts as one that has died", function()
  local log: {string} = {}
  local a, b, c = spawn("hfoo", Player(0), at(0, 0)), spawn("hfoo", Player(0), at(100, 0)),
    spawn("hfoo", Player(0), at(200, 0))
  died():on(function() table.insert(log, "on") end)
  run("ends with c", function()
    died(c):ends()
    atEnd(function() table.insert(log, "end") end)
    wait(99)
  end)
  run("waits for c", function()
    local d = died(c):wait()
    table.insert(log, "wait " .. tostring(d.unit == c and d.killer == nil))
    wait(99)
  end)
  Units.remove(c)
  local all = table.concat(log, ", ")
  check("who waits goes on, who ends with it ends, on hears nothing", all == "end, wait true", all)
  KillUnit(b)
  KillUnit(a)
  for _, u in ipairs { a, b, c } do died(u):wait() end -- one after the other, all dead by now
  local late = run("late", function()
    died(b):ends()
    wait(99)
  end)
  check("who would end with a dead one ends", late.over)
end)

scene("came tells of a unit that is new, back, or of another type", function()
  local log: {string} = {}
  Units.came():on(function(u) table.insert(log, GetObjectName(GetUnitTypeId(u))) end)
  local hero = spawn("Hpal", Player(0), at(0, 0))
  check("new, at once", table.concat(log, " ") == "Paladin", table.concat(log, " "))
  Units.came(hero):on(function() table.insert(log, "he") end)
  KillUnit(hero)
  wait(2)
  ReviveHero(hero, 0, 0, false)
  wait(0.25)
  check("back", table.concat(log, " ") == "Paladin he Paladin", table.concat(log, " "))
  while #log > 0 do table.remove(log) end
  local orc, other = spawn("ogru", Player(5), at(400, 0)), FourCC("nchg")
  SetPlayerTechResearched(Player(5), FourCC("Roch"), 1) -- Chaos needs it
  UnitAddAbility(orc, FourCC("Sca1"))
  race(function()
    waitUntil(function() return GetUnitTypeId(orc) == other end)
  end, function() wait(5) end)
  wait(0.25)
  local all = table.concat(log, ", ")
  check("or another", all == `Grunt, {GetObjectName(other)}`, all)
end)

scene("near gives the living, and alive tells", function()
  local a, b, c = spawn("hfoo", Player(0), at(0, 0)), spawn("hfoo", Player(1), at(100, 0)),
    spawn("hfoo", Player(1), at(900, 0))
  check("two of three", #near(at(0, 0), 300) == 2, #near(at(0, 0), 300))
  local foes = near(a, 1000, function(u) return IsUnitEnemy(u, Player(0)) end)
  check("those that count", #foes == 2, #foes)
  KillUnit(b)
  check("not the dead", #near(a, 300) == 1 and not alive(b))
  Units.remove(c)
  wait(0.02)
  check("not the removed", not alive(c) and #near(a, 1000) == 1)
  local found = near(a, 300, function() return #near(a, 300) == 1 end)
  check("one search inside another", #found == 1 and found[1] == a, #found)
end)

scene("a corpse that gets life is still dead", function()
  local a, b = pair()
  KillUnit(b)
  SetWidgetLife(b, 100)
  check("with life it is dead", GetWidgetLife(b) == 100 and not alive(b), GetWidgetLife(b))
  check("near leaves it out", #near(a, 600) == 1, #near(a, 600))
  local late = run("late", function()
    died(b):ends()
    wait(99)
  end)
  check("and who would end with it ends", late.over)
end)

scene("a hero who comes back is paused and hidden as before", function()
  local hero = spawn("Hpal", Player(0), at(0, 0))
  local s = run("a while", function()
    give(hero, paused, true)
    give(hero, Units.hidden, true)
    wait(99)
  end)
  KillUnit(hero)
  wait(2)
  ReviveHero(hero, 0, 0, false)
  wait(0.25)
  IssuePointOrder(hero, "move", 500, 0)
  wait(0.5)
  check("he lives and stands", alive(hero) and GetUnitX(hero) < 10, GetUnitX(hero))
  check("unseen", IsUnitHidden(hero))
  stop(s)
  IssuePointOrder(hero, "move", 500, 0)
  wait(0.5)
  check("until that ends", GetUnitX(hero) > 50 and not IsUnitHidden(hero), GetUnitX(hero))
end)

scene("spawn takes a code or a type, and knows what the map lacks", function()
  local ok, why = pcall(function() spawn("zzzz", Player(0), at(0, 0)) end)
  check("an error says so", not ok and tostring(why):find("no unit type zzzz") ~= nil, why)
end)

scene("a unit of the map's own type plays its code", function()
  local log = types.log
  while #log > 0 do table.remove(log) end
  local u = spawn(types.guard, Player(0), at(600, -400))
  check("its code has begun", table.concat(log, " ") == "begins", table.concat(log, " "))
  wait(0.1)
  check("once", #log == 1, table.concat(log, " "))
  check("what it gave stays when it has returned", close(BlzGetUnitArmor(u), 6), BlzGetUnitArmor(u))
  local values = `{GetUnitName(u)}, {BlzGetUnitMaxHP(u)}, {BlzGetUnitCollisionSize(u)}`
  check("with its object data", values == "Gate Guard, 300, 40.0", values)
  KillUnit(u)
  wait(0.1)
  check("it ends as the unit dies", table.concat(log, " ") == "begins ends", table.concat(log, " "))
  run("a while", function()
    spawn(types.guard, Player(0), at(600, -400))
    wait(0.1)
  end)
  wait(0.2)
  check("or as it is taken away", #log == 4, table.concat(log, " "))
  local other = spawn(types.guard, Player(0), at(600, -400))
  wait(0.1)
  Units.remove(other)
  check("or as the map removes it", #log == 6, table.concat(log, " "))
end)

scene("a unit that turns into another type has the code of that one", function()
  local log, tall = types.log, FourCC(types.tall.id)
  while #log > 0 do table.remove(log) end
  local u = spawn(types.low, Player(0), at(512, -1024))
  check("that of its own at first", close(BlzGetUnitArmor(u), 5), BlzGetUnitArmor(u))
  IssueImmediateOrderById(u, tall)
  wait(0.1)
  UnitSetUpgradeProgress(u, 99)
  local stands = event("stands", EVENT_PLAYER_UNIT_UPGRADE_FINISH, function() return true end)
  race(function() stands():wait() end, function() wait(5) end)
  wait(0.2)
  check("then the other", table.concat(log, " ") == "low no more tall", table.concat(log, " "))
  check("and nothing of the first", close(BlzGetUnitArmor(u), 7), BlzGetUnitArmor(u))
end)

scene("the code of a type, for every way that a unit of it comes to life", function()
  local function tougher(u: unit?, base: number, what: string): ()
    local has = if u then BlzGetUnitArmor(u) else -1
    check(what, close(has, base + 4), has)
  end
  local made: {[string]: unit} = {}
  local plain = BlzGetUnitArmor(spawn("Hpal", Player(0), at(-1500, 900)))
  local camp = spawn(types.camp, Player(0), at(-1200, -600))
  local mage = spawn("Hamg", Player(0), at(-600, -1000))
  local bounds, everywhere = own(GetWorldBounds(), RemoveRect), own(CreateRegion(), RemoveRegion)
  RegionAddRect(everywhere, bounds)
  local comes = event("comes", function(t) TriggerRegisterEnterRegion(t, everywhere, nil) end,
    function() return GetTriggerUnit() end)
  comes():on(function(u)
    if GetUnitTypeId(u) ~= FourCC("h002") or u == made.asked then return end
    own(u, Units.remove)
    if IsUnitIllusion(u) then
      made.image = u
    elseif distance(u, camp) < distance(u, mage) then
      made.trained = u
    else
      made.summoned = u
    end
    wait(99)
  end)
  local function within(seconds: number, holds: () -> any): ()
    race(function() waitUntil(holds) end, function() wait(seconds) end)
    wait(0.15)
  end
  local parts: {() -> ()} = {
    function()
      check("the camp takes the order", IssueImmediateOrderById(camp, FourCC("h002")))
      within(5, function() return made.trained end)
      tougher(made.trained, 2, "trained")
    end,
    function()
      teach(mage, types.call)
      SetUnitState(mage, UNIT_STATE_MANA, 200)
      wait(0.1)
      check("the mage takes the order", IssueImmediateOrder(mage, "waterelemental"))
      within(4, function() return made.summoned end)
      tougher(made.summoned, 2, "summoned")
    end,
    function()
      local hero = spawn(types.captain, Player(0), at(900, 900))
      wait(0.1)
      tougher(hero, plain, "a hero")
      KillUnit(hero)
      wait(3)
      local dead = BlzGetUnitArmor(hero)
      check("nothing is left while he is dead", close(dead, plain), dead)
      ReviveHero(hero, 900, 900, false)
      wait(0.25)
      tougher(hero, plain, "revived")
    end,
    function()
      local hero = spawn(types.captain, Player(0), at(1300, 900))
      UnitAddItemById(hero, FourCC("ankh"))
      wait(0.1)
      KillUnit(hero)
      wait(1)
      within(8, function() return alive(hero) end)
      tougher(hero, plain, "back by an Ankh")
    end,
    function()
      local hero = spawn("Hpal", Player(0), at(900, 300))
      local asked = spawn(types.recruit, Player(0), at(1000, 300))
      made.asked = asked
      local wand = UnitAddItemById(hero, FourCC("will"))
      wait(0.1)
      UnitUseItemTarget(hero, wand, asked)
      within(4, function() return made.image end)
      local image = made.image
      check("there is an image of him", image ~= nil and IsUnitIllusion(image))
      local has = if image then BlzGetUnitArmor(image) else -1
      check("with his looks and not his code", close(has, 2), has)
    end,
  }
  local going = #parts
  for i, body in parts do
    run("way " .. i, function()
      atEnd(function() going -= 1 end)
      body()
    end)
  end
  waitUntil(function() return going == 0 end)
end)

scene("an error in the code of a type is told once", function()
  local u = spawn(types.broken, Player(0), at(0, 0))
  wait(1)
  local told = errors()
  check("once", #told == 1 and told[1]:find("in its code") ~= nil, #told)
  check("what it gave is gone", close(BlzGetUnitArmor(u), 2), BlzGetUnitArmor(u))
end)

scene("what is given stays on a unit that turns into another type", function()
  local a, b = spawn("Edem", Player(0), at(0, 0)), spawn("Edem", Player(0), at(0, 300))
  local demon, ring = FourCC("Edmm"), "AId3" -- two Demon Hunters, of whom one is changed
  local function state(u: unit): string
    local worn, safe = GetUnitAbilityLevel(u, FourCC(ring)), tostring(BlzIsUnitInvulnerable(u))
    return ("armor %.1f, damage %.1f, speed %.0f, pace %.1f, height %.0f, ring %d, safe %s"):format(
      BlzGetUnitArmor(u), get(u, damage), GetUnitMoveSpeed(u), get(u, attackSpeed),
      GetUnitFlyHeight(u), worn, safe)
  end
  for _, u in ipairs { a, b } do teach(u, "AEme") end
  local s = run("a while", function()
    give(a, armor, 5)
    give(a, damage, 100)
    give(a, speed, 30)
    give(a, attackSpeed, 1)
    give(a, invulnerable, true)
    give(a, Units.height, 150)
    teach(a, ring)
    teach(a, skyfall, 2)
    wait(99)
  end)
  local function turned(): boolean
    return GetUnitTypeId(a) == demon and GetUnitTypeId(b) == demon
  end
  for _, u in ipairs { a, b } do IssueImmediateOrder(u, "metamorphosis") end
  race(function() waitUntil(turned) end, function() wait(5) end)
  check("both are demons", turned())
  wait(0.3)
  local armors, speeds = BlzGetUnitArmor(a) - BlzGetUnitArmor(b), GetUnitMoveSpeed(a)
  check("his armor", close(armors, 8, 0.05), armors)
  check("his speed", close(speeds, GetUnitMoveSpeed(b) + 30), speeds)
  check("a number of the map's own", GetUnitFlyHeight(a) == 150, GetUnitFlyHeight(a))
  check("and the rest", state(a):find("ring 1, safe true") ~= nil, state(a))
  local rank = GetUnitAbilityLevel(a, skyfall.code)
  check("a spell with its rank", rank == 2, rank)
  local ones, others = blows(a), blows(b)
  wait(6)
  check("he hits more often", #ones > 1.4 * #others and #others > 2, `{#ones} and {#others}`)
  check("and by 100 more", ones[1] > 100 and others[1] < 60, `{ones[1]} and {others[1]}`)
  stop(s)
  check("then he is a demon like the other", state(a) == state(b), `{state(a)}, not {state(b)}`)
end)

scene("a paused unit that turns into another type is still paused", function()
  local u, other = spawn("ogru", Player(5), at(0, 0)), FourCC("nchg")
  SetPlayerTechResearched(Player(5), FourCC("Roch"), 1) -- Chaos needs it
  local s = run("a while", function()
    give(u, paused, true)
    UnitAddAbility(u, FourCC("Sca1"))
    wait(99)
  end)
  local function turned(): boolean return GetUnitTypeId(u) == other end
  race(function() waitUntil(turned) end, function() wait(5) end)
  check("he is another", turned(), GetObjectName(GetUnitTypeId(u)))
  wait(0.2)
  IssuePointOrder(u, "move", 500, 0)
  wait(0.5)
  check("and stands", GetUnitX(u) < 10, GetUnitX(u))
  stop(s)
  wait(0.5)
  check("until that ends", GetUnitX(u) > 50, GetUnitX(u))
end)
