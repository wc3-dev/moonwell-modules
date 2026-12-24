-- What the combat module promises.
local Places, Units, Combat = require "@places", require "@units", require "@combat"
local at = Places.at
local paused, spawn = Units.paused, Units.spawn
local hit, hurt, wound = Combat.hit, Combat.hurt, Combat.wound
local more = require "more"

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

scene("a hit can be taken, changed and read as it lands", function()
  local a, b = pair()
  local full = GetWidgetLife(b)
  run("one shield", function()
    local w = wound(b):wait()
    w.amount = 0
  end)
  local seen = -1
  hurt(b):on(function(w) seen = w.amount end)
  blow(a, b, 100)
  check("the first is taken", GetWidgetLife(b) == full, GetWidgetLife(b))
  check("and hurts nobody", seen == -1, seen)
  blow(a, b, 100)
  local lost = full - GetWidgetLife(b)
  check("the second is not", lost > 50, lost)
  check("hurt gives what came through", math.abs(seen - lost) < 0.1, seen)
end)

scene("two scripts change a hit, made in either order", function()
  local a, b = pair()
  local c = spawn("hfoo", Player(1), at(200, 200))
  give(c, paused, true)
  local function twice(h: Combat.Hit): () h.times *= 2 end
  local function thirty(h: Combat.Hit): () h.plus += 30 end
  hit(b):on(twice)
  hit(b):on(thirty)
  hit(c):on(thirty)
  hit(c):on(twice)
  blow(a, b, 40)
  blow(a, c, 40)
  local one, two = GetWidgetLife(b), GetWidgetLife(c)
  check("the order does not matter", math.abs(one - two) < 0.5, one - two)
end)

scene("four features that know nothing of each other meet in one hit", function()
  local seen: {[string]: boolean}, kinds = {}, 0
  more.everyHit = true
  atEnd(function() more.everyHit = false end)
  for n = 0, 23 do
    local x = n * 60 - 700
    local a, b = spawn("Hpal", Player(0), at(x, 1500)), spawn("hfoo", Player(1), at(x, 1700))
    give(a, paused, true)
    give(b, paused, true)
    SetWidgetLife(a, 100)
    local left = function(): number return 0 end
    local make = {
      function() more.crit(a, 2) end,
      function() left = more.shield(b, 30) end,
      function()
        give(a, more.lifesteal, 0.5)
        more.leech(a)
      end,
      function() more.thorns(b, 10) end,
    }
    local rest, k = { 1, 2, 3, 4 }, n
    for i = 4, 1, -1 do -- each of the 24 orders once
      make[table.remove(rest, k % i + 1) or 1]()
      k = k // i
    end
    blow(a, b, 40)
    local how = `target {GetWidgetLife(b)}, attacker {GetWidgetLife(a)}, shield {left()}`
    if not seen[how] then kinds += 1 end
    seen[how] = true
  end
  check("24 orders, one result", kinds == 1, kinds)
end)

scene("a script that strikes another while a hit is worked out", function()
  local a, b = pair()
  local c, d = spawn("hfoo", Player(1), at(200, 200)), spawn("hfoo", Player(1), at(200, 400))
  hit(b):on(function(h)
    blow(a, d, 20)
    h.plus += 30
  end)
  hit(c):on(function(h) h.plus += 30 end)
  blow(a, b, 40)
  blow(a, c, 40)
  local full = BlzGetUnitMaxHP(b)
  check("both keep their own amount", math.abs(GetWidgetLife(b) - GetWidgetLife(c)) < 0.1)
  check("so does the one in the middle", full - GetWidgetLife(d) < 21, full - GetWidgetLife(d))
end)

scene("three hundred units are listened to", function()
  local by, heard = spawn("hfoo", Player(0), at(0, 1000)), 0
  local units: {unit} = {}
  for i = 1, 300 do
    units[i] = spawn("hfoo", Player(1), at(-1500 + i % 25 * 60, 900 + i // 25 * 40))
    hit(units[i]):on(function() heard += 1 end)
  end
  for _, u in units do blow(by, u, 0.1) end
  check("each hears its own", heard == 300, heard)
end)
