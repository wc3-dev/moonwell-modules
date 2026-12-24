-- One scene for each bug of the report that can be played without a look at the screen.
local Combat, Items, Panels = require "@combat", require "@items", require "@panels"
local Places, Spells, Units = require "@places", require "@spells", require "@units"
local more, skyfall = require "more", require "skyfall"
local at, me, foe = Places.at, Player(0), Player(1)

local function close(a: number, b: number): boolean return math.abs(a - b) < 0.6 end

scene("bug 1: a unit that a trigger of the World Editor's removes is gone for who waits", function()
  -- a trigger of test/map.w3x: when a Sorceress is ordered to stop, "Unit - Remove"
  local u, waited, ended = Units.spawn("hsor", foe, at(0, 0)), false, false
  wait(0.2)
  run("waits", function()
    Units.died(u):wait()
    waited = true
  end)
  run("ends", function()
    atEnd(function() ended = true end)
    Units.died(u):ends()
    wait(math.huge)
  end)
  IssueImmediateOrder(u, "stop")
  wait(0.5)
  check("she is gone", GetUnitTypeId(u) == 0)
  check("wait goes on", waited)
  check("ends ends", ended)
end)

scene("bug 2: a panel has nothing of the one before it", function()
  local seen: {framehandle} = {}
  local function look(f: framehandle): () table.insert(seen, f) end
  local function shown(alpha: number?, enabled: boolean?): ()
    local s = run("a while", function()
      Panels.show(me, {
        kind = "GLUETEXTBUTTON", from = "ScriptDialogButton", wide = 0.1, high = 0.03, text = "Buy",
        sees = {
          { set = look, to = 1 }, { set = BlzFrameSetAlpha, to = alpha },
          { set = BlzFrameSetEnable, to = enabled },
        },
      })
      wait(9)
    end)
    wait(0.1)
    if not alpha then
      local f = seen[#seen]
      check("not see-through", BlzFrameGetAlpha(f) == 255, BlzFrameGetAlpha(f))
      check("and not grey", BlzFrameGetEnable(f))
    end
    stop(s)
  end
  shown(80, false)
  shown(nil, nil)
end)

scene("bug 3: invulnerable stays on when the game's own shield ends", function()
  local hero = Units.spawn("Hpal", me, at(0, 0))
  Spells.teach(hero, "AHds")
  SetUnitState(hero, UNIT_STATE_MANA, 200)
  wait(0.1)
  check("he takes the order", IssueImmediateOrder(hero, "divineshield"))
  race(function()
    waitUntil(function() return BlzIsUnitInvulnerable(hero) end)
  end, function() wait(3) end)
  check("he has his shield", BlzIsUnitInvulnerable(hero))
  give(hero, Units.invulnerable, true)
  wait(17) -- the shield's first rank lasts 15 seconds
  check("he is still safe", BlzIsUnitInvulnerable(hero))
end)

scene("bug 4: what is multiplied counts a new level", function()
  local hero = Units.spawn("Hpal", me, at(0, 0))
  local plain = Units.spawn("Hpal", me, at(0, 300))
  multiply(hero, Units.damage, 2)
  multiply(hero, Units.armor, 2)
  for _, u in ipairs { hero, plain } do SetHeroLevel(u, 10, false) end
  wait(0.5)
  local has, due = get(hero, Units.damage), 2 * get(plain, Units.damage)
  check("his damage", close(has, due), `{has}, not {due}`)
  has, due = BlzGetUnitArmor(hero), 2 * BlzGetUnitArmor(plain)
  check("his armor", close(has, due), `{has}, not {due}`)
end)

scene("bug 5: a hit of 0 stays one, and none heals", function()
  local a, b = Units.spawn("hfoo", me, at(0, 0)), Units.spawn("hfoo", foe, at(200, 0))
  for _, u in ipairs { a, b } do give(u, Units.paused, true) end
  local life = GetWidgetLife(b) - 100
  SetWidgetLife(b, life)
  run("stronger", function()
    Combat.hit(nil, a):on(function(h) h.plus += 15 end)
    more.strike(a, b, 0)
    check("a hit of 0", close(GetWidgetLife(b), life), GetWidgetLife(b))
    wait(0.1)
  end)
  wait(0.2)
  Combat.hit(b):on(function(h) h.plus -= 30 end)
  more.strike(a, b, 10)
  check("a hit that is less than nothing", close(GetWidgetLife(b), life), GetWidgetLife(b))
end)

scene("bug 6: an item that is gone gives nothing to a second script", function()
  local hero = Units.spawn("Hpal", me, at(0, 0))
  local plain = BlzGetUnitArmor(hero)
  Items.carried("ratc", function(_, item) RemoveItem(item) end)
  Items.carried("ratc", function(u) give(u, Units.armor, 10) end)
  UnitAddItemById(hero, FourCC("ratc"))
  wait(0.5)
  check("nothing is left", close(BlzGetUnitArmor(hero), plain), BlzGetUnitArmor(hero) - plain)
end)

scene("bug 7: a pause that is off while the unit turns into another type can be put on", function()
  local u, other = Units.spawn("ogru", Player(5), at(0, 0)), FourCC("nchg")
  SetPlayerTechResearched(Player(5), FourCC("Roch"), 1) -- Chaos needs it
  local halt = give(u, Units.paused, false)
  UnitAddAbility(u, FourCC("Sca1"))
  race(function()
    waitUntil(function() return GetUnitTypeId(u) == other end)
  end, function() wait(5) end)
  wait(0.3)
  halt(true)
  IssuePointOrder(u, "move", 500, 0)
  wait(0.5)
  check("he stands", GetUnitX(u) < 10, GetUnitX(u))
end)

scene("bug 8: a rank goes back with the script that gave it", function()
  local hero = Units.spawn("Hpal", me, at(0, 0))
  Spells.teach(hero, skyfall, 1)
  run("a while", function()
    Spells.teach(hero, skyfall, 3)
    wait(0.2)
  end)
  wait(0.1)
  check("three", GetUnitAbilityLevel(hero, skyfall.code) == 3)
  wait(0.3)
  check("and one again", GetUnitAbilityLevel(hero, skyfall.code) == 1,
    GetUnitAbilityLevel(hero, skyfall.code))
end)

scene("bug 9: a body of a type's code that takes its unit away is the last one", function()
  local log: {string} = {}
  Units.lives("hrif", function(u) Units.remove(u) end)
  Units.lives("hrif", function() table.insert(log, "second") end)
  Units.came():on(function(u)
    if GetUnitTypeId(u) == FourCC("hrif") then table.insert(log, "came") end
  end)
  Units.spawn("hrif", me, at(0, 0))
  wait(0.3)
  check("nothing plays for a unit that is gone", #log == 0, table.concat(log, ", "))
end)
