-- What the spells module promises.
local Places, Units = require "@places", require "@units"
local Combat, Spells = require "@combat", require "@spells"
local at, distance = Places.at, Places.distance
local armor, paused, spawn = Units.armor, Units.paused, Units.spawn
local hit, hurt = Combat.hit, Combat.hurt
local teach = Spells.teach
local skyfall, types = require "skyfall", require "types"

local function close(a: number, b: number, by: number?): boolean
  return math.abs(a - b) <= (by or 1)
end

scene("skyfall leaps, hurts and dazes", function()
  local hero, grunts = spawn("Hpal", Player(0), at(0, 0), 0), {} :: {unit}
  teach(hero, skyfall)
  for i, y in { -90, 0, 90 } do
    grunts[i] = spawn("ogru", Player(1), at(640, y), 180)
    give(grunts[i], paused, true)
  end
  local life, walks, highest = GetWidgetLife(grunts[1]), GetUnitMoveSpeed(grunts[1]), 0
  wait(0.1)
  check("the hero takes the order", IssuePointOrder(hero, skyfall.order, 500, 0))
  race(function() hit(grunts[1]):wait() end, function()
    while true do
      highest = math.max(highest, GetUnitFlyHeight(hero))
      wait(0.02)
    end
  end, function() wait(3) end)
  wait(0.02)
  check("he leaps", highest > 100, highest)
  check("he lands at the point", close(GetUnitX(hero), 500, 5), GetUnitX(hero))
  for _, g in grunts do check("each is hurt", GetWidgetLife(g) < life - 100, GetWidgetLife(g)) end
  local slow = GetUnitMoveSpeed(grunts[1])
  check("they are slowed", close(slow, math.max(150, walks / 2)), slow)
  wait(1.1)
  check("and quick again after a second", close(GetUnitMoveSpeed(grunts[1]), walks))
  check("the hero stands free on the ground",
    not get(hero, paused) and close(GetUnitFlyHeight(hero), 0), GetUnitFlyHeight(hero))
end)

scene("a caster killed in the air leaves nothing behind", function()
  local hero = spawn("Hpal", Player(0), at(0, 0), 0)
  teach(hero, skyfall)
  wait(0.1)
  IssuePointOrder(hero, skyfall.order, 600, 0)
  waitUntil(function() return GetUnitFlyHeight(hero) > 50 end, 0.02)
  KillUnit(hero)
  local up = GetUnitFlyHeight(hero)
  check("he is put back on the ground at once", close(up, 0), up)
end)

scene("a spell shows only what its code does", function()
  local d = object.open(skyfall.id) :: any
  check("no pictures of Channel's", d.caster == "" and d.target == "" and d.effect == "")
end)

scene("a spell with three ranks", function()
  local lost, mana, cool, tips = {}, {}, {}, {} :: {string}
  for rank = 1, 3 do
    local x = -900 + rank * 500
    local hero = spawn("Hpal", Player(0), at(x, -1300), 0)
    local foe = spawn("hmpr", Player(1), at(x, -900))
    give(foe, paused, true)
    BlzSetUnitMaxHP(foe, 1000)
    SetWidgetLife(foe, 1000)
    SetUnitState(hero, UNIT_STATE_MANA, 200)
    teach(hero, skyfall, rank)
    wait(0.1)
    local before = GetUnitState(hero, UNIT_STATE_MANA)
    IssuePointOrder(hero, skyfall.order, x, -900)
    race(function() hurt(foe):wait() end, function() wait(3) end)
    wait(0.05)
    lost[rank] = math.floor(1000 - GetWidgetLife(foe) + 0.5)
    mana[rank] = math.floor(before - GetUnitState(hero, UNIT_STATE_MANA) + 0.5)
    local code = skyfall.code or 0
    cool[rank] = math.ceil(BlzGetUnitAbilityCooldownRemaining(hero, code))
    tips[rank] = ask(Player(0), function()
      return BlzGetAbilityExtendedTooltip(code, rank - 1)
    end) or ""
  end
  local twice = close(lost[3] / lost[1], 2, 0.05)
  check("each rank its damage", lost[1] < lost[2] and twice, table.concat(lost, " "))
  -- he gets some back meanwhile
  local costs = close(mana[1], 50) and close(mana[2], 60) and close(mana[3], 70)
  check("its mana", costs, table.concat(mana, " "))
  check("its cooldown", cool[1] == 6 and cool[2] == 5 and cool[3] == 4, table.concat(cool, " "))
  check("its text", tips[2] == "Leap to a point: 225 damage.", tips[2])
end)

