local Panels, Places, Spells = require "@panels", require "@places", require "@spells"
local Combat, Units = require "@combat", require "@units"
local types = require "types"
local at, me, foe = Places.at, Player(0), Player(1)
local loads = event("loads", function(t) TriggerRegisterGameEvent(t, EVENT_GAME_LOADED) end,
  function() return true end)

scene("what the modules do goes on in a loaded game", function()
  local hero, grunt = Units.spawn("Hpal", me, at(0, 0)), Units.spawn("ogru", foe, at(500, 0))
  give(grunt, Units.paused, true)
  local old = Units.spawn(types.guard, me, at(-600, 0))
  local once = BlzGetUnitArmor(old)
  local armor = BlzGetUnitArmor(grunt)
  each(function() return Units.near(hero, 900, function(u) return u == grunt end) end):run(
    "aura", function(u) give(u, Units.armor, 5) end)
  local dead, taken = 0, 0
  Units.died(grunt):on(function() dead += 1 end)
  Combat.hit(grunt):on(function(h) h.times /= 2 end)
  Combat.hurt(grunt):on(function(w) if not w.attack then taken += w.amount end end)
  Spells.teach(hero, types.bolt)
  multiply(hero, Units.size, 1.5)
  give(hero, Units.damage, 50)
  multiply(hero, Units.attackSpeed, 2)
  local function attack(): string -- as the abilities have it that these two sit in
    local a, b = BlzGetUnitAbility(hero, FourCC("ADN5")), BlzGetUnitAbility(hero, FourCC("AASw"))
    local more = BlzGetAbilityIntegerLevelField(a, ABILITY_ILF_ATTACK_BONUS, 0)
    return `{more}, {BlzGetAbilityRealLevelField(b, ABILITY_RLF_ATTACK_SPEED_INCREASE_ISX1, 0)}`
  end
  local attacks = attack()

  local loaded = false
  local frame: framehandle, sets, clicks = nil :: any, 0, 0
  local first: framehandle?, looks, lost = nil, 0, 0
  Panels.show(me, {
    kind = "GLUETEXTBUTTON", from = "ScriptDialogButton",
    x = 0.3, y = 0.2, wide = 0.12, high = 0.03,
    text = function() return `{dead} dead` end,
    sees = { { set = function(f: framehandle)
      frame = f
      sets += 1
    end, to = 1 }, { set = function(f: framehandle)
      first = first or f
      if loaded and f == first then lost += 1 end
    end, to = function()
      looks += 1
      return looks
    end } },
    click = function() clicks += 1 end,
  })

  local build: framehandle, shops, built = nil :: any, 0, false
  Panels.show(me, {
    kind = "GLUETEXTBUTTON", from = "ScriptDialogButton", wide = 0.12, high = 0.03, text = "Build",
    sees = { { set = function(f: framehandle) build = f end, to = 1 } },
    click = function()
      Panels.show(me, { wide = 0.1, high = 0.02, text = "a shop", sees = {
        { set = function() shops += 1 end, to = 1 },
      } })
      wait(3)
      built = true
    end,
  })

  loads():on(function() loaded = true end)
  wait(1)
  local function soon(holds: () -> boolean): () -- a busy computer is late to tell of a click
    race(function() waitUntil(holds) end, function() wait(3) end)
  end
  BlzFrameClick(frame)
  BlzFrameClick(build)
  soon(function() return clicks == 1 and shops == 1 end)
  check("the button works before", clicks == 1, clicks)
  SaveGameCheckpoint("mwtest", false)
  for _ = 1, 4 do
    wait(0.5)
    if loaded then break end
  end
  if not loaded then
    print("loading")
    LoadGame("mwtest.w3z", false)
    wait(10)
    check("the game loads", false)
    return
  end

  wait(1)
  local seen = ask(me, function() return tostring(BlzFrameIsVisible(frame)) end)
  check("the panel is made again", sets == 2 and seen == "true", sets)
  check("and nothing is set on the one that is lost", lost == 0, lost)
  check("so is what a click has shown", shops == 2, shops)
  BlzFrameClick(frame)
  soon(function() return clicks == 2 end)
  check("its button works", clicks == 2, clicks)
  local has = BlzGetUnitArmor(grunt) - armor
  check("numbers stay", math.abs(has - 5) < 0.05, has)
  check("damage and the pace of attacks too", attack() == attacks, `{attack()}, not {attacks}`)
  check("a type's code goes on, and isn't begun again",
    math.abs(BlzGetUnitArmor(old) - once) < 0.05, BlzGetUnitArmor(old) - once)
  local guard = Units.spawn(types.guard, me, at(-300, 0))
  local plain = BlzGetUnitArmor(Units.spawn("hfoo", me, at(-300, 300)))
  check("a new one has it too", math.abs(BlzGetUnitArmor(guard) - plain - 3) < 0.05,
    BlzGetUnitArmor(guard) - plain)
  local was = BlzGetUnitArmor(hero)
  UnitAddItem(hero, own(CreateItem(FourCC(types.charm.id), 0, 0), RemoveItem))
  wait(0.1)
  check("so has an item", math.abs(BlzGetUnitArmor(hero) - was - 7) < 0.05,
    BlzGetUnitArmor(hero) - was)
  check("he casts", Spells.cast(hero, types.bolt, grunt))
  wait(1.5)
  check("and it hits, by half", math.abs(taken - 20) < 0.1, taken)
  KillUnit(grunt)
  wait(0.3)
  check("who waited for his death hears it", dead == 1, dead)
  check("what a click has begun is done", built)
  check("no errors", #errors() == 0)
end)
