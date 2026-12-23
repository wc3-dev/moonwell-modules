-- The numbers of units, given and multiplied.
local Places, Units, Combat = require "@places", require "@units", require "@combat"
local at = Places.at
local alive, armor = Units.alive, Units.armor
local attackSpeed, damage, hidden = Units.attackSpeed, Units.damage, Units.hidden
local invulnerable, near = Units.invulnerable, Units.near
local paused, spawn, speed = Units.paused, Units.spawn, Units.speed
local hit, hurt = Combat.hit, Combat.hurt
local more, warden = require "more", require "warden"

local function close(a: number, b: number, by: number?): boolean
  return math.abs(a - b) <= (by or 0.05)
end

scene("give and multiply add up, and go back in any order", function()
  local u = spawn("hfoo", Player(0), at(0, 0))
  local was = GetUnitMoveSpeed(u)
  run("plus", function()
    give(u, speed, 50)
    wait(0.3)
  end)
  run("times", function()
    wait(0.1)
    multiply(u, speed, 0.8)
    wait(0.4)
  end)
  wait(0.2)
  check("both", close(GetUnitMoveSpeed(u), (was + 50) * 0.8), GetUnitMoveSpeed(u))
  check("get says the same", close(get(u, speed), (was + 50) * 0.8), get(u, speed))
  wait(0.2)
  check("the times alone", close(GetUnitMoveSpeed(u), was * 0.8), GetUnitMoveSpeed(u))
  wait(0.2)
  check("and as it was", close(GetUnitMoveSpeed(u), was), GetUnitMoveSpeed(u))
end)

scene("what is given can change meanwhile", function()
  local u = spawn("hfoo", Player(0), at(0, 0))
  local was = BlzGetUnitArmor(u)
  local more = give(u, armor, 5)
  local times = multiply(u, armor, 2)
  check("at first", close(BlzGetUnitArmor(u), (was + 5) * 2), BlzGetUnitArmor(u))
  more(1)
  times(3)
  check("later", close(BlzGetUnitArmor(u), (was + 1) * 3), BlzGetUnitArmor(u))
end)

scene("on while any script gives it", function()
  local u = spawn("hfoo", Player(0), at(-1000, 0))
  IssuePointOrder(u, "move", 0, 0)
  for i = 1, 2 do
    run("pauses", function()
      give(u, paused, true)
      give(u, invulnerable, true)
      wait(0.2 * i)
    end)
  end
  wait(0.3)
  local x = GetUnitX(u)
  check("one is left", BlzIsUnitInvulnerable(u) and get(u, paused) and x < -990, x)
  wait(0.2)
  check("none is", not BlzIsUnitInvulnerable(u) and not get(u, paused))
  wait(0.4)
  check("and he walks on", GetUnitX(u) > x + 50, GetUnitX(u))
end)

scene("a hero gains levels while his armor and damage are changed", function()
  local a, b = spawn("Hpal", Player(0), at(0, 0)), spawn("Hpal", Player(0), at(0, 300))
  run("a while", function()
    give(a, armor, 5)
    give(a, damage, 10)
    wait(0.1)
    SetHeroLevel(a, 8, false)
    SetHeroLevel(b, 8, false)
    wait(0.1)
    check("get counts the levels", close(get(a, armor), BlzGetUnitArmor(b) + 5), get(a, armor))
    wait(0.1)
  end)
  wait(0.4)
  check("his armor is as without the change", close(BlzGetUnitArmor(a), BlzGetUnitArmor(b)))
  local one, two = get(a, damage), get(b, damage)
  check("and his damage", one == two, `{one} and {two}`)
end)

scene("damage: what an attack deals, and as before", function()
  local u, foe = spawn("hfoo", Player(0), at(0, 0)), spawn("ogru", Player(1), at(90, 0))
  give(foe, paused, true)
  multiply(foe, armor, 0)
  BlzSetUnitMaxHP(foe, 5000)
  SetWidgetLife(foe, 5000)
  IssueTargetOrder(u, "attack", foe)
  local base, dice = get(u, damage), BlzGetUnitDiceNumber(u, 0) * BlzGetUnitDiceSides(u, 0)
  local function blow(): number
    for _ = 1, 2 do hit(foe, u):wait() end -- the first may have begun before
    return hurt(foe, u):wait().amount
  end
  local s = run("stronger", function()
    give(u, damage, 100)
    multiply(u, damage, 1.5)
    wait(99)
  end)
  local strong = (base + 100) * 1.5
  check("get says so", get(u, damage) == strong, get(u, damage))
  local dealt = blow()
  check("a blow deals it", dealt > strong and dealt <= strong + dice + 1, dealt)
  stop(s)
  dealt = blow()
  check("and as before", dealt > base and dealt <= base + dice, dealt)
end)

