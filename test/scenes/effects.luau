-- Harder effects, written with the core's names and the modules' only.
local Places, Units, Combat = require "@places", require "@units", require "@combat"
local at = Places.at
local alive, near, paused, spawn = Units.alive, Units.near, Units.paused, Units.spawn
local hit = Combat.hit
local flurry, step = require "flurry", require "step"
local storm, warden = require "storm", require "warden"

local function still(what: string, x: number, y: number): unit
  local u = spawn(what, Player(1), at(x, y))
  give(u, paused, true)
  return u
end

scene("blade storm: three images walk in, two touch and become one", function()
  local hero, images, grunts = spawn("Hpal", Player(0), at(-900, 0)), {} :: {unit}, {} :: {unit}
  for i, y in { 0, 260, -1500 } do images[i] = spawn("hfoo", Player(0), at(0, y), 0) end
  for i = 1, 4 do grunts[i] = still("ogru", 900 + i * 40, 100) end
  local life, from, left = GetWidgetLife(grunts[1]), now(), {} :: {number}
  for i, image in images do
    detach("blade storm", function() storm(hero, image, at(900, if i == 3 then -1500 else 120)) end)
    run("gone", function()
      waitUntil(function() return not alive(image) end, 0.02)
      left[i] = now() - from
    end)
  end
  local all = race(function() waitUntil(function() return left[1] and left[2] and left[3] end) end,
    function() wait(12) end)
  check("all three images go", all == 1)
  local times = ("%.2f %.2f %.2f"):format(left[1] or 0, left[2] or 0, left[3] or 0)
  check("one of the pair was pulled in early", math.abs(left[1] - left[2]) > 1, times)
  check("the grunts are cut", GetWidgetLife(grunts[1]) < life - 60, GetWidgetLife(grunts[1]))
end)

scene("flurry: each third hit is followed by two more", function()
  local hero, grunt, extra, landed = spawn("Hpal", Player(0), at(0, 0)), still("ogru", 90, 0), 0, 0
  BlzSetUnitMaxHP(grunt, 5000)
  SetWidgetLife(grunt, 5000)
  hit(nil, hero):on(function(h) if h.attack then landed += 1 end end)
  run("flurry", function() flurry(hero, function() extra += 1 end) end)
  IssueTargetOrder(hero, "attack", grunt)
  race(function()
    waitUntil(function() return landed >= 6 end)
    wait(1.5)
  end, function() wait(20) end)
  local due = 2 * (landed // 3)
  local right = landed >= 6 and (extra == due or extra == due - 1)
  check("two more for each third", right, `{extra} after {landed}`)
end)

scene("phantom step cuts each foe on the way once", function()
  local hero, cuts = spawn("Hpal", Player(0), at(0, 0)), {} :: {number}
  for i = 1, 5 do
    cuts[i] = 0
    hit(still("ogru", i * 150, i % 2 * 60)):on(function() cuts[i] += 1 end)
  end
  step.dash(hero, at(900, 0), 140, 50)
  local all = table.concat(cuts, " ")
  check("once each", all == "1 1 1 1 1", all)
  check("he is there", math.abs(GetUnitX(hero) - 900) < 40, GetUnitX(hero))
end)

scene("a missile follows its target, or goes on to where it was last seen", function()
  local fire = "Abilities\\Weapons\\FireBallMissile\\FireBallMissile.mdl"
  local a, b = still("ogru", 800, 0), still("ogru", 800, 600)
  local first: Places.Point?, second: Places.Point? = nil, nil
  run("first", function() first = step.missile(fire, at(0, 0), 60, a, 600) end)
  run("second", function() second = step.missile(fire, at(0, 600), 60, b, 600) end)
  wait(0.5)
  SetUnitY(a, 300)
  KillUnit(b)
  race(function() waitUntil(function() return first and second end) end, function() wait(5) end)
  check("it followed", first ~= nil and math.abs(first.y - 300) < 60, first and first.y)
  check("it went on", second ~= nil and math.abs(second.y - 600) < 60, second and second.y)
end)

scene("the warden: helpers, rage and fire, and nothing left when he falls", function()
  local every, fire, lasts = warden.helpersEvery, warden.fireEvery, warden.fireLasts
  warden.helpersEvery, warden.fireEvery, warden.fireLasts = 1, 1.5, 1
  atEnd(function() warden.helpersEvery, warden.fireEvery, warden.fireLasts = every, fire, lasts end)
  local boss, hero = spawn(warden.type, Player(1), at(0, 0)), spawn("Hpal", Player(0), at(100, 0))
  check("his type is the value in the code",
    GetUnitName(boss) == "Iron Warden" and BlzGetUnitMaxHP(boss) == 1200, GetUnitName(boss))
  give(boss, paused, true)
  give(hero, paused, true)
  local walks = GetUnitMoveSpeed(boss)
  wait(1.1)
  local function helpers(): number
    return #near(boss, 900, function(u) return GetUnitTypeId(u) == FourCC("opeo") end)
  end
  check("three helpers", helpers() == 3, helpers())
  SetWidgetLife(boss, 500)
  SetWidgetLife(hero, 600)
  wait(0.4)
  check("he rages", math.abs(GetUnitMoveSpeed(boss) - walks * 1.4) < 1, GetUnitMoveSpeed(boss))
  local life = GetWidgetLife(hero)
  wait(0.6)
  check("the fire burns", GetWidgetLife(hero) < life, GetWidgetLife(hero))
  SetUnitX(hero, 700)
  wait(0.2)
  life = GetWidgetLife(hero)
  wait(0.7)
  check("not outside it", GetWidgetLife(hero) >= life, GetWidgetLife(hero))
  KillUnit(boss)
  wait(0.1)
  check("the helpers go with him", helpers() == 0, helpers())
end)