scene("teach gives any ability, and takes it when nobody gives it any more", function()
  local u, ring = spawn("hfoo", Player(0), at(0, 0)), "AId3" -- the game's own: three armor
  local plain = get(u, armor)
  local function worn(): number return GetUnitAbilityLevel(u, FourCC(ring)) end
  local function giver(seconds: number): ()
    run("a giver", function()
      teach(u, ring)
      wait(seconds)
    end)
  end
  giver(0.3)
  giver(0.6)
  wait(0.1)
  check("he has it once", worn() == 1 and close(get(u, armor), plain + 3, 0.05), get(u, armor))
  wait(0.3)
  check("the first is done", worn() == 1, worn())
  wait(0.3)
  check("and the second", worn() == 0 and close(get(u, armor), plain, 0.05), get(u, armor))
  local ok, why = pcall(function() teach(u, "zzzz") end)
  local told = tostring(why):find("^scenes/spells.luau:%d+: the map has no ability zzzz")
  check("one that the map lacks is told", not ok and told ~= nil, why)
  Units.remove(u)
  ok, why = pcall(function() teach(u, ring) end)
  check("a unit that is gone is no mistake", ok, why)
end)

scene("the highest rank that is given counts, and what a hero learns is his", function()
  local hero, light = spawn("Hpal", Player(0), at(0, 0)), "AHhb"
  local function has(): number return GetUnitAbilityLevel(hero, FourCC(light)) end
  local function giver(rank: number, seconds: number): ()
    run("a giver", function()
      teach(hero, light, rank)
      wait(seconds)
    end)
  end
  SetHeroLevel(hero, 6, false)
  SelectHeroSkill(hero, FourCC(light))
  check("he has learned one", has() == 1, has())
  giver(2, 0.6)
  giver(1, 0.1)
  check("two are given", has() == 2, has())
  wait(0.2)
  check("and stay when the other's one goes", has() == 2, has())
  SelectHeroSkill(hero, FourCC(light))
  wait(0.2)
  check("he learns another", has() == 3, has())
  wait(0.3)
  check("then he has the two that he learned", has() == 2, has())
end)

scene("a rank that the map sets while a script gives the spell stays", function()
  local hero = spawn("Hpal", Player(0), at(0, 0))
  local function has(): number return GetUnitAbilityLevel(hero, skyfall.code) end
  teach(hero, skyfall)
  SetUnitAbilityLevel(hero, skyfall.code, 3)
  wait(0.2)
  check("the third", has() == 3, has())
  local s = run("a while", function()
    teach(hero, skyfall, 2)
    wait(99)
  end)
  check("also when another gives a lower one", has() == 3, has())
  SetUnitAbilityLevel(hero, skyfall.code, 1)
  wait(0.2)
  check("or it is set back", has() == 1, has())
  stop(s)
  check("until the next", has() == 1, has())
end)

scene("a spell that an item lends too keeps its rank when the item goes", function()
  local hero = spawn("Hpal", Player(0), at(0, 0))
  local function has(): number return GetUnitAbilityLevel(hero, skyfall.code) end
  local scroll = UnitAddItemById(hero, FourCC(types.scroll.id))
  check("the item lends the first", has() == 1, has())
  local s = run("a while", function()
    teach(hero, skyfall, 3)
    wait(99)
  end)
  check("he is given the third", has() == 3, has())
  UnitRemoveItem(hero, scroll)
  wait(0.2)
  check("and has it without the item", has() == 3, has())
  stop(s)
  check("until that ends", has() == 0, has())
end)