scene("boots on a hero whose speed is changed", function()
  local a, b = spawn("Hpal", Player(0), at(0, 0)), spawn("Hpal", Player(0), at(0, 300))
  UnitAddItemById(a, FourCC("bspd"))
  UnitAddItemById(b, FourCC("bspd"))
  wait(0.1)
  run("a while", function()
    give(a, speed, 20)
    wait(0.1)
    check("both count", GetUnitMoveSpeed(a) > GetUnitMoveSpeed(b), GetUnitMoveSpeed(a))
  end)
  wait(0.2)
  local walks = GetUnitMoveSpeed(a)
  check("his speed is back", close(walks, GetUnitMoveSpeed(b), 0.5), walks)
end)

scene("attackSpeed: twice as fast, and as before", function()
  local u, foe = spawn("hfoo", Player(0), at(0, 0)), spawn("ogru", Player(1), at(90, 0))
  local was, hits = BlzGetUnitAttackCooldown(u, 0), 0
  give(foe, paused, true)
  BlzSetUnitMaxHP(foe, 5000)
  SetWidgetLife(foe, 5000)
  hit(foe):on(function(h) if h.attack then hits += 1 end end)
  IssueTargetOrder(u, "attack", foe)
  local function count(): number
    hit(foe):wait()
    hits = 0
    wait(was * 4 + 0.3)
    return hits
  end
  local plain = count()
  local s = run("faster", function()
    give(u, attackSpeed, 0.5)
    give(u, attackSpeed, 0.5)
    wait(99)
  end)
  local fast = count()
  check("get says so", get(u, attackSpeed) == 2, get(u, attackSpeed))
  stop(s)
  check("twice the hits", plain == 4 and fast >= 7 and fast <= 9, `{plain} and {fast}`)
  check("and as before", count() == 4, hits)
end)

scene("hidden: gone from sight and from near, and back while nobody hides him", function()
  local u = spawn("hfoo", Player(0), at(0, 0))
  for i = 1, 2 do
    run("hides", function()
      give(u, hidden, true)
      wait(0.2 * i)
    end)
  end
  wait(0.3)
  check("one is left", IsUnitHidden(u) and get(u, hidden) and #near(u, 100) == 0)
  check("he lives", alive(u))
  wait(0.2)
  check("none is", not IsUnitHidden(u) and not get(u, hidden) and #near(u, 100) == 1)
  IssuePointOrder(u, "move", 300, 0)
  wait(0.5)
  check("and he walks", GetUnitX(u) > 50, GetUnitX(u))
end)

scene("height and size, as a map makes them", function()
  local height, size = Units.height, Units.size
  local u = spawn("hfoo", Player(0), at(0, 0))
  local big = spawn(warden.type, Player(0), at(300, 0))
  run("a while", function()
    give(u, height, 120)
    multiply(big, size, 1.5)
    wait(0.1)
    check("he is in the air", close(GetUnitFlyHeight(u), 120, 1), GetUnitFlyHeight(u))
    check("get gives the size, 1 being usual", get(big, size) == 1.5 and get(u, size) == 1)
  end)
  wait(0.2)
  check("and down again", close(GetUnitFlyHeight(u), 0, 1), GetUnitFlyHeight(u))
end)

scene("a unit that goes while it is changed", function()
  local u: unit = nil :: any
  run("its owner", function()
    u = spawn("hfoo", Player(0), at(0, 0))
    wait(0.2)
  end)
  for i = 1, 3 do
    run("changes", function()
      give(u, armor, i)
      multiply(u, speed, 0.9)
      give(u, paused, true)
      wait(0.1 * i + 0.05)
    end)
  end
  wait(0.6)
  check("it is gone", not alive(u))
end)

scene("three hundred changes that cross each other leave a unit as it was", function()
  local u = spawn("Hpal", Player(0), at(300, -700))
  local numbers: {Stat<unit, number>} = { armor, damage, speed, attackSpeed, Units.height }
  local switches: {Stat<unit, boolean>} = { paused, invulnerable, hidden }
  local function state(): string
    return ("%.2f %.2f %.2f %.2f %.0f %s %s"):format(BlzGetUnitArmor(u), get(u, damage),
      GetUnitMoveSpeed(u), get(u, attackSpeed), GetUnitFlyHeight(u),
      tostring(BlzIsUnitInvulnerable(u)), tostring(IsUnitHidden(u)))
  end
  local was = state()
  for _ = 1, 300 do
    local kind, begins, lasts = GetRandomInt(1, 8), GetRandomReal(0, 1), GetRandomReal(0.05, 1)
    local plus, by = GetRandomInt(1, 9), GetRandomReal(0.5, 1.5)
    run("change", function()
      wait(begins)
      if kind > 5 then
        give(u, switches[kind - 5], true)
      elseif plus % 2 == 0 then
        give(u, numbers[kind], plus)
      else
        multiply(u, numbers[kind], by)
      end
      wait(lasts)
    end)
  end
  wait(1)
  check("meanwhile he is another", state() ~= was, state())
  wait(1.2)
  check("then as he was", state() == was, `{state()}, and was {was}`)
  IssuePointOrder(u, "move", 600, -700)
  wait(0.6)
  check("and he walks", GetUnitX(u) > 310, GetUnitX(u))
end)