scene("spells on a unit, on a point and on nothing, all on one hero", function()
  local hero, foe = spawn("Hpal", Player(0), at(0, 0)), spawn("hfoo", Player(1), at(300, 0))
  give(foe, paused, true)
  for _, s in { types.aim, types.shout, skyfall } do teach(hero, s) end
  wait(0.1)
  IssueTargetOrder(hero, types.aim.order, foe)
  wait(1)
  local c = types.casts[1].cast
  check("on the unit", c.target == foe and distance(c.point, foe) < 1, distance(c.point, foe))
  IssueImmediateOrder(hero, types.shout.order)
  wait(1)
  c = types.casts[2].cast
  local far = distance(c.point, types.casts[2].here)
  check("on nothing", c.caster == hero and far < 1, far)
  local ok, why = pcall(function() return c.target end)
  check("which has no target", not ok and tostring(why):find("no target") ~= nil, why)
  IssuePointOrder(hero, skyfall.order, -400, 0)
  wait(1.5)
  local missed = distance(hero, at(-400, 0))
  check("on a point", #types.casts == 2 and missed < 50, missed)
  for _, s in { skyfall, types.aim } do
    ok, why = pcall(function() Spells.cast(hero, s) end)
    local told = tostring(why):find("^scenes/spells.luau:%d+: " .. s.name .. " is cast on a")
    check("one without its place is told", not ok and told ~= nil, why)
  end
end)

scene("a spell on items and trees", function()
  local hero = spawn("Hpal", Player(0), at(0, 0))
  local item = own(CreateItem(FourCC("ratc"), 200, 0), RemoveItem)
  local tree = own(CreateDestructable(FourCC("LTlt"), 0, 256, 0, 1, 0), RemoveDestructable)
  teach(hero, types.pick)
  wait(0.1)
  for i, w in { item, tree, tree, item } :: {any} do
    check("he takes the order", Spells.cast(hero, types.pick, w))
    race(function() waitUntil(function() return types.casts[i] end) end, function() wait(3) end)
    local c = types.casts[i].cast
    local far = distance(c.point, w)
    check("it is the target, and its place the point", c.target == w and far < 1, far)
  end
end)

-- Some of the game's abilities that are aimed at a point, by their orders.
local AT_POINTS = {
  righteousfury = "ANcp", selfdestruct = "Asds", summonfactory = "ANsy", sweepingstrike = "AHsw",
  valiantcharge = "AHch", volcano = "ANvc", blink = "AEbl", blizzard = "AHbz",
}

scene("a spell at a point goes with the game's ability that has its order", function()
  local theirs = AT_POINTS[types.far.order]
  check("the game aims that at a point too", theirs ~= nil, types.far.order)
  teach(spawn("hfoo", Player(0), at(-300, 0)), theirs or "AHbz") -- the game's is there first
  local hero = spawn("Hpal", Player(0), at(0, 0))
  teach(hero, types.far)
  wait(0.1)
  check("he takes the order", Spells.cast(hero, types.far, at(400, 0)))
  race(function() waitUntil(function() return types.casts[1] end) end, function() wait(3) end)
  check("and casts it", types.casts[1] ~= nil and close(types.casts[1].cast.point.x, 400))
end)

scene("a unit keeps what its type has by itself, though a script gives it too", function()
  SetPlayerTechResearched(Player(0), FourCC("Redc"), 2) -- a Druid of the Claw may be a bear
  local druid = spawn("edoc", Player(0), at(0, 0))
  local function has(): number return GetUnitAbilityLevel(druid, FourCC("Arej")) end
  local function turns(order: string, into: string): ()
    SetUnitState(druid, UNIT_STATE_MANA, 200)
    IssueImmediateOrder(druid, order)
    waitUntil(function() return GetUnitTypeId(druid) == FourCC(into) end)
    wait(0.3)
  end
  local s = run("a while", function()
    teach(druid, "Arej")
    wait(99)
  end)
  turns("bearform", "edcm")
  check("the bear has it from the script", has() == 1, has())
  turns("unbearform", "edoc")
  stop(s)
  check("the druid has his own", has() == 1, has())
  s = run("a while", function()
    teach(druid, "Arej")
    wait(99)
  end)
  turns("bearform", "edcm")
  stop(s)
  check("a bear has none", has() == 0, has())
end)

scene("data that a spell can't have are told", function()
  local function told(values: any, what: string): ()
    values.id, values.name, values.target, values.cast = "A300", "Wrong", "point", function() end
    local ok, why = pcall(Spells.spell, values)
    check(what, not ok and tostring(why):find(what) ~= nil, why)
  end
  told({ button = { 4, 3 } }, "last button")
  told({ range = {} }, "castRange is an empty list")
end)
